-- Settings pages, the keys behind /aeg get and /aeg set, and the list of commands.
local name, ns = ...
local L, E = ns.L, ns.Engine
local S = {}
ns.Settings = S

ns.DEFAULTS = { profile = { tracker = true, toast = true, party = true, waypoint = true, navigation = "auto", targetIcon = "star", teleports = true, boats = true, show = { true, true, true }, where = "both", order = "short", theme = "classic", windows = {},
    minimap = true, minimapAngle = 210, loginWindow = false, goals = {}, hud = { scale = 100, background = 100, text = 100, icon = 100, locked = false, inside = "show" }, look = {} } }

-- Up to 0.26 the addon started with the Black theme and a tracker background of 80%, and the text opacity counted for the icons too.
-- The database does not save a value that is the default. So write those values into every old profile, once, before it opens.
function ns.KeepStart(saved)
    if type(saved.global) ~= "table" then saved.global = {} end
    if saved.global.start then return end
    saved.global.start = 1
    saved.profiles = saved.profiles or {}
    -- A profile without any change is not in the list, only the characters that use it are.
    for _, id in pairs(saved.profileKeys or {}) do saved.profiles[id] = saved.profiles[id] or {} end
    for _, old in pairs(saved.profiles) do
        if type(old.hud) ~= "table" then old.hud = {} end
        old.theme, old.oldStart = old.theme or "black", true
        old.hud.background, old.hud.icon = old.hud.background or 80, old.hud.text
        -- The old size of the settings window was saved on closing, also when the player never changed it.
        local w = type(old.windows) == "table" and old.windows.settings
        if type(w) == "table" and w.width and w.height and math.abs(w.width - 760) < 1 and math.abs(w.height - 520) < 1 then w.width, w.height = nil, nil end
    end
end

local function p() return ns.db.profile end

-- Every window follows the player's theme. The same choices as in the sibling addons.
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
    local old = { scale = changed(h.scale), opacity = changed(h.background), textOpacity = changed(h.text), iconOpacity = changed(h.icon) }
    S.themes.Migrate(next(old) and old or nil)
end
-- Adds the window colors to the options of a window. bare: the colors only, for the tracker, which has its own size and opacity.
function ns.Dress(options, bare)
    local themes = ns.Themes()
    if themes then options.style = themes.Style(bare and { look = false } or nil) else options.rgb, options.popupRgb = { 0, 0, 0 }, { 0, 0, 0 } end
    return options
end
-- Adds the title bar buttons that all addons share: close, and the gear when settings is given. A library without them would refuse the options.
function ns.Glyphs(options, settings)
    if not ns.LTTProvider(21, "NewTitleControls") then return options end
    if settings then options.controls = { settings = settings } else options.closeStyle = "glyph" end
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
    boats = { "boats", "bool", "route" }, navigation = { "navigation", "nav", "route" }, ["target-icon"] = { "targetIcon", "icon" }, theme = { "theme", "theme" },
    ["show.attunements"] = { 1, "bool", "route" }, ["show.dungeon-quests"] = { 2, "bool", "route" }, ["show.raid-quests"] = { 3, "bool", "route" },
    ["show.where"] = { "where", "where", "route" }, order = { "order", "order", "route" },
    ["tracker.scale"] = { "scale", "number", nil, 25, 250 }, ["tracker.background-opacity"] = { "background", "number", nil, 0, 100 },
    ["tracker.text-opacity"] = { "text", "number", nil, 0, 100 },
    ["tracker.icon-opacity"] = { "icon", "number", nil, 0, 100 }, ["tracker.locked"] = { "locked", "bool" }, ["tracker.in-dungeons"] = { "inside", "inside" },
}
local function home(key) return key:match("^tracker%.") and p().hud or key:match("^show%.") and key ~= "show.where" and p().show or p() end
local WHERE = { both = true, outside = true, inside = true }
local INSIDE = { show = true, minimize = true, hide = true }

function S.Get(key)
    local goal = key:match("^goal%.(%w+)$")
    if goal then for _, e in ipairs(ns.Instances) do if e.key == goal then return E.Enabled(e) end end; return end
    local k = S.KEYS[key]
    if k then return home(key)[k[1]] end
end
function S.Set(key, value)
    local goal = key:match("^goal%.(%w+)$")
    if goal and S.Get(key) == nil or not goal and not S.KEYS[key] then return false, L["Unknown setting. Type /aeg get."] end
    local k = goal and { nil, "bool" } or S.KEYS[key]
    if type(value) == "string" then
        local text = value:lower()
        if k[2] == "bool" then value = text == "on" or text == "true" or (text ~= "off" and text ~= "false" and value) end
        if k[2] == "number" then value = tonumber(text) end
        if k[2] == "icon" then
            value = nil
            for _, c in ipairs(ns.Target.ICONS) do if c[1] == text then value = text end end
        end
        if k[2] == "nav" then value = ns.Nav.FindProvider(text) end
        if k[2] == "theme" then
            value = nil
            for _, c in ipairs(ns.Themes() and ns.Themes().choices or {}) do if c.id == text then value = text end end
        end
        if k[2] == "where" then value = WHERE[text] and text end
        if k[2] == "order" then value = ns.Route.PRIORITIES[text] and text end
        if k[2] == "inside" then value = INSIDE[text] and text end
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
    if k[2] == "order" and not value then return false, L["Use short, complete, attunements, complete-attunements or attunements-complete."] end
    if k[2] == "inside" and not value then return false, L["Use show, minimize or hide."] end
    if k[2] == "icon" and not value then return false, L["Use none, star, circle, diamond, triangle, moon, square, cross or skull."] end
    if k[2] == "nav" and not value then return false, L["Use auto, tomtom, waypointui or native."] end
    if k[2] == "number" and not (type(value) == "number" and value >= k[4] and value <= k[5]) then
        return false, L["Use a number from %d to %d."]:format(k[4], k[5])
    end
    if key == "tracker.in-dungeons" then ns.UI.peek = nil end -- the new choice counts at once
    if key == "order" then ns.db.char.pin = nil end -- the order is for all goals, so none stays first
    if goal then E.SetEnabled(goal, value) else home(key)[k[1]] = value; apply(k[3], key) end
    if k[2] == "icon" then ns.Target.Update() end
    ns.Log("setting %s = %s", key, tostring(value))
    return true
end

-- Every key: the settings by name, then the goals in their own order.
function S.Keys()
    local keys = {}
    for key in pairs(S.KEYS) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, e in ipairs(ns.Instances) do keys[#keys + 1] = "goal." .. e.key end
    return keys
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

-- Move mode shows the tracker, also when it is off, with Done and Cancel on it.
local move, session
function S.Move()
    move = move or assert(ns.LTTProvider(1, "NewMove").NewMove(mover()))
    session = move.Begin() or session
end
function S.EndMove(keep)
    if session then move[keep and "Done" or "Cancel"](session) end
    session = nil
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
function S.Now() return { L["Persona: %s"]:format(personaNow()), goalsNow(), flightsNow() } end
function S.Status() return personaNow() .. goalsNow() .. flightsNow() .. ns.db.profile.order .. (ns.db.char.pin or "") .. tostring(p().tracker) end
-- A description that is asked for again each time the page draws.
local function live(text)
    return { create = function(parent)
        local item = { description = text() }
        local form = assert(ns.LTTProvider(17, "NewForm").NewForm(parent, { item }))
        return { frame = form.frame, Refresh = function(width) item.description = text(); return form.Refresh(width) end }
    end }
end

-- The names of LibThatThat's look settings, and the keys that hold them. Opacity and size are 0 to 1 there and percent here.
local LOOK = { scale = "tracker.scale", opacity = "tracker.background-opacity", textOpacity = "tracker.text-opacity", iconOpacity = "tracker.icon-opacity", locked = "tracker.locked" }
local MAP = { background = "tracker.background-opacity", text = "tracker.text-opacity", scale = "tracker.scale", locked = "tracker.locked" }
-- The rows of the CLI tab and of /aeg help. The common ones have the same words and order in all addons of the author.
S.COMMANDS = {
    { "/aeg", L["Open or close the route window."] }, { "/aeg next", L["Say the next stop in chat."] }, { "/aeg goals", L["Choose dungeons and raids."] },
    { "/aeg settings <page>", L["Open a settings page."] }, { "/aeg status", L["Show the current state."] },
    { "/aeg get <key>", L["Read one setting, or list them all."] }, { "/aeg set <key> <value>", L["Change a setting."] },
    { "/aeg demo", L["Show a sample route for 15 seconds."] }, { "/aeg debug <on/off>", L["Start or stop recording."] },
    { "/aeg log", L["Open the debug report."] }, { "/aeg log clear", L["Ask to clear the recording."] },
    { "/aeg testsettings <on/off>", L["Use default settings for a test."] }, { "/aeg help", L["List the commands."] },
    { "/aeg help goals", L["Turn goals on or off and see finished steps."] },
    { "/aeg help route", L["Limit the travel, and see items and measured times."] },
}
-- The other commands, by topic.
S.TOPICS = {
    goals = {
        { "/aeg on <goal>", L["Turn a goal on, such as /aeg on brd."] }, { "/aeg off <goal>", L["Turn a goal off, such as /aeg off brd."] },
        { "/aeg done", L["See every finished step."] },
    },
    route = {
        { "/aeg time <minutes>", L["Limit the travel time, such as /aeg time 120."] }, { "/aeg time 0", L["Remove the limit."] },
        { "/aeg shop", L["See the items and gold your route needs."] },
        { "/aeg gear", L["See the best gear before raids, and where to get it."] },
        { "/aeg times", L["See the dungeon and riding times of your own runs."] }, { "/aeg times clear", L["Ask to clear the measured times."] },
        { "/aeg pause", L["Pause the route: no next stop and no waypoint."] }, { "/aeg play", L["Plan the route from where you are, and go on."] },
        { "/aeg macro", L["Get a macro that targets who the current step is about."] },
        { "/aeg way <note>", L["Save where you stand, with a note, to describe a way."] }, { "/aeg way", L["Copy the saved points."] },
        { "/aeg way undo", L["Remove the last point."] }, { "/aeg way clear", L["Ask to remove all points."] },
        { "/aeg intro", L["Choose a persona and see how the addon works."] },
    },
}

-- Whether the library has the two tabs that all addons share.
local function joined()
    local notices = ns.UI.Notices()
    return ns.WindowLook() ~= nil and notices ~= nil and notices.SettingsTab ~= nil
end
local function look()
    return { create = function(parent, reflow)
        local a = assert(ns.LTTProvider(21, "NewLookSettings"))
        return assert(a.NewLookSettings(parent, reflow, { strings = L, scope = scope, fields = { "scale", "color", "opacity", "textOpacity", "iconOpacity", "locked" },
            get = function(k)
                if k == "color" then return p().hud.color end
                local v = S.Get(LOOK[k])
                return type(v) == "number" and v / 100 or v
            end,
            set = function(k, v)
                if k == "color" then p().hud.color = v; ns.UI.Refresh(); return true end
                return S.Set(LOOK[k], type(v) == "number" and math.floor(v * 100 + 0.5) or v)
            end,
            sample = function() ns.UI.Sample() end, move = S.Move,
            resetPosition = function() p().hud.position = nil; ns.UI.DrawTracker() end,
            defaults = function()
                for _, k in ipairs({ "scale", "background", "text", "icon" }) do p().hud[k] = ns.DEFAULTS.profile.hud[k] end
                p().hud.color = nil
                ns.UI.Refresh()
            end }))
    end }
end

local function appearance(l)
    local help = L["Choose colors, size and opacity, and set up the notices and the tracker."]
    -- Only for a library from before the shared tabs.
    local editor = { create = function(parent, reflow)
        local a = assert(ns.LTTProvider(17, "NewAppearanceEditor"))
        return assert(a.NewAppearanceEditor(parent, { scope = scope, reflow = reflow, move = mover(),
            get = function(k) return MAP[k] and S.Get(MAP[k]) end, set = function(k, v) if MAP[k] then return S.Set(MAP[k], v) end end,
            resetPosition = function() p().hud.position = nil; ns.UI.DrawTracker() end,
            fields = { color = false, icon = false, scale = { min = 25, max = 250 }, text = { min = 20, max = 100 } } }))
    end }
    if not joined() then
        return assert(l.NewFormPage({ id = "appearance", title = L["Appearance"], group = L["Display"], help = help, scope = scope, items = {
            { heading = L["Theme"] }, theme(), { heading = L["Tracker"] }, editor } }))
    end
    return assert(l.NewTabbedPage({ id = "appearance", title = L["Appearance"], group = L["Display"], help = help, tabs = {
        assert(ns.Themes().SettingsTab({ strings = L })),
        assert(ns.UI.Notices().SettingsTab({ strings = L })),
        assert(l.NewFormPage({ id = "tracker", title = L["Tracker"], scope = scope, items = { look() } })),
    } }))
end

local function pages(l)
    local provider = assert(ns.LTTProvider(16, "NewProfilesPage"))
    local out = {
        assert(l.NewFormPage({ id = "home", title = L["Home"], group = L["Setup"], help = L["Choose who you are at level 60, and what the addon shows you."], scope = scope, items = {
            { heading = L["Persona"] },
            live(personaNow),
            live(function() return ns.db.char.pin and ns.UI.First() and L["Now: %s"]:format(L["%s first"]:format(ns.Words.Goal(ns.UI.First().entry))) or L["What comes first: %s"]:format(ns.Words.Order()) end),
            { create = function(parent)
                return ns.UI.Personas(parent)
            end },
            { actions = { { title = L["Show the personas..."], run = function() ns.Intro.Open() end } } },
            { heading = L["Your route"] },
            check("tracker", L["Show the tracker"], L["Keeps the current step on screen."]),
            { kind = "choice", title = L["Tracker in dungeons and raids"], fieldKey = "tracker.in-dungeons", choices = { { id = "show", title = L["Show"] }, { id = "minimize", title = L["Minimize"] }, { id = "hide", title = L["Hide"] } },
                get = function() return S.Get("tracker.in-dungeons") end, set = function(v) return S.Set("tracker.in-dungeons", v) end },
            check("login-window", L["Open the route window at login"], L["Shows your numbered steps when you enter the game."]),
            check("minimap-button", L["Show the minimap button"], L["Click it to show or hide the tracker, right-click for settings."]),
            check("party", L["Share needs with my party"], L["Sends only which dungeons and raids you need."]),
            { heading = L["Notices"] },
            check("toast", L["Show notices on screen"], L["A short notice when the next stop changes, never in combat."]),
            { heading = L["Goals"] },
            live(goalsNow),
            { actions = { { title = L["Choose goals"], run = function() ns.UI.Open("goals") end } } },
        } })),
        assert(l.NewFormPage({ id = "navigation", title = L["Navigation"], group = L["Setup"], help = L["Choose who shows the way, and how you travel."], scope = scope, items = {
            { heading = L["Waypoint"] },
            check("waypoint", L["Point to the next place"], L["Your own map pin comes back when the route ends."]),
            { kind = "choice", title = L["Waypoint"], fieldKey = "navigation", choices = (function()
                local c = {}
                for i, n in ipairs(ns.Nav.PROVIDERS) do c[i] = { id = n[1], title = n[2] } end
                return c
            end)(), get = function() return p().navigation end, set = function(v) return S.Set("navigation", v) end },
            { heading = L["Find people and enemies"] },
            { kind = "choice", title = L["Icon the target macro sets"], fieldKey = "target-icon", choices = (function()
                local c = {}
                for i, n in ipairs(ns.Target.ICONS) do c[i] = { id = n[1], title = n[2] } end
                return c
            end)(), get = function() return p().targetIcon end, set = function(v) return S.Set("target-icon", v) end },
            { actions = { { title = L["Get the target macro"], run = function() ns.Target.Create() end } } },
            { heading = L["Ways to travel"] },
            live(flightsNow),
            check("teleports", L["Hearthstone and other teleports"], L["Used when ready, or when waiting is still faster."]),
            check("boats", L["Boats and zeppelins"], L["Times include an average wait."]),
        } })),
        appearance(l),
        assert(l.NewFormPage({ id = "advanced", title = L["Advanced"], help = L["Record a problem and copy a report about it."], scope = scope, items = {
            { heading = L["Recording"] },
            { kind = "check", title = L["Enable debug recording"], fieldKey = "debug", help = L["Turn on, repeat the problem, then copy the report."], get = function() return ns.Debug() end, set = function(v) ns.Debug(v) end },
            { heading = L["Debug report"] },
            { actions = { { title = L["Show debug report"], run = function() ns.Report() end } } },
            { heading = L["Clear"] },
            { actions = { { title = L["Clear recording"], run = function() ns.AskClear() end } } },
        } })),
        assert(provider.NewProfilesPage(ns.ProfileActions(ns.db))),
    }
    local about
    out[#out + 1] = assert(l.NewTabbedPage({ id = "about", title = L["About"], help = L["See the version, how to start, and every chat command."], tabs = {
        { id = "summary", title = L["About"], render = function(body, width)
            width = math.min(width, 600) -- a tab that draws itself gets the full width
            about = about or assert(l.NewAbout(body, width, ns.LibThatThatPins, { heading = L["Attune Endgame · Version %s"]:format(tostring(ns.Adapter.version(name))),
                purpose = L["Plans the best route through your level 60 attunements, dungeons and raids. Quest chains come from Attune by CixiDelmont. Quest places and item facts come from MetaForge, https://metaforge.app"],
                gettingStarted = L["Getting started"], guide = L["Open a flight master's map once, then follow the tracker. Type /aeg for the full route."],
                libraries = L["Libraries"], library = L["Library"], status = L["Status"], libraryHelp = L["Compare the included versions with the ones loaded for this session."],
                embedded = L["Embedded"], active = L["Active"], missing = L["Missing"], older = L["Older"], newer = L["Newer"], matching = L["Matching"] }))
            about.Refresh(width)
            return about.height
        end },
        assert(l.NewFormPage({ id = "cli", title = L["CLI"], items = {
            { heading = L["Commands"] },
            { description = L["Enter commands in chat. Replace text in angle brackets with your own value."] },
            { create = function(parent) return assert(l.NewCommandList(parent, S.COMMANDS)) end },
            { heading = L["Find the right command"] },
            { description = L["Use topic help for more options and examples."] },
        } })),
    } }))
    return out
end

local PAGES = { "home", "navigation", "appearance", "advanced", "profiles", "about" }
function ns.OpenSettings(page)
    if not ns.window then
        local l, why = ns.LTTProvider(17, "NewSettingsWindow", "NewFormPage", "NewTabbedPage", "NewAbout", "NewCommandList")
        if not l then ns.Say(L["The window cannot open: %s"]:format(tostring(why))); return end
        ns.window = assert(l.NewSettingsWindow(ns.Glyphs(ns.Dress { app = name, title = L["Attune Endgame"], addonTitle = L["Addon"], native = true, icon = "Interface/AddOns/AttuneEndgame/Media/icon.tga",
            formLayout = { headings = "rule", actions = "flow", maxWidth = 600 }, scope = function() return L["Profile: %s"]:format(ns.db:GetCurrentProfile()) end, pages = pages(l) })))
        local launch = ns.LTTProvider(17, "NewSettingsLauncher")
        if launch then S.launcher = launch.NewSettingsLauncher(ns.window, { app = name, title = L["Attune Endgame"], action = L["Open settings"], open = ns.OpenSettings }) end
    end
    page = page and page ~= "" and page:lower() or "home"
    if not ns.window.HasPage(page) then ns.Say(L["Unknown page. Pages: %s."]:format(table.concat(PAGES, ", "))); return end
    -- Only on opening: a window that changes size under the slider that sets it would run away from the mouse.
    if not ns.window.frame:IsShown() then ns.UI.Scale("settings", ns.window); ns.UI.Settle("settings", ns.window) end
    ns.window.Open(page)
    ns.UI.Look()
end
