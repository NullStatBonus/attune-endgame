-- verify.lua <order file> <Alliance|Horde> <persona> [CLASS] [start 1-3] [none|hearth|class|both] : plays an order step by step with the addon's own
-- Chains.Ready and Travel. Shares no code with anneal.lua. Run it from the repository, after make real.
-- Prints FAIL lines, then one RESULT line. Exit code 1 when anything failed.
local file, side, persona, class, from, jump = arg[1], arg[2], arg[3], arg[4] or "WARRIOR", tonumber(arg[5] or 1), arg[6] or "none"
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Instances", "Data/Quests", "Travel", "Chains" } do assert(loadfile("AttuneEndgame/" .. f .. ".lua"))("AttuneEndgame", ns) end
assert(loadfile("AttuneEndgame/Route.lua"))("AttuneEndgame", ns)
local real, Chains, Travel = dofile("build/real.lua"), ns.Chains, ns.Travel
local fails = 0
local function fail(...) fails = fails + 1; if fails <= 15 then print("FAIL|" .. string.format(...)) end end

-- The persona's goals, from its description in Personas.lua.
local show = { completionist = "123", raider = "1", dungeon = "12", trailblazer = "123", collector = "13" }
local noraids, outside, extra = persona == "dungeon" or persona == "collector", persona == "trailblazer", persona == "collector" and "set2"
assert(show[persona], "persona?")
local m = ns.Markets[side][1]
local goals = {}
for _, goal in ipairs(Chains.Read { data = real.data, lang = setmetatable({}, { __index = function(_, k) return k end }), faction = side, class = class, entries = ns.Instances,
    zones = real.zones, places = ns.Places, quests = ns.Quests, market = { key = "market", at = Travel.ToWorld(m[2], m[3] / 100, m[4] / 100), name = "m", market = true }, log = function() end }) do
    local e = goal.entry
    if e.open ~= false and show[persona]:find(goal.class) and (e.key == extra or not e.optional and not (noraids and e.kind == "raid")) then goals[#goals + 1] = goal end
end
local start = ({ Alliance = { { 0, -4821, -1155 }, { 1, 7940, 2500 }, { 1, -7180, -3780 } }, Horde = { { 1, 1600, -4400 }, { 0, -6650, -2150 }, { 1, 6720, -4640 } } })[side][from]
local known, ports = {}, {}
for id in pairs(ns.TravelData.nodes) do known[id] = true end
if jump == "hearth" or jump == "both" then ports[1] = { name = "hearth", at = start, cast = 10, cooldown = 3600, ready = 0 } end
if jump == "class" or jump == "both" then
    local spells = { MAGE = side == "Alliance" and { 3561, 3562, 3565 } or { 3563, 3566, 3567 }, DRUID = { 18960 }, SHAMAN = { 556 } }
    for _, spell in ipairs(spells[class] or {}) do for _, t in ipairs(ns.Teleports) do if t.spell == spell then ports[#ports + 1] = { name = t.name or "recall", at = t.hearth and start or t.at, cast = t.cast, cooldown = t.cooldown, ready = 0 } end end end
end
local travel = Travel.New { faction = side, known = known, teleports = ports }
local function given() return Chains.Finished(goals, function(s) return Chains.GATE[s.type] == true or s.type == "Gold" end) end
-- A quest or a bought item is done once for every goal. A kill, a talk or a find counts for the steps that are open at that moment.
local function once(s) return Chains.QUEST[s.type] or s.goods end

local byKey = {}
for _, g in ipairs(goals) do for _, s in ipairs(g.order) do byKey[s.same] = byKey[s.same] or {}; table.insert(byKey[s.same], { g, s }) end end

-- 1. The order.
local done, log, have, most, state, at = given(), {}, 5, 5, travel.State(), start
local road, visits, runs, sea, hands, sum, spare, marks, place, cont, seen, attuned, firstrun, ports_used = 0, 0, 0, 0, 0, 0, 0, { 0, 0, 0, 0 }, nil, start[1], {}, 0, nil, 0
for n, key in ipairs(dofile(file).order) do
    local list = byKey[key]
    if not list then fail("line %d: %s is no step of these goals", n, key) else
        local where = list[1][2].place
        if not where or not where.at then fail("line %d: %s has no place", n, key) else
            if where.key ~= place then
                local secs, port = travel.Go(at, where.at, state)
                if port then ports_used = ports_used + 1 end
                road, visits, place, at, seen = road + secs, visits + 1, where.key, where.at, {}
                if where.instance then runs = runs + 1; firstrun = firstrun or road end
                if where.at[1] ~= cont then sea, cont = sea + 1, where.at[1] end
            end
            local did, wanted = 0, false
            for _, p in ipairs(list) do
                local goal, step = p[1], p[2]
                if step.place.key ~= place then fail("line %d: %s is in two places", n, key) end
                if outside and step.inside then fail("line %d: %s is inside a dungeon", n, key) end
                if not done[step.id] then
                    if Chains.Ready(goal, step, done) then did = did + 1; wanted = wanted or not Chains.Complete(goal, done); p.now = true
                    elseif once(step) then fail("line %d: %s is not open yet for %s", n, key, goal.key) end
                end
            end
            for _, p in ipairs(list) do if p.now then done[p[2].id], p.now = true, nil end end
            if did == 0 and not seen[key] then fail("line %d: %s has nothing left to do", n, key) end
            if did > 0 and not wanted then spare = spare + 1 end
            local first = list[1][2]
            if did > 0 then
                if first.type == "Pick Up" then
                    if log[first.ref] then fail("line %d: quest %d is in the log already", n, first.ref) end
                    log[first.ref] = true; have = have + 1; most = math.max(most, have)
                elseif first.type == "Quest" or first.type == "Turn In" then
                    if log[first.ref] then log[first.ref] = nil; have = have - 1 elseif first.type == "Quest" then most = math.max(most, have + 1); if have + 1 > 20 then fail("line %d: no room for quest %d", n, first.ref) end end
                    hands = hands + 1; sum = sum + road
                    for i, h in ipairs { 1, 2, 4, 8 } do if road <= h * 3600 then marks[i] = hands end end
                end
                for _, p in ipairs(list) do if p[1].class == 1 then attuned = road end end
                if have > 20 then fail("line %d: %d quests in the log", n, have) end
            end
            seen[key] = true
        end
    end
end

-- 2. The live planner on the same goals: what does it finish, and what does it do that the order leaves out?
-- QUICK=1 leaves this part out, to time one order from other places.
local had, spot, carried, load = given(), start, {}, 5
for _ = 1, os.getenv("QUICK") and 0 or 450 do
    local r = ns.Route.Build { goals = goals, done = had, start = spot, travel = travel, hide = outside and function(s) return s.inside end or nil,
        onQuest = function(q) return carried[q] == true end, log = { have = load, max = 20 } }
    local stop = r.stops[1]
    if not stop then break end
    local fresh = {}
    for id in pairs(had) do fresh[id] = true end
    for _, id in ipairs(stop.ids) do fresh[id] = true end
    for _, s in ipairs(stop.steps) do
        if once(s) then for _, p in ipairs(byKey[s.same]) do fresh[p[2].id] = true end end
        if s.type == "Pick Up" and not carried[s.ref] then carried[s.ref] = true; load = load + 1
        elseif (s.type == "Turn In" or s.type == "Quest") and carried[s.ref] then carried[s.ref] = nil; load = load - 1 end
    end
    had, spot = fresh, stop.place.at
end
local finished, missing, more = 0, 0, 0
for _, g in ipairs(goals) do
    if Chains.Complete(g, had) then if Chains.Complete(g, done) then finished = finished + 1 else fail("%s: the live planner finishes it, this order does not", g.key) end end
    local instead = {} -- the other versions of a quest, once one of them is done
    for _, s in ipairs(g.order) do
        local one
        for _, id in ipairs(s.any and s.needs or {}) do one = one or done[id] end
        for _, id in ipairs(one and s.needs or {}) do local way = g.steps[id]; if way and way.ref and not done[id] then instead[way.ref] = true end end
    end
    for _, s in ipairs(g.order) do
        if had[s.id] and not done[s.id] and s.type ~= "Spacer" and s.type ~= "End" and not (s.ref and instead[s.ref]) then
            missing = missing + 1
            if not Chains.Complete(g, done) then fail("%s: %s is left out", g.key, s.same) end
        end
        if done[s.id] and not had[s.id] then more = more + 1 end
    end
end
if next(log) then local n = 0; for _ in pairs(log) do n = n + 1 end; if not outside then print("NOTE|" .. n .. " quests are never handed in") end end
print(("RESULT|%s|%s|%s|%s|start %d %s|score %.0f|travel %.3f h|visits %d|runs %d|sea %d|mean %.3f h|quests %d %d %d %d of %d|fullest log %d|attuned %.2f h|first run %.0f min|goals %d|left out %d, more %d, after the goal was done %d|jumps %d"):format(
    fails == 0 and "OK" or "FAILED " .. fails, side, persona, class, from, jump, road + 5400 * runs + sum / math.max(1, hands), road / 3600, visits, runs, sea, sum / math.max(1, hands) / 3600,
    marks[1], marks[2], marks[3], marks[4], hands, most, attuned / 3600, (firstrun or -60) / 60, finished, missing, more, spare, ports_used))
os.exit(fails == 0 and 0 or 1)
