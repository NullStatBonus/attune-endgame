-- Plays whole routes with a tight quest log on the chains of an installed Attune: make real ATTUNE=<folder>.
-- The log is counted as the game does: quests nobody needs, and those the route takes and hands in.
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Instances", "Data/Quests", "Data/Guide", "Data/Orders", "Travel", "Chains", arg[1] or "AttuneEndgame/Route", "Shorten", "Learn", "Runs" } do
    assert(loadfile((f:find("/Route$") and f or "AttuneEndgame/" .. f) .. ".lua"))("AttuneEndgame", ns)
end
local real, T, C, R = dofile("build/real.lua"), ns.Travel, ns.Chains, ns.Route
for name, value in tostring(arg[2] or ""):gmatch("(%u+)=(%d+)") do if name == "PRICE" then ns.Runs.RUN = tonumber(value) else R[name] = tonumber(value) end end -- try other values, such as: tight.lua AttuneEndgame/Route RUN=7200
local words, all = setmetatable({}, { __index = function(_, k) return k end }), {}
for id in pairs(ns.TravelData.nodes) do all[id] = true end
local starts = { Alliance = { 0, -7523, -1233 }, Horde = { 1, 1600, -4400 } }
local sums, failed = {}, 0
-- COMPLETE=1 plays Complete dungeons: no quest for a dungeon may be left outside when it is entered.
local complete, missed = os.getenv("COMPLETE") and true or nil, 0
-- PERSONA=dungeon or raider plays another prepared order. The Trailblazer enters no dungeon.
local persona = os.getenv("PERSONA") or "completionist"
local show = ({ completionist = "123", dungeon = "12", raider = "1" })[persona]

-- The free places a visit needs, counted without the planner: every order of what gives a place back is tried.
local function needs(goals, done, on, key)
    local function open(ahead)
        local out = {}
        for _, g in ipairs(goals) do
            local want = not C.Complete(g, ahead) and C.Wanted(g, ahead) or {}
            for _, s in ipairs(g.order) do
                if want[s.id] and s.place and s.place.key == key and s.type ~= "Spacer" and not C.GATE[s.type] and C.Ready(g, s, ahead) then out[#out + 1] = s end
            end
        end
        return out
    end
    local function mark(ahead, same)
        for _, g in ipairs(goals) do for _, s in ipairs(g.order) do if s.same == same then ahead[s.id] = true end end end
    end
    local tries = 0
    local function worst(ahead, load, depth)
        local top, list = load, nil
        while true do
            local moved = false
            list = open(ahead)
            for _, s in ipairs(list) do
                if s.type ~= "Turn In" and s.type ~= "Quest" and not ahead[s.id] then
                    if s.type == "Pick Up" and not on[s.ref] then load = load + 1 end
                    mark(ahead, s.same); moved = true
                end
            end
            top = math.max(top, load)
            if not moved then break end
        end
        for _, s in ipairs(list) do
            tries = tries + 1
            if depth < 5 and tries < 300 then
                local copy, quick = {}, s.type == "Quest" and not on[s.ref]
                for id in pairs(ahead) do copy[id] = true end
                mark(copy, s.same)
                top = math.max(top, quick and load + 1 or 0, worst(copy, quick and load or load - 1, depth + 1))
            end
        end
        return top
    end
    local ahead = {}
    for id in pairs(done) do ahead[id] = true end
    return worst(ahead, 0, 0)
end

-- Each of the twelve routes is played by its own process. PART: side, share played, free places.
local part = os.getenv("PART")
local only, only_played, only_free = (part or ""):match("(%a+) (%S+) (%d+)")
-- arg[4]: runs = compare the next dungeons after every visit, as the game does. arg[5]: one faction only.
local compare = arg[4] == "runs"
if not part then
    local parts = {}
    for _, side in ipairs(arg[5] and { arg[5] } or { "Alliance", "Horde" }) do for _, played in ipairs { 0, 0.3, 0.6 } do for _, free in ipairs { 1, 4 } do parts[#parts + 1] = side .. " " .. played .. " " .. free end end end
    local out, bad = dofile("tests/split.lua")("tests/tight.lua", parts)
    failed = bad
    for _, text in ipairs(out) do
        for mode, a, b, c, d in text:gmatch("SUM (%a+) (%S+) (%S+) (%S+) (%S+)") do
            local s = sums[mode] or { 0, 0, 0, 0 }
            sums[mode] = s; s[1], s[2], s[3], s[4] = s[1] + a, s[2] + b, s[3] + c, s[4] + d
        end
    end
end
for _, side in ipairs(part and { only } or {}) do for _, mode in ipairs(arg[3] and { arg[3] } or { "prepared", "live" }) do for _, played in ipairs { tonumber(only_played) } do for _, free in ipairs { tonumber(only_free) } do
    local goals = {}
    for _, g in ipairs(C.Read { data = real.data, lang = words, faction = side, class = "HUNTER", entries = ns.Instances, zones = real.zones, places = ns.Places, quests = ns.Quests, shut = {}, log = function() end,
        market = { key = "market", at = T.ToWorld(ns.Markets[side][1][2], ns.Markets[side][1][3] / 100, ns.Markets[side][1][4] / 100), name = "auction house", market = true } }) do
        if g.entry.open ~= false and not g.entry.optional and show:find(g.class) and not (persona == "dungeon" and g.entry.kind == "raid") then goals[#goals + 1] = g end
    end
    local done = C.Finished(goals, function(s) return C.GATE[s.type] == true or s.type == "Gold" end)
    local on, carried, order = {}, 0, mode == "prepared" and R.Order(ns.Orders[side][persona]) or nil
    -- Somebody who took quests all over the place: every pickup outside that is open, and a share of the work in the order of the chains.
    local outside, n = {}, 0
    for _ = 1, played > 0 and 6 or 0 do for _, g in ipairs(goals) do
        local want = C.Wanted(g, done)
        for _, s in ipairs(g.order) do
            if want[s.id] and not done[s.id] and s.ref and s.place and not s.place.instance and not C.GATE[s.type] and C.Ready(g, s, done) then
                n = n + 1
                if s.type == "Pick Up" and carried < 18 or on[s.ref] and n % 10 < played * 10 then
                    outside[s.same] = true
                    for _, h in ipairs(goals) do for _, x in ipairs(h.order) do if x.same == s.same then done[x.id] = true end end end
                    if s.type == "Pick Up" and not on[s.ref] then on[s.ref], carried = true, carried + 1 elseif s.type == "Turn In" and on[s.ref] then on[s.ref], carried = nil, carried - 1 end
                end
            end
        end
    end end
    local max = 40
    local own = math.max(0, max - free - carried) -- quests nobody needs
    if played == 0 then own = max - 10 - free end
    local travel, at, before, clearing = T.New { faction = side, known = all }, starts[side], nil, nil
    local road, runs, short, seen, last, visits, over, slow = 0, 0, 0, {}, nil, 0, 0, 0
    local run, weigh, key, barred = nil, compare, false, 0
    local mine -- the game goes on from the route it had, unless another dungeon is to come first (Engine.lua)
    while visits < 400 do
        local have = own + carried
        local ask = { order = order, goals = goals, done = done, start = at, travel = travel, before = before, clearing = clearing,
            log = { have = have, max = max }, mine = mine, complete = complete, shakes = 3, onQuest = function(id) return on[id] == true end, locked = ns.Locked(function() return key end) }
        if weigh then
            local c = ns.Runs.Compare(ask, run)
            local new = c and c.best.run or nil
            if new and (c.best.fresh or not (run and run.key == new.key and run.full == new.full)) then ask.before, ask.mine = nil, c.best.fresh and c.best.route.keys or nil end
            run, weigh = new, false
        end
        local t = os.clock()
        ask.run = run
        local r = R.Build(ask)
        slow, mine = math.max(slow, os.clock() - t), r.keys
        local stop = r.stops[1]
        if not stop then
            local waits = {}
            for _, b in ipairs(r.blocked) do waits[b.goal.key] = true end
            for _, g in ipairs(goals) do if #g.order > 0 and not C.Complete(g, done) and not waits[g.key] then failed = failed + 1; print("FAIL", side, mode, "never finished: " .. g.key) end end
            break
        end
        clearing, visits, road = r.clearing, visits + 1, road + stop.travel
        if stop.place.instance and stop.key ~= last then
            runs, weigh = runs + 1, compare
            if stop.key == "in:dmeast" then key = true elseif ask.locked[stop.key] then barred = barred + 1 end
            if run and run.key == stop.key then run = nil end
            local need = needs(goals, done, on, stop.key)
            if have + need > max then short = short + 1 end
            for _, g in ipairs(complete and have + R.SPARE <= max and goals or {}) do
                local want = C.Complete(g, done) and {} or C.Wanted(g, done)
                for id, into in pairs(g.feeds or {}) do
                    local s = g.steps[id]
                    if want[id] and into[stop.key] and s.type == "Pick Up" and not done[id] and not on[s.ref] and s.place and s.place.at and not s.place.instance and not s.shut and C.Ready(g, s, done) then missed = missed + 1; print("MISSED", side, stop.key, s.ref) end
                end
            end
        end
        last = stop.key
        local fresh = {}
        for id in pairs(done) do fresh[id] = true end
        for _, id in ipairs(stop.ids) do fresh[id] = true end
        done = fresh
        local told = {}
        for _, s in ipairs(stop.steps) do if s.ref and not told[s.same] then told[s.same] = true
            if s.type == "Pick Up" and not on[s.ref] then on[s.ref], carried = true, carried + 1
            elseif (s.type == "Turn In" or s.type == "Quest") and on[s.ref] then on[s.ref], carried = nil, carried - 1
            elseif s.type == "Quest" and own + carried >= max then over = over + 1 end -- taken and handed in at once
            if own + carried > max then over = over + 1 end
        end end
        at, before = stop.place.at, {}
        for i = 2, #r.stops do before[i - 1] = r.stops[i].key end
    end
    if barred > 0 then failed = failed + 1; print("FAIL", side, mode, "a wing is entered before the one with its key") end
    if visits >= 400 then failed = failed + 1; print("FAIL", side, mode, "no end after 400 stops") end
    local s = sums[mode] or { 0, 0, 0, 0 }
    sums[mode] = s; s[1], s[2], s[3], s[4] = s[1] + road / 3600, s[2] + runs, s[3] + short, s[4] + over
    print(("%-8s %-8s %2d%% played, %d free: %3d stops, %4.1f h travel, %2d dungeon visits, %d without the room, %d pickups over the limit, slowest plan %3d ms"):format(side, mode, played * 100, free, visits, road / 3600, runs, short, over, slow * 1000))
end end end end
if missed > 0 then failed = failed + 1; print("FAIL", missed .. " quests were left outside a dungeon") end
if part then
    for mode, s in pairs(sums) do print("SUM " .. mode .. " " .. table.concat(s, " ")) end
    os.exit(failed == 0 and 0 or 1)
end
for mode, s in pairs(sums) do print(("tight log, %s: %.1f h travel, %d dungeon visits, %d without the room, %d pickups over the limit"):format(mode, s[1], s[2], s[3], s[4])) end
-- The prepared order was 22 times without the room before #73. One is left: nothing could be handed in before it.
if sums.prepared and (sums.prepared[3] > 1 or sums.prepared[4] > 0) then failed = failed + 1; print("FAIL a dungeon is entered without the room for its quests") end
-- Each wing of Dire Maul and Stratholme counts since #80: 265 visits for these twelve routes. The fewest possible are 258. Without wings it was 217.
-- The orders of the Dungeon Runner and the Raider have limits of their own since #99.
if compare and not arg[5] and sums.prepared[2] > ({ completionist = 265, dungeon = 254, raider = 48 })[persona] then failed = failed + 1; print("FAIL more dungeon visits than before: " .. sums.prepared[2]) end
os.exit(failed == 0 and 0 or 1)
