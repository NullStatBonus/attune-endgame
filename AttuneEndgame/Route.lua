-- Orders the open steps into stops. Plain Lua, no game calls.
-- Greedy choice first, then the next stops are improved by moving them around. An estimate, not a proof.
local _, ns = ...
local R = {}
ns.Route = R

R.WORK = { Quest = 60, ["Pick Up"] = 30, ["Turn In"] = 30, Interact = 30, Click = 30, Kill = 480, Item = 480 }
R.WAIT = 2700 -- the price of entering a dungeon while more of its quests can still be collected
R.PIN = 100000
R.STOPS, R.WINDOW, R.STICKY = 60, 9, 1.1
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

-- Marks what fits the time the player has.
function R.Fit(route, budget)
    for _, stop in ipairs(route.stops) do stop.beyond = budget ~= nil and stop.finish > budget end
end

-- Instructions and times for the stops in their order, from a place.
function R.Time(route, travel, start, budget)
    local state, at = travel.State(), start
    for i, stop in ipairs(route.stops) do
        stop.number = i
        stop.legs = travel.Legs(at, stop.place.at, stop.place.name, state)
        stop.travel = travel.Go(at, stop.place.at, state)
        state.clock = state.clock + stop.work
        stop.finish = state.clock
        at = stop.place.at
    end
    route.seconds = state.clock
    R.Fit(route, budget)
end

-- o: goals (enabled only), done, travel, start, skip = { [step.same] = true }, pin = goal key, current = stop key, budget = seconds,
--    pause = function called between units of work (a coroutine yield keeps the game smooth)
function R.Build(o)
    local pause = o.pause or function() end
    local skip = o.skip or {}

    -- Every open, routable step at this point, grouped into stops by place.
    local function ready(goal, done)
        local out = {}
        -- A finished chain asks for nothing more, such as the other two ways into Naxxramas.
        if Chains.Complete(goal, done) then return out end
        local want = Chains.Wanted(goal, done)
        for _, step in ipairs(goal.order) do
            if want[step.id] and step.type ~= "Spacer" and step.type ~= "End" and Chains.Ready(goal, step, done) then out[#out + 1] = step end
        end
        return out
    end
    local function open(done)
        local stops, list, gates = {}, {}, {}
        local known = seen[done]
        if not known then known = {}; seen[done] = known end
        for _, goal in ipairs(o.goals) do
            if not known[goal.key] then known[goal.key] = ready(goal, done) end
            for _, step in ipairs(known[goal.key]) do
                do
                    if Chains.GATE[step.type] or step.type == "Attune" or not step.place or not step.place.at or skip[step.same] then
                        gates[#gates + 1] = { goal = goal, step = step, skipped = skip[step.same] }
                    else
                        local key = step.place.key
                        local stop = stops[key]
                        if not stop then
                            stop = { key = key, place = step.place, steps = {}, goals = {}, seen = {}, serves = {}, work = 0 }
                            stops[key] = stop
                            list[#list + 1] = stop
                        end
                        if not stop.goals[goal.key] then
                            stop.goals[goal.key] = true
                            stop.goalCount = (stop.goalCount or 0) + 1
                        end
                        stop.ids = stop.ids or {}
                        stop.ids[#stop.ids + 1] = step.id
                        if not stop.seen[step.same] then
                            stop.seen[step.same] = true
                            stop.steps[#stop.steps + 1] = step
                            stop.work = stop.work + (R.WORK[step.type] or 60)
                        end
                        stop.serves[step.same] = stop.serves[step.same] or {}
                        stop.serves[step.same][goal.key] = true
                        if step.place.approximate then stop.approximate = true end
                    end
                end
            end
        end
        for _, stop in ipairs(list) do
            if stop.place.instance then stop.work = (stop.place.instance.minutes or 60) * 60 end
        end
        table.sort(list, function(a, b) return a.key < b.key end)
        return list, stops, gates
    end

    local at = {}
    for _, goal in ipairs(o.goals) do for _, step in ipairs(goal.order) do at[step.id] = step.place and step.place.key end end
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

    -- Putting a goal first only means something while it has a stop to go to.
    local function pinned(list)
        for _, stop in ipairs(list) do if o.pin and stop.goals[o.pin] then return true end end
        return false
    end

    local function plan(first)
        local done, state, at, out = copy(o.done), o.travel.State(), o.start, {}
        while #out < R.STOPS do
            local list = open(done)
            local best, score
            local pin = pinned(list)
            for _, stop in ipairs(list) do
                local cost = o.travel.Cost(at, stop.place.at, state)
                if cost < math.huge then
                    if early(done, stop) then cost = cost + R.WAIT end
                    cost = cost - 60 * ((stop.goalCount or 1) - 1)
                    if pin and not stop.goals[o.pin] then cost = cost + R.PIN end
                    if first and #out == 0 and stop.key == first then cost = -math.huge end
                    if not best or cost < score then best, score = stop, cost end
                end
                pause()
            end
            if not best then out.stranded = #list > 0; break end
            out[#out + 1] = best
            o.travel.Go(at, best.place.at, state)
            state.clock = state.clock + best.work
            finish(done, best)
            at = best.place.at
        end
        return out
    end

    -- How many steps are open at a place. The short form of open(), for the many orders improve() tries.
    local function count(done, key)
        local known, n = seen[done], 0
        for _, goal in ipairs(o.goals) do
            if not known[goal.key] then known[goal.key] = ready(goal, done) end
            for _, step in ipairs(known[goal.key]) do
                local place = step.place
                if place and place.key == key and place.at and step.type ~= "Attune" and not Chains.GATE[step.type] and not skip[step.same] then n = n + 1 end
            end
        end
        return n
    end

    -- Time for an order, or nil when a stop is not open yet with all its steps when it is reached.
    local function time(order, length)
        local done, state, at = copy(o.done), o.travel.State(), o.start
        for i = 1, length do
            if count(done, order[i].key) ~= #order[i].ids then return end
            pause()
            o.travel.Go(at, order[i].place.at, state)
            state.clock = state.clock + order[i].work
            finish(done, order[i])
            at = order[i].place.at
        end
        return state.clock
    end

    local function improve(order, fixed)
        local length = math.min(#order, R.WINDOW)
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
        local state, at = o.travel.State(), o.start
        for _, stop in ipairs(order) do
            o.travel.Go(at, stop.place.at, state)
            state.clock = state.clock + stop.work
            at = stop.place.at
        end
        return state.clock
    end

    local order = plan()
    improve(order)
    -- Keep the player's current stop unless the new route is clearly better.
    if o.current and order[1] and order[1].key ~= o.current then
        local kept = plan(o.current)
        if kept[1] and kept[1].key == o.current then
            improve(kept, true)
            if #kept == #order and total(kept) <= total(order) * R.STICKY + 60 then order = kept end
        end
    end

    for _, stop in ipairs(order) do stop.seen = nil end
    local list, _, blocked = open(o.done)
    -- stranded: something is left that no allowed way of travel reaches.
    local route = { stops = order, blocked = blocked, stranded = order.stranded, pinned = pinned(list) }
    R.Time(route, o.travel, o.start, o.budget)
    return route
end
