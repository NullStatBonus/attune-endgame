-- Plays whole routes on the chains of an installed Attune: make real ATTUNE=<folder>. Not part of CI, which has no Attune.
-- Finds what invented data cannot: rows with odd shapes, stops that never end, steps nobody can reach.
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Instances", "Data/Quests", "Data/Guide", "Data/Orders", "Travel", "Chains", "Route", "Shorten", "Learn" } do assert(loadfile("AttuneEndgame/" .. f .. ".lua"))("AttuneEndgame", ns) end
local real, T, C, R = dofile("build/real.lua"), ns.Travel, ns.Chains, ns.Route
assert(next(real.zones), "no zones were read: copy build/metaforge from another checkout, or run tools/build_quests.py")
local show = arg[1] == "show"
if arg[2] then R[arg[1]] = tonumber(arg[2]) end -- try another value, such as: real.lua WAIT 1800
local words = setmetatable({}, { __index = function(_, k) return k end })
local all = {}
for id in pairs(ns.TravelData.nodes) do all[id] = true end
local failed, plans = 0, 0
local function fail(...) failed = failed + 1; print("FAIL", ...) end
local starts = { Alliance = { { 0, -4821, -1155 }, { 1, 7940, 2500 }, { 1, -7180, -3780 } }, Horde = { { 1, 1600, -4400 }, { 0, -6650, -2150 }, { 1, 6720, -4640 } } }

-- Each start is played by its own process, unless a single run was asked for. PART: side and number of the start.
local part = os.getenv("PART")
if not part and not show then
    local out, bad = dofile("tests/split.lua")("tests/real.lua", { "Alliance 1", "Alliance 2", "Alliance 3", "Horde 1", "Horde 2", "Horde 3" })
    for _, text in ipairs(out) do local n, f = text:match("SUM (%d+) (%d+)"); plans, failed = plans + (n or 0), failed + (f or 0) end
    print(("real chains: %d plans, %d failed"):format(plans, math.max(failed, bad)))
    os.exit(bad == 0 and failed == 0 and 0 or 1)
end
local hours = {} -- the live planner's time for each start, to compare the prepared order with
for _, mode in ipairs(show and { "live" } or { "live", "prepared", "complete", "attunements", "complete-attunements" }) do for _, side in ipairs { "Alliance", "Horde" } do
    local order = mode ~= "live" and R.Order(ns.Orders[side].completionist) or nil
    local first = R.PRIORITIES[mode] or {} -- the priorities of the personas, each from one start
    for n, start in ipairs(starts[side]) do if (n == 1 or mode == "live" or mode == "prepared") and (not part or part == side .. " " .. n) then
        for _, class in ipairs { ({ "WARRIOR", "MAGE", "DRUID" })[n] } do
            for _, extras in ipairs { n == 3 } do
                local who = ("%s %s %s start %d%s"):format(mode, side, class, n, extras and " with extras" or "")
                local ok, err = xpcall(function()
                    local goals = {}
                    for _, g in ipairs(C.Read { data = real.data, lang = words, faction = side, class = class, entries = ns.Instances, zones = real.zones, places = ns.Places, quests = ns.Quests,
                        weekly = extras and ns.Weekly[(side == "Horde" and 2 or 0) + (mode == "live" and 1 or 2)].quest or nil,
                        earn = n == 2 and { [576] = true } or nil,
                        shut = n == 1 and {} or { [5126] = true, [5127] = true, [5306] = true }, -- the first is a weaponsmith
                        market = { key = "market", at = T.ToWorld(ns.Markets[side][1][2], ns.Markets[side][1][3] / 100, ns.Markets[side][1][4] / 100), name = "auction house", market = true },
                        log = function(t, ...) if t:find("FAILED") then fail(who, t:format(...)) end end }) do
                        if extras or g.entry.open ~= false and not g.entry.optional then goals[#goals + 1] = g end
                    end
                    -- Every step inside has its place in the order of the dungeon, and comes after what it needs there (#169).
                    for _, g in ipairs(mode == "live" and goals or {}) do for _, s in ipairs(g.order) do
                        local door = s.place and s.place.instance
                        local row = door and door.kind == "dungeon" and (ns.Inside[door.key] or {})
                        local function spots(step)
                            local id, first, last = step.type .. ":" .. tostring(step.ref), nil, nil
                            local about = ns.Steps[id]
                            for nth = 1, about and about.parts and #about.parts or 1 do
                                local at
                                for k = nth, 1, -1 do at = at or row[id .. "#" .. k] end
                                at = at or row[id]
                                if not at then return end
                                if last and at < last then fail(who, door.key .. ": the parts of " .. id .. " are out of order") end
                                first, last = first or at, at
                            end
                            return first, last
                        end
                        local own = row and spots(s)
                        if row and not own then fail(who, ("%s: %s %s has no place in the order inside"):format(door.key, s.type, tostring(s.ref))) end
                        local function late(step, seen)
                            local n, hits, text = 0, 0, nil
                            for _, id in ipairs(step.needs) do
                                local need = g.steps[id]
                                if need and not seen[id] then
                                    seen[id] = true
                                    local bad
                                    if need.place and need.place.instance == door then
                                        local _, last = spots(need)
                                        bad = last and last > own and need.type .. " " .. tostring(need.ref) or nil
                                    elseif not need.place then bad = late(need, seen) end
                                    n, hits, text = n + 1, hits + (bad and 1 or 0), text or bad
                                end
                            end
                            return (not step.any and hits > 0 or n > 0 and hits == n) and text or nil
                        end
                        local before = own and late(s, {})
                        if before then fail(who, ("%s: %s %s comes before %s, which it needs"):format(door.key, s.type, tostring(s.ref), before)) end
                    end end
                    -- The character is 60 and has every reputation. Items and kills come from the route.
                    local told = {}
                    local done = C.Finished(goals, function(s) return C.GATE[s.type] == true or s.type == "Gold" end)
                    for _, g in ipairs(goals) do for _, s in ipairs(g.order) do
                        local e = s.place and s.place.instance
                        if e and e.wings and not e.of then fail(who, ("%s: %s %s has no wing in ns.Wings"):format(g.key, s.type, tostring(s.ref))) end
                        if C.QUEST[s.type] and not (s.place and s.place.at) then fail(who, g.key .. ": quest " .. tostring(s.ref) .. " has no place") end
                    end end
                    local travel, at, visits = T.New { faction = side, known = all }, start, 0
                    local before, runs, clock, entered, opened, opening = nil, {}, 0, nil, 0, {}
                    for _, g in ipairs(goals) do if g.class == 1 then opening[g.key] = true end end
                    local moves, swaps, later, stood, sent = 0, 0, 0, 0, 0
                    while visits < 400 do
                        local r = R.Build { complete = first.complete, unlock = first.unlock, order = order, goals = goals, done = done, start = at, travel = travel, before = before, current = before and before[1], log = { have = 5, max = 20 } }
                        plans = plans + 1
                        -- The player rides around and loots on the way: the same steps are open, so the order should stay.
                        local shown = r
                        for k = 1, visits < 60 and visits % 3 == 0 and r.stops[2] and 4 or 0 do
                            local goal, part = r.stops[1].place.at, k / 5
                            local from = goal[1] == at[1] and { at[1], at[2] + (goal[2] - at[2]) * part, at[3] + (goal[3] - at[3]) * part } or { at[1], at[2], at[3] }
                            from[2], from[3] = from[2] + (k % 2 * 2 - 1) * 90, from[3] + (k > 2 and 90 or -90)
                            local keys, place = {}, {}
                            for i, s in ipairs(shown.stops) do keys[i] = s.key; place[s.key] = place[s.key] or i end
                            local again = R.Build { complete = first.complete, unlock = first.unlock, order = order, goals = goals, done = done, start = from, travel = travel, before = keys, current = keys[1], log = { have = 5, max = 20 } }
                            plans, moves = plans + 1, moves + 1
                            if again.stops[1].key ~= keys[1] then swaps = swaps + 1 end
                            for i = 2, math.min(7, #again.stops - 1) do
                                if again.stops[i].key ~= keys[i] then later = later + 1; break end
                            end
                            shown = again
                        end
                        if visits == 0 and show then
                            print(("== %s: %d stops%s, %d min, %d waiting"):format(who, #r.stops, r.more and "+" or "", r.seconds / 60, #r.blocked))
                            for i, s in ipairs(r.stops) do
                                local o = {}
                                for _, st in ipairs(s.steps) do o[#o + 1] = st.type .. " " .. tostring(st.ref) end
                                local g = {}
                                for k in pairs(s.goals) do g[#g + 1] = k end
                                print(("%2d class %d %-34s %3d min away, %3d min  [%s] %s"):format(i, s.rank, (s.place.name or "?") .. "/" .. tostring(s.place.zone or s.place.map or ""), s.travel / 60, s.work / 60, table.concat(g, ","), table.concat(o, ", ")))
                            end
                        end
                        -- Whoever stands at an open stop does it before leaving, or the tracker says why not.
                        for i = 2, visits % 15 == 0 and visits < 60 and math.min(#r.stops, 9) or 0 do
                            local s = r.stops[i]
                            local again = R.Build { complete = first.complete, unlock = first.unlock, order = order, goals = goals, done = done, start = s.place.at, travel = travel, log = { have = 12, max = 20 } }
                            local to = again.stops[1]
                            plans = plans + 1
                            local open = false
                            for _, id in ipairs(s.ids) do for _, g in ipairs(goals) do if g.steps[id] and not open and C.Ready(g, g.steps[id], done) and C.Wanted(g, done)[id] then open = true end end end
                            if open and not s.place.instance then
                                stood = stood + 1
                                if to.key ~= s.key and not (again.later and again.later.key == s.key) and travel.Cost(s.place.at, to.place.at, travel.State()) > R.HERE then sent = sent + 1 end
                            end
                        end
                        local stop = r.stops[1]
                        if not stop then
                            for _, b in ipairs(r.blocked) do
                                if not told[b.step.same] then told[b.step.same] = true; if show then print("   left:", b.goal.key, b.step.type, b.step.ref, b.step.where) end end
                            end
                            local waits = {}
                            for _, b in ipairs(r.blocked) do waits[b.goal.key] = true end
                            for _, g in ipairs(goals) do if #g.order > 0 and not C.Complete(g, done) and not waits[g.key] then fail(who, "never finished: " .. g.key) end end
                            break
                        end
                        local fresh = {} -- as in the game: a new table for every plan
                        for id in pairs(done) do fresh[id] = true end
                        for _, id in ipairs(stop.ids) do fresh[id] = true end
                        done = fresh
                        if stop.place.instance then runs[stop.key] = (runs[stop.key] or 0) + 1 end
                        local now = r.stops[1]
                        clock = clock + now.travel + now.work
                        for key in pairs(now.goals) do if opening[key] then opened = clock end end
                        if now.place.instance and not entered then entered = clock end
                        if show and (visits < 60 or visits > 385) then
                            local o2 = {}
                            for _, st in ipairs(stop.steps) do o2[#o2 + 1] = st.type .. " " .. tostring(st.ref) end
                            print("play", visits, stop.rank, stop.key, stop.place.name, table.concat(o2, ", "))
                        end
                        at, visits, before = stop.place.at, visits + 1, {}
                        for i = 2, #r.stops do before[i - 1] = r.stops[i].key end
                    end
                    local count = 0
                    for _, c in pairs(runs) do count = count + c end
                    print(("%-43s %3d stops, %4.1f h in all, first dungeon after %4.1f h, last attunement after %4.1f h, %2d dungeon visits; %d moves: first stop changed %d times, a later one %d; sent away from %d of %d open stops"):format(who, visits, clock / 3600, (entered or 0) / 3600, opened / 3600, count, moves, swaps, later, sent, stood))
                    local start_id = side .. n
                    if not order then hours[start_id] = clock elseif mode == "prepared" and clock > hours[start_id] then fail(who, "the prepared order takes longer than the live planner") end
                    if swaps > moves / 20 then fail(who, "the current stop keeps changing") end
                    if sent > 0 then fail(who, "sent away from a stop with open steps") end
                    if visits >= 400 then fail(who, "no end after 400 stops") end
                    if show then for k, c in pairs(runs) do print("   runs", k, c) end; print("   stops played", visits) end
                end, debug.traceback)
                if not ok then fail(who, err) end
                if show then return end
            end
        end
    end end
end end
if part then print(("SUM %d %d"):format(plans, failed)); os.exit(failed == 0 and 0 or 1) end
print(("real chains: %d plans, %d failed"):format(plans, failed))
os.exit(failed == 0 and 0 or 1)
