-- Which dungeon to run next. Plays the rest of the route once for every dungeon that can come next, and compares them.
-- The least time wins: travel and dungeons together. With Complete dungeons the fewest visits win. Plain Lua, no game calls.
local _, ns = ...
local X = {}
ns.Runs = X

X.STOPS = 1000 -- whole routes are compared, not only the stops that are shown
X.SAME = 0.05 -- travel that differs by less than this share is called the same
X.GAIN = 900 -- seconds another dungeon has to save before the route changes

X.KEY = 1e6 -- a wing nobody may be able to open comes last

local function sum(route, o)
    local v = { all = 0, inside = 0, opened = 0, by = {}, secs = route.seconds, over = route.over ~= nil, steps = 0, route = route, names = {} }
    function v.price() return v.inside + v.secs + v.opened + (v.locked and X.KEY or 0) end
    local seen, last, clock = {}, nil, 0
    local weight, opening = not o.pin and o.unlock and ns.Shorten.UNLOCK[o.unlock], {}
    for _, g in ipairs(weight and o.goals or {}) do if (g.class or ns.Chains.Class(g.entry)) == 1 then opening[g.key] = true end end
    for i, stop in ipairs(route.stops) do
        if weight then
            clock = clock + stop.travel + (stop.place.instance and stop.key == last and 0 or stop.work)
            for key in pairs(stop.goals) do if opening[key] then v.opened = clock * weight end end
        end
        for _, s in ipairs(stop.steps) do if not seen[s.same] then seen[s.same] = true; v.steps = v.steps + 1 end end
        if stop.place.instance and stop.key ~= last then
            v.inside = v.inside + ns.Shorten.Run(stop, o.complete, o.unlock)
            v.all, v.by[stop.key], v.names[stop.key] = v.all + 1, (v.by[stop.key] or 0) + 1, stop.place.name
            -- lack: how many quests are too many for the log there.
            if not v.key and route.log and route.log.max then v.lack = math.max(0, stop.load - route.log.max) end
            if not v.key then v.key, v.stops, v.name, v.map = stop.key, i - 1, stop.place.name, stop.place.instance.map; v.locked = o.locked and o.locked[v.key] and o.locked[v.key].item end
        end
        last = stop.key
    end
    -- Quests handed in there or before the next dungeon.
    local told = {}
    v.quests = 0
    for i = (v.stops or #route.stops) + 1, #route.stops do
        local stop = route.stops[i]
        if stop.place.instance and stop.key ~= v.key then break end
        for _, s in ipairs(stop.steps) do
            if (s.type == "Turn In" or s.type == "Quest") and s.ref and not told[s.ref] then told[s.ref] = true; v.quests = v.quests + 1 end
        end
    end
    return v
end

-- o: what Route.Build was called with. keep: { key, full } of the run that leads now, or nil.
-- Returns { best, base, list, no }: list = the dungeons that can come next, best first, each with
--   key, name, map, run (nil: the usual route begins with it), all, by, secs, stops before it, quests finished;
-- no = { key, name, need } for those whose quests do not fit the log yet. nil without a prepared order or a dungeon.
function X.Compare(o, keep)
    -- fresh: from the prepared order. The route the player follows was made around the dungeon that leads now, so the others would look worse from there.
    local function play(run, fresh)
        local ask = {}
        for k, v in pairs(o) do ask[k] = v end
        -- The stop the player is on the way to would win every comparison.
        ask.run, ask.before, ask.clearing, ask.budget, ask.stops, ask.shakes = run, nil, nil, nil, X.STOPS, nil
        if fresh then ask.mine = nil end
        return ns.Route.Build(ask)
    end
    local first = play()
    if not first.prepared then return end
    local base = sum(first, o)
    if not base.key then return end
    local places, keys, by, no = {}, {}, { [base.key] = base }, {}
    for _, stop in ipairs(first.stops) do
        if stop.place.instance and not places[stop.key] then places[stop.key] = stop.place; keys[#keys + 1] = stop.key end
    end
    local function leads(v) return keep ~= nil and v.run ~= nil and v.run.key == keep.key and v.run.full == keep.full end
    local function better(a, b) return a.price() - (leads(a) and X.GAIN or 0) < b.price() - (leads(b) and X.GAIN or 0) end
    local pause = o.pause or function() end
    for _, key in ipairs(keys) do
        for i = 1, 4 do
            local run, fresh = { key = key, full = i % 2 == 1 }, i > 2
            local usual = not fresh and o.mine and not (keep and keep.key == key) -- only what leads now is worth a look from both
            local v = (run.full or not o.complete) and not (fresh and not o.mine) and not usual and sum(play(run, fresh), o) or { steps = -1 }
            pause()
            v.run, v.fresh = run, fresh or nil
            -- It has to begin there, finish as much, and fit the quest log as well.
            if v.key == key and v.steps >= base.steps and (base.over or not v.over) then
                -- Another way to the same dungeon has to be clearly shorter, or the stops would change places with every look.
                if not by[key] or better(v, by[key]) and (not fresh or by[key].fresh or v.price() + X.GAIN < by[key].price()) then by[key] = v end
            elseif v.route and v.key ~= key and not by[key] and o.log and o.log.max and (v.route.need or 0) > o.log.max - o.log.have then
                no[key] = { key = key, name = places[key].name, need = v.route.need }
            end
        end
    end
    -- What leads now stays unless another is clearly better. So does the usual route.
    local best = base
    for _, key in ipairs(keys) do if by[key] and by[key].price() < best.price() then best = by[key] end end
    local hold = base
    if keep then hold = by[keep.key] and leads(by[keep.key]) and by[keep.key] or nil end
    if hold and hold.price() - X.GAIN <= best.price() then best = hold end
    by[best.key] = best
    local list, refused = {}, {}
    for _, key in ipairs(keys) do
        if by[key] then list[#list + 1] = by[key] elseif no[key] then refused[#refused + 1] = no[key] end
    end
    table.sort(list, function(a, b)
        if a.price() ~= b.price() then return a.price() < b.price() end
        return a.key < b.key
    end)
    return { best = best, base = base, list = list, no = refused }
end

-- The dungeon that a has to visit more often than b, and how often: name, number. nil when there is none.
function X.More(a, b)
    local key
    for k, n in pairs(a.by) do if n > (b.by[k] or 0) and (not key or k < key) then key = k end end
    if key then return a.names[key], a.by[key] end
end

-- The visits of a route, a row for each dungeon in the order of the route: { key, name, n, after = { [visit] = step }, quests = { [visit] = { quest ids } } }.
-- after: the step outside that has to come between two visits. Without one the second visit is the planner's choice.
function X.Visits(v, goals)
    local rows, at, by, steps = {}, {}, {}, {}
    for _, g in ipairs(goals) do for id, s in pairs(g.steps) do steps[id] = s end end
    local same = {}
    for i, stop in ipairs(v.route.stops) do for _, s in ipairs(stop.steps) do same[s.same] = same[s.same] or i end end
    for _, s in pairs(steps) do at[s.id] = same[s.same] end
    local last
    for i, stop in ipairs(v.route.stops) do
        if stop.place.instance and stop.key ~= last then
            local row = by[stop.key]
            if not row then row = { key = stop.key, name = stop.place.name, n = 0, after = {}, quests = {} }; by[stop.key] = row; rows[#rows + 1] = row end
            row.n = row.n + 1
            local found, been = nil, {}
            local function walk(id)
                local s = steps[id]
                if not s or been[id] then return end
                been[id] = true
                for _, list in ipairs({ s.needs, s.also or {} }) do for _, need in ipairs(list) do
                    local t, when = steps[need], at[need]
                    if t and when and when > row.stop and when < i and t.place and t.place.key ~= stop.key then
                        if not found or when > found[1] then found = { when, t } end
                    elseif not when or when == i then walk(need) end
                end end
            end
            for _, s in ipairs(row.n > 1 and stop.steps or {}) do walk(s.id) end
            row.after[row.n], row.stop = found and found[2], i
            local quests, told = {}, {}
            for _, s in ipairs(stop.steps) do
                local q = ns.Chains.QUEST[s.type] and s.ref or s.quest
                if q and not told[q] then told[q] = true; quests[#quests + 1] = q end
            end
            row.quests[row.n] = quests
        end
        last = stop.key
    end
    return rows
end
