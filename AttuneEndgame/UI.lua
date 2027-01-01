-- The tracker, the route window, the minimap button and the toast. LibThatThat draws; this file decides what to say.
local name, ns = ...
local L, A, E, W = ns.L, ns.Adapter, ns.Engine, ns.Words
local U = { tab = "route" }
ns.UI = U
local BLACK = { 0, 0, 0 }
local ICON = "Interface\\AddOns\\AttuneEndgame\\Media\\icon.tga"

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
local function link(text) return "|cff8fc7e8" .. text .. "|r" end
local function over(color, text) return color .. text:gsub("|r", "|r" .. color) .. "|r" end -- names inside keep their own color
local function dim(text) return over("|cff808080", text) end
-- LibThatThat dims its own text in a window. These lines are the addon's own.
local own = setmetatable({}, { __mode = "k" })
function U.Own(s)
    own[s] = true
    local look = ns.WindowLook()
    s:SetAlpha(look and look.textOpacity or 1)
end
local function label(parent, font, r, g, b)
    local s = parent:CreateFontString(nil, "OVERLAY", font)
    s:SetJustifyH("LEFT"); s:SetWordWrap(true); s:SetTextColor(r, g, b)
    if parent ~= U.hud then U.Own(s) end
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

-- What the tracker adds at its bottom: a full quest log first, then missing flight points, then active filters.
function U.TrackerNote()
    local notes = {}
    if not U.demo then
        notes[1] = E.route and W.Full(E.route) or nil
        local later = E.route and E.route.later
        local here, spare = W.Offer()
        if here then
            notes[#notes + 1] = (here == 1 and L["1 quest here does not fit your quest log."] or L["%d quests here do not fit your quest log."]:format(here)) .. " "
                .. (spare == 1 and L["1 quest in it leads to no dungeon."] or L["%d quests in it lead to no dungeon."]:format(spare))
        elseif later and later.name then
            notes[#notes + 1] = later.room and L["%s can wait: your quest log needs the room for %s."]:format(later.name, later.room) or L["%s can wait: their quests now would make your route longer."]:format(later.name)
        end
        if E.detour then notes[#notes + 1] = L["Your waypoint leads to %s. Open the step details to go back to the route."]:format(E.detour.name) end
        if E.failed then notes[#notes + 1] = U.FlightNote() end -- an old route must never go unsaid
    end
    if #notes > 0 then return amber(table.concat(notes, "\n")) end
    return U.FlightNote() or not U.demo and E.Filtered() and not ns.Personas.Kept() and dim(L["Your filters hide some steps."]) or nil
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
-- Names of dungeons, raids and keys have a color of their own in the lists. None of them is used for a state.
local KINDS_TINT = { dungeon = "|cff5ce0cc", raid = "|cffc294ff", key = "|cfff2859b" }
local function named()
    local out, seen = {}, {}
    local function add(name, kind)
        if name and name ~= "" and KINDS_TINT[kind] and not seen[name] then seen[name] = true; out[#out + 1] = { name, KINDS_TINT[kind] } end
    end
    for _, e in ipairs(ns.Instances) do add(W.Goal(e), e.kind) end
    for _, e in ipairs(ns.Runnable) do
        add(W.Goal(e), e.kind)
        if e.pass and e.pass.item then add(A.itemName(e.pass.item), "key") end
    end
    table.sort(out, function(a, b) if #a[1] ~= #b[1] then return #a[1] > #b[1] end return a[1] < b[1] end) -- Scholomance Key before Scholomance
    return out
end
-- Colors the names in a text that can have colors and pictures already. Gray text stays gray.
function U.Names(text, list)
    if not text then return end
    list = list or named()
    local out, now, at = {}, nil, 1
    local function plain(part)
        while part ~= "" do
            local from, to, tint
            for _, n in ipairs(now ~= "|cff808080" and list or {}) do
                local a, b = part:find(n[1], 1, true)
                while a and (part:sub(b + 1, b + 1):find("%w") or a > 1 and part:sub(a - 1, a - 1):find("%w")) do a, b = part:find(n[1], b + 1, true) end -- whole words only
                if a and (not from or a < from) then from, to, tint = a, b, n[2] end
            end
            if not from then out[#out + 1] = part; return end
            out[#out + 1] = part:sub(1, from - 1) .. tint .. part:sub(from, to) .. "|r" .. (now or "")
            part = part:sub(to + 1)
        end
    end
    while at <= #text do
        local bar = text:find("|", at, true)
        plain(text:sub(at, (bar or #text + 1) - 1))
        if not bar then break end
        local code = text:match("^|c%x%x%x%x%x%x%x%x", bar) or text:match("^|r", bar) or text:match("^|T.-|t", bar) or text:match("^|A.-|a", bar) or text:sub(bar, bar + 1)
        if code:sub(1, 2) == "|c" then now = code elseif code == "|r" then now = nil end
        out[#out + 1] = code
        at = bar + #code
    end
    return table.concat(out)
end
-- The picture of a checklist entry: the item itself, the one Attune shows for it, or one for its kind.
local GLYPH = { ["Pick Up"] = "Interface\\GossipFrame\\AvailableQuestIcon", Quest = "Interface\\GossipFrame\\ActiveQuestIcon", ["Turn In"] = "Interface\\GossipFrame\\ActiveQuestIcon",
    Work = "Interface\\Icons\\INV_Scroll_03", Kill = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", Earn = "Interface\\Icons\\INV_Jewelry_Talisman_07", Attune = "Interface\\Icons\\INV_Misc_Key_08", Gold = "Interface\\Icons\\INV_Misc_Coin_01" }
function U.Glyph(step)
    local own = step.type == "Item" and step.ref and A.itemIcon(step.ref)
    if own then return own end
    if ns.Chains.QUEST[step.type] then return GLYPH[step.type] end
    return type(step.icon) == "string" and step.icon:match("^[%w_\\/%-]+$") or GLYPH[step.type] or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local BLANK = "|TInterface\\AddOns\\AttuneEndgame\\Media\\blank:1:18|t  "
-- The last touch on the rows of a list: gold headings, entries set in below them, pictures and colored names.
-- tab: its headings say how many follow, and fold. What the player folded stays so until the next /reload. What is collected starts folded.
U.folds, U.heads = { sheet = { got = true }, shop = {}, gear = { got = true } }, {}
local function finish(rows, tab)
    local list, out, head, n, missing = named(), {}, nil, 0, 0
    local folds = tab and U.folds[tab]
    if tab then U.heads[tab] = {} end
    local function close()
        if not head or not tab then return end
        local folded = folds[head.id] == true
        U.heads[tab][head.id] = true
        head.trailing = folded and missing > 0 and amber(L["%d missing"]:format(missing)) .. "   " .. n or tostring(n)
        head.expand = { title = folded and L["Show these entries"] or L["Hide these entries"], expanded = not folded }
    end
    for _, row in ipairs(rows) do
        if row.separator then
            close()
            head, n, missing = row, 0, 0
            row.title = row.quiet and dim(row.title) or gold(row.title)
        else
            n, missing = n + 1, missing + (row.missing and 1 or 0)
            if head and not row.expand then row.indent = row.indent or tab and 30 or 12 end
            if row.glyph then
                row.title = ("|T%s:18:18|t  "):format(row.glyph) .. row.title
                row.detail = row.detail and BLANK .. row.detail:gsub("\n", "\n" .. BLANK)
            end
        end
        if row.separator or not (head and folds and folds[head.id]) then
            row.title, row.detail = U.Names(row.title, list), U.Names(row.detail, list)
            out[#out + 1] = row
        end
        row.glyph, row.missing, row.quiet = nil, nil, nil
    end
    close()
    return out
end
local TINT = { ready = green, open = blue, wait = amber, later = blue }
local PREP = { ready = green, wait = amber, done = dim, none = dim }
local function goalOf(key) for _, g in ipairs(E.active or {}) do if g.key == key then return g end end end
-- The goal the player put first, and how far it is.
function U.First()
    local goal = not U.demo and E.route and ns.db.char.pin and goalOf(ns.db.char.pin)
    if goal then return goal, W.Progress(goal, E.route) end
end
-- For the tracker: that goal, or else the next dungeon or raid on the route. The third value tells which: true for the first.
function U.Ahead()
    local goal, p = U.First()
    if goal then return goal, p, true end
    local route = not U.demo and not U.Message() and E.route
    -- A stop counts for the goal that is this very dungeon, or else for its most important one.
    for _, runs in ipairs(route and { true, false } or {}) do
        for _, stop in ipairs(route.stops) do
            if not stop.beyond and (stop.place.instance ~= nil) == runs then
                local best, rank
                for _, g in ipairs(E.active or {}) do
                    local class = stop.goals[g.key] and ((g.entry == stop.place.instance or stop.place.instance and g.entry == stop.place.instance.of) and 0 or g.class)
                    if class and (not best or class < rank) then
                        local q = W.Progress(g, route)
                        if q.all > 0 then best, p, rank = g, q, class end
                    end
                end
                if best then return best, p, false end
            end
        end
    end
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

local function settings() ns.OpenSettings("home") end
-- What the player wants of the tracker where they are now: "minimize" or "hide" in a dungeon or raid, else nil.
-- U.peek: they opened it in there. That lasts until they leave.
function U.Inside()
    if not A.instance() then U.peek = nil; return end
    local mode = profile().hud.inside
    return not U.demo and mode ~= "show" and mode or nil
end
local function small()
    local mode = U.Inside() -- first: it also notices that the player left
    return not U.peek and not U.moving and not U.sampling and mode or nil
end
function U.Peek(on) U.peek = on or nil; U.Refresh() end
-- The minimap button. A tracker that is only hidden in here comes back outside.
function U.ToggleTracker()
    if U.Inside() ~= "hide" then ns.Settings.Set("tracker", not profile().tracker); return end
    local on = not (U.hud and U.hud:IsShown())
    if on and not profile().tracker then ns.Settings.Set("tracker", true) end
    U.Peek(on)
end
-- The one line of the minimized tracker: how far this run is, or what comes next when the route is somewhere else.
local function brief(stop)
    local inside = stop.place.instance
    if not inside or inside.map ~= A.instance() then return stop.place.name, W.Title(stop, true) end
    local lines, _, at, walk, of, behind = W.Lines(stop, true)
    local done, all = 0, #lines - walk
    for j = walk + 1, #lines do if j < at and not behind[j] or of[j] and of[j].finished then done = done + 1 end end
    return stop.place.name, L["%d of %d steps done"]:format(done, all)
end
-- Only for a library from before the shared title bar buttons.
local function oldGear(l, frame)
    local c = assert(l.NewControl(frame, { kind = "icon", icon = "Interface\\Buttons\\UI-OptionsButton", width = 24, tip = L["Settings"], run = settings }))
    c.frame:SetPoint("TOPRIGHT", -32, -4); c.Refresh(24)
    return c.buttons[1]
end

function U.Tracker()
    if U.hud then return U.hud end
    local l = lib(17, "NewPanel", "NewControl", "NewCloseButton", "ApplySurface", "FitPosition", "CapturePosition")
    if not l then return end
    local dress = ns.Dress({}, true)
    local h, surface = l.NewPanel(UIParent, dress.rgb, dress.style)
    U.hud, U.surface = h, surface
    h:SetWidth(300); h:SetFrameStrata("LOW"); h:SetClampedToScreen(true)
    h:SetMovable(true); h:EnableMouse(true); h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function() if not profile().hud.locked or U.moving then h:StartMoving(); U.dragged = true end end)
    h:SetScript("OnDragStop", function() h:StopMovingOrSizing(); if not U.moving then keep() end end)
    h:SetScript("OnMouseUp", function(_, button)
        if U.dragged then U.dragged = nil elseif button == "RightButton" then U.Details() elseif U.Inside() == "minimize" and not U.moving then U.Peek(not U.peek) else U.Open("route") end
    end)
    h:SetScript("OnEnter", function(self)
        if U.demo or U.moving or E.Paused() then return end
        local step, _, line = U.Current()
        local tip = step and W.Tip(step, step.line and line, U.Inside() ~= "minimize" and L["Click for the route, right-click for all details"] or U.peek and L["Click to minimize, right-click for all details"] or L["Click for the whole tracker, right-click for all details"])
        if not tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:SetText(tip, 1, 1, 1, 1, true); GameTooltip:Show()
    end)
    h:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    h.name = label(h, "GameFontNormal", 1, 0.82, 0); h.name:SetPoint("TOPLEFT", 10, -8); h.name:SetText(L["Attune Endgame"])
    h.count = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.state = label(h, "GameFontHighlightSmall", 1, 1, 1)
    h.help = label(h, "GameFontHighlightSmall", 1, 0.7, 0.28)
    h.bar = newBar(h)
    h.clear = assert(l.NewControl(h, { kind = "button", title = L["Clear"], tip = L["No goal comes before the others"], width = 48, minWidth = 24, emphasis = "quiet", run = function() U.Choose(nil) end }))
    h.ready = label(h, "GameFontHighlightSmall", 1, 1, 1)
    h.title = label(h, "GameFontNormal", 1, 0.82, 0)
    h.where = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.whom = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.how = label(h, "GameFontHighlightSmall", 1, 1, 1)
    h.now = label(h, "GameFontHighlightLarge", 1, 1, 1)
    h.tick = assert(l.NewControl(h, { kind = "button", title = L["Done"], tip = L["Go on to the next step"], width = 60, minWidth = 24, run = function() if U.ticking then E.Mark(U.ticking, true) end end }))
    h.back = label(h, "GameFontHighlightSmall", 1, 1, 1)
    h.loot = label(h, "GameFontHighlightSmall", 1, 1, 1)
    h.part, h.parts = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67), {}
    h.change = assert(l.NewControl(h, { kind = "button", title = L["Change"], tip = L["Say which part of the dungeon you are running"], width = 60, minWidth = 24, emphasis = "quiet", run = E.Repick }))
    h.clean = assert(l.NewControl(h, { kind = "button", title = L["Clean up"], tip = L["See which quests can go. The addon never drops a quest."], width = 84, minWidth = 24, run = function() U.Clean() end }))
    h.notnow = assert(l.NewControl(h, { kind = "button", title = L["Not now"], tip = L["Keep these quests, and do not ask again for them"], width = 84, minWidth = 24, emphasis = "secondary", run = function() W.NotNow(); U.Refresh() end }))
    h.after = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    -- The current step stands on a gold band, between the one just done and the one after it.
    h.band = h:CreateTexture(nil, "ARTWORK"); h.band:SetColorTexture(1, 0.82, 0, 0.16)
    h.was = label(h, "GameFontHighlightSmall", 0.55, 0.55, 0.55)
    h.next = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.rest = label(h, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    h.divider = h:CreateTexture(nil, "ARTWORK"); h.divider:SetSize(280, 1)
    -- The rail: a dot for each line of the way, and a short line from one to the next. LibThatThat has no part for this.
    h.dots, h.links = {}, {}
    for i = 1, 5 do h.dots[i] = h:CreateTexture(nil, "ARTWORK"); h.dots[i]:SetSize(10, 10) end
    for i = 1, 4 do h.links[i] = h:CreateTexture(nil, "ARTWORK"); h.links[i]:SetWidth(2) end
    h.note = label(h, "GameFontHighlightSmall", 1, 0.7, 0.28)
    -- Closed is the setting, so it stays closed. The route window brings it back.
    local function shut() ns.Settings.Set("tracker", false) end
    if l.NewTitleControls then
        local b = assert(l.NewTitleControls(h, { close = shut, settings = settings, quiet = true })).buttons
        h.gear, h.close = b.settings, b.close
    else
        h.gear, h.close = oldGear(l, h), assert(l.NewCloseButton(h, { onClose = shut }))
    end
    h.list = assert(l.NewControl(h, { kind = "button", title = L["Route"], width = 52, minWidth = 24, emphasis = "quiet", tip = L["Open the full route"], run = function() U.Open("route") end }))
    h.list.frame:SetPoint("TOPRIGHT", -60, -4); h.list.Refresh(52)
    -- LibThatThat has no glyph for pause, so its button gets two bars in place of one.
    if l.NewGlyphButton then
        h.pause = assert(l.NewGlyphButton(h, { glyph = "minus", title = L["Pause the route"], quiet = true, run = function() E.Pause(true) end }))
        h.pause:SetPoint("TOPRIGHT", -112, -4); h.pause.glyph.frame:Hide(); h.pause.bars = {}
        for i = 1, 2 do
            local bar = h.pause:CreateTexture(nil, "ARTWORK"); bar:SetSize(3, 10); bar:SetPoint("CENTER", i == 1 and -3 or 3, 0); h.pause.bars[i] = bar
        end
    end
    h.play = assert(l.NewControl(h, { kind = "button", title = L["Play"], tip = L["Plan the route from where you are now"], width = 84, minWidth = 24, run = function() E.Pause(false) end }))
    -- Only while the player moves the tracker from the settings.
    h.placing = {}
    for i, title in ipairs({ L["Done"], L["Cancel"] }) do
        local b = assert(l.NewControl(h, { kind = "button", title = title, width = 90, run = function() ns.Settings.EndMove(i == 1) end }))
        b.frame:SetPoint("BOTTOMLEFT", 10 + (i - 1) * 98, 6); b.Refresh(90); h.placing[i] = b
    end
    h.more = assert(l.NewControl(h, { kind = "button", title = L["Add 1 hour"], width = 110, run = function() E.Budget((E.budget or 0) / 60 + 60) end }))
    return h
end

-- Windows come back where the player left them, with their size. Saved when moved, closed, and at logout or /reload.
U.SIZE = { detail = { 380, 460 }, clean = { 500, 440 }, route = { 620, 600 }, settings = { 940, 620 }, intro = { 660, 600 } } -- what they start with
U.EDGE = 32 -- what stays free of the screen, as LibThatThat does for a new window
local function views() return { route = U.window, settings = ns.window, intro = ns.Intro.window, detail = U.detail, clean = U.clean } end
-- The size that the player gave a window, or the one it starts with.
local function chosenSize(id)
    local saved = profile().windows[id]
    if saved and saved.width and saved.height then return saved.width, saved.height end
    return U.SIZE[id][1], U.SIZE[id][2]
end
local function store(id, view)
    local l = ns.LTTProvider(15, "CapturePosition")
    local at = l and l.CapturePosition(view.frame, UIParent, "TOPLEFT")
    if at and profile().windows then
        local kept = U.kept and U.kept[id] or {}
        at.width, at.height = view.frame:GetSize()
        -- A frame that is smaller only to fit the screen is not the player's choice. Pulling its corner is.
        local limit = kept.limit
        local fitted = view.frame:GetScale() > 1.001 or limit and math.abs(at.width - limit[1]) < 1 and math.abs(at.height - limit[2]) < 1
        if fitted and not kept.pulled then at.width, at.height = chosenSize(id) end
        kept.pulled = nil
        profile().windows[id] = at
    end
end
-- Pulling the corner stops at the screen.
local function bounds(id, f)
    local wide, high = UIParent:GetWidth() / f:GetScale() - U.EDGE, UIParent:GetHeight() / f:GetScale() - U.EDGE
    f:SetResizeBounds(math.min(U.kept[id][1], wide), math.min(U.kept[id][2], high), wide, high)
    return wide, high
end
function U.Settle(id, view)
    if not U.kept then U.kept = {} end
    local f = view.frame
    if not U.kept[id] then
        U.kept[id] = { f:GetResizeBounds() } -- the smallest size it was made with
        if id ~= "detail" then f:HookScript("OnHide", function() store(id, view) end) end -- this one only stays where the player dragged it
        f:HookScript("OnDragStop", function() store(id, view) end)
        hooksecurefunc(f, "StartSizing", function() U.kept[id].pulled = true end)
        hooksecurefunc(f, "StopMovingOrSizing", function() if U.kept[id].pulled then store(id, view) end end)
    end
    local saved, l, look = profile().windows[id], ns.LTTProvider(15, "FitPosition"), ns.WindowLook()
    -- Never larger than the screen: the corner that changes the size would be out of reach.
    local wide, high = bounds(id, f)
    if look then
        -- LibThatThat makes the frame smaller when a large size needs it. It gets the whole size, so that it can go back to it.
        local scale = math.min(look.scale or 1, 1)
        wide, high = UIParent:GetWidth() / scale - U.EDGE, UIParent:GetHeight() / scale - U.EDGE
    end
    local w, h = chosenSize(id)
    U.kept[id].limit = (w > wide or h > high) and { math.min(w, wide), math.min(h, high) } or nil
    f:SetSize(math.min(w, wide), math.min(h, high))
    local styler = look and ns.LTTProvider(20, "SetStyle")
    if styler then styler.SetStyle(f, ns.Themes().Style()); bounds(id, f) end
    if not saved or not l then return end
    local at = l.FitPosition(f, UIParent, { point = saved.point, x = saved.x, y = saved.y })
    if at then f:ClearAllPoints(); f:SetPoint(at.point, UIParent, at.point, at.x, at.y) end
end
function U.SettleAll() for id, view in pairs(views()) do U.Settle(id, view); if view.frame:IsShown() then view.Refresh() end end end
function U.StoreAll() for id, view in pairs(views()) do if view.frame:IsShown() then store(id, view) end end end
-- Only for an older library: the newer one sets the scale itself. A new size keeps the top left corner in its place.
function U.Scale(id, view)
    if ns.WindowLook() then return end
    local scale = profile().hud.scale / 100
    if math.abs(view.frame:GetScale() - scale) < 0.001 then return end
    if view.frame:IsShown() then store(id, view) end
    view.frame:SetScale(scale)
    U.Settle(id, view)
end

-- The tracker has its own size and opacity. The windows have those of the Theme tab, which LibThatThat applies: only what
-- the addon draws in them itself is left to do here. With an older library they follow the tracker.
function U.Look()
    local t, l = profile().hud, ns.LTTProvider(17, "ApplySurface")
    if not l then return end
    if U.hud then
        local style = ns.Dress({}).style or {}
        local function paint(s, color, r, g, b) if type(color) == "table" then s:SetTextColor(color[1], color[2], color[3]) else s:SetTextColor(r, g, b) end end
        for _, s in ipairs({ U.hud.name, U.hud.title }) do paint(s, style.heading, 1, 0.82, 0) end
        for _, s in ipairs({ U.hud.count, U.hud.where, U.hud.whom, U.hud.after, U.hud.was, U.hud.next, U.hud.rest, U.hud.part }) do paint(s, style.muted, 0.67, 0.67, 0.67) end
        paint(U.hud.now, style.text, 1, 1, 1); paint(U.hud.note, style.warning, 1, 0.7, 0.28)
        -- LibThatThat has no line of its own for this: these take the line color of its theme.
        local c = style.edge or { 0.35, 0.35, 0.35 }
        U.hud.divider:SetColorTexture(c[1], c[2], c[3], 1)
        local ink = style.text or { 1, 0.95, 0.84 }
        for _, bar in ipairs(U.hud.pause and U.hud.pause.bars or {}) do bar:SetColorTexture(ink[1], ink[2], ink[3], 1) end
        for _, link in ipairs(U.hud.links) do link:SetColorTexture(c[1], c[2], c[3], 1) end
        local tone = { done = { 0.5, 0.83, 0.55 }, now = style.heading or { 1, 0.82, 0 }, stop = style.heading or { 1, 0.82, 0 }, later = style.muted or { 0.67, 0.67, 0.67 } }
        for _, dot in ipairs(U.hud.dots) do local d = tone[dot.means or "later"]; dot:SetVertexColor(d[1], d[2], d[3]) end
        U.hud:SetScale(t.scale / 100)
        l.ApplySurface(U.surface, t.background / 100, 1, 1)
        -- A color of the player's own, or that of the theme again.
        if t.color or U.tinted then
            local fill = t.color or style["surface.panel.fill"] or style.surface or { 0.055, 0.059, 0.067 }
            U.surface.fill:SetColorTexture(fill[1], fill[2], fill[3], 1); U.tinted = t.color ~= nil
        end
    end
    local look = ns.WindowLook()
    local back = look and (look.opacity or 1) or t.background / 100
    if look then
        for s in pairs(own) do s:SetAlpha(look.textOpacity or 1) end
        for id, view in pairs(views()) do if U.kept and U.kept[id] then bounds(id, view.frame) end end
    end
    if U.window then
        if not look then
            U.Scale("route", U.window)
            l.ApplySurface(U.window.surface, back, t.text / 100, 1)
            U.window.body:SetAlpha(t.text / 100)
        end
        -- The card lies on the window: its fill is light, so that both together stay see-through.
        if U.card then l.ApplySurface(U.cardSurface, back / 3, 1, 1, back) end
        for _, g in ipairs(U.goalCards or {}) do for _, c in ipairs(g.cards) do l.ApplySurface(c.surface, back / 3, 1, 1, back) end end
    end
    if ns.window and not look then l.ApplySurface(ns.window.surface, t.background / 100, t.text / 100, 1) end
    local intro = ns.Intro.window
    if intro and not look then
        U.Scale("intro", intro)
        l.ApplySurface(intro.surface, t.background / 100, t.text / 100, 1)
        intro.body:SetAlpha(t.text / 100)
    end
    if U.menu then U.menu.SetOpacity(1, 1, 1, 1) end -- a menu lies on other text, so it is never see-through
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

local TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "
-- What the tracker says about the current stop. The way there ends at the stop. Once there, its tasks take the place of the way.
local function trail(route, stop, next, goal)
    local lines, _, at, walk, of, behind = W.Lines(stop, true)
    local now, inside = lines[at], stop.place.instance
    local here, own = at > walk, goal == nil or goal.entry == inside or inside ~= nil and goal.entry == inside.of
    local last = here and #lines or walk
    local title, quest = W.Title(stop, true)
    local more, did, coming = -1, at - 1, nil
    for j = at + 1, last do
        if of[j] and of[j].finished then did = did + 1 else more = more + 1; coming = coming or lines[j] end
    end
    local o = { now = now, coming = coming, title = not here and title or nil }
    local back = 0
    for _ in pairs(behind) do back = back + 1 end
    did = did - back
    if did > 0 then o.was = did == 1 and L["1 step done"] or L["%d steps done"]:format(did) end
    if more > 0 then o.rest = more == 1 and L["1 more step"] or L["%d more steps"]:format(more) end
    if back > 0 then
        local text = back == 1 and L["1 step behind you"] or L["%d steps behind you"]:format(back)
        o.rest = o.rest and L["%s · %s"]:format(o.rest, text) or text
    end
    if not here then
        o.where = L["%s · %s away"]:format(W.Where(stop), W.Time(stop.travel))
        if inside and W.Run(stop) then o.where = L["%s · %s"]:format(o.where, W.Run(stop)) end
    elseif not inside then o.where = W.Where(stop)
    else -- the dungeon is only named when it is not the goal at the top
        o.where = not own and W.Run(stop) and L["%s · %s"]:format(stop.place.name, W.Run(stop)) or not own and stop.place.name or W.Run(stop)
    end
    -- Where inside the zone or dungeon, and the quest it is for.
    local step = here and of[at]
    if step then
        local spot = inside and W.Spot(step) -- outside the waypoint shows it
        if spot then o.where = o.where and L["%s · %s"]:format(o.where, spot) or spot end
        if not inside and W.About(step).at then o.where = W.At(step) end
        o.whom = not step.goods and not step.tool and W.Whose(step) or nil
        if not o.whom and not inside and ns.Chains.QUEST[step.type] and W.Name(stop) then o.whom = L["Talk to %s"]:format(W.Tint("{" .. W.Name(stop) .. "}")) end
        o.how = W.How(step)
        o.close = spot or o.whom ~= nil or o.how ~= nil -- said right below the step
        o.tick = not U.demo and step.part and (step.loose or step.nth < step.parts) and step or nil
    end
    if not here and of[at] and of[at].way and not U.demo then o.tick = of[at] end
    -- "Buy 2 of it" would not say that it can be crafted too.
    if here and now and #stop.steps == 1 and stop.steps[1].goods == "craft" then o.now = title end
    -- On a flight of the player's own choice the way starts where it lands. A plan from another place says nothing about it.
    if E.flying and E.flying.other and not U.demo then
        local known = E.trip and E.planned and ns.Travel.Distance(E.planned, E.flying.at) < 1
        local left = known and last - at or 0
        o.now, o.coming, o.rest = L["Flying to %s"]:format(E.flying.name), known and o.now or nil, nil
        if left > 0 then o.rest = left == 1 and L["1 more step"] or L["%d more steps"]:format(left) end
    end
    -- The goal at the top is not named again.
    local name = goal and W.Goal(goal.entry)
    if quest and not o.whom then o.whom = L["For %s"]:format(quest) end
    if W.Goals(stop) ~= name and W.For(stop) then o.whom = (o.whom and o.whom .. "\n" or "") .. W.For(stop) end
    if next and name and next.place.instance and next.place.name == name then o.after = next.place.instance.kind == "raid" and L["Then: enter the raid"] or L["Then: enter the dungeon"]
    elseif next then
        local what, for_ = W.Title(next, true)
        o.after = L["Then: %s"]:format(for_ and L["%s, for %s"]:format(what, for_) or what)
    end
    if inside and not U.demo then
        local text, yes = W.Ready(route, stop)
        o.ready = text and (yes and green(L["Ready to enter"]) or amber(text)) -- how many are in the log is said above
        o.own = own
        o.back = W.Return(route, stop)
        o.loot = W.Loot(inside, here and of[at])
    end
    return o
end
-- How ready the goal at the top is.
local function readiness(goal, p)
    local _, _, kind = W.Status(goal, E.route, p)
    local n = p.left or p.collect
    if kind == "open" and n > 0 then return amber(n == 1 and L["Collect 1 more quest"] or L["Collect %d more quests"]:format(n)) end
    if kind == "wait" and p.text then return amber(p.text) end -- which quest comes too late, or what is missing
    return state(goal, p)
end

-- One button for each part of a dungeon. quiet: the route is here for another one.
local function partButton(e, quiet)
    local h, id = U.hud, e.key .. (quiet and "" or "!")
    h.parts[id] = h.parts[id] or assert(lib(17, "NewControl").NewControl(h, { kind = "button", title = W.PART[e.key], width = 72, minWidth = 24, emphasis = quiet and "secondary" or nil, run = function() E.Pick(e.key) end }))
    return h.parts[id]
end
local DOT = { done = "dot", now = "dot", later = "ring", stop = "ring" }
function U.DrawTracker()
    if not U.ready then return end
    if (small() == "hide" and (E.Paused() or not E.Question()) or not profile().tracker) and not U.moving and not U.sampling then if U.hud then U.hud:Hide() end; return end
    local h = U.Tracker()
    if not h then return end
    local t, route = profile().hud, U.Route()
    local title, where = U.Message()
    local o, late, stop, next
    if not title then
        for _, s in ipairs(route.stops) do
            if not s.beyond then if not stop then stop = s elseif not next then next = s end end
        end
        if not stop then
            late = true
            title, where = L["No more stops fit your travel limit."], L["Next would be: %s, %s away."]:format(W.Title(route.stops[1]), W.Time(route.stops[1].travel))
        end
    end
    local paused = not U.demo and E.Paused()
    if paused then title, where, late, stop, next = L["Route paused"], L["Quests and loot are still ticked off."], nil, nil, nil end
    local waiting = not paused and U.Waiting() and ns.LTTProvider(20, "NewLoading") ~= nil
    if waiting then title = nil end -- the cover says it
    local goal, p, first = U.Ahead()
    if waiting or paused then goal = nil end
    if stop and not waiting then o = trail(route, stop, next, goal) end
    local mini, run, far, ask, lead = not waiting and small() ~= nil, nil, nil, nil, nil
    if not U.demo and not waiting and not paused then ask, lead = E.Question() end
    if mini then
        if stop then run, far = brief(stop) else far = title end
        goal, o, title, late = nil, nil, nil, nil
    end
    if ask then goal, o, title, late, run, far = nil, nil, nil, nil, W.Whole(ask), mini and L["Which part are you running?"] or nil end
    h.list.frame:SetShown(not mini); h.gear:SetShown(not mini); h.play.frame:Hide()
    if h.pause then h.pause:SetShown(not mini and not paused and not waiting and not U.demo and not U.moving) end
    for _, s in ipairs({ h.count, h.bar, h.state, h.help, h.divider, h.band, h.was, h.now, h.next, h.rest, h.title, h.where, h.ready, h.whom, h.back, h.after, h.note, h.part, h.loot }) do s:Hide() end
    for _, b in pairs(h.parts) do b.frame:Hide() end
    for _, b in ipairs({ h.change, h.clean, h.notnow }) do b.frame:Hide() end
    for _, s in ipairs(h.dots) do s:Hide() end
    for _, s in ipairs(h.links) do s:Hide() end
    h.clear.frame:SetShown(goal ~= nil and first)
    h.how:Hide(); h.tick.frame:Hide(); U.ticking = o and o.tick
    h.close:SetShown(not U.moving)

    -- At the top: the goal in its color, how far it is, and what it still needs.
    h.name:SetWidth(mini and 250 or goal and first and 102 or 152) -- a long name takes two lines beside the buttons
    h.name:SetText(goal and (KINDS_TINT[goal.entry.kind] or "|cffffd100") .. W.Goal(goal.entry) .. "|r" or run and U.Names(run) or L["Attune Endgame"])
    local y = -math.max(30, h.name:GetStringHeight() + 14)
    local function put(s, text, inset, gap)
        if not text then return end
        s:ClearAllPoints(); s:SetPoint("TOPLEFT", inset, y); s:SetWidth(290 - inset); s:SetText(text); s:Show()
        y = y - s:GetStringHeight() - (gap or 3)
    end
    if mini then y = y + 4; put(h.count, far, 10) end
    local function button(b, x, width) b.Refresh(width); b.frame:ClearAllPoints(); b.frame:SetPoint("TOPLEFT", x, y); b.frame:Show() end
    if ask then
        if not mini then
            y = y - 5
            local top = y
            put(h.now, L["Which part are you running?"], 16, 0)
            h.band:ClearAllPoints(); h.band:SetPoint("TOPLEFT", 6, top + 5); h.band:SetSize(288, top - y + 10); h.band:Show()
            y = y - 11
        end
        for i, e in ipairs(ask) do button(partButton(e, e ~= lead and lead ~= nil), 10 + (i - 1) * 78, 72) end
        y = y - 32
        if not mini and lead then put(h.part, L["Your route is here for %s."]:format(W.Goal(lead)), 10) end
    end
    if goal then
        h.clear.Refresh(48); h.clear.frame:ClearAllPoints(); h.clear.frame:SetPoint("TOPRIGHT", -138, -4)
        h.bar:ClearAllPoints(); h.bar:SetPoint("TOPLEFT", 10, y); h.bar.Paint(280, p); h.bar:Show()
        y = y - 11
        put(h.count, gold(L["%d of %d quests done"]:format(p.done, p.all)) .. (p.log > 0 and " · " .. blue(L["%d in log"]:format(p.log)) or ""), 10)
    end
    if o then
        -- Always here: ready or not on the left, whether to bring others on the right. Below each other when they are too long.
        local top, help = y, not U.demo and W.HelpNote(stop, next)
        put(h.state, o.own and o.ready or goal and readiness(goal, p) or nil, 10)
        if help then
            local under = y
            h.help:SetWidth(280); h.help:SetText(amber(help))
            local beside = not h.state:IsShown() or h.state:GetStringWidth() + h.help:GetStringWidth() <= 268
            if beside then y = top end
            put(h.help, amber(help), 10)
            h.help:SetJustifyH(beside and "RIGHT" or "LEFT")
            y = math.min(y, under)
        end
        h.divider:ClearAllPoints(); h.divider:SetPoint("TOPLEFT", 10, y - 4); h.divider:Show()
        y = y - 14
    end
    if o then
        -- The rail. at: the middle of each dot, beside the first line of its text.
        local n, at = 0, nil
        local function dot(kind, s)
            n = n + 1
            local d, _, size = h.dots[n], s:GetFont()
            local middle = y - (size or 12) / 2
            d.means = kind; d:SetTexture("Interface\\AddOns\\AttuneEndgame\\Media\\" .. DOT[kind])
            d:ClearAllPoints(); d:SetPoint("CENTER", h, "TOPLEFT", 15, middle); d:Show()
            if at then
                local link = h.links[n - 1]
                link:ClearAllPoints(); link:SetPoint("TOPLEFT", 14, at - 6); link:SetHeight(math.max(1, at - middle - 12)); link:Show()
            end
            at = middle
        end
        if o.was then dot("done", h.was); put(h.was, o.was, 30, 5) end
        if o.now then
            y = y - 5; dot("now", h.now)
            local top = y
            put(h.now, o.now, 30, 0)
            h.band:ClearAllPoints(); h.band:SetPoint("TOPLEFT", 24, top + 5); h.band:SetSize(270, top - y + 10); h.band:Show()
            y = y - 11
            if o.close then put(h.where, o.where, 30); put(h.how, o.how, 30); put(h.whom, o.whom, 30, 7) end
            if o.tick then h.tick.frame:ClearAllPoints(); h.tick.frame:SetPoint("TOPLEFT", 30, y); h.tick.frame:Show(); y = y - 34 end
        end
        if o.coming then dot("later", h.next); put(h.next, o.coming, 30, 5) end
        if o.rest then dot("later", h.rest); put(h.rest, o.rest, 30, 5) end
        if o.title then dot("stop", h.title); put(h.title, o.title, 30) end
        local inset = o.title and 30 or 10
        if not o.close then put(h.where, o.where, inset) end
        if not o.own then put(h.ready, o.ready, inset) end
        if not o.close then put(h.whom, o.whom, inset) end
        y = y - 3
        put(h.loot, o.loot and amber(o.loot), 10)
        put(h.back, o.back and blue(o.back), 10)
        put(h.after, o.after, 10)
    else
        put(h.title, title, 10, 5); put(h.where, title and where, 10, 5)
    end
    if paused and not mini then button(h.play, 10, 84); y = y - 32 end
    -- In a dungeon with parts: which one, and a way to say that it is another.
    local wing = o and not U.demo and E.Parts() and E.Wing()
    if wing then
        local top = y - 6
        y = top
        put(h.part, L["You are running %s."]:format(W.Goal(wing)), 10)
        local below = y
        h.part:SetWidth(210); y = top + 8; button(h.change, 230, 60); y = math.min(below, top - 14)
    end
    put(h.note, not waiting and not paused and not mini and not ask and U.TrackerNote() or nil, 10)
    if h.note:IsShown() and not U.demo and W.Offer() then button(h.clean, 10, 84); button(h.notnow, 100, 84); y = y - 32 end
    h.more.frame:SetShown(late == true)
    if late then h.more.frame:ClearAllPoints(); h.more.frame:SetPoint("TOPLEFT", 10, y); y = y - 32 end
    for _, b in ipairs(h.placing) do b.frame:SetShown(U.moving == true) end
    h:SetHeight((waiting and 110 or -y + 6) + (U.moving and 32 or 0))
    U.Look()
    for _, s in ipairs({ h.name, h.count, h.state, h.help, h.was, h.now, h.next, h.rest, h.title, h.where, h.how, h.ready, h.whom, h.back, h.after, h.note, h.part, h.loot }) do s:SetAlpha(t.text / 100) end
    for _, list in ipairs({ { h.bar, h.divider }, h.dots, h.links }) do for _, s in ipairs(list) do s:SetAlpha(t.icon / 100) end end
    if not U.dragged then place() end
    h:Show()
    U.Cover("tracker", h, waiting and not U.moving)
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

-- Whether the quest log needs room now or at a later stop, or is nearly full and holds quests the route does not need.
function U.Crowded()
    if U.demo or U.Message() or not E.route then return false end
    local log = E.route.log
    return W.Full(E.route) ~= nil or log ~= nil and log.max ~= nil and log.max - log.have < ns.Route.ROOM and #W.Spare() > 0
end

-- The next dungeon and why: prefix, text, and a button with what it does. nil when there is nothing to compare.
local function nextDungeon()
    local all, stop = E.next, E.route and E.route.stops[1]
    if U.demo or U.Message() or not stop or ns.db.char.pin then return end
    local inside = ns.Adapter.instance()
    if inside then
        local e = stop.place.instance
        if e and e.map == inside and not (E.Wing() and E.Wing() ~= e) then
            -- Nobody saw the door: only the dungeon is known, not the wing.
            return L["Dungeon now"], L["%s. The next one is chosen when you leave."]:format(e.of and not E.Wing() and W.Goal(e.of) or stop.place.name)
        end
        return
    end
    if not all or not all.now and E.ask and all.sign ~= E.ask.sign then if E.ask then return L["Best next dungeon"], L["Comparing..."] end return end
    if not all.now then return end
    local now, mine = all.now, all.now ~= all.best
    local text = L["%s. %s"]:format(gold(now.name), W.Why(now, all))
    -- The quest log changed since: reasons from before could contradict the notice about the log.
    if all.log and E.route.log and all.log.have ~= E.route.log.have then return mine and L["Your next dungeon"] or L["Best next dungeon"], L["%s. Comparing again..."]:format(gold(now.name)) end
    if mine then return L["Your next dungeon"], text, L["Use the best"], function() U.choices = nil; E.Lead(); U.window.Refresh() end end
    local others, again = #all.list + #all.no > 1, false
    for _, row in ipairs(now.visits) do again = again or row.n > 1 end
    if not others and not again then return L["Best next dungeon"], text end
    return L["Best next dungeon"], text, not others and (U.choices and L["Hide visits"] or L["Show visits"]) or U.choices and L["Hide choices"] or L["Other choices"], function() U.choices = not U.choices; U.window.Refresh() end
end
-- The same with the hand-ins around it: what is ready goes first, or waits until the route passes there.
function U.Next()
    local prefix, text, caption, act = nextDungeon()
    if not prefix or ns.Adapter.instance() then return prefix, text, caption, act end
    local places, later, after, key = W.HandIns(E.route)
    local all = E.next
    local old = not (all and all.now) or E.ask and E.ask.sign ~= all.sign
    if old and not key then return end -- no dungeon ahead
    if all and all.now and key ~= all.now.key then
        -- Just chosen: the route is still the one to the other dungeon. Otherwise the plan is newer than the comparison.
        if not old then return prefix, text, caption, act end
        prefix, text, caption, act = L["Best next dungeon"], L["Comparing..."], nil, nil
    end
    local first, rest = W.First(places), W.Later(later, after, E.route.more)
    -- Reasons from before the last plan could contradict the stops that come first now.
    if first and old and all and key == all.now.key then text = L["%s. Comparing again..."]:format(gold(all.now.name)) end
    if first then prefix, text = L["Hand in first"], gold(first) .. "\n" .. L["Then: %s"]:format(text) end
    return prefix, rest and text .. "\n" .. dim(rest) or text, caption, act
end
local CHOICES = 3 -- how many other dungeons are offered
local function nextRows(rows)
    local all, n = E.next, 0
    if not U.choices or not select(3, U.Next()) or all.now ~= all.best then U.choices = nil; return end
    if #all.list + #all.no > 1 then rows[#rows + 1] = { id = "choices", title = L["Other choices"], separator = true } end
    for _, v in ipairs(all.list) do
        if v ~= all.best and (n < CHOICES or v.locked) then -- a wing that needs a key is last, but someone may have it
            n = n + 1
            rows[#rows + 1] = { id = "next:" .. v.key, title = v.name, detail = W.Why(v, all), trailing = link(L["Go here next"]) }
        end
    end
    for _, no in ipairs(all.no) do rows[#rows + 1] = { id = "no:" .. no.key, title = dim(no.name), detail = amber(W.NotYet(no, all.log)) } end
    rows[#rows + 1] = { id = "visits", title = L["Dungeon visits left"], separator = true }
    for _, row in ipairs(all.now.visits) do
        rows[#rows + 1] = { id = "v" .. row.key, title = row.name, trailing = row.n == 1 and L["1 visit"] or L["%d visits"]:format(row.n) }
        for i = 2, row.n do
            if row.after[i] then rows[#rows + 1] = { id = ("v%s.%d"):format(row.key, i), title = dim(L["Visit %d comes after: %s"]:format(i, W.Step(row.after[i]))), indent = 22 } end
        end
    end
    rows[#rows + 1] = { id = "route", title = L["Your route"], separator = true }
end

local function routeRows()
    local rows, route = {}, U.Route()
    local late
    local _, open = opened()
    for _, s in ipairs(U.demo and {} or E.Aside()) do
        if s.key == U.snoozed then rows[1] = { id = "back:" .. s.key, title = L["Snoozed: %s"]:format(s.name), trailing = gold(L["Undo"]) } end
    end
    if not U.demo then nextRows(rows) end
    if U.spare and U.Crowded() then
        rows[#rows + 1] = { id = "spare", title = L["In your quest log, not on your route"], separator = true }
        for _, q in ipairs(W.Spare()) do rows[#rows + 1] = { id = "q" .. q.id, title = q.name, trailing = q.ready and green(q.why) or dim(q.why) } end
        rows[#rows + 1] = { id = "never", title = dim(L["Finish or drop these yourself. Attune Endgame never drops a quest."]) }
        rows[#rows + 1] = { id = "stops", title = L["Your route"], separator = true }
    end
    local pieces = not U.demo and ns.Gear.Pieces() or {}
    for i, stop in ipairs(not U.Message() and route.stops or {}) do
        local paint = stop.beyond and dim or i == 1 and gold or tostring
        if stop.beyond and not late then late = true; rows[#rows + 1] = { id = "late", title = L["Beyond your travel limit"], separator = true } end
        local where, ready, yes = W.Where(stop), nil, nil
        if not U.demo then ready, yes = W.Ready(route, stop) end
        if ready then where = yes and green(ready) or amber(ready) end
        local help = not U.demo and W.Help(stop)
        if help then where = L["%s · %s"]:format(amber(help == "group" and L["Needs a group"] or L["Elite: bring help"]), where) end
        local loot = #ns.Gear.In(stop.place.instance, pieces)
        if loot > 0 then where = L["%s · %s"]:format(where, amber(loot == 1 and L["1 piece of your gear can drop"] or L["%d pieces of your gear can drop"]:format(loot))) end
        rows[#rows + 1] = { id = "s" .. i, title = paint(L["%d. %s"]:format(i, W.Title(stop))), detail = W.For(stop) and L["%s · %s"]:format(where, W.For(stop)) or where,
            trailing = (i == 1 and L["%s away"] or L["then %s travel"]):format(W.Time(stop.travel)),
            expand = { title = L["Show the steps"], expanded = open == i } }
        if open == i then
            local lines, for_, at, _, of, behind = W.Lines(stop)
            for j, line in ipairs(lines) do
                local text = ("%d.%d  %s"):format(i, j, line)
                local step = of[j]
                if i == 1 and not U.demo then text = (j < at and not behind[j] or step and step.finished) and TICK .. dim(text) or j == at and gold(text) or text end
                local detail = of[j] and W.Detail(of[j])
                if behind[j] then detail = detail and L["%s · %s"]:format(L["Behind you"], detail) or L["Behind you"] end
                detail = detail and dim(detail)
                rows[#rows + 1] = { id = ("s%d.%d"):format(i, j), title = text, trailing = step and not U.demo and i == 1 and j == at and link(L["Details"]) or nil, detail = detail and for_[j] and L["%s · %s"]:format(detail, for_[j]) or detail or for_[j], indent = 22,
                    tip = of[j] and W.Tip(of[j], line, not U.demo and L["Click for all details"] or nil) or nil }
            end
            for _, s in ipairs(U.demo and {} or stop.steps) do
                if s.type == "Earn" then rows[#rows + 1] = { id = "unearn:" .. s.where, title = dim(L["You added this stop"]), trailing = link(L["Take it off my route"]), indent = 22 } end
            end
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
                local first = told[b.step.same]
                if b.goal.class == class and not b.skipped and first and b.step.type == "Rep" and not first[b.goal.key] then
                    -- Another goal waits for the same reputation.
                    first[b.goal.key] = true
                    first.row.detail = L["%s · %s"]:format(first.row.detail, W.Waiting(b.step, b.goal))
                elseif b.goal.class == class and not b.skipped and not first then
                    first = { [b.goal.key] = true }
                    told[b.step.same] = first
                    local ways = b.step.type == "Rep" and W.Ways(b.step, route)
                    if b.step.type == "Rep" then waits("gate:" .. b.goal.key .. b.step.id, W.Gate(b.step), W.Waiting(b.step, b.goal))
                    else waits("gate:" .. b.goal.key .. b.step.id, W.Gate(b.step, b.goal), W.Goal(b.goal.entry)) end
                    first.row = rows[#rows]
                    if ways then
                        rows[#rows].id = "helps:" .. b.step.where
                        rows[#rows].trailing = link(U.helps == b.step.where and L["Hide"] or L["What helps?"])
                        for n, way in ipairs(U.helps == b.step.where and ways or {}) do
                            rows[#rows + 1] = { id = (n == 1 and "earn:" or "way:") .. b.step.where, title = way.title, detail = way.detail, indent = 22,
                                trailing = n == 1 and link(L["Add to my route"]) or way.stop and L["stop %d"]:format(way.stop) or nil }
                        end
                    end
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

-- The dungeons and raids that are open but not on the route.
local function others()
    local on, out = {}, {}
    for _, s in ipairs(E.route.stops) do if s.place.instance then on[s.place.instance.key] = true end end
    for _, e in ipairs(ns.Runnable) do
        if (e.kind == "dungeon" or e.kind == "raid") and e.open ~= false and not on[e.key] then out[#out + 1] = e end
    end
    return out
end
-- The dungeon of the checklist. On the route it is a stop, by its name: the route can visit a dungeon twice.
local function checked()
    local first
    for i, s in ipairs(E.route.stops) do
        if s.place.instance then
            if nameOf(E.route, i) == U.sheet or s.place.key == U.sheet then return s, nameOf(E.route, i) end
            first = first or i
        end
    end
    local rest, key = others(), U.sheet and U.sheet:match("^[^#]+")
    -- That visit is over or gone: another one to the same dungeon, or what is left to do there.
    for i, s in ipairs(key and E.route.stops or {}) do if s.place.instance and s.place.key == key then return s, nameOf(E.route, i) end end
    for _, e in ipairs(rest) do
        if "in:" .. e.key == key and (key == U.sheet or select(3, W.Prep(E.route, W.Visit(E.route, e))) ~= "done") then return W.Visit(E.route, e), key end
    end
    if first then return E.route.stops[first], nameOf(E.route, first) end
    if rest[1] then return W.Visit(E.route, rest[1]), "in:" .. rest[1].key end
end
local function active(key) for _, g in ipairs(E.active or {}) do if g.key == key then return true end end return false end
-- Not planned yet, because the route is long, or not wanted.
local function absent(stop) return E.route.more and active((stop.place.instance.of or stop.place.instance).key) and L["Later on your route"] or L["Not on your route"] end

-- Where a piece of gear is worn.
local SLOT = { Head = L["Head"], Neck = L["Neck"], Shoulder = L["Shoulders"], Back = L["Back"], Chest = L["Chest"], Wrist = L["Wrists"], Hands = L["Hands"], Waist = L["Waist"], Legs = L["Legs"], Feet = L["Feet"],
    Finger = L["Ring"], Trinket = L["Trinket"], Weapon = L["Weapon"], Off = L["Off hand"], Ranged = L["Ranged weapon"] }

local function sheetRows()
    local rows, route = {}, U.Route()
    if U.demo or E.problem or not E.route then return rows end
    local chosen, called = checked()
    if not chosen then return rows end
    U.sheet = called
    local sheet = W.Sheet(route, chosen)
    local function head(id, text) rows[#rows + 1] = { id = id, title = text, separator = true } end
    -- What is missing comes first. What is there folds away at the end.
    local got = {}
    local function need(id, list, title)
        local headed
        for i, n in ipairs(list) do
            local have = W.Have(n)
            if have and n.step.goods then have = (A.inBags(n.step.ref) or 0) >= n.step.count end
            local row = { id = id .. i, glyph = U.Glyph(n.step), title = W.Step(n.step), detail = n.step.place and W.Place(n.step) or n.step.where,
                tip = W.Tip(n.step, W.Step(n.step)),
                trailing = have and L["Done"] or n.stop and L["stop %d"]:format(n.stop) or chosen.number and amber(L["Not on the route"]) or absent(chosen) }
            if n.step.kit then
                row.title, row.detail, row.tip = W.Carry(n), W.Source(n) and dim(W.Source(n)), W.Tip(n.step, W.Carry(n))
                row.trailing = have and L["Done"] or n.bank > 0 and amber(L["In your bank"]) or not n.soft and amber(L["Missing"]) or nil
            elseif n.from then row.detail = dim(W.Source(n)) end
            if have then got[#got + 1] = row
            else
                if not headed then headed = true; head(id, title) end
                rows[#rows + 1] = row
            end
        end
    end
    local barred
    for i, a in ipairs(W.Access(chosen.place.instance)) do
        local row = { id = "a" .. i, glyph = a.item and A.itemIcon(a.item) or GLYPH.Attune, title = a.title, detail = a.detail, trailing = a.have and L["Done"] or amber(L["Missing"]), missing = not a.have }
        if a.have then row.detail = nil; got[#got + 1] = row
        else
            if not barred then barred = true; head("access", L["Access"]) end
            rows[#rows + 1] = row
        end
    end
    -- What this run comes too early for is not to be collected first.
    local late, is, first, after, never = W.Lates(sheet, chosen), {}, {}, {}, {}
    for _, n in ipairs(late) do is[n] = true; local to = n.stop and after or never; to[#to + 1] = n end
    for _, n in ipairs(sheet.collect) do if not is[n] then first[#first + 1] = n end end
    need("c", first, L["Collect first"])
    need("l", after, L["Starts after this run: go there first, or come back later"])
    need("n", never, L["Not on your route: this run goes without it"])
    need("b", sheet.bring, L["Bring"])
    need("d", sheet.later, L["Collect after you accept the quest"])
    need("g", sheet.given, L["The quests give you"])
    if #sheet.run > 0 then head("h2", L["Inside"]) end
    local single = {}
    for _, s in ipairs(sheet.run) do for _, p in ipairs(W.Parts(s)) do single[#single + 1] = p end end
    W.Inward(single, chosen.place.instance)
    for i, s in ipairs(single) do
        local title, hint = W.Do(s), W.Hint(s)
        if hint then title = L["%s. %s"]:format(title, hint) end
        rows[#rows + 1] = { id = "r" .. i, glyph = U.Glyph(s), title = title, detail = W.Detail(s) and dim(W.Detail(s)), tip = W.Tip(s, title), trailing = s.finished and L["Done"] or nil }
    end
    local want, heard, others = ns.Party.Count((chosen.place.instance.of or chosen.place.instance).key)
    if others > 0 and profile().party then
        head("h3", L["Your party"])
        local whole = chosen.place.instance.of -- members tell which dungeons they need, not which wings
        rows[#rows + 1] = { id = "party", title = whole and L["%d of %d members also need %s"]:format(want, others, W.Goal(whole)) or L["%d of %d members also need this place"]:format(want, others),
            detail = heard < others and L["%d members do not share their needs"]:format(others - heard) or nil }
    end
    local loot = ns.Gear.In(chosen.place.instance)
    if loot[1] then head("loot", L["Your gear can drop here"]) end
    for _, p in ipairs(loot) do
        rows[#rows + 1] = { id = "p" .. p.item, glyph = A.itemIcon(p.item) or "Interface\\Icons\\INV_Misc_QuestionMark", title = W.Item(p.item), detail = dim(L["%s · %s"]:format(W.Dropper(p), SLOT[p.slot])) }
    end
    if #got > 0 then
        head("got", L["Collected"]); rows[#rows].quiet = true
        for _, row in ipairs(got) do rows[#rows + 1] = row end
    end
    return rows
end

local function coins(copper) return math.floor((copper or 0) / 10000) end
local function shopRows()
    local rows = {}
    -- Also without a stop: missing gold can be what holds the rest up.
    if U.demo or E.problem or not E.route then return rows end
    local list = W.Shopping(E.route)
    local function add(id, title, items, trailing)
        if #items > 0 then rows[#rows + 1] = { id = id, title = title, separator = true } end
        for _, n in ipairs(items) do
            rows[#rows + 1] = { id = id .. n.ref, glyph = A.itemIcon(n.ref) or "Interface\\Icons\\INV_Misc_QuestionMark", title = W.Item(n.ref), detail = W.Use(n), trailing = trailing(n) }
        end
    end
    local function count(n) return L["%d of %d"]:format(math.min(n.bags, n.count), n.count) end
    add("bank", L["Take from your bank"], list.bank, function(n) return amber(L["%d in your bank"]:format(n.bank)) end)
    local title = L["Buy at the auction house, craft or gather"]
    if list.market then title = L["%s · %s · stop %d"]:format(title, W.Place(list.market), list.market.number) end
    add("buy", title, list.buy, function(n) return amber(n.bank > 0 and L["%s, %d in your bank"]:format(count(n), n.bank) or count(n)) end)
    if list.gold then
        local n = list.gold
        rows[#rows + 1] = { id = "gold", title = L["Gold"], separator = true }
        rows[#rows + 1] = { id = "coins", glyph = GLYPH.Gold, title = L["%d gold"]:format(math.ceil(n.count / 10000)), detail = W.Use(n),
            trailing = n.bags >= n.count and green(L["Ready"]) or amber(L["You have %d"]:format(coins(n.bags))) }
    end
    add("ready", L["Ready in your bags"], list.ready, function(n) return green(count(n)) end)
    return rows
end
-- The header: what is missing, and before which stop.
local function shopText()
    local list = W.Shopping(E.route)
    -- Items that can stand in for each other are one thing to get.
    local function things(rows)
        local n, choice = 0, 0
        for _, row in ipairs(rows) do if row.choice then choice = 1 else n = n + 1 end end
        return n + choice
    end
    local buy, bank, purse = things(list.buy), things(list.bank), list.gold
    local poor = purse and purse.bags < purse.count
    if buy + bank + #list.ready == 0 and not purse then return L["Shopping list"], L["Your route needs no items or gold."] end
    local parts, line = {}, nil
    if buy > 0 then parts[1] = buy == 1 and L["1 thing to buy"] or L["%d things to buy"]:format(buy) end
    if bank > 0 then parts[#parts + 1] = L["%d in your bank"]:format(bank) end
    if #parts == 0 and poor then parts[1] = L["Not enough gold"] end
    if #parts == 0 then line = green(L["Ready to leave town"])
    elseif list.before then line = amber(L["Get it before stop %d"]:format(list.before)) end
    if purse then
        local text = L["%d gold needed, you have %d"]:format(math.ceil(purse.count / 10000), coins(purse.bags))
        text = poor and amber(text) or text
        line = line and line .. " · " .. text or text
    end
    return #parts > 0 and table.concat(parts, ", ") or L["You have everything"], line or amber(L["Not needed on the route yet"])
end

-- The best gear: what can drop on the route comes first, what the player has folds away at the end.
local GROUPS = {
    { "route", L["Can drop on your route"], function(p) return p.from == "drop" and p.stop end },
    { "other", L["Drops in other dungeons"], function(p) return p.from == "drop" end },
    { "quest", L["Quests"], function(p) return p.from == "quest" or p.from == "set" end },
    { "buy", L["Buy or craft"], function(p) return p.from == "buy" or p.from == "craft" or p.from == "world" end },
    { "fame", L["Reputation and PvP"], function() return true end },
}
local function gearRows()
    local rows, lists, got = {}, {}, {}
    if U.demo then return rows end
    for _, p in ipairs(ns.Gear.Pieces()) do
        local row = { id = "p" .. p.item, glyph = A.itemIcon(p.item) or "Interface\\Icons\\INV_Misc_QuestionMark", title = W.Item(p.item), detail = dim(L["%s · %s"]:format(SLOT[p.slot], W.Origin(p))), stop = p.stop or 0 }
        if p.have then row.trailing, row.detail = green(L["Done"]), dim(SLOT[p.slot]); got[#got + 1] = row
        else
            if p.run then row.id, row.trailing = "gearoff:" .. p.item, link(L["Remove the run"])
                if p.stop then row.detail = row.detail .. dim(" · " .. L["stop %d"]:format(p.stop)) end
            elseif p.stop then row.trailing = L["stop %d"]:format(p.stop)
            elseif p.from == "drop" and ns.Gear.Reachable(p) and E.route and profile().where ~= "outside" then row.id, row.trailing = "gearon:" .. p.item, link(L["Add 1 run"])
            elseif p.gone then row.trailing = dim(L["Quest already done"]) end
            for i, g in ipairs(GROUPS) do if g[3](p) then lists[i] = lists[i] or {}; table.insert(lists[i], row); break end end
        end
    end
    for i, g in ipairs(GROUPS) do
        if lists[i] then
            rows[#rows + 1] = { id = g[1], title = g[2], separator = true }
            if i == 1 then
                for n, row in ipairs(lists[i]) do row.nth = n end
                table.sort(lists[i], function(a, b) if a.stop ~= b.stop then return a.stop < b.stop end return a.nth < b.nth end)
            end
            for _, row in ipairs(lists[i]) do row.stop, row.nth = nil, nil; rows[#rows + 1] = row end
        end
    end
    if got[1] then
        rows[#rows + 1] = { id = "got", title = L["You have these"], separator = true, quiet = true }
        for _, row in ipairs(got) do row.stop = nil; rows[#rows + 1] = row end
    end
    return rows
end

-- With U.query only the steps that have that text, and the goals they belong to.
local function doneRows()
    local query = U.tab == "done" and U.query and U.query:lower() or ""
    local rows, total, counted = {}, 0, {}
    if E.problem or not E.goals then return rows, total end
    for _, goal in ipairs(E.goals) do
        local all, list, seen = 0, {}, {}
        for _, s in ipairs(goal.order) do
            if s.type ~= "Spacer" and s.type ~= "End" and s.type ~= "Level" and not s.tool and not seen[s.same] then
                seen[s.same] = true; all = all + 1
                if E.done[s.id] then
                    list[#list + 1] = s
                    if not counted[s.same] then counted[s.same] = true; total = total + 1 end
                end
            end
        end
        if #list > 0 then
            local head = L["%s · %d of %d"]:format(W.Goal(goal.entry), #list, all)
            local whole, open = query == "" or head:lower():find(query, 1, true), false
            for _, s in ipairs(list) do
                local title, detail = W.Step(s), s.place and W.Place(s) or s.where
                if whole or title:lower():find(query, 1, true) or detail and detail:lower():find(query, 1, true) then
                    if not open then open = true; rows[#rows + 1] = { id = goal.key, title = head, separator = true } end
                    rows[#rows + 1] = { id = goal.key .. s.id, title = title, detail = detail, trailing = L["Done"] }
                end
            end
        end
    end
    return rows, total
end

-- Keys and optional chains are checkboxes. Dungeons and raids are picture cards.
local KINDS = { { "key", L["Keys"] }, { "extra", L["Optional, off by default"] } }
local function goalItems()
    local items = {}
    for _, kind in ipairs(KINDS) do
        items[#items + 1] = { heading = kind[2], rule = true }
        for _, e in ipairs(ns.Instances) do
            if e.kind == kind[1] and e.open ~= false then
                items[#items + 1] = { kind = "check", title = W.Goal(e), help = L["Level %s"]:format(e.levels), fieldKey = "goal." .. e.key, scope = function() return ns.db:GetCurrentProfile() end,
                    get = function() return E.Enabled(e) end, set = function(on) E.SetEnabled(e.key, on) end }
            end
        end
    end
    return items
end

local GROUPS = { { "dungeon", L["Dungeons"] }, { "raid", L["Raids"] } }
local GAP, SHAPE = 10, 9 / 16
-- What a card says: its state ("off", "done", "next" or "on"), the line on its quests, and the progress for the bar.
function U.CardOf(e)
    local route, goal, p = not E.problem and not U.demo and E.route or nil, nil, nil
    -- Counted once for each route and its progress: a window that is resized draws many times.
    if not U.counted or U.counted.route ~= route or U.counted.done ~= E.done then U.counted = { route = route, done = E.done, by = {} } end
    for _, g in ipairs(route and E.goals or {}) do if g.key == e.key then goal = g end end
    if goal then p = U.counted.by[e.key] or W.Progress(goal, route); U.counted.by[e.key] = p end
    local quests = route and L["No quests known"] or ""
    if p and p.all > 0 then quests = L["%d of %d quests"]:format(p.done, p.all) end
    if e.wings then
        local wings = #e.wings == 2 and L["2 sides"] or L["%d wings"]:format(#e.wings)
        quests = quests == "" and wings or quests .. " · " .. wings
    end
    local state = "on"
    if not E.Enabled(e) then state = "off"
    elseif p and p.all > 0 and ns.Chains.Complete(goal, E.done) then state = "done"
    else
        for _, stop in ipairs(route and route.stops or {}) do
            local at = stop.place.instance
            if at then if (at.of or at).key == e.key then state = "next" end; break end
        end
    end
    return state, quests, p
end
local STATE = { on = gold(L["On"]), off = L["Off"], done = green(L["Done"]), next = gold(L["Next on your route"]) }

local function newGoalCard(body, e)
    -- No style of its own: the panel takes the window's theme.
    local f, surface = lib(17, "NewPanel").NewPanel(body, ns.Dress({}).rgb)
    local c = { frame = f, surface = surface, entry = e }
    -- LibThatThat has no card with a picture: the panel is its own, the picture lies on it.
    c.picture = f:CreateTexture(nil, "ARTWORK"); c.picture:SetPoint("TOPLEFT", 1, -1)
    c.picture:SetTexture("Interface\\AddOns\\AttuneEndgame\\Images\\Cards\\" .. e.key)
    c.state = label(f, "GameFontHighlightSmall", 0.75, 0.75, 0.75); c.state:SetPoint("TOPLEFT", 10, -8)
    c.shade = f:CreateTexture(nil, "ARTWORK", nil, 2); c.shade:SetColorTexture(0, 0, 0, 0.85)
    c.shade:SetPoint("TOPLEFT", 5, -5)
    c.name = label(f, "GameFontHighlight", 1, 1, 1); c.name:SetText(W.Goal(e))
    c.level = label(f, "GameFontHighlightSmall", 0.67, 0.67, 0.67); c.level:SetText(L["Level %s"]:format(e.levels))
    c.quests = label(f, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
    c.bar = newBar(f)
    c.button = CreateFrame("Button", nil, f); c.button:SetAllPoints()
    c.glow = c.button:CreateTexture(nil, "HIGHLIGHT"); c.glow:SetAllPoints(); c.glow:SetColorTexture(1, 0.82, 0, 0.1)
    c.button:SetScript("OnClick", function() E.SetEnabled(e.key, not E.Enabled(e)); U.window.Refresh() end)
    -- Draws the card and says how high it wants to be. The name takes as much room as the highest one of its row.
    function c.Measure(width)
        for _, s in ipairs({ c.name, c.level, c.quests }) do s:SetWidth(width - 18) end
        return c.name:GetStringHeight()
    end
    function c.Draw(x, y, width, high)
        local state, quests, p = U.CardOf(e)
        local off, at = state == "off", (width - 2) * SHAPE + 8
        c.picture:SetSize(width - 2, (width - 2) * SHAPE)
        c.picture:SetDesaturated(off); c.picture:SetVertexColor(off and 0.45 or 1, off and 0.45 or 1, off and 0.45 or 1)
        c.state:SetText(STATE[state]); c.shade:SetSize(c.state:GetStringWidth() + 10, c.state:GetStringHeight() + 6); c.quests:SetText(quests)
        c.name:SetTextColor(off and 0.55 or 1, off and 0.55 or 1, off and 0.55 or 1)
        c.name:ClearAllPoints(); c.name:SetPoint("TOPLEFT", 9, -at); at = at + high + 4
        c.level:ClearAllPoints(); c.level:SetPoint("TOPLEFT", 9, -at); at = at + c.level:GetStringHeight() + 2
        c.quests:ClearAllPoints(); c.quests:SetPoint("TOPLEFT", 9, -at); at = at + math.max(12, c.quests:GetStringHeight()) + 6
        c.bar.done:SetColorTexture(state == "done" and 0.37 or 0.85, state == "done" and 0.81 or 0.65, state == "done" and 0.48 or 0.18, 1)
        c.bar.Paint(width - 18, p or { all = 0, done = 0, log = 0 })
        c.bar:ClearAllPoints(); c.bar:SetPoint("TOPLEFT", 9, -at); at = at + 6 + 9
        f:ClearAllPoints(); f:SetPoint("TOPLEFT", x, -y); f:SetSize(width, at)
        return at
    end
    return c
end

local function drawGoalCards(body, width, y)
    if not U.goalCards then
        U.goalCards = {}
        for i, group in ipairs(GROUPS) do
            local g = { heading = assert(lib(17, "NewSectionHeading").NewSectionHeading(body)), count = label(body, "GameFontHighlightSmall", 0.67, 0.67, 0.67), closed = label(body, "GameFontHighlightSmall", 0.67, 0.67, 0.67), cards = {} }
            local shut = {}
            for _, e in ipairs(ns.Instances) do
                if e.kind == group[1] then
                    if e.open == false then shut[#shut + 1] = W.Goal(e) else g.cards[#g.cards + 1] = newGoalCard(body, e) end
                end
            end
            g.closed:SetText(#shut > 0 and L["Not open yet: %s. They join your route when they open."]:format(table.concat(shut, ", ")) or "")
            U.goalCards[i] = g
        end
        U.Look()
    end
    local columns = width >= 480 and 3 or 2
    local wide = math.floor((width - GAP * (columns - 1)) / columns)
    for i, g in ipairs(U.goalCards) do
        local on = 0
        for _, c in ipairs(g.cards) do if E.Enabled(c.entry) then on = on + 1 end end
        g.count:SetText(L["%d of %d on"]:format(on, #g.cards)); g.count:ClearAllPoints(); g.count:SetPoint("TOPRIGHT", 0, -y - 4)
        g.heading.frame:ClearAllPoints(); g.heading.frame:SetPoint("TOPLEFT", 0, -y)
        y = y + assert(g.heading.Render(width - g.count:GetStringWidth() - 10, GROUPS[i][2])) + 6
        for first = 1, #g.cards, columns do
            local high, tall = 0, 0
            for k = first, math.min(first + columns - 1, #g.cards) do high = math.max(high, g.cards[k].Measure(wide)) end
            for k = first, math.min(first + columns - 1, #g.cards) do tall = math.max(tall, g.cards[k].Draw((k - first) * (wide + GAP), y, wide, high)) end
            y = y + tall + GAP
        end
        g.closed:ClearAllPoints(); g.closed:SetPoint("TOPLEFT", 0, -y); g.closed:SetWidth(width)
        if g.closed:GetText() and g.closed:GetText() ~= "" then y = y + g.closed:GetStringHeight() + GAP end
        y = y + 4
    end
    return y
end
local function showGoalCards(on)
    for _, g in ipairs(U.goalCards or {}) do
        g.heading.frame:SetShown(on); g.count:SetShown(on); g.closed:SetShown(on)
        for _, c in ipairs(g.cards) do c.frame:SetShown(on) end
    end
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

local EMPTY = { shop = L["Nothing to buy or bring."], sheet = L["Nothing to prepare."], done = L["Nothing finished yet."], route = L["No stops left."], gear = L["There is no gear list for your class yet."] }
local SOURCE = { route = function() return finish(routeRows()) end, sheet = function() return finish(sheetRows(), "sheet") end,
    shop = function() return finish(shopRows(), "shop") end, done = function() return finish((doneRows())) end, gear = function() return finish(gearRows(), "gear") end }

local function pick(id)
    id = tostring(id)
    if id:match("^back:") then U.snoozed = nil; E.Wake(id:sub(6)); return end
    if id:match("^next:") then U.choices, U.open = nil, nil; E.Lead(id:sub(6)); U.window.Refresh(); return end
    -- A step: its details, with the button that marks it as done.
    local at, line = id:match("^s(%d+)%.(%d+)$")
    if at then
        local stop = not U.demo and U.Route() and U.Route().stops[tonumber(at)]
        local step = stop and select(5, W.Lines(stop))[tonumber(line)]
        if step then U.Details(step, stop) elseif stop == U.Route().stops[1] then U.Details() end
        U.window.Refresh()
        return
    end
    local what, faction = id:match("^(%a+):(%d+)$")
    if what == "helps" then U.helps = U.helps ~= faction and faction or nil; U.window.Refresh(); return end
    if what == "gearon" or what == "gearoff" then ns.Gear.Run(tonumber(faction), what == "gearon"); return end
    if what == "earn" or what == "unearn" then U.helps, U.open = nil, nil; E.Earn(tonumber(faction), what == "earn"); return end
    if U.heads[U.tab] and U.heads[U.tab][id] then U.folds[U.tab][id] = not U.folds[U.tab][id] or nil; U.window.Refresh(); return end
    local i, route = tonumber(id:match("^s(%d+)$")), U.Route()
    -- A row that does nothing is not left marked.
    if U.tab ~= "route" or not i or not route or not route.stops[i] then U.window.Refresh(); return end
    local _, open = opened()
    U.open = open ~= i and nameOf(route, i)
    U.window.Refresh()
end

U.Pick = pick

local function entryOf(key) for _, e in ipairs(ns.Instances) do if e.key == key then return e end end end

-- The table to choose which goal comes first ---------------------------------------------------------------

function U.Choose(key)
    U.open, U.picking = nil, nil
    E.Pin(key)
    U.Refresh()
end

-- Cards in rows of three, or two when there are four, as LibThatThat puts cards either in one row or in one column. The arguments are those of NewChoiceCards.
function U.CardRows(parent, entries, read, choose, multiple)
    local l = ns.LTTProvider(17, "NewChoiceCards")
    local out = { frame = CreateFrame("Frame", nil, parent), buttons = {} }
    local decks, n = {}, #entries == 4 and 2 or 3
    for from = 1, #entries, n do
        local deck = assert(l.NewChoiceCards(out.frame, { unpack(entries, from, math.min(from + n - 1, #entries)) }, read, choose, multiple, not multiple and { action = true } or nil))
        decks[#decks + 1] = deck
        for _, b in ipairs(deck.buttons) do out.buttons[#out.buttons + 1] = b end
    end
    function out.Refresh(width)
        local y = 0
        for _, deck in ipairs(decks) do
            deck.frame:ClearAllPoints(); deck.frame:SetPoint("TOPLEFT", 0, -y)
            y = y + deck.Refresh(width) + 8
        end
        out.frame:SetSize(width, y - 8)
        return y - 8
    end
    return out
end
-- The personas as cards. Choosing one sets up the route and takes a goal off the first place. Custom asks what the player wants.
function U.Personas(parent)
    local cards = {}
    for i, who in ipairs(ns.Personas.LIST) do cards[i] = { id = who.id, title = who.name, description = who.short } end
    return U.CardRows(parent, cards, function(id)
        local who = ns.Personas.Kept()
        return ns.db.char.pin == nil and who ~= nil and who.id == id
    end, function(id)
        U.open, U.picking = nil, nil
        if ns.Personas.Find(id).custom then return ns.Intro.Open(id) end
        ns.Personas.Choose(id)
    end)
end

local STATS = L["%d of %d quests done · %d in log"]
local KIND = { key = L["Key"], dungeon = L["Dungeon"], raid = L["Attunement"], extra = L["Optional"] }
local COLUMNS = { { id = "goal", title = L["Goal"], weight = 3, sortable = true }, { id = "quests", title = L["Quests"], weight = 3.6, sortable = true },
    { id = "left", title = L["Travel left"], weight = 1.8, sortable = true }, { id = "status", title = L["Status"], weight = 2.9, sortable = true } }
function U.GoalRows()
    local rows, route = {}, E.route
    local function add(goal, dead)
        local e = goal.entry
        if #goal.order == 0 or ns.Chains.Complete(goal, E.done) or U.kind ~= "all" and U.kind ~= e.kind then return end
        local p = W.Progress(goal, route)
        local head, more, kind
        if dead then head, kind = dead, "wait" else head, more, kind = W.Status(goal, route, p) end
        local count = STATS:format(p.done, p.all, p.log)
        local time, stops = W.Left(p)
        local off = dead or p.stops == 0 and kind == "wait"
        rows[#rows + 1] = { id = goal.key, p = p, name = W.Goal(e), what = KIND[e.kind], count = count, head = TINT[kind](head), more = more,
            time = time, stops = stops, off = off and true or false,
            by = { goal = W.Goal(e), quests = p.all > 0 and (p.done + p.log) / p.all or 0, left = p.secs + (p.cut and 1e6 or 0), status = (kind == "ready" and 0 or kind == "open" and 1 or kind == "later" and 2 or 3) * 1000 + (p.left or p.collect) },
            tip = W.Goal(e) .. "\n" .. count .. "\n" .. head .. (more and ": " .. more or ""), disabledReason = off and (more or head) or nil }
    end
    for _, goal in ipairs(E.goals or {}) do
        if E.Enabled(goal.entry) then
            add(goal, goal.entry.open == false and L["Not open yet"] or ns.db.profile.show[goal.class] == false and goal.key ~= ns.db.char.pin and L["Hidden by your filters"] or nil)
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

-- The header card: the same on every screen. Its title switches the goal or the dungeon, its lower edge is the bar.
local FILTERS = { { "show.attunements", L["Attunements"] }, { "show.dungeon-quests", L["Dungeon quests"] }, { "show.raid-quests", L["Raid quests"] } }
local WHERE = { { "both", L["Everywhere"] }, { "outside", L["Outside dungeons and raids only"] }, { "inside", L["Inside dungeons and raids only"] } }

-- What the filters hide, one entry for each filter that is on.
local function hiding()
    local out = {}
    for _, f in ipairs(FILTERS) do if not ns.Settings.Get(f[1]) then out[#out + 1] = L["%s hidden"]:format(f[2]) end end
    for _, w in ipairs(WHERE) do if w[1] ~= "both" and w[1] == profile().where then out[#out + 1] = w[2] end end
    return out
end
-- A click outside an open menu closes it. Its button does that itself: closed here, the click would open it again.
local function closeOutside(m, anchor)
    local watch = CreateFrame("Frame")
    watch:SetScript("OnEvent", function()
        if not m.frame:IsMouseOver() and not anchor():IsMouseOver() then m.Close() end
    end)
    m.frame:HookScript("OnShow", function() watch:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    m.frame:HookScript("OnHide", function() watch:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
end
local function menu()
    local l = lib(15, "NewActionMenu")
    if l and not U.menu then U.menu = assert(l.NewActionMenu(U.window.frame)); closeOutside(U.menu, function() return U.menuAt end); U.Look() end
    return U.menu
end
-- A second click on its button closes a menu.
local function openMenu(anchor, ...)
    if U.menu.frame:IsShown() and U.menuAt == anchor then return U.menu.Close() end
    U.menuAt = anchor
    U.menu.Open(anchor, ...)
end
local function openFilters()
    local entries, who, kept = {}, ns.Personas.Current(), ns.Personas.Kept()
    -- The first entry of a group carries its heading.
    local head = not who and L["Persona"] or (kept and L["Persona: %s"] or L["Persona: %s, changed by you"]):format(who.name)
    if who and not kept then entries[1] = { id = "persona.back", title = L["Go back to %s"]:format(who.name), section = head } end
    entries[#entries + 1] = { id = "persona.choose", title = who and L["Choose another persona..."] or L["Choose a persona..."], section = #entries == 0 and head or nil }
    for i, f in ipairs(FILTERS) do entries[#entries + 1] = { id = f[1], title = f[2], section = i == 1 and L["Show"] or nil, mark = "check", checked = function() return ns.Settings.Get(f[1]) end } end
    for i, w in ipairs(WHERE) do entries[#entries + 1] = { id = w[1], title = w[2], section = i == 1 and L["Where"] or nil, mark = "radio", checked = function() return profile().where == w[1] end } end
    if not menu() then return end
    -- It stays open, so several filters are set in one go.
    openMenu(U.filter.frame, entries, function(id)
        U.open = nil
        if id == "persona.back" then U.menu.Close(); return ns.Personas.Choose(who.id) end
        if id == "persona.choose" then U.menu.Close(); return ns.Intro.Open() end
        if id:find("^show%.") then ns.Settings.Set(id, not ns.Settings.Get(id)) else ns.Settings.Set("show.where", id) end
        -- The heading says whether the filters are still the persona's own.
        if ns.Personas.Kept() ~= kept then U.menu.Close(); openFilters() end
    end, 260, true)
end
local function openRuns()
    local entries, _, now = {}, checked()
    local section
    local function add(id, title, stop)
        local _, short, kind = W.Prep(E.route, stop)
        entries[#entries + 1] = { id = id, title = L["%s · %s"]:format(title, PREP[kind](short)), mark = "radio", checked = id == now, section = section }
        section = nil
    end
    section = L["On your route"]
    for i, s in ipairs(E.route.stops) do
        if s.place.instance then add(nameOf(E.route, i), L["%s · stop %d"]:format(s.place.name, s.number), s) end
    end
    section = L["Other dungeons and raids"]
    for _, e in ipairs(others()) do add("in:" .. e.key, W.Goal(e), W.Visit(E.route, e)) end
    if #entries > 0 and menu() then openMenu(U.pick.frame, entries, function(id) U.sheet = id; U.window.Refresh() end, 380) end
end

local function newCard(body)
    local l = lib(17, "NewControl", "NewPanel", "NewStatus", "NewDataTable", "NewChoiceCards")
    local dress = ns.Dress {}
    local card, surface = l.NewPanel(body, dress.rgb, dress.style)
    local function control(o) return assert(l.NewControl(card, o)) end
    U.card, U.cardSurface = card, surface
    U.pick = control { kind = "button", title = L["Fastest route"], width = 200, minWidth = 60, indicator = true, align = "left", emphasis = "quiet",
        disabled = function() if U.demo or U.Message() and (U.tab ~= "sheet" or E.problem or not E.route) then return L["There is no route yet."] end end,
        run = function() if U.tab == "sheet" then openRuns() else U.picking = true; U.window.Refresh() end end }
    U.head = label(card, "GameFontNormal", 1, 0.82, 0)
    U.clear = control { kind = "button", title = L["Clear"], tip = L["No goal comes before the others"], width = 64, minWidth = 50, run = function() U.Choose(nil) end }
    U.time = control { kind = "dropdown", width = 150, choices = { { id = "0", title = L["No travel limit"] }, { id = "60", title = L["1 hour"] },
        { id = "120", title = L["2 hours"] }, { id = "180", title = L["3 hours"] } },
        get = function() return tostring((E.budget or 0) / 60) end,
        format = function() return E.budget and L["%s travel"]:format(W.Time(E.budget)) or L["No travel limit"] end, set = function(id) E.Budget(id ~= "0" and tonumber(id) or nil) end }
    if U.time.menu then closeOutside(U.time.menu, function() return U.time.frame end) end
    U.filter = control { kind = "button", title = L["Filters"], width = 104, minWidth = 60, indicator = true, selected = function() return E.Filtered() end, run = openFilters }
    U.lead = control { kind = "button", title = L["Put this first on my route"], width = 200, minWidth = 60, accent = { 0.85, 0.65, 0.18 },
        disabled = function() if U.leads and ns.db.char.pin == U.leads then return L["This is first on your route."] end end,
        run = function() if U.leads then if not E.Enabled(entryOf(U.leads)) then E.SetEnabled(U.leads, true) end; U.Choose(U.leads) end end }
    local builds = {}
    for _, id in ipairs(ns.Gear.Lists() and ns.Gear.Lists().order or {}) do builds[#builds + 1] = { id = id, title = W.BUILD[id] } end
    if builds[1] then U.build = control { kind = "dropdown", width = 170, choices = builds, get = function() return (ns.Gear.Choice()) end, set = function(id) ns.Gear.Choose("build", id) end } end
    U.list = control { kind = "dropdown", width = 150, choices = { { id = "easy", title = L["Easier to get"] }, { id = "best", title = L["Best before raids"] } },
        get = function() return select(2, ns.Gear.Choice()) end, set = function(id) ns.Gear.Choose("list", id) end }
    for _, c in ipairs({ U.list, U.build }) do if c.menu then closeOutside(c.menu, function() return c.frame end) end end
    U.back = control { kind = "button", title = L["Back"], width = 64, minWidth = 50, run = function() U.picking = nil; U.window.Refresh() end }
    U.orders = U.Personas(body)
    U.orGoal = label(body, "GameFontNormalSmall", 0.85, 0.7, 0.35)
    U.orGoal:SetText(L["Or target one goal: a dungeon is entered with all its quests"])
    U.kindBar = control { kind = "segments", choices = { { id = "all", title = L["All"] }, { id = "raid", title = L["Attunements"] }, { id = "key", title = L["Keys"] },
        { id = "dungeon", title = L["Dungeons"] }, { id = "extra", title = L["Optional"] } }, get = function() return U.kind end, set = function(id) U.kind = id; U.window.Refresh() end }
    U.search = control { kind = "search", width = 200, tip = L["Search completed steps"], get = function() return U.query or "" end, set = function(text) U.query = text; U.window.Refresh() end }
    U.sum = label(card, "GameFontHighlightSmall", 0.75, 0.75, 0.75)
    U.bar = newBar(card)
    U.trace = assert(l.NewStatus(body))
    U.room = assert(l.NewStatus(body))
    U.next = assert(l.NewStatus(body))
    U.goalTable = assert(l.NewDataTable(body, { columns = COLUMNS, rowHeight = 38, rowSeparator = true, empty = L["No goals of this kind."], bind = bind,
        select = function(id) U.Choose(id) end, selected = function() return ns.db.char.pin end,
        sorted = function() return U.sort[1], U.sort[2] end, sort = function(id, dir) U.sort = { id, dir }; U.window.Refresh() end }))
    U.Look()
end

-- What the card says on this screen: title, true when the title is a button, the line below, and the counts for the bar.
local function cardText(screen)
    local problem, more = U.Message()
    problem = problem and (more and problem .. " " .. more or problem)
    if screen == "table" then return L["What comes first?"] end
    if screen == "goals" then
        local on, all = 0, 0
        for _, e in ipairs(ns.Instances) do if e.open ~= false then all = all + 1; if E.Enabled(e) then on = on + 1 end end end
        return L["Goals"], false, L["%d of %d goals turned on"]:format(on, all) .. " · " .. L["Click a card to turn it on or off."]
    end
    if screen == "done" then
        return L["Completed"], false, E.problem and L["Progress is unavailable while Attune cannot be read. Nothing was lost."]
            or L["%d steps finished, including those from before you installed the addon."]:format((select(2, doneRows())))
    end
    if screen == "shop" then
        if U.demo or E.problem or not E.route then return L["Shopping list"], false, problem or "" end
        local head, line = shopText()
        return head, false, line
    end
    if screen == "gear" then
        local all, have = ns.Gear.Pieces(), 0
        for _, p in ipairs(all) do if p.have then have = have + 1 end end
        return #all > 0 and L["%d of %d pieces"]:format(have, #all) or L["Gear"], false, problem or L["A piece that does not drop never holds up your route."]
    end
    if screen == "sheet" then
        -- Also without a stop on the route: any dungeon can be looked up.
        local run = not E.problem and not U.demo and E.route and checked()
        U.leads = nil
        if not run then return L["Dungeon checklist"], false, problem or L["No dungeon on your route."] end
        local entry = run.place.instance
        local text, _, kind = W.Prep(E.route, run)
        for _, g in ipairs(E.goals or {}) do if g.key == (entry.of or entry).key and #g.order > 0 and not ns.Chains.Complete(g, E.done) then U.leads = g.key end end
        local line = dim(run.number and L["Stop %d on your route"]:format(run.number) or absent(run))
        if run.number and W.Run(run) then line = line .. dim(" · " .. W.Run(run)) end
        if kind ~= "done" then line = line .. " · " .. amber(L["Needs a group"]) end
        -- One in the group is enough, so it does not hold the player up.
        for _, a in ipairs(kind ~= "done" and W.Access(entry) or {}) do if not a.own and not a.have then line = line .. " · " .. amber(L["%s missing"]:format(a.title)) end end
        return run.place.name, true, PREP[kind](text) .. "\n" .. line
    end
    local goal, p = U.First()
    local name = goal and L["%s first"]:format(W.Goal(goal.entry)) or W.Lead()
    if problem then return name, true, problem end
    local route, lines = U.Route(), {}
    if goal then lines[1] = STATS:format(p.done, p.all, p.log) .. " · " .. state(goal, p) .. (p.stops > 0 and " · " .. L["%s of travel"]:format((W.Left(p))) or "") end
    if E.budget and not U.demo then
        local fit = 0
        for _, s in ipairs(route.stops) do if s.beyond then break end; fit = fit + 1 end
        lines[#lines + 1] = fit > 0 and gold(L["%d of %d stops fit in %s of travel"]:format(fit, #route.stops, W.Time(E.budget)))
            or gold(L["No stop fits in %s of travel"]:format(W.Time(E.budget)))
    elseif not goal then
        local text = L["%d stops · about %s of travel"]:format(#route.stops, W.Time(route.seconds))
        lines[1] = route.more and L["The first %s"]:format(text) .. " " .. L["· more after that"] or text
    end
    if route.stranded then lines[#lines + 1] = amber(L["More stops are across the sea. Boats and zeppelins are off."]) end
    if not U.demo and E.lost_inn then lines[#lines + 1] = amber(L["Your hearthstone is not used yet: the place of %s is not known. Visit it once."]:format(E.lost_inn)) end
    if U.FlightNote() then lines[#lines + 1] = amber(U.FlightNote()) end
    return name, true, table.concat(lines, "\n"), p
end

-- Draws the card at y and returns where the content starts.
local function drawCard(body, width, y, screen)
    if not U.card then newCard(body) end
    local title, button, text, p = cardText(screen)
    for _, c in ipairs({ U.pick, U.clear, U.lead, U.time, U.filter, U.back, U.kindBar, U.trace, U.room, U.next, U.orders, U.list, U.build }) do c.frame:Hide() end
    -- Hiding a search box takes the cursor out of it, and every letter draws the card again.
    U.search.frame:SetShown(screen == "done")
    local left, right, top = 8, 8, -7
    local function put(c, w, side)
        w = math.max(24, w)
        c.Refresh(w); c.frame:ClearAllPoints(); c.frame:Show()
        if side == "left" then c.frame:SetPoint("TOPLEFT", U.card, "TOPLEFT", left, top); left = left + w + 6
        else c.frame:SetPoint("TOPRIGHT", U.card, "TOPRIGHT", -right, top); right = right + w + 6 end
    end
    local goal = screen == "route" and U.First()
    -- In a narrow window the buttons on the right get a row of their own.
    local function buttons()
        if not U.demo then
            -- What a persona hides was chosen with it: the title names the persona.
            local n = ns.Personas.Kept() and 0 or #hiding()
            U.filter.SetText(n > 0 and L["Filters (%d)"]:format(n) or L["Filters"])
            put(U.filter, 104)
        end
        put(U.time, 150)
    end
    if screen == "sheet" then
        function buttons()
            U.lead.SetText(ns.db.char.pin == U.leads and L["First on your route"] or L["Put this first on my route"])
            put(U.lead, 200)
        end
    end
    if screen == "gear" then function buttons() put(U.list, 150); put(U.build, 170) end end
    local two = screen == "route" or screen == "sheet" and U.leads ~= nil or screen == "gear" and ns.Gear.Lists() ~= nil
    local narrow = two and width < 460
    if two and not narrow then buttons() elseif screen == "table" then put(U.back, 64, "left") elseif screen == "done" then put(U.search, math.min(200, width / 2)) end
    U.head:SetShown(not button)
    U.head:SetText(title)
    if button then
        local room = width - left - right - (goal and 70 or 0)
        U.pick.SetText(U.Names(gold(title)))
        put(U.pick, math.min(room, U.head:GetStringWidth() + 48), "left")
        if goal then put(U.clear, 64, "left") end
    else U.head:ClearAllPoints(); U.head:SetPoint("TOPLEFT", U.card, "TOPLEFT", left + 4, top - 8) end
    if narrow then top, right = top - 34, 8; buttons() end
    top = top - 34
    local height
    U.sum:SetShown(screen ~= "table")
    if screen == "table" then
        U.kindBar.Refresh(math.min(width - 16, 540)); U.kindBar.frame:Show()
        U.kindBar.frame:ClearAllPoints(); U.kindBar.frame:SetPoint("TOPLEFT", U.card, "TOPLEFT", 8, top)
        height = -top + U.kindBar.frame:GetHeight() + 7
    else
        U.sum:ClearAllPoints(); U.sum:SetPoint("TOPLEFT", U.card, "TOPLEFT", 12, top); U.sum:SetWidth(width - 24); U.sum:SetText(text)
        height = -top + U.sum:GetStringHeight() + (p and 17 or 11)
    end
    height = math.max(66, height)
    U.card:ClearAllPoints(); U.card:SetPoint("TOPLEFT", 0, -y); U.card:SetSize(width, height)
    U.bar:SetShown(p ~= nil)
    if p then U.bar:ClearAllPoints(); U.bar:SetPoint("BOTTOMLEFT", U.card, "BOTTOMLEFT", 1, 1); U.bar.Paint(width - 2, p) end
    y = y + height + 8
    local prefix, text, caption, act = U.Next()
    if screen == "route" and prefix then
        local tall = assert(U.next.Render(width, "info", prefix, text, caption, act))
        U.next.frame:ClearAllPoints(); U.next.frame:SetPoint("TOPLEFT", 0, -y); U.next.frame:Show()
        y = y + tall + 8
    end
    if screen == "route" and U.Crowded() then
        local note, more = W.Full(E.route)
        local log, n = E.route.log, #W.Spare()
        local caption = n > 0 and (U.spare and L["Hide quests"] or n == 1 and L["Show 1 quest not on your route"] or L["Show %d quests not on your route"]:format(n)) or nil
        local tall = assert(U.room.Render(width, "warning", (log.have >= log.max and L["Quest log full: %d of %d"] or L["Quest log: %d of %d"]):format(log.have, log.max), more or note or L["Without the quests that are not on your route, it can be shorter."],
            caption, caption and function() U.spare = not U.spare; U.window.Refresh() end))
        U.room.frame:ClearAllPoints(); U.room.frame:SetPoint("TOPLEFT", 0, -y); U.room.frame:Show()
        y = y + tall + 8
    else U.spare = nil end
    local off = screen == "route" and not U.demo and not ns.Personas.Kept() and hiding() or {}
    if #off > 0 then
        if E.route and E.route.hidden > 0 then off[#off + 1] = L["%d steps not shown"]:format(E.route.hidden) end
        local tall = assert(U.trace.Render(width, "info", L["Filters"], table.concat(off, " · "), L["Show all"], function() E.ShowAll() end))
        U.trace.frame:ClearAllPoints(); U.trace.frame:SetPoint("TOPLEFT", 0, -y); U.trace.frame:Show()
        y = y + tall + 8
    end
    return y
end

local function chosen() if U.tab == "route" and not U.picking and not U.demo then return (opened()) end end
local HOURS = { 1, 4, 8, 24 }
local function hours(n) return n == 1 and L["1 hour"] or L["%d hours"]:format(n) end
local function snooze()
    local stop = chosen()
    if not stop or not menu() then return end
    local entries = {}
    for i, n in ipairs(HOURS) do entries[i] = { id = tostring(n), title = hours(n) } end
    openMenu(U.snooze.frame, entries, function(id)
        U.open, U.snoozed = nil, stop.key
        E.Snooze(stop, tonumber(id) * 3600, W.Title(stop))
    end, 180)
end

local function render(body, width, _, height)
    local l = lib(17, "NewControl", "NewTracker", "NewForm")
    if not U.tabs then
        local choices = { { id = "route", title = L["Route"] }, { id = "sheet", title = L["Dungeon checklist"] }, { id = "shop", title = L["Shopping list"] },
            { id = "goals", title = L["Goals"] }, { id = "done", title = L["Completed"] } }
        if ns.Gear.Lists() then table.insert(choices, 4, { id = "gear", title = L["Gear"] }) end
        U.tabs = assert(l.NewControl(body, { kind = "tabs", tabStyle = "underline", choices = choices, get = function() return U.tab end, set = function(id)
                -- The checklist opens at the dungeon stop that is open on the Route tab, or at the next one.
                local stop, i = opened()
                if id == "sheet" and U.tab == "route" then U.sheet = stop and stop.place.instance and not U.demo and nameOf(E.route, i) or nil end
                U.tab, U.picking = id, nil; U.window.Refresh(); ns.Intro.Follow()
            end }))
        U.tabs.frame:SetPoint("TOPLEFT")
        U.gates = label(body, "GameFontHighlightSmall", 0.67, 0.67, 0.67)
        U.lists = {}
        for id, rows in pairs(SOURCE) do
            U.lists[id] = assert(l.NewTracker(body, { items = rows, search = false, rowHeight = 34, empty = EMPTY[id], select = pick,
                selected = function() local _, i = opened(); return id == "route" and i and "s" .. i or nil end,
                expand = id ~= "done" and pick or nil, expandIcon = "chevron" }))
        end
        U.goals = assert(l.NewForm(body, goalItems(), function() U.window.Refresh() end, { headings = "rule" }))
        U.snooze = assert(l.NewControl(body, { kind = "button", title = L["Snooze..."], width = 110, disabled = function() if not chosen() then return L["Open a stop on the Route tab."] end end, run = snooze }))
        U.show = assert(l.NewControl(body, { kind = "button", title = L["Show tracker"], width = 130, run = function() if small() == "hide" then U.peek = true end; ns.Settings.Set("tracker", true) end }))
    end
    local screen = U.tab == "route" and U.picking and not U.demo and not U.Message() and "table" or U.tab
    U.tabs.Refresh(width)
    local y = drawCard(body, width, U.tabs.frame:GetHeight() + 8, screen)
    for id, list in pairs(U.lists) do list.frame:SetShown(id == screen) end
    U.goalTable.frame:SetShown(screen == "table"); U.orGoal:SetShown(screen == "table")
    if screen == "table" then
        U.orders.frame:ClearAllPoints(); U.orders.frame:SetPoint("TOPLEFT", 0, -y); U.orders.frame:Show()
        y = y + U.orders.Refresh(width) + 8
        U.orGoal:ClearAllPoints(); U.orGoal:SetPoint("TOPLEFT", 4, -y)
        y = y + U.orGoal:GetStringHeight() + 6
    end
    showGoalCards(screen == "goals")
    U.goals.frame:SetShown(screen == "goals"); U.gates:SetShown(screen == "goals")
    U.snooze.frame:SetShown(screen == "route")
    U.show.frame:SetShown(screen == "route" and (not profile().tracker or small() == "hide"))
    if screen == "goals" then
        y = drawGoalCards(body, width, y)
        U.goals.frame:ClearAllPoints(); U.goals.frame:SetPoint("TOPLEFT", 0, -y)
        y = y + U.goals.Refresh(width) + 10
        U.gates:ClearAllPoints(); U.gates:SetPoint("TOPLEFT", 0, -y); U.gates:SetWidth(width); U.gates:SetText(gateText())
        return y + U.gates:GetStringHeight() + 8
    end
    -- Only the route has something at the bottom: Snooze, and Show tracker while it is closed.
    local room = math.max(140, (height or 420) - y - (screen == "route" and 40 or 4))
    if screen == "table" then
        U.goalTable.frame:ClearAllPoints(); U.goalTable.frame:SetPoint("TOPLEFT", 0, -y)
        assert(U.goalTable.Render(U.GoalRows(), width, room))
        return y + room
    end
    local list = U.lists[screen]
    list.frame:ClearAllPoints(); list.frame:SetPoint("TOPLEFT", 0, -y)
    assert(list.Refresh(width, room))
    y = y + room
    if screen == "route" then
        U.snooze.Refresh(110); U.snooze.frame:ClearAllPoints(); U.snooze.frame:SetPoint("TOPRIGHT", 0, -y - 6)
        U.show.Refresh(130); U.show.frame:ClearAllPoints(); U.show.frame:SetPoint("TOPLEFT", 0, -y - 6)
        y = y + 36
    end
    return y
end

function U.Window()
    if U.window then return U.window end
    local l = lib(17, "NewWindow")
    if not l then return end
    U.fresh = true
    U.window = assert(l.NewWindow(ns.Glyphs(ns.Dress { title = L["Attune Endgame"], width = U.SIZE.route[1], height = U.SIZE.route[2], render = render }, settings)))
    U.cog = U.window.controls and U.window.controls.buttons.settings or oldGear(l, U.window.frame)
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
-- The shopping list shows the purse, which changes more often than the route.
function U.Coins()
    if U.tab == "shop" and U.window and U.window.frame:IsShown() then U.window.Refresh() end
end
function U.CoverWindow()
    if U.window and U.window.frame:IsShown() then U.Cover("route", U.window.body, U.Waiting() and (U.tab == "route" or U.tab == "sheet" or U.tab == "shop")) end
end
-- The game sets its final scale after login. Places worked out before that would be wrong.
function U.Rescaled()
    if not U.ready then return end
    U.SettleAll(); U.DrawTracker()
end
-- The details of one step ---------------------------------------------------------------------------------

-- The step the tracker is at, and its stop.
function U.Current()
    local stop = not U.Message() and U.Route() and U.Route().stops[1]
    if not stop then return end
    local lines, _, at = W.Lines(stop)
    return U.Record(stop, at), stop, lines[at]
end
-- What a line of a stop is about: its step, or a record of the walk or ride it names, with what follows it.
function U.Record(stop, line)
    local lines, _, _, _, of = W.Lines(stop)
    local step = of[line]
    if step and not step.way or not lines[line] then return step end
    local after = {}
    for j = line, math.min(#lines, line + 5) do after[#after + 1] = lines[j] end
    return { ride = not step or nil, way = step and step.way, leg = step and step.leg, type = "Way", finished = step and step.finished, to = W.Where(stop), place = stop.place, after = after, line = lines[line] }
end
-- Whether the player may say that a step is done, or not done after all.
local function markable(step, stop) return E.route and stop == E.route.stops[1] and (step.way ~= nil or step.part ~= nil and (step.finished or step.loose or step.nth < step.parts)) end
-- The same step in the route of now. Without a choice, or when it is gone, the current one.
local function about()
    local want = U.about
    local nth = 0 -- one dungeon can be on the route twice
    for _, stop in ipairs(want and want.name and U.Route() and U.Route().stops or {}) do
        if stop.key == want.stop then
            nth = nth + 1
            for i, s in pairs((select(5, W.Lines(stop)))) do
                if s.way and nth == want.nth and "way" .. s.leg .. "." .. s.way == want.name then return U.Record(stop, i), stop end
                if not s.way and s.id .. ":" .. (s.nth or 0) == want.name then return s, stop end
            end
        end
    end
    U.about = {}
    return U.Current()
end
local function drawDetails(body, width)
    local v = U.parts
    if not v then
        local l = lib(17, "NewControl")
        v = { lines = {}, links = {} }
        U.parts = v
        v.tick = assert(l.NewControl(body, { kind = "button", title = L["Done"], width = 90, run = function() if v.step then E.Mark(v.step, true); U.RefreshDetails() end end }))
        v.route = assert(l.NewControl(body, { kind = "button", title = L["Back to the route"], width = 150, run = function() E.Detour(); U.RefreshDetails() end }))
        v.back = assert(l.NewControl(body, { kind = "button", title = L["Not done"], width = 90, run = function() if v.step then E.Mark(v.step, false); U.RefreshDetails() end end }))
    end
    local step, stop = about()
    local n, y = 0, 0
    v.step = step
    local function put(font, text, inset, gap)
        n = n + 1
        local s = v.lines[n] or label(body, font, 1, 1, 1)
        v.lines[n] = s
        s:SetFontObject(font); s:SetTextColor(1, 1, 1); s:ClearAllPoints(); s:SetPoint("TOPLEFT", inset or 0, -y); s:SetWidth(width - (inset or 0) - 8); s:SetText(text); s:Show()
        y = y + s:GetStringHeight() + (gap or 4)
    end
    -- A place: a click points the waypoint there, and a second one back to the route.
    local links = 0
    local function place(text, to, gap)
        if not to then return put("GameFontHighlight", text, 0, gap) end
        put("GameFontHighlight", E.Heads(to) and L["%s (your waypoint)"]:format(W.Tone("link", text)) or W.Tone("link", text), 0, gap)
        links = links + 1
        local b = v.links[links]
        if not b then
            b = CreateFrame("Button", nil, body)
            b:SetScript("OnClick", function(self) E.Detour(self.to); U.RefreshDetails() end)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(E.Heads(self.to) and L["Click to point the waypoint to your route again"] or L["Click to point the waypoint here"], 1, 1, 1, 1, true); GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
            v.links[links] = b
        end
        b.to = to; b:ClearAllPoints(); b:SetAllPoints(v.lines[n]); b:Show()
    end
    local function part(title) y = y + 8; put("GameFontNormalSmall", gold(title), 0, 5) end
    v.tick.frame:Hide(); v.back.frame:Hide(); v.route.frame:Hide()
    if E.detour then
        put("GameFontHighlight", amber(L["Your waypoint leads to %s."]:format(E.detour.name)), 0, 4)
        v.route.Refresh(150); v.route.frame:ClearAllPoints(); v.route.frame:SetPoint("TOPLEFT", 0, -y); v.route.frame:Show(); y = y + 38
    end
    if not step then put("GameFontHighlight", L["Your route has no open step."])
    else
        local d = W.Details(step, step.line)
        put("GameFontHighlightLarge", d.done and W.TICK .. dim(d.title) or d.title, 0, 6)
        for i, text in ipairs(d.where) do local to = i == 1 and d.at or nil; place(to and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or text, to) end
        if d.how then part(L["How"]); put("GameFontHighlight", d.how) end
        if d.have[1] then part(L["Have with you"]); for _, h in ipairs(d.have) do put("GameFontHighlight", W.HaveLine(h)) end end
        if d.actions[2] then
            part(step.line and L["From here"] or L["All steps here"])
            for i, a in ipairs(d.actions) do put("GameFontHighlight", a.done and W.TICK .. dim(a.text) or a.now and gold(L["%d. %s"]:format(i, a.text)) or L["%d. %s"]:format(i, a.text)) end
        end
        if d.proof then part(L["What completes it"]); put("GameFontHighlight", d.seen and d.proof or amber(d.proof)) end
        if markable(step, stop) then
            local b = step.finished and v.back or v.tick
            y = y + 2; b.Refresh(90); b.frame:ClearAllPoints(); b.frame:SetPoint("TOPLEFT", 0, -y); b.frame:Show(); y = y + 34
        end
        local back, names = W.Return(U.Route(), stop)
        if back then part(L["Another run"]); put("GameFontHighlight", back); if names then put("GameFontHighlight", L["For: %s"]:format(names)) end end
        for _, q in ipairs(d.quests) do
            part(L["Quest: %s"]:format(q.name))
            if q.back then place(L["Hand in to: %s"]:format(q.back), q.at, 6) end
            if q.story then put("GameFontHighlight", q.story) end
        end
    end
    for i = n + 1, #v.lines do v.lines[i]:Hide() end
    for i = links + 1, #v.links do v.links[i]:Hide() end
    return y + 8
end
function U.RefreshDetails() if U.detail and U.detail.frame:IsShown() then U.detail.Refresh() end end
-- step, stop: nil for the current step. The window then goes along with the tracker.
function U.Details(step, stop)
    if not U.detail then
        local l = lib(17, "NewWindow", "NewControl")
        if not l then return end
        U.detail = assert(l.NewWindow(ns.Glyphs(ns.Dress { title = L["Step details"], width = U.SIZE.detail[1], height = U.SIZE.detail[2], render = drawDetails })))
        U.Scale("detail", U.detail); U.Settle("detail", U.detail)
    end
    -- Beside the route window or the tracker, never on top of it, until the player moves it.
    local f, beside = U.detail.frame, U.window and U.window.frame:IsShown() and U.window.frame or U.hud
    if not profile().windows.detail and beside and beside:GetLeft() then
        local ratio = beside:GetEffectiveScale() / f:GetEffectiveScale()
        local left = beside:GetLeft() * ratio >= f:GetWidth() + 16
        local x = left and beside:GetLeft() * ratio - f:GetWidth() - 8 or beside:GetRight() * ratio + 8
        local top = math.max(beside:GetTop() * ratio, f:GetHeight() + 16)
        f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, top)
    end
    local nth = 0
    for _, s in ipairs(step and U.Route().stops or {}) do if s.key == stop.key then nth = nth + 1 end; if s == stop then break end end
    U.about = step and { stop = stop.key, nth = nth, name = step.way and "way" .. step.leg .. "." .. step.way or step.id .. ":" .. (step.nth or 0) } or {}
    U.detail.Open(); U.detail.Refresh(); U.Look()
end

-- The quests that can go to make room for the ones beside the player. The addon only shows them: handing in or dropping is up to the player.
local function wayTo(q)
    local give = ns.Quests[q.id] and ns.Quests[q.id].give
    local map, x, y, who
    if q.ready and type(give) == "table" then map, x, y, who = give[1], give[2] / 100, give[3] / 100, give[4] elseif q.ready then map, x, y = A.questSpot(q.id) end
    local at = map and ns.Travel.ToWorld(map, x, y)
    return at and { at = at, map = map, name = who or q.name } or nil
end
local function cleanRows()
    local rows, list, off = {}, W.Cleanup()
    local function add(head, some, test)
        local first = true
        for _, q in ipairs(some) do
            if test == nil or q.ready == test then
                if first then first = false; rows[#rows + 1] = { id = "h" .. head, title = head, separator = true } end
                local done, all = A.progress(q.id)
                local to = wayTo(q)
                rows[#rows + 1] = { id = "q" .. q.id, title = q.name, trailing = link(not to and L["Open in quest log"] or E.Heads(to) and L["Back to the route"] or L["Show the way"]),
                    detail = dim(q.ready and L["Ready to hand in"] or not all and L["In progress"] or done == 0 and L["Not started"] or L["%d of %d done"]:format(done, all)) }
            end
        end
    end
    add(L["Hand in"], list, true); add(L["Leads to no dungeon"], list, false); add(L["For goals you turned off"], off)
    return rows
end
function U.CleanPick(id)
    local quest = tonumber(id:match("^q(%d+)$"))
    local list, off = W.Cleanup()
    for _, some in ipairs({ list, off }) do for _, q in ipairs(some) do
        if q.id == quest then
            local to = wayTo(q)
            if to then E.Detour(to) elseif not A.openQuest(q.id) then ns.Say(L["The quest log cannot open now. Open it yourself and look for %s."]:format(q.name)) end
            return
        end
    end end
end
local function drawClean(body, width, _, height)
    if not U.cleanList then
        U.cleanText = label(body, "GameFontHighlightSmall", 1, 1, 1); U.cleanText:SetPoint("TOPLEFT", 0, 0)
        U.cleanList = assert(lib(17, "NewTracker").NewTracker(body, { items = function() return finish(cleanRows()) end, search = false, rowHeight = 34, empty = L["Nothing to clean up."], select = U.CleanPick }))
    end
    local n = E.route and E.route.later and E.route.later.n
    U.cleanText:SetWidth(width - 8)
    U.cleanText:SetText((not n and L["Every quest here fits now."] or n == 1 and L["Room for 1 more quest lets you take everything here."] or L["Room for %d more quests lets you take everything here."]:format(n))
        .. " " .. L["Hand in or drop these yourself. Attune Endgame never drops a quest."])
    local y = U.cleanText:GetStringHeight() + 10
    local room = math.max(140, (height or 380) - y - 4)
    U.cleanList.frame:ClearAllPoints(); U.cleanList.frame:SetPoint("TOPLEFT", 0, -y)
    assert(U.cleanList.Refresh(width, room))
    return y + room
end
function U.Clean()
    if not U.clean then
        local l = lib(17, "NewWindow")
        if not l then return end
        U.clean = assert(l.NewWindow(ns.Glyphs(ns.Dress { title = L["Make room in your quest log"], width = U.SIZE.clean[1], height = U.SIZE.clean[2], render = drawClean })))
        U.Scale("clean", U.clean); U.Settle("clean", U.clean)
    end
    U.clean.Open(); U.clean.Refresh(); U.Look()
end

function U.Toggle()
    if U.window and U.window.frame:IsShown() then U.window.Close() else U.Open() end
end

function U.Refresh()
    if not ns.enabled then return end
    U.DrawTracker()
    U.Look() -- also when the tracker is hidden
    if U.window and U.window.frame:IsShown() then U.window.Refresh() end
    U.RefreshDetails()
    if U.clean and U.clean.frame:IsShown() then U.clean.Refresh() end
    U.CoverWindow()
    ns.Intro.Refresh()
    if ns.window and ns.window.frame:IsShown() and ns.Settings.Status() ~= U.status then U.status = ns.Settings.Status(); ns.window.Refresh() end
end

-- Toast ---------------------------------------------------------------------------------------------------

-- One stack for the notices of all addons, drawn and placed by LibThatThat. The player sets it up under Settings > Appearance > Notices.
local notices
function U.Notices()
    if notices then return notices end
    local l = ns.LTTProvider(21, "RegisterNotices")
    if not l then return end
    local why
    notices, why = l.RegisterNotices(name, { title = L["Attune Endgame"], saved = ns.db.global, icon = ICON, category = "quests", scope = ns.db:GetCurrentProfile(),
        -- After a fight a notice only comes back while it is still true.
        valid = function() local stop = E.route and E.route.stops[1]; return profile().toast and stop ~= nil and stop.key == U.last end })
    if not notices then ns.Log("notices: not joined, %s", tostring(why)); return end
    U.KeepToast()
    return notices
end
-- The old toast had one place, and the tracker's size and opacity, with a background of 80% at the start. When the player changed any of them, all of it is carried over,
-- once for each profile: a value left out would come from the look of all notices. The notices still join the stack of all addons:
-- the old place and look come back when the player turns on "Show in its own group".
function U.KeepToast()
    local h = profile().hud
    local changed = h.scale ~= 100 or h.text ~= 100 or h.background ~= (profile().oldStart and 80 or 100)
    notices.Migrate(changed and { point = "TOP", x = 0, y = -150, scale = h.scale / 100, opacity = h.background / 100, textOpacity = h.text / 100, iconOpacity = 1 } or nil)
end
-- event and other: what AceDB says about the profiles.
function U.NoticeScope(event, other)
    if not U.Notices() then return end
    if event == "OnProfileDeleted" then if notices.ForgetScope then notices.ForgetScope(other) end; return end
    notices.SetScope(ns.db:GetCurrentProfile())
    if event == "OnProfileCopied" and notices.CopyScope then notices.CopyScope(other)
    elseif event == "OnProfileReset" and notices.ForgetScope then notices.ForgetScope() end
    U.KeepToast()
end

-- Only for a library from before shared notices.
local function oldToast(title, detail)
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
    U.toasts.Push({ title = title, subtitle = detail, icon = ICON })
end

function U.Announce()
    local stop = E.route and E.route.stops[1]
    local key = stop and stop.key
    local before = U.last
    U.last = key
    if not key or not before or before == key or E.Paused() or not profile().toast or A.inCombat() then return end
    local title, detail = L["Next: %s"]:format(W.Title(stop)), W.Place(stop)
    if U.Notices() then
        notices.Cancel("next") -- a newer stop gets its full time on screen
        local sent, why = notices.Send({ type = "next_stop", key = "next", title = title, detail = detail, urgency = "normal", duration = 4, temporary = ns.db.global.before ~= nil })
        ns.Log("toast: next stop %s%s", key, why and ", " .. tostring(why) or sent and "" or ", not sent")
    else
        oldToast(title, detail)
        ns.Log("toast: next stop %s", key)
    end
end

-- Minimap button ------------------------------------------------------------------------------------------

function U.Minimap()
    local b = U.button
    if not profile().minimap then if b then b:Hide(); b.off = true end; return end
    if not b then
        b = CreateFrame("Button", name .. "MinimapButton", Minimap)
        U.button = b
        b:SetSize(31, 31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local icon = b:CreateTexture(nil, "BACKGROUND"); icon:SetTexture(ICON); icon:SetSize(20, 20); icon:SetPoint("TOPLEFT", 7, -5)
        local ring = b:CreateTexture(nil, "OVERLAY"); ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); ring:SetSize(53, 53); ring:SetPoint("TOPLEFT")
        b:SetScript("OnClick", function(_, button) if button == "RightButton" then ns.OpenSettings("home") else ns.Log("minimap button: clicked"); U.ToggleTracker() end end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(L["Attune Endgame"])
            local stop = E.route and E.route.stops[1]
            if stop then GameTooltip:AddLine(W.Title(stop), 1, 1, 1, true) end
            GameTooltip:AddLine(L["Click to show or hide the tracker. Right-click for settings. Drag to move."], 0.67, 0.67, 0.67, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", function()
            if self:GetParent() ~= Minimap then return end
            local x, y = GetCursorPosition()
            local scale, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
            profile().minimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
            U.Minimap()
        end) end)
        b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    end
    if b.off then b.off = nil; b:Show() end
    if b:GetParent() ~= Minimap then return end -- in the drawer of another addon, which shows and places it
    local angle, r = math.rad(profile().minimapAngle), Minimap:GetWidth() / 2 + 6
    b:ClearAllPoints(); b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

-- A safe sample for 15 seconds. It changes no setting, step or waypoint.
local function sample()
    U.demo = { seconds = 720, blocked = {}, stops = {
        { number = 1, key = "demo1", walk = 0, place = { name = L["Ironforge"], zone = L["Ironforge"] }, steps = { { type = "Click", text = L["the sample map"], needs = {} } }, goals = { brd = true }, travel = 120, work = 60, lines = { L["Speak with the sample guide"], L["Accept two sample quests"] } },
        { number = 2, key = "demo2", place = { name = W.Goal(ns.Instances[2]), instance = ns.Instances[2] }, steps = {}, goals = { brd = true }, travel = 600, work = 5400, lines = { L["Go to %s"]:format(L["Blackrock Mountain"]), L["Finish the sample run"] } } } }
    U.open = nil
    local mine = U.demo
    A.after(15, function() if U.demo == mine then U.demo, U.sampling = nil, nil; U.Refresh() end end)
    U.Refresh()
end
function U.Demo() sample(); U.Open("route") end
-- The tracker alone, also when it is off.
function U.Sample() U.sampling = true; sample() end

function U.Start()
    ns.Themes() -- at login, so that a profile without a theme of its own follows the shared one from the start
    U.Notices()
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
    if notices then notices.Cancel() end
end
