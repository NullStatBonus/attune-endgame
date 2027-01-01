-- luajit tests/run.lua: the plain Lua modules, no game needed.
local dir = "AttuneEndgame/"
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Instances", "Data/Quests", "Data/Guide", "Data/Orders", "Travel", "Chains", "Route", "Shorten", "Runs", "Learn" } do assert(loadfile(dir .. f .. ".lua"))("AttuneEndgame", ns) end
local fix = dofile("tests/fixture.lua")
local T, C, R = ns.Travel, ns.Chains, ns.Route
local passed, failed = 0, 0
local function test(name, fn)
    local ok, err = xpcall(fn, debug.traceback)
    if ok then passed = passed + 1 else failed = failed + 1; print("FAIL " .. name .. "\n" .. err) end
end
local function eq(a, b, what) if a ~= b then error((what or "value") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end
local function kinds(legs) local o = {}; for i, l in ipairs(legs) do o[i] = l.kind end; return table.concat(o, ">") end

local all = {}
for id in pairs(ns.TravelData.nodes) do all[id] = true end
local IF, SW, WS, TB = { 0, -4821, -1155 }, { 0, -8833, 479 }, { 1, 6799, -4742 }, { 1, -1197, 30 }

local function goals(keys, quests, more)
    local out = {}
    local o = { data = fix.data, lang = fix.lang, faction = "Alliance", class = "MAGE", entries = ns.Instances, zones = fix.zones, places = ns.Places, quests = quests }
    for k, v in pairs(more or {}) do o[k] = v end
    for _, g in ipairs(C.Read(o)) do
        if keys[g.key] then out[#out + 1] = g end
    end
    return out
end
local function ask(have) return function(s) return s.type == "Level" or have[s.type .. (s.ref or "")] == true end end
local function ask_done(quest) return function(s) return s.type == "Level" or C.QUEST[s.type] == true and s.ref == quest end end
local function build(g, have, more)
    local o = { goals = g, done = C.Finished(g, ask(have or {})), start = IF, travel = T.New { faction = "Alliance", known = all } }
    for k, v in pairs(more or {}) do o[k] = v end
    return R.Build(o)
end
local function keys(route) local o = {}; for i, s in ipairs(route.stops) do o[i] = s.key end; return o end
local function index(list, key) for i, k in ipairs(list) do if k == key then return i end end end

test("map and world positions agree both ways", function()
    local at = T.ToWorld(1455, 0.4, 0.5)
    local map, x, y = T.ToMap(at)
    eq(map, 1455); assert(math.abs(x - 0.4) < 1e-6 and math.abs(y - 0.5) < 1e-6)
end)
test("unknown flight points are never used", function()
    local legs = T.New { faction = "Alliance", known = {} }.Legs(IF, { 0, -14444, 510 }, "Booty Bay")
    assert(not kinds(legs):find("fly"), kinds(legs))
end)
test("at 60 a continent never looked at counts as known, a recorded one does not", function()
    local k = T.Known({ [32] = true }, 60)
    assert(k[45] and k[32] and not k[39], "all of the Eastern Kingdoms, only Theramore in Kalimdor")
    assert(not T.Known({ [32] = true }, 59)[45] and T.Known(nil, 60)[39] and next(T.Known(nil, 59)) == nil)
end)
local N = ns.Learn
test("own times replace the estimate after three runs, and one odd run changes little", function()
    eq(N.Value(nil, 90), 90); eq(select(2, N.Value({}, 90)), 0)
    eq(N.Value({ 60 }, 90), 75, "halfway after one run"); eq(N.Value({ 60, 70 }, 90), 70)
    eq(N.Value({ 60, 70, 65 }, 90), 65, "only own runs"); eq(N.Value({ 60, 70, 65, 300 }, 90), 67.5)
    local list = {}
    for i = 1, 20 do N.Add(list, i) end
    eq(#list, N.KEEP); eq(list[1], 12, "the newest are kept")
end)
test("a run goes on after a death or a reload, and breaks do not count", function()
    local run, over
    local clock = 1000
    local function look(secs, map, afk, dead)
        for _ = 1, secs / 5 do
            clock = clock + 5
            local ended
            run, ended = N.Run(run, map, clock, afk, dead)
            over = over or ended
        end
    end
    look(5, 230); look(600, 230); eq(run.secs, 600)
    look(300, 230, true); eq(run.secs, 600, "away from the keyboard")
    look(240, nil, false, true); look(5, 230); eq(run.secs, 845, "running back counts")
    look(300, nil, true, true); look(5, 230); eq(run.secs, 850, "a break as a ghost does not")
    clock = clock + 900; look(5, 230); eq(run.secs, 850, "a long gap"); run.secs = 845
    clock = clock + 40; N.Resume(run, clock); look(5, 230); eq(run.secs, 850, "a reload")
    assert(not over); look(130, nil); assert(over and not run and over.secs == 850, "left alive")
    over = nil; look(700, 230); look(120, nil); assert(not over); look(5, 230); eq(over.secs, 695, "back too late"); eq(run.secs, 0)
    over = nil; look(10, 230); look(5, 329); eq(over.map, 230); eq(run.map, 329, "another dungeon is another run")
end)
test("25 minutes of play count to the second, and two minutes outside do not end the run", function()
    local run, over
    local clock = 1000
    local function look(secs, map)
        for _ = 1, secs / 5 do clock = clock + 5; run, over = N.Run(run, map, clock, false, false) end
    end
    look(1505, 230); eq(run.secs, 1500); look(120, nil); assert(run and not over)
    look(5, nil); assert(not run); eq(over.secs, 1500)
end)
test("a run counts for the dungeon whose tasks were done there", function()
    local run = { secs = 3600, bosses = 0 }
    eq(N.Which(run, { brd = { 2, 4 } }, { "brd" }), "brd"); eq(N.Which(run, { brd = { 1, 4 } }, { "brd" }), nil, "left early")
    eq(N.Which({ secs = 3600, bosses = 3 }, {}, { "brd" }), "brd")
    eq(N.Which({ secs = 3600, bosses = 5 }, {}, { "lbrs", "ubrs" }), nil, "one map, two dungeons")
    eq(N.Which(run, { ubrs = { 1, 1 }, lbrs = { 0, 3 } }, { "lbrs", "ubrs" }), "ubrs")
    eq(N.Which(run, { ubrs = { 1, 1 }, lbrs = { 1, 1 } }, { "lbrs", "ubrs" }), nil, "cannot tell")
    eq(N.Which({ secs = 300, bosses = 9 }, {}, { "brd" }), nil, "too short")
end)
test("flights and ships take as long as others clocked them", function()
    local function secs(net, from, to, kind)
        for _, l in ipairs(net.Legs(from, to, "x")) do if l.kind == kind then return l.secs end end
    end
    local nodes, slow, fast = ns.TravelData.nodes, T.New { faction = "Alliance", known = all }, T.New { faction = "Alliance", known = all, wings = 1.2, roads = 1.1 }
    -- Seconds on a stopwatch: Sentinel Hill to Stormwind, Menethil Harbor to Southshore.
    for _, f in ipairs { { 4, 2, 82 }, { 7, 14, 110 } } do
        local got = secs(slow, nodes[f[1]], nodes[f[2]], "fly")
        assert(got and math.abs(got - f[3]) < f[3] * 0.05, f[1] .. " to " .. f[2] .. ": " .. tostring(got))
        assert(math.abs(secs(fast, nodes[f[1]], nodes[f[2]], "fly") - got / 1.2) < 0.01, "Frequent Flier")
    end
    -- One round trip of a ship.
    local known = { ["Ratchet"] = 351, ["Menethil Harbor"] = 329, ["Rut'theran Village"] = 316, ["Feathermoon Stronghold"] = 317 }
    local seen = 0
    for _, t in ipairs(ns.TravelData.transports) do
        local round = known[t.docks[1][4]]
        if round and #t.docks == 2 then
            seen = seen + 1
            local loop = t[3] / T.SAIL + t[4] + T.DOCK * 2
            assert(math.abs(loop - round) < round * 0.05, t.docks[1][4] .. ": " .. loop)
        end
    end
    eq(seen, 4)
    eq(N.Pace(30, 20), nil, "too short"); eq(N.Pace(1000, 100), nil, "a detour"); eq(N.Pace(120, 100), 1.2)
end)
test("Theramore to the Blasted Lands goes by Booty Bay, not Gadgetzan", function()
    local kalimdor, from, to = {}, { 1, -3825, -4440 }, { 0, -10999, -3380 }
    for id, n in pairs(ns.TravelData.nodes) do if n[1] == 1 then kalimdor[id] = true end end
    for _, known in ipairs { T.Known(kalimdor, 60), kalimdor } do
        local names = {}
        for i, l in ipairs(T.New { faction = "Alliance", known = known }.Legs(from, to, "goal")) do names[i] = l.name end
        local text = table.concat(names, ", ")
        -- Without a flight point in the Eastern Kingdoms the measured walk from Powderfuse Port is the shorter one.
        assert(text:find("Booty Bay") or known == kalimdor and text:find("Powderfuse"), text)
    end
end)
test("known flight points beat walking and join into one flight", function()
    local legs = T.New { faction = "Alliance", known = all }.Legs(IF, { 0, -14470, 470 }, "Booty Bay")
    local _, n = kinds(legs):gsub("fly", "")
    eq(n, 1, "flight legs in " .. kinds(legs))
end)
test("another continent needs a boat, and the enemy's transports are not offered", function()
    local a = kinds(T.New { faction = "Alliance", known = all }.Legs(IF, WS, "Everlook"))
    assert(a:find("boat") and not a:find("zeppelin"), a)
    local h = kinds(T.New { faction = "Horde", known = all }.Legs({ 0, 1568, 268 }, TB, "Thunder Bluff"))
    assert(h:find("zeppelin"), h)
end)
test("Feathermoon and Teldrassil cannot be walked to", function()
    local legs = T.New { faction = "Alliance", known = {} }.Legs({ 1, 6400, 500 }, { 1, 9950, 2300 }, "Darnassus")
    assert(kinds(legs):find("boat"), kinds(legs))
end)
local function hearth(ready) return { name = "Everlook", at = WS, cast = 10, cooldown = 3600, ready = ready } end
test("a ready hearthstone is used", function()
    local n = T.New { faction = "Alliance", known = all, teleports = { hearth(0) } }
    assert(kinds(n.Legs(IF, WS, "x")):find("^teleport"))
end)
test("the hearthstone finds its inn also when the name is not the flight point's", function()
    for _, n in ipairs { "Stormwind City", "Trade District", "Ironforge", "Theramore Isle", "Goldshire", "Darnassus", "Everlook", "Feathermoon Stronghold", "Deepwater Tavern", "Lion's Pride Inn", "The Salty Sailor Tavern" } do
        assert(T.Inn(n, "Alliance"), n)
    end
    assert(T.Inn("Stormwind City", "Alliance")[1] == 0 and T.Inn("Theramore Isle", "Alliance")[1] == 1)
    for part, town in pairs(ns.CityParts) do assert(T.Inn(part, "Alliance") or T.Inn(part, "Horde"), part .. " in " .. town) end
    assert(not T.Inn("Stormwind City", "Horde") and not T.Inn("Nowhere", "Alliance"))
end)
test("a short cooldown is waited out, a long one is not", function()
    assert(kinds(T.New { faction = "Alliance", known = all, teleports = { hearth(120) } }.Legs(IF, WS, "x")):find("^wait>teleport"))
    assert(not kinds(T.New { faction = "Alliance", known = all, teleports = { hearth(3500) } }.Legs(IF, WS, "x")):find("teleport"))
end)
test("a used hearthstone is on cooldown for the rest of the route, and comes back", function()
    local n = T.New { faction = "Alliance", known = all, teleports = { hearth(0) } }
    local s = n.State()
    local _, use = n.Go(IF, WS, s); eq(use, 1)
    local _, again = n.Cost(IF, WS, s); eq(again, nil)
    s.clock = s.clock + 3600
    _, again = n.Cost(IF, WS, s); eq(again, 1)
end)
test("a hearthstone is not spent to save a few seconds", function()
    local near = { 0, -4850, -1000 }
    local n = T.New { faction = "Alliance", teleports = { { name = "x", at = near, cast = 10, cooldown = 3600, ready = 0 } } }
    local _, use = n.Cost(IF, near); eq(use, nil)
end)

test("Attune data problems are named", function()
    eq(C.Problem(nil, {}), "missing"); eq(C.Problem({ attunes = {}, steps = { {} }, questGivers = {} }, {}), "changed")
    eq(C.Problem(fix.data, fix.lang), nil)
end)
test("a prepared order is followed, and whoever stands at an open stop does it first", function()
    local function row(id, where, ref) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = "Quest", STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = { row(10, "Ironforge", 1001), row(20, "Burning Steppes", 1002), row(30, "Winterspring", 1003),
        { ID_ATTUNE = "390", ID = "40", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10&20&30", STAGE = "40" } } }
    local g = goals({ brd = true }, nil, { data = data })
    local function refs(more) local o = {}; for i, s in ipairs(build(g, nil, more).stops) do o[i] = s.steps[1].ref end; return table.concat(o, " ") end
    local order = R.Order("Q1003 Q1002 Q1001")
    local plain, shorter = build(g, nil, { start = SW, order = order, shorten = false }), build(g, nil, { start = SW, order = order })
    eq(order[1], "Quest:1003:"); eq(R.Order(nil), nil); eq(R.Order("Q1003 Q1002 Q1001"), order, "read once")
    eq(refs { start = SW, order = order, shorten = false }, "1003 1002 1001", "as prepared")
    -- The order is only a first guess: from here another way is shorter.
    assert(shorter.seconds < plain.seconds and #shorter.stops == #plain.stops, "the whole route got shorter")
    eq(table.concat(build(g, nil, { start = SW, order = order, mine = shorter.keys }).keys, " "), table.concat(shorter.keys, " "), "the next plan goes on from it")
    assert(refs { start = SW }:find("^100[12]"), "the live planner starts nearby")
    local giver = T.ToWorld(1455, 0.4, 0.5)
    eq(refs { start = giver, order = order, log = { have = 5, max = 20 } }, "1001 1002 1003", "the one right here is first, and then the way without going back")
    -- The map does not know every step. Nothing may get lost.
    local some = refs { start = SW, order = R.Order("Q1003 Q1002"), shorten = false }
    assert(some:find("1001") and some:find("1003 1002"), some)
    eq(refs { start = SW, order = R.Order("Q77 Q78") }, refs { start = SW }, "a map that knows none of the steps is left out")
end)
test("a quest that only serves a raid that is not open is left out, with all that leads to it", function()
    local function row(id, kind, ref, follows) return { ID_ATTUNE = "365", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "Upper Blackrock Spire", ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "365" } }, questGivers = {}, steps = { row(5, "Level", 55), row(10, "Item", 18987, "5"), row(20, "Pick Up", 7761, "10"), row(30, "Kill", 10363, "20"), row(40, "Turn In", 7761, "30"), row(50, "Spacer", "", "40"),
        row(60, "Pick Up", 5102, "5"), row(70, "Kill", 10363, "60"), row(80, "Turn In", 5102, "70"), row(90, "End", 0, "50&80") } }
    local g = goals({ ubrs = true }, nil, { data = data, quests = { [5102] = {}, [7761] = ns.Quests[7761] } })[1]
    for _, id in ipairs { 10, 20, 30, 40 } do eq(g.steps["365-" .. id], nil, id) end
    for _, id in ipairs { 5, 50, 60, 70, 80, 90 } do assert(g.steps["365-" .. id], id) end
    assert(C.Complete(g, C.Finished({ g }, function(s) return s.ref == 5102 or s.ref == 55 end)), "the chain ends without it")
    -- Once the raid opens, the quest is back.
    local bwl; for _, e in ipairs(ns.Instances) do if e.key == "bwl" then bwl = e end end
    bwl.open = nil
    local again = goals({ ubrs = true }, nil, { data = data, quests = { [5102] = {}, [7761] = ns.Quests[7761] } })[1]
    bwl.open = false
    assert(again.steps["365-40"])
end)
test("a quest for a trade the player does not have is left out, with its kill and its item", function()
    local function row(id, kind, ref, follows) return { ID_ATTUNE = "345", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "Lower Blackrock Spire", ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "345" } }, questGivers = {}, steps = { row(5, "Level", 55), row(10, "Pick Up", 5306, "5"), row(20, "Kill", 9236, "10"), row(30, "Turn In", 5306, "20"),
        row(60, "Pick Up", 4866, "5"), row(70, "Kill", 10596, "60"), row(80, "Turn In", 4866, "70"), row(90, "End", 0, "30&80") } }
    local quests = { [5306] = ns.Quests[5306], [4866] = {} }
    local g = goals({ lbrs = true }, nil, { data = data, quests = quests, shut = { [5306] = true } })[1]
    for _, id in ipairs { 10, 20, 30 } do eq(g.steps["345-" .. id], nil, id) end
    for _, id in ipairs { 60, 70, 80, 90 } do assert(g.steps["345-" .. id], id) end
    assert(goals({ lbrs = true }, nil, { data = data, quests = quests })[1].steps["345-30"], "a weaponsmith keeps it")
end)
test("a blacksmith gets the two quests Attune leaves out, and the chain waits for them", function()
    local function row(id, kind, ref, follows) return { ID_ATTUNE = "365", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "Upper Blackrock Spire", ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "365" } }, questGivers = {}, steps = { row(5, "Level", 55), row(60, "Pick Up", 5102, "5"), row(70, "Kill", 10363, "60"), row(80, "Turn In", 5102, "70"), row(90, "End", 0, "80") } }
    local quests = { [5102] = {}, [5126] = ns.Quests[5126], [5127] = ns.Quests[5127] }
    local function refs(shut)
        local g, out = goals({ ubrs = true }, nil, { data = data, quests = quests, shut = shut })[1], {}
        for _, s in ipairs(g.order) do if C.QUEST[s.type] then out[s.type .. s.ref] = s end end
        return out, g
    end
    local got, g = refs {}
    assert(got.Quest5126 or got["Turn In5126"], "Lorax's Tale"); assert(got["Pick Up5127"] and got["Turn In5127"], "The Demon Forge")
    eq(got.Work5127.place.instance.key, "ubrs"); eq(got["Pick Up5127"].place.map, 1452, "Lorax is in Winterspring")
    local function done(but) return C.Finished({ g }, function(s) return s.ref ~= but end) end
    assert(not C.Complete(g, done(5127)), "not done without it"); assert(C.Complete(g, done()))
    got, g = refs { [5126] = true, [5127] = true }
    for k in pairs(got) do assert(not k:find("512[67]"), k) end
    assert(C.Complete(g, C.Finished({ g }, function() return true end)))
end)
test("of two versions of a quest only the one that was taken is wanted", function()
    local function row(id, kind, ref, follows) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "Stormwind City", ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "390" } }, questGivers = {}, steps = { row(10, "Quest", 6403), row(20, "Quest", 99435), row(30, "Quest", 6501, "10|20"),
        { ID_ATTUNE = "390", ID = "40", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "30", STAGE = "40" } } }
    local quests = {}
    for _, id in ipairs { 6403, 99435 } do quests[id] = { take = ns.Quests[id].take, give = ns.Quests[id].give } end
    quests[6501] = ns.Quests[6501] -- with what it asks for: neither version may be a must
    quests[6403].take = { 1453, 69.6, 86.0, "Reginald Windsor" } -- where Attune has him, away from Squire Rowe
    local g = goals({ brd = true }, nil, { data = data, quests = quests })
    local function refs(have)
        local want, out = C.Wanted(g[1], have), {}
        for _, s in ipairs(g[1].order) do if want[s.id] and s.type == "Turn In" then out[#out + 1] = s.ref end end
        return table.concat(out, " ")
    end
    eq(refs {}, "6403 99435 6501", "both are open at first")
    eq(refs { ["390-20~a"] = true }, "99435 6501"); eq(refs { ["390-10~a"] = true }, "6403 6501")
    local other = C.Finished(g, function(s) return s.ref == 99435 or C.GATE[s.type] == true end)
    assert(C.Ready(g[1], g[1].steps["390-30~a"], other), "Squire Rowe's version opens the next quest too")
    local taken = 0
    for _, stop in ipairs(build(g, nil, { start = SW }).stops) do for _, s in ipairs(stop.steps) do if s.type == "Pick Up" and s.ref ~= 6501 then taken = taken + 1 end end end
    eq(taken, 1, "the route takes one of them")
end)
test("a pickup in a city comes before the zone where it is handed in", function()
    local function row(id, kind, ref, follows) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "", ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "390" } }, questGivers = {}, steps = { row(10, "Pick Up", 4726), row(20, "Turn In", 4726, "10"), row(30, "Pick Up", 4766), row(40, "Turn In", 4766, "30"),
        { ID_ATTUNE = "390", ID = "50", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "20&40", STAGE = "50" } } }
    local g = goals({ brd = true }, nil, { data = data, quests = ns.Quests })
    local forge, order = T.ToWorld(1455, 0.5, 0.5), R.Order("P4726 P4766 T4766 T4726")
    local function first(more) local o = { start = forge, order = order }; for k, v in pairs(more or {}) do o[k] = v end; return build(g, nil, o).stops[1].steps[1].ref end
    eq(first(), 4766, "Stormwind by tram, then the Burning Steppes once")
    eq(first { before = { "1428:65.2:24.0" } }, 4726, "the current stop is not left for it")
    eq(first { pin = "brd" }, 4726, "a goal put first keeps its order")
end)
test("the only way on foot between north and south is through Blackrock Mountain", function()
    local tinkee, thorium, vigil = T.ToWorld(1428, 0.652, 0.24), ns.TravelData.nodes[74], ns.TravelData.nodes[71]
    local foot = T.New { faction = "Alliance", known = {} }
    local through = foot.Cost(thorium, tinkee, foot.State())
    assert(through > 1.3 * T.Distance(thorium, tinkee) * T.WIND / 11.2, "not straight over the mountain")
    assert(through < math.huge and foot.Cost(tinkee, thorium, foot.State()) < math.huge)
    -- From Ironforge the flight to Morgan's Vigil is the better one, and Thorium Point stays right for Searing Gorge.
    local fly = T.New { faction = "Alliance", known = { [6] = true, [71] = true, [74] = true } }
    local function by(to) for _, leg in ipairs(fly.Legs(T.ToWorld(1455, 0.5, 0.5), to, "there", fly.State())) do if leg.kind == "fly" then return leg.name end end end
    assert(by(tinkee):find("Morgan's Vigil", 1, true), by(tinkee)); assert(by(T.ToWorld(1427, 0.39, 0.39)):find("Thorium Point", 1, true))
    -- Riverglades has a road to the Badlands in the north and one to Redridge in the south.
    eq(T.Zone({ 0, -7000, -3449 }), 1418); eq(T.Zone({ 0, -9200, -2200 }), 1433); eq(T.Zone(vigil), 1428); eq(T.Zone(thorium), 1427)
    -- The dungeons inside can be reached from both sides.
    for _, from in ipairs { thorium, vigil } do assert(foot.Cost(from, { 0, -7523, -1233 }, foot.State()) < math.huge) end
end)
test("nobody rides over the mountains from Stormwind to the Burning Steppes", function()
    local n, brd = ns.TravelData.nodes, { 0, -7178, -929 }
    local stormwind, vigil, lakeshire, darkshire = n[2], n[71], n[5], n[12]
    eq(T.Zone(stormwind), 1429, "a city belongs to the zone around it"); eq(T.Zone(lakeshire), 1433); eq(T.Zone(darkshire), 1431); eq(T.Zone(n[70]), 1428)
    eq(T.Zone(T.ToWorld(1429, 0.48, 0.42)), 1429, "Northshire")
    local fly = T.New { faction = "Alliance", known = { [2] = true, [71] = true, [5] = true, [74] = true, [6] = true } }
    local legs = fly.Legs(stormwind, brd, "there", fly.State())
    eq(legs[1].kind, "fly"); assert(#legs == 2 and legs[2].secs < 300, "then a short ride")
    -- On foot the pass is the way, also from Redridge, which lies right below it.
    local foot = T.New { faction = "Alliance", known = {} }
    assert(foot.Cost(stormwind, brd, foot.State()) > 1.3 * T.Distance(stormwind, brd) * T.WIND / 11.2, "round through Redridge")
    assert(foot.Cost(lakeshire, vigil, foot.State()) < 2 * T.Distance(lakeshire, vigil) * T.WIND / 11.2, "the pass is near Lakeshire")
end)
-- Known ways on foot: from, to, the crossings on the way, and the least and most yards.
local WAYS = {
    { 2, 71, "Stormwind to Morgan's Vigil", { "elwynn_forest_to_redridge", "redridge_mountains_to_burning" }, 4500, 6000 },
    { 6, 74, "Ironforge to Thorium Point", { "dun_morogh_to_loch", "loch_modan_to_badlands", "badlands_to_searing" }, 6500, 9000 },
    { 74, 70, "Thorium Point to Flame Crest", { "searing_gorge_to_burning" }, 3300, 5000 },
    { 7, 6, "Menethil to Ironforge", { "wetlands_to_loch", "loch_modan_to_dun" }, 6500, 9000 },
    { 16, 7, "Refuge Pointe to Menethil", { "arathi_highlands_to_wetlands" }, 3500, 5000 },
    { 65, 52, "Talonbranch Glade to Everlook", { "felwood_to_winterspring" }, 3000, 5000 },
    { 52, 3242, "Everlook to Tainted Foothills", { "winterspring_to_mount_hyjal" }, 4000, 6000 },
    { 5, 3276, "Lakeshire to Farholde Keep", { "redridge_mountains_to_riverglades" }, 3500, 5500 },
    { 28, 64, "Astranaar to Talrendis Post", { "ashenvale_to_azshara" }, 4000, 6500 },
    { 26, 65, "Auberdine to Talonbranch Glade", { "darkshore_to_ashenvale", "ashenvale_to_felwood" }, 9000, 14500 },
}
test("ways on foot lead through the crossings of the zones", function()
    local n, names = ns.TravelData.nodes, {}
    for line in io.lines(dir .. "Data/Walks.lua") do
        local i, name = line:match("^    { .- }, %-%- (%d+) (%S+)$")
        if i then names[tonumber(i)] = name end
    end
    for _, w in ipairs(WAYS) do
        local a, b, at = n[w[1]], n[w[2]], 0
        local yards = T.Walk(a, b)
        assert(yards >= w[5] and yards <= w[6], w[3] .. ": " .. yards)
        assert(math.abs(yards - T.Walk(b, a)) < 2, w[3] .. " and back")
        for _, part in ipairs(w[4]) do
            local on
            for i, name in pairs(names) do
                local side = ns.Walks.sides[i]
                if name:find(part, 1, true) and T.Walk(a, side) + T.Walk(side, b) < yards * 1.12 + 60 then on = true end
            end
            assert(on, w[3] .. " misses " .. part)
        end
    end
end)
test("the zones on the way are named, one after the other", function()
    local n = ns.TravelData.nodes
    local function zones(a, b) local out = {}; for i, c in ipairs(T.Crossings(a, b)) do out[i] = c[1]; assert(c.from ~= c[1] or T.Zone(a) == "blackrock") end; return table.concat(out, " ") end
    local silithus, crater = T.ToWorld(1451, 0.632, 0.553), T.ToWorld(1449, 0.5, 0.4)
    eq(zones(silithus, crater), "1449"); eq(zones(crater, silithus), "1451")
    local c = T.Crossings(silithus, crater)[1]
    eq(T.Zone(c.at), 1451, "the waypoint starts on this side"); eq(c.to[4], 1449); eq(c.from, 1451)
    eq(zones(crater, T.ToWorld(1449, 0.7, 0.7)), "", "the same zone")
    eq(zones(n[65], n[52]), "1452", "Felwood to Winterspring, not by Moonglade, which has the same tunnel")
    eq(zones(n[26], n[65]), "1440 1448", "Darkshore to Felwood"); eq(zones(n[6], n[74]), "1432 1418 1427", "Ironforge to Searing Gorge")
    eq(zones(n[74], n[70]), "1428", "through the mountain"); eq(zones({ 0, -7523, -1233 }, n[70]), "1428", "out of the mountain")
    eq(zones(n[70], { 0, -7523, -1233 }), "", "into the mountain"); eq(zones(n[2], n[26]), "", "over the sea")
    -- From every flight master to every other: the last zone is the one to go to, and none comes twice.
    for _, a in pairs(n) do for _, b in pairs(n) do
        if a[1] == b[1] and T.Walk(a, b) < math.huge and T.Distance(a, b) >= T.NEAR and type(T.Zone(b)) == "number" and T.Zone(a) ~= "village" and T.Zone(b) ~= 1438 and T.Zone(a) ~= T.Zone(b) then
            local list, seen = T.Crossings(a, b), {}
            assert(list[1], a[5] .. " to " .. b[5] .. ": no zone")
            for _, x in ipairs(list) do assert(not seen[x[1]], a[5] .. " to " .. b[5] .. ": twice " .. x[1]); seen[x[1]] = true end
        end
    end end
end)
test("the walking data is whole", function()
    local W, n = ns.Walks, ns.TravelData.nodes
    for i, side in ipairs(W.sides) do
        assert(W.bends[side[4]] or side[4] == 1430 or side[4] == 1419, "no bends for zone " .. side[4]); eq(#W.far[i], i - 1)
        for j = 1, i - 1 do assert(W.sides[j][1] ~= side[1] or W.far[i][j] >= 0, "no way between crossings " .. i .. " and " .. j) end
        local zone = T.Zone(side)
        local other = false
        for _, s in ipairs(W.sides) do other = other or s[4] == zone and T.Distance(s, side) < 620 end
        -- 95 and 96: where the Hinterlands, Hillsbrad and Alterac meet. The map of zones is too coarse there.
        assert(zone == side[4] or zone == "blackrock" or other or i == 95 or i == 96, "crossing " .. i .. " lies in zone " .. tostring(zone))
    end
    for key, ways in pairs(W.fixed) do
        local c, x, y = key:match("(%-?%d+):(%-?%d+):(%-?%d+)")
        for to, yards in pairs(ways) do if to ~= "zone" and yards >= 0 then
            local b = W.sides[to]
            if not b then local c2, x2, y2 = to:match("(%-?%d+):(%-?%d+):(%-?%d+)"); b = { tonumber(c2), tonumber(x2), tonumber(y2) } end
            assert(yards >= T.Distance({ tonumber(c), tonumber(x), tonumber(y) }, b), key .. " to " .. to .. " is shorter than a straight line")
        end end
    end
    for id, a in pairs(n) do
        assert(W.fixed[("%d:%d:%d"):format(a[1], a[2], a[3])], "not measured: " .. a[5])
        for other, b in pairs(n) do if a[1] == b[1] and other ~= id then
            local yards = T.Walk(a, b)
            assert(yards >= T.Distance(a, b) * 0.99, a[5] .. " to " .. b[5] .. " is shorter than a straight line")
            local island = id == 41 or other == 41 or id == 27 or other == 27
            assert(island or yards < math.huge, "no way from " .. a[5] .. " to " .. b[5])
        end end
    end
end)
test("a step to the side changes a ride by no more than that step", function()
    local n = ns.TravelData.nodes
    local function moved(p, dx, dy) return { p[1], p[2] + dx, p[3] + dy } end
    -- The gate of a dungeon in the mountains, a flight master behind a cliff, the landing of the teleport to Ironforge, and the far dock of Menethil.
    local blackmaw = { 1, 4216, -5229 }
    for _, s in ipairs { { 0, 1 }, { 1, 0 }, { 0, 60 }, { -60, 0 } } do
        assert(math.abs(T.Walk(moved(n[559], s[1], s[2]), n[3242]) - T.Walk(n[559], n[3242])) < 65, "Summit of Eternity")
        assert(math.abs(T.Walk(moved(blackmaw, s[1], s[2]), n[44]) - T.Walk(blackmaw, n[44])) < 65, "Blackmaw Hold")
    end
    assert(T.Walk({ 0, -4613, -915 }, n[6]) < 700, "the teleport lands in Ironforge")
    eq(T.Zone({ 0, -4613, -915 }), 1426)
    for _, t in ipairs(ns.TravelData.transports) do for _, d in ipairs(t.docks) do
        if d[4] == "Menethil Harbor" then assert(T.Walk(d, n[8]) < 9000, "out of Menethil Harbor") end
    end end
    assert(T.Walk({ 1, 8400, 320 }, { 1, 8400, 280 }) == math.huge or T.Zone({ 1, 8400, 280 }) == 1438, "nobody walks off Teldrassil")
    assert(T.Walk({ 0, -4831, -1242 }, { 0, -4831, -1243 }) < 5, "between the tram and the flight master of Ironforge")
    assert(math.abs(T.Walk({ 1, -814, -3955 }, n[23]) - T.Walk({ 1, -814, -3956 }, n[23])) < 5, "Durotar, across the water from Ratchet")
    eq(ns.Walks.fixed["1:2722:-3881"].zone, 1447, "Talrendis Post is in Azshara")
end)
test("a portal leads from Rut'theran Village up to Darnassus", function()
    local foot = T.New { faction = "Alliance", known = {} }
    local village, enclave = ns.TravelData.nodes[27], T.ToWorld(1457, 0.354, 0.084)
    local up = foot.Cost(village, enclave, foot.State())
    assert(up < 0.5 * T.Distance(village, enclave) * T.WIND / 11.2, "not ridden: " .. up); eq(math.floor(foot.Cost(enclave, village, foot.State())), math.floor(up))
end)
test("nobody rides over the mountains around Mount Hyjal and Winterspring", function()
    local n, foothills, everlook = ns.TravelData.nodes, 3242, 52
    eq(T.Zone(n[559]), 2482); eq(T.Zone(n[foothills]), 2482); eq(T.Zone(n[everlook]), 1452)
    eq(T.Zone(n[65]), 1448, "Felwood"); eq(T.Zone(n[49]), 1450, "Moonglade"); eq(T.Zone(n[44]), 1447, "Azshara")
    -- The player stands near the flight master of the foothills and wants to go to the Eastern Kingdoms.
    local fly = T.New { faction = "Alliance", known = { [foothills] = true, [everlook] = true, [65] = true, [26] = true, [27] = true } }
    local legs = fly.Legs({ 1, 4700, -2900 }, n[6], "there", fly.State())
    assert(legs[1].name:find("Tainted Foothills", 1, true), "the flight master in Hyjal, not the one in Felwood: " .. legs[1].name); eq(legs[2].kind, "fly")
    -- From the south-west corner the first step was once the boat in Auberdine, straight over the mountains.
    legs = fly.Legs({ 1, 4582, -1653 }, n[6], "there", fly.State())
    assert(legs[1].name:find("Tainted Foothills", 1, true), "not the dock in Auberdine: " .. legs[1].name); eq(legs[1].to, "fly"); eq(legs[2].kind, "fly")
    -- On foot the way out is the gorge and then the tunnel.
    local foot = T.New { faction = "Alliance", known = {} }
    local out = foot.Cost(n[foothills], n[65], foot.State())
    assert(out < math.huge and out > 2 * T.Distance(n[foothills], n[65]) * T.WIND / 11.2, "through Winterspring")
end)
test("a kill that more goals need than the order names is still done on the same visit", function()
    local function row(id, kind, where, ref) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = { row(10, "Kill", "Blackrock Depths", 9001), row(20, "Kill", "Blackrock Depths", 9001), row(30, "Kill", "Blackrock Depths", 9001),
        row(40, "Quest", "Burning Steppes", 1002), row(50, "Quest", "Winterspring", 1003),
        { ID_ATTUNE = "390", ID = "60", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10&20&30&40&50", STAGE = "60" } } }
    local r = build(goals({ brd = true }, nil, { data = data }), nil, { start = SW, order = R.Order("K9001 K9001 Q1002 Q1003") })
    eq(#r.stops, 3, "one visit"); eq(#r.stops[1].ids, 3, "all three")
end)
test("every prepared order is whole: known kinds, no quest handed in before it is taken", function()
    for _, side in ipairs { "Alliance", "Horde" } do for _, persona in ipairs { "completionist", "raider", "dungeon", "trailblazer" } do
        local text = ns.Orders[side][persona]
        local list, taken = R.Order(text), {}
        eq(#list, select(2, text:gsub("%S+", "")), side .. " " .. persona)
        assert(#list > 30, persona)
        for _, key in ipairs(list) do
            local kind, ref = key:match("^(.-):(%d+):$")
            if kind == "Pick Up" then assert(not taken[ref], "taken twice: " .. ref); taken[ref] = true end
            if kind == "Turn In" then assert(taken[ref], "handed in before it is taken: " .. ref) end
        end
    end end
end)
test("a level in the middle of a chain hides nothing before it", function()
    local function row(id, kind, ref, needs, stage) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "Ironforge", ID_WOWHEAD = tostring(ref), FOLLOWS = needs, STAGE = tostring(stage) } end
    local data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = { row(10, "Quest", 1001, "0", 10), row(20, "Level", 55, "10", 20), row(25, "Rep", 9000, "20", 25),
        row(27, "Spacer", "", "25", 27), row(30, "Quest", 1005, "27", 30), row(40, "End", 0, "30", 40) } }
    local g = goals({ brd = true }, nil, { data = data })
    local first = build(g, { Rep9000 = true }).stops[1]
    eq(first.steps[1].ref, 1001, "the quest before the level comes first")
    eq(#first.steps, 1, "the one after it is not open yet")
    local done = C.Finished(g, ask { Rep9000 = true, Quest1005 = true })
    assert(done["390-10"], "a quest after the level still proves the one before it")
end)
test("a finished hand-in proves the steps before it", function()
    local g = goals { brd = true }
    local done = C.Finished(g, ask { ["Turn In1001"] = true })
    eq(done["390-20"], true)
    eq(done["390-30"], nil)
    eq(done["390-60"], true); eq(done["390-40"], true)
    eq(done["390-50"], nil)
end)
test("all quests are collected before the dungeon", function()
    local k = keys(build(goals { brd = true }))
    local run = index(k, "in:brd")
    assert(index(k, "1455:40.0:50.0") < run and index(k, "1428:84.0:69.0") < run, table.concat(k, " "))
    local runs = 0
    for _, key in ipairs(k) do if key == "in:brd" then runs = runs + 1 end end
    eq(runs, 1, "dungeon runs")
end)
test("the route starts from where the player is", function()
    eq(build(goals { brd = true }, nil, { start = IF }).stops[1].key, "1455:40.0:50.0")
    eq(build(goals { brd = true }, nil, { start = { 0, -8365, -2738 } }).stops[1].key, "1428:84.0:69.0")
end)
test("one quest shared by two chains is one step", function()
    local r = build(goals { brd = true, lbrs = true })
    for _, s in ipairs(r.stops) do if s.key == "1428:84.0:69.0" then eq(#s.steps, 1); eq(s.goalCount, 2); return end end
    error("stop missing")
end)
test("a reputation gate blocks its followers and is reported", function()
    local r = build(goals { lbrs = true })
    eq(index(keys(r), "1452:60.0:38.0"), nil)
    eq(r.blocked[1].step.type, "Rep")
    assert(index(keys(build(goals { lbrs = true }, { Rep9000 = true })), "1452:60.0:38.0"))
end)
test("a reputation the player wants to earn is a stop of its own, and opens what waits for it", function()
    local function row(id, kind, ref, follows, where) return { ID_ATTUNE = "405", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where or "Azshara", ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local data = { attunes = { { ID = "405" } }, questGivers = {}, steps = { row(5, "Level", 45), row(10, "Rep", 0, "5", "576"), row(20, "Pick Up", 92066, "10"), row(30, "Turn In", 92066, "20"), row(40, "End", 0, "30") } }
    local quests = { [92066] = { take = { 1447, 60, 30, "Lorekeeper Nok" }, give = { 1447, 60, 30, "Lorekeeper Nok" } }, [8460] = ns.Quests[8460] }
    local function plan(earn, met)
        local g = goals({ blackmaw = true }, nil, { data = data, quests = quests, earn = earn })
        return build(g, nil, { done = C.Finished(g, function(s) return s.type == "Level" or (met or {})[s.type .. s.ref] == true end) }), g[1]
    end
    local r = plan(); eq(#r.stops, 0, "nobody asked for it"); eq(r.blocked[1].step.type, "Rep")
    local g; r, g = plan { [576] = true }
    eq(#r.stops, 2); eq(r.stops[1].place.map, 1448, "Felwood")
    local said = {}
    for i, s in ipairs(r.stops[1].steps) do said[i] = s.type end
    eq(table.concat(said, " "), "Pick Up Work Turn In Earn", "the quest first: it gives some of it")
    eq(r.stops[2].steps[1].ref, 92066)
    -- The reputation is there: neither the quest nor the camp is needed.
    r = plan({ [576] = true }, { Earn0 = true }); eq(#r.stops, 1); eq(r.stops[1].steps[1].ref, 92066)
    -- Too low for the quest that helps: it waits, and says so.
    g = goals({ blackmaw = true }, nil, { data = data, quests = quests, earn = { [576] = true } })
    r = build(g, nil, { done = C.Finished(g, function() return false end) })
    eq(#r.stops, 0, "not offered yet"); eq(r.blocked[1].step.type, "Level"); eq(r.blocked[1].step.ref, 45)
    -- Two goals need the same standing: it is earned once, also on a prepared route.
    data.attunes[2] = { ID = "345" }
    for _, s in ipairs { row(110, "Rep", 0, "0", "576"), row(120, "Pick Up", 1002, "110", "Burning Steppes"), row(130, "End", 0, "120") } do s.ID_ATTUNE = "345"; data.steps[#data.steps + 1] = s end
    quests[1002] = { take = { 1428, 84, 69, "Steppes Giver" } }
    for _, order in ipairs { false, R.Order("P8460 W8460 T8460 P92066 P1002") } do
        g = goals({ blackmaw = true, lbrs = true }, nil, { data = data, quests = quests, earn = { [576] = true } }); eq(#g, 2)
        r = build(g, nil, { order = order or nil })
        local n = 0
        for _, stop in ipairs(r.stops) do for _, s in ipairs(stop.steps) do if s.type == "Earn" then n = n + 1 end end end
        eq(n, 1, order and "prepared" or "live")
    end
    data.attunes[2] = nil; for _ = 1, 3 do table.remove(data.steps) end
    -- The quest was done before.
    r = plan({ [576] = true }, { ["Pick Up8460"] = true, Work8460 = true, ["Turn In8460"] = true }); eq(#r.stops[1].steps, 1); eq(r.stops[1].steps[1].type, "Earn")
end)
test("a step in a dungeon with wings belongs to one wing, with its own door", function()
    local wings = {}
    for _, e in ipairs(ns.Runnable) do assert(e.at or e.open == false or e.kind ~= "dungeon", e.key); assert(not e.wings or e.of, e.key .. " is run by wing"); if e.of then wings[e.key] = e end end
    for _, list in pairs(ns.Wings) do for ref, key in pairs(list) do assert(wings[key], ref .. ": " .. key) end end
    eq(wings.dmwest.map, 429); eq(wings.dmwest.kind, "dungeon"); eq(wings.dmwest.pass.item, 18249); eq(wings.dmeast.pass, nil)
    local e; for _, x in ipairs(ns.Instances) do if x.key == "dm" then e = x end end
    local function step(id, kind, ref) return { id = id, type = kind, ref = ref, needs = {}, place = { key = "in:dm", at = e.at, name = e.name, instance = e } } end
    local goal = { steps = {}, order = { step("a", "Pick Up", 7703), step("b", "Work", 7703), step("c", "Turn In", 7703), step("d", "Item", 18261), step("e", "Kill", 1) } }
    for _, s in ipairs(goal.order) do goal.steps[s.id] = s end
    C.Mark(goal)
    local at = {} for i, s in ipairs(goal.order) do at[i] = s.place.key end
    eq(table.concat(at, " "), "in:dmnorth in:dmwest in:dmnorth in:dmeast in:dm", "an unknown step keeps the whole dungeon")
    assert(goal.order[4].place.at ~= e.at and goal.order[4].inside)
    -- Inside one wing the work there comes first, not that of another wing on the same map.
    local g = { { key = "dm", entry = e, class = 2, steps = {}, order = {} } }
    for i, ref in ipairs { 5528, 18261 } do
        local s = step("w" .. i, i == 1 and "Quest" or "Item", ref); s.same = s.type .. ":" .. ref .. ":"; s.order = i
        g[1].steps[s.id] = s; g[1].order[i] = s
    end
    C.Mark(g[1])
    local o = { goals = g, done = {}, start = wings.dmeast.at, travel = T.New { faction = "Alliance", known = {} }, order = R.Order("Q5528 I18261"), log = { have = 0, max = 40 }, onQuest = function() return false end, inside = 429 }
    for _, key in ipairs { "in:dmeast", "in:dmnorth" } do o.wing = key; eq(R.Build(o).stops[1].key, key) end
    -- Without the key the wing where it drops comes first, unless the player chooses.
    o.inside, o.wing, o.shorten = nil, nil, false; eq(R.Build(o).stops[1].key, "in:dmnorth"); o.shorten = nil
    o.locked = ns.Locked(function() return false end); eq(R.Build(o).stops[1].key, "in:dmeast"); eq(R.Build(o).stops[2].key, "in:dmnorth")
    local c = ns.Runs.Compare(o); eq(c.best.key, "in:dmeast"); eq(c.list[2].key, "in:dmnorth"); eq(c.list[2].locked, 18249)
    o.pin = "dm"; eq(R.Build(o).stops[1].key, "in:dmeast", "also when this goal comes first"); o.pin = nil
    o.run = { key = "in:dmnorth" }; eq(R.Build(o).stops[1].key, "in:dmnorth"); o.run = nil
    o.skip = { ["Item:18261:"] = true }; eq(R.Build(o).stops[1].key, "in:dmnorth", "nothing to do there: no waiting")
end)
test("every open dungeon with quests has an entrance, and one that is not confirmed says so", function()
    for _, e in ipairs(ns.Instances) do if e.map and e.open ~= false then assert(e.at, e.name .. " has no entrance") end end
    local function run(entrances)
        local data = { attunes = { { ID = "415" } }, questGivers = {}, steps = { { ID_ATTUNE = "415", ID = "10", TYPE = "Kill", STEP = "", LOCATION = "The Shapers Terrace", ID_WOWHEAD = "9001", FOLLOWS = "0", STAGE = "1" },
            { ID_ATTUNE = "415", ID = "20", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10", STAGE = "2" } } }
        for _, s in ipairs(goals({ shaper = true }, nil, { data = data, entrances = entrances })[1].order) do if s.type == "Kill" then return s.place end end
    end
    local p = run(); eq(p.approximate, false, "confirmed by a player (#155)")
    local e = p.instance; eq(e.key, "shaper")
    e.near = true
    p = run(); local q = run { [3001] = { 1, -6100, -1250 } }
    e.near = nil
    eq(p.approximate, true); assert(p.at == e.at)
    eq(q.approximate, false, "learned"); eq(q.at[2], -6100)
end)
test("a skipped step leaves the route with everything after it", function()
    local r = build(goals { brd = true }, nil, { skip = { ["Pick Up:1001:"] = true } })
    for _, s in ipairs(r.stops) do for _, st in ipairs(s.steps) do assert(st.ref ~= 1001 and st.ref ~= 9001) end end
end)
test("a pinned goal comes first", function()
    local r = build(goals { brd = true, lbrs = true }, { Rep9000 = true }, { pin = "lbrs" })
    assert(r.stops[1].goals.lbrs and r.stops[2].goals.lbrs)
end)
test("a budget marks the stops that do not fit", function()
    local all_of_it = build(goals { brd = true }).seconds
    local r = build(goals { brd = true }, nil, { budget = all_of_it - 1 })
    eq(r.stops[1].beyond, false); eq(r.stops[#r.stops].beyond, true)
end)
test("a stop exactly at the budget still fits, and the next one does not", function()
    local function leg(secs) return { travel = secs, place = { at = { 0, secs, 0 } }, work = 900 } end
    local route = { stops = { leg(600), leg(1200), leg(300) } }
    local travel = { State = function() return { clock = 0 } end, Legs = function() return {} end, Go = function(_, to) return to[2] end }
    local function fits(budget)
        R.Time(route, travel, IF, budget)
        local out = {}
        for i, s in ipairs(route.stops) do out[i] = s.beyond and "late" or "fits" end
        return table.concat(out, " ")
    end
    eq(fits(1799), "fits late late", "just below the second stop")
    eq(fits(1800), "fits fits late", "exactly at the second stop")
    eq(fits(1801), "fits fits late", "just above it")
    eq(fits(2100), "fits fits fits", "exactly at the last stop"); eq(fits(0), "late late late")
    R.Fit(route, 600); eq(route.stops[1].beyond, false); eq(route.stops[2].beyond, true)
    R.Fit(route, nil); for _, s in ipairs(route.stops) do eq(s.beyond, false, "no budget") end
end)
test("shown times are travel alone, never a guess for quests or runs", function()
    local r, road = build(goals { brd = true }), 0
    for _, s in ipairs(r.stops) do road = road + s.travel; eq(s.road, road) end
    eq(r.seconds, road)
    -- A wait after an earlier stop hangs on the guess for that stop. The first one is the real cooldown.
    local travel = { State = function() return { clock = 0 } end, Legs = function() return { { kind = "wait", secs = 300 }, { kind = "teleport", secs = 10 } } end,
        Go = function(_, _, state) state.clock = state.clock + 310; return 310 end }
    local two = { stops = { { place = {}, work = 5000 }, { place = {}, work = 5000 } } }
    R.Time(two, travel, IF)
    eq(two.stops[1].travel, 310); eq(two.stops[1].legs[1].guess, nil)
    eq(two.stops[2].travel, 10); eq(two.stops[2].legs[1].guess, true); eq(two.seconds, 320)
end)
-- An invented set: quests for two dungeons, each taken from its own person and handed in inside.
local function errands(list)
    local g = {}
    for _, e in ipairs(list) do
        local entry
        for _, i in ipairs(ns.Instances) do if i.key == e.goal then entry = i end end
        local goal = { key = e.goal, entry = entry, class = e.class or C.Class(entry), steps = {}, order = {} }
        local function add(id, type, ref, needs, place) local s = { id = id, type = type, ref = ref, needs = needs, same = type .. ref, place = place }; goal.steps[id] = s; goal.order[#goal.order + 1] = s end
        for n, spot in ipairs(e.spots) do
            local into
            for _, i in ipairs(ns.Instances) do if i.key == (e.into or e.goal) then into = i end end
            local id = e.goal .. n
            local ref = #g * 100 + n
            add(id .. "~a", "Pick Up", ref, {}, { key = spot[1] .. ":" .. spot[2] .. ":" .. spot[3], at = T.ToWorld(spot[1], spot[2], spot[3]), name = id })
            add(id, "Turn In", ref, { id .. "~a" }, { key = "in:" .. into.key, at = into.at or T.Centre(into.zone), name = into.name, instance = into })
        end
        g[#g + 1] = goal
    end
    return g
end
test("a finished chain adds nothing", function()
    local g = goals { brd = true }
    eq(#build(g, { ["Turn In1001"] = true, ["Turn In1002"] = true }).stops, 0)
    eq(C.Complete(g[1], C.Finished(g, ask { ["Turn In1001"] = true, ["Turn In1002"] = true })), true)
end)
local function words(r) local o = {}; for _, s in ipairs(r.stops) do for _, st in ipairs(s.steps) do o[#o + 1] = st.type .. (st.ref or "") end end; return o end
test("a quest with one step in Attune is accepted, done and handed in at three places", function()
    local r = build(goals({ ony = true }, fix.quests), nil)
    local w = words(r)
    eq(table.concat(w, " "), "Pick Up1005 Work1005 Turn In1005 Pick Up1006 Work1006 Turn In1006")
    eq(r.stops[#r.stops].work, r.stops[#r.stops].place.instance.minutes * 60, "a full run")
    eq(r.stops[1].key, "1455:30.0:60.0"); eq(r.stops[2].key, "do:1005"); eq(r.stops[3].key, "1428:80.0:60.0"); eq(r.stops[4].key, "in:brd")
end)
test("progress inside a quest is seen: accepted, done, handed in", function()
    local g = goals({ ony = true }, fix.quests)
    eq(words(build(g, { ["Pick Up1005"] = true }))[1], "Work1005")
    eq(words(build(g, { ["Work1005"] = true }))[1], "Turn In1005")
    eq(words(build(g, { ["Turn In1005"] = true }))[1], "Pick Up1006")
end)
test("steps of different quests are mixed when that saves travel", function()
    local w = words(build(goals({ ony = true, brd = true }, fix.quests)))
    assert(index(w, "Pick Up1001") < index(w, "Work1005") and index(w, "Pick Up1002") < index(w, "Turn In1006"), table.concat(w, " "))
    local runs = 0
    for _, s in ipairs(build(goals({ ony = true, brd = true }, fix.quests)).stops) do if s.key == "in:brd" then runs = runs + 1 end end
    eq(runs, 1, "one run serves the attunement and the dungeon quests")
end)
test("an attunement step inside a dungeon still counts as attunement", function()
    local g = goals({ ony = true, brd = true }, fix.quests)
    for _, s in ipairs(build(g).stops) do if s.key == "in:brd" then eq(s.rank, 1); return end end
    error("no run")
end)
test("attunements come before dungeon quests that are out of the way", function()
    local w = words(build(goals({ ony = true, lbrs = true }, fix.quests), { Rep9000 = true }))
    assert(index(w, "Turn In1006") < index(w, "Quest1003"), table.concat(w, " "))
end)
test("what comes first: attunements before the rest, or only without one more run", function()
    local g, have = goals({ ony = true, lbrs = true, brd = true }, fix.quests), { Rep9000 = true }
    local order = R.Order("Q1003 P1001 T1001 P1002 W1005 T1005 P1006 T1006")
    local function go(more)
        local o = { order = order, log = { have = 0, max = 40 }, onQuest = function() return false end }
        for k, v in pairs(more or {}) do o[k] = v end
        local r = build(g, have, o)
        local n, last, sum = 0, 0, 0
        for i, s in ipairs(r.stops) do sum = sum + #s.ids; if s.place.instance then n = n + 1 end; if s.goals.ony then last = i end end
        return r, n, last, sum
    end
    local plain, runs, late, all = go()
    local r, _, last, sum = go { unlock = "first" }
    assert(last <= late, "attuned no later: " .. last .. " of " .. late); eq(sum, all, "nothing is lost")
    local w = words(r); assert(index(w, "Turn In1006") < index(w, "Quest1003"), table.concat(w, " "))
    local _, whole = go { complete = true }
    local _, n, soon, same = go { complete = true, unlock = "then" }
    eq(n, whole, "not one run more"); eq(same, all); assert(soon <= late)
    -- A goal the player put first wins, and without an attunement the order changes nothing.
    eq(table.concat(keys((go { pin = "lbrs", unlock = "first" })), " "), table.concat(keys((go { pin = "lbrs" })), " "))
    g = goals({ lbrs = true, brd = true }, fix.quests)
    eq(table.concat(keys((go { unlock = "first" })), " "), table.concat(keys((go())), " "))
    -- The goal a persona is about comes before the attunements.
    g = goals({ ony = true, lbrs = true }, fix.quests)
    w = words(build(g, have)); assert(index(w, "Turn In1006") < index(w, "Quest1003"), "attunements lead the live planner")
    w = words(build(g, have, { front = "lbrs" })); assert(index(w, "Quest1003") < index(w, "Turn In1006"), table.concat(w, " "))
    for id, p in pairs(R.PRIORITIES) do assert(p.unlock == nil or ns.Shorten.UNLOCK[p.unlock], id) end
end)
test("a place near a border counts in the zone its quest names", function()
    local zones = 0
    for id, q in pairs(ns.Quests) do for _, p in ipairs({ q.take or false, type(q.work) == "table" and q.work or false, q.give or false }) do
        if type(p) == "table" and type(p[1]) == "number" and ns.Walks.bends[p[1]] then
            local zone = T.Zone(T.ToWorld(p[1], p[2] / 100, p[3] / 100))
            assert(zone == p[1] or type(zone) == "string", id .. ": " .. tostring(zone) .. " for " .. p[1]); zones = zones + 1
        end
    end end
    assert(zones > 200, zones)
    -- The cave of the Ancient Egg is 330 yards from Hammerfall, behind a mountain.
    local egg, far = T.ToWorld(1425, 0.576, 0.868), T.ToWorld(1446, 0.67, 0.224)
    for _, side in ipairs { "Alliance", "Horde" } do
        local legs = T.New({ faction = side, known = all }).Legs(far, egg, "the cave")
        local last = legs[#legs - 1]
        assert(last.kind == "fly" and last.name:find("The Hinterlands", 1, true), side .. " lands at " .. tostring(last.name))
    end
end)
test("quests wait for level, reputation and the right faction", function()
    local q = { [1005] = { level = 61, take = { 1455, 30, 60, "x" } } }
    local r = build(goals({ ony = true }, q), nil, { done = C.Finished(goals({ ony = true }, q), function() return false end) })
    eq(#r.stops, 0); eq(r.blocked[1].step.type, "Level"); eq(r.blocked[1].step.quest, 1005)
    q = { [1005] = { rep = { 529, 9000 } } }
    r = build(goals({ ony = true }, q)); eq(#r.stops, 0); eq(r.blocked[1].step.type, "Rep"); eq(r.blocked[1].step.where, 529)
    assert(#build(goals({ ony = true }, q), { Rep9000 = true }).stops > 0)
    eq(#build(goals({ ony = true }, { [1005] = { side = "Horde" } })).stops, 0)
    assert(#build(goals({ ony = true }, { [1005] = { side = "Alliance" } })).stops > 0)
end)
test("the quest log limit is counted along the route", function()
    local g = goals({ brd = true, ony = true }, fix.quests)
    local r = build(g, nil, { log = { have = 19, max = 20 } })
    assert(r.over and r.peak > 20, "warns"); eq(r.over.load > 20, true)
    r = build(g, nil, { log = { have = 2, max = 20 } })
    eq(r.over, nil); assert(r.peak > 2)
    eq(build(g, nil, { log = { have = 19 } }).over, nil, "no limit known, no warning")
end)
test("a full quest log is cleared first, until two places are free", function()
    local g, order = goals({ brd = true, lbrs = true }), R.Order("P1002 T1001 T1002 Q1003")
    local function go(have, more)
        local o = { start = SW, order = order, log = { have = have, max = 40 }, onQuest = function(id) return id == 1001 end }
        for k, v in pairs(more or {}) do o[k] = v end
        local r = build(g, { ["Pick Up1001"] = true, Kill9001 = true }, o)
        return r.stops[1].steps[1].type .. r.stops[1].steps[1].ref, r.clearing and true, r
    end
    local first, clearing = go(20); eq(first, "Pick Up1002"); eq(clearing, nil, "room enough")
    first, clearing = go(40); eq(first, "Turn In1001"); eq(clearing, true, "the next quest does not fit")
    first, clearing = go(39); eq(first, "Pick Up1002"); eq(clearing, nil, "one more fits")
    first, clearing = go(39, { clearing = true }); eq(first, "Turn In1001"); eq(clearing, true, "goes on until two are free")
    first, clearing = go(38, { clearing = true }); eq(first, "Pick Up1002"); eq(clearing, nil, "over")
    first, clearing = go(39, { clearing = true, log = { have = 39 } }); eq(clearing, nil, "no limit known")
    first, clearing = go(40, { onQuest = function(id) return id == 1003 end, done = C.Finished(g, ask { ["Pick Up1001"] = true, Rep9000 = true }) })
    eq(first, "Quest1003", "a quest with one step in Attune frees a place too"); eq(clearing, true)
    local r = select(3, go(40, { onQuest = function() return false end }))
    assert(r.over, "nothing to hand in: the player is told")
end)
test("a dungeon is entered with room for every quest that starts inside", function()
    local function row(id, kind, where, ref, follows) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local function go(have, chained, more)
        local rows = { row(10, "Pick Up", "Blackrock Depths", 2001), row(15, "Turn In", "Blackrock Depths", 2001, "10"),
            row(20, "Pick Up", "Blackrock Depths", 2002, chained and "15" or nil), row(30, "Pick Up", "Blackrock Depths", 2003, chained and "15" or nil),
            row(40, "Pick Up", "Burning Steppes", 1001), row(50, "Turn In", "Burning Steppes", 1001, "40"),
            { ID_ATTUNE = "390", ID = "60", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "15&20&30&50", STAGE = "60" } }
        local g = goals({ brd = true }, nil, { data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = rows } })
        local o = { start = { 0, -7523, -1233 }, order = R.Order("P2001 T2001 P2002 P2003 T1001"), log = { have = have, max = 40 }, onQuest = function(id) return id == 1001 end }
        for k, v in pairs(more or {}) do o[k] = v end
        return build(g, { ["Pick Up1001"] = true }, o)
    end
    local r = go(37); eq(r.stops[1].place.instance and r.stops[1].place.instance.key, "brd", "three places for three quests"); eq(r.clearing, nil)
    r = go(38); eq(r.stops[1].steps[1].type .. r.stops[1].steps[1].ref, "Turn In1001", "a hand-in first"); eq(r.clearing.free, 3); eq(r.clearing.name, "Blackrock Depths"); eq(r.over, nil)
    eq(r.stops[2].place.instance.key, "brd", "then the dungeon")
    r = go(38, true); eq(r.stops[1].place.instance and r.stops[1].place.instance.key, "brd", "a quest that waits for the hand-in inside takes its place")
    -- Nothing can be handed in: the dungeon stays, and the player is told.
    r = go(38, false, { onQuest = function() return false end, done = { ["390-40"] = true, ["390-50"] = true } })
    eq(r.stops[1].place.instance.key, "brd"); eq(r.over, r.stops[1]); eq(r.over.load, 41)
    -- The next plan still knows what the room is for, and stops when it is there.
    r = go(38, false, { clearing = { free = 3, key = "in:brd", name = "Blackrock Depths" } }); eq(r.clearing.free, 3); eq(r.stops[1].steps[1].type, "Turn In")
    r = go(37, false, { clearing = { free = 3, key = "in:brd", name = "Blackrock Depths" } }); eq(r.clearing, nil); eq(r.stops[1].place.instance.key, "brd")
    r = go(38, false, { inside = 230, clearing = { free = 3, key = "in:brd", name = "Blackrock Depths" }, before = { r.stops[2].key } })
    eq(r.stops[1].place.instance and r.stops[1].place.instance.key, "brd", "inside, although the last plan led to a hand-in")
    r = go(38, false, { inside = 230, pin = "brd", clearing = { free = 3, key = "in:brd", name = "Blackrock Depths" } })
    eq(r.stops[1].place.instance and r.stops[1].place.instance.key, "brd", "inside, with the goal put first")
    -- Whoever is inside already is not sent out again.
    r = go(38, false, { inside = 230, start = r.stops[1].place.at }); eq(r.stops[1].place.instance and r.stops[1].place.instance.key, "brd")
end)
test("Complete enters a dungeon only with every quest that can be had, and a goal put first does so too", function()
    local function row(id, kind, where, ref, follows) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    -- One quest starts inside. Another for the same dungeon is taken outside, late in the prepared order.
    local rows = { row(10, "Pick Up", "Blackrock Depths", 2001), row(20, "Pick Up", "Burning Steppes", 1001), row(30, "Turn In", "Burning Steppes", 1001, "20"),
        row(40, "Pick Up", "Blackrock Depths", 2002, "30"), { ID_ATTUNE = "390", ID = "60", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10&40", STAGE = "60" } }
    local g = goals({ brd = true }, nil, { data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = rows } })
    local function go(more)
        local o = { goals = g, done = {}, start = SW, travel = T.New { faction = "Alliance", known = all }, order = R.Order("P2001 P1001 T1001 P2002"), shorten = false, log = { have = 0, max = 40 }, onQuest = function() return false end, before = { "in:brd" } }
        for k, v in pairs(more or {}) do o[k] = v end
        local r, n, first = R.Build(o), 0, nil
        for i, s in ipairs(r.stops) do if s.place.instance then n = n + 1; first = first or i end end
        return n, first, r
    end
    local n, first, r = go(); eq(n, 2, "the prepared order goes in at once"); eq(first, 1)
    eq(r.visits[1].n, 2); eq(r.visits[1].after[2].ref, 1001, "the route knows why it comes back"); eq(r.visits[1].quests[2][1], 2002)
    n, first, r = go { complete = true }; eq(n, 1, "complete"); eq(first, #r.stops); eq(r.visits[1].n, 1)
    n = go { complete = true, shorten = true }; eq(n, 1, "making it shorter keeps the promise")
    n, first = go { pin = "brd" }; eq(n, 1, "targeted"); assert(first > 1)
    n, first, r = go { pin = "brd", order = false }; eq(n, 1, "targeted, with Attunements first"); assert(first > 1)
    -- What cannot be had does not keep anybody out: snoozed, or no place in the log.
    n, first = go { complete = true, skip = { [g[1].steps["390-20"].same] = true } }; eq(first, 1, "snoozed")
    n, first = go { complete = true, inside = 230 }; eq(first, 1, "already inside")
end)
test("a dungeon put first also waits for the quests of other goals", function()
    local function row(a, id, kind, where, ref, follows) return { ID_ATTUNE = a, ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    -- The quest outside belongs to Onyxia's Lair, and its work is in Blackrock Depths.
    local rows = { row("390", 10, "Pick Up", "Blackrock Depths", 2001), { ID_ATTUNE = "390", ID = "60", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10", STAGE = "60" },
        row("OTHER", 20, "Pick Up", "Burning Steppes", 1001), row("OTHER", 40, "Pick Up", "Blackrock Depths", 2002, "20"), { ID_ATTUNE = "OTHER", ID = "61", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "40", STAGE = "61" } }
    local id
    for _, e in ipairs(ns.Instances) do if e.key == "onyxia" or e.key == "ony" then id = type(e.attune) == "table" and e.attune.Alliance or e.attune end end
    for _, r in ipairs(rows) do if r.ID_ATTUNE == "OTHER" then r.ID_ATTUNE = id end end
    local g = {}
    for _, x in ipairs(C.Read { data = { attunes = { { ID = "390" }, { ID = id } }, questGivers = fix.data.questGivers, steps = rows }, lang = fix.lang, faction = "Alliance", class = "MAGE", entries = ns.Instances, zones = fix.zones, places = ns.Places }) do if #x.order > 0 and not x.entry.weekly then g[#g + 1] = x end end
    eq(#g, 2, "two goals")
    for _, order in ipairs { R.Order("P2001 P1001 P2002"), false } do
        local o = { goals = g, done = {}, start = SW, pin = "brd", travel = T.New { faction = "Alliance", known = all }, order = order, log = { have = 0, max = 40 }, onQuest = function() return false end }
        local r = R.Build(o)
        eq(r.stops[1].steps[1].ref, 1001, "the quest of the other goal first"); eq(r.stops[2].place.instance.key, "brd"); eq(#r.stops[2].steps, 2)
        o.before = { r.stops[1].key, "in:brd" }; r = R.Build(o); eq(r.stops[1].steps[1].ref, 1001, "also while it is the current stop")
    end
end)
test("the dungeon that leads is compared fairly with the others", function()
    local seen, build_ = {}, R.Build
    local g = goals({ brd = true })
    local o = { goals = g, done = {}, start = SW, travel = T.New { faction = "Alliance", known = all }, order = R.Order("P2001"), mine = R.Order("P2001"), log = { have = 0, max = 40 } }
    local place = { at = SW, name = "A", instance = { map = 1 } }
    local other = { at = SW, name = "B", instance = { map = 2 } }
    -- The route the player follows was made around A. From there B looks slow, from the prepared order it is fast.
    R.Build = function(ask)
        local key = ask.run and ask.run.key or "in:a"
        local secs = key == "in:a" and 30000 or ask.mine and 40000 or 20000
        local a, b = { key = "in:a", place = place, steps = {}, ids = {} }, { key = "in:b", place = other, steps = {}, ids = {} }
        return { prepared = true, seconds = secs, stops = key == "in:a" and { a, b } or { b, a }, keys = { key .. tostring(ask.mine ~= nil) } }
    end
    local ok, c = pcall(ns.Runs.Compare, o, { key = "in:a", full = true })
    R.Build = build_
    assert(ok, c); eq(c.best.key, "in:b"); eq(c.best.fresh, true); eq(c.best.route.keys[1], "in:bfalse", "the route it was compared with is handed on")
end)
test("the next dungeon is the one that saves a visit", function()
    local function row(id, kind, where, ref, follows) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    -- One thing to do inside at once, another after a hand-in outside. The prepared order goes in twice.
    local rows = { row(10, "Pick Up", "Blackrock Depths", 2001), row(20, "Pick Up", "Burning Steppes", 1001), row(30, "Turn In", "Burning Steppes", 1001, "20"),
        row(40, "Pick Up", "Blackrock Depths", 2002, "30"), { ID_ATTUNE = "390", ID = "60", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10&40", STAGE = "60" } }
    local g = goals({ brd = true }, nil, { data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = rows } })
    local travel = T.New { faction = "Alliance", known = all }
    local o = { goals = g, done = {}, start = SW, travel = travel, order = R.Order("P2001 P1001 T1001 P2002"), shorten = false, log = { have = 0, max = 40 }, onQuest = function() return false end, before = { "in:brd" } }
    local X = ns.Runs
    local c = X.Compare(o)
    eq(c.base.all, 2, "the usual route goes in twice"); eq(c.best.all, 1); eq(c.best.run.full, true); eq(c.best.key, "in:brd"); eq(c.best.stops, 2)
    local where, n = X.More(c.base, c.best); eq(where, "Blackrock Depths"); eq(n, 2); eq(X.More(c.best, c.base), nil)
    local visits = X.Visits(c.base, g); eq(visits[1].n, 2); eq(visits[1].after[2].ref, 1001); eq(visits[1].after[2].type, "Turn In")
    -- The route follows it, and planning again on the way keeps it.
    o.run, o.before = c.best.run, nil
    local r = R.Build(o); eq(r.stops[1].place.instance, nil); eq(r.stops[3].place.instance.key, "brd"); eq(#r.stops, 3)
    eq(X.Compare(o, c.best.run).best.run.full, true, "what leads stays")
    -- A visit less is not worth any amount of travel.
    o.runs = { brd = { 1, 1 } }; eq(X.Compare(o).best.all, 2, "a run that takes no time")
    o.complete = true; eq(X.Compare(o).best.all, 1, "Complete dungeons: the fewest runs"); o.runs, o.complete = nil, nil
    -- A dungeon that is done with does not hold the route up.
    o.run = { key = "in:none", full = true }; assert(#R.Build(o).stops > 0)
    o.order = nil; eq(X.Compare(o), nil, "only with a prepared order")
end)
test("Lower and Upper Blackrock Spire are two runs, with something else between them", function()
    local function row(attune, id, kind, where, ref, follows) return { ID_ATTUNE = attune, ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    -- Attune puts the clasp in the lower half. It lies in the upper one.
    local rows = { row("345", 10, "Kill", "Lower Blackrock Spire", 9568), row("345", 20, "End", "", 0, "10"), row("365", 10, "Item", "Lower Blackrock Spire", 12352), row("365", 20, "End", "", 0, "10"),
        row("390", 10, "Pick Up", "Burning Steppes", 1002), row("390", 20, "End", "", 0, "10") }
    local g = goals({ lbrs = true, ubrs = true, brd = true }, nil, { data = { attunes = { { ID = "345" }, { ID = "365" }, { ID = "390" } }, questGivers = fix.data.questGivers, steps = rows } })
    local function first(more, n)
        local o = { goals = g, done = {}, start = { 0, -7523, -1233 }, travel = T.New { faction = "Alliance", known = all }, order = R.Order("K9568 I12352 P1002"), log = { have = 0, max = 40 }, onQuest = function() return false end }
        for k, v in pairs(more or {}) do o[k] = v end
        local list = {}
        for i, s in ipairs(R.Build(o).stops) do if i <= (n or 9) then list[i] = s.place.instance and s.place.instance.key or "out" end end
        return table.concat(list, " ")
    end
    eq(first(), "lbrs out ubrs")
    local over = { ["345-10"] = true, ["345-20"] = true }
    eq(first({ done = over, half = "in:lbrs" }), "out ubrs", "right after the lower half")
    eq(first({ done = over, half = "in:lbrs", run = { key = "in:ubrs" }, chosen = "in:ubrs" }, 1), "ubrs", "the player's own choice")
    eq(first({ inside = 229, wing = "in:ubrs" }, 1), "ubrs", "whoever is in the upper half stays there")
    eq(first({ inside = 229, wing = "in:lbrs" }, 1), "lbrs")
    eq(first({ skip = { ["Pick Up:1002:"] = true } }), "lbrs ubrs", "nothing else is open: still two runs")
    eq(first({ order = false }), "lbrs out ubrs", "the live planner")
end)
test("an item to use is taken from the bank before the trip, and only while it lies there", function()
    local d, base = fix.data, #fix.data.steps
    d.steps[base + 1] = { ID_ATTUNE = "390", ID = "950", TYPE = "Quest", STEP = "", LOCATION = "Burning Steppes", ID_WOWHEAD = "4024", FOLLOWS = "0", STAGE = "1", MARKER = "dungeon" }
    local ok, err = pcall(function()
        local bank = { key = "bank:x", at = { 0, -4900, -950 }, name = "the bank", bank = true }
        local g = goals({ brd = true }, { [4024] = ns.Quests[4024] }, { bank = bank })[1]
        local tool, work, give
        for _, s in ipairs(g.order) do if s.tool then tool = s elseif s.ref == 4024 then if s.type == "Work" then work = s elseif s.type == "Turn In" then give = s end end end
        eq(tool.ref, 11231); eq(tool.makes, 11230); eq(tool.quest, 4024); eq(tool.place, bank)
        for _, s in ipairs { work, give } do eq(s.also[#s.also], tool.id, s.type) end
        local out = {}; C.Items(g, {}, function() return true end, out); eq(out[11231], true, "nobody sells it"); eq(out[11230], true)
        for _, s in ipairs(goals({ brd = true }, { [4024] = ns.Quests[4024] })[1].order) do assert(not s.tool, "not without a bank") end
    end)
    d.steps[base + 1] = nil
    assert(ok, err)
end)
test("nobody leaves a dungeon with something open there", function()
    local function row(id, kind, where, ref, follows) return { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = follows or "0", STAGE = tostring(id) } end
    local rows = { row(10, "Pick Up", "Blackrock Depths", 2001), row(20, "Pick Up", "Burning Steppes", 1001), row(30, "Turn In", "Burning Steppes", 1001, "20"),
        row(40, "Pick Up", "Blackrock Depths", 2002), { ID_ATTUNE = "390", ID = "60", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10&30&40", STAGE = "60" } }
    local g = goals({ brd = true }, nil, { data = { attunes = { { ID = "390" } }, questGivers = fix.data.questGivers, steps = rows } })
    local r = build(g, nil, { start = SW, order = R.Order("P2001 P1001 T1001 P2002"), log = { have = 0, max = 40 }, onQuest = function() return false end })
    eq(r.stops[2].place.instance.key, "brd"); eq(#r.stops[2].steps, 2, "both quests at once"); eq(#r.stops, 3)
end)
test("a chosen dungeon does not lead out of the one the player is in", function()
    local function row(attune, id, where, ref) return { ID_ATTUNE = attune, ID = tostring(id), TYPE = "Pick Up", STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = "0", STAGE = tostring(id) } end
    local rows = {}
    for i, d in ipairs { { "390", "Blackrock Depths", 2001 }, { "410", "Scholomance", 3001 } } do
        rows[#rows + 1] = row(d[1], 10, d[2], d[3])
        rows[#rows + 1] = { ID_ATTUNE = d[1], ID = "20", TYPE = "End", STEP = "", LOCATION = "", ID_WOWHEAD = "0", FOLLOWS = "10", STAGE = "20" }
    end
    local g = goals({ brd = true, scholo = true }, nil, { data = { attunes = { { ID = "390" }, { ID = "410" } }, questGivers = fix.data.questGivers, steps = rows } })
    local o = { start = SW, order = R.Order("P3001 P2001"), run = { key = "in:brd" }, log = { have = 0, max = 40 }, onQuest = function() return false end }
    eq(build(g, nil, o).stops[1].key, "in:brd", "the chosen one first")
    local map; for _, e in ipairs(ns.Instances) do if e.key == "scholo" then map = e.map end end
    o.inside = map; eq(build(g, nil, o).stops[1].key, "in:scholo", "inside another one: finish here")
end)
test("a comparison survives a teleport that comes in between", function()
    local travel = T.New { faction = "Alliance", known = all }
    local state = travel.State()
    travel.teleports = { { item = 6948, cast = 10, cooldown = 3600, ready = 0, at = { 0, -4821, -1155 }, name = "x" } }
    assert(travel.Cost({ 1, 1600, -4400 }, { 0, -4821, -1155 }, state) > 60, "a state keeps the teleports it began with")
    travel.Go({ 1, 1600, -4400 }, { 0, -4821, -1155 }, state)
end)
test("outside only and inside only", function()
    local g = goals({ ony = true, lbrs = true, brd = true }, fix.quests)
    local out = build(g, { Rep9000 = true }, { hide = function(s) return s.inside end })
    for _, s in ipairs(out.stops) do assert(not s.place.instance, "went inside") end
    assert(out.hidden > 0 and out.held.ony, "says the attunement waits")
    local w = words(build(g, { Rep9000 = true }, { hide = function(s) return not s.leads and not s.inside end }))
    assert(index(w, "Pick Up1005") and index(w, "Turn In1006"), "what a run needs stays: " .. table.concat(w, " "))
    eq(index(w, "Quest1003"), nil)
end)
test("a quest giver without a spot does not stop the plan", function()
    local d = {}
    for k, v in pairs(fix.data) do d[k] = v end
    d.questGivers = setmetatable({ [1005] = fix.data.questGivers[1007], [1006] = fix.data.questGivers[1008] }, { __index = fix.data.questGivers })
    for _, q in ipairs { {}, { [1005] = { give = 1006 }, [1006] = { give = 1005 } } } do
        local g = goals({ ony = true }, q, { data = d })
        assert(#build(g).stops > 0)
    end
end)
test("a known spot beats a giver without one", function()
    local d = {}
    for k, v in pairs(fix.data) do d[k] = v end
    d.questGivers = setmetatable({ [1005] = { 1455, nil, nil, "Hall Giver" } }, { __index = fix.data.questGivers })
    eq(goals({ ony = true }, fix.quests, { data = d })[1].steps["40-10~a"].place.key, "1455:30.0:60.0")
end)
test("small detours do not add up to a long one", function()
    -- One attunement stop far down the road, and dungeon quests every few hundred yards beside it.
    local side = {}
    for i = 1, 12 do side[i] = { 1428, 0.95 - i * 0.07, 0.3 } end
    local g = errands { { goal = "ony", into = "ony", spots = { { 1428, 0.9, 0.9 } } }, { goal = "brd", spots = side } }
    local at = index(keys(build(g)), "1428:0.9:0.9")
    assert(at <= 6, "attunement at stop " .. at)
end)
test("the stop on the way does not drop out at the edge of the detour limit", function()
    local g = errands { { goal = "ony", into = "ony", spots = { { 1428, 0.9, 0.9 } } }, { goal = "brd", spots = { { 1428, 0.2, 0.3 } } } }
    local side, kept, dropped = "1428:0.2:0.3", 0, 0
    for i = 0, 60 do
        local start = T.ToWorld(1428, 0.2 + i * 0.012, 0.3 + i * 0.01)
        local free = build(g, nil, { start = start }).stops[1].key
        local held = build(g, nil, { start = start, before = { side, "1428:0.9:0.9" } }).stops[1].key
        if free ~= side then if held == side then kept = kept + 1 else dropped = dropped + 1 end end
    end
    assert(kept > 0 and dropped > 0, kept .. " kept, " .. dropped .. " dropped")
end)
test("a quest waits for the quest that must be handed in before it", function()
    -- 1005 needs 7001, which no chain has, and 7001 needs 7000.
    local q = {}
    for k, v in pairs(fix.quests) do q[k] = v end
    local old = q[1005] or {}
    q[1005] = { take = old.take, work = old.work, give = old.give, after = { 7001 } }
    q[7001] = { after = { 7000 }, take = { 1428, 80, 60, "Second" }, give = { 1428, 80, 60, "Second" } }
    q[7000] = { take = { 1428, 20, 60, "First" }, give = { 1428, 80, 60, "Second" } }
    local g = goals({ ony = true }, q)
    local at = {}
    for i, s in ipairs(build(g).stops) do for _, st in ipairs(s.steps) do
        if st.ref then at[st.type .. st.ref] = at[st.type .. st.ref] or i; at[st.ref] = at[st.ref] or i end
    end end
    assert(at[7000] and at[7001] and at[1005], "all three are planned")
    assert(at[7000] < at[7001] and at[7001] <= at[1005], ("%d %d %d"):format(at[7000], at[7001], at[1005]))
    -- Handed in already: nothing is added to the route.
    for _, s in ipairs(build(g, { ["Turn In7001"] = true, Quest7001 = true, ["Turn In7000"] = true, Quest7000 = true, ["Pick Up7000"] = true, ["Pick Up7001"] = true }).stops) do
        for _, st in ipairs(s.steps) do assert(st.ref ~= 7000 and st.ref ~= 7001, "asked again for " .. tostring(st.ref)) end
    end
end)
test("quests that wait for one another do not stop the plan", function()
    local q = {}
    for k, v in pairs(fix.quests) do q[k] = v end
    q[7000] = { after = { 7001 }, take = { 1428, 20, 60, "First" } }
    q[7001] = { after = { 7000 }, take = { 1428, 80, 60, "Second" } }
    q[1005] = { take = q[1005] and q[1005].take, work = q[1005] and q[1005].work, give = q[1005] and q[1005].give, after = { 7001 } }
    assert(#build(goals({ ony = true }, q)).stops > 0)
end)
test("people near one another do not swap places", function()
    local spots = {}
    for i = 1, 6 do spots[i] = { 1428, 0.80 + (i % 3) * 0.012, 0.60 + math.floor(i / 3) * 0.015 } end
    local g = errands { { goal = "brd", spots = spots } }
    local home = T.ToWorld(1428, 0.81, 0.61)
    local seen_first = keys(build(g, nil, { start = home }))
    for i = 1, 12 do
        local start = { home[1], home[2] + 60 * math.cos(i), home[3] + 60 * math.sin(i) }
        local again = keys(build(g, nil, { start = start, before = seen_first }))
        eq(table.concat(again, " "), table.concat(seen_first, " "), "after move " .. i)
    end
end)
test("an open stop right here comes before the way to another", function()
    local g = errands { { goal = "ony", into = "ony", spots = { { 1428, 0.2, 0.3 } } }, { goal = "brd", spots = { { 1428, 0.8, 0.6 } } } }
    eq(keys(build(g, nil, { start = T.ToWorld(1428, 0.8, 0.6) }))[1], "1428:0.8:0.6")
end)
test("the order seen before never strands a stop or overfills the log", function()
    local g = errands { { goal = "brd", spots = { { 1428, 0.8, 0.6 }, { 1428, 0.7, 0.5 }, { 1428, 0.6, 0.6 } } } }
    local free = build(g, nil, { log = { have = 17, max = 20 } })
    local back = {}
    for i, k in ipairs(keys(free)) do back[#free.stops + 1 - i] = k end
    eq(build(g, nil, { log = { have = 17, max = 20 }, before = back }).over, free.over)
    -- One way out by teleport, no boats: what is here has to come first.
    local two = errands { { goal = "brd", spots = { { 1428, 0.8, 0.6 }, { 1452, 0.6, 0.4 } } } }
    local travel = T.New { faction = "Alliance", known = all, boats = false, teleports = { hearth(0) } }
    local first = build(two, nil, { travel = travel })
    local again = build(two, nil, { travel = travel, before = { "1452:0.6:0.4", "1428:0.8:0.6" } })
    eq(again.stranded, first.stranded)
end)
test("quests are done where their own text says, not where they are taken", function()
    local Q = ns.Quests
    for id, where in pairs { [6821] = "Upper Blackrock Spire", [6822] = "Molten Core", [6824] = "Molten Core", [5306] = "Lower Blackrock Spire", [5526] = "Dire Maul", [4146] = "The Temple of Atal'Hakkar" } do
        eq(Q[id].work, where, id)
    end
    eq(Q[3527].work[4], "Zul'Farrak"); eq(Q[3527].inside, true)
    eq(Q[5097].work[1], 1422, "Andorhal is in the Western Plaguelands, also where zones overlap")
    -- Only the zone is known for these. Find a place, or explain here why there is none. Do not add one to get a green run.
    local rough = { [3520] = true, [5543] = true, [6042] = true }
    for id, q in pairs(Q) do
        if type(q.work) == "number" or q.work == true then assert(rough[id], id .. " has only a zone for its work") end
        for _, other in ipairs(q.after or {}) do assert(other ~= id, id .. " waits for itself") end
    end
end)
test("a delivery has no stop between taking and handing in", function()
    for _, id in ipairs { 1429, 1469, 3702, 4062, 4183, 4184, 4186, 4808, 4810, 5462, 5465, 5522, 6501, 6568, 6601, 4142, 4983, 5002, 5531, 5160 } do eq(ns.Quests[id].work, nil, id) end
    eq(ns.Quests[4734].work, "Upper Blackrock Spire", "an item to use is no delivery")
end)
test("the guide has words for every quest, and no quest waits for one of the other faction", function()
    local uses = 0
    for id, q in pairs(ns.Quests) do
        assert(ns.Guide[id] and #ns.Guide[id].text > 20, id .. " has no text")
        uses = uses + (ns.Guide[id].tools and 1 or 0)
        for _, before in ipairs(q.after or {}) do local other = ns.Quests[before]; assert(not (q.side and other and other.side and other.side ~= q.side), id .. " waits for " .. before) end
    end
    eq(uses, 30, "quests with an item to use")
    for key, s in pairs(ns.Steps) do
        for _, id in ipairs(s.quests) do assert(ns.Quests[id], key .. " is for " .. id) end
        local kind = key:match("^[^:]+")
        for _, p in ipairs(s.parts or { s }) do
            if kind == "Item" or kind == "Kill" or kind == "Work" then assert(p.what and (p.where or p.at) and s.quests[1], key .. " does not say what, where and for which quest") end
            if p.at then local map = T.ToMap(T.ToWorld(p.at[1], p.at[2] / 100, p.at[3] / 100), p.at[1]); eq(map, p.at[1], key) end
        end
    end
    for key, ways in pairs(ns.Ways) do for _, way in ipairs(ways) do for _, w in ipairs(way) do
        assert(w[4] ~= "" and (w[1] == 0 or T.ToWorld(w[1], w[2] / 100, w[3] / 100)), key)
    end end end
    eq(ns.Quests[95790].give, 95924, "Curator Thorius")
    eq(table.concat(ns.Quests[5582].after, " "), "5529"); eq(table.concat(ns.Quests[6821].after, " "), "6804 6805")
end)
-- One invented chain with real quests and creatures. Every row follows the one before it.
local function chain(rows, givers)
    local steps = {}
    for i, r in ipairs(rows) do steps[i] = { ID_ATTUNE = "390", ID = tostring(i), TYPE = r[1], ID_WOWHEAD = tostring(r[2]), LOCATION = r[3], FOLLOWS = r[4] or tostring(i - 1), STAGE = i, STEP = "" } end
    steps[#steps + 1] = { ID_ATTUNE = "390", ID = tostring(#rows + 1), TYPE = "End", ID_WOWHEAD = "0", LOCATION = "", FOLLOWS = tostring(#rows), STAGE = #rows + 1, STEP = "" }
    local list = C.Read { data = { attunes = { { ID = "390", FACTION = "Alliance" } }, steps = steps, questGivers = givers or {} }, lang = {}, faction = "Alliance", class = "MAGE",
        entries = ns.Instances, quests = ns.Quests, zones = { ["Eastern Plaguelands"] = 1423, ["Western Plaguelands"] = 1422, ["Arathi Highlands"] = 1417, Azshara = 1447 } }
    for _, g in ipairs(list) do if g.key == "brd" then return g end end
end
test("a poison that wears off is handed in right after the people at hand", function()
    local at, far = { 0, 0, 0 }, { 0, 9000, 0 }
    local function spot(name, x) return { key = name, name = name, at = { 0, x, 0 } } end
    local function quest(id, kind, ref, place, needs) return { id = id, type = kind, ref = ref, count = 1, needs = needs or {}, text = "", same = kind .. ":" .. ref .. ":", place = place } end
    local list = { quest("1", "Turn In", 4866, spot("John", 9000)), quest("2", "Pick Up", 1, spot("Beside", 10)), quest("3", "Pick Up", 2, spot("Way", 4500)), quest("4", "Pick Up", 3, spot("Other", -3000)) }
    local g = { key = "x", entry = { key = "x", kind = "dungeon" }, class = 2, steps = {}, order = list }
    for _, s in ipairs(list) do g.steps[s.id] = s end
    local route = R.Build({ goals = { g }, done = {}, start = at, travel = T.New({ faction = "Alliance", known = {} }), onQuest = function(q) return q == 4866 end, log = { have = 1, max = 40 },
        order = R.Order("P3 P2 P1 T4866"), shakes = 3 })
    eq(route.stops[1].key, "Beside"); eq(route.stops[2].key, "John", "the poison")
    -- Also when the player put another goal first.
    local pin = { key = "y", entry = { key = "y", kind = "dungeon" }, class = 2, steps = {}, order = { quest("9", "Pick Up", 9, spot("Pinned", -6000)) } }
    pin.steps["9"] = pin.order[1]
    route = R.Build({ goals = { g, pin }, pin = "y", done = {}, start = at, travel = T.New({ faction = "Alliance", known = {} }), onQuest = function(q) return q == 4866 end, log = { have = 1, max = 40 },
        order = R.Order("P9 P3 P2 P1 T4866"), shakes = 3 })
    eq(route.stops[1].key, "Beside"); eq(route.stops[2].key, "John", "the poison before the pinned goal")
end)

-- A chain of ten people in Azshara, one of them in what the grid calls Winterspring, and a chain in the Burning Steppes that the order puts in between.
local function split()
    local list, order = {}, {}
    local function talk(id, ref, map, x, y, needs)
        list[#list + 1] = { id = id, type = "Interact", ref = ref, count = 1, needs = needs, text = "", same = "Interact:" .. ref .. ":", place = { key = id, name = id, map = map, at = T.ToWorld(map, x, y) } }
    end
    for i = 1, 10 do talk("a" .. i, i, 1447, i == 3 and 0.413 or 0.42 + i * 0.01, i == 3 and 0.201 or 0.39 - i * 0.01, i > 1 and { "a" .. i - 1 } or {}) end
    for i = 1, 5 do talk("b" .. i, 20 + i, 1428, 0.8 - i * 0.05, 0.6, i > 1 and { "b" .. i - 1 } or {}) end
    local g = { key = "x", entry = { key = "x", kind = "dungeon" }, class = 2, steps = {}, order = list }
    for _, s in ipairs(list) do g.steps[s.id] = s end
    for _, id in ipairs { "a1", "b1", "b2", "b3", "b4", "b5", "a2", "a3", "a4", "a5", "a6", "a7", "a8", "a9", "a10" } do order[#order + 1] = g.steps[id].same end
    return { goals = { g }, done = {}, start = T.ToWorld(1447, 0.43, 0.38), travel = T.New { faction = "Alliance", known = {} }, onQuest = function() return false end, log = { have = 5, max = 20 }, order = order, shakes = 3 }
end
test("a zone is finished before the route leaves it", function()
    local near = T.ToWorld(1447, 0.413, 0.201)
    eq(T.Zone({ near[1], near[2], near[3] }), 1452, "the grid is coarse there"); eq(T.Zone(near), 1447, "the map is not")
    local function check(o, why)
        local stops = R.Build(o).stops
        for i = 1, 10 do eq(stops[i] and stops[i].key, "a" .. i, why) end
    end
    check(split(), "from the prepared order")
    local o = split(); o.before = { "b1" }
    check(o, "also when it led somewhere else already")
    o = split(); o.mine = o.order
    check(o, "also from the route the player follows")
    -- A dungeon that needs both chains leads: this zone still comes first, and the dungeon is entered once.
    o = split()
    local g, inside = o.goals[1], { key = "in:brd", name = "brd", at = T.ToWorld(1428, 0.3, 0.4), instance = { key = "brd", map = 230, minutes = 60 } }
    local run = { id = "d", type = "Work", ref = 40, count = 1, needs = { "a10", "b5" }, text = "", same = "Work:40:", place = inside }
    g.order[#g.order + 1], g.steps.d, o.order[#o.order + 1], o.run = run, run, run.same, { key = "in:brd", full = true }
    check(o, "also with a dungeon that needs work elsewhere too")
    eq(#R.Build(o).stops, 16)
    -- Beside the person near the border the game's own map counts, not the grid.
    o = split(); o.done.a1, o.done.a2 = true, true; o.start, o.zone = T.ToWorld(1447, 0.413, 0.201), 1447
    local stops = R.Build(o).stops
    for i = 3, 10 do eq(stops[i - 2].key, "a" .. i, "at the border") end
end)
-- Someone beside the player has two quests whose turn is after two dungeons. On the way to the first one another quest is taken.
local function beside(have, extra)
    local start = T.ToWorld(1447, 0.43, 0.38)
    local function spot(key, x, y) return { key = key, name = key, map = 1447, at = { start[1], start[2] + x, start[3] + y } } end
    local function inside(key, map) return { key = "in:" .. key, name = key, at = { start[1], start[2] + 2500, start[3] }, instance = { key = key, map = map, minutes = 60 } } end
    local list = {}
    local function add(id, kind, ref, place, needs) list[#list + 1] = { id = id, type = kind, ref = ref, count = 1, needs = needs or {}, text = "", same = kind .. ":" .. ref .. ":", place = place } end
    add("way", "Pick Up", 1, spot("way", 1200, 0)); add("one", "Turn In", 1, inside("brd", 230), { "way" }); add("p1", "Pick Up", 2, spot("beside", 10, 0)); add("p2", "Pick Up", 3, spot("beside", 10, 0))
    add("two", "Turn In", 2, inside("st", 109), { "p1" }); add("three", "Turn In", 3, inside("st", 109), { "p2" }); add("near", "Interact", 5, spot("near", 0, 210))
    local g = { key = "x", entry = { key = "x", kind = "dungeon" }, class = 2, steps = {}, order = list }
    for _, s in ipairs(list) do g.steps[s.id] = s end
    local order = {}
    for _, id in ipairs { "near", "way", "one", "p1", "p2", "two", "three" } do order[#order + 1] = g.steps[id].same end
    local o = { goals = { g }, done = {}, start = start, travel = T.New { faction = "Alliance", known = {} }, onQuest = function() return false end, log = { have = have, max = 20 }, order = order, shakes = 3 }
    for k, v in pairs(extra or {}) do o[k] = v end
    local route = R.Build(o)
    local first = {}
    for _, stop in ipairs(route.stops) do if stop.place.instance then break end; for _, s in ipairs(stop.steps) do first[s.id] = true end end
    return route, first
end
test("a quest beside the player is taken when the log fits the way to the next dungeon", function()
    for _, have in ipairs { 5, 12, 15, 17 } do
        local route, first = beside(have)
        eq(route.stops[1].key, "beside", have .. " in the log"); assert(first.p1 and first.p2, have .. ": both"); eq(route.over, nil)
    end
    -- With fewer places the log never gets too full. One free place for three quests takes one run more.
    for _, have in ipairs { 18, 19 } do
        local route = beside(have)
        local runs = 0
        for _, stop in ipairs(route.stops) do if stop.place.instance then runs = runs + 1 end end
        eq(route.over, nil, have .. " in the log"); eq(runs, have == 18 and 2 or 3, have .. ": runs")
    end
    eq(beside(18).stops[1].key, "beside")
end)
test("a stop close by does not lead past a quest beside the player", function()
    local route = beside(12, { before = { "near" } })
    eq(route.stops[1].key, "beside"); eq(route.stops[2].key, "near")
end)
test("a dungeon costs its own time, and with Complete dungeons the fewest runs come first", function()
    local S = ns.Shorten
    eq(S.Run({ work = 3600 }), 3600); eq(S.Run({ work = 5400 }), 5400)
    assert(S.Run({ work = 3600 }, true) > 5400 + 7200, "more than a longer run and two hours of travel")
    assert(S.Run({ work = 5400 }, true) < S.FULL, "the quest log still counts for more")
end)
test("who passes a quest beside them is told why", function()
    local route, first = beside(19)
    assert(first.p1 or route.later and route.later.key == "beside" and route.later.room and route.later.n == 2, "no room")
end)

test("nobody walks past the people of Light's Hope Chapel", function()
    -- Attune has them where they stood on an older map (#141).
    local old, rows, order = { 1423, 81.4, 59.6, "Betina Bigglezink" }, {}, {}
    local who = { { 5529, old }, { 5212, old }, { 5243, { 1423, 81.6, 57.8, "Leonid Barthalomew the Revered" } }, { 5251, { 1423, 81.4, 59.8, "Duke Nicholas Zverenhoff" } } }
    local givers = {}
    for i, w in ipairs(who) do rows[i], givers[w[1]], order[i] = { "Pick Up", w[1], "Eastern Plaguelands", "0" }, w[2], "Pick Up:" .. w[1] .. ":" end
    local g = chain(rows, givers)
    for _, s in ipairs(g.order) do if s.ref == 5529 then eq(s.place.key, "1423:71.7:49.9", "our own spot") end end
    g.class = g.class or 2
    for i, s in ipairs(g.order) do if s.type == "End" then local all = {}; for _, x in ipairs(g.order) do if x ~= s then all[#all + 1] = x.id end end; s.needs = all end end
    local at = T.ToWorld(1423, 0.717, 0.499)
    local function first(have)
        local n = 0
        for _, stop in ipairs(R.Build({ goals = { g }, done = C.Finished({ g }, function(s) return C.GATE[s.type] == true end), start = at, travel = T.New { faction = "Alliance", known = all }, order = order, log = { have = have, max = 40 }, onQuest = function() return false end }).stops) do
            if T.Distance(at, stop.place.at) >= 112 then return n end
            n = n + #stop.steps
        end
        return n
    end
    eq(first(10), 4, "all of them, before the player leaves")
end)
test("an item, a kill or a talk with only a zone gets the known spot", function()
    local g = chain { { "Pick Up", 5781, "Eastern Plaguelands" }, { "Item", 14613, "Eastern Plaguelands" }, { "Turn In", 5781, "Eastern Plaguelands" },
        { "Pick Up", 5803, "Western Plaguelands" }, { "Kill", 1852, "Western Plaguelands" }, { "Item", 14610, "Western Plaguelands" }, { "Pick Up", 5461, "Western Plaguelands" }, { "Item", 13585, "Arathi Highlands" } }
    local function at(id) return g.steps["390-" .. id].place end
    eq(at(2).name, "The Undercroft"); eq(at(5).name, "Araj the Summoner")
    assert(T.Distance(at(6).at, at(5).at) < 50, "the item is on the creature")
    eq(at(8).map, 1417, "Stromgarde is in the Arathi Highlands, whatever the smaller zone next to it says")
    assert(at(8).key ~= "zone:1417")
    local two = chain { { "Pick Up", 5781, "Eastern Plaguelands" }, { "Item", 1, "Eastern Plaguelands" }, { "Item", 2, "Eastern Plaguelands", "1" } }
    eq(two.steps["390-2"].place.key, "zone:1423", "two items: the spot of each is not known")
    -- An item without a known spot keeps its zone.
    eq(chain { { "Pick Up", 5543, "Eastern Plaguelands" }, { "Item", 1, "Eastern Plaguelands" } }.steps["390-2"].place.key, "zone:1423")
end)
test("talking to someone who also gives the quest is one stop", function()
    local g = chain { { "Interact", 13278, "Azshara" }, { "Pick Up", 6805, "Azshara" } }
    eq(g.steps["390-1"].place.key, g.steps["390-2"].place.key)
end)
test("a quest from a drop is taken where the item drops, not from the one who takes it in", function()
    local Q = ns.Quests
    eq(Q[5089].take, "Lower Blackrock Spire"); eq(Q[5262].take, "Stratholme"); eq(Q[4264].take, "Blackrock Depths")
    -- Attune names the one who takes it in as the giver. The data wins.
    local q = {}
    for k, v in pairs(fix.quests) do q[k] = v end
    q[1005] = { take = "Blackrock Depths", drop = 1, give = 1005 }
    local steps = goals({ ony = true }, q)[1].steps
    eq(steps["40-10~a"].place.key, "in:brd"); eq(steps["40-10~a"].drop, 1); eq(steps["40-10"].place.key, "1455:30.0:60.0")
end)
test("a learned hand-in replaces the data", function()
    local g = goals({ ony = true }, fix.quests, { handins = { [1005] = { 0, -8000, -2000 } } })
    eq(g[1].steps["40-10"].place.key, "hand:1005")
end)
local function runs(r, key) local n = 0; for _, s in ipairs(r.stops) do if s.key == key then n = n + 1 end end; return n end
test("a nearly full log collects for one dungeon at a time", function()
    local a, b = {}, {}
    for i = 1, 6 do a[i] = { i % 2 == 0 and 1428 or 1427, 0.2 + i / 10, 0.4 }; b[i] = { i % 2 == 0 and 1427 or 1428, 0.2 + i / 10, 0.5 } end
    local g = errands { { goal = "brd", spots = a }, { goal = "lbrs", spots = b } }
    local r = build(g, nil, { log = { have = 12, max = 20 } })
    eq(runs(r, "in:brd"), 1, "brd"); eq(runs(r, "in:lbrs"), 1, "lbrs"); eq(r.over, nil)
end)
test("a current stop within a minute is not left for a more important one further away", function()
    -- The dungeon quest is 30 seconds away and was first. The attunement giver is a ride away in the same zone.
    local two = errands { { goal = "brd", spots = { { 1428, 0.80, 0.60 } } }, { goal = "ony", spots = { { 1428, 0.30, 0.30 } } } }
    local near = T.ToWorld(1428, 0.79, 0.60)
    local first = build(two, nil, { start = near, before = { "1428:0.8:0.6", "1428:0.3:0.3" }, current = "1428:0.8:0.6" })
    eq(first.stops[1].key, "1428:0.8:0.6")
end)
test("only quests with an elite target outside are marked, not deliveries, materials or a place near an elite", function()
    for _, id in ipairs { 3527, 3906, 4182, 4262, 5342, 5344, 5803, 5804, 6135, 6136, 6582, 6583, 6584, 6585 } do eq(ns.Quests[id].elite, true, id) end
    for _, id in ipairs { 1448, 5097, 5098, 5542, 6805, 9121 } do eq(ns.Quests[id].elite, nil, id) end
    eq(ns.Elites[1852], true)
end)
test("a new stop near the way does not push out one that is almost reached", function()
    local g = errands { { goal = "brd", spots = { { 1428, 0.80, 0.60 } } }, { goal = "lbrs", spots = { { 1428, 0.74, 0.60 } } }, { goal = "brd", spots = { { 1428, 0.95, 0.60 } } } }
    local current = T.ToWorld(1428, 0.80, 0.60)
    local function first(x) return build(g, nil, { start = T.ToWorld(1428, x, 0.60), before = { "1428:0.8:0.6" } }).stops[1].place.at[3] end
    eq(first(0.76), current[3], "13 seconds from the current one, 6 from the new one")
    eq(first(0.74), T.ToWorld(1428, 0.74, 0.60)[3], "the player stands at the new one")
end)
test("the current stop is dropped when the best stop is right here", function()
    local g = errands { { goal = "brd", spots = { { 1455, 0.4, 0.5 }, { 1428, 0.8, 0.6 } } } }
    local here = T.ToWorld(1428, 0.8, 0.6)
    eq(build(g, nil, { start = here, before = { "1455:0.4:0.5", "1428:0.8:0.6" } }).stops[1].key, "1428:0.8:0.6")
end)
test("quests of another chain wait for the same run", function()
    local g = errands { { goal = "ony", into = "brd", spots = { { 1428, 0.8, 0.6 } } }, { goal = "set2", into = "brd", spots = { { 1446, 0.5, 0.3 } } } }
    eq(runs(build(g), "in:brd"), 1)
end)
test("crafted and bought items get a stop at the auction house before the trip that needs them", function()
    local d, base = fix.data, #fix.data.steps
    local last
    for _, s in ipairs(d.steps) do if s.ID_ATTUNE == "390" and s.TYPE == "End" then last = s end end
    local follows = last.FOLLOWS
    last.FOLLOWS = follows .. "&903&912"
    local function row(id, kind, ref, needs, stage, more)
        local s = { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = "", ID_WOWHEAD = tostring(ref), FOLLOWS = needs, STAGE = tostring(stage) }
        for k, v in pairs(more or {}) do s[k] = v end
        d.steps[#d.steps + 1] = s
    end
    -- One person hands out both quests; the second one is forged elsewhere and needs bars. A third asks for a crafted item that Attune lists.
    row(900, "Pick Up", 5538, "0", 1, { LOCATION = "Ironforge" }); row(901, "Turn In", 5538, "900", 2, { LOCATION = "Winterspring" })
    row(902, "Pick Up", 5801, "901", 3, { LOCATION = "Winterspring" }); row(903, "Turn In", 5801, "902", 4, { LOCATION = "Ironforge" })
    row(910, "Pick Up", 1005, "0", 1, { LOCATION = "Ironforge" }); row(911, "Item", 14342, "910", 2, { COUNT = 3, ANYTIME = true }); row(912, "Turn In", 1005, "911", 3, { LOCATION = "Ironforge" })
    d.questGivers[5538], d.questGivers[5801] = { 1455, 40, 50, "Ironforge Giver" }, { 1452, 61, 39, "Smith" }
    local quests = { [5538] = { take = { 1455, 40, 50, "Ironforge Giver" }, give = { 1452, 61, 39, "Smith" } }, [5801] = { take = { 1452, 61, 39, "Smith" }, work = { 1449, 50, 48 }, give = { 1455, 40, 50, "Ironforge Giver" } } }
    local market = { key = "market:x", at = { 0, -4900, -950 }, name = "the auction house", market = true }
    local ok, err = pcall(function()
        local g = goals({ brd = true }, quests, { market = market })[1]
        local function id(kind, ref) for _, s in ipairs(g.order) do if s.type == kind and s.ref == ref then return s end end end
        local bars, cloth, work = id("Item", 12359), id("Item", 14342), id("Work", 5801)
        assert(bars and bars.count == 2 and bars.place == market and cloth.place == market, "both are bought in one place")
        assert(work and work.place.map == 1449, "the forge is a stop of its own")
        local function play(rich)
            local have = { ["Quest1005"] = false }
            local o, seen = {}, {}
            local r = build({ g }, have, { done = C.Finished({ g }, function(s) return s.type == "Level" or s.type == "Gold" and rich end) })
            for i, s in ipairs(r.stops) do for _, st in ipairs(s.steps) do seen[st.type .. st.ref] = seen[st.type .. st.ref] or i end end
            return seen, r
        end
        local at = play(true)
        assert(at.Item12359 < at["Turn In5538"], "before the first visit to the one who needs them next")
        assert(at["Turn In5538"] < at.Work5801 and at.Work5801 < at["Turn In5801"], "then the forge, then back")
        assert(at.Item14342 <= at["Pick Up1005"], "listed items come before their quest")
        local _, poor = play(false)
        local waits = false
        for _, b in ipairs(poor.blocked) do if b.step.type == "Gold" then waits = true end end
        local seen = play(false)
        assert(not seen["Turn In5538"], "no trip without the gold")
        for _, s in ipairs(poor.stops) do for _, st in ipairs(s.steps) do assert(st.ref ~= 5801) end end
        assert(waits or g.steps[id("Turn In", 5538).also[1]], "the gold is a condition")
        -- The bars are used up at the forge. That does not send anyone back to the auction house.
        local used = C.Finished({ g }, function(s) return s.type == "Gold" or s.type == "Level" or s.type == "Work" and s.ref == 5801 end)
        assert(not C.Wanted(g, used)[bars.id], "used bars are not asked for again")
        -- Having the cloth early proves nothing about its quest: it must still be taken before it is handed in.
        local cloth_only = C.Finished({ g }, function(s) return s.goods ~= nil end)
        assert(not C.Ready(g, id("Turn In", 1005), cloth_only) and C.Ready(g, id("Pick Up", 1005), cloth_only), "take it, then hand it in")
    end)
    for i = #d.steps, base + 1, -1 do d.steps[i] = nil end
    d.questGivers[5538], d.questGivers[5801], last.FOLLOWS = nil, nil, follows
    assert(ok, err)
end)
test("moved items keep what came before them, through a spacer, and never bind an either-or", function()
    local d, base = fix.data, #fix.data.steps
    local function row(id, kind, ref, needs, stage, where) d.steps[#d.steps + 1] = { ID_ATTUNE = "390", ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where or "", ID_WOWHEAD = tostring(ref), FOLLOWS = needs, STAGE = tostring(stage), ANYTIME = kind == "Item" or nil } end
    row(960, "Pick Up", 1005, "0", 1, "Ironforge"); row(961, "Spacer", 0, "960", 2); row(962, "Item", 14342, "961", 3); row(963, "Turn In", 1005, "962", 4, "Ironforge")
    row(970, "Pick Up", 1002, "0", 1, "Burning Steppes"); row(971, "Item", 12810, "970", 2); row(972, "Item", 15407, "970", 2); row(973, "Turn In", 1002, "971|972", 3, "Burning Steppes")
    local ok, err = pcall(function()
        local g = goals({ brd = true }, {}, { market = { key = "market:x", at = { 0, -4900, -950 }, name = "x", market = true } })[1]
        local function ready(id, ...) local done = {}; for _, x in ipairs({ ... }) do done["390-" .. x] = true end; return C.Ready(g, g.steps["390-" .. id], done) end
        assert(not ready(963, 962) and ready(963, 962, 960), "the spacer passes the question on")
        assert(ready(970), "either item will do, so neither is needed first")
        assert(ready(973, 970, 971) and ready(973, 970, 972), "one of the two is enough")
    end)
    for i = #d.steps, base + 1, -1 do d.steps[i] = nil end
    assert(ok, err)
end)
test("The Love Potion is done outside, in two places, between two visits to the dungeon", function()
    local d, base = fix.data, #fix.data.steps
    d.steps[base + 1] = { ID_ATTUNE = "390", ID = "950", TYPE = "Quest", STEP = "", LOCATION = "Blackrock Depths", ID_WOWHEAD = "4201", FOLLOWS = "0", STAGE = "1", MARKER = "dungeon" }
    local market = { key = "market:x", at = { 0, -4900, -950 }, name = "the auction house", market = true }
    local ok, err = pcall(function()
        local g = goals({ brd = true }, { [4201] = ns.Quests[4201] }, { market = market })[1]
        local step = {}
        for _, s in ipairs(g.order) do if s.ref == 4201 or s.quest == 4201 then step[s.type .. s.ref] = s end end
        local take, work, veins, herb, give = step["Pick Up4201"], step.Work4201, step.Item11405, step.Item8846, step["Turn In4201"]
        assert(take.place.key == "in:brd" and give.place.key == "in:brd" and work.place.map == 1449 and veins.place.map == 1447)
        local function ready(s, ...) local done = {}; for _, x in ipairs({ ... }) do done[x.id] = true end; for _, x in ipairs(g.order) do if x.type == "Level" then done[x.id] = true end end; return C.Ready(g, s, done) end
        assert(ready(take) and not ready(veins) and ready(veins, take) and ready(work, take))
        assert(not ready(give, take, work, herb) and not ready(give, take, work, veins) and ready(give, take, work, veins, herb))
    end)
    d.steps[base + 1] = nil
    assert(ok, err)
end)
test("Elven Legends is taken first, done in the library of Dire Maul, and only then handed in", function()
    local d, base = fix.data, #fix.data.steps
    for id, side in pairs { [7481] = "Horde", [7482] = "Alliance" } do
        d.steps[base + 1] = { ID_ATTUNE = side == "Horde" and "400" or "390", ID = "950", TYPE = "Quest", STEP = "", LOCATION = "Feralas", ID_WOWHEAD = tostring(id), FOLLOWS = "0", STAGE = "1", MARKER = "dungeon" }
        local ok, err = pcall(function()
            local g, step = goals({ brd = true }, { [id] = ns.Quests[id] }, { faction = side })[1], {}
            for _, s in ipairs(g.order) do if s.ref == id then step[s.type] = s end end
            local take, work, give = step["Pick Up"], step.Work, step["Turn In"]
            assert(take and work and give, side .. ": three steps")
            eq(work.place.key, "in:dmwest", side); eq(take.place.key, give.place.key, side)
            eq(work.needs[1], take.id, side); eq(give.needs[1], work.id, side)
        end)
        d.steps[base + 1] = nil
        assert(ok, err)
    end
end)
test("one trip is followed from start to end, also at the dock and at sea", function()
    local function leg(kind, name, secs) return { kind = kind, name = name, secs = secs, at = { 0, 0, 0 } } end
    local function way(first, walk) -- the way from the n-th instruction on, as a new plan sees it
        local all = { leg("walk", "Chillwind", walk or 60), leg("fly", "Menethil", 200), leg("walk", "Dock", 20), leg("boat", "Theramore", 180), leg("walk", "Flight master", 30), leg("fly", "Gadgetzan", 100), leg("walk", "Smith", 40) }
        local out = {}
        for i = first, #all do out[#out + 1] = all[i] end
        return out
    end
    local trip = T.Follow(nil, "smith", way(1), 0)
    eq(trip.now, 1); eq(#trip.legs, 7)
    trip = T.Follow(trip, "smith", way(1, 2), 10); eq(trip.now, 2, "at the flight master the walk is done")
    trip = T.Follow(trip, "smith", way(3), 200); eq(trip.now, 3)
    trip = T.Follow(trip, "smith", way(4), 220); eq(trip.now, 4, "at the dock")
    trip = T.Follow(trip, "smith", way(3), 300); eq(trip.now, 4, "at sea the dock is not asked for again")
    trip = T.Follow(trip, "smith", way(5), 400); eq(trip.now, 5); eq(#trip.legs, 7, "all steps")
    trip = T.Follow(trip, "smith", { leg("walk", "Smith", 3) }, 500); eq(trip.now, 7); assert(trip.there)
    trip = T.Follow(trip, "smith", { leg("walk", "Smith", 12) }, 510); assert(trip.there, "no flipping")
    trip = T.Follow(trip, "smith", { leg("walk", "Smith", 40) }, 520); assert(not trip.there)
    -- A trip that starts at the dock has no walk to fall back to. After a long time the boat was missed for good.
    local wait = T.Follow(T.Follow(nil, "smith", way(4), 0), "smith", way(3), 60); eq(wait.now, 1); eq(#wait.legs, 4); assert(wait.aboard)
    wait = T.Follow(wait, "smith", way(3), 900); eq(#wait.legs, 5); assert(not wait.aboard)
    -- A ride that drops out of the plan was not taken, unless the player is where it ends.
    local far = { 0, 9000, 0 }
    local jump = T.Follow(nil, "smith", { leg("teleport", "Inn", 10), leg("walk", "Smith", 60) }, 0, far)
    eq(#T.Follow(jump, "smith", { leg("walk", "Smith", 900) }, 5, far).legs, 1, "no tick for a teleport nobody used")
    eq(T.Follow(jump, "smith", { leg("walk", "Smith", 60) }, 5, { 0, 100, 0 }).now, 2)
    -- The waypoint: the flight master until the flight begins, then where it lands. Nothing for a teleport.
    local go = T.Follow(T.Follow(nil, "smith", way(1), 0), "smith", way(2), 5)
    eq(T.Target(go).name, "Chillwind"); eq(T.Target(go, true).name, "Menethil")
    assert(not T.Target(jump) or jump.now == 2)
    -- Talking to the flight master proves the arrival, also when the known place is a little off, until the player walks off.
    local master = T.Follow(nil, "smith", way(1), 0, { 0, 0, 0 })
    master.met, master.now = { 0, 0, 0 }, 2
    master = T.Follow(master, "smith", way(1), 10, { 0, 30, 0 }); eq(master.now, 2, "still at the flight master")
    master = T.Follow(master, "smith", way(1), 20, { 0, 200, 0 }); eq(master.now, 1, "walked off without flying")
    -- The next stop starts unproven, also when the player still stands where the last one was met.
    master.met = { 0, 0, 0 }
    master = T.Follow(master, "tailor", { leg("walk", "Tailor", 60) }, 30, { 0, 0, 0 }); assert(not master.there and not master.met, "another stop")
    trip = T.Follow(trip, "smith", { leg("teleport", "Inn", 10), leg("walk", "Smith", 60) }, 530); eq(trip.now, 1); eq(#trip.legs, 2)
    eq(#T.Follow(trip, "other", way(6), 540).legs, 2)
end)
test("a teleport is kept for a leg that is worth its cooldown", function()
    eq(T.Worth(0), 0); eq(T.Worth(600), 60); eq(T.Worth(3600), 300); eq(T.Worth(86400), 300)
end)
test("a dungeon quest without a known hand-in ends in the dungeon", function()
    local q = { [1006] = { take = { 1428, 80, 60, "Camp Giver" } } }
    local s = goals({ ony = true }, q)[1].steps
    eq(s["40-20~a"].place.key, "1428:80.0:60.0"); eq(s["40-20"].type, "Turn In"); eq(s["40-20"].place.key, "in:brd")
end)
test("a quest in the log frees its place when it ends where it began", function()
    local r = build(goals({ ony = true }), nil, { log = { have = 20, max = 20 }, onQuest = function(id) return id == 1005 end })
    eq(r.stops[1].net, -1)
end)
test("a full log hands in before it accepts, and a short talk quest needs a free place", function()
    local r = build(goals({ ony = true }, fix.quests), { ["Work1005"] = true }, { log = { have = 20, max = 20 } })
    eq(r.stops[1].steps[1].type, "Turn In"); eq(r.stops[1].steps[2].type, "Pick Up"); eq(r.over, nil)
    r = build(goals({ ony = true }), nil, { log = { have = 20, max = 20 } })
    eq(r.over, r.stops[1], "one more than fits")
end)
test("inside only keeps the reason why a run waits", function()
    local q = { [1006] = { level = 61, take = { 1428, 80, 60, "Camp Giver" }, give = "Blackrock Depths" } }
    local g = goals({ ony = true }, q)
    local done = C.Finished(g, function(s) return s.type == "Quest" and s.ref == 1005 end)
    local r = build(g, nil, { done = done, hide = function(s) return not s.leads and not s.inside end })
    eq(#r.stops, 0); eq(r.blocked[1].step.type, "Level")
end)
test("a stop set aside before the update stays aside", function()
    eq(#build(goals({ ony = true }, fix.quests), nil, { skip = { ["Quest:1005:"] = true } }).stops, 0)
end)
test("windows may ask for times while a plan is under way", function()
    local travel = T.New { faction = "Alliance", known = all }
    local plan = coroutine.create(function() return R.Build { goals = goals({ brd = true }), done = {}, start = IF, travel = travel, pause = coroutine.yield } end)
    assert(coroutine.resume(plan)); assert(travel.Cost(SW, { 0, -7000, -1000 }) > 0)
    while coroutine.status(plan) ~= "dead" do assert(coroutine.resume(plan)); assert(travel.Cost(TB, { 1, 100, 100 }) > 0) end
end)
test("the shipped quest data is usable", function()
    local known = {}
    for _, e in ipairs(ns.Instances) do known[e.name] = true end
    local n = 0
    for id, q in pairs(ns.Quests) do
        n = n + 1
        for _, k in ipairs { "take", "work", "give" } do
            local v = q[k]
            if type(v) == "string" then assert(known[v], id .. " " .. v)
            elseif type(v) == "table" then assert(T.ToWorld(v[1], v[2] / 100, v[3] / 100), id .. " " .. k) end
        end
    end
    assert(n > 200)
    eq(ns.Quests[92345].give, 92344)
end)
test("every open dungeon and raid has a picture for its card", function()
    for _, e in ipairs(ns.Instances) do
        if (e.kind == "dungeon" or e.kind == "raid") and e.open ~= false then
            local f = assert(io.open(dir .. "Images/Cards/" .. e.key .. ".tga", "rb"), "no picture for " .. e.key)
            local head = f:read(18); f:close()
            eq(head:byte(13) + 256 * head:byte(14), 256, e.key .. " width"); eq(head:byte(15) + 256 * head:byte(16), 128, e.key .. " height")
        end
    end
end)
test("the weekly dungeon quest: unknown, taken, and with the dungeons that are planned anyway", function()
    local function week(quest, more) return goals({ weekly = true, brd = more, lbrs = more }, ns.Quests, { weekly = quest }) end
    local function weekly(list) for _, x in ipairs(list) do if x.key == "weekly" then return x end end end
    local ask = weekly(week())
    local first = ask.order[#ask.order]
    eq(first.type .. first.ref, "Pick Up0"); eq(first.place.name, "Pix Xizzix"); eq(first.place.map, 1434)
    eq(ask.class, 2); assert(not C.Complete(ask, {}), "not known is not done")
    -- Before a dungeon is entered with every quest, this one is asked for.
    local all = week(nil, true)
    local order = {}
    for _, g in ipairs(all) do for _, s in ipairs(g.key ~= "weekly" and g.order or {}) do if s.place then order[#order + 1] = s.same end end end
    local r = build(all, nil, { complete = true, order = order })
    local pix, door
    for i, s in ipairs(r.stops) do
        if s.place.name == "Pix Xizzix" then pix = pix or i end
        if s.place.instance then door = door or i end
    end
    assert(pix and door and pix < door, "Pix Xizzix before the first dungeon")
    for _, v in ipairs(ns.Weekly) do
        local g = weekly(week(v.quest))
        local r = build({ g }, { ["Pick Up" .. v.quest] = true })
        local n, runs = 0, {}
        for _, s in ipairs(r.stops) do if s.place.instance then n = n + 1; for _, x in ipairs(s.steps) do runs[x.ref] = s.key end end end
        eq(n, 3, v.quest); eq(r.stops[#r.stops].place.name, "Pix Xizzix"); eq(#r.stops, 4)
        for _, item in ipairs(v.items) do assert(runs[item[1]], "nobody gets " .. item[1]) end
        assert(C.Complete(g, C.Finished({ g }, ask_done(v.quest))), "handed in is done")
    end
    -- The same dungeon is one run for both goals.
    local both = build(week(96075, true), { ["Pick Up96075"] = true }, { complete = true })
    local runs = {}
    for _, s in ipairs(both.stops) do if s.place.instance then runs[s.key] = (runs[s.key] or 0) + 1; if s.key == "in:brd" and s.goals.weekly then eq(s.goals.brd, true, "one run for both") end end end
    eq(runs["in:brd"], 1)
end)
test("a full-size plan is valid, in slices, and quick", function()
    local g = dofile("tests/big.lua")(ns)
    local pauses, t = 0, os.clock()
    local r = build(g, nil, { pause = function() pauses = pauses + 1 end })
    local secs, done = os.clock() - t, {}
    print(("full-size plan: %.0f ms, %d stops, %d pauses"):format(secs * 1000, #r.stops, pauses))
    for _, s in ipairs(r.stops) do
        for _, st in ipairs(s.steps) do
            for _, need in ipairs(st.needs) do assert(done[need], "out of order " .. st.id) end
            done[st.id] = true
        end
        for _, id in ipairs(s.ids) do done[id] = true end
    end
    assert(pauses > 50 and secs < 2, "too slow")
    -- The game has no JIT, so the longest stretch between two pauses matters most.
    local travel, last, worst = T.New { faction = "Alliance", known = all }, nil, 0
    local function timed() local now = os.clock(); worst = math.max(worst, now - last); last = now end
    for round = 1, 2 do
        last, worst, t = os.clock(), 0, os.clock()
        build(g, nil, { travel = travel, before = {}, pause = timed })
        print(("  round %d with a kept network: %.0f ms, longest stretch %.1f ms"):format(round, (os.clock() - t) * 1000, worst * 1000))
    end
end)
test("an item is needed until its quest is handed in, also once it is in the bags", function()
    local function items(g, have, on)
        local out = {}
        C.Items(g, C.Finished({ g }, ask(have)), on or function() return true end, out)
        return out
    end
    local g = goals({ brd = true })[1]
    eq(items(g, {})[5001], true, "to collect")
    eq(items(g, { ["Item5001"] = true })[5001], true, "collected")
    eq(items(g, { ["Item5001"] = true }, function() return false end)[5001], "maybe", "not on the route")
    eq(items(g, { ["Turn In1002"] = true })[5001], false, "handed in")
    eq(items(g, {})[9999], nil, "unknown")
    -- Invented chains. The first item is asked for by the hand-in, although only the second one leads to it.
    local function chain(list)
        local out = { key = "x", entry = {}, steps = {}, order = list }
        for _, s in ipairs(list) do s.needs = s.needs or {}; s.same = s.id; out.steps[s.id] = s end
        return out
    end
    local function two(any)
        return chain { { id = "take", type = "Pick Up", ref = 1, item = 70 }, { id = "a", type = "Item", ref = 71, needs = { "take" } }, { id = "b", type = "Item", ref = 72, needs = any and { "take" } or { "a" } },
            { id = "give", type = "Turn In", ref = 1, needs = any and { "a", "b" } or { "b" }, any = any }, { id = "key", type = "Item", ref = 73, needs = { "give" } }, { id = "end", type = "End", needs = { "key" } } }
    end
    local start = items(two(), {}); eq(start[70], true, "the item that starts the quest"); eq(start[73], true)
    local both = items(two(), { ["Pick Up1"] = true, Item71 = true, Item72 = true })
    eq(both[70], false, "the quest is taken"); eq(both[71], true); eq(both[72], true)
    local over = items(two(), { ["Turn In1"] = true, Item73 = true })
    eq(over[71], false); eq(over[72], false); eq(over[73], "maybe", "a key at the end of a finished chain")
    local either = items(two(true), { ["Pick Up1"] = true, Item71 = true })
    eq(either[71], true, "the one that is there"); eq(either[72], false, "the other way")
end)

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
