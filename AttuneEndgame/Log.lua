-- Bounded debug log, off by default, in the shape of the author's other addons. Never logs character names.
local _, ns = ...
local MAX = 1000

local function store()
    local g = ns.db and ns.db.global
    if not g then return end
    g.log = g.log or { entries = {} }
    return g.log
end

function ns.Debug(on)
    local s = store()
    if on ~= nil and s then s.enabled = on and true or false end
    return s and s.enabled == true
end

function ns.Log(text, ...)
    local s = store()
    if not s or not s.enabled then return end
    s.entries[#s.entries + 1] = { t = GetTime(), msg = select("#", ...) > 0 and tostring(text):format(...) or tostring(text) }
    while #s.entries > MAX do table.remove(s.entries, 1) end
end

function ns.LogEntries() local s = store(); return s and s.entries or {} end
function ns.LogClear() local s = store(); if s then s.entries = {} end end
