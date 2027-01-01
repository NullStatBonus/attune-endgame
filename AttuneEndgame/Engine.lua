-- Keeps the route current: reads the game and Attune, plans in small slices, and aims the waypoint.
local _, ns = ...
local E = { listeners = {} }
ns.Engine = E
local A, N = ns.Adapter, ns.Learn

E.MOVED = 150 -- yards before the times are refreshed
E.FAR = 600 -- yards before the order is planned again, at most every E.REST seconds
E.REST, E.JUMP = 30, 2000 -- a jump this far, such as a teleport, does not wait
E.AGE = 60 -- seconds before the times are refreshed for a player who stands still
E.TICK = 5
E.SLICE = 2 -- milliseconds of planning a frame
E.SHAKES = 3 -- how often a plan tries something quite different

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

-- Sets every step of a stop aside for some seconds. The player can bring it back earlier.
function E.Snooze(stop, seconds, name)
    char().skip = char().skip or {}
    for _, step in ipairs(stop.steps) do
        char().skip[step.same] = { till = time() + seconds, name = name, stop = stop.key }
    end
    E.Refresh("skip")
end
function E.Wake(key)
    for same, s in pairs(char().skip or {}) do if s.stop == key then char().skip[same] = nil end end
    E.Refresh("skip")
end
-- { { key, name, till } } for the stops set aside.
function E.Aside()
    local out, seen = {}, {}
    for _, s in pairs(char().skip or {}) do
        if s.till and not seen[s.stop] then seen[s.stop] = true; out[#out + 1] = { key = s.stop, name = s.name, till = s.till } end
    end
    table.sort(out, function(a, b) return a.key < b.key end)
    return out
end
function E.Pin(key) char().pin = key; E.Refresh("pin") end
-- The order stays the same, so the limit shows at once, also in combat.
function E.Budget(minutes)
    E.budget = minutes and minutes > 0 and minutes * 60 or nil
    log("time limit: %s", tostring(minutes))
    if E.route then
        -- Cooldowns ran on since the last plan. In combat the game may hide them.
        if not E.running and not A.inCombat() and (E.flying or not A.onTaxi()) then E.Retime(E.flying and E.flying.at or E.last) end
        ns.Route.Fit(E.route, E.budget)
    end
    changed()
end

local function skipped()
    local out = {}
    for same, s in pairs(char().skip or {}) do
        -- Before 0.3.0 a stop could be set aside for good. Those come back.
        if s.till and s.till > time() then out[same] = true else char().skip[same] = nil end
    end
    return out
end

-- Where the hearthstone lands: a saved inn, else the place with that name.
local function inn()
    local name = A.bindLocation()
    if not name then return end
    local saved = shared().inns and shared().inns[name]
    if saved then return saved, name end
    return ns.Travel.Inn(name, A.faction()), name
end

local function teleports()
    local out, home, homeName = {}, inn()
    for _, t in ipairs(ns.Teleports) do
        local ready = A.teleportReady(t)
        if t.item and t.hearth then
            local text = ("%s, %s, %s"):format(tostring(homeName), home and "place known" or "place unknown", ready and ("ready in %d min"):format(ready / 60) or "not usable")
            if text ~= E.hearth then E.hearth = text; log("hearthstone: %s", text) end
            -- The player should know why the hearthstone is never used.
            if ready and homeName and not home then E.lost_inn = homeName end
        end
        local at = t.hearth and home or t.at
        if ready and at then
            out[#out + 1] = { item = t.item, spell = t.spell, cast = t.cast, cooldown = t.cooldown, ready = ready, at = at,
                name = t.hearth and homeName or t.name, tool = A.teleportName(t) }
        end
    end
    return out
end

-- What the player's own runs and trips took. One record for the account.
local function times(kind)
    local g = shared()
    g.times = g.times or {}
    g.times[kind] = g.times[kind] or {}
    return g.times[kind]
end
-- { [dungeon] = { seconds, how many runs } }
function E.Runs()
    local out = {}
    for _, e in ipairs(ns.Runnable) do
        local list = times("runs")[e.key]
        if list and #list > 0 then out[e.key] = { N.Value(list, (e.minutes or 60) * 60) } end
    end
    return out
end
-- How long the roads are: 1.2 takes a fifth longer than estimated. In steps, so that one ride does not plan everything anew.
-- Flights and boats are not measured: they always take the same time, and the game's own data tells it.
function E.Roads()
    local value, count = N.Value(times("pace").ride, 1)
    return math.floor(value * 20 + 0.5) / 20, count
end
function E.ForgetTimes()
    shared().times, E.leg = nil, nil
    shared().cleared = time() -- a run that began before does not count, also on another character
    log("times: cleared")
    E.Refresh("settings")
end
-- Measures a ride of the trip from its start to its end. Only time on the move counts:
-- a fight or a visit to a shop says nothing about the road.
local function measure()
    local trip, was = E.trip, E.leg
    if was and was.trip == trip then
        if not was.over and (trip.now == was.now + 1 or trip.now == was.now and trip.there) then
            was.over = true
            local secs = (E.moved or 0) - was.moved
            local pace = was.walk and N.Pace(secs, was.secs)
            if was.walk then log("ride: took %d s, estimated %d s%s", secs, was.secs, pace and "" or ", not counted") end
            -- "walk" held the paces from before 0.26.0, which were measured against rides over mountains.
            if pace then local all = times("pace"); all.walk, all.ride = nil, N.Add(all.ride or {}, pace) end
        end
        if trip.now == was.now then return end
    end
    local leg = trip and trip.legs[trip.now]
    -- The estimate without what was learned, so that it is not learned twice.
    E.leg = leg and { trip = trip, now = trip.now, walk = leg.kind == "walk", secs = leg.secs / (E.net and E.net.roads or 1), moved = E.moved or 0, over = trip.there } or nil
end

-- The travel network is kept between plans, with every time it has worked out. Only teleports change by the minute.
local function network()
    local known = 0
    for _ in pairs(char().flights or {}) do known = known + 1 end
    local speed = char().speed and math.floor(char().speed * 2 + 0.5) / 2
    local roads, wings = E.Roads(), A.flightSpeed()
    local key = ("%s:%d:%d:%s:%s:%s:%s"):format(A.faction(), A.level() or 0, known, tostring(speed), tostring(ns.db.profile.boats), roads, wings)
    if E.net_key ~= key then
        E.net_key = key
        E.net = ns.Travel.New({ faction = A.faction(), known = ns.Travel.Known(char().flights, A.level()), speed = char().speed, boats = ns.db.profile.boats, roads = roads, wings = wings })
        E.net.roads = roads
    end
    E.lost_inn = nil
    E.net.teleports = ns.db.profile.teleports ~= false and teleports() or {}
    return E.net
end

-- The auction house that crafted and bought items are planned for.
-- The bank for quest items is in the same city. Where in it is not known, so the way there only leads to the area.
local function market()
    local list = ns.Markets[A.faction()]
    local home, use = A.bindLocation(), list[1]
    for _, m in ipairs(list) do if home and (home:find(m[1], 1, true) == 1 or ns.CityParts[home] == m[1]) then use = m end end
    local at = ns.Travel.ToWorld(use[2], use[3] / 100, use[4] / 100)
    return { key = "market:" .. use[1], at = at, name = ns.L["the auction house"], map = use[2], market = true },
        { key = "bank:" .. use[1], at = at, name = ns.L["the bank"], map = use[2], bank = true, approximate = true }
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
        if step.type == "Rep" or step.type == "Earn" then
            local have = A.reputation(tonumber(step.where))
            return have ~= nil and have >= (step.ref or 0)
        end
        -- What the player has now counts, not what Attune once saw. Goods in the bank are no use at the quest giver.
        if step.goods then return (A.inBags(step.ref) or 0) >= step.count end
        -- An item to use is only worth a trip while it lies in the bank.
        if step.tool then
            if not A.onQuest(step.quest) or not step.makes and not step.hand and A.questReady(step.quest) then return true end
            local bags = (A.inBags(step.ref) or 0) + (step.makes and A.inBags(step.makes) or 0)
            return bags > 0 or (A.itemCount(step.ref) or 0) + (step.makes and A.itemCount(step.makes) or 0) == 0
        end
        -- Attune ticks the kill. The quest wants the poison.
        local poison = step.type == "Kill" and ns.Poisons[step.ref]
        if poison then return A.questDone(poison) == true or A.onQuest(poison) == true and (A.questReady(poison) or A.suffers(A.questName(poison))) end
        if step.type == "Gold" then
            local enough = (A.money() or 0) >= (step.ref or 0)
            if E.gold then E.gold[step.ref or 0] = enough end
            return enough
        end
        if marks[step.id] then return true end
        -- The other things this quest asks for have steps of their own.
        if step.type == "Work" and (ns.Needs[step.ref] or {}).fetch and A.onQuest(step.ref) and A.oneDone(step.ref) then return true end
        if Chains.QUEST[step.type] and step.ref then
            return A.questDone(step.ref) == true or step.type == "Pick Up" and A.onQuest(step.ref) == true
                or step.type == "Work" and A.onQuest(step.ref) == true and A.questReady(step.ref)
        end
        if step.type == "Item" and step.ref then return (A.itemCount(step.ref) or 0) >= step.count end
        return false
    end
end

-- The wing the player is in, by the door they took. nil elsewhere, and when nobody saw them at a door.
-- Lower and Upper Blackrock Spire share one door: there it is the half the route led to, until something gets done in the other one.
E.DOOR = 150
function E.Wing()
    local map, key = A.instance(), char().wing
    for _, e in ipairs(map and key and ns.Runnable or {}) do if e.key == key and e.map == map then return e end end
end
local function door()
    local map, near, far = A.instance(), nil, E.DOOR
    if not map then if not A.dead() then char().wing, char().picked, E.asking = nil, nil, nil end; return end -- on the way back to the body it stays
    if char().picked and E.Wing() then return end -- what the player said counts, whatever door they came back through
    -- E.seen: the last look outside, also in a fight. E.last can be older.
    for _, e in ipairs(E.seen and ns.Runnable or {}) do
        local d = e.of and e.map == map and ns.Travel.Distance(E.seen, e.at)
        if d and d < far then near, far = e, d end
    end
    if near then char().wing = near.key end
    if E.Wing() then return end
    for _, stop in ipairs(E.route and E.route.stops or {}) do
        local e = stop.place.instance
        if e and e.map == map and not e.of and ns.Route.Twins()["in:" .. e.key] then char().wing = e.key; return end
    end
end

-- The parts of the dungeon the player is in, when it has several.
function E.Parts()
    local map, out = A.instance(), {}
    for _, e in ipairs(map and ns.Runnable or {}) do if e.map == map then out[#out + 1] = e end end
    return #out > 1 and out or nil
end
-- What the player has to say: which of these parts they are running, and the one the route is here for.
-- Both halves of Blackrock Spire share a door, so it is always asked there. A wing only when nobody saw its door.
function E.Question()
    local parts = E.Parts()
    if not parts or not E.asking and E.Wing() and (char().picked or parts[1].of) then return end
    for _, stop in ipairs(E.route and E.route.stops or {}) do
        for _, e in ipairs(parts) do if stop.key == "in:" .. e.key then return parts, e end end
    end
    if E.asking then return parts end
    -- Too far down the route to be a stop yet, but there is something to do here.
    for _, g in ipairs(E.active or {}) do for _, s in ipairs(g.order) do
        if s.place and s.place.instance and s.place.instance.map == parts[1].map and not E.done[s.id] then return parts end
    end end
end
function E.Pick(key)
    E.asking = nil
    char().wing, char().picked = key, key
    log("inside: the player says %s", key)
    E.Refresh("part"); changed()
end
function E.Repick() E.asking = true; changed() end

local below
local function start()
    -- In the air the way goes on from where the flight lands.
    if A.onTaxi() and E.flying then return E.flying.at end
    local at = A.position()
    if at then E.last = at; return at end
    local map, wing = A.instance(), E.Wing()
    if wing then return wing.at end
    for _, e in ipairs(ns.Instances) do
        if map and e.map == map then return shared().entrances and shared().entrances[map] or e.at or E.last end
    end
    return E.last
end

-- Keeps the trip to the first stop, and the tasks there that are done already.
local function follow()
    local stop, old = E.route and E.route.stops[1], E.trip
    local trip
    if A.onTaxi() then
        if not E.flying then return end
        -- A trip that began in the air is made anew: its way on may come from a plan older than the flight.
        if stop and old and old.key == stop.key and old.legs[1] ~= E.flying and old.air ~= E.flying then trip = old
        elseif stop and stop.legs then
            -- Another stop was chosen in flight. The flight itself does not change.
            -- One that is not of the trip is no step of it: nothing is ticked, and the way begins where it lands.
            local other = E.flying.other
            trip = { key = stop.key, legs = { not other and E.flying or nil }, now = not other and char().flight and 2 or 1, since = A.now(), air = E.flying }
            for _, leg in ipairs(stop.legs) do trip.legs[#trip.legs + 1] = leg end
        end
    else trip = stop and stop.legs and ns.Travel.Follow(old, stop.key, stop.legs, A.now(), E.last) or nil end
    if trip then
        local steps, has = {}, {}
        for _, s in ipairs(stop.steps) do has[s.same] = true end
        for _, s in ipairs(old and old.key == stop.key and old.steps or {}) do
            if not has[s.same] and E.done[s.id] then steps[#steps + 1] = s end
        end
        for _, s in ipairs(stop.steps) do steps[#steps + 1] = s end
        trip.steps = steps
        if trip.there and not trip.met and not trip.near and below(trip) then trip.there = nil end
    end
    E.trip = trip
    measure()
end
-- The player chose a flight. Saved, because a reload in the air forgets everything else.
function E.Chosen(node)
    if not ns.enabled then return end
    char().flight = { node = node, at = time() }
    E.flying, E.landing = nil, nil
    log("flight: chose %s", tostring(node))
end

-- A chosen flight is done as soon as it starts: nothing is left to do for it. When it is not the one of the trip,
-- the route goes on from where it lands. Without a known choice, the flight of the trip is the current instruction.
local function takeOff()
    local trip, chosen = E.trip, char().flight
    if E.flying then return end
    -- Chosen a while ago and not taken: this is another flight.
    if chosen and not chosen.up and time() - chosen.at > 15 then chosen, char().flight = nil, nil end
    if chosen then
        chosen.up = true
        local n = ns.TravelData.nodes[chosen.node or 0]
        if not n then return end
        for i = trip and trip.now or 1, trip and #trip.legs - 1 or 0 do
            local leg = trip.legs[i]
            if leg.kind == "fly" and leg.name == n[5] then
                E.flying, trip.now, trip.since, trip.met = leg, i + 1, A.now(), nil
                chosen.planned = true -- a reload in the air forgets the trip
                log("flight: as planned")
                measure(); E.Aim(); changed()
                if E.running then E.Refresh("flight") end -- that plan still starts from the ground
                return
            elseif leg.kind ~= "walk" then break end
        end
        E.flying, E.trip = { kind = "fly", name = n[5], at = n, secs = 0, other = not chosen.planned }, nil
        log("flight: another one, planning from where it lands")
        E.Refresh("flight"); changed()
        return
    end
    -- A flight nobody chose on the map, such as one of a quest, may go anywhere.
    if not trip or A.hearsFlights then return end
    local now, next = trip.legs[trip.now], trip.legs[trip.now + 1]
    local there = E.last and ns.Travel.Distance(E.last, now.at) < ns.Travel.ARRIVED
    if now.kind == "walk" and there and next and next.kind == "fly" then trip.now, trip.since, now = trip.now + 1, A.now(), next; measure() end
    if now.kind == "fly" then E.flying = now; E.Aim(); changed() end
end

-- Where the current action of the first stop is, when it has a point of its own outside: { continent, x, y }, uiMapID.
local function spot()
    local stop = E.route and E.route.stops[1]
    if not stop or stop.place.instance then return end
    for _, s in ipairs(stop.steps) do
        if not E.done[s.id] then
            for _, p in ipairs(ns.Words.Parts(s)) do
                if not p.finished then
                    local at = ns.Words.About(p).at
                    if at then return ns.Travel.ToWorld(at[1], at[2] / 100, at[3] / 100), at[1] end
                    return
                end
            end
        end
    end
end
-- Where a point of a way is in the world. nil for one that is only told in words.
local function point(w) return w.at or w[1] ~= 0 and ns.Travel.ToWorld(w[1], w[2] / 100, w[3] / 100) or nil end
-- What leads along the i-th instruction of a stop, a walk: first the zones on the way, see T.Crossings, then the points to a place
-- that is hard to find, such as a door deep inside a mountain, see ns.Ways. Without i: the current one.
-- There can be one way to a door from each side: the one that starts closest counts. What was found for the current walk stays.
E.PASSED = 40 -- yards
function E.Way(stop, i)
    local first = E.route and E.route.stops[1]
    local trip = E.trip and E.trip.key == stop.key and stop == first and E.trip or nil
    local legs = trip and trip.legs or stop.legs or {}
    i = i or trip and trip.now or #legs
    local leg, now = legs[i], trip and i == trip.now
    if trip and trip.way and trip.way.leg == i then return trip.way, trip.way.via end
    if not leg or leg.kind ~= "walk" or trip and i < trip.now then return {}, 0 end
    -- Where this walk begins.
    local before = E.route and stop.number and E.route.stops[stop.number] == stop and E.route.stops[stop.number - 1]
    local from
    if now then from = E.flying and E.flying.at or E.last
    elseif legs[i - 1] then from = legs[i - 1].at
    elseif stop == first then from = E.last
    else from = before and before.place.at end
    local map = now and not E.flying and select(2, A.position()) or nil
    local out = { leg = i, via = 0, zones = { [map or from and ns.Travel.Zone(from) or 0] = true } }
    for _, c in ipairs(from and leg.at and ns.Travel.Crossings(from, leg.at) or {}) do
        out[#out + 1], out.zones[c[1]], from = c, true, c.to
        if c[1] == map then for n = #out, 1, -1 do out[n] = nil end end -- the player is there already
    end
    if leg.at then out.zones[ns.Travel.Zone(leg.at) or 0] = true end
    local best, near
    for _, way in ipairs(i == #legs and ns.Ways[stop.place.instance and stop.place.instance.key or stop.place.key] or {}) do
        local start
        for _, w in ipairs(way) do start = start or point(w) end
        local far = from and start and ns.Travel.Distance(from, start) or 0
        if not near or far < near then best, near = way, far end
    end
    for _, w in ipairs(best or {}) do out[#out + 1] = w end
    if now and not E.flying then trip.way = out end
    return out, 0
end
-- A point is passed when the player comes near it, or near a later one. Some lie right above or below an earlier one: those only count in order.
-- A zone is reached when the game says so, or at the other side of the crossing.
local function pass(stop, here, map)
    local way, via = E.Way(stop)
    if way ~= E.trip.way then return end
    -- In a zone the way does not lead through: a new one from here.
    if map and ns.Walks.bends[map] and not way.zones[map] then E.trip.way = nil; E.Aim(); changed(); return end
    local function near(at) return at ~= nil and ns.Travel.Distance(here, at) < E.PASSED end
    for i = #way, via + 1, -1 do
        local w = way[i]
        local there = w.to and (w[1] == map or near(w.to)) or not w.to and near(point(w))
        there = there and (not w[5] or i == via + 1)
        if there then
            way.via = i
            E.Aim(); changed()
            return
        end
    end
    -- At the mouth of a pass or tunnel: now through it.
    local w = way[via + 1]
    if w and w.to and way.mouth ~= w and near(w.at) then way.mouth = w; E.Aim() end
end
-- Close to a door that is higher up, but the way up is still ahead. Only when its last point lies right above the way.
function below(trip)
    local way = trip.way
    return way ~= nil and way.leg == trip.now and way.via < #way and way[#way][5] == true and not A.instance()
end
-- Aim at the first instruction that is somewhere else.
-- Points the waypoint to a place the player clicked, until they are there. The same place again, or nil: back to the route.
function E.Detour(to)
    E.detour = to and not E.Heads(to) and to or nil
    log("waypoint: %s", E.detour and "a place the player chose" or "back to the route")
    E.Aim(); changed()
end
function E.Heads(to) return E.detour ~= nil and to ~= nil and E.detour.at[1] == to.at[1] and ns.Travel.Distance(E.detour.at, to.at) < 5 end
-- Paused: nothing is recommended, and quests and loot are still ticked off. It stays so until the player goes on.
function E.Paused() return char().paused == true end
function E.Pause(on)
    char().paused = on and true or nil
    log(on and "route: paused" or "route: goes on")
    E.detour = nil
    if not on then E.Refresh("play") end
    E.Aim(); changed()
end
function E.Aim()
    local stop = E.route and E.route.stops[1]
    local on = ns.db.profile.waypoint ~= false and not E.Paused()
    local target, final
    local own = E.detour -- the player clicked another place
    if own then target = { kind = "place", name = own.name, at = own.at }
    elseif on and stop and E.trip then target, final = ns.Travel.Target(E.trip, E.flying) end
    -- The last ride goes by the points of the way, and ends where the current action is.
    local zone = own and own.map or final and stop.place.map or nil
    if not own and target and target.kind == "walk" then
        local way, via = {}, 0
        if target == E.trip.legs[E.trip.now] then way, via = E.Way(stop) end
        local w
        for i = via + 1, E.trip.there and 0 or #way do if point(way[i]) then w = way[i]; break end end
        local at, map
        if final then at, map = spot() end
        if w and w.to then
            local through = way.mouth == w
            target, zone = { kind = "walk", name = A.mapName(w[1]) or target.name, at = through and w.to or w.at }, through and w[1] or w.from
        elseif w then target, zone = { kind = "walk", name = target.name and ns.L["Way to %s"]:format(target.name), at = point(w) }, w[1]
        elseif at then target, zone = { kind = "walk", name = target.name, at = at }, map end
    end
    local key = target and ("%d:%d:%d"):format(unpack(target.at)) or nil
    if key == E.aimed then return end
    E.aimed = key
    local api = A.navApi(function(text) if ns.Say then ns.Say(text) end end)
    local had = E.handle
    local native = had and had.kind == "native"
    if had then ns.Nav.Clear(api, had) end
    -- A pin in the game's one slot now is the player's: keep it, to give it back later.
    local pin = ns.Nav.ReadGame(api)
    if pin then E.before = pin elseif not native then E.before = nil end
    E.handle = nil
    if target then
        local map, x, y = ns.Travel.ToMap(target.at, zone)
        -- A place without a name of its own, such as a field with enemies, is called by what to do there.
        local label = target.name
        if not label or label == "" or label == "?" then label = own and ns.L["The place you chose"] or ns.Words.Title(stop, true) end
        if map then E.handle = ns.Nav.Set(api, { 0, label, map, x, y }, ns.db.profile.navigation or "auto") end
        log("waypoint: %s to %s with %s", target.kind, label, E.handle and E.handle.kind or "FAILED: none")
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

-- Which steps the player filtered out by place.
local WHERE = { outside = function(step) return step.inside end, inside = function(step) return not step.leads and not step.inside end }
local function hide() return WHERE[ns.db.profile.where] end
local sign
function E.Hides(step) local f = hide(); return f ~= nil and f(step) or false end
function E.Filtered()
    local show = ns.db.profile.show
    return show[1] == false or show[2] == false or show[3] == false or WHERE[ns.db.profile.where] ~= nil
end
function E.ShowAll()
    ns.db.profile.show, ns.db.profile.where = { true, true, true }, "both"
    E.Refresh("settings"); changed()
end

-- The place of a hand-in is worth keeping: it is right even where the data is not.
-- A quest that leaves the log, handed in or given up, takes the finished actions of its steps along.
function E.Dropped(quest)
    if char().kept then char().kept[quest] = nil end
    for key in pairs(char().parts or {}) do
        for _, q in ipairs((ns.Steps[key] or {}).quests or {}) do if q == quest then char().parts[key] = nil; break end end
    end
end
function E.HandedIn(quest)
    local at = A.position()
    if not A.instance() then char().half = nil end
    E.Dropped(quest)
    if at and not A.instance() and type(quest) == "number" and ns.Quests[quest] then
        shared().handins = shared().handins or {}
        local old = shared().handins[quest]
        if not old or ns.Travel.Distance(old, at) > 60 then shared().handins[quest] = at; E.stale = true end
    end
    E.Refresh("quest turned in")
end

-- This week's dungeon quest, when it is in the log or handed in. After the weekly reset it is neither.
local function weekly()
    for _, week in ipairs(E.Enabled({ key = "weekly", optional = true }) and ns.Weekly or {}) do if A.onQuest(week.quest) or A.questDone(week.quest) then return week.quest end end
end

E.CELL = 4000 -- yards: about a zone away, the rides to the dungeons are compared again
-- What decides which dungeon is best next. While it stays the same, nothing is compared again.
function sign(ask)
    local log, n = ask.log or {}, 0
    local out = { ns.db.profile.where, tostring(ask.complete), tostring(ask.unlock), log.have or 0, log.max or 0, E.net_key, tostring(ns.db.profile.teleports), tostring(A.bindLocation()), tostring(ask.half), tostring(E.week),
        ask.start[1], math.floor(ask.start[2] / E.CELL), math.floor(ask.start[3] / E.CELL) }
    for k, g in ipairs(ask.goals) do
        out[#out + 1] = g.key
        if g.entry.gear then for _, s in ipairs(g.order) do out[#out + 1] = tostring(s.ref) end end -- its steps are numbered anew
        for i, s in ipairs(g.order) do if ask.done[s.id] then n = (n * 31 + k * 1000 + i) % 1000003 end end
    end
    out[#out + 1] = n
    local set = {}
    for key in pairs(ask.skip or {}) do set[#set + 1] = key end
    for key in pairs(ask.locked or {}) do set[#set + 1] = key end
    table.sort(set)
    return table.concat(out, " ") .. " " .. table.concat(set, " ")
end

-- Compares the dungeons that can come next, a little in every frame, once the plan is made. It takes many plans, so it waits
-- for a calm moment and stops when what it compares is no longer true.
-- E.next = { sign, best, base, list, no, now } and now is the one that leads: the best, or the player's own choice.
E.CALM = 5
local function weigh()
    local ask = E.ask
    if ask and A.dead() then return E.Weigh() end -- on the way back to the body
    if E.weighing or not ask or not ns.enabled or A.instance() or E.next and E.next.sign == ask.sign then return end
    E.weighing = true
    local slice, mine = A.millis(), {}
    for k, v in pairs(ask) do mine[k] = v end
    function mine.pause() if A.millis() - slice > E.SLICE then coroutine.yield(); slice = A.millis() end end
    local job = coroutine.create(function()
        local found = ns.Runs.Compare(mine, char().lead)
        for _, v in ipairs(found and found.list or {}) do v.visits = ns.Runs.Visits(v, mine.goals); mine.pause() end
        for _, v in ipairs(found and found.list or {}) do v.route = nil end -- whole routes are large
        return found
    end)
    local function step()
        if not ns.enabled or not E.ask or E.ask.sign ~= ask.sign or A.instance() then E.weighing = nil; E.Weigh(); return end
        if E.running or A.inCombat() or A.dead() then A.after(0.5, step); return end
        slice = A.millis()
        local ok, found = coroutine.resume(job)
        if ok and coroutine.status(job) ~= "dead" then A.after(0, step); return end
        E.weighing = nil
        if not ok then log("FAILED: next dungeon: %s", tostring(found)); E.next = nil; changed(); return end
        E.next = found or {}
        E.next.sign, E.next.log = ask.sign, ask.log
        if E.next.best then
            log("next dungeon: %s, %d visits, usual %d", E.next.best.key, E.next.best.all, E.next.base.all)
            E.Lead(char().next)
        else char().lead, char().next = nil, nil end
        changed()
    end
    step()
end
function E.Weigh()
    if E.calm then return end
    E.calm = true
    A.after(E.next and E.CALM or 1, function() E.calm = nil; weigh() end)
end

-- The dungeon the route leads to next. key: the player's choice, nil for the best one. It holds until that dungeon was visited.
function E.Lead(key)
    local all = E.next
    if not all or not all.best then return end
    local now
    for _, v in ipairs(all.list) do if v.key == key then now = v end end
    char().next = now and key or nil -- one that is not possible any more is forgotten
    now = now or all.best
    if now == all.best then char().next = nil end -- the window calls it the best one, so it follows the best one
    all.now = now
    local old, run = char().lead, now.run
    char().lead = run
    -- The route keeps its current stop, so it can still lead somewhere else when nothing but that changed.
    local first
    for _, stop in ipairs(E.route and E.route.stops or {}) do first = first or stop.place.instance and stop.key end
    if (old and old.key) ~= (run and run.key) or (old and old.full) ~= (run and run.full) or first and first ~= now.key or now.fresh then
        now.fresh = nil
        E.Refresh("run") -- from the prepared order, as it was compared
    end
end
-- How much is done in a dungeon.
local function tally(key)
    local n = 0
    for _, g in ipairs(E.active or {}) do for _, s in ipairs(g.order) do if s.place and s.place.key == key and E.done[s.id] then n = n + 1 end end end
    return n
end
-- Leaving a dungeon ends the run, not a way back to the body. Two dungeons share the door of Blackrock Spire:
-- there the run counts for the one where something got done.
local function left()
    local map = A.instance()
    if map then
        local wing = E.Wing()
        if (E.inside ~= map or E.within ~= wing) and E.active then -- after a reload the first plan has to tell what is done
            E.inside, E.within, E.had = map, wing, {}
            for _, e in ipairs(ns.Runnable) do if e.map == map and (not wing or not wing.of or e == wing) then E.had[#E.had + 1] = { "in:" .. e.key, tally("in:" .. e.key) } end end
        end
        -- Something got done in the other half of the Spire, and nothing here: that is where the player is.
        local other
        for _, had in ipairs(wing and not wing.of and not char().picked and E.had or {}) do
            local more = tally(had[1]) > had[2]
            if had[1] == "in:" .. wing.key then if more then other = nil; break end elseif more then other = had[1] end
        end
        if other then
            char().wing = other:sub(4)
            E.within = E.Wing()
            log("inside: the other half, %s", other)
            E.Refresh("zone")
        end
    elseif E.inside and not A.dead() then
        for _, had in ipairs(E.had) do
            local key = had[1]
            -- The other half does not come next only because its door is here. See E.HandedIn.
            if #E.had > 1 and tally(key) > had[2] and ns.Route.Twins()[key] then char().half = key; E.Refresh("run") end
            if (#E.had == 1 or tally(key) > had[2]) and (char().lead and char().lead.key == key or char().next == key) then
                char().lead, char().next, E.next = nil, nil, nil
                E.Refresh("run")
            end
        end
        E.inside = nil
    end
    if not map and not A.dead() then char().wing, char().picked, E.asking = nil, nil, nil end
end

local function plan(why)
    local slice = A.millis()
    local function pause()
        if A.millis() - slice > E.SLICE then coroutine.yield(); slice = A.millis() end
    end
    local data, lang, db = A.attune()
    E.problem = ns.Chains.Problem(data, lang)
    if E.problem then
        E.route = nil
        log("FAILED: Attune data is %s", E.problem)
        return
    end
    local faction, class = A.faction(), A.class()
    if faction ~= "Alliance" and faction ~= "Horde" then return end
    -- Work on locals and publish at the end: the windows can be opened between two slices.
    local known = E.goals
    local shut, trades = E.Shut()
    E.looked = trades
    local week = weekly()
    if week ~= E.week then log("weekly dungeon quest: %s", tostring(week)) end
    if not known or E.week ~= week or E.data ~= data or E.stale or E.trades ~= trades then
        E.zones = E.zones or A.zones()
        E.stale = nil -- first, so an entrance learned meanwhile counts for the next plan
        local shop, bank = market()
        local gear, entries = ns.Gear.Rows(lang), ns.Instances
        if gear then entries = { unpack(ns.Instances) }; entries[#entries + 1] = ns.Gear.ENTRY end
        known = ns.Chains.Read({ data = data, lang = lang, faction = faction, class = class, entries = entries, gear = gear,
            zones = E.zones, places = ns.Places, shut = shut, weekly = week, earn = char().earn, entrances = shared().entrances, quests = ns.Quests, handins = shared().handins, market = shop, bank = bank, log = log, pause = pause })
        E.data, E.trades, E.week = data, trades, week
    end
    E.gold = {} -- which sums this plan finds in the purse
    E.ticks = {}
    local done = ns.Chains.Finished(known, asker(db), pause)
    for id in pairs(E.ticks) do done[id] = true end -- done by the player while this was looking
    E.goals, E.done = known, done
    local goals = {}
    for _, g in ipairs(E.goals) do
        local on = g.entry.open ~= false and E.Enabled(g.entry)
        if on and (ns.db.profile.show[g.class] ~= false or g.key == char().pin or g.entry.gear) then goals[#goals + 1] = g end
        if g.key == char().pin and (not on or ns.Chains.Complete(g, E.done)) then char().pin = nil end
    end
    if char().pin == ns.Gear.ENTRY.key and not ns.Gear.Rows(lang) then char().pin = nil end -- its last run is gone, and the goal with it
    -- Attunements come before something only while both are left.
    local first, left = ns.Route.PRIORITIES[ns.db.profile.order] or {}, {}
    for _, g in ipairs(goals) do if #g.order > 0 and not ns.Chains.Complete(g, E.done) then left[g.class == 1] = true end end
    local unlock = not char().pin and left[true] and left[false] and first.unlock or nil
    local from = start()
    if not from then return end
    local before = {}
    for i, stop in ipairs(E.route and E.route.stops or {}) do before[i] = stop.key end
    local fresh = E.fresh
    E.fresh = nil
    local ask = { goals = goals, done = E.done, start = from, zone = not A.onTaxi() and not A.instance() and select(2, A.position()) or nil, skip = skipped(), pin = char().pin,
        budget = E.budget, before = not fresh and before or nil, order = ns.Personas.Order(), mine = not fresh and E.mine or nil, shakes = E.SHAKES, complete = first.complete, unlock = unlock, front = ns.Personas.Front(), run = not char().pin and unlock ~= "first" and char().lead or nil, half = char().half, chosen = char().next,
        travel = network(), runs = E.Runs(), log = A.questLog(), clearing = not fresh and E.route and E.route.clearing or nil, onQuest = A.onQuest, inside = A.instance(), wing = E.Wing() and "in:" .. E.Wing().key or nil, locked = ns.Locked(function(item) return (A.inBags(item) or 0) > 0 end), hide = hide(),
        pause = pause }
    local route = ns.Route.Build(ask)
    ask.sign = sign(ask)
    -- The next plan goes on from this route, so it only gets better, and the way ahead stays the same.
    E.mine = not ask.pin and route.keys or nil
    ask.mine = E.mine
    -- What the attunements need decides the next dungeon while they come first, so there is nothing to compare.
    E.ask = route.prepared and not ask.pin and unlock ~= "first" and ask or nil
    if not E.ask then E.next, char().lead, char().next = nil, nil, nil end -- nothing to compare: an old choice does not come back later
    -- Steps of whole types that are switched off count as hidden too, unless a shown goal has them.
    local counted = {}
    for _, g in ipairs(goals) do for _, s in ipairs(g.order) do counted[s.same] = true end end
    for _, g in ipairs(E.goals) do
        if ns.db.profile.show[g.class] == false and g.entry.open ~= false and E.Enabled(g.entry) and not ns.Chains.Complete(g, E.done) then
            local want = ns.Chains.Wanted(g, E.done)
            for _, s in ipairs(g.order) do
                if want[s.id] and s.place and not s.shut and not counted[s.same] then counted[s.same] = true; route.hidden = route.hidden + 1 end
            end
        end
        pause()
    end
    -- The player may have changed the limit while this was planned.
    ns.Route.Fit(route, E.budget)
    E.route, E.planned, E.timed, E.timed_at, E.active = route, from, from, A.now(), goals
    follow()
    log("route (%s): %d stops, %d min, first %s", why, #route.stops, math.floor(route.seconds / 60), route.stops[1] and route.stops[1].key or "none")
end

-- Plans soon. Calls that arrive while a plan runs lead to one more plan after it.
-- A choice the player makes is planned afresh; anything else keeps the current stop unless another is clearly better.
local NOISY = { bags = true, reputation = true, moved = true }
E.QUIET = 5
local CHOICE = { run = true, goals = true, pin = true, skip = true, settings = true, flight = true, earn = true, gear = true, play = true }
function E.Refresh(why)
    E.again = why or "update"
    if CHOICE[why] then E.fresh = true end
    if E.held and E.fresh then local go = E.held; E.held = nil; go() end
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
        -- Every zone below a flight says it is new. Planning from there makes no sense.
        -- A choice counts at once when the place where the flight lands is known.
        if A.onTaxi() then
            takeOff()
            if not E.fresh or not E.flying then E.landing = true; return end
        end
        E.running, E.last_plan = true, A.now()
        local reason = E.again
        E.again = nil
        local job, choice = coroutine.create(plan), E.fresh
        local function step()
            if not ns.enabled then E.running = nil; return end
            -- A fight stops the work where it is, unless the player asked for this plan or a newer one.
            if A.inCombat() and not choice and not E.fresh then E.held = step; return end
            local ok, err = coroutine.resume(job, reason)
            if ok and coroutine.status(job) ~= "dead" then A.after(0, step); return end
            E.running = nil
            if not ok then log("FAILED: route: %s", tostring(err)); E.failed = tostring(err) else E.failed = nil end
            if ok then E.Aim() end
            changed()
            if E.again then E.Refresh(E.again) else E.Weigh() end
        end
        step()
    end)
end

-- Whether the player is offered a quest for a trade. One in the quest log or done was offered, whatever the game says about the trade.
local function offered(ref, trade)
    if A.onQuest(ref) or A.questDone(ref) then return true end
    if (A.skill(trade.line, trade.book) or 0) < trade.rank or trade.spell and not A.knows(trade.spell) then return false end
    for _, spell in ipairs(trade.never or {}) do if A.knows(spell) then return false end end
    return true
end
-- Puts earning a reputation on the route, or takes it off again.
function E.Earn(faction, on)
    char().earn = char().earn or {}
    char().earn[faction] = on or nil
    E.stale = true
    E.Refresh("earn")
end
-- The quests for a trade that this player is not offered, and the same as text, to see a change.
function E.Shut()
    local shut, list = {}, {}
    for ref, trade in pairs(ns.Trades) do
        if not offered(ref, trade) then shut[ref] = true; list[#list + 1] = ref end
    end
    table.sort(list)
    return shut, table.concat(list, " ")
end
-- Spells change often, and can come after the login. Only a trade that opens or closes a quest matters, also to a plan that is running.
local function trade()
    if E.looked and select(2, E.Shut()) ~= E.looked then E.Refresh("trade") end
end

function E.Step(id)
    for _, g in ipairs(E.active or {}) do if g.steps[id] then return g.steps[id] end end
end

-- Steps with several actions, see W.Parts. What the player ticked or the game proved is kept for the character.
-- What was done inside a dungeon counts until that run is over: the next one starts anew.
local function called(step) return step.type .. ":" .. step.ref end
function E.PartDone(step)
    local part, kept = step.part, (char().parts or {})[called(step)]
    if kept and kept[step.nth] ~= nil then return kept[step.nth] end
    if part.item then return (A.itemCount(part.item) or 0) >= (part.count or 1) end
    if part.taken then return A.onQuest(part.taken) == true end
    for _, q in ipairs(part.goal and part.quests or {}) do
        local done = A.onQuest(q) and A.goal(q, part.goal, part.no)
        if done ~= nil and done ~= false then return true end
    end
    -- A kill is only enough when nothing has to be looted.
    for _, id in ipairs(not part.goal and part.boss or {}) do if (char().slain or {})[id] then return true end end
    return false
end
-- Whether an action was done on this run, and not before it. Without a run that was seen from its start, nobody knows.
local function single(step) return step.type .. ":" .. tostring(step.ref) .. "#" .. (step.nth or 1) end
function E.ThisRun(step) local run = char().run; return run ~= nil and run.had ~= nil and A.instance() == run.map and not run.had[single(step)] end
-- Whether nothing has to come before a step any more.
function E.Open(step)
    for _, g in ipairs(E.goals or {}) do if g.steps[step.id] then return ns.Chains.Ready(g, g.steps[step.id], E.done) end end
    return true
end
function E.Mark(step, on)
    if step.way == "in" then
        if E.trip then E.trip.entered = on end
        changed()
        return
    elseif step.way then
        local way = E.trip and E.trip.way
        if way and way.leg == step.leg then way.via = on and step.way or step.way - 1 end
        E.Aim(); changed()
        return
    end
    local all = char().parts or {}
    char().parts = all
    local kept = all[called(step)] or { inside = step.place ~= nil and step.place.instance ~= nil }
    all[called(step)] = kept
    kept[step.nth] = on
    A.after(0, function() if ns.enabled then E.Aim() end end)
    -- In a fixed order a later part proves the earlier ones, so taking one back takes the later ones back too.
    if not on and not step.loose then for i = step.nth + 1, step.parts do kept[i] = false end end
    changed()
end
local function forget(test) for key, kept in pairs(char().parts or {}) do if test(key, kept) then char().parts[key] = nil end end end

-- A run that ended counts for a dungeon when most of what the route wanted there is done.
local TALK = { ["Pick Up"] = true, ["Turn In"] = true }
local function ran(run)
    if run.began < (shared().cleared or 0) then return end
    local tally, keys = {}, {}
    for _, e in ipairs(ns.Runnable) do if e.map == run.map then keys[#keys + 1] = e.key end end
    for id, key in pairs(run.steps or {}) do
        local t = tally[key] or { 0, 0 }
        tally[key] = t
        t[1], t[2] = t[1] + (run.done[id] and 1 or 0), t[2] + 1
    end
    -- What the player said counts. Two parts in one run cannot be told apart.
    if run.part then keys, tally = { run.part }, { [run.part] = tally[run.part] } end
    local key = run.part ~= "" and N.Which(run, tally, keys) or nil
    log("run: %s, %d min, %d bosses%s", key or tostring(keys[1]), run.secs / 60, run.bosses, key and "" or ", not counted")
    if key then times("runs")[key] = N.Add(times("runs")[key] or {}, run.secs); E.Refresh("times") end
end
local function watchRun()
    local run, over = N.Run(char().run, A.instance(), time(), A.afk(), A.dead())
    char().run = run
    if over then -- first, so what is left of it does not count as done on a new run
        char().slain = nil
        forget(function(_, kept) return kept.inside end)
        ran(over)
        -- Going in for a moment is no run.
        local one, more
        for _, e in ipairs(ns.Runnable) do if e.map == over.map then one, more = more == nil and e or nil, true end end
        local key = over.wing or one and one.key
        if key and over.secs >= N.RUN[1] then ns.Gear.Ran(key, over.seen or over.tick) end
    end
    if run and A.instance() == run.map then run.seen, run.wing = time(), E.Wing() and E.Wing().key or run.wing end
    local part = run and A.instance() == run.map and char().picked
    -- Another answer before anything is done corrects the first one. After that it is a second part.
    if part and run.part ~= part then run.part = (not run.part or run.bosses == 0 and next(run.done or {}) == nil) and part or "" end
    if run and not run.steps and E.route then
        run.steps, run.done, run.had = {}, {}, {}
        for _, stop in ipairs(E.route.stops) do
            local dungeon = stop.place.instance
            for _, step in ipairs(dungeon and dungeon.map == run.map and stop.steps or {}) do
                for _, p in ipairs(ns.Words.Parts(step)) do if p.finished then run.had[single(p)] = true end end
            end
            for _, step in ipairs(E.trip and E.trip.key == stop.key and E.trip.steps or {}) do
                if E.done[step.id] then for _, p in ipairs(ns.Words.Parts(step)) do run.had[single(p)] = true end end
            end
            for _, id in ipairs(dungeon and dungeon.map == run.map and stop.ids or {}) do
                local step = E.Step(id)
                if step and not TALK[step.type] and step.attune ~= "gear" then run.steps[id] = dungeon.key end
            end
        end
    end
    -- What is done is noted in the dungeon and right after leaving it. Later a hand-in takes the items away.
    if run and run.steps and (run.out or 0) <= 2 * E.TICK then
        local ask = asker(select(3, A.attune()))
        for id in pairs(run.steps) do
            local step = not run.done[id] and E.Step(id)
            if step and (E.done[id] or ask(step)) then run.done[id] = true end
        end
    end
end

local function landed()
    E.flying, E.landing, char().flight = nil, nil, nil
    E.Refresh("landed")
end
-- Control over the character goes at takeoff and comes back on landing, a moment before or after the game says so.
-- Being stunned does the same, so the flight itself is asked for.
function E.Air()
    local function look()
        if not ns.enabled then return end
        if A.onTaxi() then takeOff(); E.landing = true
        elseif E.landing then landed() end
    end
    A.after(0.3, look); A.after(1.5, look)
end

local learnInn
function E.Tick()
    if not ns.enabled then return end
    A.after(E.TICK, E.Tick)
    learnInn()
    local gone, here = math.min(A.now() - (E.ticked or A.now()), 2 * E.TICK), A.position()
    E.ticked, E.seen = A.now(), here or E.seen
    watchRun(); left()
    if A.onTaxi() then E.spot = nil; takeOff(); E.landing = true; return end
    E.flying = nil
    -- Chosen, but never taken off.
    -- Right after a login the game may not yet say that the player is in the air.
    if char().flight and not E.landing and time() - char().flight.at > 15 and A.now() - (E.began or 0) > 15 then char().flight = nil end
    local step = here and E.spot and ns.Travel.Distance(here, E.spot) or 0
    if step > 10 and step < E.JUMP then E.moved = (E.moved or 0) + gone end
    E.spot = here
    if E.landing then landed() end
    local speed = A.mountSpeed()
    if speed and speed ~= char().speed then char().speed = speed end
    if A.busy() then return end
    for _, s in pairs(char().skip or {}) do
        if s.till and s.till <= time() then E.Refresh("skip"); break end
    end
    if E.detour and here and ns.Travel.Distance(here, E.detour.at) < E.PASSED then E.Detour() end
    -- For what no event tells: a dock has no one to talk to, and Attune marks kills and talks itself.
    E.Arrive(); E.Check()
    -- Mother's Milk wears off: then her step is open again.
    local ill = false
    for _, q in pairs(ns.Poisons) do ill = ill or A.onQuest(q) == true and A.suffers(A.questName(q)) == true end
    if E.ill ~= nil and E.ill ~= ill then E.Refresh("poison") end
    E.ill = ill
    local at = A.position()
    if not at then return end
    -- A teleport or a landing shows as one big step between two looks.
    local jumped = E.last and ns.Travel.Distance(E.last, at) > E.JUMP
    E.last = at
    local far = E.planned and ns.Travel.Distance(at, E.planned) or math.huge
    if not E.planned or jumped or far > E.FAR and A.now() - (E.last_plan or 0) > E.REST then E.Refresh("moved")
    elseif E.route and not E.running and (ns.Travel.Distance(at, E.timed) > E.MOVED or A.now() - (E.timed_at or 0) > E.AGE) then
        E.Retime(at)
        log("route times: refreshed after moving")
        E.Aim(); changed()
    end
end

-- Ticks what is done at the current stop at once. The new plan follows.
function E.Check()
    if E.route and weekly() ~= E.week then E.Refresh("weekly") end -- no event tells of the weekly reset
    local stop = E.route and E.route.stops[1]
    if not stop or not E.done then return end
    local ask, done = asker(select(3, A.attune())), nil
    for _, id in ipairs(stop.ids or {}) do
        local step = E.Step(id)
        if step and not E.done[id] and ask(step) then
            -- A new table: a plan under way and the kept results belong to the old one.
            if not done then done = {}; for k, v in pairs(E.done) do done[k] = v end end
            done[id] = true
            if E.ticks then E.ticks[id] = true end
        end
    end
    if done then E.done = done; changed(); E.Refresh("progress"); return end
    -- One action of a step is done: the next one has a point and a name of its own.
    local now = { stop.key }
    for _, step in ipairs(stop.steps) do for _, p in ipairs(ns.Words.Parts(step)) do if p.finished then now[#now + 1] = p.id .. ":" .. p.nth end end end
    now = table.concat(now, " ")
    local moved = E.parted and E.parted ~= now
    E.parted = now
    if moved then E.Aim(); changed() end
end
-- Several events come with one deed, some before the game has counted it.
function E.Soon()
    if E.checking then return end
    E.checking = true
    A.after(0.2, function() E.checking = nil; if ns.enabled then E.Check() end end)
end

E.CLOSE = 60 -- yards from which it is worth a look whether the player has arrived
-- Is the walk of the trip over? who: the person the player talks to, "fly" at an open flight map, "market" at the auction house.
-- Meeting them proves it. Otherwise the distance decides.
function E.Arrive(who)
    local trip, stop, here, map = E.trip, E.route and E.route.stops[1], A.position()
    local leg = trip and trip.legs[trip.now]
    if not leg or not stop or not here or A.onTaxi() then return end
    -- New times cost more than a tick. A teleport is for E.Tick, which plans again.
    local calm = not E.running and not A.inCombat() and not (E.last and ns.Travel.Distance(E.last, here) > E.JUMP)
    -- Walked off from the person without taking the ride or the quest: the walk comes back.
    if trip.met and ns.Travel.Distance(trip.met, here) >= ns.Travel.STAY then
        if calm then E.last = here; E.Retime(here); E.Aim(); changed() end
        return
    end
    if who == "fly" and leg.kind == "fly" then trip.met = here end -- the trip began beside the flight master
    if leg.kind ~= "walk" or trip.there then return end
    local far, final = ns.Travel.Distance(here, leg.at), trip.now == #trip.legs
    pass(stop, here, map)
    if final then
        local at = spot()
        if at then trip.wide = true; if ns.Travel.Distance(here, at) < E.CLOSE then who, far = ns.Words.Name(stop) or "spot", 0 end end
    end
    local met = who and far < ns.Travel.ARRIVED and (who == "fly" and leg.to == "fly"
        or final and (who == "market" and stop.place.market or who == "bank" and stop.place.bank or who == ns.Words.Name(stop) or who == "spot"))
    if met then
        trip.met = here
        if final then trip.there = true else trip.now, trip.since = trip.now + 1, A.now() end
        measure()
    elseif far < E.CLOSE and calm then
        E.last = here
        E.Retime(here)
    else return end
    E.Aim(); changed()
end

-- New times for the same order, from where the player is and with the cooldowns as they are now.
function E.Retime(at)
    if not at then return end
    E.timed, E.timed_at = at, A.now()
    ns.Route.Time(E.route, network(), at, E.budget)
    follow()
end

-- Whether a spot can be the entrance. A confirmed one needs no lesson. Whoever was summoned comes from elsewhere: too far from the expected spot.
local function teaches(e, spot)
    local at = e.at
    if not at then return true end
    return e.near and at[1] == spot[1] and (at[2] - spot[2]) ^ 2 + (at[3] - spot[3]) ^ 2 <= 500 ^ 2 or false
end
-- Entrances saved before the addon knew better.
function E.Forget()
    local known = shared().entrances or {}
    for _, e in ipairs(ns.Instances) do if known[e.map] and not teaches(e, known[e.map]) then known[e.map] = nil end end
end
function E.Entered()
    local map = A.instance()
    door()
    changed() -- the tracker can look different inside, also while a plan has to wait
    -- The last place outside is the entrance. Learn it once for places the client's data leaves blank.
    if map and E.last then
        for _, e in ipairs(ns.Instances) do
            if e.map == map and teaches(e, E.last) then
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
    A.onFlight(E.Chosen)
    local known = A.flightPoints()
    if not known then return end
    local mine, count = char().flights or {}, 0
    for id in pairs(known) do if not mine[id] then mine[id], count = true, count + 1 end end
    char().flights = mine
    log("flight points: %d new", count)
    if count > 0 then E.Refresh("flights") end
end

-- The game names the inn but not its place. Standing there once is enough.
function learnInn()
    local name = A.bindLocation()
    if name and not (shared().inns and shared().inns[name]) and A.standsIn(name) then E.Bound() end
end
function E.Bound()
    local name, at = A.bindLocation(), A.position()
    if name and at then
        shared().inns = shared().inns or {}
        shared().inns[name] = at
        E.stale = true -- the auction house may be another one now
        E.Refresh("inn")
    end
end

function E.Start()
    A.onError = function(name, err) log("FAILED: %s: %s", name, err) end
    -- A pin of ours that outlived a reload is still ours.
    E.handle, E.before = char().mine, char().before
    N.Resume(char().run, time())
    E.Forget()
    E.began = A.now()
    E.Tick()
    E.Refresh("login")
end

function E.Stop()
    local api, had = A.navApi(function() end), E.handle
    if had then ns.Nav.Clear(api, had) end
    E.handle, E.aimed, E.detour = nil, nil, nil
    E.Keep(api, had and had.kind == "native")
end

E.events = {
    PLAYER_ENTERING_WORLD = E.Entered, ZONE_CHANGED_NEW_AREA = E.Entered, TAXIMAP_OPENED = function() E.Flights(); E.Arrive("fly") end, HEARTHSTONE_BOUND = E.Bound,
    PLAYER_CONTROL_LOST = E.Air, PLAYER_CONTROL_GAINED = E.Air,
    SPELLS_CHANGED = trade, SKILL_LINES_CHANGED = trade,
    UI_SCALE_CHANGED = function() ns.UI.Rescaled() end, DISPLAY_SIZE_CHANGED = function() ns.UI.Rescaled() end,
    QUEST_ACCEPTED = function() E.Soon(); E.Refresh("quest accepted") end, QUEST_TURNED_IN = function(_, quest) E.Soon(); E.HandedIn(quest) end,
    QUEST_REMOVED = function(_, quest) E.Dropped(quest); E.Refresh("quest removed") end, UNIT_QUEST_LOG_CHANGED = function(_, unit) if unit == "player" then E.Soon() end end,
    ZONE_CHANGED = function() E.Arrive() end, ZONE_CHANGED_INDOORS = function() E.Arrive() end,
    AUCTION_HOUSE_SHOW = function() E.Arrive("market") end, GOSSIP_CLOSED = E.Soon, PLAYER_LEVEL_UP = function() E.Refresh("level") end,
    ENCOUNTER_END = function(_, id, _, _, _, success)
        if success ~= 1 then return end
        if char().run then char().run.bosses = char().run.bosses + 1 end
        if A.open(id) then char().slain = char().slain or {}; char().slain[id] = true; changed() end
    end,
    PLAYER_REGEN_ENABLED = function()
        if E.held then local go = E.held; E.held = nil; go() end
        if E.late then E.late = nil; E.Refresh("after combat") end
        ns.Target.Update()
    end,
    -- Money changes with every coin. Only a sum that a quest waits for matters.
    PLAYER_MONEY = function()
        ns.UI.Coins()
        local have = A.money() or 0
        for sum, enough in pairs(E.gold or {}) do if (have >= sum) ~= enough then return E.Refresh("gold") end end
    end,
    -- The game loads item names when they are first asked for.
    GET_ITEM_INFO_RECEIVED = function(_, item)
        local named = ns.Goods[item] or ns.Gear.Named(item) or ns.Words.Named(item)
        for _, e in ipairs(ns.Runnable) do named = named or e.pass and e.pass.item == item end
        if named then ns.UI.Refresh() end
    end,
    BAG_UPDATE_DELAYED = function() ns.Gear.Got(); E.Soon(); E.Refresh("bags") end, UPDATE_FACTION = function() E.Refresh("reputation") end,
}
-- Every way to talk to someone.
for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "MERCHANT_SHOW" }) do
    E.events[event] = function() E.Arrive(A.talkingTo()) end
end
E.events.BANKFRAME_OPENED = function() E.Arrive("bank") end
