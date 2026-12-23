-- luajit tests/run.lua: the plain Lua modules, no game needed.
local dir = "AttuneEndgame/"
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Instances", "Travel", "Chains", "Route" } do assert(loadfile(dir .. f .. ".lua"))("AttuneEndgame", ns) end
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

local function goals(keys)
    local out = {}
    for _, g in ipairs(C.Read { data = fix.data, lang = fix.lang, faction = "Alliance", class = "MAGE", entries = ns.Instances, zones = fix.zones, places = ns.Places }) do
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
test("a finished chain adds nothing", function()
    local g = goals { brd = true }
    eq(#build(g, { ["Turn In1001"] = true, ["Turn In1002"] = true }).stops, 0)
    eq(C.Complete(g[1], C.Finished(g, ask { ["Turn In1001"] = true, ["Turn In1002"] = true })), true)
end)
-- Nine dungeons of 60 steps, about what Attune holds for one level 60 character.
test("a full-size plan is valid, in slices, and quick", function()
    local g, maps = {}, { 1428, 1423, 1422, 1452, 1447, 1455, 1453, 1446, 1449, 1444 }
    for d = 1, 9 do
        local entry = ns.Instances[d]
        local goal = { key = entry.key, entry = entry, steps = {}, order = {} }
        for i = 1, 60 do
            local chain, inside = math.floor((i - 1) / 4), i % 4 == 3
            local map = maps[(d * 7 + chain) % #maps + 1]
            local spot = 0.2 + ((d + chain) % 7) / 10
            local at = inside and (entry.at or T.Centre(entry.zone)) or T.ToWorld(map, spot, 0.5)
            local step = { id = d .. "-" .. i, type = inside and "Kill" or "Quest", ref = d * 1000 + i, needs = i % 4 ~= 1 and { d .. "-" .. (i - 1) } or {},
                same = "x" .. d * 1000 + i, place = { key = inside and "in:" .. entry.key or map .. ":" .. spot, at = at, name = "x", instance = inside and entry or nil } }
            goal.steps[step.id], goal.order[i] = step, step
        end
        g[d] = goal
    end
    local pauses, t = 0, os.clock()
    local r = build(g, nil, { pause = function() pauses = pauses + 1 end })
    local secs, done = os.clock() - t, {}
    print(("full-size plan: %.0f ms, %d stops, %d pauses"):format(secs * 1000, #r.stops, pauses))
    for _, s in ipairs(r.stops) do
        for _, st in ipairs(s.steps) do for _, need in ipairs(st.needs) do assert(done[need], "out of order " .. st.id) end end
        for _, id in ipairs(s.ids) do done[id] = true end
    end
    assert(pauses > 50 and secs < 2, "too slow")
    -- The game has no JIT, so the longest stretch between two pauses matters most.
    local travel, last, worst = T.New { faction = "Alliance", known = all }, nil, 0
    local function timed() local now = os.clock(); worst = math.max(worst, now - last); last = now end
    for round = 1, 2 do
        last, worst, t = os.clock(), 0, os.clock()
        build(g, nil, { travel = travel, current = "none", pause = timed })
        print(("  round %d with a kept network: %.0f ms, longest stretch %.1f ms"):format(round, (os.clock() - t) * 1000, worst * 1000))
    end
end)
print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
