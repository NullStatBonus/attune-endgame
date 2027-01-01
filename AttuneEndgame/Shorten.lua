-- Makes a whole route shorter, from where the player is now. Plain Lua, no game calls.
-- One thing counts: the time until everything is done. That is travel, waiting and dungeon runs.
-- The planner hands over a route that works. Every change keeps what depends on something else behind it, and the quest log within its room.
local _, ns = ...
local R = ns.Route
local S = {}
ns.Shorten = S
S.VISIT = 14400 -- what each run costs on top with Complete dungeons, in seconds: more than the ways it could save
S.FEWEST = 3e5 -- the same when attunements decide between routes with as few runs: more than the whole route takes
S.UNLOCK = { first = 3, ["then"] = 1 } -- what an hour until the last attunement or key is done costs on top, in hours
S.FULL = 20000 -- the price of each quest more than the log holds: more than any run it could save
S.GAIN = 5 -- seconds a change has to save
S.TWIN = 7200 -- the price of going from one half of Blackrock Spire straight into the other
S.TURN = 300 -- seconds another first stop has to save: nobody likes to be sent around
S.LEAD = 1e6 -- the player's own choice of the next dungeon comes first
S.LOOKS = 400 -- how many whole routes are timed at most

-- What entering a dungeon costs. Fastest route: the time inside. Complete dungeons: the fewest runs win, and time decides between equal ones.
function S.Run(stop, complete, unlock) return (stop.work or 0) + (complete and (unlock == "then" and S.FEWEST or S.VISIT) or 0) end

-- c: stops, start, travel, complete = the fewest dungeon runs come first, load, room, owner = { [step id] = goal }, twins, locked, last = key of the dungeon the player just left, fixed = how many stops at the front stay,
--    leads(stop, dungeon) = whether that stop has to stay before the dungeon, lead = the dungeon that has to come first, current = the stop the player is on the way to, looks, shakes, pause. Returns the stops in their new order and the seconds before and after.
function S.Route(c)
    local list, pause = {}, c.pause or function() end
    for i, stop in ipairs(c.stops) do list[i] = stop end
    local n, first = #list, (c.fixed or 0) + 1
    -- Which stops have to come before which.
    local home, before, after = {}, {}, {}
    for _, stop in ipairs(list) do before[stop], after[stop] = {}, {}; for _, id in ipairs(stop.ids) do home[id] = stop end end
    for i, stop in ipairs(list) do
        local been = {}
        local function walk(goal, id)
            if been[id] then return end
            been[id] = true
            local other = home[id]
            if other then
                if other ~= stop then before[stop][other], after[other][stop] = true, true end
                return
            end
            local step = goal.steps[id]
            if step and not c.done[id] then
                for _, k in ipairs(step.needs) do walk(goal, k) end
                for _, k in ipairs(step.also or {}) do walk(goal, k) end
            end
        end
        for _, id in ipairs(stop.ids) do
            local goal = c.owner[id]
            local step = goal.steps[id]
            for _, k in ipairs(step.needs) do walk(goal, k) end
            for _, k in ipairs(step.also or {}) do walk(goal, k) end
        end
        -- A wing whose key drops in another one.
        local lock = c.locked and stop.place.instance and c.locked[stop.key]
        for j = 1, lock and i - 1 or 0 do if list[j].key == lock.from then before[stop][list[j]], after[list[j]][stop] = true, true end end
        -- What was collected before a dungeon stays before it.
        for j = 1, c.leads and stop.place.instance and i - 1 or 0 do if c.leads(list[j], stop) then before[stop][list[j]], after[list[j]][stop] = true, true end end
        if i % 4 == 0 then pause() end
    end

    local looks, limit = 0, c.looks or S.LOOKS
    local weight = c.unlock and S.UNLOCK[c.unlock] or 0
    local turn = S.TURN * (1 + weight) -- a detour early on counts that much more, so sending the player around does too
    -- The dungeon the player is in, or one that stays in front, is not the choice for the next one.
    local function entrance(order) for i, stop in ipairs(order) do if stop.place.instance and (i >= first or stop.key == c.lead) then return stop.key end end end
    local lead, current = c.lead and entrance(list) == c.lead and c.lead, nil
    for _, stop in ipairs(list) do if stop.key == c.current then current = c.current end end
    local function price(order)
        looks = looks + 1
        local state, at, load, sum, last, opened = c.travel.State(), c.start, c.load, 0, nil, 0
        if lead and entrance(order) ~= lead then sum = sum + S.LEAD end
        if current and order[1].key ~= current then sum = sum + turn end
        for i, stop in ipairs(order) do
            if c.room and stop.peak > 0 and load + stop.peak > c.room then sum = sum + S.FULL * (load + stop.peak - c.room) end
            load = load + stop.net
            local secs = c.travel.Go(at, stop.place.at, state)
            sum = sum + secs
            local key = last and last.key or i == 1 and c.last or nil
            if stop.place.instance and stop.key ~= key then
                sum = sum + S.Run(stop, c.complete, c.unlock)
                if key and c.twins[key] == stop.key then sum = sum + S.TWIN end
            end
            state.clock = state.clock + (stop.key == key and stop.place.instance and 0 or stop.work)
            if c.unlock and c.opens(stop) then opened = state.clock end
            at, last = stop.place.at, stop
            if i % 16 == 0 then pause() end
        end
        return sum + opened * weight
    end
    local was = price(list)
    local best = was

    -- A quick guess first: the ways without teleports. Only what looks better is timed.
    local bare = { teleports = {}, ready = {}, clock = 0 }
    local ways = {}
    local function way(a, b)
        if not a or not b then return 0 end
        local row = ways[a.key]
        if not row then row = {}; ways[a.key] = row end
        local secs = row[b.key]
        if not secs then
            secs = a.key == b.key and 0 or c.travel.Cost(a.place.at, b.place.at, bare)
            row[b.key] = secs
        end
        return secs + (b.place.instance and a.key ~= b.key and S.Run(b, c.complete, c.unlock) or 0)
    end
    local origin = { key = "start", place = { at = c.start } }
    local function at(i) return i == 0 and origin or list[i] end
    local pos = {}
    local function number() for i, stop in ipairs(list) do pos[stop] = i end end
    number()
    local function try(order)
        local secs = price(order)
        if secs < best - S.GAIN then best, list = secs, order; number(); return true end
    end

    -- One to three stops in a row go to another place in the route.
    local function shift()
        local moved = false
        for size = 1, 3 do
            local i = first
            while i + size - 1 <= n and looks < limit do
                local head, tail = i, i + size - 1
                local low, high = first - 1, n
                for k = head, tail do
                    for other in pairs(before[list[k]]) do local p = pos[other]; if p < head and p > low then low = p end end
                    for other in pairs(after[list[k]]) do local p = pos[other]; if p > tail and p - 1 < high then high = p - 1 end end
                end
                local freed = way(at(head - 1), at(head)) + way(at(tail), at(tail + 1)) - way(at(head - 1), at(tail + 1))
                local options = {}
                for gap = low, high do -- behind the stop with this number
                    if gap % 16 == 0 then pause() end
                    if gap < head - 1 or gap > tail then
                        local cost = way(at(gap), at(head)) + way(at(tail), at(gap + 1)) - way(at(gap), at(gap + 1))
                        if cost < freed - S.GAIN then options[#options + 1] = { cost, gap } end
                    end
                end
                table.sort(options, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
                for o = 1, math.min(3, #options) do
                    local gap, order = options[o][2], {}
                    for k = 0, n do
                        if k > 0 and (k < head or k > tail) then order[#order + 1] = list[k] end
                        if k == gap then for m = head, tail do order[#order + 1] = list[m] end end
                    end
                    if try(order) then moved = true; break end
                end
                pause()
                i = i + 1
            end
        end
        return moved
    end

    -- Two visits to one dungeon become one: what the second needs is fetched before the first, or what the first opens waits until after the second.
    local function join()
        for i = first, n do
            local one = list[i]
            for j = i + 1, one.place.instance and n or i do
                local two = list[j]
                if two.key == one.key and looks < limit then
                    if j > i + 1 then
                        local need, needs = { [two] = true }, {}
                        for k = j - 1, i, -1 do for other in pairs(after[list[k]]) do if need[other] then need[list[k]] = true end end end
                        local wait = { [one] = true }
                        for k = i + 1, j do for other in pairs(before[list[k]]) do if wait[other] then wait[list[k]] = true end end end
                        for way_ = 1, 2 do
                            if way_ == 1 and not need[one] or way_ == 2 and not wait[two] then
                                local order = {}
                                for k = 1, i - 1 do order[#order + 1] = list[k] end
                                for k = i + 1, j - 1 do
                                    if way_ == 1 and need[list[k]] or way_ == 2 and not wait[list[k]] then order[#order + 1] = list[k] end
                                end
                                order[#order + 1], order[#order + 2] = one, two
                                for k = i + 1, j - 1 do
                                    if way_ == 1 and not need[list[k]] or way_ == 2 and wait[list[k]] then order[#order + 1] = list[k] end
                                end
                                for k = j + 1, n do order[#order + 1] = list[k] end
                                if try(order) then return true end
                                pause()
                            end
                        end
                    end
                    break
                end
            end
        end
    end

    local function settle()
        while looks < limit do
            local moved = false
            while looks < limit and join() do moved = true end
            if shift() then moved = true end
            if not moved then return end
        end
    end
    settle()
    -- Nothing single helps any more. Shake a few stops loose, settle again, and keep it only when the whole route is shorter.
    local seed = n * 7919 + math.floor(was)
    local function dice(k) seed = (seed * 16807) % 2147483647; return seed % k + 1 end
    local quiet = 0
    while looks < limit and n - first > 3 and quiet < (c.shakes or 0) do
        local kept, low = list, best
        list = {}
        for i, stop in ipairs(kept) do list[i] = stop end
        for _ = 1, 2 + dice(3) do
            local i = first - 1 + dice(n - first + 1)
            local stop, from, to = list[i], first - 1, n
            number()
            for other in pairs(before[stop]) do if pos[other] < i and pos[other] > from then from = pos[other] end end
            for other in pairs(after[stop]) do if pos[other] > i and pos[other] - 1 < to then to = pos[other] - 1 end end
            if to > from then
                table.remove(list, i)
                table.insert(list, math.max(first, from + dice(to - from)), stop)
            end
        end
        number()
        best = price(list)
        settle()
        if best < low - S.GAIN then quiet = 0 else list, best, quiet = kept, low, quiet + 1; number() end
    end
    return list, was, best - (current and list[1].key ~= current and turn or 0), looks -- the time alone
end
