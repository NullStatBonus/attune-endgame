-- Orders the open steps into stops. Plain Lua, no game calls.
-- Greedy choice first, then the next stops are improved by moving them around. An estimate, not a proof.
local _, ns = ...
local R = {}
ns.Route = R

R.WORK = { Quest = 60, Work = 480, ["Pick Up"] = 30, ["Turn In"] = 30, Interact = 30, Click = 30, Kill = 480, Item = 480 }
R.WAIT = 2700 -- the price of entering a dungeon while more of its quests can still be collected
R.PIN = 100000
R.CLASS = 50000 -- attunements first, then dungeon quests, then raid quests
R.DETOUR = 300 -- less important stops may still come first when all of them together cost no more than this on the way
R.SLACK = 150 -- seconds more for the stop the player is already on the way to
R.FULL = 7200 -- the price of a stop that puts more quests in the log than it holds
R.VISIT = 1800 -- only talking to someone inside a dungeon is no full run
R.STOPS, R.WINDOW, R.STICKY = 60, 9, 300
-- STICKY: seconds the route may be longer to keep the order the player saw, at most a tenth of the route for the current stop.
-- KEEP: the same for keeping the whole order.
-- HERE: seconds within which the player is at a stop. NEAR: a current stop this close is not left for another.
R.HERE, R.NEAR, R.KEEP = 10, 60, 900
local Chains = ns.Chains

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
function R.Time(route, travel, start, budget)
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
    end
    route.seconds = road
    R.Fit(route, budget)
end

-- o: goals (enabled only), done, travel, start, skip = { [step.same] = true }, pin = goal key, before = { stop keys in the order the player saw }, budget = seconds,
--    log = { have, max } quests in the log now and at most, onQuest = function(quest) true when it is in the log, hide = function(step) true for a step the player filtered out
--    pause = function called between units of work (a coroutine yield keeps the game smooth)
function R.Build(o)
    local pause = o.pause or function() end
    local skip = o.skip or {}
    o.travel.Slice(pause)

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
    local function open(done)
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
                    else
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
                            stop.rank = math.min(stop.rank, goal.class or Chains.Class(goal.entry))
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
        for _, step in ipairs(stop.steps) do last.steps[#last.steps + 1] = step; last.serves[step.same] = stop.serves[step.same] end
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
                    if stop.wait then cost = cost + R.WAIT end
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
                    if not joins then cost = cost + R.CLASS * (stop.rank - top) end
                    if pin and not stop.goals[o.pin] then cost = cost + R.PIN * 3 end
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
            if full(load, order[i]) then late = late + R.FULL end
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
        for _, stop in ipairs(order) do
            if full(load, stop) then late = late + R.FULL end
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
    local same = not leave and plan(nil, o.before)
    if same and same[1] and same[1].turn <= order[1].turn and close(same, R.KEEP) then order = same
    elseif not leave and order[1].key ~= current.key and was[order[1].key] then
        local other = plan(current.key)
        if other[1] and other[1].key == current.key and other[1].turn <= order[1].turn then
            improve(other, true)
            if close(other, R.STICKY) then order = other end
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
    R.Time(route, o.travel, o.start, o.budget)
    return route
end
