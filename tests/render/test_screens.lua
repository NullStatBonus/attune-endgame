-- Draws each screen for a visual check. Run by hand: make screens
local ct = ...
ct.test("screens", {}, function(ctx)
    local ns = ctx.ns
    local A = ns.Adapter
    A.position = function() return { 0, -4821, -1155 } end
    A.faction = function() return "Alliance" end
    A.class = function() return "MAGE" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 100 end
    A.questDone = function(id) return id == 1004 end
    A.onQuest = function() return false end
    A.questName = function(id) return "Sample quest " .. id end
    A.npcName = function(id) return "Sample boss " .. id end
    A.itemName = function(id) return "Sample item " .. id end
    A.itemCount = function() return 1 end
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test"); ctx.advance(3)
    local I = ns.Intro
    for i = 1, #ns.Personas.LIST do I.cards.buttons[i]:Click(); ctx.advance(0.1); ctx.capture("intro-1-" .. I.who.id) end
    I.cards.buttons[2]:Click(); I.next.buttons[1]:Click(); ctx.advance(0.1); ctx.capture("intro-2")
    I.next.buttons[1]:Click(); ctx.advance(3); ctx.capture("intro-3")
    I.show.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("intro-tour")
    ns.UI.filter.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("menu-filters-persona")
    ns.UI.window.Close(); ns.Personas.Choose("completionist"); ns.UI.Choose(nil); ns.db.profile.persona = nil; ctx.advance(3)
    ctx.capture("tracker")
    for _, tab in ipairs({ "route", "sheet", "shop", "goals", "done" }) do ns.UI.Open(tab); ctx.advance(0.2); ctx.capture("window-" .. tab) end
    ns.UI.Open("sheet"); ns.UI.pick.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("menu-dungeons"); ns.UI.menu.Close()
    for _, key in ipairs({ "ony", "ubrs", "hyjal" }) do ns.UI.sheet = "in:" .. key; ns.UI.window.Refresh(); ctx.advance(0.1); ctx.capture("window-sheet-" .. key) end
    A.onQuest = function(id) return id == 1001 or id == 1002 end; A.itemCount = function() return 0 end
    ns.Engine.Refresh("test"); ctx.advance(3)
    ns.UI.sheet = "in:brd"; ns.UI.Pick("got"); ctx.advance(0.1); ctx.capture("window-sheet-ready")
    A.onQuest = function() return false end; A.itemCount = function() return 1 end; ns.Engine.Refresh("test"); ctx.advance(3)
    ns.UI.Open("route"); ns.UI.picking = true; ns.UI.window.Refresh(); ctx.advance(0.2); ctx.capture("window-goal-table")
    ns.UI.Choose("brd"); ctx.advance(3); ctx.capture("window-goal-first"); ctx.capture("tracker-goal-first")
    ns.UI.Choose(nil); ctx.advance(3)
    local route = ns.Engine.route
    ns.Engine.route, ns.UI.began = nil, GetTime(); ns.UI.Refresh(); ctx.advance(0.3); ctx.capture("loading")
    ns.Engine.route = route; ns.UI.Refresh()
    ns.Settings.Set("show.raid-quests", false); ns.Settings.Set("tracker.background-opacity", 45); ns.UI.Open("route"); ctx.advance(3); ctx.capture("window-filtered")
    ns.Settings.Set("theme", "frostguard"); ctx.advance(2); ctx.capture("window-theme")
    ns.Settings.Set("theme", "black"); ns.Settings.Set("show.raid-quests", true); ns.Settings.Set("tracker.background-opacity", 80); ctx.advance(2)
    ns.UI.window.Close()
    for _, page in ipairs({ "home", "navigation", "appearance", "advanced", "profiles", "about" }) do ns.OpenSettings(page); ctx.advance(0.2); ctx.capture("settings-" .. page) end
end)
