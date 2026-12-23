-- Keeps the route current: reads the game and Attune, plans in small slices, and aims the waypoint.
local _, ns = ...
local E = { listeners = {} }
ns.Engine = E
local A = ns.Adapter

E.MOVED = 150 -- yards before a new plan
E.TICK = 5
E.SLICE = 6 -- milliseconds of planning a frame

local function log(...) if ns.Log then ns.Log(...) end end
local function char() return ns.db.char end
local function shared() return ns.db.global end

function E.OnChange(fn) E.listeners[#E.listeners + 1] = fn end
local function changed() for _, fn in ipairs(E.listeners) do fn(E) end end

-- Dungeons and raids are on unless the player turned them off. Optional chains are the other way round.
function E.Enabled(entry)
    local set = ns.db.profile.goals and ns.db.profile.goals[entry.key]
    if set == nil then return not entry.optional end
    return set
end
function E.SetEnabled(key, on)
    ns.db.profile.goals = ns.db.profile.goals or {}
    ns.db.profile.goals[key] = on and true or false
    log(on and "goal on: %s" or "goal off: %s", key)
    E.Refresh("goals")
end

-- Sets every step of a stop aside: for some seconds, or until the player brings it back.
function E.Skip(stop, seconds, name)
    char().skip = char().skip or {}
    for _, step in ipairs(stop.steps) do
        char().skip[step.same] = { till = seconds and time() + seconds or nil, name = name, stop = stop.key }
    end
    E.Refresh("skip")
end
function E.Unskip(key)
    for same, s in pairs(char().skip or {}) do if s.stop == key then char().skip[same] = nil end end
    E.Refresh("skip")
end
-- { { key, name, till } } for the stops set aside.
function E.Aside()
    local out, seen = {}, {}
    for _, s in pairs(char().skip or {}) do
        if not seen[s.stop] then seen[s.stop] = true; out[#out + 1] = { key = s.stop, name = s.name, till = s.till } end
    end
    table.sort(out, function(a, b) return a.key < b.key end)
    return out
end
function E.Pin(key) char().pin = key; E.Refresh("pin") end
function E.Budget(minutes) E.budget = minutes and minutes * 60 or nil; E.Refresh("budget") end

local function skipped()
    local out = {}
    for same, s in pairs(char().skip or {}) do
        if not s.till or s.till > time() then out[same] = true else char().skip[same] = nil end
    end
    return out
end

-- Where the hearthstone lands: a saved inn, else a flight point with the same name.
local function inn()
    local name = A.bindLocation()
    if not name then return end
    local saved = shared().inns and shared().inns[name]
    if saved then return saved, name end
    local side = A.faction() == "Horde" and "H" or "A"
    for _, n in pairs(ns.TravelData.nodes) do
        if (n[4] == side or n[4] == "B") and n[5]:match("^[^,]+") == name then return { n[1], n[2], n[3] }, name end
    end
    return nil, name
end

local function teleports()
    local out, home, homeName = {}, inn()
    for _, t in ipairs(ns.Teleports) do
        local ready = A.teleportReady(t)
        local at = t.hearth and home or t.at
        if ready and at then
            out[#out + 1] = { item = t.item, spell = t.spell, cast = t.cast, cooldown = t.cooldown, ready = ready, at = at,
                name = t.hearth and homeName or t.name, tool = A.teleportName(t) }
        end
    end
    return out
end

local function asker(db)
    local toon
    for _, key in ipairs(A.attuneKeys()) do
        toon = toon or type(db) == "table" and type(db.toons) == "table" and db.toons[key] or nil
    end
    local marks = type(toon) == "table" and type(toon.done) == "table" and toon.done or {}
    local Chains = ns.Chains
    return function(step)
        if step.type == "Level" then return (A.level() or 0) >= (step.ref or 0) end
        if step.type == "Rep" then
            local have = A.reputation(tonumber(step.where))
            return have ~= nil and have >= (step.ref or 0)
        end
        if marks[step.id] then return true end
        if Chains.QUEST[step.type] and step.ref then
            return A.questDone(step.ref) == true or step.type == "Pick Up" and A.onQuest(step.ref) == true
        end
        if step.type == "Item" and step.ref then return (A.itemCount(step.ref) or 0) >= step.count end
        return false
    end
end

local function start()
    local at = A.position()
    if at then E.last = at; return at end
    local map = A.instance()
    for _, e in ipairs(ns.Instances) do
        if map and e.map == map then return shared().entrances and shared().entrances[map] or e.at or E.last end
    end
    return E.last
end

-- Aim at the first instruction that is somewhere else.
function E.Aim()
    local stop = E.route and E.route.stops[1]
    local on = ns.db.profile.waypoint ~= false
    local target
    for _, leg in ipairs(on and stop and stop.legs or {}) do
        if leg.kind ~= "wait" and leg.kind ~= "teleport" then target = leg; break end
        if leg.kind == "teleport" then break end
    end
    local key = target and ("%d:%d:%d"):format(unpack(target.at)) or nil
    if key == E.aimed then return end
    E.aimed = key
    local api = A.navApi(function(text) if ns.Say then ns.Say(text) end end)
    local had = E.handle
    local native = had and had.kind == "native"
    if had then ns.Nav.Clear(api, had) end
    -- A pin in the game's one slot now is the player's: keep it, to give it back later.
    local own = ns.Nav.ReadGame(api)
    if own then E.before = own elseif not native then E.before = nil end
    E.handle = nil
    if target then
        local map, x, y = ns.Travel.ToMap(target.at, target == stop.legs[#stop.legs] and stop.place.map or nil)
        if map then E.handle = ns.Nav.Set(api, { 0, target.name or "?", map, x, y }, ns.db.profile.navigation or "auto") end
        log("waypoint: %s to %s with %s", target.kind, tostring(target.name), E.handle and E.handle.kind or "FAILED: none")
    end
    E.Keep(api, native)
end

-- Gives the player's own pin back once ours is gone, and remembers both across a reload.
function E.Keep(api, native)
    local mine = E.handle and E.handle.kind == "native" and E.handle or nil
    if native and not mine and E.before then
        ns.Nav.SetGame(api, E.before)
        E.before = nil
        log("waypoint: gave the player's own back")
    end
    char().mine, char().before = mine, mine and E.before or nil
end

local function plan(why)
    local data, lang, db = A.attune()
    E.problem = ns.Chains.Problem(data, lang)
    if E.problem then
        E.route = nil
        log("FAILED: Attune data is %s", E.problem)
        return
    end
    local faction, class = A.faction(), A.class()
    if faction ~= "Alliance" and faction ~= "Horde" then return end
    if not E.goals or E.data ~= data or E.stale then
        E.zones = E.zones or A.zones()
        E.goals = ns.Chains.Read({ data = data, lang = lang, faction = faction, class = class, entries = ns.Instances,
            zones = E.zones, places = ns.Places, entrances = shared().entrances, log = log })
        E.data, E.stale = data, nil
    end
    E.done = ns.Chains.Finished(E.goals, asker(db))
    local goals = {}
    for _, g in ipairs(E.goals) do
        local on = g.entry.open ~= false and E.Enabled(g.entry)
        if on then goals[#goals + 1] = g end
        if g.key == char().pin and (not on or ns.Chains.Complete(g, E.done)) then char().pin = nil end
    end
    local from = start()
    if not from then return end
    local slice = A.millis()
    local current = E.route and E.route.stops[1] and E.route.stops[1].key
    local fresh = E.fresh
    E.fresh = nil
    local route = ns.Route.Build({ goals = goals, done = E.done, start = from, skip = skipped(), pin = char().pin,
        budget = E.budget, current = not fresh and current or nil,
        travel = ns.Travel.New({ faction = faction, known = char().flights, speed = char().speed,
            teleports = ns.db.profile.teleports ~= false and teleports() or {}, boats = ns.db.profile.boats }),
        pause = function()
            if A.millis() - slice > E.SLICE then coroutine.yield(); slice = A.millis() end
        end })
    E.route, E.planned, E.active = route, from, goals
    log("route (%s): %d stops, %d min, first %s", why, #route.stops, math.floor(route.seconds / 60), route.stops[1] and route.stops[1].key or "none")
end

-- Plans soon. Calls that arrive while a plan runs lead to one more plan after it.
-- A choice the player makes is planned afresh; anything else keeps the current stop unless another is clearly better.
local NOISY = { bags = true, reputation = true, moved = true }
E.QUIET = 5
local CHOICE = { goals = true, pin = true, skip = true, settings = true }
function E.Refresh(why)
    E.again = why or "update"
    if CHOICE[why] then E.fresh = true end
    if E.running or not ns.enabled then return end
    -- Bags and reputation change in bursts, and riding never stops: at most one such plan every few seconds.
    local wait = NOISY[why] and E.last_plan and math.max(0.2, E.QUIET - (A.now() - E.last_plan)) or 0.2
    if E.due and E.due <= A.now() + wait then return end
    local due = A.now() + wait
    E.due = due
    A.after(wait, function()
        if E.due ~= due then return end
        E.due = nil
        if E.running or not ns.enabled then return end
        -- Fights need the frame time more. A player's own choice still counts at once.
        if A.inCombat() and not E.fresh then E.late = true; return end
        E.running, E.last_plan = true, A.now()
        local reason = E.again
        E.again = nil
        local job = coroutine.create(plan)
        local function step()
            local ok, err = coroutine.resume(job, reason)
            if ok and coroutine.status(job) ~= "dead" then A.after(0, step); return end
            E.running = nil
            if not ok then log("FAILED: route: %s", tostring(err)); E.failed = tostring(err) else E.failed = nil end
            if ok then E.Aim() end
            changed()
            if E.again then E.Refresh(E.again) end
        end
        step()
    end)
end

function E.Step(id)
    for _, g in ipairs(E.active or {}) do if g.steps[id] then return g.steps[id] end end
end

function E.Tick()
    if not ns.enabled then return end
    A.after(E.TICK, E.Tick)
    local speed = A.mountSpeed()
    if speed and speed ~= char().speed then char().speed = speed end
    if A.busy() then return end
    for _, s in pairs(char().skip or {}) do
        if s.till and s.till <= time() then E.Refresh("skip"); break end
    end
    -- Attune marks kills and talks itself, and no game event tells us.
    local stop = E.route and E.route.stops[1]
    local ask = asker(select(3, A.attune()))
    for _, id in ipairs(stop and stop.ids or {}) do
        local step = E.Step(id)
        if step and not E.done[id] and ask(step) then E.Refresh("progress"); break end
    end
    local at = A.position()
    if not at then return end
    E.last = at
    if not E.planned or ns.Travel.Distance(at, E.planned) > E.MOVED then E.Refresh("moved") end
end

function E.Entered()
    local map = A.instance()
    -- The last place outside is the entrance. Learn it once for places the client's data leaves blank.
    if map and E.last then
        for _, e in ipairs(ns.Instances) do
            if e.map == map and not e.at then
                shared().entrances = shared().entrances or {}
                shared().entrances[map] = shared().entrances[map] or E.last
                E.stale = true
                log("entrance learned: %d", map)
            end
        end
    end
    E.Refresh("zone")
end

function E.Flights()
    local known = A.flightPoints()
    if not known then return end
    local mine, count = char().flights or {}, 0
    for id in pairs(known) do if not mine[id] then mine[id], count = true, count + 1 end end
    char().flights = mine
    log("flight points: %d new", count)
    if count > 0 then E.Refresh("flights") end
end

function E.Bound()
    local name, at = A.bindLocation(), A.position()
    if name and at then
        shared().inns = shared().inns or {}
        shared().inns[name] = at
        E.Refresh("inn")
    end
end

function E.Start()
    A.onError = function(name, err) log("FAILED: %s: %s", name, err) end
    -- A pin of ours that outlived a reload is still ours.
    E.handle, E.before = char().mine, char().before
    E.Tick()
    E.Refresh("login")
end

function E.Stop()
    local api, had = A.navApi(function() end), E.handle
    if had then ns.Nav.Clear(api, had) end
    E.handle, E.aimed = nil, nil
    E.Keep(api, had and had.kind == "native")
end

E.events = {
    PLAYER_ENTERING_WORLD = E.Entered, ZONE_CHANGED_NEW_AREA = E.Entered, TAXIMAP_OPENED = E.Flights, HEARTHSTONE_BOUND = E.Bound,
    QUEST_ACCEPTED = function() E.Refresh("quest accepted") end, QUEST_TURNED_IN = function() E.Refresh("quest turned in") end,
    QUEST_REMOVED = function() E.Refresh("quest removed") end, PLAYER_LEVEL_UP = function() E.Refresh("level") end,
    PLAYER_REGEN_ENABLED = function() if E.late then E.late = nil; E.Refresh("after combat") end end,
    BAG_UPDATE_DELAYED = function() E.Refresh("bags") end, UPDATE_FACTION = function() E.Refresh("reputation") end,
}
