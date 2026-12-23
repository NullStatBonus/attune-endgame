-- CheckThat, the in-game test runner. Optional: every call is checked and guarded, so the addon works the same without it.
local name, ns = ...
local CT = { TEXT = 100 }
ns.CheckThat = CT
local failed, registered

local function api()
    local t = ns.Adapter.checkThat()
    return not failed and type(t) == "table" and t or nil
end
local function guard(what, fn, ...)
    local ok, r = pcall(fn, ...)
    if ok then return r end
    failed = (what .. ": " .. tostring(r)):sub(1, CT.TEXT)
    ns.Log("checkthat: FAILED: %s", failed)
end

function CT.Status()
    if failed then return "failed: " .. failed end
    local t = api()
    if not t then return "not detected" end
    return type(t.Entry) == "function" and "working" or "too old"
end
function CT.Report(key, value)
    local t = api()
    if t and type(t.Report) == "function" then guard("Report", t.Report, name, key, value) end
end

local function first() local r = ns.Engine.route; return r and r.stops[1] end
CT.ENTRIES = {
    integration = CT.Status,
    -- major*10000 + minor*100 + patch, so a plan can compare it.
    version = function()
        local a, b, c = tostring(ns.Adapter.version(name)):match("^(%d+)%.(%d+)%.(%d+)")
        return a and a * 10000 + b * 100 + c or 0
    end,
    problem = function() return ns.Engine.problem or ns.Engine.failed or "none" end,
    stops = function() return ns.Engine.route and #ns.Engine.route.stops or 0 end,
    first = function() local s = first(); return s and s.key or "none" end,
    legs = function() local s, o = first(), {}; for i, l in ipairs(s and s.legs or {}) do o[i] = l.kind end; return table.concat(o, ">") end,
    flights = function() local n = 0; for _ in pairs(ns.db.char.flights or {}) do n = n + 1 end; return n end,
    waypoint = function() return ns.Engine.handle and ns.Engine.handle.kind or "none" end,
    goal = function(key) return ns.Settings.Get("goal." .. tostring(key)) end,
    setting = function(key) return ns.Settings.Get(tostring(key)) end,
}

function CT.Start()
    local t = api()
    -- A run that vanished, or a CheckThat that did, must not leave its test settings behind.
    if ns.db.global.byRun then
        local open = t and type(t.ActiveRun) == "function" and guard("ActiveRun", t.ActiveRun, name)
        if not open then ns.TestSettings(false) end
    end
    if registered or not t or type(t.Entry) ~= "function" then return end
    registered = true
    for key, fn in pairs(CT.ENTRIES) do
        guard("Entry", t.Entry, name, key, function(...)
            local ok, r = pcall(fn, ...)
            if not ok then r = "error: " .. tostring(r) end
            return type(r) == "string" and r:sub(1, CT.TEXT) or r
        end)
    end
    if api() and type(t.Commands) == "function" then guard("Commands", t.Commands, name, { "/aeg" }) end
    -- A test run uses default settings and gives the tester's own back when it ends.
    if api() and type(t.OnRun) == "function" then
        guard("OnRun", t.OnRun, name, function(event)
            if event == "start" then ns.TestSettings(true); ns.db.global.byRun = true elseif event == "end" then ns.TestSettings(false) end
        end)
    end
    ns.Engine.OnChange(function(e)
        CT.Report("route.stops", e.route and #e.route.stops or 0)
        CT.Report("route.first", CT.ENTRIES.first())
    end)
end
