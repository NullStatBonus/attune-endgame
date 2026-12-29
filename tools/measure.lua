-- Counts the VM instructions of a full-size plan. The game runs Lua without a JIT, so the longest stretch between two pauses is what the player feels.
-- Use: luajit -joff tools/measure.lua   Prints JSON for tools/guard_facts.py.
local ns = {}
for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Instances", "Data/Quests", "Data/Guide", "Travel", "Chains", "Route", "Learn" } do assert(loadfile("AttuneEndgame/" .. f .. ".lua"))("AttuneEndgame", ns) end
local goals, all = dofile("tests/big.lua")(ns), {}
for id in pairs(ns.TravelData.nodes) do all[id] = true end
local travel, out = ns.Travel.New { faction = "Alliance", known = all }, {}
for _, round in ipairs { "cold", "warm" } do
    local total, last, worst = 0, 0, 0
    debug.sethook(function() total = total + 100 end, "", 100)
    ns.Route.Build { goals = goals, done = ns.Chains.Finished(goals, function() return false end), start = { 0, -4821, -1155 }, travel = travel,
        pause = function() worst = math.max(worst, total - last); last = total end }
    debug.sethook()
    worst = math.max(worst, total - last) -- also the end, and everything when nothing pauses
    out[#out + 1] = ('"%s":{"total":%d,"stretch":%d}'):format(round, total, worst)
end
print("{" .. table.concat(out, ",") .. "}")
