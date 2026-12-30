-- The first start: choose a persona, choose what comes first, then an optional tour of the real windows.
local name, ns = ...
local L, A, E, W, P, U = ns.L, ns.Adapter, ns.Engine, ns.Words, ns.Personas, ns.UI
local I = { step = 1, tours = {} }
ns.Intro = I
local RATIO = 178 / 430 -- the shape of the pictures
local FOOT = 40
local KIND = { key = L["Key"], dungeon = L["Dungeon"], raid = L["Attunement"], extra = L["Optional"] }
local TICK, MARK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t", "|cffffb347!|r"

-- The goals a persona can put first: attunements and keys, then dungeons, then the rest.
function I.Goals(who)
    local out = {}
    if not (E.goals and E.done and E.route) then return out end
    for class = 1, 3 do
        for _, g in ipairs(E.goals) do
            if g.class == class and #g.order > 0 and g.entry.open ~= false and P.Wants(who, g.entry) and not ns.Chains.Complete(g, E.done) then
                local p = W.Progress(g, E.route)
                local text = KIND[g.entry.kind]
                if p.all > 0 then text = text .. " · " .. L["%d of %d quests done"]:format(p.done, p.all) end
                out[#out + 1] = { id = g.key, title = W.Goal(g.entry), description = text }
            end
        end
    end
    return out
end

local function go(step)
    I.step = step
    -- The last step says that all is set up, so it is by then.
    if step == 3 then P.Choose(I.who.id); ns.Settings.Set("order", I.order); U.Choose(I.first) end
    I.window.Refresh()
    I.window.scroll:SetVerticalScroll(0)
end
local function finish(tour)
    I.window.Close()
    if tour then I.Tour() else U.Open("route") end
end

local function build(body, l)
    local function text(font, r, g, b)
        local s = body:CreateFontString(nil, "OVERLAY", font)
        s:SetJustifyH("LEFT"); s:SetWordWrap(true); s:SetTextColor(r, g, b)
        U.Own(s)
        return s
    end
    local function button(title, width, run, accent)
        local b = assert(l.NewControl(body, { kind = "button", title = title, width = width, minWidth = 60, accent = accent and { 0.85, 0.65, 0.18 } or nil, run = run }))
        b.wide = width
        return b
    end
    I.head, I.sub, I.count = text("GameFontNormalLarge", 1, 0.82, 0), text("GameFontHighlightSmall", 0.67, 0.67, 0.67), text("GameFontHighlightSmall", 0.67, 0.67, 0.67)
    I.edge = body:CreateTexture(nil, "BACKGROUND"); I.edge:SetColorTexture(0.34, 0.27, 0.12, 1)
    I.picture = body:CreateTexture(nil, "ARTWORK")
    I.edge:SetPoint("TOPLEFT", I.picture, -1, 1); I.edge:SetPoint("BOTTOMRIGHT", I.picture, 1, -1)
    I.name, I.quote = text("GameFontHighlightLarge", 1, 1, 1), text("GameFontHighlight", 0.88, 0.7, 0.33)
    I.text, I.lines = text("GameFontHighlight", 0.8, 0.8, 0.8), text("GameFontHighlight", 1, 1, 1)
    I.marks, I.notes = {}, {}
    for i = 1, 3 do I.marks[i], I.notes[i] = text("GameFontHighlight", 1, 1, 1), text("GameFontHighlight", 1, 1, 1) end
    local cards = {}
    for i, who in ipairs(P.LIST) do cards[i] = { id = who.id, title = who.name, description = who.short } end
    I.cards = assert(l.NewChoiceCards(body, cards, function(id) return I.who.id == id end, function(id)
        if I.who.id ~= id then I.who, I.first = P.Find(id), nil end
        I.window.Refresh()
    end, false, { action = true }))
    I.decks = {}
    I.orders = assert(l.NewChoiceCards(body, W.ORDERS, function(id) return not I.first and I.order == id end, function(id)
        I.order, I.first = id, nil
        I.window.Refresh()
    end, false, { action = true }))
    I.orGoal = text("GameFontNormalSmall", 0.85, 0.7, 0.35)
    I.later = button(L["Not now"], 90, function() I.window.Close() end)
    I.back = button(L["Back"], 80, function() go(I.step - 1) end)
    I.next = button(L["Next"], 90, function() go(I.step + 1) end, true)
    I.start = button(L["Start"], 80, function() finish() end)
    I.show = button(L["Show me around"], 140, function() finish(true) end, true)
end

-- Cards are made for a fixed number of entries, so there is one deck for each number of goals.
local function deck(body, l, entries)
    local d = I.decks[#entries]
    if not d then
        d = { entries = entries }
        d.cards = assert(l.NewChoiceCards(body, d.entries, function(id) return I.first == id end, function(id)
            I.first = id
            I.window.Refresh()
        end, false, { action = true }))
        I.decks[#entries] = d
    end
    for i, e in ipairs(entries) do d.entries[i] = e end
    return d.cards
end

local function lines(who, all)
    local out = {}
    for _, t in ipairs(who.with) do out[#out + 1] = "|cff7fd48b+|r  " .. t end
    for _, t in ipairs(all and who.without or {}) do out[#out + 1] = "|cff808080-  " .. t .. "|r" end
    return table.concat(out, "\n")
end
-- Puts a text at a place and says where the next one goes.
local function put(s, x, y, width, value, gap)
    s:ClearAllPoints(); s:SetPoint("TOPLEFT", x, -y); s:SetWidth(width); s:SetText(value); s:Show()
    return y + s:GetStringHeight() + (gap or 6)
end
local function picture(x, y, width)
    I.picture:SetTexture("Interface\\AddOns\\" .. name .. "\\Images\\" .. I.who.image)
    I.picture:ClearAllPoints(); I.picture:SetPoint("TOPLEFT", x, -y); I.picture:SetSize(width, width * RATIO)
    I.picture:Show(); I.edge:Show()
    return y + width * RATIO
end

-- What the player should know before the start: { good, title, text }.
function I.Notes()
    local seen = ns.Travel.Seen(ns.db.char.flights)
    local maps = seen[0] and seen[1]
    return {
        E.problem and { false, L["Attune's data could not be read."], L["Update Attune and Attune Endgame, then type /reload. Your completed steps are safe."] }
            or { true, L["Attune is on"], L["It holds the quest chains. Steps you finished before are already counted."] },
        maps and { true, L["Your flight points are known"], L["New ones count as soon as you open a flight map."] }
            or { false, L["Open a flight map once on each continent"], (A.level() or 0) >= ns.Travel.MAX and L["Until then the addon assumes that you know every flight point."]
                or L["Until then the route uses only the flight points it has seen."] },
        { true, L["Nothing here is final"], L["Change your persona under Settings or Filters, or type /aeg intro."] },
    }
end

local STEPS = {
    function(_, _, width, y)
        local narrow = width < 460
        local side = narrow and width or 186
        local tall = I.cards.Refresh(side)
        I.cards.frame:ClearAllPoints(); I.cards.frame:SetPoint("TOPLEFT", 0, -y); I.cards.frame:Show()
        local x, top = narrow and 0 or side + 14, narrow and y + tall + 12 or y
        local w = width - x - 2
        local at = picture(x, top + 1, w) + 10
        at = put(I.name, x, at, w, I.who.name, 4)
        at = put(I.quote, x, at, w, I.who.quote, 8)
        at = put(I.text, x, at, w, I.who.text, 10)
        at = put(I.lines, x, at, w, lines(I.who, true))
        return math.max(at, y + tall)
    end,
    function(body, l, width, y)
        local entries, there = I.Goals(I.who), false
        for _, e in ipairs(entries) do there = there or e.id == I.first end
        -- While the route is not planned yet, the goal put first earlier stays a choice.
        local kept = not there and not E.route and I.first and I.Entry(I.first)
        kept = kept and kept.open ~= false and P.Wants(I.who, kept) and kept
        if kept then entries[1] = { id = kept.key, title = W.Goal(kept), description = KIND[kept.kind] } elseif not there then I.first = nil end
        I.orders.frame:ClearAllPoints(); I.orders.frame:SetPoint("TOPLEFT", 0, -y); I.orders.frame:Show()
        y = y + I.orders.Refresh(width) + 12
        if #entries == 0 then return y end
        y = put(I.orGoal, 0, y, width, L["Or target one goal: a dungeon is entered with all its quests"], 6)
        local cards = deck(body, l, entries)
        cards.frame:ClearAllPoints(); cards.frame:SetPoint("TOPLEFT", 0, -y); cards.frame:Show()
        return y + cards.Refresh(width)
    end,
    function(_, _, width, y)
        local bottom = picture(1, y + 1, 200)
        local first = I.first and L["%s first"]:format(W.Goal(I.Entry(I.first))) or W.Order(I.order)
        local at = put(I.name, 216, y, width - 216, first)
        at = math.max(bottom, put(I.lines, 216, at, width - 216, lines(I.who))) + 14
        for i, note in ipairs(I.Notes()) do
            put(I.marks[i], 0, at, 20, note[1] and TICK or MARK)
            at = put(I.notes[i], 24, at, width - 24, note[2] .. "\n|cffababab" .. note[3] .. "|r", 14)
        end
        return at
    end,
}
function I.Entry(key) for _, e in ipairs(ns.Instances) do if e.key == key then return e end end end

local BUTTONS = {
    function() return { I.next, I.later } end, function() return { I.next, I.back } end, function() return { I.show, I.start, I.back } end,
}

local function render(body, width, _, height)
    local l = ns.LTTProvider(17, "NewControl", "NewChoiceCards")
    if not I.cards then build(body, l) end
    for _, s in ipairs({ I.edge, I.picture, I.name, I.quote, I.text, I.lines, I.orGoal, I.orders.frame, I.cards.frame, I.later.frame, I.back.frame, I.next.frame, I.start.frame, I.show.frame }) do s:Hide() end
    for i = 1, 3 do I.marks[i]:Hide(); I.notes[i]:Hide() end
    for _, d in pairs(I.decks) do d.cards.frame:Hide() end
    local titles = { { L["What brings you to level 60?"], L["This sets up your route. You can change it at any time."] },
        { L["What comes first?"], L["You can change this at any time: click the title above your route."] },
        { L["You are set, %s"]:format(I.who.name), L["Your route is planned from where you stand."] } }
    local y = put(I.head, 0, 0, width, titles[I.step][1], 4)
    y = put(I.sub, 0, y, width, titles[I.step][2], 12)
    -- In a narrow window the buttons take a second row.
    local row, right, at = 0, 0, {}
    for i, b in ipairs(BUTTONS[I.step]()) do
        if right > 0 and right + b.wide > width - 70 then row, right = row + 1, 0 end
        at[i] = { b, right, row }
        right = right + b.wide + 8
    end
    local foot = FOOT + row * 34
    y = math.max(STEPS[I.step](body, l, width, y) + 10, (height or 0) - foot)
    put(I.count, 0, y + 10, 70, L["Step %d of %d"]:format(I.step, #STEPS))
    for _, p in ipairs(at) do
        p[1].Refresh(p[1].wide); p[1].frame:ClearAllPoints(); p[1].frame:SetPoint("TOPRIGHT", -p[2], -y - p[3] * 34); p[1].frame:Show()
    end
    return y + foot - 4
end

function I.Shown() return I.window and I.window.frame:IsShown() end
function I.Refresh() if I.Shown() then I.window.Refresh() end end

function I.Open()
    if I.Shown() then return end
    local l, why = ns.LTTProvider(17, "NewWindow", "NewControl", "NewChoiceCards")
    if not l then ns.Say(L["The window cannot open: %s"]:format(tostring(why))); return end
    I.step, I.who, I.first, I.order = 1, P.Current() or P.LIST[1], ns.db.char.pin, ns.db.profile.order
    if not I.window then
        I.window = assert(l.NewWindow(ns.Glyphs(ns.Dress { title = L["Attune Endgame"], width = U.SIZE.intro[1], height = U.SIZE.intro[2], render = render,
            closed = function() if I.window then ns.db.global.intro = "seen" end end })))
    end
    if U.window then U.window.Close() end
    if ns.window then ns.window.Close() end
    U.Scale("intro", I.window); U.Settle("intro", I.window)
    I.window.Open(); go(1); U.Look()
    ns.Log("intro: opened")
end

-- The tour points at the real windows, with LibThatThat's walkthrough.
function I.Tour()
    U.Open("route")
    local l = ns.LTTProvider(4, "NewTutorial")
    if not l or not U.window then return end
    local hud = U.hud and U.hud:IsShown() and U.hud
    local id = hud and "tracker" or "window"
    if not I.tours[id] then
        local steps = {
            { id = "route", target = U.lists.route.frame, side = "RIGHT", title = L["Your route"], text = L["Every stop in the best order from where you stand. Click one to see its steps."] },
            { id = "sheet", target = U.tabs.buttons[2], title = L["Dungeon checklist"], text = L["Before a run: which quests to collect, what to bring, and when you are ready to enter."] },
            { id = "shop", target = U.tabs.buttons[3], title = L["Shopping list"], text = L["Items and gold for the whole route, so you get them before you leave town."] },
            { id = "filters", target = U.filter.frame, title = L["Filters"], text = L["Change what you see at any time. Your persona is here too, if you want another one."] },
        }
        if hud then table.insert(steps, 1, { id = "tracker", target = hud, side = "LEFT", title = L["Your tracker"], text = L["It always shows the next step, and the waypoint leads you there. Finished steps are counted."] }) end
        local tour, at
        tour = assert(l.NewTutorial(U.window.frame, 320, steps, { back = L["Back"], skip = L["Skip"], next = L["Next"], finish = L["Done"] }, function(_, i)
            at, I.aim = i, steps[i].target
            if U.tab ~= "route" or U.picking then U.tab, U.picking = "route", nil; U.window.Refresh() end
            if not steps[i].target:IsVisible() then tour.Skip() end
        end))
        -- LibThatThat puts the tip on the layer of its windows, where the lists of this window cover it.
        tour.frame:SetFrameStrata("FULLSCREEN_DIALOG")
        U.window.frame:HookScript("OnHide", function() tour.Skip() end)
        if hud then hud:HookScript("OnHide", function() if at == 1 then tour.Skip() end end) end
        I.tours[id] = { tour = tour, steps = steps }
    end
    -- Beside the tracker and the list, on the side with room.
    for _, s in ipairs(I.tours[id].steps) do
        if s.side then
            local x, middle = s.target:GetCenter(), UIParent:GetCenter()
            s.side = x and middle and x * s.target:GetEffectiveScale() > middle * UIParent:GetEffectiveScale() and "LEFT" or "RIGHT"
        end
    end
    I.tour = I.tours[id].tour
    I.tour.Start()
    ns.Log("intro: tour")
end

-- A tip goes with what it points at.
function I.Follow() if I.tour and not I.aim:IsVisible() then I.tour.Skip() end end

-- Once, for someone new. An update never opens it. Closed in any way, it does not come back by itself.
function I.Start()
    local g = ns.db.global
    if ns.new and g.intro == nil then g.intro = "due" end
    local function open()
        if not ns.enabled or g.intro ~= "due" then return end
        if A.inCombat() then A.after(5, open) else I.Open() end
    end
    if g.intro == "due" then A.after(2, open) end
end
function I.Stop() if I.window then I.window.Close() end end
