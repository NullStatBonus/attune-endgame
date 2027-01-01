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
    I.cards.buttons[6]:Click(); I.next.buttons[1]:Click(); ctx.advance(0.1); ctx.capture("intro-2")
    I.window.scroll:SetVerticalScroll(300); ctx.advance(0.1); ctx.capture("intro-2-more")
    I.back.buttons[1]:Click(); I.cards.buttons[2]:Click(); I.next.buttons[1]:Click(); ctx.advance(3); ctx.capture("intro-3")
    I.show.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("intro-tour")
    ns.UI.filter.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("menu-filters-persona")
    ns.UI.window.Close(); ns.Personas.Choose("completionist"); ns.UI.Choose(nil); ns.db.profile.persona = nil; ctx.advance(3)
    ctx.capture("tracker")
    ns.Engine.route.later = { key = "x", name = "Sample Giver", room = "Blackrock Depths" }; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-later-room")
    ns.Engine.route.later = { key = "x", name = "Sample Giver" }; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-later-time"); ns.Engine.route.later = nil; ns.UI.Refresh()
    local plan, stops = ns.Engine.route, ns.Engine.route.stops
    local run; for _, s in ipairs(stops) do if s.place.instance then run = s end end
    local s1, old = stops[1], ns.Engine.trip
    local function leg(kind, name, to) return { kind = kind, name = name, secs = 60, to = to, at = { 0, -4821, -1155 } } end
    plan.stops = { s1, run }
    ns.Engine.trip = { key = s1.key, now = 3, since = 0, steps = s1.steps, legs = { leg("walk", "Sample Flight Master", "fly"), leg("fly", "Sample Town"), leg("walk", s1.place.name) } }
    ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-steps")
    ns.Engine.Paused = function() return true end; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-paused"); ns.Engine.Paused = function() return false end
    ns.Engine.trip.now = 1; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-start")
    plan.stops = { run, s1 }; ns.Engine.trip = { key = run.key, now = 1, since = 0, there = true, steps = run.steps, legs = { leg("walk", run.place.name) } }
    ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-inside")
    local real = A.instance; A.instance = function() return run.place.instance.map end
    do -- steps left behind, in the tracker and in the route window
        local was, list, done, kept = ns.Engine.trip.steps, {}, ns.Engine.done, ns.db.char.run
        for i, s in ipairs({ { "Kill", 9056 }, { "Item", 11230 }, { "Kill", 9033 }, { "Item", 11313 }, { "Item", 11312 } }) do
            list[i] = { id = "r" .. i, type = s[1], ref = s[2], count = 1, needs = {}, text = "", same = s[1] .. ":" .. s[2] .. ":", place = run.place }
        end
        ns.Engine.trip.steps, ns.Engine.done = list, setmetatable({ r3 = true }, { __index = done })
        ns.db.char.run = { map = run.place.instance.map, had = {}, steps = {}, done = {}, began = time(), tick = time(), secs = 0, bosses = 0 }
        ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-behind")
        ns.UI.Open("route"); ctx.advance(0.2); ctx.capture("window-behind"); ns.UI.window.Close()
        ns.Engine.trip.steps, ns.Engine.done, ns.db.char.run = was, done, kept; ns.UI.Refresh()
    end
    ns.Settings.Set("tracker.in-dungeons", "minimize"); ctx.advance(0.2); ctx.capture("tracker-minimized"); ns.UI.Peek(true); ctx.advance(0.2); ctx.capture("tracker-peek")
    ns.Settings.Set("tracker.in-dungeons", "show"); A.instance = real; ns.UI.Refresh()
    -- Which part, and what can go from the quest log.
    local parts, question = {}, ns.Engine.Question
    for _, e in ipairs(ns.Runnable) do if e.map == 429 then parts[#parts + 1] = e end end
    ns.Engine.Question = function() return parts, parts[2] end; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-part")
    ns.Engine.Question = question
    local have, wing = ns.Engine.Parts, ns.Engine.Wing
    ns.Engine.Parts, ns.Engine.Wing = function() return parts end, function() return parts[2] end; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-part-known"); ns.Engine.Parts, ns.Engine.Wing = have, wing
    local heldNow = A.questsHeld
    A.questsHeld = function() return { { id = 900001, name = "Sample pelts", ready = false }, { id = 900002, name = "Sample hunt", ready = true }, { id = 900003, name = "Sample letter", ready = false } } end
    A.progress = function(id) if id == 900001 then return 8, 10 end end
    plan.later = { key = "x", name = "Sample Giver", room = "Blackrock Depths", n = 3 }; ns.Engine.route = setmetatable({}, { __index = plan }); ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-offer")
    ns.UI.Clean(); ctx.advance(0.2); ctx.capture("clean-up"); ns.UI.clean.Close(); ns.Engine.route, plan.later, A.questsHeld = plan, nil, heldNow; ns.UI.Refresh()
    plan.stops = { s1, run }
    ns.Settings.Set("tracker.background-opacity", 0); ctx.advance(0.2); ctx.capture("tracker-clear"); ns.Settings.Set("tracker.background-opacity", 100); ns.Settings.Move(); ctx.advance(0.2); ctx.capture("tracker-move"); ns.Settings.EndMove()
    ns.Engine.trip = old
    ns.UI.Open("route"); ns.UI.hud.close:Click(); ctx.advance(0.2); ctx.capture("tracker-closed"); ns.UI.show.buttons[1]:Click(); ns.UI.window.Close(); ctx.advance(0.2)
    plan.stops = { stops[1], run }; ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("tracker-group-next")
    local kill = { number = 1, key = "k", travel = 60, work = 60, ids = { "x" }, goals = { brd = true }, place = { key = "k", at = { 0, -4821, -1155 }, name = "Sample", map = 1455 },
        steps = { { id = "x", type = "Kill", ref = 1852, same = "Kill:1852:", count = 1, needs = {} } }, legs = {} }
    ns.Earn[529] = { quest = 8460, run = "brd" }; ns.Engine.Refresh("test"); ctx.advance(3); ns.UI.Open("route"); ns.UI.Pick("helps:529"); ctx.advance(0.2); ns.UI.lists.route.scroll:SetVerticalScroll(200); ctx.advance(0.2); ns.UI.window.Refresh(); ctx.advance(0.2); ctx.capture("rep-helps")
    ns.UI.Pick("earn:529"); ctx.advance(3)
    for i, s in ipairs(ns.Engine.route.stops) do for _, step in ipairs(s.steps) do if step.type == "Earn" then ns.UI.Pick("s" .. i) end end end
    ctx.advance(0.2); ns.UI.lists.route.scroll:SetVerticalScroll(250); ctx.advance(0.2); ns.UI.window.Refresh(); ctx.advance(0.2); ctx.capture("rep-stop"); ns.UI.lists.route.scroll:SetVerticalScroll(0); ns.UI.Pick("unearn:529"); ctx.advance(3); ns.Earn[529] = nil
    plan, stops = ns.Engine.route, ns.Engine.route.stops
    ns.Trades[1001] = ns.Trades[5127]; plan.stops = stops; ns.UI.Open("route"); ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("trade-route")
    ns.UI.Open("sheet"); ctx.advance(0.2); ctx.capture("trade-sheet"); ns.Trades[1001] = nil
    plan.stops = { kill, stops[1] }; ns.UI.Open("route"); ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("elite")
    plan.stops = stops; ns.UI.window.Close(); ns.UI.Refresh()
    for _, tab in ipairs({ "route", "sheet", "shop", "goals", "done" }) do ns.UI.Open(tab); ctx.advance(0.2); ctx.capture("window-" .. tab) end
    ns.UI.Open("sheet"); ns.UI.pick.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("menu-dungeons"); ns.UI.menu.Close()
    -- The weekly dungeon quest: not taken yet, then in the log. Classic Era has none.
    ns.Engine.SetEnabled("weekly", true); ns.Engine.Pin("weekly"); ctx.advance(3); ns.UI.Open("goals"); ctx.advance(0.2)
    local function down(f) if f.SetVerticalScroll and f:IsVisible() then f:SetVerticalScroll(900) end; for _, c in ipairs({ f:GetChildren() }) do down(c) end end
    down(ns.UI.window.frame or ns.UI.window); ctx.advance(0.2); ctx.capture("weekly-goals")
    local named, count = A.questName, A.itemCount
    A.questName = function(id) return id == 0 and "the weekly dungeon quest" or id == 96075 and "In Demand - Blackrock Legal Records" or named(id) end
    A.itemCount = function(id) return id > 272000 and id < 272100 and 0 or count(id) end
    ns.UI.sheet = "in:brd"; ns.UI.Open("sheet"); ctx.advance(0.2); ctx.capture("weekly-sheet"); ns.UI.Open("route"); ctx.advance(0.2); ctx.capture("weekly-ask")
    local took = A.onQuest; A.onQuest = function(id) return id == 96075 or took(id) end; ns.Engine.Refresh("goals"); ctx.advance(3); ns.UI.window.Refresh(); ctx.advance(0.2); ctx.capture("weekly-taken")
    A.onQuest, A.questName, A.itemCount = took, named, count; ns.Engine.Pin(nil); ns.Engine.SetEnabled("weekly", false); ctx.advance(3)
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
    ns.Settings.Set("show.raid-quests", false); ns.Themes().SetLook({ opacity = 0.45 }); ns.UI.Open("route"); ctx.advance(3); ctx.capture("window-filtered")
    ns.Settings.Set("theme", "frostguard"); ctx.advance(2); ctx.capture("window-theme")
    ns.Settings.Set("theme", "classic"); ns.Settings.Set("show.raid-quests", true); ns.Themes().SetLook({ opacity = false }); ctx.advance(2)
    -- The next dungeon, with invented numbers.
    local function pick(key, name, all, secs, stops, quests, by) by = by or {}; return { key = key, name = name, all = all, secs = secs, stops = stops, quests = quests, by = by, names = { a = "Sample Depths" }, visits = { { key = "a", name = "Sample Depths", n = 2, after = { [2] = { type = "Turn In", ref = 1001, same = "x" } } }, { key = "b", name = "Sample Spire", n = 1, after = {} } } } end
    local best, base = pick("in:a", "Sample Hall", 5, 9000, 5, 3, { a = 2 }), pick("in:b", "Sample Depths", 6, 8000, 0, 2, { a = 3 })
    ns.Engine.next = { sign = "x", log = { have = 39, max = 40 }, best = best, base = base, now = best, list = { best, base, pick("in:c", "Sample Spire", 5, 12000, 1, 1, { a = 2 }) }, no = { { key = "in:d", name = "Sample Terrace", need = 4 } } }
    ns.Engine.route.log = { have = 39, max = 40 }
    ns.UI.Open("route"); ctx.advance(0.1); ns.UI.window.Refresh(); ctx.advance(0.1); ctx.capture("next-closed")
    local hand = ns.Words.HandIns; ns.Words.HandIns = function() return { "Sample Giver", "Second Giver", "Third Giver" }, 5, "Sample Hall" end
    ns.UI.window.Refresh(); ctx.advance(0.1); ctx.capture("next-handin"); ns.Words.HandIns = hand
    ns.UI.choices = true; ns.UI.window.Refresh(); ctx.advance(0.1); ctx.capture("next-open")
    ns.Engine.next.now, ns.UI.choices = base, nil; ns.UI.window.Refresh(); ctx.advance(0.1); ctx.capture("next-chosen"); ns.Engine.next = nil
    ns.UI.window.Close()
    for _, page in ipairs({ "home", "navigation", "appearance", "advanced", "profiles", "about" }) do ns.OpenSettings(page); ctx.advance(0.2); ctx.capture("settings-" .. page) end
    ns.OpenSettings("appearance"); ctx.advance(0.2)
    for i, tab in ipairs({ "theme", "notices", "tracker" }) do ns.window.tabs.buttons[i]:Click(); ctx.advance(0.3); ctx.capture("settings-appearance-" .. tab) end
    ns.OpenSettings("about"); ctx.advance(0.2); ns.window.tabs.buttons[2]:Click(); ctx.advance(0.3); ctx.capture("settings-about-cli")
    -- A profile from an older version, with its own theme, size and opacity.
    local old = ns.db.profile
    old.theme, old.hud.scale, old.hud.background, old.hud.text = "frostguard", 120, 50, 80
    for k in pairs(old.look) do old.look[k] = nil end
    ns.db.global.notices, ns.db.global.start = nil, nil
    ctx.reload(); ctx.advance(4); ns = ctx.ns
    ns.OpenSettings("appearance"); ctx.advance(1)
    for i, tab in ipairs({ "theme", "notices", "tracker" }) do ns.window.tabs.buttons[i]:Click(); ctx.advance(0.3); ctx.capture("settings-existing-" .. tab) end
end)
