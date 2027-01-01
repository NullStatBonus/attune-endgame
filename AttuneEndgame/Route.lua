-- Orders the open steps into stops. Plain Lua, no game calls.
-- Greedy choice first, then the next stops are improved by moving them around. An estimate, not a proof.
local _, ns = ...
local R = {}
ns.Route = R

R.WORK = { Quest = 60, Work = 480, ["Pick Up"] = 30, ["Turn In"] = 30, Interact = 30, Click = 30, Kill = 480, Item = 480, Earn = 480 }
R.WAIT = 2700 -- the price of entering a dungeon while more of its quests can still be collected
R.PIN = 100000
R.CLASS = 50000 -- attunements first, then dungeon quests, then raid quests
R.DETOUR = 300 -- less important stops may still come first when all of them together cost no more than this on the way
R.SLACK = 150 -- seconds more for the stop the player is already on the way to
R.FULL = 7200 -- the price of a stop that puts more quests in the log than it holds
R.VISIT = 1800 -- only talking to someone inside a dungeon is no full run
R.STOPS, R.WINDOW, R.STICKY = 60, 9, 300
R.SPARE = 5 -- with fewer free places in the quest log, quests outside do not hold up a dungeon: collecting them all would cost more runs
-- STICKY: seconds the route may be longer to keep the order the player saw, at most a tenth of the route for the current stop.
-- KEEP: the same for keeping the whole order.
-- HERE: seconds within which the player is at a stop. NEAR: a current stop this close is not left for another.
-- AT: seconds within which someone is right in front of the player.
R.HERE, R.NEAR, R.KEEP, R.AT = 10, 60, 900, 3
-- A prepared order leads until HOLES steps are done out of turn and a share of LEAD is done. Then what is near counts more:
-- a place in the order is worth PACE seconds, and one second from a share of LATE on.
R.HOLES, R.LEAD, R.LATE, R.PACE = 30, 0.55, 0.65, 5
R.ROOM, R.RUN = 2, 3600 -- a full quest log is cleared until this many places are free; the price of a dungeon run on the way there
R.WHOLE = 1000 -- a prepared route is planned to its end, or nobody can say what it costs. The windows get the first STOPS of it.
R.SAVE = 60 -- seconds a later stop of a prepared order has to save to come before others
R.FREE = 8 -- free places in the quest log from which on a quest at hand is taken when its turn is near
local Chains = ns.Chains

-- Two dungeons behind one door, by stop key: { ["in:lbrs"] = "in:ubrs", ["in:ubrs"] = "in:lbrs" }. Each is a run of its own.
-- Going from one to the other costs no travel, so without a rule the planner would always do them in one go (#116).
local twins
function R.Twins()
    if twins then return twins end
    local maps = {}
    twins = {}
    for _, e in ipairs(ns.Instances) do
        local other = e.map and maps[e.map]
        if other then twins["in:" .. other], twins["in:" .. e.key] = "in:" .. e.key, "in:" .. other end
        if e.map then maps[e.map] = e.key end
    end
    return twins
end

-- What each goal has open, kept with the done table it was worked out for.
local seen = setmetatable({}, { __mode = "k" })
local function copy(t)
    local out, known = {}, {}
    for k, v in pairs(t) do out[k] = v end
    for k, v in pairs(seen[t] or {}) do known[k] = v end
    seen[out] = known
    return out
end

-- Marks what fits the travel time the player has.
-- route.over = the first stop of the session that needs more quests than the log holds, or nil.
function R.Fit(route, budget)
    local log = route.log
    local load = log and log.have or 0
    route.over, route.peak = nil, load
    for _, stop in ipairs(route.stops) do
        stop.beyond = budget ~= nil and stop.road > budget
        stop.load = load + (stop.peak or 0) -- the most the log holds during this stop
        load = load + (stop.net or 0)
        if not stop.beyond then
            route.peak = math.max(route.peak, stop.load)
            if log and log.max and stop.load > log.max and not route.over then route.over = stop end
        end
    end
end

-- Instructions and times for the stops in their order, from a place.
-- stop.road and route.seconds are travel alone: how long quests and unknown runs take is a guess, good enough to choose an order and no more.
function R.Time(route, travel, start, budget, pause)
    local state, at, road = travel.State(), start, 0
    for i, stop in ipairs(route.stops) do
        stop.number = i
        stop.legs = travel.Legs(at, stop.place.at, stop.place.name, state)
        stop.travel = travel.Go(at, stop.place.at, state)
        -- How long is left to wait after an earlier stop depends on how long that stop takes. Only the first wait is known.
        local wait = i > 1 and stop.legs[1]
        if wait and wait.kind == "wait" then wait.guess = true; stop.travel = stop.travel - wait.secs end
        state.clock = state.clock + stop.work -- cooldowns run on during quests and dungeons
        road = road + stop.travel
        stop.road = road
        at = stop.place.at
        if pause then pause() end
    end
    route.seconds = road
    R.Fit(route, budget)
end

-- A prepared order of Data/Orders.lua as a list of step.same. The last one is kept.
local KINDS = { P = "Pick Up", T = "Turn In", W = "Work", Q = "Quest", I = "Item", K = "Kill", A = "Interact" }
local packed, unpacked
function R.Order(text)
    if text and text ~= packed then
        packed, unpacked = text, {}
        for kind, ref in text:gmatch("(%u)(%d+)") do unpacked[#unpacked + 1] = KINDS[kind] .. ":" .. ref .. ":" end
    end
    return text and unpacked
end

-- What comes first, by name: the setting "order". complete: the fewest dungeon runs, entered with every quest. unlock: how soon the last attunement or key is done:
-- "first" before all else, "then" only between routes with as few runs. The least time always decides last.
R.PRIORITIES = { short = {}, complete = { complete = true }, attunements = { unlock = "first" }, ["complete-attunements"] = { complete = true, unlock = "then" }, ["attunements-complete"] = { complete = true, unlock = "first" } }

-- o: goals (enabled only), done, travel, start, unlock = see R.PRIORITIES, skip = { [step.same] = true }, pin = goal key, before = { stop keys in the order the player saw }, budget = seconds,
--    log = { have, max } quests in the log now and at most, onQuest = function(quest) true when it is in the log, hide = function(step) true for a step the player filtered out
--    order = the prepared order: a list of step.same, from Orders.lua. Without it the live planner decides alone.
--    pause = function called between units of work (a coroutine yield keeps the game smooth)
function R.Build(o)
    local pause = o.pause or function() end
    local skip = o.skip or {}
    o.travel.Slice(pause)
    local twins = R.Twins()
    -- Whether a stop is the other half of the run right before it. last: a stop, or nil for the start.
    local function apart(key, last)
        local half = last and last.key or not last and (o.inside and o.wing or not o.inside and o.half) or nil
        return half ~= nil and twins[key] == half
    end

    -- Which dungeons a step leads into, without going through another dungeon first. Kept with the goal.
    local feeds = {}
    for _, goal in ipairs(o.goals) do
        if not goal.feeds then
            goal.feeds = {}
            local function lead(id, key)
                local step = goal.steps[id]
                local into = goal.feeds[id] or {}
                if not step or into[key] or step.place and step.place.instance then return end
                into[key] = true
                goal.feeds[id] = into
                for _, need in ipairs(step.needs) do lead(need, key) end
                for _, need in ipairs(step.also or {}) do lead(need, key) end
            end
            for _, step in ipairs(goal.order) do
                if step.place and step.place.instance then
                    for _, need in ipairs(step.needs) do lead(need, step.place.key) end
                    for _, need in ipairs(step.also or {}) do lead(need, step.place.key) end
                end
            end
            pause()
        end
        for id, into in pairs(goal.feeds) do feeds[id] = into end
    end
    local function leads(stop, key)
        for _, id in ipairs(stop.ids) do if feeds[id] and feeds[id][key] then return true end end
    end
    -- The dungeons that are entered with every quest that can be had: all of them, or those of the goal the player put first.
    local target
    local aims = {} -- the stops of the goal put first
    for _, goal in ipairs(o.goals) do if o.pin and goal.key == o.pin then target = goal.entry end end
    local function whole(p) return p.instance and (o.complete or target ~= nil and (p.instance == target or p.instance.of == target)) or false end
    for _, goal in ipairs(target and o.goals or {}) do for _, s in ipairs(goal.order) do if s.place and whole(s.place) and (s.place.instance == target or s.place.instance.of == target) then aims[s.place.key] = true end end end
    -- unlock: attunements and keys come before the rest, see R.PRIORITIES. lift: the order is filled with their steps first.
    local unlock, lift, opening, keyed = not o.pin and o.unlock or nil, false, {}, {}
    for _, goal in ipairs(unlock and o.goals or {}) do
        if (goal.class or Chains.Class(goal.entry)) == 1 then
            opening[goal.key] = true
            for _, s in ipairs(goal.order) do if s.place and s.place.instance and not o.done[s.id] then keyed[s.place.key] = true end end
        end
    end
    local function opens(stop) for key in pairs(stop.goals) do if opening[key] then return true end end end
    local taken = {}
    local function onQuest(quest)
        if taken[quest] == nil then taken[quest] = o.onQuest ~= nil and o.onQuest(quest) == true end
        return taken[quest]
    end

    -- Every open, routable step at this point, grouped into stops by place.
    local function ready(goal, done)
        local out = {}
        -- A finished chain asks for nothing more, such as the other two ways into Naxxramas.
        if Chains.Complete(goal, done) then return out end
        local want = Chains.Wanted(goal, done)
        for _, step in ipairs(goal.order) do
            if want[step.id] and step.type ~= "Spacer" and step.type ~= "End" and (Chains.Ready(goal, step, done) or step.shut and goal.class == 1) then out[#out + 1] = step end
        end
        pause()
        return out
    end
    local hidden, held = {}, {}
    local room = o.log and o.log.max
    local function full(load, stop) return room and stop.peak > 0 and load + stop.peak > room end
    local function skipped(step) return skip[step.same] or step.old and skip[step.old] end
    local function open(done, only)
        local stops, list, gates = {}, {}, {}
        local known = seen[done]
        if not known then known = {}; seen[done] = known end
        for _, goal in ipairs(o.goals) do
            if not known[goal.key] then known[goal.key] = ready(goal, done) end
            for _, step in ipairs(known[goal.key]) do
                do
                    if o.hide and o.hide(step) then
                        hidden[step.same] = true
                        if (goal.class or Chains.Class(goal.entry)) == 1 then held[goal.key] = goal end
                    elseif Chains.GATE[step.type] or step.type == "Attune" or step.shut or not step.place or not step.place.at or skipped(step) then
                        gates[#gates + 1] = { goal = goal, step = step, skipped = skipped(step) }
                    elseif not only or only[step.id] then
                        local key = step.place.key
                        local stop = stops[key]
                        if not stop then
                            stop = { key = key, place = step.place, steps = {}, goals = {}, seen = {}, serves = {}, work = 0, net = 0, quick = 0, rank = 9 }
                            stops[key] = stop
                            list[#list + 1] = stop
                        end
                        if not stop.goals[goal.key] then
                            stop.goals[goal.key] = true
                            stop.goalCount = (stop.goalCount or 0) + 1
                            local class = goal.class or Chains.Class(goal.entry)
                            -- front: the goal a persona is about, for the live planner. It changes places with the attunements.
                            if o.front then class = goal.key == o.front and 1 or math.max(class, 2) end
                            stop.rank = math.min(stop.rank, class)
                        end
                        stop.ids = stop.ids or {}
                        stop.ids[#stop.ids + 1] = step.id
                        if not stop.seen[step.same] then
                            stop.seen[step.same] = true
                            -- Hand in before accepting, so the log has room.
                            stop.ends = (stop.ends or 0) + (step.type == "Turn In" and 1 or 0)
                            table.insert(stop.steps, step.type == "Turn In" and stop.ends or #stop.steps + 1, step)
                            if step.type == "Quest" and not onQuest(step.ref) then stop.quick = 1 end
                            stop.work = stop.work + (step.goods and 60 or R.WORK[step.type] or 60)
                            stop.net = stop.net + (step.type == "Pick Up" and 1 or step.type == "Turn In" and -1
                                or step.type == "Quest" and onQuest(step.ref) and -1 or 0)
                            stop.talk = stop.talk ~= false and (step.type == "Pick Up" or step.type == "Turn In")
                        end
                        stop.serves[step.same] = stop.serves[step.same] or {}
                        stop.serves[step.same][goal.key] = true
                        if step.place.approximate then stop.approximate = true end
                    end
                end
            end
        end
        for _, stop in ipairs(list) do
            stop.peak = math.max(0, stop.net + stop.quick)
            if stop.place.instance then
                local own = o.runs and o.runs[stop.place.instance.key] -- { seconds, how many runs }
                stop.work = own and own[1] or (stop.place.instance.minutes or 60) * 60
                stop.runs = own and not stop.talk and own[2] or nil
                if stop.talk then stop.work = math.min(stop.work, R.VISIT) end
            end
        end
        table.sort(list, function(a, b) return a.key < b.key end)
        return list, stops, gates
    end

    local at, owner = {}, {}
    for _, goal in ipairs(o.goals) do for _, step in ipairs(goal.order) do at[step.id] = step.place and step.place.key; owner[step.id] = goal end end
    local function finish(done, stop)
        for _, id in ipairs(stop.ids) do done[id] = true end
        for key in pairs(stop.goals) do if seen[done] then seen[done][key] = nil end end
    end

    -- The free places in the quest log that one visit to a dungeon needs. Nobody knows in which order the group gets around in there,
    -- so the worst one counts: every quest is taken as soon as it is there, and what gives a place back comes as late as it can.
    local function entry(done, key)
        local ahead, load, top, took = copy(done), 0, 0, {}
        -- How many other quests inside wait for this step.
        local function opens(goal, id)
            local n = 0
            for _, s in ipairs(goal.order) do
                if s.place and s.place.key == key and (s.type == "Pick Up" or s.type == "Quest") and not onQuest(s.ref) then
                    for _, list in ipairs({ s.needs, s.also or {} }) do for _, need in ipairs(list) do if need == id then n = n + 1 end end end
                end
            end
            return n
        end
        for _ = 1, 60 do
            local last, opener, moved = nil, 0, false
            for _, goal in ipairs(o.goals) do
                local known, here = seen[ahead], false
                if not known[goal.key] then known[goal.key] = ready(goal, ahead) end
                for _, s in ipairs(known[goal.key]) do
                    if s.place and s.place.key == key and not ahead[s.id] and not s.shut and not Chains.GATE[s.type] and not skipped(s) and not (o.hide and o.hide(s)) then
                        if s.type == "Turn In" or s.type == "Quest" then
                            -- First what takes a place for a moment, then the hand-in that most others wait for.
                            local turn = s.type == "Quest" and not onQuest(s.ref) and math.huge or opens(goal, s.id)
                            if not last or turn > opener then last, opener = s, turn end
                        else
                            if s.type == "Pick Up" and not onQuest(s.ref) and not took[s.ref] then took[s.ref] = true; load = load + 1 end
                            ahead[s.id], here, moved = true, true, true
                        end
                    end
                end
                if here then known[goal.key] = nil end
            end
            top = math.max(top, load)
            if not moved then
                if not last then break end
                -- A quest that is taken and handed in at one place needs a place for a moment.
                if last.type == "Quest" and not onQuest(last.ref) then top = math.max(top, load + 1) else load = load - 1 end
                -- Two goals can share the quest: it is handed in once.
                for id, goal in pairs(owner) do
                    if goal.steps[id].same == last.same then ahead[id] = true; seen[ahead][goal.key] = nil end
                end
            end
            pause()
        end
        return top
    end

    -- Does more work for this dungeon open up if everything outside it is done first?
    local all = {} -- [stop, with how much of it is done] = its steps once everything outside is done
    local function early(done, stop)
        if not stop.place.instance then return false end
        local had = 0
        for id in pairs(done) do if at[id] == stop.key then had = had + 1 end end
        local name = stop.key .. ":" .. had
        if all[name] then return all[name] > #stop.ids end
        local ahead = copy(done)
        for _ = 1, 40 do
            local list, moved = open(ahead), false
            for _, other in ipairs(list) do
                if other.key ~= stop.key then finish(ahead, other); moved = true end
            end
            pause()
            if not moved then break end
        end
        local _, later = open(ahead)
        all[name] = later[stop.key] and #later[stop.key].ids or 0
        return all[name] > #stop.ids
    end

    -- Whether a place has open steps. The short form of open().
    local function here(done, key)
        local known = seen[done]
        for _, goal in ipairs(o.goals) do
            if not known[goal.key] then known[goal.key] = ready(goal, done) end
            for _, step in ipairs(known[goal.key]) do if step.place and step.place.key == key then return true end end
        end
    end

    -- Does the steps of a stop, one after another. False when one of them cannot be done yet.
    local function serve(done, stop)
        local left = stop.ids
        while #left > 0 do
            local later = {}
            for _, id in ipairs(left) do
                if not done[id] then
                    if Chains.Ready(owner[id], owner[id].steps[id], done) then done[id] = true else later[#later + 1] = id end
                end
            end
            if #later == #left then return false end
            left = later
        end
        return true
    end

    -- A second visit straight after the first is the same stop.
    local function merge(last, stop)
        last.peak = math.max(last.peak, last.net + stop.peak)
        for _, id in ipairs(stop.ids) do last.ids[#last.ids + 1] = id end
        for _, step in ipairs(stop.steps) do 
            last.steps[#last.steps + 1] = step
            local serves = last.serves[step.same] or {}
            for key in pairs(stop.serves[step.same]) do serves[key] = true end
            last.serves[step.same] = serves
        end
        for key in pairs(stop.goals) do if not last.goals[key] then last.goals[key] = true; last.goalCount = last.goalCount + 1 end end
        last.work = last.place.instance and math.max(last.work, stop.work) or last.work + stop.work
        last.talk, last.runs = last.talk and stop.talk, last.runs or stop.runs
        last.net, last.rank = last.net + stop.net, math.min(last.rank, stop.rank)
        last.approximate = last.approximate or stop.approximate
    end

    -- Putting a goal first only means something while it has a stop to go to.
    local function pinned(list)
        for _, stop in ipairs(list) do if o.pin and stop.goals[o.pin] then return true end end
        return false
    end

    -- The saved order is a preference among actions that are open now.
    -- Rebuild keys from current goals. Never import completion or locations.
    -- early_ids: open quests at hand that are taken before their turn. The first look finds them, the second plans with them.
    -- o.locked = { [stop key] = { from = stop key, item = key } }: a wing whose key drops in another one. It waits until the route was there,
    -- as long as there is something to do. The player can still choose it: someone else may have the key.
    local opener = {}
    local function barred(p, out, n)
        local l = o.locked and p.instance and o.locked[p.key]
        if not l then return false end
        if opener[l.from] == nil then
            opener[l.from] = false
            for _, g in ipairs(o.goals) do
                local want = not Chains.Complete(g, o.done) and Chains.Wanted(g, o.done) or {}
                for _, s in ipairs(g.order) do
                    if want[s.id] and not o.done[s.id] and s.place and s.place.key == l.from and not s.shut and not skipped(s) and not (o.hide and o.hide(s)) then opener[l.from] = true end
                end
            end
        end
        for i = 1, n or #out do if out[i].key == l.from or out[i].key == p.key then return false end end
        return opener[l.from]
    end
    -- Whether the player is in that dungeon now. o.wing: the wing they went into, when it has some.
    local function home(p)
        return o.inside and p.instance and p.instance.map == o.inside and not (o.wing and p.key ~= o.wing) or false
    end
    -- Whether a place outside is in the zone where the player is. o.zone: the map the game says they are on, when it does.
    local zone = o.zone or ns.Travel.Zone(o.start)
    local function around(p) return zone ~= nil and not p.instance and ns.Travel.ZoneOf(p) == zone end
    -- Whether a pickup can be finished and handed in without leaving the player's zone.
    local function local_quest(goal, step, done)
        if not step.ref then return false end
        local finish_step
        for _, s in ipairs(goal.order) do
            if s.type == "Turn In" and s.ref == step.ref and not done[s.id] and s.place and s.place.at and around(s.place) then finish_step = s; break end
        end
        if not finish_step then return false end
        local been, ok = {}, true
        local function walk(id)
            if not ok or id == step.id or been[id] or done[id] then return end
            been[id] = true
            local s = goal.steps[id]
            if not s then return end
            if s.shut or s.any or Chains.GATE[s.type] or skipped(s) or o.hide and o.hide(s)
                or (s.type == "Pick Up" or s.type == "Quest") and not (s.ref and onQuest(s.ref)) then ok = false; return end
            if s.place and s.place.at then
                if not around(s.place) then ok = false; return end
            elseif s.type ~= "Spacer" then
                ok = false; return
            end
            for _, list in ipairs({ s.needs, s.also or {} }) do for _, n in ipairs(list) do walk(n) end end
        end
        walk(finish_step.id)
        return ok
    end
    -- In Complete dungeons (or with a goal put first), outside pickups feeding a full dungeon stop holding it up
    -- when fewer than R.SPARE places are free. Preserve that headroom where the route already had it.
    local function spare_cap(stop, have)
        if not room or not (o.complete or target) or stop.place.instance or have + R.SPARE > room then return 0 end
        for _, id in ipairs(stop.ids) do
            local s = owner[id].steps[id]
            if (s.type == "Pick Up" or s.type == "Quest" and not (s.ref and o.onQuest and o.onQuest(s.ref))) and feeds[id] then
                for key in pairs(feeds[id]) do
                    if o.complete or aims[key] then return have + R.SPARE end
                end
            end
        end
        return 0
    end
    -- A hand-in that cannot wait, such as a poison that wears off. Only who stands beside the player comes before it.
    local function urgent(stop) for _, id in ipairs(stop.ids) do local s = owner[id].steps[id]; if s.type == "Turn In" and ns.Soon[s.ref] then return true end end end
    -- stay: what is open in the player's zone comes first, with all that opens there, until the route leaves it.
    local function prepared(keys, early_ids, stay)
        taken, hidden, held, all = {}, {}, {}, {}
        local slots, rank, count, shared, together, spots = {}, {}, 0, {}, {}, {}
        local turn = {} -- the same before a full log moves quests back
        for i, key in ipairs(keys) do
            local a = slots[key] or {}
            slots[key], a[#a + 1] = a, i
        end
        local repeated = {}
        local function lookup(step)
            local p = step.place
            if not p or not p.at then return end
            local once = Chains.QUEST[step.type] or step.goods
            local a = slots[step.same]
            if a then
                -- A quest and a bought item are done once for every goal. A kill or a talk counts for each.
                local i = a[1]
                if not once then
                    a.count = (a.count or 0) + 1
                    i = a[math.min(a.count, #a)] -- one visit can serve several goals, so the order may name it less often
                    if #a > 1 then
                        repeated[step.id] = a
                        a.next = (a.next or 1) + (o.done[step.id] and 1 or 0)
                    end
                end
                if i then
                    rank[step.id] = i
                    spots[i] = { p.at, i }
                    if not o.done[step.id] then count = count + 1 end
                    if once then
                        local group = shared[i] or {}
                        shared[i], group[#group + 1], together[step.id] = group, step, group
                    end
                end
            end
        end
        for _, g in ipairs(o.goals) do for _, s in ipairs(g.order) do lookup(s) end end
        if count == 0 then return end
        -- A step the order does not know goes where the route passes nearest to it, after what it needs and before what needs it.
        for _, g in ipairs(o.goals) do
            local before, after = {}, {}
            for i = #g.order, 1, -1 do
                local s = g.order[i]
                local t = rank[s.id] or before[s.id]
                for _, list in ipairs(t and { s.needs, s.also or {} } or {}) do
                    for _, id in ipairs(list) do before[id] = math.min(before[id] or math.huge, t) end
                end
            end
            for _, s in ipairs(g.order) do
                local t, low = rank[s.id], 0
                for _, list in ipairs({ s.needs, s.also or {} }) do for _, id in ipairs(list) do low = math.max(low, after[id] or 0) end end
                if not t and s.place and s.place.at then
                    local near
                    for _, other in pairs(spots) do
                        local yards = other[2] >= low and other[2] <= (before[s.id] or math.huge) and ns.Travel.Distance(other[1], s.place.at)
                        if yards and (not near or yards < near or yards == near and other[2] < t) then near, t = yards, other[2] end
                    end
                    if t and t == before[s.id] then t = t - 0.25 else t = t and t + 0.25 or before[s.id] and before[s.id] - 0.5 or #keys + 0.25 end
                    rank[s.id] = t
                end
                after[s.id] = t or low
            end
            pause()
        end

        local done = copy(o.done)
        for id, g in pairs(owner) do
            local s = g.steps[id]
            if not done[id] and s.type == "Pick Up" and s.ref and onQuest(s.ref) then
                done[id], seen[done][owner[id].key] = true, nil
            end
        end
        -- A hole in the completed prefix means the original legs no longer fit.
        -- A few quests taken early are no hole. Steps that nobody waits for any more do not count.
        local begun = copy(done)
        local list, _, blocked = open(done)
        local soon = false
        for _, stop in ipairs(list) do soon = soon or urgent(stop) or false end
        local firstOpen, early_done = #keys, 0
        for _, stop in ipairs(list) do for _, id in ipairs(stop.ids) do firstOpen = math.min(firstOpen, rank[id] or #keys) end end
        local finished, known_steps = 0, 0
        for id, i in pairs(rank) do
            local tool = owner[id].steps[id].tool -- mostly done from the start: it says nothing about how far the player is
            known_steps = known_steps + (tool and 0 or 1)
            if o.done[id] and not tool then finished = finished + 1; if i > firstOpen + R.WINDOW then early_done = early_done + 1 end end
        end
        local share = finished / known_steps
        local partial = not o.mine and early_done >= R.HOLES and share >= R.LEAD
        local pace = share < R.LATE and R.PACE or 1
        local route = { stops = {}, blocked = blocked, pinned = pinned(list), log = o.log, held = held, prepared = true }
        local state, from = o.travel.State(), o.start
        local load, current = o.log and o.log.have or 0, o.before and o.before[1]
        local left = not stay
        for _, stop in ipairs(stay and list or {}) do if stop.key == current and not around(stop.place) then current = nil; break end end
        -- With less room than the prepared walk, reserve slots for the next
        -- run. A later pickup must not crowd out its prerequisites.
        local spare, heldQuest = room and room - load or 15, {}
        if spare < 15 then
            for _, g in ipairs(o.goals) do for _, s in ipairs(g.order) do
                if rank[s.id] and s.type == "Turn In" and not heldQuest[s.ref] and onQuest(s.ref) then
                    heldQuest[s.ref], spare = true, spare + 1
                end
            end end
        end
        -- Reduce overlapping quest lifetimes without splitting visits. Move
        -- outside pickups later or returns earlier within dependency bounds.
        if spare < 15 then
            local a, lo, hi, use, moves, last = {}, {}, {}, {}, {}, {}
            for id, i in pairs(rank) do
                local g = owner[id]
                a[i], last[g] = g.steps[id], math.max(last[g] or 0, i)
            end
            -- Keep side branches before the step that closes a goal.
            for _, i in pairs(last) do lo[i] = i - 1 end
            local function link(g, id, i)
                local j = rank[id]
                if j and j < i then
                    lo[i], hi[j] = math.max(lo[i] or 0, j), math.min(hi[j] or #keys + 1, i)
                elseif not j then
                    local s = g.steps[id]
                    if s and (s.type == "Spacer" or s.type == "End") then
                        for _, k in ipairs(s.needs) do link(g, k, i) end
                    end
                end
            end
            for id, i in pairs(rank) do
                local g = owner[id]
                for _, k in ipairs(g.steps[id].needs) do link(g, k, i) end
                for _, k in ipairs(g.steps[id].also or {}) do link(g, k, i) end
            end
            local function cost(i, j)
                if not a[i] or not a[j] then return 0 end
                return o.travel.Cost(a[i].place.at, a[j].place.at, state)
            end
            local n = 0
            for i = 1, #keys do
                local s = a[i]
                local d = s and (s.type == "Pick Up" and 1 or s.type == "Turn In" and -1) or 0
                n = n + d
                use[i] = n + (s and s.type == "Quest" and 1 or 0)
                if d ~= 0 and not s.place.instance then
                    local limit = d == 1 and (hi[i] or i + 1) - 1 or (lo[i] or i - 1) + 1
                    local saved = cost(i - 1, i) + cost(i, i + 1) - cost(i - 1, i + 1)
                    for j = i + d, limit, d do
                        local l, r = d == 1 and j or j - 1, d == 1 and j + 1 or j
                        if a[j] and not (a[l] and a[r] and a[l].place.instance and a[l].place.key == a[r].place.key) then
                            local extra = cost(l, i) + cost(i, r) - cost(l, r) - saved
                            moves[#moves + 1] = { i, j, d, extra, math.min(i, j), math.max(i, j) - 1 }
                        end
                    end
                    pause()
                end
            end
            -- Leave one slot for a short quest, preferring fewer detours.
            local moved, sum = {}, { [0] = 0 }
            while true do
                for i = 1, #keys do sum[i] = sum[i - 1] + (use[i] > spare - 1 and 1 or 0) end
                if sum[#keys] == 0 then break end
                local best, low
                for _, v in ipairs(moves) do
                    local gain = sum[v[6]] - sum[v[5] - 1]
                    if not moved[v[1]] and gain > 0 then
                        local price = (math.max(0, v[4]) + R.DETOUR) / gain
                        if not low or price < low then best, low = v, price end
                    end
                end
                if not best then break end
                moved[best[1]] = best[2] + best[3] * 0.4
                for k = best[5], best[6] do use[k] = use[k] - 1 end
                pause()
            end
            for id, i in pairs(rank) do turn[id], rank[id] = i, moved[i] or i end
        end
        -- Whoever stands at an open stop does it first; when the current one is close by, only someone right in front of the player does.
        local settled, current_cost, free = false, math.huge, not room or room - load >= R.FREE
        for _, stop in ipairs(list) do
            if stop.key == current then
                current_cost = o.travel.Cost(from, stop.place.at, state)
                settled = current_cost < R.NEAR
            end
        end
        local reach = current_cost < R.AT and 0 or settled and R.AT or R.HERE
        local out, force, clearing, at_start = route.stops, false, o.clearing, true
        -- shut: dungeons that wait for free places. goal_room: how many places are cleared, and for which dungeon. let: entered all the same, as nothing can be handed in.
        local shut, goal_room, room_for, let = {}, R.ROOM, nil, {}
        local run = o.run -- { key, full }: this dungeon comes first; full: after everything outside that leads into it
        route.need = run and room and entry(done, run.key) or nil
        -- The dungeon the last plan made room for, when it still needs more than there is.
        local wait = room and type(clearing) == "table" and clearing.key
        if wait then
            local places = entry(done, wait)
            if load + places > room then shut[wait], goal_room, room_for = true, places, clearing else clearing = nil end
        end
        -- Too few free places: the carried quest that can be handed in for the least travel, with the work it still needs.
        -- Returns the step to do first. Hand-ins at one place share the way there, and quests for one dungeon share the run.
        local function relief()
            local options, same, seen_ref, key = {}, {}, {}, out[#out] and out[#out].key
            local runs, fits = {}, {}
            local function enters(p)
                if p.key == key then return true end
                if shut[p.key] then return false end
                if fits[p.key] == nil then fits[p.key] = load + entry(done, p.key) <= room end
                return fits[p.key]
            end
            for _, g in ipairs(o.goals) do
                local want = not Chains.Complete(g, done) and Chains.Wanted(g, done) or {}
                for _, t in ipairs(g.order) do
                    if (t.type == "Turn In" or t.type == "Quest") and t.ref and want[t.id] and not done[t.id] and not seen_ref[t.ref] and onQuest(t.ref) then
                        local work, been, ok = {}, {}, true
                        local function walk(id)
                            local s = g.steps[id]
                            if not ok or not s or done[id] or been[id] then return end
                            been[id] = true
                            if s.shut or s.any or Chains.GATE[s.type] or skipped(s) or o.hide and o.hide(s)
                                or (s.type == "Pick Up" or s.type == "Quest") and not onQuest(s.ref) then ok = false; return end
                            for _, list in ipairs({ s.needs, s.also or {} }) do for _, n in ipairs(list) do walk(n) end end
                            if s.place and s.place.at then work[#work + 1] = s elseif s.type ~= "Spacer" then ok = false end
                        end
                        walk(t.id)
                        if ok and work[1] then
                            seen_ref[t.ref] = true
                            local cost, at, here, run = 0, from, key, nil
                            for _, s in ipairs(work) do
                                if s.place.key ~= here then
                                    cost = cost + o.travel.Cost(at, s.place.at, state)
                                    if s.place.instance then
                                        if not enters(s.place) then cost = math.huge end
                                        if run then cost = cost + R.RUN else run = s.place.key end
                                    end
                                    at, here = s.place.at, s.place.key
                                end
                            end
                            if run and cost < math.huge then runs[run] = (runs[run] or 0) + 1 end
                            options[#options + 1] = { cost, work[1], #work, run }
                            if #work == 1 then same[t.place.key] = (same[t.place.key] or 0) + 1 end
                        end
                    end
                end
            end
            local lead, low
            for _, x in ipairs(options) do
                local cost = x[3] == 1 and not x[4] and x[1] / same[x[2].place.key] or x[1]
                if x[4] and cost < math.huge then cost = cost + R.RUN / runs[x[4]] end
                if cost < math.huge and (not low or cost < low) then low, lead = cost, x[2] end
            end
            pause()
            return lead
        end
        while true do
            local best, priority, first, ids, noRoom, far, byPlace, due
            if not room or load <= room - goal_room then clearing, shut, goal_room, room_for = nil, {}, R.ROOM, nil end
            local lead = clearing and relief()
            if not lead and next(shut) then
                for k in pairs(shut) do let[k] = load end
                shut, goal_room, room_for = {}, R.ROOM, nil
            end
            if #out == 0 then route.clearing = lead and { free = goal_room, key = room_for and room_for.key, name = room_for and room_for.name } or nil end
            -- What can still be had outside for a dungeon that is entered with all its quests.
            local waits = {}
            for _, g in ipairs((o.complete or target) and not lead and o.goals or {}) do
                local known = seen[done]
                if not known[g.key] then known[g.key] = ready(g, done) end
                for _, s in ipairs(known[g.key]) do
                    local p = s.place
                    if feeds[s.id] and p and p.at and not p.instance and not s.shut and not Chains.GATE[s.type] and not skipped(s) and not (o.hide and o.hide(s))
                        and not (room and load + R.SPARE > room and (s.type == "Pick Up" or s.type == "Quest") and not onQuest(s.ref)) and o.travel.Cost(from, p.at, state) < math.huge then
                        for key in pairs(feeds[s.id]) do waits[key] = true end
                    end
                end
            end
            -- Cache readiness per goal until one of its steps is served.
            for _, g in ipairs(o.goals) do
                local known = seen[done]
                if not known[g.key] then known[g.key] = ready(g, done) end
                for _, s in ipairs(known[g.key]) do
                    local p, r = s.place, rank[s.id]
                    local a = repeated[s.id]
                    if a then r = a[math.min(a.next, #a)] end
                    if p and p.at and not (shut[p.key] and not home(p)) and not (run and p.instance and p.key ~= run.key and not home(p) and not (lead and lead.place.key == p.key)) and not s.shut and s.type ~= "Attune" and not Chains.GATE[s.type]
                        and not skipped(s) and not (o.hide and o.hide(s)) then
                        local need = (s.type == "Pick Up" or s.type == "Quest") and not onQuest(s.ref)
                        local tier = (o.pin and g.key == o.pin or lift and opening[g.key]) and 0 or at_start and current == p.key and 1 or 2
                        for key in pairs((tier == 1 or tier == 2) and feeds[s.id] or {}) do if aims[key] or lift and o.complete and keyed[key] then tier = 0 end end
                        if lift and tier == 0 and at_start and current == p.key then tier = -0.1 end -- the stop the player is on the way to
                        -- The quests at hand come one after the other: each is close to where the player stands now.
                        if tier == 2 and not p.instance and (early_ids and early_ids[s.id] or #out == 0 and not need and o.travel.Cost(from, p.at, state) < reach) then tier = (soon or lift) and -0.3 or 0.5 end
                        local index = r or #keys + 1
                        if partial and spare >= 15 and tier == 2 then
                            -- With gaps, favor nearby work and let an early run
                            -- wait. Each saved position is worth some seconds.
                            if out[#out] and out[#out].key == p.key then index = index - #keys
                            else
                                local cost = o.travel.Cost(from, p.at, state)
                                if p.instance then
                                    if not byPlace then local _, stops = open(done); byPlace = stops end
                                    local visit = byPlace[p.key]
                                    if visit.wait == nil then visit.wait = early(done, visit) end
                                    if visit.wait then cost = cost + R.WAIT end
                                end
                                index = index + cost / pace
                            end
                        end
                        if lead and tier == 2 then
                            -- Quests at the place of a hand-in are still taken: leaving them for later cost more travel.
                            if s.same == lead.same and p.key == lead.place.key then tier = 1.5
                            -- Not while a dungeon waits for the room.
                            elseif out[#out] and out[#out].key == p.key and not (need and next(shut)) then tier = 1.4 end
                        end
                        if run and tier == 2 then
                            if p.key == run.key then tier = 1.8 -- also while there: run ends with the last open step
                            elseif run.full and feeds[s.id] and feeds[s.id][run.key] then tier = 1.7 end
                        end
                        -- Nobody leaves a dungeon with something open there: that would be one more run.
                        if p.instance and out[#out] and out[#out].key == p.key and not (need and next(shut)) then tier = tier == 0 and -0.5 or tier == 2 and 1.3 or tier end
                        -- Whoever is inside does what is to do there.
                        if #out == 0 and home(p) and tier > 0.4 then tier = 0.4 end
                        -- A goal put first waits as well when its dungeon has no room.
                        if lead and o.pin and not o.inside and next(shut) and s.same == lead.same and p.key == lead.place.key then tier = -1 end
                        if (tier >= 1 or tier == 0) and not (run and p.key == run.key) and barred(p, out) then tier = tier == 0 and 0.2 or 4
                        elseif tier == 0 and #out == 0 and o.wing and home(p) then tier = -0.1 end
                        if waits[p.key] and whole(p) and not home(p) and not (out[#out] and out[#out].key == p.key) then tier = tier < 1 and 0.3 or 5 end
                        -- The other half of Blackrock Spire is another run: anything else that is open comes between, unless the player chose it.
                        if p.instance and (tier == 2 or tier == 1.8) and not (o.chosen == p.key and #out == 0) and apart(p.key, out[#out]) then tier = 2.5 end
                        -- A poison wears off: straight from the dungeon to whoever wants to see it.
                        if s.type == "Turn In" and ns.Soon[s.ref] then tier = soon and not o.inside and -0.2 or #out > 0 and math.min(tier, 1.35) or o.inside and math.min(tier, 0.45) or -0.2 end
                        local group = together[s.id]
                        if group and #group > 1 and tier == 2 then
                            for _, other in ipairs(group) do
                                local goal = owner[other.id]
                                if not done[other.id] and not Chains.Ready(goal, other, done)
                                    and not Chains.Complete(goal, done) and Chains.Wanted(goal, done)[other.id] then tier = 3 end
                            end
                        end
                        -- After a hand-in that cannot wait, before what the chosen dungeon needs elsewhere.
                        if not left and not clearing and (tier == 2 or tier == 1.7) and around(p) and (not need or s.type == "Quest" or not room or load + 1 + stay <= room or load + 1 <= room and local_quest(g, s, done)) then tier = 1.6 end
                        if need and room and load >= room and not force then
                            noRoom = true
                            if tier <= 2 and (not due or index < due) then due = index end
                        elseif best and best.same == s.same and best.place.key == p.key
                            and (Chains.QUEST[s.type] or s.type == "Item" or s.type == "Earn") then
                            ids[s.id] = true
                            priority = math.min(priority, tier)
                        elseif not best or tier < priority or tier == priority and index < first then
                            if o.travel.Cost(from, p.at, state) < math.huge then
                                best, priority, first, ids = s, tier, index, { [s.id] = true }
                            else far = true end
                        end
                    end
                end
            end
            -- Nothing fits the quest log any more. Go on anyway: the player is told how many quests are too many.
            -- The next pickup does not fit: make room before anything else.
            local p, places = best and best.place, nil
            if room and p and p.instance and not (out[#out] and out[#out].key == p.key) then places = entry(done, p.key) end
            if not clearing and due and best and priority >= 2 and due < first then clearing = true
            elseif places and load + places > room and not home(p) and not force and not (let[p.key] and let[p.key] <= load) then
                -- Room before the door.
                shut[p.key], clearing = true, true
                if not room_for or places > goal_room then goal_room, room_for = places, p end
            elseif not best and next(shut) then
                for k in pairs(shut) do let[k] = load end
                shut, goal_room, room_for = {}, R.ROOM, nil
            elseif not best and run then run = nil -- nothing leads into the chosen dungeon any more
            elseif not best and noRoom and not force then force = true
            elseif not best then route.stranded = far; break
            else
            force = false
            local last = out[#out]
            if #out >= R.WHOLE and best.place.key ~= last.key then route.more = true; break end
            if run and best.place.key == run.key then run = nil end
            local stop = open(done, ids)[1]
            local q, kind = best.ref, best.type
            local take = kind == "Pick Up" and not onQuest(q)
            local give = (kind == "Turn In" or kind == "Quest") and onQuest(q)
            stop.net = take and 1 or give and -1 or 0
            stop.peak = math.max(0, stop.net + stop.quick, places or 0)
            if q and (take or give) then taken[q] = take end
            load = load + stop.net
            local a = repeated[best.id]
            if a then a.next = a.next + 1 end
            finish(done, stop)
            if last and last.key == stop.key then merge(last, stop)
            else
                o.travel.Go(from, stop.place.at, state)
                from, stop.seen = stop.place.at, nil
                out[#out + 1] = stop
                left = left or not around(stop.place)
                at_start = settled and at_start and stop.key ~= current and not stop.place.instance and o.travel.Cost(o.start, stop.place.at, o.travel.State()) < R.AT
            end
            -- Cooldowns run on. Five quests in one dungeon are one run, not five.
            if not (last and last.key == stop.key and stop.place.instance) then state.clock = state.clock + stop.work end
            pause()
            end
        end
        if not early_ids and reach > 0 and out[2] then
            -- A quest at hand is taken now while the log is far from full, or when it has room for it up to the next dungeon.
            -- Otherwise it would push out one that is due sooner. One with its turn after the last planned stop waits:
            -- taking those too made whole routes 2 to 4 hours longer.
            local have0 = o.log and o.log.have or 0
            local now = {}
            for _, stop in ipairs(list) do if not stop.place.instance and o.travel.Cost(o.start, stop.place.at, o.travel.State()) < reach then for _, id in ipairs(stop.ids) do now[id] = true end end end
            if next(now) then
                if free then
                    for i, stop in ipairs(out) do
                        for _, id in ipairs(i > 1 and stop.ids or {}) do
                            local kind = now[id] and owner[id].steps[id].type
                            if kind == "Pick Up" or kind == "Quest" then early_ids = early_ids or {}; early_ids[id] = true end
                        end
                    end
                    -- Put off because the log could get tight, but the order has it next: with places free it is taken now.
                    local next_turn = out[1].ids[1] and turn[out[1].ids[1]]
                    for id in pairs(next_turn and now or {}) do
                        local kind = owner[id].steps[id].type
                        if (kind == "Pick Up" or kind == "Quest") and turn[id] and turn[id] <= next_turn + R.WINDOW then early_ids = early_ids or {}; early_ids[id] = true end
                    end
                end
                -- Nobody walks past a person who has a quest for the route while the log has room for it.
                -- And nobody leaves with a finished quest for the person beside them: that only makes room.
                -- The room that counts is what the quests up to and in the next dungeon need.
                local peak, held, before, picked, refused = have0, have0, {}, {}, nil
                for _, stop in ipairs(out) do
                    peak, held = math.max(peak, held + stop.peak), held + stop.net
                    for _, id in ipairs(stop.ids) do before[id] = true end
                    if stop.place.instance then break end
                end
                for _, stop in ipairs(list) do for _, id in ipairs(now[stop.ids[1]] and stop.ids or {}) do
                    local step = owner[id].steps[id]
                    local kind = step.type
                    local take = kind == "Pick Up" or kind == "Quest"
                    if take and not before[id] and not (early_ids and early_ids[id]) and not (step.ref and picked[step.ref]) then
                        take = not room or peak < room
                        if not take then refused = refused or {}; refused[id] = true end
                        if take then peak = peak + 1; if step.ref then picked[step.ref] = true end end
                    end
                    if take or kind == "Turn In" then early_ids = early_ids or {}; early_ids[id] = true end
                end end
                -- Pickups beside the player can cost more than they save: they hold a place in the log. Hand-ins never do.
                local rest, picks = {}, nil
                for id in pairs(early_ids or {}) do
                    local step = owner[id].steps[id]
                    if (step.type == "Pick Up" or step.type == "Quest") and not onQuest(step.ref) then picks = picks or {}; picks[id] = true else rest[id] = true end
                end
                local first
                for _, stop in ipairs(out) do if stop.place.instance then first = stop.place.name; break end end
                -- What is said about somebody who is passed by. chosen: the quests that were left out.
                local function later(route, chosen, why)
                    local nearest, seen, n = math.huge, {}, 0
                    for _, stop in ipairs(list) do for _, id in ipairs(now[stop.ids[1]] and stop.ids or {}) do
                        local quest = owner[id].steps[id].ref or id
                        if chosen[id] and not seen[quest] then seen[quest], n = true, n + 1 end
                        local secs = o.travel.Cost(o.start, stop.place.at, o.travel.State())
                        if chosen[id] and secs < nearest and not (route.stops[1] and route.stops[1].key == stop.key) then
                            nearest, route.later = secs, { key = stop.key, name = stop.place.name, room = why == "room" and first or nil }
                        end
                    end end
                    if route.later and why == "room" then route.later.n = n end -- how many quests do not fit
                end
                if early_ids then
                    local with = prepared(keys, early_ids, stay)
                    if with and refused then later(with, refused, "room") end
                    local without = picks and with and with.price and prepared(keys, rest, stay)
                    if without and without.price and not (without.broken or without.clearing or without.stranded) and #without.keys >= #with.keys
                        and not (o.run and with.dungeon == o.run.key and without.dungeon ~= o.run.key) and without.price + ns.Shorten.TURN < with.price then
                        later(without, picks, "time")
                        return without
                    end
                    return with
                elseif refused then later(route, refused, "room") end
            end
        end
        -- The stops were chosen one at a time. One a little later can fit better before them, such as a pickup in a city
        -- for the zone that comes first. It moves forward when that saves travel, nothing it needs is skipped and the log has room.
        local function drive(to, j, i)
            local state, at, secs, load, over, done = o.travel.State(), o.start, 0, o.log and o.log.have or 0, math.huge, i and copy(o.done)
            for n = 1, to do
                local stop = out[n]
                if i and n == i then stop = out[j] elseif i and n > i and n <= j then stop = out[n - 1] end
                if i and not serve(done, stop) then return end
                if room and load + stop.peak > room then over = math.min(over, n) end -- the first stop that does not fit the log
                load = load + stop.net
                secs = secs + o.travel.Go(at, stop.place.at, state)
                state.clock, at = state.clock + stop.work, stop.place.at
                if n % 16 == 0 then pause() end
            end
            return secs, over
        end
        -- How many stops at the front stay there: who stands beside the player, then a hand-in that cannot wait, or a close current stop.
        local function ahead()
            local k = 0
            while out[k + 1] and not out[k + 1].place.instance and o.travel.Cost(o.start, out[k + 1].place.at, o.travel.State()) < R.HERE do k = k + 1 end
            if out[k + 1] and soon and urgent(out[k + 1]) then return k + 1 end
            return settled and out[k + 1] and out[k + 1].key == current and k + 1 or k
        end
        for _ = 1, not route.clearing and not pinned(list) and 3 or 0 do
            local last, gain, from_j, to_i = math.min(#out, R.WINDOW), R.SAVE, nil, nil
            local front = ahead() + 1
            local held_first = out[1] and (out[1].key == current or o.travel.Cost(o.start, out[1].place.at, o.travel.State()) < R.NEAR)
            for j = 2, last do
                local to = math.min(#out, j + 1)
                local was_secs, was_over = drive(to)
                -- What keeps the two halves of Blackrock Spire apart stays between them.
                local between = out[j + 1] and twins[out[j + 1].key] == out[j - 1].key
                for i = math.max(front, held_first and 2 or 1), not between and not out[j].place.instance and j - 1 or 0 do
                    local secs, over = drive(to, j, i)
                    if secs and was_secs - secs > gain and over >= was_over then
                        -- The rest of the route counts too: a teleport used here is missing later.
                        local whole = drive(#out, j, i)
                        local saved = whole and drive(#out) - whole or 0
                        if saved > gain then gain, from_j, to_i = saved, j, i end
                    end
                end
                pause()
            end
            if not from_j then break end
            table.insert(out, to_i, table.remove(out, from_j))
            for i = #out, 2, -1 do if out[i].key == out[i - 1].key then merge(out[i - 1], table.remove(out, i)) end end
        end
        if ns.Shorten and o.shorten ~= false and #out > 1 then
            local fixed = ahead()
            if fixed == 0 and (settled or route.clearing or home(out[1].place)) then fixed = 1 end -- whoever is in a dungeon finishes it
            for i, stop in ipairs(out) do if o.pin and stop.goals[o.pin] then fixed = i end end -- the goal the player put first is done first
            local shorter
            shorter, route.was, route.price, route.looks = ns.Shorten.Route({ stops = out, done = begun, start = o.start, complete = o.complete, unlock = unlock, opens = opens, travel = o.travel, load = o.log and o.log.have or 0, room = room, owner = owner,
                twins = twins, locked = o.locked, leads = function(stop, d) return whole(d.place) and not stop.place.instance and leads(stop, d.key) end, last = o.inside and o.wing or not o.inside and o.half or nil, fixed = fixed, looks = o.looks, shakes = o.shakes, lead = o.run and o.run.key, current = current, pause = pause })
            -- The planner has the last word on whether each step can be done in its turn.
            local ahead, fine = copy(begun), true
            for _, stop in ipairs(shorter) do fine = fine and serve(ahead, stop); pause() end
            route.broken = not fine or nil
            if not fine then route.price = nil end
            for i = 1, fine and #out or 0 do out[i] = shorter[i] end
            for i = #out, 2, -1 do if out[i].key == out[i - 1].key then merge(out[i - 1], table.remove(out, i)) end end
        end
        -- Whether it leaves something in the player's zone that could be done, and comes back for it.
        -- dungeon: the first one it enters. margin: extra quest slots needed from leaving the zone through that dungeon.
        local behind, gone = copy(begun), false
        local have, leave_load, after_peak, has_dungeon, past_dungeon = o.log and o.log.have or 0, nil, 0, false, false
        for _, stop in ipairs(out) do if stop.place.instance then has_dungeon = true; break end end
        for _, stop in ipairs(out) do
            route.dungeon = route.dungeon or stop.place.instance and stop.key or nil
            if not gone and not around(stop.place) then gone, leave_load, after_peak = true, have, have end
            if not gone then
                serve(behind, stop)
            elseif not route.back and around(stop.place) then
                for _, id in ipairs(stop.ids) do
                    if not behind[id] and Chains.Ready(owner[id], owner[id].steps[id], behind) then route.back = true; break end
                end
            end
            if gone and not past_dungeon then
                after_peak = math.max(after_peak, have + stop.peak, has_dungeon and spare_cap(stop, have) or 0)
                if stop.place.instance then past_dungeon = true end
            end
            have = have + stop.net
        end
        route.margin = leave_load and math.max(0, after_peak - leave_load) or 0
        route.settled = settled
        -- The order of this route, to go on from when something is done.
        route.keys = {}
        for _, stop in ipairs(out) do for _, id in ipairs(stop.ids) do route.keys[#route.keys + 1] = owner[id].steps[id].same end end
        if not o.stops then route.visits = ns.Runs and ns.Runs.Visits({ route = { stops = out } }, o.goals) end
        for i = #out, (o.stops or R.STOPS) + 1, -1 do out[i], route.more = nil, true end
        route.hidden = 0
        for _ in pairs(hidden) do route.hidden = route.hidden + 1 end
        R.Time(route, o.travel, o.start, o.budget, pause)
        return route
    end
    if type(o.order) == "table" and #o.order > 0 then
        -- The route the player follows already is the better start: it was made for them. It has no holes to work around.
        -- With nothing left of it, such as after a reputation opened another chain, the prepared order starts again.
        lift = unlock == "first"
        local route = o.mine and prepared(o.mine)
        if not route then o.mine = nil; route = prepared(o.order) end
        -- Attunements second: the same route with them in front, when that is the better one. The price knows that a run more never is.
        if unlock == "then" and not o.run and route and route.price then
            lift = true
            local current, other = o.before and o.before[1], prepared(o.mine or o.order)
            local function price(r) return r.price + (current and r.stops[1].key ~= current and ns.Shorten.TURN * 2 or 0) end
            if other.price and not (other.broken or other.clearing or other.stranded) and #other.keys >= #route.keys
                and price(other) < price(route) then route = other else lift = false end
        end
        -- Whoever leaves a zone and comes back rides there twice. The way that finishes the zone first is taken when it is shorter.
        -- Another stop than the one the player was led to costs as much as in Shorten. A dungeon that was chosen stays the first one.
        if route and route.back and route.price and o.stay ~= false and not (o.pin or o.inside or route.clearing or route.settled) then
            local first = o.before and o.before[1]
            local other = prepared(o.mine or o.order, nil, route.margin)
            local function price(r) return r.price + (first and r.stops[1].key ~= first and ns.Shorten.TURN or 0) end
            if other.price and not (other.broken or other.clearing or other.stranded) and #other.keys >= #route.keys and not (o.run and route.dungeon == o.run.key and other.dungeon ~= o.run.key) and price(other) < price(route) then route = other end
        end
        if route then return route end
    end

    -- first: this stop comes first. follow: the stops the player already saw keep their order; only new ones are placed.
    local function plan(first, follow)
        local left = {}
        for i, key in ipairs(follow or {}) do left[i] = key end
        local done, state, at, out = copy(o.done), o.travel.State(), o.start, {}
        local load = o.log and o.log.have or 0
        local strayed = 0
        while #out < R.STOPS do
            local list = open(done)
            local best, score
            local pin = pinned(list)
            local top, aim = 9, nil
            -- When the log cannot hold every open quest, collect for one dungeon at a time.
            local focus, picks, need = nil, 0, load
            if room then
                local score, worth = {}, {}
                local function add(key, n, rank)
                    score[key] = (score[key] or 0) + n
                    worth[key] = math.max(worth[key] or 0, 9 - rank)
                end
                for _, stop in ipairs(list) do
                    if stop.net > 0 then need = need + stop.net end
                    if stop.place.instance then
                        add(stop.key, #stop.ids * 1.01, stop.rank)
                    else
                        for _, id in ipairs(stop.ids) do for key in pairs(feeds[id] or {}) do add(key, 1, stop.rank) end end
                    end
                end
                for key, n in pairs(score) do
                    n = n + worth[key] * 1000
                    if n > picks or n == picks and key < focus then focus, picks = key, n end
                end
            end
            for _, stop in ipairs(list) do
                local cost = o.travel.Cost(at, stop.place.at, state)
                stop.far = cost
                if cost < math.huge then
                    stop.wait = early(done, stop)
                    if stop.wait or barred(stop.place, out) then cost = cost + R.WAIT end
                    if apart(stop.key, out[#out]) then cost = cost + R.WAIT end
                    if full(load, stop) then cost = cost + R.FULL end
                    if focus and need > room and stop.net > 0 and stop.key ~= focus and stop.far >= R.HERE and not leads(stop, focus) then
                        cost = cost + R.FULL / 2
                    end
                    stop.cost = cost - 60 * ((stop.goalCount or 1) - 1)
                    if stop.rank < top or stop.rank == top and stop.cost < aim.cost then top, aim = stop.rank, stop end
                end
                pause()
            end
            for _, stop in ipairs(list) do
                if stop.far < math.huge then
                    local cost, joins = stop.cost, stop.rank == top
                    -- Quests for the dungeon the player is about to enter belong to that run.
                    if not joins and aim.wait and leads(stop, aim.key) then joins = true end
                    if not joins and (cost < aim.cost or first and #out == 0 and stop.key == first) and not stop.place.instance then
                        stop.stray = stop.far + stop.work + o.travel.Cost(stop.place.at, aim.place.at, state) - aim.far
                        -- The stop the player is on the way to does not drop out for a few yards.
                        local slack = #out == 0 and o.before and o.before[1] == stop.key and R.SLACK or 0
                        joins = strayed + stop.stray <= R.DETOUR + slack
                        pause()
                    end
                    -- Whoever stands right here is served before the player leaves, whatever it is for.
                    local at_hand = stop.far < R.HERE and not stop.place.instance and not full(load, stop)
                    stop.hand = at_hand
                    if at_hand then joins, stop.stray = true, 0; cost = cost - R.CLASS end
                    -- What the dungeon of the goal put first needs belongs to that goal.
                    local aimed = false
                    for key in pairs(pin and not stop.place.instance and aims or {}) do aimed = aimed or leads(stop, key) end
                    joins = joins or aimed
                    if not joins then cost = cost + R.CLASS * (stop.rank - top) end
                    if pin and not stop.goals[o.pin] and not aimed then cost = cost + R.PIN * 3 end
                    if first and #out == 0 and stop.key == first then cost = -math.huge end
                    stop.turn = joins and top or stop.rank
                    if not best or cost < score then best, score = stop, cost end
                end
            end
            if not best then out.stranded = #list > 0; break end
            local old = false
            for _, key in ipairs(left) do old = old or key == best.key end
            for i = 1, old and #left or 0 do
                local found
                for _, stop in ipairs(list) do if stop.key == left[i] and stop.far < math.huge then found = stop end end
                if found then best = found; table.remove(left, i); break end
            end
            strayed = best.rank == top and 0 or strayed + math.max(0, best.stray or 0)
            out[#out + 1] = best
            finish(done, best)
            -- Stay while something new opens here: do the objectives, hand in, take the next quest.
            for _ = 1, 20 do
                if not here(done, best.key) then break end
                local _, stops = open(done)
                local again = stops[best.key]
                if not again or full(load + best.net, again) then break end
                if best.rank ~= top then
                    if strayed + again.work > R.DETOUR then break end
                    strayed = strayed + again.work
                end
                merge(best, again)
                finish(done, again)
            end
            load = load + best.net
            o.travel.Go(at, best.place.at, state)
            state.clock = state.clock + best.work
            at = best.place.at
        end
        if #out == R.STOPS then out.more = #(open(done)) > 0 end
        return out
    end

    -- Time for an order, or nil when a stop cannot be finished yet when it is reached.
    local function time(order, length)
        local done, state, at = setmetatable({}, { __index = o.done }), o.travel.State(), o.start
        local load, late = o.log and o.log.have or 0, 0
        for i = 1, length do
            if not serve(done, order[i]) then return end
            pause()
            if i > 1 and order[i].turn < order[i - 1].turn and not order[i].leaps then return end
            if o.locked and barred(order[i].place, order, i - 1) then return end
            if full(load, order[i]) then late = late + R.FULL end
            if apart(order[i].key, order[i - 1]) then late = late + R.WAIT end
            load = load + order[i].net
            o.travel.Go(at, order[i].place.at, state)
            state.clock = state.clock + order[i].work
            at = order[i].place.at
        end
        return state.clock + late
    end

    local function improve(order, fixed)
        local length = math.min(#order, R.WINDOW)
        -- A more important stop that only opens later is not a wrong order.
        for i = 2, length do order[i].leaps = order[i].turn < order[i - 1].turn end
        local best = time(order, length)
        if not best or pinned((open(o.done))) then return end
        for _ = 1, 3 do
            local moved = false
            for i = (fixed and 2 or 1), length do
                -- The last stop of the window stays, so the way to the rest of the route still counts.
                for j = (fixed and 2 or 1), length - 1 do
                    if i ~= j and i < length then
                        local stop = table.remove(order, i)
                        table.insert(order, j, stop)
                        local secs = time(order, length)
                        if secs and secs < best - 1 then
                            best, moved = secs, true
                        else
                            table.remove(order, j)
                            table.insert(order, i, stop)
                        end
                        pause()
                    end
                end
            end
            if not moved then break end
        end
    end

    local function total(order)
        local state, at, load, late = o.travel.State(), o.start, o.log and o.log.have or 0, 0
        for i, stop in ipairs(order) do
            if full(load, stop) then late = late + R.FULL end
            if apart(stop.key, order[i - 1]) then late = late + R.WAIT end
            load = load + stop.net
            o.travel.Go(at, stop.place.at, state)
            state.clock = state.clock + stop.work
            at = stop.place.at
        end
        return state.clock + late
    end

    local order = plan()
    improve(order, order[1] and order[1].hand)
    -- What the player already saw keeps its order, unless another order is clearly better. Otherwise people who stand
    -- near one another would swap places with every plan.
    local was, current = {}, nil
    for i, key in ipairs(o.before or {}) do was[key] = was[key] or i end
    for _, stop in ipairs((open(o.done))) do if was[stop.key] and (not current or was[stop.key] < was[current.key]) then current = stop end end
    local function far(stop) return o.travel.Cost(o.start, stop.place.at, o.travel.State()) end
    local function close(other, most)
        local same = #other == #order or not other.more and not order.more
        return same and (order.stranded or not other.stranded) and total(other) <= total(order) + math.min(total(order) * 0.1 + 60, most)
    end
    -- A stop that is new may come first, and so may one the player stands at while the current one is a ride away.
    local leave = not current or not order[1] or order[1].key ~= current.key and far(order[1]) < R.HERE and far(current) >= R.NEAR
    -- A new stop near the way does not push out one the player has almost reached. One they stand at does.
    local function pushes(stop) return stop.key ~= current.key and far(current) < R.NEAR and far(stop) >= R.AT end
    local same = not leave and plan(nil, o.before)
    if same and same[1] and not pushes(same[1]) and same[1].turn <= order[1].turn and close(same, R.KEEP) then order = same
    elseif not leave and order[1].key ~= current.key and (was[order[1].key] or pushes(order[1])) then
        local other = plan(current.key)
        -- The player is almost there: neither guesses about the far end of the route nor a more important stop further away turn them away.
        local near = other[1] and far(current) < R.NEAR and not full(o.log and o.log.have or 0, other[1]) and (order.stranded or not other.stranded)
        if other[1] and other[1].key == current.key and (near or other[1].turn <= order[1].turn) then
            improve(other, true)
            if near or close(other, R.STICKY) then order = other end
        end
    end

    -- Two visits in a row to one place are one stop.
    local joined = {}
    for _, stop in ipairs(order) do
        local last = joined[#joined]
        if last and last.key == stop.key then merge(last, stop)
        else joined[#joined + 1] = stop end
        stop.seen = nil
    end
    local stranded, more = order.stranded, order.more
    order = joined
    local list, _, blocked = open(o.done)
    -- stranded: something is left that no allowed way of travel reaches.
    -- hidden: how many open steps the filter keeps off the route. held: attunements that wait on such a step.
    local count_hidden = 0
    for _ in pairs(hidden) do count_hidden = count_hidden + 1 end
    local route = { stops = order, blocked = blocked, stranded = stranded, more = more, pinned = pinned(list), log = o.log, hidden = count_hidden, held = held }
    route.visits = ns.Runs and ns.Runs.Visits({ route = route }, o.goals)
    R.Time(route, o.travel, o.start, o.budget, pause)
    return route
end
