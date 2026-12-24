-- Reports what the addon makes of the chains in build/real.lua, for tools/intake.py. One fact a line, split by tabs. It only reports.
local M = dofile("tools/orders/model.lua")
local ORDERS = {}
assert(loadfile("AttuneEndgame/Data/Orders.lua"))("AttuneEndgame", ORDERS)
local function say(...) print(table.concat({ ... }, "\t")) end
local seen = {}
local function once(...)
    local line = table.concat({ ... }, "\t")
    if not seen[line] then seen[line] = true; print(line) end
end
for _, side in ipairs { "Alliance", "Horde" } do
    for persona in pairs(ORDERS.Orders[side]) do
        local m = M.Load(side, persona, "WARRIOR")
        local listed = {}
        for _, key in ipairs(m.R.Order(ORDERS.Orders[side][persona])) do listed[key] = true end
        -- Also the goals that are off or not open yet: a player can turn them on, and the game can open them.
        for _, g in ipairs(m.every) do
            for _, s in ipairs(g.order) do
                if m.C.QUEST[s.type] then
                    if not m.ns.Quests[s.ref] then once("nodata", s.ref, g.key) end
                    if not (s.place and s.place.at) then once("noplace", s.ref, g.key)
                    elseif s.place.approximate and not s.place.instance and s.type ~= "Work" then once("rough", s.ref, g.key) end
                end
            end
        end
        for _, g in ipairs(m.goals) do
            for _, s in ipairs(g.order) do
                if m.C.QUEST[s.type] and not listed[s.same] and not (m.hide and m.hide(s)) then once("unlisted", side, persona, s.ref) end
            end
        end
    end
end
-- Every goal of the addon and the chains it names, also those that are off.
local ns = M.Load("Alliance", "completionist", "WARRIOR").ns
for _, e in ipairs(ns.Instances) do for side, id in pairs(e.attune or {}) do say("uses", id, side, e.name, e.key) end end
