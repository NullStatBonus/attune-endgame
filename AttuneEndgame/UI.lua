-- The tracker, the route window, the minimap button and the toast. LibThatThat draws; this file decides what to say.
local name, ns = ...
local L, A, E, W = ns.L, ns.Adapter, ns.Engine, ns.Words
local U = { tab = "route" }
ns.UI = U
local BLACK = { 0, 0, 0 }
local ICON = "Interface\\Icons\\INV_Misc_Map_01"

local function lib(minor, ...)
    local found, why = ns.LTTProvider(minor, ...)
    if not found then
        if not U.told then U.told = true; ns.Say(L["The window cannot open: %s"]:format(tostring(why))) end
        return
    end
    return found
end
local function profile() return ns.db.profile end
local function gold(text) return "|cffffd100" .. text .. "|r" end
local function amber(text) return "|cffffb347" .. text .. "|r" end
local function green(text) return "|cff7fd48b" .. text .. "|r" end
local function blue(text) return "|cff8fc4ee" .. text .. "|r" end
local function dim(text) return "|cff808080" .. text .. "|r" end
local function label(parent, font, r, g, b)
    local s = parent:CreateFontString(nil, "OVERLAY", font)
    s:SetJustifyH("LEFT"); s:SetWordWrap(true); s:SetTextColor(r, g, b)
    return s
end

function U.Route() return U.demo or E.route end

-- One sentence for a route that cannot be shown, or nil.
function U.Message()
    if U.demo then return end
    if E.problem then return L["Attune's data could not be read."], L["Update Attune and Attune Endgame, then type /reload. Your completed steps are safe."] end
    if E.failed and not E.route then return L["The route could not be planned."], L["Type /aeg log and send the report."] end
    if not E.route then return L["Finding the best route..."] end
    if #E.route.stops > 0 then return end
    if E.Filtered() and E.route.hidden > 0 then return L["No stops match your filters."], L["Choose more on the Route tab, or press Show all."] end
    if E.route.stranded then return L["The rest is across the sea."], L["Turn on Boats and zeppelins under Settings, Navigation."] end
    if #E.Aside() > 0 then return L["No stops left."], L["Bring back the stops you set aside in the route window."] end
    if #E.route.blocked > 0 then return L["Everything left is waiting on something."], L["See Goals in the route window."] end
    return L["Every enabled chain is finished."], L["Turn on an optional chain under Goals to keep going."]
end

function U.FlightNote()
    if not U.demo and E.failed then return L["The last update failed. This route may be old. Type /aeg log and send the report."] end
    if not U.demo and not ns.db.char.flights and (A.level() or 0) < ns.Travel.MAX then return L["Flight points unknown. Open any flight master's map once. Riding times are shown until then."] end
end

-- What the tracker adds below the step: a full quest log first, then missing flight points, then active filters.
function U.TrackerNote()
    if not U.demo and E.route and W.Full(E.route) then return amber(W.Full(E.route)) end
    return U.FlightNote() or not U.demo and E.Filtered() and dim(L["Your filters hide some steps."]) or nil
end

-- One bar for a goal's quests: gold is handed in, blue is in the quest log, dark is still to collect.
local function newBar(parent)
    local f, parts = CreateFrame("Frame", nil, parent), {}
    f:SetHeight(6)
    for i, c in ipairs({ { 0.15, 0.14, 0.11 }, { 0.85, 0.65, 0.18 }, { 0.25, 0.56, 0.82 } }) do
        parts[i] = f:CreateTexture(nil, "ARTWORK", nil, i)
        parts[i]:SetColorTexture(c[1], c[2], c[3], 1)
    end
    parts[1]:SetAllPoints()
    f.done, f.log = parts[2], parts[3]
    function f.Paint(width, p)
        f:SetWidth(width)
        local all, x = math.max(1, p.all), 0
        for _, part in ipairs({ { f.done, p.done }, { f.log, p.log } }) do
            local w = width * part[2] / all
            part[1]:SetShown(w > 0)
            if w > 0 then part[1]:ClearAllPoints(); part[1]:SetPoint("TOPLEFT", x, 0); part[1]:SetSize(w, 6) end
            x = x + w
        end
    end
    return f
end
local TINT = { ready = green, open = blue, wait = amber, later = blue }
local function goalOf(key) for _, g in ipairs(E.active or {}) do if g.key == key then return g end end end
-- The goal the player put first, and how far it is.
function U.First()
    local goal = not U.demo and E.route and ns.db.char.pin and goalOf(ns.db.char.pin)
    if goal then return goal, W.Progress(goal, E.route) end
end
local function state(goal, p)
    local head, _, kind = W.Status(goal, E.route, p)
    return TINT[kind](head)
end

-- Tracker -------------------------------------------------------------------------------------------------

local function place()
    local h, t = U.hud, profile().hud
    local saved = t.position and lib(15, "FitPosition").FitPosition(h, UIParent, t.position)
    h:ClearAllPoints()
    if saved then h:SetPoint(saved.point, UIParent, saved.point, saved.x, saved.y) else h:SetPoint("RIGHT", UIParent, "RIGHT", -60, 120) end
end
local function keep()
    local at = lib(15, "CapturePosition").CapturePosition(U.hud, UIParent, "TOPLEFT")
    if at then profile().hud.position = at end
end

function U.Tracker()
    if U.hud then return U.hud end
    local l = lib(17, "NewPanel", "NewControl", "ApplySurface", "FitPosition", "CapturePosition")
    if not l then return end
    local dress = ns.Dress {}
    local h, surface = l.NewPanel(UIParent, dress.rgb, dress.style)
    U.hud, U.surface = h, surface
    h:SetWidth(300); h:SetFrameStrata("LOW"); h:SetClampedToScreen(true)
    h:SetMovable(true); h:EnableMouse(true); h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function() if not profile().hud.locked or U.moving then h:StartMoving(); U.dragged = true end end)
    h:SetScript("OnDragStop", function() h:StopMovingOrSizing(); if not U.moving then keep() end end)
    h:SetScript("OnMouseUp", function() if U.dragged then U.dragged = nil else U.Open("route") end end)
    h.name = label(h, "GameFontNormalSmall", 1, 0.82, 0); h.name:SetPoint("TOPLEFT", 10, -8); h.name:SetText(L["Attune Endgame"])
    h.first = label(h, "GameFontHighlightSmall", 1, 0.81, 0.48)
    h.bar = newBar(h)
    h.clear = assert(l.NewControl(h, { kind = "button", title = "x", tip = L["Back to the best route"], width = 24, minWidth = 24, emphasis = "quiet", run = function() U.Choose(nil) end }))
    h.ready = label(h, "GameFontHighlightSmall", 1, 1, 1)
    h.title = label(h, "GameFontNormal", 1, 0.82, 0)
    h.where = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.whom = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.now = label(h, "GameFontHighlightLarge", 1, 1, 1)
    h.after = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.note = label(h, "GameFontHighlightSmall", 1, 0.7, 0.28)
    h.gear = assert(l.NewControl(h, { kind = "icon", icon = "Interface\\Buttons\\UI-OptionsButton", width = 24, tip = L["Settings"], run = function() ns.OpenSettings("home") end }))
    h.gear.frame:SetPoint("TOPRIGHT", -4, -4); h.gear.Refresh(24)
    h.list = assert(l.NewControl(h, { kind = "icon", icon = ICON, width = 24, tip = L["Open the full route"], run = function() U.Open("route") end }))
    h.list.frame:SetPoint("TOPRIGHT", -30, -4); h.list.Refresh(24)
    h.more = assert(l.NewControl(h, { kind = "button", title = L["Add 1 hour"], width = 110, run = function() E.Budget((E.budget or 0) / 60 + 60) end }))
    return h
end

-- Windows come back where the player left them, with their size. Saved when moved, closed, and at logout or /reload.
local function views() return { route = U.window, settings = ns.window } end
local function store(id, view)
    local l = ns.LTTProvider(15, "CapturePosition")
    local at = l and l.CapturePosition(view.frame, UIParent, "TOPLEFT")
    if at and profile().windows then at.width, at.height = view.frame:GetSize(); profile().windows[id] = at end
end
function U.Settle(id, view)
    if not U.kept then U.kept = {} end
    if not U.kept[id] then
        U.kept[id] = true
        view.frame:HookScript("OnHide", function() store(id, view) end)
        view.frame:HookScript("OnDragStop", function() store(id, view) end)
    end
    local saved, l = profile().windows[id], ns.LTTProvider(15, "FitPosition")
    if not saved or not l then return end
    if saved.width and saved.height then view.frame:SetSize(saved.width, saved.height) end
    local at = l.FitPosition(view.frame, UIParent, { point = saved.point, x = saved.x, y = saved.y })
    if at then view.frame:ClearAllPoints(); view.frame:SetPoint(at.point, UIParent, at.point, at.x, at.y) end
end
function U.SettleAll() for id, view in pairs(views()) do U.Settle(id, view); if view.frame:IsShown() then view.Refresh() end end end
function U.StoreAll() for id, view in pairs(views()) do if view.frame:IsShown() then store(id, view) end end end
-- A new size keeps the top left corner in its place.
function U.Scale(id, view)
    local scale = profile().hud.scale / 100
    if math.abs(view.frame:GetScale() - scale) < 0.001 then return end
    if view.frame:IsShown() then store(id, view) end
    view.frame:SetScale(scale)
    U.Settle(id, view)
end

-- The appearance settings, for every window: background and text opacity, size and the theme's colors.
function U.Look()
    local t, l = profile().hud, ns.LTTProvider(17, "ApplySurface")
    if not l then return end
    if U.hud then
        local style = ns.Dress({}).style or {}
        local function paint(s, color, r, g, b) if type(color) == "table" then s:SetTextColor(color[1], color[2], color[3]) else s:SetTextColor(r, g, b) end end
        for _, s in ipairs({ U.hud.name, U.hud.title }) do paint(s, style.heading, 1, 0.82, 0) end
        for _, s in ipairs({ U.hud.where, U.hud.whom, U.hud.after }) do paint(s, style.muted, 0.67, 0.67, 0.67) end
        paint(U.hud.now, style.text, 1, 1, 1); paint(U.hud.note, style.warning, 1, 0.7, 0.28)
        U.hud:SetScale(t.scale / 100)
        l.ApplySurface(U.surface, t.background / 100, 1, 1)
    end
    if U.window then
        U.Scale("route", U.window)
        l.ApplySurface(U.window.surface, t.background / 100, t.text / 100, 1)
        U.window.body:SetAlpha(t.text / 100)
    end
    if ns.window then l.ApplySurface(ns.window.surface, t.background / 100, t.text / 100, 1) end
    if U.menu then U.menu.SetOpacity(math.max(0.8, t.background / 100), 1, 1, 1) end
end

-- While the first route is worked out, LibThatThat's loading cover says so. After a while the text takes over,
-- so that a plan that cannot start (combat, no position) never locks the window.
U.PATIENCE = 15
function U.Waiting()
    return not U.demo and not E.route and not E.problem and not E.failed and U.began ~= nil and GetTime() - U.began < U.PATIENCE
end
function U.Cover(id, parent, on)
    U.covers = U.covers or {}
    local cover = U.covers[id]
    if on and not cover then
        local l = ns.LTTProvider(20, "NewLoading")
        cover = l and l.NewLoading(parent, ns.Dress { text = L["Finding the best route..."] })
        U.covers[id] = cover
    end
    if cover then if on then cover.Open() else cover.Close() end end
    return on and cover ~= nil
end

function U.DrawTracker()
    if not U.ready then return end
    if not profile().tracker and not U.moving then if U.hud then U.hud:Hide() end; return end
    local h = U.Tracker()
    if not h then return end
    local t, route = profile().hud, U.Route()
    local title, where, now, after = U.Message()
    local late, whom, ready
    if title then
        now, where = where, nil
    else
        local stop, next
        for _, s in ipairs(route.stops) do
            if not s.beyond then if not stop then stop = s elseif not next then next = s end end
        end
        if stop then
            local lines = W.Lines(stop, true)
            title = L["%d. %s"]:format(stop.number, W.Title(stop))
            where = L["%s · about %s away"]:format(W.Where(stop), W.Time(stop.travel))
            whom = W.For(stop)
            if not U.demo then
                local text, yes = W.Ready(route, stop)
                ready = text and (yes and green(text) or amber(text))
            end
            if stop.place.instance then where = L["%s · %s run"]:format(where, W.Time(stop.work)) end
            now = lines[1]
            after = L["Step 1 of %d"]:format(#lines)
            if next then after = L["%s · Then: %s"]:format(after, W.Title(next)) end
        else
            late, stop = true, route.stops[1]
            title, where = L["No more stops fit tonight."], L["Next would be: %s, %s."]:format(W.Title(stop), W.Time(stop.travel + stop.work))
        end
    end
    local waiting = U.Waiting() and ns.LTTProvider(20, "NewLoading") ~= nil
    if waiting then title, now = nil, nil end -- the cover says it
    local y = -28
    local goal, p = U.First()
    if waiting then goal = nil end
    h.first:SetShown(goal ~= nil); h.bar:SetShown(goal ~= nil); h.clear.frame:SetShown(goal ~= nil)
    if goal then
        h.first:ClearAllPoints(); h.first:SetPoint("TOPLEFT", 10, y); h.first:SetWidth(252)
        h.first:SetText(L["First: %s"]:format(W.Goal(goal.entry)) .. (p.stops > 0 and " · " .. W.Left(p) or "") .. "\n" .. L["%d done · %d in your log · %d in all"]:format(p.done, p.log, p.all) .. " · " .. state(goal, p))
        h.clear.Refresh(24); h.clear.frame:ClearAllPoints(); h.clear.frame:SetPoint("TOPRIGHT", -4, y + 4)
        y = y - h.first:GetStringHeight() - 4
        h.bar:ClearAllPoints(); h.bar:SetPoint("TOPLEFT", 10, y); h.bar.Paint(280, p)
        y = y - 14
    end
    for _, pair in ipairs({ { h.title, title }, { h.where, where }, { h.ready, ready }, { h.whom, whom }, { h.now, now }, { h.after, after }, { h.note, U.TrackerNote() } }) do
        local s, text = pair[1], pair[2]
        s:SetShown(text ~= nil)
        if text then
            s:ClearAllPoints(); s:SetPoint("TOPLEFT", 10, y); s:SetWidth(280); s:SetText(text)
            y = y - s:GetStringHeight() - 5
        end
    end
    h.more.frame:SetShown(late == true)
    if late then h.more.frame:ClearAllPoints(); h.more.frame:SetPoint("TOPLEFT", 10, y); y = y - 32 end
    h:SetHeight(waiting and 110 or -y + 5)
    U.Look()
    for _, s in ipairs({ h.name, h.first, h.bar, h.ready, h.title, h.where, h.whom, h.now, h.after, h.note }) do s:SetAlpha(t.text / 100) end
    if not U.dragged then place() end
    h:Show()
    U.Cover("tracker", h, waiting)
end

-- Route window --------------------------------------------------------------------------------------------

-- The stop that is open in the Route tab. The buttons below act on this one. A new plan can move or drop it.
-- U.open: nil = the first stop, false = none, else the stop's name below.
local function nameOf(route, i)
    local n = 1
    for j = 1, i - 1 do if route.stops[j].key == route.stops[i].key then n = n + 1 end end
    return route.stops[i].key .. "#" .. n
end
local function opened()
    local route = U.Route()
    if U.Message() or not route or U.open == false then return end
    for i, stop in ipairs(route.stops) do if nameOf(route, i) == U.open then return stop, i end end
    return route.stops[1], 1
end

local function routeRows()
    local rows, route = {}, U.Route()
    local late
    local _, open = opened()
    for _, s in ipairs(U.demo and {} or E.Aside()) do
        if s.key == U.snoozed then rows[1] = { id = "back:" .. s.key, title = L["Snoozed: %s"]:format(s.name), trailing = gold(L["Undo"]) } end
    end
    for i, stop in ipairs(not U.Message() and route.stops or {}) do
        local paint = stop.beyond and dim or i == 1 and gold or tostring
        if stop.beyond and not late then late = true; rows[#rows + 1] = { id = "late", title = L["Does not fit tonight"], separator = true } end
        local where, ready, yes = W.Where(stop), nil, nil
        if not U.demo then ready, yes = W.Ready(route, stop) end
        if ready then where = yes and green(ready) or amber(ready) end
        rows[#rows + 1] = { id = "s" .. i, title = paint(L["%d. %s"]:format(i, W.Title(stop))), detail = W.For(stop) and L["%s · %s"]:format(where, W.For(stop)) or where,
            trailing = (i == 1 and L["%s away"] or L["then %s travel"]):format(W.Time(stop.travel)),
            expand = { title = L["Show the steps"], expanded = open == i } }
        if open == i then
            local lines, for_ = W.Lines(stop)
            for j, line in ipairs(lines) do rows[#rows + 1] = { id = ("s%d.%d"):format(i, j), title = ("%d.%d  %s"):format(i, j, line), detail = for_[j], indent = 22 } end
        end
    end
    -- Why something is missing: attunements the filter cuts off, then everything that waits on a level or a reputation.
    local head
    local function waits(id, title, detail)
        if not head then head = true; rows[#rows + 1] = { id = "waits", title = L["Waiting on"], separator = true } end
        rows[#rows + 1] = { id = id, title = dim(title), detail = detail }
    end
    if not U.demo and route and not E.problem then
        for _, e in ipairs(ns.Instances) do
            if route.held and route.held[e.key] then
                waits("held:" .. e.key, L["%s attunement needs steps your filter hides"]:format(W.Goal(e)), L["Set Where to Both to plan them."])
            end
        end
        local told = {}
        for class = 1, 3 do
            for _, b in ipairs(route.blocked) do
                if b.goal.class == class and not b.skipped and not told[b.step.same] then
                    told[b.step.same] = true
                    waits("gate:" .. b.goal.key .. b.step.id, W.Gate(b.step, b.goal), W.Goal(b.goal.entry))
                end
            end
        end
    end
    local slept
    for _, s in ipairs(U.demo and {} or E.Aside()) do
        if s.key ~= U.snoozed then
            if not slept then slept = true; rows[#rows + 1] = { id = "aside", title = L["Snoozed"], separator = true } end
            local today = date("%j", s.till) == date("%j")
            rows[#rows + 1] = { id = "back:" .. s.key, title = s.name, trailing = L["Bring back"],
                detail = (today and L["Back at %s"] or L["Back tomorrow at %s"]):format(date("%H:%M", s.till)) }
        end
    end
    return rows
end

-- The dungeon stop of the checklist, by its name: the route can visit a dungeon twice.
local function checked()
    local first
    for i, s in ipairs(E.route.stops) do
        if s.place.instance then
            if nameOf(E.route, i) == U.sheet then return s, U.sheet end
            first = first or i
        end
    end
    if first then return E.route.stops[first], nameOf(E.route, first) end
end

local function sheetRows()
    local rows, route = {}, U.Route()
    if U.Message() or U.demo then return rows end
    local chosen, called = checked()
    if not chosen then return rows end
    U.sheet = called
    local seen = {}
    for i, s in ipairs(route.stops) do
        if s.place.instance and s ~= chosen and not seen[s.key] then
            seen[s.key] = true
            rows[#rows + 1] = { id = "run:" .. nameOf(route, i), title = L["Show %s instead"]:format(s.place.name), trailing = L["stop %d"]:format(s.number) }
        end
    end
    local sheet = W.Sheet(route, chosen)
    local function head(id, text) rows[#rows + 1] = { id = id, title = text, separator = true } end
    head("h1", L["%s · stop %d · about %s"]:format(chosen.place.name, chosen.number, W.Time(chosen.work)))
    if sheet.missed > 0 then rows[#rows + 1] = { id = "missed", title = amber(L["%d quests would be missed on this route."]:format(sheet.missed)) } end
    local function need(id, list, title)
        if #list > 0 then head(id, title) end
        for i, n in ipairs(list) do
            rows[#rows + 1] = { id = id .. i, title = W.Step(n.step), detail = n.step.place and W.Place(n.step) or n.step.where,
                trailing = W.Have(n) and L["Done"] or n.stop and L["stop %d"]:format(n.stop) or amber(L["Not on the route"]) }
        end
    end
    need("c", sheet.collect, L["Collect first"])
    need("b", sheet.bring, L["Bring"])
    head("h2", L["In this run"])
    for i, s in ipairs(sheet.run) do rows[#rows + 1] = { id = "r" .. i, title = W.Step(s) } end
    local want, heard, others = ns.Party.Count(chosen.place.instance.key)
    if others > 0 and profile().party then
        head("h3", L["Your party"])
        rows[#rows + 1] = { id = "party", title = L["%d of %d members also need this place"]:format(want, others),
            detail = heard < others and L["%d members do not share their needs"]:format(others - heard) or nil }
    end
    return rows
end

local function doneRows()
    local rows, total, counted = {}, 0, {}
    if E.problem or not E.goals then return rows, total end
    for _, goal in ipairs(E.goals) do
        local all, list, seen = 0, {}, {}
        for _, s in ipairs(goal.order) do
            if s.type ~= "Spacer" and s.type ~= "End" and s.type ~= "Level" and not seen[s.same] then
                seen[s.same] = true; all = all + 1
                if E.done[s.id] then
                    list[#list + 1] = s
                    if not counted[s.same] then counted[s.same] = true; total = total + 1 end
                end
            end
        end
        if #list > 0 then
            rows[#rows + 1] = { id = goal.key, title = L["%s · %d of %d"]:format(W.Goal(goal.entry), #list, all), separator = true }
            for _, s in ipairs(list) do rows[#rows + 1] = { id = goal.key .. s.id, title = W.Step(s), detail = s.place and W.Place(s) or s.where, trailing = L["Done"] } end
        end
    end
    return rows, total
end

local KINDS = { { "dungeon", L["Dungeons"] }, { "raid", L["Raids"] }, { "key", L["Keys"] }, { "extra", L["Optional, off by default"] } }
local function goalItems()
    local items = {}
    for _, kind in ipairs(KINDS) do
        items[#items + 1] = { heading = kind[2], rule = true }
        for _, e in ipairs(ns.Instances) do
            if e.kind == kind[1] then
                local help = L["Level %s"]:format(e.levels)
                if e.open == false then help = L["Not open yet. Joins your route when it opens."]
                elseif not e.attune and not e.classSets then help = L["Open. Attune lists no quests for it."] end
                items[#items + 1] = { kind = "check", title = W.Goal(e), help = help, fieldKey = "goal." .. e.key, scope = function() return ns.db:GetCurrentProfile() end,
                    get = function() return E.Enabled(e) end, set = function(on) E.SetEnabled(e.key, on) end }
            end
        end
    end
    return items
end
local function gateText()
    local out, seen = {}, {}
    for _, b in ipairs(E.route and E.route.blocked or {}) do
        local s = b.step
        if not b.skipped and not seen[s.same] then
            seen[s.same] = true
            out[#out + 1] = W.Goal(b.goal.entry) .. ": " .. W.Gate(s, b.goal)
        end
    end
    return #out > 0 and L["Waiting on"] .. "\n" .. table.concat(out, "\n") or ""
end

local EMPTY = { sheet = L["No dungeon on your route."], done = L["Nothing finished yet."], route = L["No stops left."] }
local SOURCE = { route = routeRows, sheet = sheetRows, done = doneRows }

local function pick(id)
    id = tostring(id)
    if id:match("^back:") then U.snoozed = nil; E.Wake(id:sub(6)); return end
    if id:match("^run:") then U.sheet = id:sub(5); U.Refresh(); return end
    local i, route = tonumber(id:match("^s(%d+)$")), U.Route()
    if U.tab ~= "route" or not i or not route or not route.stops[i] then return end
    local _, open = opened()
    U.open = open ~= i and nameOf(route, i)
    U.window.Refresh()
end

U.Pick = pick

-- The table to choose which goal comes first ---------------------------------------------------------------

function U.Choose(key)
    U.open, U.picking = nil, nil
    E.Pin(key)
    U.Refresh()
end

local KIND = { key = L["Key"], dungeon = L["Dungeon"], raid = L["Attunement"], extra = L["Optional"] }
local COLUMNS = { { id = "goal", title = L["Goal"], weight = 3, sortable = true }, { id = "quests", title = L["Quests"], weight = 3.6, sortable = true },
    { id = "left", title = L["Time left"], weight = 1.8, sortable = true }, { id = "status", title = L["Status"], weight = 2.9, sortable = true } }
function U.GoalRows()
    local rows, route = {}, E.route
    local function add(goal, dead)
        local e = goal.entry
        if #goal.order == 0 or ns.Chains.Complete(goal, E.done) or U.kind ~= "all" and U.kind ~= e.kind then return end
        local p = W.Progress(goal, route)
        local head, more, kind
        if dead then head, kind = dead, "wait" else head, more, kind = W.Status(goal, route, p) end
        local count = L["%d done · %d in log · %d in all"]:format(p.done, p.log, p.all)
        local time, stops = W.Left(p)
        local off = dead or p.stops == 0 and kind == "wait"
        rows[#rows + 1] = { id = goal.key, p = p, name = W.Goal(e), what = KIND[e.kind], count = count, head = TINT[kind](head), more = more,
            time = time, stops = stops, off = off and true or false,
            by = { goal = W.Goal(e), quests = p.all > 0 and (p.done + p.log) / p.all or 0, left = p.secs + (p.cut and 1e6 or 0), status = (kind == "ready" and 0 or kind == "open" and 1 or kind == "later" and 2 or 3) * 1000 + p.collect },
            tip = W.Goal(e) .. "\n" .. count .. "\n" .. head .. (more and ": " .. more or ""), disabledReason = off and (more or head) or nil }
    end
    for _, goal in ipairs(E.goals or {}) do
        if E.Enabled(goal.entry) then
            add(goal, goal.entry.open == false and L["Not open yet"] or ns.db.profile.show[goal.class] == false and L["Hidden by your filters"] or nil)
        end
    end
    local id, down = U.sort[1], U.sort[2] == "desc"
    table.sort(rows, function(a, b)
        -- Goals that cannot be chosen come last either way, and those without a stop just before them.
        if a.off ~= b.off then return b.off end
        if (a.p.stops == 0) ~= (b.p.stops == 0) then return b.p.stops == 0 end
        local x, y = a.by[id], b.by[id]
        if x == y then return a.name < b.name end
        if down then return x > y end
        return x < y
    end)
    return rows
end
U.kind, U.sort = "all", { "left", "asc" }

-- Each cell has two lines, so the row draws them itself.
local function bind(b, row, width)
    if not b.aeg then
        b.aeg = { bar = newBar(b) }
        for i = 1, 7 do b.aeg[i] = label(b, "GameFontHighlightSmall", i % 2 == 1 and 1 or 0.62, i % 2 == 1 and 1 or 0.62, i % 2 == 1 and 1 or 0.62); b.aeg[i]:SetMaxLines(1) end
    end
    local x, total, cells = 0, 0, b.aeg
    for _, c in ipairs(COLUMNS) do total = total + c.weight end
    local text = { row.name, row.what, row.count, nil, row.time, row.stops, row.head }
    local function put(s, at, y, w, value) s:ClearAllPoints(); s:SetPoint("TOPLEFT", at + 5, y); s:SetWidth(w - 10); s:SetText(value or "") end
    for i, c in ipairs(COLUMNS) do
        local w = width * c.weight / total
        if i == 2 then
            put(cells[3], x, -5, w, text[3])
            cells.bar:ClearAllPoints(); cells.bar:SetPoint("TOPLEFT", x + 5, -23); cells.bar.Paint(w - 16, row.p)
        elseif i == 4 then put(cells[7], x, -5, w, row.head); put(cells[4], x, -20, w, row.more)
        else put(cells[i * 2 - 1], x, -5, w, text[i * 2 - 1]); put(cells[i * 2], x, -20, w, text[i * 2]) end
        x = x + w
    end
end

-- room: the height for the table, or false to hide it.
function U.Goals(body, width, y, room)
    if not U.goalTable then
        if not room then return end
        local l = lib(15, "NewDataTable", "NewControl")
        U.back = assert(l.NewControl(body, { kind = "button", title = L["Back"], width = 76, minWidth = 60, run = function() U.picking = nil; U.window.Refresh() end }))
        U.best = assert(l.NewControl(body, { kind = "button", title = L["Best route"], width = 110, selected = function() return ns.db.char.pin == nil end, run = function() U.Choose(nil) end }))
        U.kindBar = assert(l.NewControl(body, { kind = "segments", choices = { { id = "all", title = L["All"] }, { id = "raid", title = L["Attunements"] }, { id = "key", title = L["Keys"] }, { id = "dungeon", title = L["Dungeons"] }, { id = "extra", title = L["Optional"] } },
            get = function() return U.kind end, set = function(id) U.kind = id; U.window.Refresh() end }))
        U.ask = label(body, "GameFontNormal", 1, 0.82, 0); U.ask:SetText(L["Which goal first?"])
        U.goalTable = assert(l.NewDataTable(body, { columns = COLUMNS, rowHeight = 38, rowSeparator = true, empty = L["No goals of this kind."], bind = bind,
            select = function(id) U.Choose(id) end, selected = function() return ns.db.char.pin end,
            sorted = function() return U.sort[1], U.sort[2] end, sort = function(id, dir) U.sort = { id, dir }; U.window.Refresh() end }))
    end
    for _, c in ipairs({ U.back, U.best, U.kindBar, U.goalTable }) do c.frame:SetShown(room and true or false) end
    U.ask:SetShown(room and true or false)
    if not room then return end
    U.back.Refresh(76); U.back.frame:ClearAllPoints(); U.back.frame:SetPoint("TOPLEFT", 0, -y)
    U.ask:ClearAllPoints(); U.ask:SetPoint("TOPLEFT", 88, -y - 7)
    U.best.Refresh(110); U.best.frame:ClearAllPoints(); U.best.frame:SetPoint("TOPRIGHT", 0, -y)
    U.kindBar.Refresh(math.min(width, 540)); U.kindBar.frame:ClearAllPoints(); U.kindBar.frame:SetPoint("TOPLEFT", 0, -y - 34)
    U.goalTable.frame:ClearAllPoints(); U.goalTable.frame:SetPoint("TOPLEFT", 0, -y - 70)
    assert(U.goalTable.Render(U.GoalRows(), width, math.max(124, room - 70)))
end

local function render(body, width, _, height)
    local l = lib(17, "NewControl", "NewTracker", "NewForm")
    if not U.tabs then
        U.tabs = assert(l.NewControl(body, { kind = "tabs", tabStyle = "underline", choices = { { id = "route", title = L["Route"] }, { id = "sheet", title = L["Dungeon checklist"] },
            { id = "goals", title = L["Goals"] }, { id = "done", title = L["Completed"] } }, get = function() return U.tab end, set = function(id)
                -- The checklist opens at the dungeon stop that is open on the Route tab, or at the next one.
                local stop, i = opened()
                if id == "sheet" and U.tab == "route" then U.sheet = stop and stop.place.instance and not U.demo and nameOf(E.route, i) or nil end
                U.tab, U.picking = id, nil; U.window.Refresh()
            end }))
        U.tabs.frame:SetPoint("TOPLEFT")
        U.pick = assert(l.NewControl(body, { kind = "button", title = L["Goal first: %s"]:format(L["Best route"]), width = 300, indicator = true, align = "left", tip = L["Choose the goal your route serves first."],
            disabled = function() if U.demo or U.Message() then return L["There is no route yet."] end end, run = function() U.picking = true; U.window.Refresh() end }))
        U.clear = assert(l.NewControl(body, { kind = "button", title = L["Clear"], width = 76, minWidth = 60, run = function() U.Choose(nil) end }))
        U.about, U.bar = label(body, "GameFontHighlightSmall", 0.9, 0.9, 0.9), newBar(body)
        U.time = assert(l.NewControl(body, { kind = "dropdown", width = 170, choices = { { id = "0", title = L["No time limit"] }, { id = "60", title = L["1 hour"] },
            { id = "120", title = L["2 hours"] }, { id = "180", title = L["3 hours"] } },
            get = function() return tostring((E.budget or 0) / 60) end,
            format = function() return E.budget and W.Time(E.budget) or L["No time limit"] end, set = function(id) E.Budget(id ~= "0" and tonumber(id) or nil) end }))
        -- The filters: what kind of quests, and where they are done.
        U.kinds = {}
        for i, kind in ipairs({ { "show.attunements", L["Attunements"] }, { "show.dungeon-quests", L["Dungeon quests"] }, { "show.raid-quests", L["Raid quests"] } }) do
            U.kinds[i] = assert(l.NewControl(body, { kind = "toggle", title = kind[2], get = function() return ns.Settings.Get(kind[1]) end,
                set = function(on) U.open = nil; ns.Settings.Set(kind[1], on) end }))
        end
        U.where = assert(l.NewControl(body, { kind = "dropdown", width = 150, choices = { { id = "both", title = L["Where: Both"], tip = L["Quests inside and outside dungeons and raids."] },
            { id = "outside", title = L["Where: Outside only"], tip = L["Only quests you can finish without entering a dungeon or raid."] },
            { id = "inside", title = L["Where: Inside only"], tip = L["Dungeon and raid runs, and every step they need."] } },
            get = function() return profile().where end, set = function(id) U.open = nil; ns.Settings.Set("show.where", id) end }))
        U.all = assert(l.NewControl(body, { kind = "button", title = L["Show all"], width = 80, minWidth = 70, emphasis = "quiet", run = function() E.ShowAll() end }))
        U.sum = label(body, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
        U.gates = label(body, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
        U.lists = {}
        for id, rows in pairs(SOURCE) do
            U.lists[id] = assert(l.NewTracker(body, { items = rows, search = id == "done", rowHeight = 34, empty = EMPTY[id], select = pick,
                selected = function() local _, i = opened(); return id == "route" and i and "s" .. i or nil end,
                expand = id == "route" and pick or nil, expandIcon = "chevron" }))
        end
        U.goals = assert(l.NewForm(body, goalItems(), function() U.window.Refresh() end, { headings = "rule" }))
    end
    local y = 0
    U.tabs.Refresh(width)
    y = y + U.tabs.frame:GetHeight() + 8
    local picking = U.tab == "route" and U.picking and not U.demo and not U.Message()
    for id, list in pairs(U.lists) do list.frame:SetShown(id == U.tab and not picking) end
    U.goals.frame:SetShown(U.tab == "goals"); U.gates:SetShown(U.tab == "goals")
    U.time.frame:SetShown(U.tab == "route" and not picking); U.pick.frame:SetShown(U.tab == "route" and not picking)
    U.about:Hide(); U.bar:Hide(); U.clear.frame:Hide()
    local bar = U.tab == "route" and not U.demo and not picking
    for _, k in ipairs(U.kinds) do k.frame:SetShown(bar) end
    U.where.frame:SetShown(bar); U.all.frame:SetShown(bar and E.Filtered())
    U.Goals(body, width, y, picking and math.max(160, (height or 420) - y - 4))
    if picking then U.sum:Hide(); return math.max(y + 160, height or 420) end
    if bar then
        local x = 0
        for i, k in ipairs(U.kinds) do
            local w = math.floor((width - 146 - 12) * (i == 2 and 0.36 or 0.32))
            k.frame:ClearAllPoints(); k.frame:SetPoint("TOPLEFT", x, -y); k.Refresh(w); x = x + w + 4
        end
        U.where.frame:ClearAllPoints(); U.where.frame:SetPoint("TOPLEFT", x, -y); U.where.Refresh(146); x = x + 150
        U.edge = x - 4
        y = y + 34
    end
    -- The goal bar: for the goal the player put first, and on the checklist for the dungeon itself.
    local function about(p, text, clear)
        U.about:Show(); U.bar:Show(); U.clear.frame:SetShown(clear)
        U.about:ClearAllPoints(); U.about:SetPoint("TOPLEFT", 0, -y - 4); U.about:SetWidth(width - (clear and 90 or 0)); U.about:SetText(text)
        if clear then U.clear.Refresh(76); U.clear.frame:ClearAllPoints(); U.clear.frame:SetPoint("TOPRIGHT", 0, -y) end
        y = y + math.max(clear and 30 or 0, U.about:GetStringHeight() + 10)
        U.bar:ClearAllPoints(); U.bar:SetPoint("TOPLEFT", 0, -y); U.bar.Paint(width, p)
        y = y + 14
    end
    if U.tab == "route" then
        local goal, p = U.First()
        U.pick.SetText(L["Goal first: %s"]:format(goal and W.Goal(goal.entry) or L["Best route"]))
        U.pick.Refresh(math.min(320, width - 180)); U.pick.frame:ClearAllPoints(); U.pick.frame:SetPoint("TOPLEFT", 0, -y)
        U.time.Refresh(170); U.time.frame:ClearAllPoints(); U.time.frame:SetPoint("TOPRIGHT", 0, -y)
        y = y + 34
        if goal then
            about(p, gold(L["%s first"]:format(W.Goal(goal.entry))) .. " · " .. L["%d done · %d in your log · %d in all"]:format(p.done, p.log, p.all)
                .. " · " .. state(goal, p) .. (p.stops > 0 and " · " .. W.Left(p) or ""), true)
        end
        if bar then U.all.frame:ClearAllPoints(); U.all.frame:SetPoint("TOPRIGHT", 0, -y); U.all.Refresh(76) end
    elseif U.tab == "sheet" and not U.demo and not U.Message() then
        local run = checked()
        if run then
            -- Everything this run needs, also for other goals.
            local sheet, text, yes, got = W.Sheet(E.route, run), W.Ready(E.route, run)
            text = yes and green(text) or amber(text)
            if #sheet.collect > 0 then text = text .. " · " .. L["%d of %d quests collected"]:format(got, #sheet.collect) end
            about({ all = #sheet.collect, done = 0, log = got }, text, false)
        end
    end

    local title, more = U.Message()
    local text = title and (more and title .. " " .. more or title)
    if U.tab == "route" and not text then
        local route = U.Route()
        text = L["%d stops · about %s in total"]:format(#route.stops, W.Time(route.seconds))
        if route.more then text = L["The first %s"]:format(text) .. " " .. L["· more after that"] end
        if E.budget and not U.demo then
            local fit, last = 0, 0
            for _, s in ipairs(route.stops) do if s.beyond then break end; fit, last = fit + 1, s.finish end
            text = fit > 0 and gold(L["%d of %d stops fit in %s"]:format(fit, #route.stops, W.Time(E.budget))) .. " " .. L["· done in about %s"]:format(W.Time(last))
                or gold(L["No stop fits in %s"]:format(W.Time(E.budget)))
        end
        if route.stranded then text = text .. "\n" .. amber(L["More stops are across the sea. Boats and zeppelins are off."]) end
        if not U.demo and route.hidden > 0 then text = text .. " " .. dim(L["· %d steps hidden by your filters"]:format(route.hidden)) end
        if not U.demo and W.Full(route) then text = text .. "\n" .. amber(W.Full(route)) end
        local note = U.FlightNote()
        if note then text = text .. "\n" .. amber(note) end
    elseif U.tab == "done" and E.problem then text = L["Progress is unavailable while Attune cannot be read. Nothing was lost."]
    elseif U.tab == "done" then text = L["%d steps finished, including those from before you installed the addon."]:format((select(2, doneRows())))
    elseif U.tab == "goals" or (U.tab == "sheet" and not E.problem) then text = nil end
    U.sum:SetShown(text ~= nil)
    if text then
        U.sum:ClearAllPoints(); U.sum:SetPoint("TOPLEFT", 0, -y - 6); U.sum:SetWidth(width - (bar and E.Filtered() and 84 or 0)); U.sum:SetText(text)
        y = y + math.max(bar and E.Filtered() and 34 or 0, U.sum:GetStringHeight() + 14)
    end

    if U.tab == "goals" then
        U.goals.frame:ClearAllPoints(); U.goals.frame:SetPoint("TOPLEFT", 0, -y)
        y = y + U.goals.Refresh(width) + 10
        U.gates:ClearAllPoints(); U.gates:SetPoint("TOPLEFT", 0, -y); U.gates:SetWidth(width); U.gates:SetText(gateText())
        return y + U.gates:GetStringHeight() + 8
    end
    local list = U.lists[U.tab]
    list.frame:ClearAllPoints(); list.frame:SetPoint("TOPLEFT", 0, -y)
    local room = math.max(140, (height or 420) - y - 4)
    assert(list.Refresh(width, room))
    return y + room
end

local function chosen() if U.tab == "route" and not U.picking and not U.demo then return (opened()) end end
local function none() if not chosen() then return L["Open a stop on the Route tab."] end end

local HOURS = { 1, 4, 8, 24 }
local function hours(n) return n == 1 and L["1 hour"] or L["%d hours"]:format(n) end
local function snooze()
    local l, stop = lib(6, "NewActionMenu"), chosen()
    if not l or not stop then return end
    U.menu = U.menu or assert(l.NewActionMenu(U.window.frame))
    local entries = {}
    for i, n in ipairs(HOURS) do entries[i] = { id = tostring(n), title = hours(n) } end
    U.menu.Open(U.window.buttons[1], entries, function(id)
        U.open, U.snoozed = nil, stop.key
        E.Snooze(stop, tonumber(id) * 3600, W.Title(stop))
    end, 180)
end

function U.Window()
    if U.window then return U.window end
    local l = lib(17, "NewWindow")
    if not l then return end
    U.fresh = true
    U.window = assert(l.NewWindow(ns.Dress { title = L["Attune Endgame"], width = 620, height = 600, render = render, actions = {
        { title = L["Snooze..."], disabled = none, run = snooze },
        { title = L["Settings"], settings = true, run = function() ns.OpenSettings("home") end },
    } }))
    return U.window
end

function U.Open(tab)
    local w = U.Window()
    if not w then return end
    U.tab, U.picking, U.snoozed = tab or U.tab, nil, nil
    -- A new window is put in its place before it is seen.
    if U.fresh or not w.frame:IsShown() then U.fresh = nil; U.Scale("route", w); U.Settle("route", w) end
    w.Open(); w.Refresh(); U.Look(); U.CoverWindow()
    ns.Log("window: %s tab", U.tab)
end
function U.CoverWindow()
    if U.window and U.window.frame:IsShown() then U.Cover("route", U.window.body, U.Waiting() and (U.tab == "route" or U.tab == "sheet")) end
end
-- The game sets its final scale after login. Places worked out before that would be wrong.
function U.Rescaled()
    if not U.ready then return end
    U.SettleAll(); U.DrawTracker()
end
function U.Toggle()
    if U.window and U.window.frame:IsShown() then U.window.Close() else U.Open() end
end

function U.Refresh()
    if not ns.enabled then return end
    U.DrawTracker()
    U.Look() -- also when the tracker is hidden
    if U.window and U.window.frame:IsShown() then U.window.Refresh() end
    U.CoverWindow()
    if ns.window and ns.window.frame:IsShown() and ns.Settings.Status() ~= U.status then U.status = ns.Settings.Status(); ns.window.Refresh() end
end

-- Toast ---------------------------------------------------------------------------------------------------

function U.Announce()
    local stop = E.route and E.route.stops[1]
    local key = stop and stop.key
    local before = U.last
    U.last = key
    if not key or not before or before == key or not profile().toast or A.inCombat() then return end
    if not U.toasts then
        local l = lib(17, "NewToastQueue")
        if not l then return end
        U.anchor = CreateFrame("Frame", nil, UIParent)
        U.anchor:SetSize(300, 60); U.anchor:SetPoint("TOP", 0, -150)
        U.toasts = assert(l.NewToastQueue(U.anchor, 300, 1, { duration = 4, fade = 0.4, limit = 1, appearance = function()
            local t, style = profile().hud, ns.Dress({}).style or {}
            return { color = style["toast.panel.fill"] or style.surface or BLACK, background = t.background / 100, text = t.text / 100, scale = t.scale / 100 }
        end }))
    end
    U.toasts.Push({ title = L["Next: %s"]:format(W.Title(stop)), subtitle = W.Place(stop), icon = ICON })
    ns.Log("toast: next stop %s", key)
end

-- Minimap button ------------------------------------------------------------------------------------------

function U.Minimap()
    local b = U.button
    if not profile().minimap then if b then b:Hide() end; return end
    if not b then
        b = CreateFrame("Button", name .. "MinimapButton", Minimap)
        U.button = b
        b:SetSize(31, 31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local icon = b:CreateTexture(nil, "BACKGROUND"); icon:SetTexture(ICON); icon:SetSize(20, 20); icon:SetPoint("TOPLEFT", 7, -5)
        local ring = b:CreateTexture(nil, "OVERLAY"); ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); ring:SetSize(53, 53); ring:SetPoint("TOPLEFT")
        b:SetScript("OnClick", function(_, button) if button == "RightButton" then ns.OpenSettings("home") else ns.Log("minimap button: clicked"); U.Toggle() end end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(L["Attune Endgame"])
            local stop = E.route and E.route.stops[1]
            if stop then GameTooltip:AddLine(W.Title(stop), 1, 1, 1, true) end
            GameTooltip:AddLine(L["Click for the route. Right-click for settings. Drag to move."], 0.67, 0.67, 0.67, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local scale, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
            profile().minimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
            U.Minimap()
        end) end)
        b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    end
    local angle, r = math.rad(profile().minimapAngle), Minimap:GetWidth() / 2 + 6
    b:ClearAllPoints(); b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
    b:Show()
end

-- A safe sample. It changes no setting, step or waypoint.
function U.Demo()
    U.demo = { seconds = 9000, blocked = {}, stops = {
        { number = 1, key = "demo1", place = { name = L["Ironforge"], zone = L["Ironforge"] }, steps = { { type = "Click", text = L["the sample map"], needs = {} } }, goals = { brd = true }, travel = 120, work = 60, lines = { L["Speak with the sample guide"], L["Accept two sample quests"] } },
        { number = 2, key = "demo2", place = { name = W.Goal(ns.Instances[2]), instance = ns.Instances[2] }, steps = {}, goals = { brd = true }, travel = 600, work = 5400, lines = { L["Go to %s"]:format(L["Blackrock Mountain"]), L["Finish the sample run"] } } } }
    U.open = nil
    U.Refresh(); U.Open("route")
    A.after(15, function() U.demo = nil; U.Refresh() end)
end

function U.Start()
    E.OnChange(function() U.Announce(); U.Refresh() end)
    U.Minimap()
    U.began = GetTime()
    A.after(0.5, function() U.ready = true; U.Refresh() end)
    A.after(U.PATIENCE + 0.1, U.Refresh)
    if profile().loginWindow then A.after(1, function() if ns.enabled then U.Open("route"); ns.Log("window: opened at login") end end) end
end
function U.Stop()
    if U.hud then U.hud:Hide() end
    if U.button then U.button:Hide() end
    if U.window then U.window.Close() end
    if U.toasts then U.toasts.Cancel() end
end
