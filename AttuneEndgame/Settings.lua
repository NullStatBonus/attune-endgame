-- Settings pages and the keys behind /aeg get and /aeg set.
local name, ns = ...
local L, E = ns.L, ns.Engine
local S = {}
ns.Settings = S

ns.DEFAULTS = { profile = { tracker = true, toast = true, party = true, waypoint = true, navigation = "auto", teleports = true, boats = true, show = { true, true, true }, where = "both", order = "short", theme = "black", windows = {},
    minimap = true, minimapAngle = 210, loginWindow = false, goals = {}, hud = { scale = 100, background = 80, text = 100, locked = false }, look = {} } }

local function p() return ns.db.profile end

-- Every window follows the player's theme. Black is the default. The same choices as in the sibling addons.
function ns.Themes()
    if S.themes == nil then
        local l = ns.LTTProvider(20, "NewThemes")
        S.themes = l and l.NewThemes({ id = name, addon = L["Attune Endgame"], saved = ns.db.global, look = function() return p().look end, get = function() return p().theme end, set = function(id) p().theme = id; return true end,
            applied = function() ns.UI.Look(); ns.UI.Refresh() end,
            themes = { { id = "black", title = L["Black"], style = { ["surface.panel.fill"] = { 0, 0, 0 }, ["toast.panel.fill"] = { 0, 0, 0 } } } },
            strings = { title = L["Theme"], help = L["Changes the colors of the tracker and every window."], classic = L["Classic"], applying = L["Applying theme"] } }) or false
        ns.KeepLook()
    end
    return S.themes or nil
end
-- Size and opacity of the windows, from the Theme tab. nil with an older library: there the tracker's settings count for the windows too.
function ns.WindowLook()
    local themes = ns.Themes()
    return themes and themes.SettingsTab and themes.Look() or nil
end
-- The windows used to follow the tracker's settings. They keep that look, once for each profile. The old values stay for the tracker.
function ns.KeepLook()
    if not (S.themes and S.themes.Migrate) then return end
    local h = p().hud
    local function changed(v) return v ~= 100 and v / 100 or nil end
    S.themes.Migrate({ scale = changed(h.scale), opacity = changed(h.background), textOpacity = changed(h.text), iconOpacity = changed(h.text) }) -- the text setting dimmed the icons too
end
-- Adds the window colors to the options of a window. bare: the colors only, for the tracker, which has its own size and opacity.
function ns.Dress(options, bare)
    local themes = ns.Themes()
    if themes then options.style = themes.Style(bare and { look = false } or nil) else options.rgb, options.popupRgb = { 0, 0, 0 }, { 0, 0, 0 } end
    return options
end
local function apply(what, key)
    if what == "route" then E.aimed = nil; E.Refresh("settings") end
    -- Only its own switch touches the minimap button: another addon can have put it into a drawer.
    if key == "minimap-button" then ns.UI.Minimap() end
    ns.UI.Refresh()
end

-- key -> { field, kind, what changes, min, max }
S.KEYS = {
    tracker = { "tracker", "bool" }, toast = { "toast", "bool" }, party = { "party", "bool" }, ["login-window"] = { "loginWindow", "bool" },
    ["minimap-button"] = { "minimap", "bool" }, waypoint = { "waypoint", "bool", "route" }, teleports = { "teleports", "bool", "route" },
    boats = { "boats", "bool", "route" }, navigation = { "navigation", "nav", "route" }, theme = { "theme", "theme" },
    ["show.attunements"] = { 1, "bool", "route" }, ["show.dungeon-quests"] = { 2, "bool", "route" }, ["show.raid-quests"] = { 3, "bool", "route" },
    ["show.where"] = { "where", "where", "route" }, order = { "order", "order", "route" },
    ["tracker.scale"] = { "scale", "number", nil, 50, 200 }, ["tracker.background-opacity"] = { "background", "number", nil, 0, 100 },
    ["tracker.text-opacity"] = { "text", "number", nil, 20, 100 }, ["tracker.locked"] = { "locked", "bool" },
}
local function home(key) return key:match("^tracker%.") and p().hud or key:match("^show%.") and key ~= "show.where" and p().show or p() end
local WHERE = { both = true, outside = true, inside = true }
local ORDER = { short = true, attunements = true }

function S.Get(key)
    local goal = key:match("^goal%.(%w+)$")
    if goal then for _, e in ipairs(ns.Instances) do if e.key == goal then return E.Enabled(e) end end; return end
    local k = S.KEYS[key]
    if k then return home(key)[k[1]] end
end
function S.Set(key, value)
    local goal = key:match("^goal%.(%w+)$")
    if goal and S.Get(key) == nil or not goal and not S.KEYS[key] then return false, L["There is no setting named %s."]:format(key) end
    local k = goal and { nil, "bool" } or S.KEYS[key]
    if type(value) == "string" then
        local text = value:lower()
        if k[2] == "bool" then value = text == "on" or text == "true" or (text ~= "off" and text ~= "false" and value) end
        if k[2] == "number" then value = tonumber(text) end
        if k[2] == "nav" then value = ns.Nav.FindProvider(text) end
        if k[2] == "theme" then
            value = nil
            for _, c in ipairs(ns.Themes() and ns.Themes().choices or {}) do if c.id == text then value = text end end
        end
        if k[2] == "where" then value = WHERE[text] and text end
        if k[2] == "order" then value = ORDER[text] and text end
    end
    if k[2] == "bool" and type(value) ~= "boolean" then return false, L["Use on or off."] end
    if k[2] == "theme" then
        if not value then
            local ids = {}
            for i, c in ipairs(ns.Themes() and ns.Themes().choices or {}) do ids[i] = c.id end
            return false, L["Use one of: %s."]:format(table.concat(ids, ", "))
        end
        ns.Themes().Select(value); ns.Log("setting theme = %s", value)
        return true
    end
    if k[2] == "where" and not value then return false, L["Use both, outside or inside."] end
    if k[2] == "order" and not value then return false, L["Use short or attunements."] end
    if k[2] == "nav" and not value then return false, L["Use auto, tomtom, waypointui or native."] end
    if k[2] == "number" and not (type(value) == "number" and value >= k[4] and value <= k[5]) then
        return false, L["Use a number from %d to %d."]:format(k[4], k[5])
    end
    if key == "order" then ns.db.char.pin = nil end -- the order is for all goals, so none stays first
    if goal then E.SetEnabled(goal, value) else home(key)[k[1]] = value; apply(k[3], key) end
    ns.Log("setting %s = %s", key, tostring(value))
    return true
end

local function scope() return ns.db:GetCurrentProfile() end
local function check(key, title, help)
    return { kind = "check", title = title, help = help, fieldKey = key, scope = scope, get = function() return S.Get(key) end, set = function(v) return S.Set(key, v) end }
end

local function theme()
    local themes = ns.Themes()
    if not themes then return { description = L["Update LibThatThat to choose a theme."] } end
    local field = themes.Field()
    field.scope = scope
    return field
end

local function mover()
    return { owner = scope, locked = function() return p().hud.locked end,
        preview = function() ns.UI.moving = true; ns.UI.DrawTracker() end, stop = function() if ns.UI.hud then ns.UI.hud:StopMovingOrSizing() end end,
        candidate = function() return ns.LTTProvider(15, "CapturePosition").CapturePosition(ns.UI.hud, UIParent, "TOPLEFT") end,
        commit = function(at) p().hud.position = at end, apply = function() ns.UI.dragged = nil; ns.UI.DrawTracker() end,
        finish = function() ns.UI.moving = nil; ns.UI.DrawTracker() end }
end

-- Sentences that report the current state.
local function goalsNow()
    local off = {}
    for _, e in ipairs(ns.Instances) do if not e.optional and not E.Enabled(e) then off[#off + 1] = ns.Words.Goal(e) end end
    return #off > 0 and L["Off: %s. Everything else is on."]:format(table.concat(off, ", ")) or L["All level 60 dungeons and raids are on."]
end
local function flightsNow()
    local n = 0
    for _ in pairs(ns.db.char.flights or {}) do n = n + 1 end
    if (ns.Adapter.level() or 0) >= ns.Travel.MAX then
        return L["%d flight points recorded. The rest count as known until you open a flight map on that continent."]:format(n)
    end
    return n > 0 and L["%d flight points known on this character."]:format(n) or L["Flight points unknown. Open any flight master's map once."]
end
local function personaNow()
    local who = ns.Personas.Current()
    if not who then return L["None chosen. A persona sets up your route for how you play."] end
    return ns.Personas.Kept() and who.name or L["%s, changed by you"]:format(who.name)
end
function S.Status() return personaNow() .. goalsNow() .. flightsNow() .. ns.db.profile.order .. (ns.db.char.pin or "") .. tostring(p().tracker) end
local function live(text)
    return { create = function(parent)
        local f = CreateFrame("Frame", nil, parent)
        local s = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        s:SetPoint("TOPLEFT"); s:SetJustifyH("LEFT"); s:SetWordWrap(true)
        return { frame = f, Refresh = function(width) s:SetWidth(width); s:SetText(text()); f:SetSize(width, s:GetStringHeight() + 6); return s:GetStringHeight() + 6 end }
    end }
end

local MAP = { background = "tracker.background-opacity", text = "tracker.text-opacity", scale = "tracker.scale", locked = "tracker.locked" }
S.COMMANDS = {
    { "/aeg", L["Open or close the route window."] }, { "/aeg next", L["Say the next stop in chat."] }, { "/aeg goals", L["Choose dungeons and raids."] },
    { "/aeg done", L["See every finished step."] }, { "/aeg shop", L["See the items and gold your route needs."] }, { "/aeg intro", L["Choose a persona and see how the addon works."] }, { "/aeg on <goal>", L["Turn a goal on, such as brd. Use off to turn it off."] },
    { "/aeg time <minutes>", L["Limit the travel time in minutes. 0 removes the limit."] },
    { "/aeg times", L["See the dungeon and riding times measured on your own runs. Add clear to forget them."] }, { "/aeg settings <page>", L["Open settings."] },
    { "/aeg status", L["Show your settings and route in chat."] }, { "/aeg get <key>", L["Read one setting."] }, { "/aeg set <key> <value>", L["Change one setting."] },
    { "/aeg demo", L["Show a sample route for 15 seconds."] }, { "/aeg debug on", L["Record a problem. Use off to stop."] },
    { "/aeg log", L["Open the report to copy."] }, { "/aeg log clear", L["Clear the recording."] }, { "/aeg testsettings on", L["For testers: use default settings for a while."] },
}

-- Whether the library has the two tabs that all addons share.
local function joined()
    local notices = ns.UI.Notices()
    return ns.WindowLook() ~= nil and notices ~= nil and notices.SettingsTab ~= nil
end
local function toast(visible)
    local row = check("toast", L["Tell me when the next stop changes"], L["A short notice, never in combat."])
    row.visible = visible
    return row
end

local function appearance(l)
    local editor = { create = function(parent, reflow)
        local a = assert(ns.LTTProvider(17, "NewAppearanceEditor"))
        return assert(a.NewAppearanceEditor(parent, { scope = scope, reflow = reflow, move = mover(),
            get = function(k) return MAP[k] and S.Get(MAP[k]) end, set = function(k, v) if MAP[k] then return S.Set(MAP[k], v) end end,
            resetPosition = function() p().hud.position = nil; ns.UI.DrawTracker() end,
            fields = { color = false, icon = false, scale = { min = 50, max = 200 }, text = { min = 20, max = 100 } } }))
    end }
    if not joined() then
        return assert(l.NewFormPage({ id = "appearance", title = L["Appearance"], scope = scope, items = {
            { heading = L["Theme"], rule = true }, theme(), { heading = L["Size, opacity and tracker position"], rule = true }, editor } }))
    end
    return assert(l.NewTabbedPage({ id = "appearance", title = L["Appearance"], tabs = {
        assert(ns.Themes().SettingsTab({ strings = L })),
        assert(ns.UI.Notices().SettingsTab({ strings = L, before = { toast() } })),
        assert(l.NewFormPage({ id = "tracker", title = L["Tracker"], scope = scope, items = { { heading = L["Size, opacity and tracker position"], rule = true }, editor } })),
    } }))
end

local function pages(l)
    local provider = assert(ns.LTTProvider(16, "NewProfilesPage"))
    local out = {
        assert(l.NewFormPage({ id = "home", title = L["Home"], scope = scope, items = {
            { heading = L["Persona"], rule = true },
            live(personaNow),
            { actions = { { title = L["Choose a persona..."], run = function() ns.Intro.Open() end } } },
            { heading = L["What comes first"], rule = true },
            live(function() return ns.db.char.pin and L["Now: %s"]:format(ns.UI.First() and L["%s first"]:format(ns.Words.Goal(ns.UI.First().entry)) or ns.Words.Order()) or L["The order of your route."] end),
            { create = function(parent)
                local cards = assert(ns.LTTProvider(17, "NewChoiceCards").NewChoiceCards(parent, ns.Words.ORDERS, ns.UI.Ordered, ns.UI.Order, false, { action = true }))
                return { frame = cards.frame, Refresh = cards.Refresh }
            end },
            { heading = L["Your route"], rule = true },
            check("tracker", L["Show the tracker"], L["Keeps the current step on screen."]),
            check("login-window", L["Open the route window at login"], L["Shows your numbered steps when you enter the game."]),
            check("minimap-button", L["Show the minimap button"], L["Click it to show or hide the tracker, right-click for settings."]),
            toast(function() return not joined() end), -- else it is on the Notices tab
            check("party", L["Share needs with my party"], L["Sends only which dungeons and raids you need."]),
            { heading = L["Goals"], rule = true },
            live(goalsNow),
            { actions = { { title = L["Choose goals"], run = function() ns.UI.Open("goals") end } } },
        } })),
        assert(l.NewFormPage({ id = "navigation", title = L["Navigation"], scope = scope, items = {
            { heading = L["Waypoint"], rule = true },
            check("waypoint", L["Point to the next place"], L["Your own map pin comes back when the route ends."]),
            { kind = "choice", title = L["Waypoint"], fieldKey = "navigation", choices = (function()
                local c = {}
                for i, n in ipairs(ns.Nav.PROVIDERS) do c[i] = { id = n[1], title = n[2] } end
                return c
            end)(), get = function() return p().navigation end, set = function(v) return S.Set("navigation", v) end },
            { heading = L["Ways to travel"], rule = true },
            check("teleports", L["Hearthstone and other teleports"], L["Used when ready, or when waiting is still faster."]),
            check("boats", L["Boats and zeppelins"], L["Times include an average wait."]),
            live(flightsNow),
        } })),
        appearance(l),
        assert(l.NewFormPage({ id = "advanced", title = L["Advanced"], scope = scope, items = {
            { heading = L["Report a problem"], rule = true },
            { kind = "check", title = L["Recording"], fieldKey = "debug", help = L["Turn on, repeat the problem, then copy the report."], get = function() return ns.Debug() end, set = function(v) ns.Debug(v) end },
            { actions = { { title = L["Debug report"], run = function() ns.Report() end }, { title = L["Clear"], run = function() ns.AskClear() end } } },
        } })),
        assert(provider.NewProfilesPage(ns.ProfileActions(ns.db))),
    }
    local about, list
    out[#out + 1] = assert(l.NewTabbedPage({ id = "about", title = L["About"], tabs = {
        { id = "summary", title = L["About"], render = function(body, width)
            about = about or assert(l.NewAbout(body, width, ns.LibThatThatPins, { heading = L["Attune Endgame · Version %s"]:format(tostring(ns.Adapter.version(name))),
                purpose = L["Plans the best route through your level 60 attunements, dungeons and raids. Quest chains come from Attune by CixiDelmont. Quest places come from MetaForge, https://metaforge.app"],
                gettingStarted = L["Getting started"], guide = L["Open a flight master's map once, then follow the tracker. Type /aeg for the full route."],
                libraries = L["Libraries"], library = L["Library"], status = L["Status"], libraryHelp = L["Compare the included versions with the ones loaded now."],
                embedded = L["Embedded"], active = L["Active"], missing = L["Missing"], older = L["Older"], newer = L["Newer"], matching = L["Matching"] }))
            about.Refresh(width)
            return about.height
        end },
        { id = "cli", title = L["CLI"], render = function(body, width)
            if not list then list = assert(l.NewCommandList(body, S.COMMANDS)); list.frame:SetPoint("TOPLEFT") end
            return assert(list.Refresh(width))
        end },
    } }))
    return out
end

function ns.OpenSettings(page)
    if not ns.window then
        local l, why = ns.LTTProvider(17, "NewSettingsWindow", "NewFormPage", "NewTabbedPage", "NewAbout", "NewCommandList")
        if not l then ns.Say(L["The window cannot open: %s"]:format(tostring(why))); return end
        ns.window = assert(l.NewSettingsWindow(ns.Dress { app = name, title = L["Attune Endgame"], addonTitle = L["Addon"], native = true, width = 760, height = 520,
            formLayout = { headings = "rule", actions = "flow" }, scope = function() return L["Profile: %s"]:format(ns.db:GetCurrentProfile()) end, pages = pages(l) }))
        local launch = ns.LTTProvider(17, "NewSettingsLauncher")
        if launch then S.launcher = launch.NewSettingsLauncher(ns.window, { app = name, title = L["Attune Endgame"], action = L["Open settings"], open = ns.OpenSettings }) end
    end
    page = page and page ~= "" and page:lower() or "home"
    -- Only on opening: a window that changes size under the slider that sets it would run away from the mouse.
    if not ns.window.frame:IsShown() then ns.UI.Scale("settings", ns.window); ns.UI.Settle("settings", ns.window) end
    ns.window.Open(ns.window.HasPage(page) and page or "home")
    ns.UI.Look()
end
