local ct = ...

local function stage(ctx)
    local ns = ctx.ns
    local A = ns.Adapter
    A.position = function() return { 0, -4821, -1155 } end
    A.faction = function() return "Alliance" end
    A.class = function() return "MAGE" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 100 end
    A.questDone = function() return false end
    A.onQuest = function() return false end
    A.itemCount = function() return 0 end
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test"); ctx.advance(3)
    return ns
end
local function click(control) control.buttons[1]:Click() end

ct.test("the intro opens once for someone new, and never after an update", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.ok(ns.Intro.Shown(), "open on the first start")
    click(ns.Intro.later)
    ctx.ok(not ns.Intro.Shown(), "Not now closes it")
    ctx.eq(ns.db.profile.persona, nil)
    ctx.reload(); ctx.advance(3)
    ns = ctx.ns
    ctx.ok(not ns.Intro.Shown(), "not again")
    -- Saved settings from a version without the intro.
    ns.db.global.intro = nil
    ns.Settings.Set("show.dungeon-quests", false)
    ctx.reload(); ctx.advance(3)
    ns = ctx.ns
    ctx.ok(not ns.Intro.Shown(), "not after an update")
    ctx.eq(ns.db.profile.show[2], false)
    ctx.slash("/aeg intro")
    ctx.ok(ns.Intro.Shown(), "on demand")
end)

ct.test("the intro waits for the end of a fight", { failOnError = true }, function(ctx)
    local ns, fight = ctx.ns, true
    ns.Adapter.inCombat = function() return fight end
    ctx.advance(4)
    ctx.ok(not ns.Intro.Shown(), "not in a fight")
    fight = false; ctx.advance(6)
    ctx.ok(ns.Intro.Shown(), "after it")
end)

ct.test("a persona is remembered, and a filter the player changes wins", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local P, U, S = ns.Personas, ns.UI, ns.Settings
    ns.Intro.Stop()
    for _, who in ipairs(P.LIST) do
        P.Choose(who.id)
        ctx.eq(P.Kept(), who, who.id)
        for i = 1, 3 do ctx.eq(ns.db.profile.show[i], who.show[i], who.id) end
    end
    ctx.eq(S.Get("goal.set2"), true); ctx.eq(S.Get("goal.ony"), false); ctx.eq(S.Get("goal.brdkey"), true)
    P.Choose("raider"); ctx.advance(3); U.Open("route")
    ctx.eq(S.Get("goal.set2"), false); ctx.eq(S.Get("goal.ony"), true)
    ctx.eq(U.filter.GetText(), "Filters: Raider")
    ctx.ok(not U.trace.frame:IsShown(), "what the persona hides was chosen, so no line about it")
    S.Set("show.dungeon-quests", true); ctx.advance(3)
    ctx.eq(P.Kept(), nil); ctx.eq(P.Current().id, "raider")
    ctx.reload(); ctx.advance(3)
    ns = ctx.ns; P, U = ns.Personas, ns.UI
    ctx.eq(ns.db.profile.show[2], true); ctx.eq(P.Current().id, "raider")
    U.Open("route"); click(U.filter)
    ctx.eq(U.menu.buttons[1].heading:GetText(), "Persona: Raider, changed by you")
    U.menu.buttons[1]:Click(); ctx.advance(0.5)
    ctx.eq(P.Kept().id, "raider"); ctx.ok(not U.menu.frame:IsShown(), "back to the persona")
    click(U.filter); U.menu.buttons[3]:Click(); ctx.advance(0.5)
    ctx.ok(U.menu.frame:IsShown(), "the menu stays open")
    ctx.eq(U.menu.buttons[1].heading:GetText(), "Persona: Raider, changed by you")
    U.menu.buttons[2]:Click()
    ctx.ok(ns.Intro.Shown() and not U.window.frame:IsShown(), "choose another one")
    ctx.eq(ns.Intro.who.id, "raider")
end)

ct.test("the intro sets up the route in three steps and shows the way around", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local I, U = ns.Intro, ns.UI
    I.cards.buttons[2]:Click()
    ctx.eq(I.who.id, "raider"); ctx.eq(I.name:GetText(), "Raider")
    ctx.ok(tostring(I.picture:GetTexture()):find("Raider", 1, true), "its picture")
    ctx.eq(ns.db.profile.persona, nil, "nothing is set before the last step")
    click(I.next)
    local entries = I.Goals(I.who)
    ctx.ok(#entries > 0, "goals to put first")
    for _, e in ipairs(entries) do ctx.ok(I.Entry(e.id).kind ~= "dungeon", e.id); ctx.ok(e.id ~= "barrow" and e.id ~= "hyjal", "no goal without quests") end
    ctx.eq(I.order, "short", "the default")
    I.orders.buttons[2]:Click()
    ctx.eq(I.order, "attunements"); ctx.eq(ns.db.profile.order, "short", "not set yet")
    local deck = I.decks[#entries]
    deck.cards.buttons[1]:Click()
    ctx.eq(I.first, entries[1].id)
    click(I.next)
    ctx.eq(ns.db.profile.persona, "raider"); ctx.eq(ns.db.char.pin, entries[1].id)
    ctx.eq(ns.db.profile.order, "attunements")
    ctx.ok(I.notes[2]:GetText():find("Open a flight map once on each continent", 1, true), I.notes[2]:GetText())
    ns.db.char.flights = {}
    for id, n in pairs(ns.TravelData.nodes) do ns.db.char.flights[id] = n[1] == 0 or nil end
    ctx.eq(I.Notes()[2][1], false, "one continent is not enough")
    for id in pairs(ns.TravelData.nodes) do ns.db.char.flights[id] = true end
    ctx.eq(I.Notes()[2][1], true)
    click(I.show); ctx.advance(3)
    ctx.ok(not I.Shown() and U.window.frame:IsShown(), "the route window takes its place")
    ctx.ok(I.tour.frame:IsShown(), "tour")
    for _ = 1, 4 do ctx.ok(I.tour.Next(), "next tip") end
    I.tour.Next()
    ctx.ok(not I.tour.frame:IsShown(), "the tour ends")
    I.Tour(); U.window.Close()
    ctx.eq(I.tour.Skip(), false, "closing the window ended the tour")
    I.Tour(); I.tour.Next(); U.tabs.buttons[4]:Click()
    ctx.ok(not I.tour.frame:IsShown(), "another tab hides the list, and its tip")
    I.Tour(); ns.Settings.Set("tracker", false); ctx.advance(0.5)
    ctx.ok(not I.tour.frame:IsShown(), "no tip for a hidden tracker")
end)

ct.test("the intro fits a narrow window, and ends when the profile changes", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local I = ns.Intro
    I.window.frame:SetSize(340, 300); I.window.Refresh()
    click(I.next); click(I.next)
    local left = I.window.body:GetLeft()
    for _, b in ipairs({ I.show, I.start, I.back }) do ctx.ok(b.frame:GetLeft() >= left - 1, "inside the window") end
    ctx.eq(I.window.scroll:GetVerticalScroll(), 0)
    ns.db:SetProfile("Other"); ctx.advance(0.5)
    ctx.ok(not I.Shown(), "closed")
    ctx.eq(ns.db.profile.persona, nil)
    ns.Disable(); ns.Enable(); ctx.advance(4)
    ctx.ok(not I.Shown(), "seen is seen")
end)

ct.test("the tips of the tour lie on top of the windows", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.Intro.Stop(); ns.Intro.Tour()
    ctx.eq(ns.UI.window.frame:GetFrameStrata(), "DIALOG")
    ctx.eq(ns.Intro.tour.frame:GetFrameStrata(), "FULLSCREEN_DIALOG")
    for _, b in pairs(ns.Intro.tour.buttons) do ctx.eq(b:GetFrameStrata(), "FULLSCREEN_DIALOG") end
end)

ct.test("settings show the persona and open the intro", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.Intro.Stop(); ns.Personas.Choose("raider")
    ns.OpenSettings("home"); ctx.advance(0.2)
    local found
    local function look(f)
        for _, c in ipairs({ f:GetChildren() }) do
            if c.GetText and c:GetText() == "Choose a persona..." or c.title and type(c.title) == "table" and c.title.GetText and c.title:GetText() == "Choose a persona..." then found = c end
            look(c)
        end
    end
    look(ns.window.frame)
    ctx.ok(found and found:IsVisible(), "a button on Home")
    ctx.ok(ns.Settings.Status():find("Raider", 1, true), ns.Settings.Status())
    found:Click()
    ctx.ok(ns.Intro.Shown() and not ns.window.frame:IsShown(), "the intro takes the place of the settings")
end)

ct.test("another persona drops a first goal it does not show", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local I = ns.Intro
    I.first = "ony"
    I.cards.buttons[3]:Click(); click(I.next)
    ctx.eq(I.first, nil)
    click(I.back); ctx.eq(I.step, 1)
    -- Also while there is no route to look the goal up in.
    ns.Engine.route, I.first = nil, "ony"
    click(I.next); ctx.eq(I.first, nil)
end)
