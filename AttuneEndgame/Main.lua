local name, ns = ...
local L, E = ns.L, ns.Engine

function ns.Say(text)
    local lib = ns.LTTProvider(17, "FormatChatLine")
    for line in tostring(text):gmatch("[^\r\n]+") do
        print(lib and lib.FormatChatLine(L["Attune Endgame"], line) or "[" .. L["Attune Endgame"] .. "] " .. line:gsub("|", "||"))
    end
end

function ns.Initialize()
    if ns.db then return true end
    ns.new = rawget(_G, name .. "DB") == nil -- nothing saved: the addon was never used
    local db, why = ns.OpenDatabase(ns.DEFAULTS, ns.KeepStart)
    if not db then ns.Say(L["Saved settings cannot be read: %s"]:format(tostring(why))); return false end
    ns.db = db
    db.global.start = 1 -- see ns.KeepStart
    ns.events = E.events
    return true
end

-- Test settings: a throwaway profile, and the tester's own profile back afterwards.
local TEST = "AttuneEndgame test"
function ns.TestSettings(on)
    local g, db = ns.db.global, ns.db
    if on and not g.before then
        g.before = db:GetCurrentProfile()
        db:SetProfile(TEST); db:ResetProfile()
        ns.Log("test settings: on")
    elseif not on and g.before then
        db:SetProfile(g.before); g.before, g.byRun = nil, nil
        ns.Log("test settings: off (own settings restored)")
        pcall(db.DeleteProfile, db, TEST, true)
    end
end

function ns.ReportText()
    local r = E.route
    local out = { "Attune Endgame debug report", "version: " .. tostring(ns.Adapter.version(name)), "attune: " .. tostring(ns.Adapter.version("Attune")) .. ", " .. (E.problem or "readable"),
        "client: " .. table.concat({ tostringall(GetBuildInfo()) }, " ", 1, 2), "checkthat: " .. ns.CheckThat.Status(),
        "route: " .. (r and #r.stops .. " stops, first " .. (r.stops[1] and r.stops[1].key or "none") or "none") .. (E.failed and ", failed: " .. E.failed or ""),
        "waypoint: " .. ns.CheckThat.ENTRIES.waypoint() .. ", flight points: " .. ns.CheckThat.ENTRIES.flights() }
    local keys = {}
    for key in pairs(ns.Settings.KEYS) do keys[#keys + 1] = key end
    table.sort(keys)
    for i, key in ipairs(keys) do keys[i] = key .. "=" .. tostring(ns.Settings.Get(key)) end
    out[#out + 1] = "settings: " .. table.concat(keys, ", ")
    local off = {}
    for _, e in ipairs(ns.Instances) do if not E.Enabled(e) then off[#off + 1] = e.key end end
    out[#out + 1] = "persona: " .. tostring(ns.db.profile.persona) .. (ns.Personas.Kept() and "" or ", filters changed or none")
    out[#out + 1] = "goals off: " .. (#off > 0 and table.concat(off, ", ") or "none")
    out[#out + 1] = ns.Debug() and "debug log: on" or "debug log: off (type /aeg debug on, repeat the problem, then /aeg log)"
    for _, e in ipairs(ns.LogEntries()) do out[#out + 1] = ("[%.1f] %s"):format(e.t or 0, tostring(e.msg)) end
    return table.concat(out, "\n")
end

local function copy(kind, title, text)
    local lib, why = ns.LTTProvider(17, "NewCopyWindow")
    if not lib then ns.Say(L["The window cannot open: %s"]:format(tostring(why))); return end
    ns.copy = ns.copy or assert(lib.NewCopyWindow(nil, ns.Glyphs(ns.Dress { native = true, selectTitle = L["Select all"] })))
    ns.copy.Show(kind, title, text, L["Press Ctrl+A to select everything, then Ctrl+C to copy."])
end
function ns.Report() copy("diagnostics", L["Attune Endgame debug report"], ns.ReportText()) end

local function ask(title, summary, button, run)
    local lib = ns.LTTProvider(18, "NewConfirmation")
    if not lib then return end
    ns.confirm = ns.confirm or assert(lib.NewConfirmation(UIParent, ns.Dress {}))
    ns.confirm.Open({ title = title, label = L["Clear"], summary = summary, confirmTitle = button, confirm = run })
end
function ns.AskClear()
    ask(L["Clear the recording?"], L["This removes the recorded events. Your settings and progress stay."], L["Clear recording"], function() ns.LogClear(); ns.Say(L["Recording cleared."]) end)
end
local function askTimes()
    ask(L["Clear the measured times?"], L["The addon goes back to its estimates and learns again from your next runs and rides."], L["Clear times"],
        function() E.ForgetTimes(); ns.Say(L["Measured times cleared."]) end)
end

local function status()
    local r = E.route
    ns.Say(E.problem and L["Attune's data could not be read."] or r and L["%d stops · about %s of travel"]:format(#r.stops, ns.Words.Time(r.seconds)) or L["Finding the best route..."])
    for _, line in ipairs(ns.Settings.Now()) do ns.Say(line) end
    if ns.Debug() then ns.Say(L["Debug recording is on. Type /aeg log to see the report."]) end
end

local function show(key) ns.Say(("%s = %s"):format(key, tostring(ns.Settings.Get(key)))) end
local function unknown() ns.Say(L["Unknown setting. Type /aeg get."]) end
local function set(key, value)
    if ns.Settings.Get(key) == nil then unknown(); return end
    local ok, why = ns.Settings.Set(key, value)
    if ok then show(key) else ns.Say(L["Wrong value. %s"]:format(why)) end
end
local function goal(key, value)
    if ns.Settings.Get("goal." .. key) == nil then ns.Say(L["Unknown goal. Type /aeg help goals."]) else set("goal." .. key, value) end
end
local function list(rows) for _, c in ipairs(rows) do ns.Say(c[1] .. "  " .. c[2]) end end

local run = {
    [""] = function() ns.UI.Toggle() end,
    goals = function() ns.UI.Open("goals") end,
    done = function() ns.UI.Open("done") end,
    shop = function() ns.UI.Open("shop") end,
    gear = function() ns.UI.Open("gear") end,
    intro = function() ns.Intro.Open() end,
    next = function()
        local s = E.route and E.route.stops[1]
        if not s then local a, b = ns.UI.Message(); ns.Say(a .. (b and " " .. b or "")); return end
        ns.Say(L["Next: %s"]:format(ns.Words.Title(s)))
        for i, line in ipairs(ns.Words.Lines(s)) do ns.Say(("1.%d %s"):format(i, line)) end
    end,
    settings = function(rest) ns.OpenSettings(rest) end,
    status = status,
    on = function(rest) goal(rest, "on") end,
    off = function(rest) goal(rest, "off") end,
    get = function(rest)
        if rest == "" then for _, key in ipairs(ns.Settings.Keys()) do show(key) end
        elseif ns.Settings.Get(rest) == nil then unknown()
        else show(rest) end
    end,
    set = function(rest) set(rest:match("^(%S*)%s*(.*)$")) end,
    time = function(rest)
        local m = tonumber(rest)
        if not m or m < 0 then ns.Say("/aeg time <minutes>"); return end
        E.Budget(m > 0 and m or nil)
        ns.Say(m > 0 and L["Planning for %s of travel."]:format(ns.Words.Time(m * 60)) or L["No travel limit."])
    end,
    times = function(rest)
        if rest == "clear" then askTimes(); return end
        local lines = ns.Words.Times()
        if #lines == 0 then ns.Say(L["No times measured yet. The addon learns them from your dungeon runs and rides."]) end
        for _, line in ipairs(lines) do ns.Say(line) end
    end,
    macro = function() ns.Target.Create() end,
    pause = function() E.Pause(true); ns.Say(L["Route paused. Type /aeg play to go on."]) end,
    play = function() E.Pause(false); ns.Say(L["The route goes on from here."]) end,
    -- Points of a way, measured by walking it: tools/guide.json takes them as they are. rest: small letters, note: as typed.
    way = function(rest, note)
        local list = ns.db.global.way or {}
        if rest == "" then
            if not list[1] then ns.Say(L["No points saved yet. Stand at a place and type /aeg way with a few words about it."]); return end
            local out = {}
            for i, p in ipairs(list) do out[i] = ('[%d, %.1f, %.1f, "%s"]'):format(p[1], p[2], p[3], (p[4]:gsub('["\\]', "'"))) end
            copy("way", L["Points of a way"], table.concat(out, ",\n"))
        elseif rest == "undo" then
            local last = table.remove(list)
            ns.Say(last and L["Removed: %s"]:format(last[4]) or L["No points saved yet. Stand at a place and type /aeg way with a few words about it."])
        elseif rest == "clear" then
            ask(L["Remove all points?"], L["This removes the points you saved with /aeg way."], L["Remove all"], function() ns.db.global.way = nil; ns.Say(L["All points removed."]) end)
        else
            local at, map = ns.Adapter.position()
            local x, y
            if at then map, x, y = ns.Travel.ToMap(at, map) end
            list[#list + 1] = { x and map or 0, x and x * 100 or 0, x and y * 100 or 0, note }
            ns.db.global.way = list
            ns.Say(x and L["Point %d saved: %s (%.1f, %.1f)"]:format(#list, ns.Adapter.mapName(map) or "?", x * 100, y * 100) or L["Point %d saved without a position: the game gives none here."]:format(#list))
        end
    end,
    demo = function() ns.UI.Demo() end,
    debug = function(rest)
        if rest ~= "on" and rest ~= "off" then ns.Say("/aeg debug on, /aeg debug off"); return end
        ns.Debug(rest == "on"); ns.Log("debug log turned on"); ns.Say(rest == "on" and L["Debug recording is on. Type /aeg log to see the report."] or L["Debug recording is off."])
    end,
    log = function(rest) if rest == "clear" then ns.AskClear() else ns.Report() end end,
    testsettings = function(rest) ns.TestSettings(rest == "on"); ns.Say(ns.db.global.before and L["Test settings are on."] or L["Test settings are off."]) end,
    help = function(rest)
        list(ns.Settings.TOPICS[rest] or ns.Settings.COMMANDS)
        if rest ~= "goals" then return end
        local names = {}
        for i, e in ipairs(ns.Instances) do names[i] = e.key .. " (" .. ns.Words.Goal(e) .. ")" end
        ns.Say(L["Goals: %s."]:format(table.concat(names, ", ")))
    end,
}

local function command(msg)
    local word, rest = tostring(msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    word = word:lower()
    if run[word] then run[word](rest:lower(), rest) else ns.Say(L["Unknown command. Type /aeg help."]) end
end

-- Everything here is for level 50 and up. Below that nothing starts, and one event waits for the level.
ns.LEVEL = 50
function ns.Resting()
    local level = ns.Adapter.level() or ns.LEVEL
    if level >= ns.LEVEL then return false end
    local function say() ns.Say(L["Attune Endgame rests until level %d. It starts by itself then."]:format(ns.LEVEL)) end
    if not ns.waker then
        -- The first character to log in may be a low one. The intro waits for the first that can use it.
        if ns.new then ns.db.global.intro = "due" end
        ns.waker = CreateFrame("Frame")
        ns.waker:RegisterEvent("PLAYER_LEVEL_UP")
        ns.waker:SetScript("OnEvent", function(self, _, now)
            if now < ns.LEVEL then return end
            self:UnregisterAllEvents()
            -- The game's own level follows the event. Switched off meanwhile: stay off.
            ns.Adapter.after(1, function() if ns.waker == self then ns.waker = nil; ns.Enable() end end)
        end)
        SLASH_ATTUNEENDGAME1, SLASH_ATTUNEENDGAME2 = "/aeg", "/attuneendgame"
        SlashCmdList.ATTUNEENDGAME = say
        say()
    end
    return true
end

function ns.Start()
    ns.Log("---- login ----")
    ns.WatchProfiles(true)
    for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        ns.db.RegisterCallback(E, event, function(_, _, other) E.aimed, ns.UI.peek = nil, nil; ns.Settings.EndMove(); ns.Intro.Stop(); if ns.UI.menu then ns.UI.menu.Close() end; if ns.Themes() then ns.KeepLook(); ns.Themes().Refresh() end; ns.UI.NoticeScope(event, other); ns.UI.SettleAll(); ns.UI.Minimap(); ns.UI.Refresh(); E.Refresh("goals") end)
    end
    ns.db.RegisterCallback(E, "OnProfileDeleted", function(event, _, other) ns.UI.NoticeScope(event, other) end)
    -- Before the database drops its defaults at logout or /reload. PLAYER_LOGOUT itself is too late.
    ns.db.RegisterCallback(ns.UI, "OnDatabaseShutdown", ns.UI.StoreAll)
    SLASH_ATTUNEENDGAME1, SLASH_ATTUNEENDGAME2 = "/aeg", "/attuneendgame"
    SlashCmdList.ATTUNEENDGAME = command
    ns.UI.Start(); ns.Party.Start(); ns.Keep.Start(); ns.CheckThat.Start(); E.Start(); ns.Intro.Start()
end

function ns.Stop()
    ns.WatchProfiles(false)
    ns.Settings.EndMove(); E.Stop(); ns.Intro.Stop(); ns.UI.Stop()
    if ns.window then ns.window.Close() end
end
