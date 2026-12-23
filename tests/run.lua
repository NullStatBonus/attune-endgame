-- luajit tests/run.lua: the plain Lua modules, no game needed.
local dir = "AttuneEndgame/"
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Instances", "Data/Quests", "Travel", "Chains", "Route" } do assert(loadfile(dir .. f .. ".lua"))("AttuneEndgame", ns) end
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
test("Theramore to the Blasted Lands goes by Booty Bay, not Gadgetzan", function()
    local kalimdor, from, to = {}, { 1, -3825, -4440 }, { 0, -10999, -3380 }
    for id, n in pairs(ns.TravelData.nodes) do if n[1] == 1 then kalimdor[id] = true end end
    for _, known in ipairs { T.Known(kalimdor, 60), kalimdor } do
        local names = {}
        for i, l in ipairs(T.New { faction = "Alliance", known = known }.Legs(from, to, "goal")) do names[i] = l.name end
        local text = table.concat(names, ", ")
        assert(text:find("Booty Bay") and not text:find("Powderfuse"), text)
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
test("a skipped step leaves the route with everything after it", function()
    local r = build(goals { brd = true }, nil, { skip = { ["Pick Up:1001:"] = true } })
    for _, s in ipairs(r.stops) do for _, st in ipairs(s.steps) do assert(st.ref ~= 1001 and st.ref ~= 9001) end end
end)
test("a pinned goal comes first", function()
    local r = build(goals { brd = true, lbrs = true }, { Rep9000 = true }, { pin = "lbrs" })
    assert(r.stops[1].goals.lbrs and r.stops[2].goals.lbrs)
end)
test("a budget marks the stops that do not fit", function()
    local r = build(goals { brd = true }, nil, { budget = 900 })
    eq(r.stops[1].beyond, false); eq(r.stops[#r.stops].beyond, true)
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
test("the current stop is dropped when the best stop is right here", function()
    local g = errands { { goal = "brd", spots = { { 1455, 0.4, 0.5 }, { 1428, 0.8, 0.6 } } } }
    local here = T.ToWorld(1428, 0.8, 0.6)
    eq(build(g, nil, { start = here, before = { "1455:0.4:0.5", "1428:0.8:0.6" } }).stops[1].key, "1428:0.8:0.6")
end)
test("quests of another chain wait for the same run", function()
    local g = errands { { goal = "ony", into = "brd", spots = { { 1428, 0.8, 0.6 } } }, { goal = "set2", into = "brd", spots = { { 1446, 0.5, 0.3 } } } }
    eq(runs(build(g), "in:brd"), 1)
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
print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
