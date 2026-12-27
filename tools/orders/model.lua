-- model.lua: loads the addon's plain files and the persona's goals. Used by anneal.lua and the diagnostics; verify.lua does not use it.
local M = {}
M.WHO = {
    completionist = { show = { true, true, true } },
    raider = { show = { true, false, false } },
    dungeon = { show = { true, true, false }, noraids = true },
    trailblazer = { show = { true, true, true }, outside = true },
    collector = { show = { true, false, true }, noraids = true, extra = "set2" },
}
M.START = { Alliance = { { 0, -4821, -1155 }, { 1, 7940, 2500 }, { 1, -7180, -3780 } }, Horde = { { 1, 1600, -4400 }, { 0, -6650, -2150 }, { 1, 6720, -4640 } } }
function M.Load(side, persona, class, route)
    local ns = {}
    for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Instances", "Data/Quests", "Travel", "Chains" } do assert(loadfile("AttuneEndgame/" .. f .. ".lua"))("AttuneEndgame", ns) end
    assert(loadfile(route or "AttuneEndgame/Route.lua"))("AttuneEndgame", ns)
    local real, T, C = dofile("build/real.lua"), ns.Travel, ns.Chains
    local words = setmetatable({}, { __index = function(_, k) return k end })
    local all = {}
    for id in pairs(ns.TravelData.nodes) do all[id] = true end
    local who, goals, every = assert(M.WHO[persona], "persona?"), {}, {}
    for _, g in ipairs(C.Read { data = real.data, lang = words, faction = side, class = class, entries = ns.Instances, zones = real.zones, places = ns.Places, quests = ns.Quests,
        market = { key = "market", at = T.ToWorld(ns.Markets[side][1][2], ns.Markets[side][1][3] / 100, ns.Markets[side][1][4] / 100), name = "auction house", market = true }, log = function() end }) do
        local e = g.entry
        -- One order holds one way of an either-or: the quest with the lowest number. The addon takes the other one just as well.
        local gone = {}
        for _, step in ipairs(g.order) do
            local keep
            for _, id in ipairs(step.any and step.needs or {}) do
                local s = g.steps[id]
                if s and s.ref and (not keep or s.ref < g.steps[keep].ref) then keep = id end
            end
            for _, id in ipairs(keep and step.needs or {}) do if id ~= keep then gone[id] = true end end
        end
        C.Cut(g, gone)
        -- A wing whose key drops in another one comes after it: its first steps wait for the items there.
        for _, step in ipairs(g.order) do
            local pass = step.place and step.place.instance and step.place.instance.pass
            for _, s in ipairs(pass and pass.from and g.order or {}) do
                if s.type == "Item" and s.place and s.place.key == "in:" .. pass.from then step.also = step.also or {}; step.also[#step.also + 1] = s.id end
            end
        end
        every[#every + 1] = g
        local on = e.key == who.extra or not e.optional and not (who.noraids and e.kind == "raid")
        if e.open ~= false and on and who.show[g.class] then goals[#goals + 1] = g end
    end
    return { ns = ns, T = T, C = C, R = ns.Route, goals = goals, every = every, who = who, known = all, side = side, class = class,
        hide = who.outside and function(s) return s.inside end or nil,
        travel = T.New { faction = side, known = all } }
end
return M
