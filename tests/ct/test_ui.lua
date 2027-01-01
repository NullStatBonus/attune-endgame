local ct = ...

local function stage(ctx)
    local ns = ctx.ns
    local A, world = ns.Adapter, { at = { 0, -4821, -1155 }, quests = {} }
    A.position = function() return world.at end
    A.faction = function() return "Alliance" end
    A.class = function() return "MAGE" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 100 end
    A.questDone = function(id) return world.quests[id] == true end
    A.onQuest = function() return false end
    A.questName = function(id) return "Quest " .. id end
    A.npcName = function(id) return "Boss " .. id end
    A.itemName = function(id) return "Item " .. id end
    A.itemCount = function() return 0 end
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test"); ctx.advance(3)
    ns.Intro.Stop() -- it opens once for someone new; test_intro.lua covers it
    return ns, world
end
local function bare(text) return text and (text:gsub("|T.-|t%s*", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function shown(list) local o = {}; for i, r in ipairs(list) do o[i] = bare(r.title) end; return table.concat(o, "\n") end

ct.test("the tracker shows the current step in words", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.ok(ns.UI.hud:IsVisible(), "tracker visible")
    ctx.eq(ns.UI.hud.title:GetText(), "Accept Quest 1001")
    ctx.ok(not ns.UI.FlightNote(), "at 60 every flight point counts as known")
    ns.Adapter.level = function() return 50 end
    ctx.ok(ns.UI.FlightNote(), "below 60 it says flight points are unknown")
end)

ct.test("the route window numbers stops and opens their steps", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.slash("/aeg")
    ctx.ok(ns.UI.window.frame:IsVisible(), "window visible")
    local text = shown(ns.UI.lists.route.items)
    ctx.ok(text:find("1. Accept Quest 1001", 1, true) and text:find("1.1", 1, true) and text:find("Run Blackrock Depths", 1, true), text)
    ctx.slash("/aeg")
    ctx.ok(not ns.UI.window.frame:IsShown(), "second /aeg closes it")
end)

ct.test("every tab draws, and completed steps are listed", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    world.quests[1001] = true
    ns.Engine.Refresh("test"); ctx.advance(3)
    for _, tab in ipairs({ "route", "sheet", "goals", "done" }) do ns.UI.Open(tab); ctx.advance(0.1) end
    ctx.ok(shown(ns.UI.lists.done.items):find("Hand in Quest 1001", 1, true), shown(ns.UI.lists.done.items))
    ns.UI.Open("sheet")
    local sheet = shown(ns.UI.lists.sheet.items)
    ctx.ok(sheet:find("Collect first", 1, true) and sheet:find("Collect Item 5001 (0 of 3)", 1, true), sheet)
end)

ct.test("snoozed stops can be brought back", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local stop = ns.Engine.route.stops[1]
    ns.db.char.skip = { old = { stop = "old", name = "Old" } } -- set aside for good before 0.3.0
    ns.Engine.Snooze(stop, 3600, "Sample"); ctx.advance(3)
    ctx.eq(ns.db.char.skip.old, nil)
    ctx.ok(ns.Engine.route.stops[1].key ~= stop.key, "left the route")
    ctx.eq(#ns.Engine.Aside(), 1)
    ns.Engine.Wake(stop.key); ctx.advance(3)
    ctx.eq(ns.Engine.route.stops[1].key, stop.key)
    ns.Engine.Snooze(stop, 60, "Sample"); ctx.advance(3)
    ctx.ok(ns.Engine.route.stops[1].key ~= stop.key, "snoozed")
    ctx.advance(70)
    ctx.eq(#ns.Engine.Aside(), 0)
    ctx.eq(ns.Engine.route.stops[1].key, stop.key)
end)

ct.test("the buttons act on the open stop, and custom time limits are shown", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("route")
    local list = ns.UI.lists.route
    ctx.ok(list.items[1].title:find("cffffd100", 1, true), "the current stop is gold")
    local second = ns.Engine.route.stops[2].key
    ns.UI.Pick("s2")
    ns.UI.snooze.buttons[1]:Click()
    ctx.eq(#ns.UI.menu.buttons, 4)
    ns.UI.menu.buttons[2]:Click(); ctx.advance(3)
    ctx.eq(ns.Engine.Aside()[1].key, second)
    ctx.ok(math.abs(ns.Engine.Aside()[1].till - time() - 4 * 3600) < 10, "4 hours")
    ctx.ok(list.items[1].title:find("Snoozed", 1, true) and list.items[1].trailing:find("Undo", 1, true), "undo comes first")
    ns.UI.Pick(list.items[1].id); ctx.advance(3)
    ctx.eq(#ns.Engine.Aside(), 0)
    ctx.slash("/aeg time 240"); ctx.advance(3)
    ctx.eq(ns.Words.Time(ns.Engine.budget), "4 h")
end)

ct.test("a stop exactly at the travel limit counts, and the open window follows a new limit", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, U = ns.Engine, ns.UI
    local stops = E.route.stops
    ctx.ok(#stops >= 3, "enough stops")
    E.Retime = function() end -- the times are invented
    for i, s in ipairs(stops) do s.road = i * 600 end
    U.Open("route")
    -- How many stops the summary counts, and how many are listed before the line.
    local function look(minutes)
        E.Budget(minutes); ctx.advance(0.3)
        local listed
        for i, item in ipairs(U.lists.route.items) do if item.id == "late" then listed = i > 1 and U.lists.route.items[i - 1].id or "none" end end
        local text = U.sum:GetText():gsub("|c%x%x%x%x%x%x%x%x", "")
        return text:match("(%d+) of %d+ stops fit") or text, listed
    end
    local n, last = look(20)
    ctx.eq(n, "2", "exactly at the second stop"); ctx.ok(stops[2].beyond == false and stops[3].beyond == true, "the third is late")
    ctx.ok(last and last ~= "none", "the line comes after a stop")
    ctx.eq((look(19)), "1", "just below it"); ctx.eq((look(21)), "2", "just above it"); ctx.eq((look(30)), "3", "the window follows")
    ctx.ok(look(5):find("No stop fits", 1, true), "none fits")
    local text, line = look(nil)
    ctx.ok(not text:find("fit", 1, true), text); ctx.eq(line, nil, "no line without a limit")
end)

ct.test("the title opens the choice of the persona, and it takes a first goal back", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, S, P = ns.UI, ns.Settings, ns.Personas
    ctx.eq(ns.db.profile.order, "short", "the default")
    ctx.ok(P.Order() and #P.Order() > 30, "a prepared order")
    ns.db.char.pin = "brd"
    U.Open("route"); U.pick.buttons[1]:Click()
    ctx.ok(U.orders.frame:IsShown(), "the personas above the goals")
    U.orders.buttons[1]:Click(); ctx.advance(3); ctx.eq(ns.db.profile.order, "complete-attunements"); ctx.eq(ns.db.char.pin, nil)
    U.pick.buttons[1]:Click(); U.orders.buttons[2]:Click(); ctx.advance(3)
    ctx.eq(ns.db.profile.order, "attunements"); ctx.eq(P.Kept().id, "raider")
    ctx.ok(#P.Order() > 30, "a prepared order too"); ctx.eq(ns.Engine.ask, nil, "attunements decide the next dungeon")
    ctx.ok(ns.Engine.route and #ns.Engine.route.stops > 0, "a route")
    ns.db.char.pin = "brd"
    S.Set("order", "short"); ctx.eq(ns.db.profile.order, "short"); ctx.eq(ns.db.char.pin, nil, "the command takes a first goal back too")
    S.Set("order", "fastest"); ctx.eq(ns.db.profile.order, "short", "an unknown value changes nothing")
    P.Choose("collector"); ctx.eq(P.Order(), nil, "the set chain has no prepared order")
end)

ct.test("the goal table sorts, filters, and puts a goal first", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U = ns.UI
    U.Open("route"); U.pick.buttons[1]:Click()
    ctx.ok(U.goalTable.frame:IsShown() and not U.lists.route.frame:IsShown(), "the table takes the place of the list")
    local rows = U.GoalRows()
    ctx.ok(#rows > 1, "goals")
    local seen
    for i, r in ipairs(rows) do
        ctx.ok(r.p.done + r.p.log + r.p.collect <= r.p.all, r.id .. " adds up")
        if r.off then seen = true; ctx.ok(r.disabledReason, r.id) else ctx.ok(not seen, "goals without a stop come last"); ctx.ok(i == 1 or rows[i - 1].by.left <= r.by.left, "least time first") end
    end
    for _, id in ipairs({ "goal", "quests", "left", "status" }) do for _, dir in ipairs({ "asc", "desc" }) do U.sort = { id, dir }; U.window.Refresh() end end
    ctx.ok(not U.snooze.frame:IsShown(), "Snooze is only on the route")
    ctx.ok(not (U.menu and U.menu.frame:IsShown()), "no snooze while the stops are hidden")
    U.kind = "dungeon"
    for _, r in ipairs(U.GoalRows()) do ctx.eq(r.what, "Dungeon") end
    U.kind = "all"
    U.Choose("brd"); ctx.advance(3)
    ctx.eq(ns.db.char.pin, "brd")
    ctx.ok(not U.goalTable.frame:IsShown() and U.bar:IsShown() and U.clear.frame:IsShown(), "the bar shows above the stops")
    ctx.ok(U.hud.clear.frame:IsShown() and bare(U.hud.name:GetText()) == "Blackrock Depths", U.hud.name:GetText())
    U.clear.buttons[1]:Click(); ctx.advance(3)
    ctx.eq(ns.db.char.pin, nil)
    ctx.ok(not U.bar:IsShown() and not U.hud.clear.frame:IsShown(), "cleared")
    ctx.ok(U.hud.bar:IsShown() and bare(U.hud.name:GetText()) ~= "Attune Endgame", "the tracker goes on with the next dungeon")
end)

ct.test("a dungeon says ready to enter once its quests are collected", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local function run() for _, s in ipairs(ns.Engine.route.stops) do if s.place.instance and s.place.instance.key == "brd" then return s end end end
    local goal
    for _, g in ipairs(ns.Engine.goals) do if g.key == "brd" then goal = g end end
    local p = ns.Words.Progress(goal, ns.Engine.route)
    ctx.ok(p.collect > 0 and not p.ready, "quests are missing")
    local text, yes = ns.Words.Ready(ns.Engine.route, run())
    ctx.ok(not yes and text:find("before you enter", 1, true), text)
    -- A snoozed quest is still missing.
    for _, s in ipairs(ns.Engine.route.stops) do if not s.place.instance and s.goals.brd then ns.Engine.Snooze(s, 3600, "Sample"); break end end
    ctx.advance(3)
    ctx.ok(not ns.Words.Progress(goal, ns.Engine.route).ready, "snoozed is not collected")
    ns.db.char.skip = nil; ns.Engine.Refresh("test"); ctx.advance(3)
    -- Taken in a fight: no new plan yet, but the sentence knows.
    ns.Adapter.onQuest = function() return true end
    ctx.ok(select(2, ns.Words.Ready(ns.Engine.route, run())), "asks the quest log each time")
    ns.Engine.Refresh("test"); ctx.advance(3)
    p = ns.Words.Progress(goal, ns.Engine.route)
    ctx.ok(p.ready and p.collect == 0 and p.log > 0 and p.done == 0, ("%d collect, %d in log"):format(p.collect, p.log))
    text, yes = ns.Words.Ready(ns.Engine.route, run())
    ctx.ok(yes and text:find("Ready to enter", 1, true), text)
    ns.Adapter.onQuest = function() return false end
    ctx.ok(not select(2, ns.Words.Ready(ns.Engine.route, run())), "a quest given up in a fight is missing")
end)

ct.test("the checklist skips ways not taken and finds quests that goals share", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    world.quests[1] = true
    local brd
    for _, e in ipairs(ns.Instances) do if e.key == "brd" then brd = e end end
    local spot, inside = { key = "a", at = { 0, 0, 0 } }, { key = "in:brd", at = { 0, 9, 9 }, instance = brd, name = "Blackrock Depths" }
    local function goal(key, list)
        local g = { key = key, entry = brd, steps = {}, order = {} }
        for _, s in ipairs(list) do s.needs = s.needs or {}; s.ref = s.ref or 1; g.steps[s.id] = s; g.order[#g.order + 1] = s end
        return g
    end
    local function pickup(id, ref) return { id = id, type = "Pick Up", ref = ref, same = "Pick Up:" .. ref, place = spot } end
    local one = goal("one", { pickup("a1", 1), pickup("a2", 2), pickup("a3", 3), { id = "a4", type = "Kill", same = "k1", needs = { "a5", "a3" }, place = inside },
        { id = "a5", type = "Spacer", same = "s", any = true, needs = { "a1", "a2" } } })
    local two = goal("two", { pickup("b3", 3), { id = "b4", type = "Kill", same = "k2", needs = { "b3" }, place = inside } })
    ns.Engine.active, ns.Engine.done = { one, two }, { a1 = true }
    local run = { number = 2, key = "in:brd", place = inside, steps = {}, ids = { "a4", "b4" }, goals = { one = true, two = true }, travel = 1, work = 1 }
    -- Only the second goal's copy of quest 3 is on the route.
    local route = { stops = { { number = 1, key = "a", place = spot, steps = {}, ids = { "b3" }, goals = { two = true }, travel = 1, work = 1 }, run }, blocked = {} }
    local sheet = ns.Words.Sheet(route, run)
    ctx.eq(#sheet.collect, 2); ctx.eq(sheet.got, 1); ctx.eq(sheet.missed, 0)
    ctx.ok(ns.Words.Ready(route, run):find("Collect 1 more", 1, true), ns.Words.Ready(route, run))
    -- A later visit is another run: its quest is offered only after this one. A snoozed quest would be missed.
    local again = pickup("c2", 5); again.needs = { "c1" }
    local late = goal("late", { { id = "c1", type = "Kill", same = "k3", place = inside }, again, { id = "c3", type = "Kill", same = "k4", needs = { "c2" }, place = inside } })
    ns.Engine.active = { late }
    run.ids = { "c1" }
    for _, more in ipairs({ true, false }) do
        route.stops[3] = more and { number = 3, key = "a", place = spot, steps = {}, ids = { "c2" }, goals = { late = true }, travel = 1, work = 1 } or nil
        route.stops[4] = more and { number = 4, key = "in:brd", place = inside, steps = {}, ids = { "c3" }, goals = { late = true }, travel = 1, work = 1 } or nil
        sheet = ns.Words.Sheet(route, run)
        ctx.eq(#sheet.collect, 0); ctx.eq(#sheet.run, 1); ctx.eq(sheet.missed, 0)
    end
    again.needs = {}
    route.blocked = { { goal = late, step = again, skipped = true } }
    ctx.eq(ns.Words.Sheet(route, run).missed, 1)
    ns.Engine.done = { a1 = true } -- a new plan
    ctx.eq((ns.Words.Ready(route, run)), "Without Quest 5: it is not on your route")
    -- Planned after this run: say which quest and where, in the tracker and on the checklist.
    route.blocked, route.stops[3] = {}, { number = 3, key = "a", place = spot, steps = {}, ids = { "c2" }, goals = { late = true }, travel = 1, work = 1 }
    ns.Engine.done = {}
    ctx.eq((ns.Words.Ready(route, run)), "Too early for Quest 5: it starts at stop 3")
    ctx.eq((ns.Words.Prep(route, run)), "Too early for Quest 5: it starts at stop 3")
    ctx.eq((select(2, ns.Words.Prep(route, run))), "1 quest not in time")
    -- The goal says the same as the checklist of its run.
    local own = run.goals.late
    run.goals.late = true
    local head, _, kind = ns.Words.Status(late, route, ns.Words.Progress(late, route))
    ctx.eq(head, "1 quest not in time"); ctx.eq(kind, "wait")
    run.goals.late = own
    local plan = ns.Engine.route
    ns.Engine.route = route; route.seconds = 1; ns.UI.Open("sheet"); ns.UI.window.Refresh()
    local rows = shown(ns.UI.lists.sheet.items)
    ctx.ok(rows:find("Starts after this run: go there first, or come back later\nAccept Quest 5", 1, true) and not rows:find("Collect first", 1, true), rows)
    ctx.ok(ns.UI.sum:GetText():find("Needs a group", 1, true), ns.UI.sum:GetText())
    ns.UI.window.Close(); ns.Engine.route, ns.Engine.done, route.stops[3] = plan, { a1 = true }, nil
    route.blocked = { { goal = late, step = again, skipped = true } }
    ctx.eq((ns.Words.Status(late, route, ns.Words.Progress(late, route))), "Snoozed")
    -- Beyond the end of a long route: the time says so, and the goal can still be chosen.
    route.blocked, route.more, run.goals.late = {}, true, true
    local cut = ns.Words.Progress(late, route)
    ctx.ok(cut.cut and ns.Words.Left(cut):find("over", 1, true), "not all of it is planned")
    local none = { stops = {}, blocked = {}, more = true }
    ctx.eq(select(3, ns.Words.Status(late, none, ns.Words.Progress(late, none))), "later")
    route.more, ns.Engine.active = nil, { one, two }
    -- A goal that only lists taking a quest still counts it once it is handed in.
    local p = ns.Words.Progress(one, route)
    ctx.eq(p.done, 1); ctx.eq(p.all, 2)
end)

-- One run of Blackrock Depths with steps of our own: { type, item, creature or quest, more }.
local function brdRun(ns, list)
    local brd
    for _, e in ipairs(ns.Instances) do if e.key == "brd" then brd = e end end
    local inside = { key = "in:brd", at = brd.at, instance = brd, name = "Blackrock Depths" }
    local goal, stop = { key = "brd", entry = brd, class = 2, steps = {}, order = {} }, { number = 1, key = "in:brd", place = inside, steps = {}, ids = {}, goals = { brd = true }, goalCount = 1, serves = {}, travel = 60, road = 60, work = 1, legs = {}, peak = 0, net = 0 }
    for i, s in ipairs(list) do
        local step = { id = "x" .. i, type = s[1], ref = s[2], count = s[3] or 1, needs = {}, text = "", same = s[1] .. ":" .. s[2] .. ":", place = inside }
        goal.steps[step.id], goal.order[i], stop.steps[i], stop.ids[i] = step, step, step, step.id
    end
    ns.Engine.active, ns.Engine.done, ns.Engine.goals, ns.Engine.next, ns.Engine.trip = { goal }, {}, { goal }, nil, nil
    ns.Engine.route = { stops = { stop }, blocked = {}, seconds = 60, hidden = 0 }
    ns.Words.at = "in:brd"
    return stop
end

ct.test("a step says whom, where, how and for which quest", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local W, U = ns.Words, ns.UI
    local held, bags, bank = { [4024] = true }, {}, {}
    ns.Inside = {} -- as listed below: their order has a test of its own
    ns.Adapter.onQuest = function(id) return held[id] == true end
    ns.Adapter.inBags = function(id) return bags[id] or 0 end
    ns.Adapter.itemCount = function(id) return (bags[id] or 0) + (bank[id] or 0) end
    local stop = brdRun(ns, { { "Item", 11230 }, { "Item", 11129, 10 }, { "Pick Up", 4201 }, { "Turn In", 4241 } })
    bags[11231] = 1
    local lines, _, at, _, of = W.Lines(stop)
    ctx.eq(bare(lines[1]), "Kill Bael'Gar"); ctx.eq(at, 1); ctx.eq(of[1].nth, 1); ctx.eq(of[1].id, stop.steps[1].id)
    ctx.eq(bare(lines[2]), "Use the Altered Black Dragonflight Molt on Bael'Gar's body")
    ctx.ok(bare(W.Detail(of[1])):find("The western end of the Dark Iron Highway · Boss: see the dungeon map · For Quest 4024", 1, true), W.Detail(of[1]))
    ctx.ok(lines[3]:find("(0 of 10)", 1, true), lines[3])
    ctx.eq(lines[4], "Accept Quest 4201. This quest takes 2 visits")
    ctx.eq(bare(lines[5]), "Kill High Interrogator Gerstahn"); ctx.ok(lines[6]:find("Hand in Quest 4241", 1, true), lines[6])
    -- The mouseover: short lines, and what completes the step.
    local tip = bare(W.Tip(of[1], nil, "click"))
    for _, text in ipairs({ "Kill Bael'Gar\nBlackrock Depths\n", "In your bags: Item 11231", "Next: Use the Altered Black Dragonflight Molt", "Quest: Quest 4024", "Hand in to: Cyrus Therepentous", "Done when the boss is dead." }) do ctx.ok(tip:find(text, 1, true), text .. " in " .. tip) end
    ctx.ok(not tip:find("prerequisite", 1, true), "the whole story is for the details window")
    U.Refresh()
    ctx.eq(U.hud.now:GetText(), lines[1])
    ctx.ok(U.hud.where:GetText():find("The western end of the Dark Iron Highway", 1, true), U.hud.where:GetText())
    ctx.eq(U.hud.whom:GetText(), "For Quest 4024")
    -- One action at a time: the button, a boss that falls, and an item in the bags each bring the next one.
    ctx.ok(U.hud.tick.frame:IsShown(), "a kill can be ticked"); U.hud.tick.buttons[1]:Click(); ctx.advance(0.1)
    ctx.eq(select(3, W.Lines(stop)), 2); ctx.eq(bare(U.hud.now:GetText()), bare(lines[2]))
    ctx.ok(not U.hud.tick.frame:IsShown(), "the last action ends with the step itself")
    ns.Engine.Mark(W.Parts(stop.steps[1])[1], false); ctx.eq(select(3, W.Lines(stop)), 1)
    ns.Engine.events.ENCOUNTER_END(nil, 235, "x", 1, 5, 1); ctx.eq(W.Parts(stop.steps[1])[1].finished, false, "taken back by hand stays so")
    ns.db.char.parts = nil; ctx.eq(W.Parts(stop.steps[1])[1].finished, true)
    ns.Engine.events.ENCOUNTER_END(nil, 227, "x", 1, 5, 1); ctx.eq(W.Parts(stop.steps[4])[1].finished, false, "dead, but her key is not looted")
    bags[11140] = 1; ctx.eq(W.Parts(stop.steps[4])[1].finished, true, "the key is in the bags")
    -- Given up: a new start begins with the first action.
    ns.Engine.Mark(W.Parts(stop.steps[1])[1], true); ns.Engine.events.QUEST_REMOVED(nil, 4024); ctx.eq(next(ns.db.char.parts), nil)
    -- Lost: every window says so, and the dungeon is not ready.
    bags[11231] = nil
    stop = brdRun(ns, { { "Item", 11230 }, { "Pick Up", 4201 } })
    ctx.ok(W.Lines(stop, true)[2]:find("You need Item 11231, and it is not in your bags or your bank", 1, true), W.Lines(stop, true)[2])
    ctx.eq(select(2, W.Ready(ns.Engine.route, stop)), false)
    -- In the bank: named as such on the checklist.
    bank[11231] = 1
    ctx.eq(W.Without(stop.steps[1]), nil)
    U.Open("sheet"); U.window.Refresh()
    local sheet = shown(U.lists.sheet.items)
    ctx.ok(sheet:find("Take Item 11231 from your bank", 1, true), sheet)
    ctx.ok(sheet:find("Kill Bael'Gar", 1, true), sheet)
end)

ct.test("the details window tells everything about a step, and says what completes it", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.Inside = {} -- as listed below
    local W, U, E = ns.Words, ns.UI, ns.Engine
    ns.Adapter.onQuest = function(id) return id == 4024 end
    ns.Adapter.inBags = function(id) return id == 11231 and 1 or 0 end
    ns.Adapter.itemCount = ns.Adapter.inBags
    local stop = brdRun(ns, { { "Item", 11230 }, { "Item", 11309 } })
    U.Refresh()
    local function text() local out = {}; for _, s in ipairs(U.parts.lines) do if s:IsShown() then out[#out + 1] = bare(s:GetText()) end end; return table.concat(out, "\n") end
    -- A right-click on the tracker: the current step, and the window goes along with it.
    U.hud:GetScript("OnMouseUp")(U.hud, "RightButton"); ctx.advance(0.1)
    ctx.ok(U.detail.frame:IsShown() and not (U.window and U.window.frame:IsShown()), "the details, not the route")
    for _, want in ipairs({ "Kill Bael'Gar", "Blackrock Depths", "In your bags: Item 11231", "All steps here", "2. Use the Altered Black Dragonflight Molt", "What completes it\nDone when the boss is dead.", "Hand in to: Cyrus Therepentous", "bring his Altered Black Dragonflight Molt" }) do ctx.ok(text():find(want, 1, true), want .. " in " .. text()) end
    U.parts.tick.buttons[1]:Click(); ctx.advance(0.1)
    ctx.eq(select(3, W.Lines(stop)), 2); ctx.ok(text():find("^Use the Altered Black Dragonflight Molt"), text())
    ctx.ok(not U.parts.tick.frame:IsShown(), "this one ends with the item")
    -- A click on a step of the route: that step, whatever the tracker is at. It is not marked as done.
    U.Open("route"); U.Pick("s1.3"); ctx.advance(0.1)
    local d, r = U.detail.frame, U.window.frame
    ctx.ok(d:GetRight() <= r:GetLeft() or d:GetLeft() >= r:GetRight(), "beside the route, not on top of it")
    ctx.ok(text():find("^Open the 12 relic coffer doors"), text()); ctx.ok(text():find("Click Done when you did it", 1, true), text())
    ctx.eq(W.Parts(stop.steps[2])[1].finished, false)
    U.Pick("s1.1"); ctx.advance(0.1); ctx.ok(U.parts.back.frame:IsShown(), "a finished one can be taken back")
    U.parts.back.buttons[1]:Click(); ctx.advance(0.1); ctx.eq(select(3, W.Lines(stop)), 1)
    -- The last action of a step ends with the step: a recipe that is not looted yet, not only the boss.
    ctx.ok(W.Proof(W.Parts(stop.steps[1])[2]):find("Done when you have", 1, true), W.Proof(W.Parts(stop.steps[1])[2]))
    -- On the way there: the walk, and what follows it.
    stop.legs, W.at = { { kind = "walk", at = stop.place.at, secs = 600, name = "Blackrock Depths" } }, nil
    E.trip = { key = stop.key, legs = stop.legs, now = 1, since = 0, steps = stop.steps }; U.Refresh(); U.Details(); ctx.advance(0.1)
    ctx.ok(text():find("Done when you get there", 1, true) and text():find("From here", 1, true) and not text():find("^Way"), text())
    stop.legs, W.at, E.trip = {}, stop.key, nil; U.Refresh()
    -- The mouseover of the tracker.
    U.hud:GetScript("OnEnter")(U.hud); ctx.ok(GameTooltip:IsShown() and GameTooltip:IsOwned(U.hud)); U.hud:GetScript("OnLeave")(U.hud); ctx.ok(not GameTooltip:IsShown())
end)

ct.test("a dungeon says when and why the route comes back to it", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, W = ns.UI, ns.Engine, ns.Words
    local stop = brdRun(ns, { { "Item", 11230 } })
    U.DrawTracker(); ctx.ok(not U.hud.back:IsShown(), "the last run there")
    local step = { id = "x", type = "Turn In", ref = 4022, quest = 4022, needs = {}, place = { key = "p", name = "Cyrus Therepentous" } }
    E.route.visits = { { key = stop.key, name = stop.place.name, n = 2, after = { [2] = step }, quests = { {}, { 4024 } } } }
    U.DrawTracker(); ctx.ok(U.hud.back:IsShown() and U.hud.back:GetText():find("You come back here after: ", 1, true), U.hud.back:GetText())
    U.Details(); ctx.advance(0.1)
    local text = {}; for _, s in ipairs(U.parts.lines) do if s:IsShown() then text[#text + 1] = s:GetText() end end; text = table.concat(text, "\n")
    ctx.ok(text:find("Another run", 1, true) and text:find("You come back here after: ", 1, true) and text:find("For: ", 1, true), text)
    E.route.visits[1].n, E.route.visits[1].after = 3, {}
    ctx.eq(W.Return(E.route, stop), "Your route comes back here 2 more times.")
    local again = { key = stop.key, place = stop.place }
    E.route.stops = { stop, { key = "p", place = { name = "P" } }, again }
    ctx.eq(W.Return(E.route, again), "Your route comes back here later.", "the second of three runs")
    E.route.visits[1].n = 2; ctx.eq(W.Return(E.route, again), nil, "the last run")
end)

ct.test("a place in the details window is a link that moves the waypoint", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local U, E, T, set = ns.UI, ns.Engine, ns.Travel, nil
    ns.Nav.Set = function(_, t) set = t; return { kind = "native" } end
    ns.Adapter.onQuest = function(id) return id == 4024 end
    local stop = brdRun(ns, { { "Item", 11230 } })
    E.Aim(); U.Refresh(); U.Details(); ctx.advance(0.1)
    -- The dungeon leads to its door, the quest to whom it is handed in to.
    local door, cyrus = U.parts.links[1], U.parts.links[2]
    ctx.ok(door:IsShown() and cyrus:IsShown()); ctx.ok(T.Distance(door.to.at, stop.place.at) < 1, "the door")
    local blue = 0
    for _, s in ipairs(U.parts.lines) do if s:IsShown() and s:GetText() == ns.Words.Tone("link", stop.place.name) then blue = blue + 1 end end
    ctx.eq(blue, 1, "the dungeon looks like a link")
    cyrus:Click(); ctx.advance(0.1)
    ctx.eq(set[2], "Cyrus Therepentous"); ctx.eq(set[3], 1428); ctx.ok(math.abs(set[4] - 0.95) < 0.01, set[4])
    ctx.ok(U.parts.route.frame:IsShown() and U.TrackerNote():find("Cyrus Therepentous", 1, true), "the player sees where it leads")
    E.aimed = nil; set = nil; E.Aim(); ctx.eq(set[2], "Cyrus Therepentous", "a new plan leaves it there")
    U.parts.links[2]:Click(); ctx.eq(E.detour, nil, "a second click goes back"); ctx.advance(0.1); ctx.ok(not U.parts.route.frame:IsShown())
    U.parts.links[2]:Click(); U.parts.route.buttons[1]:Click(); ctx.eq(E.detour, nil, "so does the button")
    U.parts.links[2]:Click(); world.at = { unpack(E.detour.at) }; E.last = world.at; ctx.advance(6); ctx.eq(E.detour, nil, "there: the route goes on")
end)

-- One stop outside with steps of our own, and a trip that is on its last walk.
local function outside(ns, place, list)
    local at = ns.Travel.ToWorld(place[1], place[2] / 100, place[3] / 100)
    local spot = { key = place.key, at = at, map = place[1], name = place.name }
    local stop = { number = 1, key = place.key, place = spot, steps = {}, ids = {}, goals = { brd = true }, goalCount = 1, serves = {}, travel = 600, road = 600, work = 1, peak = 0, net = 0,
        legs = { { kind = "walk", at = at, secs = 600, name = place.name } } }
    for i, s in ipairs(list) do stop.steps[i] = { id = "o" .. i, type = s[1], ref = s[2], count = 1, needs = {}, text = "", same = s[1] .. ":" .. s[2] .. ":", place = spot }; stop.ids[i] = "o" .. i end
    ns.Engine.done, ns.Engine.trip, ns.Engine.aimed = {}, nil, nil
    ns.Engine.route = { stops = { stop }, blocked = {}, seconds = 600, hidden = 0 }
    return stop
end

ct.test("each action outside has its own waypoint", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, set = ns.Engine, nil
    ns.Nav.Set = function(_, t) set = t; return { kind = "native" } end
    outside(ns, { 1447, 64, 20, key = "do:86746" }, { { "Work", 86746 } })
    world.at = ns.Travel.ToWorld(1447, 0.4, 0.5); E.last = world.at
    local stop = E.route.stops[1]
    E.trip = { key = stop.key, legs = stop.legs, now = 1, since = 0, steps = stop.steps }
    E.Aim()
    ctx.eq(set and set[2], "Do the objectives of Quest 86746", "a place without a name says what to do there")
    E.Detour({ name = "?", at = { 1, 0, 0 } }); ctx.eq(set[2], "The place you chose"); E.Detour()
    ctx.ok(set and math.abs(set[4] - 0.66) < 0.002 and math.abs(set[5] - 0.165) < 0.002, set and set[4] .. " " .. set[5] or "none")
    E.Mark(ns.Words.Parts(E.route.stops[1].steps[1])[1], true); ctx.advance(0.1)
    ctx.ok(math.abs(set[4] - 0.62) < 0.002 and math.abs(set[5] - 0.25) < 0.002, set[4] .. " " .. set[5])
end)

ct.test("a door that is hard to find has its way shown point by point", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, W, T, set = ns.Engine, ns.Words, ns.Travel, nil
    ns.Nav.Set = function(_, t) set = t; return { kind = "native" } end
    local stop = brdRun(ns, { { "Item", 11230 } })
    stop.legs = { { kind = "walk", at = stop.place.at, secs = 600, name = "Blackrock Depths" } }
    W.at = nil
    world.at = T.ToWorld(1428, 0.4, 0.4); E.last = world.at
    E.trip = { key = stop.key, legs = stop.legs, now = 1, since = 0, steps = stop.steps }
    E.Aim()
    ctx.ok(math.abs(set[4] - 0.294) < 0.002 and math.abs(set[5] - 0.383) < 0.002, "the gate on the side of the player: " .. set[4] .. " " .. set[5])
    ctx.eq(set[2], "Way to Blackrock Depths")
    local lines, _, at = W.Lines(stop)
    ctx.eq(lines[at], "Ride up the ramp to the gate of Blackrock Mountain")
    world.at = T.ToWorld(1428, 0.294, 0.383); E.last = world.at; E.Arrive()
    lines, _, at = W.Lines(stop); ctx.eq(lines[at], "Follow the path up to the bridge over the lava")
    -- The bridge is right above a later point of the way: standing on it does not skip what lies between.
    world.at = T.ToWorld(1428, 0.271, 0.25); E.last = world.at; E.Arrive()
    lines, _, at = W.Lines(stop); ctx.eq(lines[at], "Take the big chain down to the rock that hangs in the middle")
    E.Arrive(); ctx.eq(select(3, W.Lines(stop)), at, "still there")
    local function aims(p, what) ctx.ok(T.Distance(T.ToWorld(set[3], set[4], set[5]), T.ToWorld(1428, p[1], p[2])) < 5, what) end
    aims({ 0.303, 0.242 }, "the waypoint is at the chain")
    world.at = T.ToWorld(1428, 0.303, 0.242); E.last = world.at; E.Arrive()
    lines, _, at = W.Lines(stop); ctx.eq(lines[at], "Go down through the tomb inside the rock"); aims({ 0.293, 0.287 }, "the tomb")
    world.at = T.ToWorld(1428, 0.293, 0.287); E.last = world.at; E.Arrive()
    lines, _, at = W.Lines(stop); ctx.eq(lines[at], "Walk down around the outside of the rock")
    ns.UI.Refresh(); ctx.ok(ns.UI.hud.tick.frame:IsShown(), "without a point the player says when it is done"); E.Mark(ns.UI.ticking, true)
    world.at = T.ToWorld(1428, 0.264, 0.245); E.last = world.at; E.Arrive()
    lines, _, at = W.Lines(stop); ctx.eq(lines[at], "Go through the arch to the quarry", "down at the lower landing"); aims({ 0.224, 0.162 }, "the corner of the quarry")
    world.at = T.ToWorld(1428, 0.224, 0.162); E.last = world.at; E.Arrive()
    lines, _, at = W.Lines(stop); ctx.ok(lines[at]:find("Go to Blackrock Depths", 1, true), lines[at])
end)

-- A stop outside, a walk away from where the player is. who: a name and a place on a map, with the zones the client would name.
local function walkTo(ns, world, from, to)
    local E, A, T, W = ns.Engine, ns.Adapter, ns.Travel, ns.Words
    local stop, set = brdRun(ns, { { "Pick Up", 4201 } }), {}
    A.position = function() return world.at, world.map end
    A.mapName = function(id) return ({ [1449] = "Un'Goro Crater", [1451] = "Silithus", [1446] = "Tanaris" })[id] end
    ns.Nav.Set = function(_, t) set.name, set.map, set.x, set.y = t[2], t[3], t[4], t[5]; return { kind = "native" } end
    if to.key then stop.key, stop.place = "in:" .. to.key, { key = "in:" .. to.key, at = to.at, map = to.zone, instance = to, name = to.name }
    else stop.key, stop.place = "p", { key = "p", name = "Krakle", at = T.ToWorld(unpack(to)), map = to[1] } end
    stop.steps[1].place = stop.place
    stop.legs, W.at = { { kind = "walk", at = stop.place.at, secs = 600, name = stop.place.name } }, nil
    E.trip, E.aimed = { key = stop.key, legs = stop.legs, now = 1, since = 0, steps = stop.steps }, nil
    local function go(map, x, y) world.at, world.map = T.ToWorld(map, x, y), map; E.last = world.at; E.Arrive() end
    world.at, world.map = T.ToWorld(unpack(from)), from[1]; E.last = world.at; E.Aim()
    return stop, set, go, function() local lines, _, at = W.Lines(stop); return lines[at], lines end
end

ct.test("a next step in another zone starts with going to that zone", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, T = ns.Engine, ns.Travel
    local stop, set, go, now = walkTo(ns, world, { 1451, 0.632, 0.553 }, { 1449, 0.5, 0.4 })
    ctx.eq(now(), "Go to Un'Goro Crater"); ctx.eq(set.map, 1451); ctx.eq(set.name, "Un'Goro Crater")
    ctx.ok(select(2, now())[2]:find("Krakle", 1, true), "then the person there")
    -- At the mouth of the pass the waypoint leads through it. The step stays until the player is there.
    local c = T.Crossings(world.at, stop.place.at)[1]
    local map, x, y = T.ToMap(c.at, 1451); go(map, x, y)
    ctx.eq(now(), "Go to Un'Goro Crater"); ctx.eq(set.map, 1449)
    map, x, y = T.ToMap(c.to, 1449); go(1449, x, y + 0.05)
    ctx.ok(now():find("Krakle", 1, true), now()); ctx.ok(math.abs(set.x - 0.5) < 0.002 and math.abs(set.y - 0.4) < 0.002, "to the person")
    -- A step back over the border changes nothing. Another zone does.
    map, x, y = T.ToMap(c.at, 1451); go(map, x, y); ctx.ok(now():find("Krakle", 1, true), now())
    go(1446, 0.3, 0.6); ctx.eq(now(), "Go to Un'Goro Crater"); ctx.eq(set.map, 1446)
    -- The current instruction can be ticked by hand, and shows in the tracker.
    ns.UI.Refresh(); ctx.ok(ns.UI.hud.tick.frame:IsShown()); ctx.eq(ns.UI.hud.now:GetText(), "Go to Un'Goro Crater")
    E.Mark(ns.UI.ticking, true); ctx.ok(now():find("Krakle", 1, true), now())
    -- In the zone already: no extra step.
    _, set, go, now = walkTo(ns, world, { 1449, 0.7, 0.7 }, { 1449, 0.5, 0.4 })
    ctx.ok(now():find("Krakle", 1, true), now())
end)

ct.test("the way up to The Shapers Terrace starts at the ramp, also from below the door", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, door = ns.Engine, nil
    for _, e in ipairs(ns.Instances) do if e.key == "shaper" then door = e end end
    local _, set, go, now = walkTo(ns, world, { 1449, 0.452, 0.058 }, door)
    local function at(x, y, what) ctx.ok(math.abs(set.x - x) < 0.002 and math.abs(set.y - y) < 0.002, what .. ": " .. set.x .. " " .. set.y) end
    ctx.eq(now(), "Go up the ramp just west of the northern crystal pylon"); at(0.54, 0.13, "the ramp")
    -- The ride there leads past the foot of the stairs, and right below the door.
    go(1449, 0.484, 0.086); go(1449, 0.497, 0.093); go(1449, 0.481, 0.062)
    ctx.ok(not E.trip.there, "below the door is not there")
    ctx.eq(now(), "Go up the ramp just west of the northern crystal pylon"); at(0.54, 0.13, "still the ramp")
    -- Inside, however the player got there, the way is over.
    local outside, key = ns.Adapter.instance, E.trip.key
    world.at = nil; ns.Adapter.instance = function() return door.map end; E.Retime(E.last)
    ctx.eq(E.trip.key, key); ctx.ok(E.trip.there and not now():find("ramp", 1, true), "in the dungeon: " .. tostring(now()))
    ns.Adapter.instance = outside; go(1449, 0.481, 0.062); E.Retime(E.last); ctx.ok(not E.trip.there, "out again, and below the door")
    go(1449, 0.54, 0.13); at(0.55, 0.07, "up the path"); go(1449, 0.55, 0.07); at(0.497, 0.093, "west")
    go(1449, 0.497, 0.093); at(0.484, 0.086, "the stairs"); ctx.eq(now(), "Climb the stone stairs to the door")
    go(1449, 0.484, 0.086); at(0.481, 0.061, "the door"); ctx.ok(now():find("Go to The Shapers Terrace", 1, true), now())
    -- At the door the player is asked to go in. What to do inside comes when they are in, or say so.
    go(1449, 0.481, 0.061); E.Retime(E.last); ctx.ok(E.trip.there, "at the door"); ctx.eq(now(), "Enter The Shapers Terrace")
    ns.UI.Refresh(); ctx.eq(ns.UI.hud.now:GetText(), "Enter The Shapers Terrace"); ctx.ok(ns.UI.hud.tick.frame:IsShown())
    local real = ns.Adapter.instance
    ns.Adapter.instance = function() return door.map end; ctx.ok(now():find("Quest 4201", 1, true), "inside: " .. now())
    ns.Adapter.instance = real; ctx.eq(now(), "Enter The Shapers Terrace", "out again")
    E.Mark(ns.UI.ticking, true); ctx.ok(now():find("Quest 4201", 1, true), "said so: " .. now())
end)

ct.test("a quest that the game can hide says what to do", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local stop = brdRun(ns, { { "Pick Up", 5527 }, { "Pick Up", 4201 } })
    local function how(i) return ns.Words.How(stop.steps[i]) or "" end
    ctx.ok(how(1):find("log out, wait 5 minutes and log in again", 1, true), how(1)); ctx.eq(how(2), "")
end)

ct.test("a way is recorded while walking it", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local said, shown = {}, nil
    ns.Say = function(text) said[#said + 1] = text end
    ns.Adapter.position = function() return world.at, world.map end
    ns.Adapter.mapName = function() return "Un'Goro Crater" end
    local function last(text) ctx.ok(said[#said]:find(text, 1, true), said[#said]) end
    ctx.slash("/aeg way"); last("No points saved yet")
    world.at, world.map = ns.Travel.ToWorld(1449, 0.54, 0.13), 1449
    ctx.slash("/aeg way The ramp"); last("Point 1 saved: Un'Goro Crater (54.0, 13.0)")
    world.at, world.map = nil, nil
    ctx.slash("/aeg way in the \"cave\""); last("Point 2 saved without a position")
    ns.copy = { Show = function(_, _, text) shown = text end }
    ctx.slash("/aeg way"); ctx.eq(shown, '[1449, 54.0, 13.0, "The ramp"],\n[0, 0.0, 0.0, "in the \'cave\'"]')
    ns.copy = nil; ctx.slash("/aeg way"); ctx.ok(ns.copy, "the real window opens"); ns.copy.Close()
    ctx.eq(ns.db.global.way[1][4], "The ramp"); ctx.eq(ns.db.global.way[2][1], 0)
    ctx.slash("/aeg way UNDO"); last("Removed: in the"); ctx.eq(#ns.db.global.way, 1)
    ctx.slash("/aeg way clear"); ctx.eq(#ns.db.global.way, 1, "it asks first")
end)

ct.test("the target macro follows the current step, and marks who it is about", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local G, A, E = ns.Target, ns.Adapter, ns.Engine
    local stop = brdRun(ns, { { "Item", 11230 }, { "Item", 11129, 10 } })
    ctx.eq(table.concat(G.Names(), ","), "Bael'Gar")
    G.Update(); ctx.eq(GetMacroIndexByName("AEG Target"), 0, "never made without being asked")
    ctx.slash("/aeg macro")
    ctx.ok(GetMacroBody("AEG Target"):find("/targetexact Bael'Gar", 1, true), GetMacroBody("AEG Target"))
    table.remove(stop.steps, 1); G.Update()
    local body = GetMacroBody("AEG Target")
    ctx.ok(body:find("Fireguard", 1, true) and body:find("[noexists] Ragereaver Golem", 1, true) and #body <= 255, body)
    -- In combat it stays as it is.
    local fight = A.inCombat; A.inCombat = function() return true end
    table.remove(stop.steps, 1); G.Update(); ctx.eq(GetMacroBody("AEG Target"), body); A.inCombat = fight
    -- Nobody to look for: the macro does nothing. A macro of the player with the same name is left alone.
    stop.steps = {}; G.Update(); ctx.eq(GetMacroBody("AEG Target"), G.MARK)
    EditMacro(GetMacroIndexByName("AEG Target"), nil, nil, "/say mine"); ctx.slash("/aeg macro"); G.Update()
    ctx.eq(GetMacroBody("AEG Target"), "/say mine")
    -- The icon comes from the macro as well: the game blocks an addon that sets one itself.
    EditMacro(GetMacroIndexByName("AEG Target"), nil, nil, G.MARK)
    brdRun(ns, { { "Item", 11230 } }); G.Update()
    ctx.ok(GetMacroBody("AEG Target"):find("/targetexact Bael'Gar\n/tm [exists] ~1", 1, true), GetMacroBody("AEG Target"))
    ctx.ok(ns.Settings.Set("target-icon", "skull")); ctx.ok(GetMacroBody("AEG Target"):find("~8", 1, true), "at once")
    ctx.ok(ns.Settings.Set("target-icon", "none")); ctx.ok(not GetMacroBody("AEG Target"):find("/tm", 1, true), "no icon")
    ns.Settings.Set("target-icon", "star")
    for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" }) do ctx.eq(E.events[event], nil) end
    for key, about in pairs(ns.Guide) do
        if type(about) == "table" and about.npc then
            local body = G.MARK .. G.Body(about.npc)
            ctx.ok(#body <= 255 and body:find("\n/tar", 1, true) and body:find("/tm", 1, true), tostring(key) .. ": " .. body)
        end
    end
    ctx.ok(not ns.Settings.Set("target-icon", "banana"))
end)

ct.test("the checklist says what to bring, what to collect after accepting, and what the quests give", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local W, held = ns.Words, {}
    ns.Adapter.onQuest = function(id) return held[id] == true end
    local function names(list) local out = {}; for i, n in ipairs(list) do out[i] = W.Carry(n) end; return table.concat(out, ", ") end
    -- The Love Potion before the first visit.
    local stop = brdRun(ns, { { "Pick Up", 4201 }, { "Turn In", 4241 }, { "Work", 4024 } })
    local sheet = W.Sheet(ns.Engine.route, stop)
    ctx.eq(names(sheet.later), "Item 8846 (0 of 4), Item 11405 (0 of 10), Item 11413")
    ctx.eq(names(sheet.bring), "Item 11140"); ctx.ok(W.Source(sheet.bring[1]):find("One set is enough for the group", 1, true), W.Source(sheet.bring[1]))
    ctx.eq(names(sheet.given), "Item 11231")
    ctx.eq(#W.Lack(sheet), 0, "a key for the group and what comes later hold nobody up")
    -- Before the second one.
    held[4201] = true
    stop = brdRun(ns, { { "Turn In", 4201 } })
    sheet = W.Sheet(ns.Engine.route, stop)
    ctx.eq(#sheet.later, 0); ctx.eq(#W.Lack(sheet), 3)
end)

ct.test("a goal is as ready as the checklist of its run", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local W, E, goal = ns.Words, ns.Engine, nil
    ns.Adapter.onQuest = function() return true end
    E.Refresh("test"); ctx.advance(3)
    for _, g in ipairs(E.goals) do
        if g.key == "brd" then goal = g end
        local p = W.Progress(g, E.route)
        if p.run then ctx.eq(p.ready, select(2, W.Ready(E.route, p.run)) == true, g.key) end
    end
    ctx.eq((W.Status(goal, E.route, W.Progress(goal, E.route))), "Ready to enter")
    -- The run also needs quests of other goals.
    local ready = W.Ready
    W.Ready = function() return "Collect 3 more quests before you enter", false, 0, "Collect 3 more", 3, true end
    local function status(p) p = p or W.Progress(goal, E.route); return table.concat({ W.Status(goal, E.route, p) }, " · ") end
    ctx.eq(status(), "Collect 3 more · then enter · open")
    -- One snoozed quest does not hide that others can be collected.
    local p = W.Progress(goal, E.route); p.slept, p.collect = 1, 1
    ctx.eq(status(p), "Collect 3 more · then enter · open")
    ns.db.char.pin = "brd"; ns.UI.Refresh()
    ctx.ok(ns.UI.hud.state:GetText():find("Collect 3 more quests", 1, true), ns.UI.hud.state:GetText())
    -- Items are missing too: collecting is not all. What comes too late is named on the tracker.
    W.Ready = function() return "Collect 3 more quests before you enter", false, 0, "Collect 3 more", 3, false end
    ctx.eq(status(), "Collect 3 more · Blackrock Depths · open")
    W.Ready = function() return "Get 1 more item before you enter", false, 0, "1 item to get" end
    p = W.Progress(goal, E.route); p.slept, p.collect = 1, 1
    ctx.eq(status(p), "1 item to get · Blackrock Depths · wait")
    W.Ready = function() return "Too early for Quest 5: it starts at stop 3", false, 0, "1 quest not in time", 0, true end
    ctx.eq(status(), "1 quest not in time · Blackrock Depths · wait")
    ns.UI.Refresh()
    ctx.ok(ns.UI.hud.state:GetText():find("Too early for Quest 5", 1, true), ns.UI.hud.state:GetText())
    W.Ready = ready
end)

ct.test("a quest from a drop says kill, loot and use", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local step = { type = "Pick Up", ref = 5089, drop = 9568, item = 12780 }
    ctx.eq(ns.Words.Step(step), "Kill Boss 9568, loot Item 12780, then use it to start the quest Quest 5089")
    ctx.ok(ns.Words.Lines({ steps = { step }, legs = {} })[1]:find("may not drop every time", 1, true), "warns")
    ns.Adapter.itemCount, ns.Adapter.inBags = function() return 1 end, function() return 0 end
    ctx.eq(ns.Words.Step(step), "Take Item 12780 from your bank, then use it to start the quest Quest 5089")
    ns.Adapter.inBags = function() return 1 end
    ctx.eq(ns.Words.Step(step), "Use Item 12780 from your bags to start the quest Quest 5089")
end)

ct.test("a time limit shows at once, also in combat", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("route")
    ns.Adapter.inCombat = function() return true end
    ns.UI.time.buttons[1]:Click(); ctx.advance(0.1)
    ns.UI.time.menu.buttons[2]:Click()
    ctx.eq(ns.Engine.budget, 3600)
    ctx.ok(ns.UI.sum:GetText():find("stops fit in 1 h of travel", 1, true), ns.UI.sum:GetText())
    ctx.slash("/aeg time 5")
    local late = false
    for _, row in ipairs(ns.UI.lists.route.items) do
        late = late or row.id == "late"
        if row.expand then ctx.eq(row.indent, nil, "stops stay in line, also below a heading") end
    end
    ctx.ok(late, "the list is divided")
    ctx.slash("/aeg time 0")
    ctx.ok(not ns.UI.sum:GetText():find("fit in", 1, true), ns.UI.sum:GetText())
end)

ct.test("tracker and route name the place and the dungeon, and Route opens the route", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.ok(ns.UI.hud.where:GetText():find("(40, 50)", 1, true), ns.UI.hud.where:GetText())
    ctx.eq(ns.UI.hud.name:GetText(), "|cff5ce0ccBlackrock Depths|r")
    ctx.ok(not ns.UI.hud.whom:IsShown(), "the dungeon at the top is not named again")
    ns.UI.hud.list.buttons[1]:Click()
    ctx.ok(ns.UI.window.frame:IsVisible(), "opened")
    local first = ns.UI.lists.route.items[1]
    ctx.ok(first.detail:find("(40, 50)", 1, true) and bare(first.detail):find("Dungeon quests: Blackrock Depths", 1, true), first.detail)
end)

ct.test("an entrance that is not confirmed says that the waypoint marks the area", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local run; for _, s in ipairs(ns.Engine.route.stops) do if s.place.instance then run = s end end
    local function text() return table.concat((ns.Words.Lines(run)), "|") end
    local note = "The waypoint marks the area, not the exact spot"
    ctx.ok(not text():find(note, 1, true), "known")
    local place = run.place; run.place = setmetatable({ approximate = true }, { __index = place })
    ctx.ok(text():find(note, 1, true), text()); run.place = place
end)

ct.test("the tracker always shows how far the next dungeon is", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E = ns.UI, ns.Engine
    local h, run = U.hud, nil
    for _, s in ipairs(E.route.stops) do if s.place.instance and not run then run = s end end
    ctx.eq(ns.db.char.pin, nil)
    local goal, p, first = U.Ahead()
    ctx.eq(goal.entry, run.place.instance, "the dungeon itself, not another goal of that run"); ctx.eq(first, false)
    ctx.ok(h.bar:IsShown() and h.count:IsShown() and not h.clear.frame:IsShown(), "nothing to clear")
    ctx.eq(bare(h.name:GetText()), ns.Words.Goal(goal.entry))
    ctx.eq(bare(h.count:GetText()), ("%d of %d quests done"):format(p.done, p.all) .. (p.log > 0 and (" · %d in log"):format(p.log) or ""))
    -- No dungeon left: what the route is for.
    local stops, left = E.route.stops, {}
    for _, s in ipairs(stops) do if not s.place.instance then left[#left + 1] = s end end
    E.route.stops = left; U.Refresh()
    ctx.ok(U.Ahead() and h.bar:IsShown(), "still there")
    E.route.stops = stops
    -- A goal that the player put first wins.
    U.Choose("ony"); ctx.advance(3)
    ctx.ok(h.name:GetText() == "|cffc294ffOnyxia's Lair|r" and h.clear.frame:IsShown(), h.name:GetText())
    -- Nothing to show it for.
    U.Demo(); ctx.ok(not h.bar:IsShown(), "not in the sample"); ctx.advance(16)
    E.route = nil; E.failed = "x"; U.Refresh(); ctx.ok(not h.bar:IsShown(), "not next to a message")
end)

ct.test("the tracker says why a quest beside the player can wait", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E = ns.UI, ns.Engine
    local function note() U.Refresh(); return U.hud.note:IsShown() and U.hud.note:GetText() or "" end
    ctx.ok(not note():find("can wait", 1, true), "nobody is passed")
    E.route.later = { key = "x", name = "Someone", room = "Blackrock Depths" }
    ctx.ok(note():find("Someone can wait: your quest log needs the room for Blackrock Depths.", 1, true), note())
    E.route.later = { key = "x", name = "Someone" }
    ctx.ok(note():find("Someone can wait: their quests now would make your route longer.", 1, true), note())
end)

ct.test("the tracker closes with its button, stays closed, and comes back from the route window", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U = ns.UI
    U.Open("route"); ctx.advance(0.2)
    ctx.ok(not U.show.frame:IsShown(), "nothing to bring back")
    ctx.ok(U.hud.list.frame:GetRight() <= U.hud.gear:GetLeft() and U.hud.gear:GetRight() <= U.hud.close:GetLeft(), "side by side")
    U.Choose("brd"); ctx.advance(3)
    ctx.ok(U.hud.clear.frame:GetRight() <= U.hud.list.frame:GetLeft() and U.hud.name:GetRight() <= U.hud.clear.frame:GetLeft(), "Clear between the name and Route")
    U.moving = true; U.Refresh(); ctx.ok(not U.hud.close:IsShown(), "not while it is being moved")
    U.moving = nil; U.Refresh(); ctx.ok(U.hud.close:IsShown(), "back")
    local stop, status = ns.Engine.route.stops[1].key, ns.Settings.Status()
    U.hud.close:Click(); ctx.advance(0.2)
    ctx.ok(ns.Settings.Status() ~= status, "open settings show it too")
    ctx.ok(not U.hud:IsShown(), "closed"); ctx.eq(ns.Settings.Get("tracker"), false)
    ctx.ok(U.show.frame:IsShown(), "the way back")
    ctx.eq(ns.Engine.route.stops[1].key, stop, "the route goes on")
    ctx.reload(); ctx.advance(4)
    ns = ctx.ns; U = ns.UI
    ctx.ok(not (U.hud and U.hud:IsShown()), "still closed after a reload")
    ctx.ok(not (U.window and U.window.frame:IsShown()), "the route window does not open by itself")
    U.Open("route"); ctx.advance(0.2); U.show.buttons[1]:Click(); ctx.advance(0.2)
    ctx.ok(U.hud:IsShown() and not U.show.frame:IsShown(), "back")
end)

ct.test("inside a dungeon the steps come in the order the player meets them", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, A, W = ns.UI, ns.Engine, ns.Adapter, ns.Words
    A.instance = function() return 230 end
    local stop = brdRun(ns, { { "Kill", 8983 }, { "Item", 11313 }, { "Item", 11230 }, { "Kill", 9056 }, { "Pick Up", 4001 }, { "Work", 4001 } })
    stop.steps[6].needs = { "x5" }
    E.trip = { key = stop.key, legs = {}, now = 1, since = 0, there = true, steps = stop.steps }
    ns.db.char.run = { map = 230, had = {}, began = time(), tick = time(), secs = 0, bosses = 0 }
    local function look()
        U.Refresh()
        local _, _, at, _, of, behind = W.Lines(stop)
        local n = 0
        for _ in pairs(behind) do n = n + 1 end
        return of[at] and of[at].id, n
    end
    local _, _, _, walk, of = W.Lines(stop)
    local order = {}
    for j = walk + 1, #of do order[#order + 1] = of[j].id end
    ctx.eq(table.concat(order, " "), "x5 x6 x6 x4 x3 x3 x1 x2 x2", "from the entrance on, with the parts of a step together")
    local id, n = look(); ctx.eq(id, "x5"); ctx.eq(n, 0)
    E.done = { x4 = true }; id, n = look(); ctx.eq(id, "x3", "past the prison: on to what comes next"); ctx.eq(n, 3, "and the prison lies behind")
    ctx.ok(U.hud.rest:GetText():find("3 steps behind you", 1, true), U.hud.rest:GetText()); ctx.eq(U.hud.was:GetText(), "2 steps done", "the way in, and this one")
    E.done = { x4 = true, x1 = true, x2 = true, x3 = true }; id, n = look(); ctx.eq(id, "x5", "nothing ahead: back to what was left"); ctx.eq(n, 0)
    E.done = { x1 = true }; stop.steps[2].needs = { "x5" }; id, n = look(); ctx.eq(id, "x5", "what is not open yet is never next"); stop.steps[2].needs = {}
    E.done = {}; stop.steps[5].needs = { "x4" }; ctx.eq(look(), "x4", "nor when nothing is done yet"); stop.steps[5].needs = {}; E.done = { x1 = true }
    ns.db.char.run.had["Kill:8983#1"] = true; ctx.eq(look(), "x5", "done on an earlier run says nothing about where the player is")
    ns.db.char.run = nil; ctx.eq(look(), "x5", "no run known yet")
end)

ct.test("the route can be paused, and goes on from where the player is then", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local U, E = ns.UI, ns.Engine
    ctx.ok(E.handle, "a waypoint before"); ctx.ok(U.hud.pause:IsShown() and not U.hud.play.frame:IsShown())
    U.Choose("brd"); ctx.advance(3)
    ctx.ok(U.hud.clear.frame:GetRight() <= U.hud.pause:GetLeft() and U.hud.pause:GetRight() <= U.hud.list.frame:GetLeft(), "between Clear and Route")
    U.hud.pause:Click(); ctx.advance(0.2)
    ctx.eq(bare(U.hud.title:GetText()), "Route paused"); ctx.ok(not E.handle and not U.hud.now:IsShown() and not U.hud.pause:IsShown(), "nothing is recommended")
    local seen = E.planned
    world.at = { 0, -7900, -1100 }; E.Refresh("zone"); ctx.advance(3)
    ctx.ok(not E.handle, "a new plan does not bring the waypoint back"); ctx.ok(E.planned ~= seen, "it is kept up to date")
    ctx.reload(); ctx.advance(4)
    ns = ctx.ns; U, E = ns.UI, ns.Engine
    ctx.ok(E.Paused() and not E.handle, "still paused after a reload")
    ns, world = stage(ctx); ctx.ok(not E.handle)
    world.at = { 0, -7900, -1100 }
    U.hud.play.buttons[1]:Click(); ctx.advance(3)
    ctx.ok(not E.Paused() and E.handle and U.hud.now:IsShown() and U.hud.pause:IsShown(), "goes on")
    ctx.eq(E.planned[2], -7900, "from here")
    ctx.slash("/aeg pause"); ctx.ok(E.Paused() and not E.handle); ctx.slash("/aeg play"); ctx.ok(not E.Paused())
end)

ct.test("the tracker can be minimized or hidden in dungeons, and is as before outside", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, A, S, map = ns.UI, ns.Engine, ns.Adapter, ns.Settings, nil
    A.instance = function() return map end
    local stop = brdRun(ns, { { "Item", 11230 }, { "Pick Up", 4201 }, { "Pick Up", 4024 } })
    E.trip = { key = stop.key, legs = {}, now = 1, since = 0, there = true, steps = stop.steps }
    local function go(to) map = to; for _, fn in ipairs(E.listeners) do fn(E) end end
    local function click() U.hud:GetScript("OnMouseUp")(U.hud, "LeftButton") end
    go(230); ctx.ok(U.hud:IsShown() and U.hud.now:IsShown(), "as it is, unless the player chose otherwise")
    local tall = U.hud:GetHeight()
    ctx.ok(not S.Set("tracker.in-dungeons", "sometimes")); ctx.ok(S.Set("tracker.in-dungeons", "minimize"), "works at once")
    ctx.ok(U.hud:IsShown() and not U.hud.now:IsShown() and U.hud:GetHeight() < tall / 2 and U.hud:GetHeight() >= 40, U.hud:GetHeight() .. " of " .. tall)
    ctx.eq(bare(U.hud.name:GetText()), "Blackrock Depths"); ctx.eq(U.hud.count:GetText(), "0 of 4 steps done")
    E.done = { x1 = true }; A.itemCount = function() return 1 end; U.Refresh(); ctx.eq(U.hud.count:GetText(), "2 of 4 steps done", "it goes on counting")
    click(); ctx.ok(U.hud.now:IsShown() and U.hud.gear:IsShown(), "a click opens it"); ctx.ok(not (U.window and U.window.frame:IsShown()), "and not the route")
    U.Refresh(); ctx.ok(U.hud.now:IsShown(), "it stays open"); click(); ctx.ok(not U.hud.now:IsShown(), "another click closes it")
    click(); go(nil); ctx.ok(U.hud.now:IsShown() or U.hud.title:IsShown(), "outside"); go(230); ctx.ok(not U.hud.now:IsShown(), "minimized on the next visit")
    S.Set("tracker.in-dungeons", "hide"); ctx.ok(not U.hud:IsShown(), "hidden")
    U.ToggleTracker(); ctx.ok(U.hud:IsShown() and U.hud.now:IsShown(), "the minimap button shows it"); U.ToggleTracker(); ctx.ok(not U.hud:IsShown(), "and hides it")
    U.Open("route"); ctx.ok(U.show.frame:IsShown(), "the route window can bring it back"); U.show.buttons[1]:Click(); ctx.ok(U.hud:IsShown())
    go(nil); ctx.ok(U.hud:IsShown() and S.Get("tracker"), "back outside")
    S.Set("tracker", false); go(230); go(nil); ctx.ok(not U.hud:IsShown(), "what the player closed stays closed")
    S.Set("tracker", true); S.Set("tracker.in-dungeons", "minimize"); go(230); click(); U.hud.close:Click(); go(nil); go(230); S.Set("tracker", true)
    ctx.ok(U.hud:IsShown() and not U.hud.now:IsShown(), "opened and closed on an earlier visit: minimized again")
end)

ct.test("goals, settings and the login window work from the command line", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.slash("/aeg off brd"); ctx.eq(ns.Settings.Get("goal.brd"), false)
    ctx.slash("/aeg on brd"); ctx.eq(ns.Settings.Get("goal.brd"), true)
    ctx.eq(ns.Settings.Get("login-window"), false)
    ctx.slash("/aeg set login-window on"); ctx.eq(ns.Settings.Get("login-window"), true)
    ctx.slash("/aeg set tracker.scale 999"); ctx.eq(ns.Settings.Get("tracker.scale"), 100)
    for _, size in ipairs({ 25, 250 }) do ctx.slash("/aeg set tracker.scale " .. size); ctx.eq(ns.Settings.Get("tracker.scale"), size); ctx.ok(math.abs(ns.UI.hud:GetScale() - size / 100) < 0.001, "tracker size") end
    for _, size in ipairs({ 24, 251 }) do ctx.slash("/aeg set tracker.scale " .. size); ctx.eq(ns.Settings.Get("tracker.scale"), 250) end
    ctx.slash("/aeg set tracker.scale 100")
    ctx.reload(); ctx.advance(4)
    ctx.ok(ctx.ns.UI.window and ctx.ns.UI.window.frame:IsVisible(), "opens at login")
end)

ct.test("the commands follow the standard of all addons", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local S, said, real = ns.Settings, {}, ns.Say
    ns.Say = function(text) said[#said + 1] = text end
    local function caption(button) for _, r in ipairs({ button:GetRegions() }) do if r.GetText and r:GetText() then return r:GetText() end end end
    local function reply(command) said = {}; ctx.slash("/aeg " .. command); return table.concat(said, "\n") end
    -- The list and its topics. Every row is one sentence of at most 60 characters.
    local topics = 0
    for i, row in ipairs(S.COMMANDS) do if row[1]:find("^/aeg help .") then topics = topics + 1; ctx.ok(S.TOPICS[row[1]:match("(%S+)$")], row[1]) else ctx.eq(topics, 0, "topics are last"); ctx.ok(i <= 14, "too many rows") end end
    local function plain(rows) for _, row in ipairs(rows) do ctx.ok(#row[2] <= 60 and row[2]:find("%.$") and not row[2]:find("%. "), row[2]) end end
    plain(S.COMMANDS)
    for _, rows in pairs(S.TOPICS) do topics = topics - 1; plain(rows) end
    ctx.eq(topics, 0, "every topic has a row")
    -- No command went away: each one that existed answers or opens something, and is listed somewhere.
    local listed = reply("help") .. "\n" .. reply("help goals") .. "\n" .. reply("help route")
    for _, word in ipairs({ "next", "goals", "done", "shop", "intro", "on", "off", "time", "times", "settings", "status", "get", "set", "demo", "debug", "log", "log clear", "testsettings", "help" }) do
        ctx.ok(listed:find("/aeg " .. word, 1, true), word .. " is listed")
        ctx.ok(not reply(word):find("Unknown command", 1, true), word .. " still works")
        -- The right answer is not enough: the page has to be the one the command names. "done" comes right after "goals".
        if word == "goals" or word == "done" then
            local U = ns.UI
            ctx.eq(U.tab, word, word .. " selects its tab")
            for i, id in ipairs({ "route", "sheet", "shop", "goals", "done" }) do ctx.eq(U.tabs.buttons[i].mark:IsShown() == true, id == word, word .. ": the line under " .. id) end
            ctx.eq(U.goals.frame:IsVisible(), word == "goals", word .. ": the Goals page")
            ctx.eq(U.lists.done.frame:IsVisible(), word == "done", word .. ": the Completed list")
            ctx.eq(U.search.frame:IsVisible(), word == "done", word .. ": the search box")
        end
    end
    ctx.ok(listed:find("brd (", 1, true), "the goal keys")
    ns.confirm.Close(); ctx.advance(16)
    -- Settings.
    ctx.eq(#S.Keys(), #said > 0 and select(2, reply("get"):gsub("\n", "\n")) + 1, "one line for each setting")
    for _, text in ipairs(said) do ctx.ok(text:find("^%S+ = .+$"), text) end
    ctx.eq(reply("get tracker"), "tracker = true"); ctx.eq(reply("get goal.brd"), "goal.brd = true")
    for _, command in ipairs({ "get nosuch", "get goal.nosuch", "set nosuch 1", "set" }) do ctx.eq(reply(command), "Unknown setting. Type /aeg get.", command) end
    ctx.eq(reply("on nosuch"), "Unknown goal. Type /aeg help goals.")
    ctx.eq(reply("set tracker.scale 110"), "tracker.scale = 110")
    -- Without a waypoint in the game (Classic Era) chat names the next place. The same place is not said again.
    reply("set boats true"); ctx.advance(3); ctx.eq(table.concat(said, "; "), "boats = true")
    for _, key in ipairs(S.Keys()) do
        local before = S.Get(key)
        ctx.ok(reply("set " .. key .. " nosuch"):find("^Wrong value%. Use "), key .. ": " .. said[1])
        ctx.ok(reply("set " .. key):find("^Wrong value%. Use "), key .. " without a value"); ctx.eq(S.Get(key), before, key)
    end
    ctx.eq(reply("settings nosuch"), "Unknown page. Pages: home, navigation, appearance, advanced, profiles, about.")
    ctx.ok(reply("status") ~= "" and #said <= 6, "a few lines")
    -- The recording: turned on and off, and cleared only after the question.
    ctx.eq(reply("debug on"), "Debug recording is on. Type /aeg log to see the report."); ctx.ok(ns.Debug())
    ns.Log("one"); ctx.ok(#ns.LogEntries() > 0)
    ctx.eq(reply("log clear"), ""); ctx.eq(caption(ns.confirm.confirm), "Clear recording"); ns.confirm.cancel:Click(); ctx.advance(0.2)
    ctx.ok(#ns.LogEntries() > 0, "kept"); ctx.eq(#said, 0, "silent")
    ctx.eq(reply("debug off"), "Debug recording is off."); local kept = #ns.LogEntries(); ns.Log("two"); ctx.eq(#ns.LogEntries(), kept, "stopped")
    reply("log clear"); ns.confirm.confirm:Click(); ctx.advance(0.2)
    ctx.eq(#ns.LogEntries(), 0); ctx.eq(table.concat(said), "Recording cleared."); ctx.eq(S.Get("tracker.scale"), 110, "settings stay")
    reply("times clear"); ctx.eq(caption(ns.confirm.confirm), "Clear times"); ns.confirm.cancel:Click()
    ns.Say = real
end)

ct.test("the door tells which wing the player is in", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, A, map = ns.Engine, ns.Adapter, 429
    local west; for _, e in ipairs(ns.Runnable) do if e.key == "dmwest" then west = e end end
    local real = A.instance
    A.instance = function() return map end
    E.seen = { west.at[1], west.at[2] + 20, west.at[3] }; E.Entered(); ctx.eq(E.Wing(), west)
    E.seen = nil; E.Entered(); ctx.eq(E.Wing(), west, "kept after a reload inside")
    map = nil; E.Entered(); ctx.eq(E.Wing(), nil)
    map = 429; E.seen = { west.at[1], west.at[2] + 2000, west.at[3] }; E.Entered(); ctx.eq(E.Wing(), nil, "summoned from far away: not known")
    A.instance = real
end)

ct.test("inside Blackrock Spire the half is the one the route led to, until the other one moves on", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, A, map = ns.Engine, ns.Adapter, 229
    local lower, upper
    for _, e in ipairs(ns.Runnable) do if e.key == "lbrs" then lower = e elseif e.key == "ubrs" then upper = e end end
    A.instance = function() return map end
    local function step(id, e) return { id = id, type = "Kill", ref = 1, needs = {}, same = id, place = { key = "in:" .. e.key, at = e.at, instance = e, name = e.name } } end
    local a, b = step("a", lower), step("b", upper)
    local goal = { key = "x", entry = lower, steps = { a = a, b = b }, order = { a, b } }
    E.active, E.done, E.route, E.running = { goal }, {}, { stops = { { number = 1, key = "in:lbrs", place = a.place, ids = { "a" }, steps = { a }, goals = { x = true }, goalCount = 1, serves = {}, legs = {}, travel = 60, road = 60, work = 1, peak = 0, net = 0 } }, blocked = {}, seconds = 0, hidden = 0 }, true -- no plan comes in between
    E.Entered(); ctx.eq(E.Wing(), lower)
    E.Tick(); E.done = { b = true }; E.Tick(); ctx.eq(E.Wing(), upper)
    map = nil; E.Tick(); ctx.eq(ns.db.char.half, "in:ubrs", "the lower half does not come straight after")
    E.HandedIn(1); ctx.eq(ns.db.char.half, nil)
    E.running = nil
end)

ct.test("in a dungeon with parts the player says which one they are running", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, A, U, map, ghost = ns.Engine, ns.Adapter, ns.UI, 229, false
    local by = {}; for _, e in ipairs(ns.Runnable) do by[e.key] = e end
    A.instance = function() return map end; A.dead = function() return ghost end
    local function route(...)
        local goal, stops = { key = "x", entry = by.brd, class = 2, steps = {}, order = {} }, {}
        for i, key in ipairs({ ... }) do
            local e = by[key]
            local s = { id = "s" .. i, type = "Kill", ref = i, count = 1, needs = {}, text = "", same = "s" .. i, place = { key = "in:" .. key, at = e.at, instance = e, name = e.name } }
            goal.steps[s.id], goal.order[i] = s, s
            stops[i] = { number = i, key = "in:" .. key, place = s.place, ids = { s.id }, steps = { s }, goals = { x = true }, goalCount = 1, serves = {}, legs = {}, travel = 60, road = 60, work = 1, peak = 0, net = 0 }
        end
        E.active, E.done, E.goals, E.trip, E.running = { goal }, {}, { goal }, nil, true -- no plan comes in between
        E.route = { stops = stops, blocked = {}, seconds = 60, hidden = 0 }
        ns.db.char.wing, ns.db.char.picked, E.seen = nil, nil, nil
    end
    local function buttons() local out = {}; for _, b in pairs(U.hud.parts) do if b.frame:IsShown() then out[#out + 1] = b end end; return out end
    route("lbrs", "ubrs"); E.Entered()
    ctx.eq(U.hud.now:GetText(), "Which part are you running?"); ctx.eq(bare(U.hud.name:GetText()), "Blackrock Spire"); ctx.eq(#buttons(), 2)
    ctx.eq(U.hud.part:GetText(), "Your route is here for Lower Blackrock Spire.")
    ctx.ok(U.hud.parts["lbrs!"].frame:IsShown() and U.hud.parts.ubrs.frame:GetLeft() >= U.hud.parts["lbrs!"].frame:GetRight(), "side by side")
    ns.Settings.Set("tracker.in-dungeons", "hide"); ctx.ok(U.hud:IsShown() and #buttons() == 2, "asked also when the tracker is hidden")
    ns.Settings.Set("tracker.in-dungeons", "minimize"); ctx.ok(not U.hud.now:IsShown() and #buttons() == 2 and U.hud.count:GetText() == "Which part are you running?", "and when it is small")
    ns.Settings.Set("tracker.in-dungeons", "show")
    -- The half that the route did not lead to.
    U.hud.parts.ubrs.buttons[1]:Click()
    ctx.eq(E.Wing(), by.ubrs); ctx.eq(#buttons(), 0); ctx.eq(U.hud.part:GetText(), "You are running Upper Blackrock Spire."); ctx.ok(U.hud.change.frame:IsShown())
    E.Tick(); E.done = { s1 = true }; E.Tick(); ctx.eq(E.Wing(), by.ubrs, "what the player said counts"); ctx.eq(ns.db.char.run.part, "ubrs", "the time is for that part")
    E.Entered(); ctx.eq(#buttons(), 0, "kept after a reload")
    map, ghost = nil, true; E.Entered(); E.Tick(); map, ghost = 229, false; E.Entered(); ctx.eq(E.Wing(), by.ubrs, "and after a death"); ctx.eq(#buttons(), 0)
    U.hud.change.buttons[1]:Click(); ctx.eq(#buttons(), 2, "it can be changed"); U.hud.parts["lbrs!"].buttons[1]:Click(); ctx.eq(E.Wing(), by.lbrs)
    map = nil; E.Entered(); map = 229; E.Entered(); ctx.eq(#buttons(), 2, "asked again on the next visit")
    E.route.stops = {}; U.Refresh(); E.done = {}; ctx.eq(select("#", E.Question()) > 0 and #E.Question(), 2, "something to do here, further down the route")
    E.done = { s1 = true, s2 = true }; ctx.eq(E.Question(), nil, "nothing to do here: nothing to ask")
    -- A wrong click that is corrected at once.
    ns.db.char.run = nil; route("lbrs", "ubrs"); E.Entered(); E.Pick("lbrs"); E.Tick(); E.Pick("ubrs"); E.Tick(); ctx.eq(ns.db.char.run.part, "ubrs")
    map = nil; E.Entered()
    -- A wing: only when nobody saw the door.
    route("dmwest"); map = 429; E.seen = { by.dmwest.at[1], by.dmwest.at[2] + 20, by.dmwest.at[3] }; E.Entered(); ctx.eq(#buttons(), 0, "the door tells"); ctx.ok(U.hud.change.frame:IsShown())
    map = nil; E.Entered(); E.seen = { 1, 0, 0 }; map = 429; E.Entered(); ctx.eq(#buttons(), 3, "summoned")
    U.hud.parts.dmnorth.buttons[1]:Click(); ctx.eq(E.Wing(), by.dmnorth)
    map, ghost = nil, true; E.Entered(); map, ghost, E.seen = 429, false, { by.dmwest.at[1], by.dmwest.at[2], by.dmwest.at[3] }; E.Entered(); ctx.eq(E.Wing(), by.dmnorth, "back through another door after a death")
    route("brd"); map = 230; E.Entered(); ctx.eq(#buttons(), 0); ctx.ok(not U.hud.change.frame:IsShown(), "a dungeon without parts")
    E.running = nil
end)

ct.test("quests that lead to no dungeon can make room for the ones here", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, A, U, W = ns.Engine, ns.Adapter, ns.UI, ns.Words
    brdRun(ns, { { "Work", 4024 } })
    A.questsHeld = function() return { { id = 900001, name = "Pelts", ready = false }, { id = 900002, name = "Letter", ready = true }, { id = 900003, name = "Group quest", ready = false, group = true }, { id = 4024, name = "On the route", ready = false },
        { id = 4022, name = "Leads to a dungeon", ready = false } } end
    A.progress = function(id) if id == 900001 then return 8, 10 end end
    local opened; A.openQuest = function(id) opened = id; return true end
    local function plan(later) E.route = { stops = E.route.stops, blocked = {}, seconds = 60, hidden = 0, later = later }; U.Refresh() end
    plan({ key = "x", name = "Someone" }); ctx.ok(not U.hud.clean.frame:IsShown(), "time is the reason: nothing to ask")
    plan({ key = "x", name = "Someone", room = "Blackrock Depths", n = 3 })
    ctx.eq(bare(U.hud.note:GetText()), "3 quests here do not fit your quest log. 2 quests in it lead to no dungeon."); ctx.ok(U.hud.clean.frame:IsShown() and U.hud.notnow.frame:IsShown())
    U.hud.clean.buttons[1]:Click(); ctx.advance(0.2)
    local text = shown(U.cleanList.items)
    ctx.ok(text:find("Hand in\nLetter\nLeads to no dungeon\nPelts", 1, true), text); ctx.ok(not text:find("Group quest", 1, true) and not text:find("On the route", 1, true) and not text:find("Leads to a dungeon", 1, true), text)
    ctx.eq(bare(U.cleanList.items[4].detail), "8 of 10 done"); ctx.ok(U.cleanText:GetText():find("Room for 3 more quests", 1, true))
    U.CleanPick("q900001"); ctx.eq(opened, 900001)
    A.questSpot = function() return 1428, 0.5, 0.5 end; U.CleanPick("q900002"); ctx.eq(E.detour and E.detour.name, "Letter", "the way to hand it in"); E.Detour()
    U.hud.notnow.buttons[1]:Click(); ctx.ok(not U.hud.clean.frame:IsShown()); ctx.ok(U.hud.note:GetText():find("Someone can wait", 1, true), "the reason, as before")
    plan({ key = "y", name = "Another", room = "Blackrock Depths", n = 1 }); ctx.ok(not U.hud.clean.frame:IsShown(), "not asked again for the same quests")
    local held = A.questsHeld(); held[6] = { id = 900004, name = "New", ready = false }; A.questsHeld = function() return held end
    plan({ key = "y", name = "Another", room = "Blackrock Depths", n = 1 }); ctx.ok(U.hud.note:GetText():find("1 quest in it leads to no dungeon", 1, true), "only the new one is asked about")
    held = {}; plan(nil); ctx.ok(U.cleanText:GetText():find("Every quest here fits now", 1, true)); ctx.eq(#U.cleanList.items, 0)
end)

ct.test("the minimap button shows and hides the tracker, and can be hidden", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.ok(ns.UI.button:IsShown(), "shown by default")
    local function click() ns.UI.button:GetScript("OnClick")(ns.UI.button, "LeftButton"); ctx.advance(0.2) end
    ctx.slash("/aeg set tracker off")
    click(); ctx.ok(ns.UI.hud and ns.UI.hud:IsShown(), "opens the tracker")
    ctx.ok(not (ns.UI.window and ns.UI.window.frame:IsShown()), "not the route")
    click(); ctx.ok(not ns.UI.hud:IsShown(), "and hides it again"); ctx.eq(ns.Settings.Get("tracker"), false)
    -- Another addon keeps the button in a drawer of its own: a click leaves it there.
    local drawer, b = CreateFrame("Frame", nil, UIParent), ns.UI.button
    b:SetParent(drawer); b:ClearAllPoints(); b:SetPoint("TOPLEFT", drawer, "TOPLEFT", 3, -4)
    click(); ns.UI.Minimap()
    local point, to, _, x, y = b:GetPoint(1)
    ctx.eq(b:GetNumPoints(), 1); ctx.eq(point, "TOPLEFT"); ctx.ok(to == drawer and x == 3 and y == -4, "the drawer still places it"); ctx.ok(b:IsShown())
    b:Hide(); ns.UI.Minimap(); ctx.ok(not b:IsShown(), "and says when it is seen"); b:Show()
    b:SetParent(Minimap); ns.UI.Minimap(); ctx.eq((b:GetPoint(1)), "CENTER"); click()
    ctx.slash("/aeg set minimap-button off")
    ctx.ok(not ns.UI.button:IsShown(), "hidden")
end)

ct.test("every settings page draws", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    for _, page in ipairs({ "home", "navigation", "appearance", "advanced", "profiles", "about" }) do
        ctx.slash("/aeg settings " .. page)
        ctx.eq(ns.window.id, page)
    end
end)

ct.test("a new next stop is one shared notice, and never in combat", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, l = ns.UI, ns.Engine, ns.LTTProvider(21, "RegisterNotices", "ObserveNotices")
    ctx.ok(l, "minor 21"); ctx.ok(ns.db.global.notices, "saved for the account")
    local seen, fighting = {}, false
    local watch = l.ObserveNotices("AttuneEndgameTest", function(event, record) if record.source == "AttuneEndgame" and (event == "shown" or event == "muted") then seen[#seen + 1] = record end end)
    ns.Adapter.inCombat = function() return fighting end
    local title, place, route = ns.Words.Title, ns.Words.Place, E.route
    ns.Words.Title = function(stop) return "Stop " .. stop.key end; ns.Words.Place = function() return "Ironforge" end
    -- The real first stop under another name.
    local function go(key)
        local stop, now = {}, {}
        for k, v in pairs(route.stops[1]) do stop[k] = v end
        for k, v in pairs(route) do now[k] = v end
        stop.key, now.stops = key, { stop }
        E.route = now; U.Announce(); ctx.advance(0.2)
    end
    seen = {}
    U.last = "a"; go("a"); ctx.eq(#seen, 0, "the same stop says nothing")
    go("b"); ctx.eq(#seen, 1); ctx.eq(seen[1].type, "next_stop"); ctx.eq(seen[1].title, "Next: Stop b"); ctx.eq(seen[1].detail, "Ironforge"); ctx.eq(seen[1].category, "quests"); ctx.eq(seen[1].temporary, nil)
    go("c"); ctx.eq(#seen, 2, "a newer stop shows again"); ctx.eq(U.toasts, nil, "the old toast stays away")
    fighting = true; go("d"); ctx.eq(#seen, 2, "quiet in combat"); fighting = false
    ns.Settings.Set("toast", false); go("e"); ctx.eq(#seen, 2, "switched off"); ns.Settings.Set("toast", true)
    ctx.advance(6)
    ctx.slash("/aeg testsettings on"); U.last = "e"; go("f"); ctx.eq(seen[#seen].temporary, true, "test settings make no history")
    ctx.slash("/aeg testsettings off"); ctx.advance(6)
    local handle, join, count = U.Notices(), U.Notices, #seen
    local send = handle.Send
    handle.Send = function() return true, "muted" end
    U.last = "f"; go("g"); ctx.eq(U.toasts, nil, "a muted notice does not come back as a toast"); ctx.eq(#seen, count)
    handle.Send = send
    -- A library from before shared notices still gets the old toast.
    U.Notices = function() end
    U.last = "g"; go("h"); ctx.ok(U.toasts, "the old toast"); ctx.eq(#seen, count)
    U.Notices = join; watch.Release(); ctx.advance(6)
    ns.Words.Title, ns.Words.Place, E.route = title, place, route
end)

ct.test("demo, report and test settings leave the player's settings alone", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ctx.slash("/aeg set toast off")
    ctx.slash("/aeg testsettings on"); ctx.eq(ns.Settings.Get("toast"), true)
    ctx.slash("/aeg testsettings off"); ctx.eq(ns.Settings.Get("toast"), false)
    ctx.slash("/aeg demo"); ctx.advance(16); ctx.eq(ns.UI.demo, nil)
    ctx.slash("/aeg debug on"); ns.Engine.Refresh("test"); ctx.advance(2)
    local text = ns.ReportText()
    ctx.ok(text:find("route (test)", 1, true), text)
    ctx.slash("/aeg log")
end)

ct.test("a kill Attune marks moves the route on, and a wrong-side chain is refused", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local first = ns.Engine.route.stops[1]
    Attune_DB.toons[ns.Adapter.attuneKeys()[1]] = { done = { [first.ids[1]] = true } }
    ctx.advance(12)
    ctx.ok(ns.Engine.done[first.ids[1]], "the mark was noticed without an event")
    Attune_Data.attunes[1].FACTION = "Horde"
    ns.Engine.stale = true; ns.Engine.Refresh("test"); ctx.advance(3)
    for _, g in ipairs(ns.Engine.goals) do if g.key == "brd" then ctx.eq(#g.order, 0) end end
end)

ct.test("combat puts planning off until it ends", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local fight = true
    ns.Adapter.inCombat = function() return fight end
    world.quests[1001] = true
    ctx.fire("QUEST_TURNED_IN", 1001, 0, 0); ctx.advance(3)
    ctx.ok(ns.Engine.late, "waiting")
    fight = false
    ctx.fire("PLAYER_REGEN_ENABLED"); ctx.advance(3)
    ctx.eq(ns.Engine.late, nil)
    ctx.ok(ns.Engine.done["390-20"], "caught up")
end)

ct.test("a fight holds a plan that is under way, and Completed can be open meanwhile", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local fight, clock = false, 0
    ns.Adapter.inCombat = function() return fight end
    ns.Adapter.millis = function() clock = clock + 10; return clock end -- every pause gives the frame back
    world.quests[1001] = true
    ns.Engine.goals, ns.Engine.done, ns.Engine.route = nil, nil, nil
    ns.UI.Open("done")
    ctx.fire("QUEST_TURNED_IN", 1001, 0, 0); ctx.advance(0.25)
    ctx.ok(ns.Engine.running, "under way")
    ns.UI.Open("done")
    fight = true; ctx.advance(2)
    ctx.ok(ns.Engine.held, "held")
    fight = false; ctx.fire("PLAYER_REGEN_ENABLED"); ctx.advance(6)
    ctx.eq(ns.Engine.held, nil)
    ctx.ok(ns.Engine.done["390-20"], "finished after the fight")
end)

ct.test("the filters change the route, are saved, and can be reset", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("route")
    local before = #ns.Engine.route.stops
    ctx.ok(not ns.UI.trace.frame:IsShown(), "no filter, no line")
    ns.UI.filter.buttons[1]:Click()
    ctx.eq(#ns.UI.menu.buttons, 7)
    local heads = {}
    for i, b in ipairs(ns.UI.menu.buttons) do if b.heading and b.heading:IsShown() then heads[#heads + 1] = i .. " " .. b.heading:GetText() end end
    ctx.eq(table.concat(heads, ", "), "1 Persona, 2 Show, 5 Where") -- each group has one heading
    ns.UI.menu.buttons[3]:Click(); ctx.advance(3)
    ctx.ok(ns.UI.menu.frame:IsShown(), "the menu stays open for the next filter")
    ns.UI.menu.Close()
    ctx.eq(ns.UI.filter.GetText(), "Filters (1)")
    ctx.ok(ns.UI.trace.message:GetText():find("Dungeon quests hidden", 1, true), ns.UI.trace.message:GetText())
    ctx.eq(ns.db.profile.show[2], false)
    for _, s in ipairs(ns.Engine.route.stops) do ctx.eq(s.rank, 1) end
    ctx.ok(ns.UI.trace.frame:IsShown(), "Show all")
    ns.UI.trace.button:Click(); ctx.advance(3)
    ctx.eq(#ns.Engine.route.stops, before)
    ctx.ok(not ns.UI.trace.frame:IsShown(), "nothing to reset")
    ctx.slash("/aeg set show.where outside"); ctx.advance(3)
    for _, s in ipairs(ns.Engine.route.stops) do ctx.ok(not s.place.instance, s.key) end
    ctx.ok(ns.UI.trace.message:GetText():find("steps not shown", 1, true), ns.UI.trace.message:GetText())
    ctx.ok(shown(ns.UI.lists.route.items):find("attunement needs steps your filter hides", 1, true), shown(ns.UI.lists.route.items))
    ctx.ok(ns.Settings.Set("show.where", "nowhere") == false, "bad value refused")
end)

ct.test("the run sheet names the place where a quest is taken", { failOnError = true }, function(ctx)
    ctx.ns.Quests[1006] = { take = { 1428, 80, 60, "Camp Giver" }, work = "Blackrock Depths", give = "Blackrock Depths" }
    local ns = stage(ctx)
    ns.UI.Open("sheet"); ctx.advance(0.2)
    local found
    for _, row in ipairs(ns.UI.lists.sheet.items) do if bare(row.title) == "Accept Quest 1006" then found = row.detail end end
    ctx.eq(bare(found), "Burning Steppes")
end)

ct.test("any open dungeon can be prepared, with what is missing first", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E = ns.UI, ns.Engine
    -- Blackrock Depths is hidden by a filter, so it is not on the route.
    ns.UI.Choose(nil); E.SetEnabled("ony", false); ns.Settings.Set("show.dungeon-quests", false); ctx.advance(3)
    for _, s in ipairs(E.route.stops) do ctx.ok(not s.place.instance, "no dungeon on the route") end
    U.Open("sheet"); U.sheet = "in:brd"; U.window.Refresh()
    ctx.ok(U.sum:GetText():find("Not ready: 2 quests to collect", 1, true), U.sum:GetText())
    ctx.ok(U.sum:GetText():find("Not on your route", 1, true), U.sum:GetText())
    local text = shown(U.lists.sheet.items)
    ctx.ok(text:find("Collect first\nAccept Quest 1001\nAccept Quest 1002\nInside", 1, true), text)
    -- What is there folds away, below what is missing.
    ns.Adapter.onQuest = function(id) return id == 1001 end; E.Refresh("test"); ctx.advance(3)
    text = shown(U.lists.sheet.items)
    ctx.ok(text:find("Collected", 1, true) and not text:find("Accept Quest 1001", 1, true), text)
    U.Pick("got"); ctx.ok(shown(U.lists.sheet.items):find("Accept Quest 1001", 1, true), "unfolded")
    U.Pick("got"); ctx.ok(not shown(U.lists.sheet.items):find("Accept Quest 1001", 1, true), "folded")
    -- The menu lists every open dungeon and raid, and says when Attune has nothing for one.
    U.pick.buttons[1]:Click()
    local open = 0
    for _, e in ipairs(ns.Instances) do if (e.kind == "dungeon" or e.kind == "raid") and e.open ~= false then open = open + 1 end end
    ctx.ok(U.menu.frame:IsShown() and #U.menu.buttons >= open, #U.menu.buttons .. " of " .. open)
    U.menu.Close()
    U.sheet = "in:hyjal"; U.window.Refresh()
    ctx.ok(U.sum:GetText():find("Attune has no quests or attunement for this raid", 1, true), U.sum:GetText())
    ctx.ok(not U.lead.frame:IsShown(), "nothing to put first"); ctx.eq(#U.lists.sheet.items, 0)
    -- First on the route, without changing a filter.
    U.sheet = "in:brd"; U.window.Refresh(); ctx.ok(U.lead.frame:IsShown(), "button")
    U.lead.buttons[1]:Click(); ctx.advance(3)
    ctx.eq(ns.db.char.pin, "brd"); ctx.eq(ns.db.profile.show[2], false)
    ctx.ok(U.sum:GetText():find("on your route", 1, true) and U.sum:GetText():find("Stop", 1, true), U.sum:GetText())
    ctx.eq(E.route.stops[1].goals.brd ~= nil, true)
    U.Choose(nil); ctx.advance(3)
    for _, s in ipairs(E.route.stops) do ctx.ok(not s.place.instance, "gone again") end
end)

ct.test("an attunement holds the player up, a key that one in the group can have does not", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local U, E, W, A = ns.UI, ns.Engine, ns.Words, ns.Adapter
    local entry = {}
    for _, e in ipairs(ns.Instances) do entry[e.key] = e end
    local function prep(key) return W.Prep(E.route, W.Visit(E.route, entry[key])) end
    -- Onyxia: every player needs the attunement.
    local text, short, kind = prep("ony")
    ctx.eq(kind, "wait"); ctx.eq(short, "Not attuned"); ctx.ok(text:find("Not ready", 1, true), text)
    ctx.eq(W.Access(entry.ony)[1].own, true)
    world.quests[1005], world.quests[1006] = true, true; E.Refresh("test"); ctx.advance(3)
    ctx.eq(select(3, prep("ony")), "ready", "attuned")
    -- A key: named as missing, and the player is ready without it.
    entry.brd.pass = { item = 12344 }
    A.onQuest = function(id) return id == 1001 or id == 1002 end
    E.Refresh("test"); ctx.advance(3)
    U.Open("sheet"); U.sheet = "in:brd"; U.window.Refresh()
    ctx.ok(U.sum:GetText():find("Ready to enter", 1, true), U.sum:GetText())
    ctx.ok(U.sum:GetText():find("Item 12344 missing", 1, true), U.sum:GetText())
    local list = shown(U.lists.sheet.items)
    ctx.ok(list:find("Access\nItem 12344", 1, true), list)
    A.itemCount = function(id) return id == 12344 and 1 or 0 end
    A.inBags = function() return 0 end; U.window.Refresh()
    ctx.ok(U.sum:GetText():find("missing", 1, true), "in the bank it opens no door")
    A.inBags = A.itemCount
    U.window.Refresh()
    ctx.ok(not U.sum:GetText():find("missing", 1, true) and not shown(U.lists.sheet.items):find("Access", 1, true), "the player has it")
    entry.brd.pass = { goal = "brdkey" }
end)

ct.test("a stop that needs others says so, one stop ahead, and not in a group", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, W, A = ns.UI, ns.Engine, ns.Words, ns.Adapter
    local size, stops = 0, E.route.stops
    A.groupSize = function() return size end
    local function note() U.Refresh(); return U.hud.help:IsShown() and U.hud.help:GetText() or "" end
    local run
    for i, s in ipairs(stops) do if s.place.instance then run = i end end
    -- The dungeon is next.
    local first, dungeon = stops[1], stops[run]
    E.route.stops = { first, dungeon }
    ctx.ok(note():find("Next stop needs a group", 1, true), note())
    size = 5; ctx.fire("GROUP_ROSTER_UPDATE")
    ctx.ok(not U.hud.help:IsShown(), "gone as soon as there is a group")
    size = 0; ctx.fire("GROUP_ROSTER_UPDATE"); ctx.ok(note():find("needs a group", 1, true), "back")
    -- The dungeon is the current stop: the player is still on the way there.
    E.route.stops = { dungeon, first }; ctx.eq(note(), "|cffffb347Needs a group|r")
    size = 5; ctx.eq(note(), ""); size = 0
    -- An elite outside: the note is at the same place, and the Route tab has it too.
    local kill = { number = 1, key = "k", travel = 60, work = 60, ids = { "x" }, goals = { brd = true }, place = { key = "k", at = { 0, -4821, -1155 }, name = "Araj", map = 1455 },
        steps = { { id = "x", type = "Kill", ref = 1852, same = "Kill:1852:", count = 1, needs = {} } }, legs = {} }
    E.route.stops = { kill, first }; ctx.ok(note():find("Elite: bring help", 1, true), note())
    -- With a dungeon after it, both are said: the elite is the last chance to hear of it.
    E.route.stops = { kill, dungeon }
    ctx.ok(note():find("Elite: bring help", 1, true) and note():find("Next stop needs a group", 1, true), note())
    -- A route that may be old is still said to be old.
    E.failed = "x"; ctx.ok(note():find("Elite: bring help", 1, true) and U.hud.note:GetText():find("The last update failed", 1, true), note()); E.failed = nil
    -- The window is drawn after those who left are forgotten.
    local real, heard = U.Refresh, nil
    size = 3; ctx.fire("GROUP_ROSTER_UPDATE"); ns.Party.others = { a = { brd = true }, b = { brd = true } }
    U.Refresh = function(...) heard = ns.Party.Count("brd"); return real(...) end
    size = 2; ctx.fire("GROUP_ROSTER_UPDATE"); U.Refresh = real
    ctx.eq(heard, 0, "nobody who left is counted")
    size = 0; ctx.fire("GROUP_ROSTER_UPDATE")
    E.route.stops = { first, kill }; ctx.ok(note():find("Next stop is elite: bring help", 1, true), note())
    U.Open("route"); ctx.advance(0.2)
    local seen
    for _, row in ipairs(U.lists.route.items) do if row.id == "s2" then seen = row.detail end end
    ctx.ok(seen and seen:find("Elite: bring help", 1, true), tostring(seen))
    -- Dead already, or a rank nobody knows: no word.
    E.done.x = true; ctx.eq(W.Help(kill), nil); E.done.x = nil
    kill.steps[1].ref = 424242; ctx.eq(W.Help(kill), nil)
    -- A quest only counts for its work, not for taking it or handing it in.
    ctx.ok(ns.Quests[4182].elite, "dragons")
    for kind, want in pairs({ Work = "elite", ["Pick Up"] = false, ["Turn In"] = false }) do
        kill.steps[1].type, kill.steps[1].ref = kind, 4182
        ctx.eq(W.Help(kill) or false, want, kind)
    end
    -- The Love Potion: elite giants have the silver, the vial and the herbs are safe.
    for _, case in ipairs({ { "Item", 11405, "elite" }, { "Work", 4201, false }, { "Item", 8846, false, "gather" } }) do
        kill.steps[1] = { id = "x", type = case[1], ref = case[2], quest = 4201, goods = case[4], same = "x", count = 1, needs = {} }
        ctx.eq(W.Help(kill) or false, case[3], case[1] .. case[2])
    end
    ctx.ok(not ns.Quests[1448].elite, "a delivery that the source calls elite")
end)

ct.test("a quest for a trade is there only for those who have it", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, E, U, rank, spells = ns.Adapter, ns.Engine, ns.UI, nil, {}
    A.skill = function(line) return line == 164 and rank or nil end
    A.knows = function(spell) return spells[spell] == true end
    local function there()
        for _, g in ipairs(E.goals) do for _, s in ipairs(g.order) do if s.type == "Pick Up" and s.ref == 1001 then return true end end end
        return false
    end
    local function listed() E.Refresh("test"); ctx.advance(12); return there() end
    ns.Trades[1001] = ns.Trades[5306]
    ctx.eq(listed(), false, "no smith, or not loaded yet")
    rank = 300; ctx.eq(listed(), false, "a smith without the specialization")
    rank, spells[9787] = 249, true; ctx.eq(listed(), false, "a weaponsmith with too little skill")
    rank = 250; ctx.fire("SKILL_LINES_CHANGED"); ctx.advance(12)
    ctx.ok(there(), "learned it: the route is planned again by itself")
    -- The flag stands after the name, on the tracker, the Route tab and the checklist.
    local flag = "Accept Quest 1001 · |cff8fc7e8Weaponsmith|r"
    for i, stop in ipairs(E.route.stops) do
        for _, s in ipairs(stop.steps) do if s.type == "Pick Up" and s.ref == 1001 then E.route.stops[1], E.route.stops[i] = stop, E.route.stops[1] end end
    end
    U.Refresh()
    ctx.ok((U.hud.title:GetText() .. (U.hud.now:GetText() or "") .. (U.hud.next:GetText() or "")):find(flag, 1, true), U.hud.title:GetText())
    ctx.eq(ns.Words.Late({ step = { ref = 1001 }, stop = 4 }), "Too early for Quest 1001 · Weaponsmith: it starts at stop 4")
    U.Open("route"); ctx.advance(0.2); ctx.ok(shown(U.lists.route.items):find(bare(flag), 1, true), "Route tab")
    U.Open("sheet"); ctx.advance(0.2); ctx.ok(shown(U.lists.sheet.items):find(bare(flag), 1, true), "checklist")
    for _, spell in ipairs({ 17039, 17040, 17041 }) do
        spells[spell] = true; ctx.eq(listed(), false, "swords, hammers or axes chosen already"); spells[spell] = nil
    end
    rank, spells[9787] = 0, nil; A.onQuest = function(id) return id == 1001 end
    ctx.eq(listed(), true, "in the quest log, so it was offered")
    A.onQuest = function() return false end
    ns.Trades[1001] = ns.Trades[5127]
    rank = 284; ctx.eq(listed(), false); rank = 285; ctx.eq(listed(), true, "a blacksmith needs no specialization")
    ns.Trades[1001] = nil
end)

ct.test("a missing reputation says what helps, and becomes a stop when the player wants it", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, U, E, have = ns.Adapter, ns.UI, ns.Engine, 100
    A.reputation = function() return have end
    A.factionName = function() return "Sample Hold" end
    ns.Earn[529] = { quest = 8460, run = "brd" }
    E.Refresh("test"); ctx.advance(3); U.Open("route"); ctx.advance(0.2)
    local function row(id) for _, r in ipairs(U.lists.route.items) do if r.id == id then return r end end end
    local gate = row("helps:529")
    ctx.ok(gate and gate.title:find("Sample Hold: 8900 more reputation to Honored", 1, true), gate and gate.title or "no row")
    ctx.eq(bare(gate.detail), "1 quest for Lower Blackrock Spire waits for it"); ctx.ok(not row("earn:529"), "folded")
    -- With the mouse, on the row itself.
    local function click(id)
        U.lists.route.scroll:SetVerticalScroll(9999); ctx.advance(0.2)
        for _, b in ipairs(U.lists.route.rows) do if b.key == id and b:IsVisible() then b:Click(); return end end
        ctx.ok(false, "no row to click: " .. id)
    end
    click("helps:529"); ctx.advance(0.2)
    ctx.ok(row("earn:529").title:find("and do Quest 8460 for Grazle", 1, true), row("earn:529").title)
    ctx.ok(row("way:529").trailing:find("^stop %d"), "the dungeon is on the route")
    click("earn:529"); ctx.advance(3)
    local at
    for i, s in ipairs(E.route.stops) do for _, step in ipairs(s.steps) do if step.type == "Earn" then at = i end end end
    ctx.ok(at, "on the route"); ctx.ok(not row("helps:529"), "no longer waiting")
    ctx.eq(ns.Words.Title(E.route.stops[at]), "Earn 8900 reputation with Sample Hold")
    -- It counts down with the game's own number.
    have = 8990; ctx.fire("UPDATE_FACTION"); ctx.advance(3)
    local text = table.concat((ns.Words.Lines(E.route.stops[at])), "\n")
    ctx.ok(text:find("until Honored: 10 reputation to go", 1, true), text)
    -- The checklist does not ask for the quest that only helps with it.
    for _, s in ipairs(E.goals) do ctx.ok(ns.Words.Progress(s, E.route)) end
    -- Reached: the stop is gone, and the quest that waited is there.
    have = 9000; ctx.fire("UPDATE_FACTION"); ctx.advance(12)
    local earn, waited
    for _, s in ipairs(E.route.stops) do for _, step in ipairs(s.steps) do earn = earn or step.type == "Earn"; waited = waited or step.ref == 1003 end end
    ctx.ok(not earn and waited, "reached")
    -- Taken off again.
    have = 100; ctx.fire("UPDATE_FACTION"); ctx.advance(12); U.Pick("unearn:529"); ctx.advance(3)
    ctx.ok(row("helps:529"), "waiting again")
    -- The game does not say: no number is made up.
    A.reputation = function() end; E.Refresh("test"); ctx.advance(3)
    ctx.ok(row("helps:529").title:find("your reputation is not known", 1, true), row("helps:529").title)
    ns.Earn[529] = nil
end)

ct.test("the skill in a profession is read from the game", { failOnError = true }, function(ctx)
    local A = ctx.ns.Adapter
    if ctx.client == "forever" then
        ctx.character({ professions = { prof1 = { index = 6, name = "Mining", skillLine = 186, rank = 75 }, prof2 = { index = 7, name = "Blacksmithing", skillLine = 164, rank = 285 } } })
        ctx.eq(A.skill(164, 2018), 285); ctx.eq(A.skill(197, 3908), 0, "not learned")
    else
        ctx.eq(A.skill(164, 2018), nil, "not loaded yet")
        ctx.character({ skills = { { name = "Professions", header = true }, { name = "Blacksmithing", rank = 285, maxRank = 300 } } })
        local real = C_Spell and C_Spell.GetSpellName
        if real then C_Spell.GetSpellName = function(id) return id == 2018 and "Blacksmithing" or id == 3908 and "Tailoring" or real(id) end end
        ctx.eq(A.skill(164, 2018), 285); ctx.eq(A.skill(197, 3908), 0, "not learned")
        if real then C_Spell.GetSpellName = real end
    end
end)

ct.test("one way of an either-or and only the next visit are asked for", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, W, brd = ns.Engine, ns.Words, nil
    for _, e in ipairs(ns.Instances) do if e.key == "brd" then brd = e end end
    local out, inside = { key = "a", at = { 0, 0, 0 } }, { key = "in:brd", at = { 0, 9, 9 }, instance = brd }
    local g = { key = "brd", entry = brd, class = 2, steps = {}, order = {} }
    local function add(id, kind, ref, place, needs, more)
        local s = { id = id, type = kind, ref = ref, same = kind .. ":" .. ref, place = place, needs = needs or {}, count = 1 }
        for k, v in pairs(more or {}) do s[k] = v end
        g.steps[id] = s; g.order[#g.order + 1] = s
    end
    add("p1", "Pick Up", 1, out); add("p2", "Pick Up", 2, out)
    add("or", "Spacer", 0, nil, { "p1", "p2" }, { any = true })
    add("k1", "Kill", 11, inside, { "or" }); add("t1", "Turn In", 3, out, { "k1" })
    add("p3", "Pick Up", 4, out, { "t1" }); add("k2", "Kill", 12, inside, { "p3" }) -- a second visit
    add("k3", "Kill", 13, inside, { "k1" }) -- deeper, the same visit
    E.goals, E.active, E.done = { g }, {}, {}
    local route = { stops = {}, blocked = {} }
    local function names(list) local o = {}; for i, n in ipairs(list) do o[i] = (n.step or n).id end; return table.concat(o, " ") end
    local sheet = W.Sheet(route, W.Visit(route, brd))
    ctx.eq(names(sheet.collect), "p1"); ctx.eq(names(sheet.run), "k1 k3")
    -- Taken on the way, and no new plan yet: not the old answer.
    ctx.eq((select(3, W.Prep(route, W.Visit(route, brd)))), "wait")
    E.done = { p2 = true, ["or"] = true }; ns.Adapter.onQuest = function(id) return id == 2 end
    ctx.eq((select(3, W.Prep(route, W.Visit(route, brd)))), "ready")
    -- After the hand-in it is the second visit.
    E.done = { p1 = true, p2 = true, ["or"] = true, k1 = true, k3 = true, t1 = true }
    sheet = W.Sheet(route, W.Visit(route, brd))
    ctx.eq(names(sheet.run), "k2"); ctx.eq(names(sheet.collect):find("p3", 1, true) ~= nil, true)
end)

ct.test("filters and the other controls stay inside the window", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("route"); ns.Settings.Set("show.dungeon-quests", false); ctx.advance(3)
    local body = ns.UI.window.body
    ns.UI.Choose("ony"); ctx.advance(3)
    for _, size in ipairs({ 340, 460, 620, 900 }) do
    ns.UI.window.frame:SetSize(size, 600); ns.UI.window.Refresh()
    local list = { ns.UI.trace.frame, ns.UI.time.frame, ns.UI.pick.frame, ns.UI.filter.frame, ns.UI.clear.frame, ns.UI.snooze.frame }
    for i, f in ipairs(list) do
        ctx.ok(f:IsShown(), i)
        ctx.ok(f:GetLeft() >= body:GetLeft() - 1 and f:GetRight() <= body:GetRight() + 1, i .. ": " .. f:GetLeft() .. "-" .. f:GetRight() .. " in " .. body:GetLeft() .. "-" .. body:GetRight())
        for j = 1, i - 1 do
            local o = list[j]
            ctx.ok(f:GetRight() <= o:GetLeft() + 1 or o:GetRight() <= f:GetLeft() + 1 or f:GetTop() <= o:GetBottom() + 1 or o:GetTop() <= f:GetBottom() + 1, i .. " covers " .. j)
        end
    end
    end
end)

ct.test("a hearthstone with an unknown inn is explained, and standing there teaches it", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, E, U = ns.Adapter, ns.Engine, ns.UI
    local here = false
    A.bindLocation = function() return "Hidden Hollow" end
    A.itemCount = function(id) return id == 6948 and 1 or 0 end
    A.teleportReady = function(t) if t.item == 6948 then return 0 end end
    A.standsIn = function(name) return here and name == "Hidden Hollow" end
    E.Refresh("test"); ctx.advance(3); U.Open("route")
    ctx.ok(U.sum:GetText():find("the place of Hidden Hollow is not known", 1, true), U.sum:GetText())
    here = true; ctx.advance(10)
    ctx.ok(not U.sum:GetText():find("Hidden Hollow", 1, true), U.sum:GetText())
    ctx.eq(#E.net.teleports, 1)
end)

ct.test("items to craft or buy are named with what is in the bags, and the bank is not enough", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, W = ns.Adapter, ns.Words
    local bags, all, gold = 0, 0, 0
    A.inBags = function() return bags end
    A.itemCount = function() return all end
    A.money = function() return gold end
    local step = { type = "Item", ref = 12359, count = 2, goods = "craft", quest = 5801 }
    ctx.eq(W.Step(step), "Craft Item 12359 or buy it at the auction house (0 of 2), for Quest 5801")
    bags, all = 1, 2
    ctx.eq(W.Step(step), "Take Item 12359 from your bank (1 of 2 in your bags), for Quest 5801")
    bags = 2
    ctx.eq(W.Step(step), "Item 12359 (2 in your bags)")
    gold = 31234
    ctx.eq(W.Gate({ type = "Gold", ref = 150000, quest = 5538 }), "Quest 5538 needs: 15 gold. You have 3.")
    local stop = { steps = { step, step }, goals = {}, legs = {}, place = { market = true, name = "the auction house" } }
    ctx.eq(W.Title(stop), "Get 2 items before you go on")
    -- A sum that a quest waits for plans again, other coins do not.
    local E, plans = ns.Engine, 0
    local refresh = E.Refresh
    E.Refresh = function() plans = plans + 1 end
    E.gold = { [150000] = false }
    E.events.PLAYER_MONEY(); ctx.eq(plans, 0)
    gold = 150000; E.events.PLAYER_MONEY(); ctx.eq(plans, 1)
    E.Refresh = refresh
end)

ct.test("a wait names its time only when it is known", { failOnError = true }, function(ctx)
    local W = stage(ctx).Words
    ctx.eq(W.Leg({ kind = "wait", secs = 300, tool = "Hearthstone" }), "Wait 5 min for Hearthstone. Still faster than travelling.")
    ctx.eq(W.Leg({ kind = "wait", secs = 300, tool = "Hearthstone", guess = true }), "Wait for Hearthstone if it is not ready yet")
    local later = { number = 2, key = "x", steps = {}, goals = {}, place = { name = "x" }, legs = { { kind = "wait", secs = 4, tool = "Hearthstone", guess = true }, { kind = "teleport", secs = 10, name = "Inn", tool = "Hearthstone" } } }
    ctx.eq(W.Lines(later)[1], "Wait for Hearthstone if it is not ready yet")
end)

ct.test("the shopping list says what to buy, where it is, and what it is for", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, E, U, W = ns.Adapter, ns.Engine, ns.UI, ns.Words
    ctx.slash("/aeg shop")
    ctx.ok(U.head:GetText() == "Shopping list" and U.sum:GetText():find("no items or gold", 1, true), U.sum:GetText())
    local bags, all, gold = {}, {}, 2120000
    A.inBags = function(id) return bags[id] or 0 end
    A.itemCount = function(id) return all[id] or 0 end
    A.money = function() return gold end
    -- Two goals share the first quest. The second one is not on the route yet, behind a spacer.
    local function item(id, ref, count, quest) return { id = id, type = "Item", goods = "craft", ref = ref, count = count, quest = quest, same = "Item:" .. ref .. ":", needs = {} } end
    local function goal(key, entry, list)
        local g = { key = key, entry = entry, class = 1, order = list, steps = {} }
        for _, s in ipairs(list) do g.steps[s.id] = s end
        return g
    end
    local function first(id) return { id = id, type = "Turn In", ref = 5801, same = "Turn In:5801:", needs = {}, also = { "bar", "cash" } } end
    local cash = { id = "cash", type = "Gold", ref = 150000, quest = 5801, same = "Gold:150000:", needs = {} }
    local brd, lbrs = ns.Instances[2], ns.Instances[3]
    local far = { id = "far", type = "Turn In", ref = 4201, same = "Turn In:4201:", needs = { "gap" } }
    E.active = { goal("a", brd, { item("bar", 12359, 2, 5801), cash, first("one") }),
        goal("b", lbrs, { item("bar", 12359, 2, 5801), cash, first("two"), item("herb", 8846, 4, 4201), { id = "gap", type = "Spacer", needs = { "herb" } }, far }) }
    E.done = {}
    E.route.stops[3].ids[#E.route.stops[3].ids + 1] = "one"
    local list = W.Shopping(E.route)
    ctx.eq(#list.buy, 2); ctx.eq(list.buy[1].ref, 12359); ctx.eq(list.buy[1].count, 2) -- once, though two goals want it
    ctx.eq(list.buy[1].stop, 3); ctx.eq(list.buy[2].stop, nil); ctx.eq(list.before, 3); ctx.eq(list.gold.count, 150000)
    U.window.Refresh()
    local rows = shown(U.lists.shop.items)
    ctx.eq(U.head:GetText(), "2 things to buy")
    ctx.ok(U.sum:GetText():find("Get it before stop 3", 1, true) and U.sum:GetText():find("15 gold needed, you have 212", 1, true), U.sum:GetText())
    ctx.ok(rows:find("Item 12359", 1, true) and rows:find("15 gold", 1, true), rows)
    ctx.ok(U.lists.shop.items[2].detail:find("Quest 5801 · needed at stop 3", 1, true), U.lists.shop.items[2].detail)
    ctx.ok(U.lists.shop.items[3].detail:find("not on the route yet", 1, true), U.lists.shop.items[3].detail)
    -- One in the bags and one in the bank: nothing to buy, but not ready either.
    bags[12359], all[12359], bags[8846], all[8846] = 1, 2, 4, 4
    ctx.eq(W.Buy(E.active[1].order[1]), "Take 1 Item 12359 from your bank")
    U.window.Refresh(); ctx.eq(U.head:GetText(), "1 in your bank")
    all[12359] = 1; ctx.eq(W.Buy(E.active[1].order[1]), "Buy 1 Item 12359")
    bags[12359], all[12359] = 2, 2
    U.window.Refresh()
    ctx.eq(U.head:GetText(), "You have everything"); ctx.ok(U.sum:GetText():find("Ready to leave town", 1, true), U.sum:GetText())
    -- Missing gold shows also when it holds up the whole route.
    gold = 30000; E.route.stops = {}
    U.window.Refresh()
    ctx.eq(U.head:GetText(), "Not enough gold"); ctx.ok(shown(U.lists.shop.items):find("15 gold", 1, true), "gold is listed")
    -- A finished quest needs nothing any more.
    E.done = { one = true, two = true, far = true }
    ctx.eq(#W.Shopping(E.route).ready, 0); ctx.eq(W.Shopping(E.route).gold, nil)
    -- Either of two items will do. With one of them in the bags the other is not needed.
    local either = { id = "either", type = "Turn In", ref = 5001, same = "Turn In:5001:", any = true, needs = { "bar", "herb" } }
    bags[8846], all[8846] = 0, 0
    E.active, E.done = { goal("c", brd, { item("bar", 12359, 2), item("herb", 8846, 4), either }) }, {}
    ctx.eq(#W.Shopping(E.route).ready, 1); ctx.eq(#W.Shopping(E.route).bank + #W.Shopping(E.route).buy, 1)
    ctx.ok(W.Use(W.Shopping(E.route).ready[1]):find("one of several ways", 1, true), "a choice")
    bags[12359], all[12359] = 0, 0
    U.window.Refresh(); ctx.eq(U.head:GetText(), "1 thing to buy")
    local at_market = { steps = E.active[1].order, goals = {}, legs = {}, place = { market = true, name = "the auction house" } }
    ctx.ok(table.concat(W.Lines(at_market, true), "|"):find("Buy 2 Item 12359, one of several ways", 1, true), "the tracker says so")
    -- The name comes later than the list.
    local named = A.itemName
    A.itemName = function() end
    U.window.Refresh(); ctx.ok(shown(U.lists.shop.items):find("item 12359", 1, true), "the number stands in")
    A.itemName = named
    E.events.GET_ITEM_INFO_RECEIVED("GET_ITEM_INFO_RECEIVED", 12359)
    ctx.ok(shown(U.lists.shop.items):find("Item 12359", 1, true), "then the name")
    bags[12359], all[12359] = 2, 2
    E.done = { bar = true }
    ctx.eq(#W.Shopping(E.route).ready, 1); ctx.eq(#W.Shopping(E.route).bank + #W.Shopping(E.route).buy, 0)
    -- Two quests that need two bars each: four, on the list and on the tracker.
    local two = { id = "second", type = "Turn In", ref = 5002, same = "Turn In:5002:", needs = { "more" } }
    E.active, E.done = { goal("d", brd, { item("bar", 12359, 2, 5801), first("one"), item("more", 12359, 2, 5002), two }) }, {}
    ctx.eq(W.Shopping(E.route).buy[1].count, 4); ctx.eq(W.Buy(E.active[1].order[1]), "Buy 2 Item 12359")
    -- What a filter hides is not on the list, and a sum that cannot be read is no error.
    two.inside = true; ns.db.profile.where, E.done = "outside", {}
    ctx.eq(W.Shopping(E.route).ready[1].count, 2)
    ns.db.profile.where = "both"
    E.active, E.done = { goal("e", brd, { { id = "cash", type = "Gold", same = "Gold:nil:", needs = {} }, first("one") }) }, {}
    ctx.eq(W.Shopping(E.route).gold, nil)
    -- The purse is read again with every coin while the list is open.
    E.active, E.done, E.gold = { goal("f", brd, { cash, first("one") }) }, {}, {}
    U.window.Refresh(); ctx.ok(U.sum:GetText():find("you have 3", 1, true), U.sum:GetText())
    gold = 100000; E.events.PLAYER_MONEY()
    ctx.ok(U.sum:GetText():find("you have 10", 1, true), U.sum:GetText())
end)

ct.test("close and settings are the shared glyphs in the same places, also without them in an older library", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U = ns.UI
    local function at(frame, b, right, what)
        ctx.ok(math.abs(frame:GetRight() - b:GetRight() - right) < 0.1 and math.abs(frame:GetTop() - b:GetTop() - 4) < 0.1, what .. " place")
        if b.glyph then ctx.ok(math.abs(b:GetWidth() - 24) < 0.1 and math.abs(b:GetHeight() - 24) < 0.1, what .. " size") end
    end
    local function both(what)
        U.Open("route"); ctx.advance(0.2)
        at(U.hud, U.hud.close, 4, what .. " tracker close"); at(U.hud, U.hud.gear, 32, what .. " tracker settings")
        at(U.window.frame, U.window.close, 4, what .. " window close"); at(U.window.frame, U.cog, 32, what .. " window settings")
        for _, b in ipairs({ U.hud.gear, U.cog }) do
            b:Click(); ctx.ok(ns.window.frame:IsShown(), what .. " opens the settings"); ns.window.Close()
        end
    end
    both("shared")
    ns.OpenSettings("home"); ns.Report(); ns.Intro.Open(); ctx.advance(0.2)
    for what, b in pairs({ tracker = U.hud.close, gear = U.hud.gear, window = U.window.close, cog = U.cog, settings = ns.window.close, intro = ns.Intro.window.close }) do
        ctx.ok(b.glyph, what .. " is a glyph")
    end
    ns.window.Close(); ns.Intro.window.Close(); U.window.Close(); U.hud:Hide()
    local lib = ns.LTTProvider(21)
    local new = lib.NewTitleControls
    lib.NewTitleControls = nil
    U.hud, U.window, U.cog, ns.window, ns.copy, ns.Intro.window = nil, nil, nil, nil, nil, nil
    local ok, why = pcall(function() U.Refresh(); both("older"); ctx.ok(not U.cog.glyph and not U.window.close.glyph, "its own buttons"); ns.Report() end)
    lib.NewTitleControls = new
    ctx.ok(ok, tostring(why))
end)

ct.test("the header card is on every screen, with the cog by the close button", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local U = ns.UI
    world.quests[1001] = true; ns.Engine.Refresh("test"); ctx.advance(3)
    local least, most = 1000, 0
    for _, screen in ipairs({ "route", "sheet", "shop", "goals", "done", "table" }) do
        U.Open(screen == "table" and "route" or screen)
        if screen == "table" then U.pick.buttons[1]:Click() end
        ctx.ok(U.card:IsShown(), screen)
        for id, list in pairs(U.lists) do ctx.ok(not list.search, "one search box, in the card: " .. id) end
        least, most = math.min(least, U.card:GetHeight()), math.max(most, U.card:GetHeight())
        ctx.eq(U.snooze.frame:IsShown(), screen == "route")
        ctx.ok(U.cog:IsVisible() and U.cog:GetRight() <= U.window.close:GetLeft(), "cog on " .. screen)
    end
    ctx.ok(most - least <= 12, ("%d to %d high"):format(least, most))
    U.cog:Click(); ctx.ok(ns.window.frame:IsShown(), "settings open")
    -- The title of the checklist switches the dungeon, and the search is in the card.
    U.Open("sheet"); U.pick.buttons[1]:Click()
    ctx.ok(U.menu.frame:IsShown() and #U.menu.buttons > 0, "dungeons")
    U.menu.Close()
    U.Open("done")
    local all = #U.lists.done.items
    ctx.ok(U.search.frame:IsShown(), "search")
    local hidden = 0
    U.search.frame:HookScript("OnHide", function() hidden = hidden + 1 end)
    U.window.Refresh(); ctx.eq(hidden, 0) -- hiding it would take the cursor out while the player types
    U.query = "no such step"; U.window.Refresh(); ctx.eq(#U.lists.done.items, 0)
    U.query = "quest 1001"; U.window.Refresh()
    ctx.ok(#U.lists.done.items > 0 and #U.lists.done.items <= all, "found")
    U.query = nil
end)

ct.test("every window follows the appearance settings and the theme", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local themes = ns.Themes()
    ns.UI.Open("route"); ns.OpenSettings("appearance"); ctx.advance(1)
    local function near(got, want, what) ctx.ok(math.abs(got - want) < 0.01, what .. ": " .. tostring(got)) end
    near(ns.UI.window.surface.fill:GetAlpha(), 1, "background before any change")
    ctx.ok(themes.SetLook({ opacity = 0.3, textOpacity = 0.5, scale = 1.2 })); ctx.advance(1)
    for name, view in pairs({ route = ns.UI.window, settings = ns.window }) do
        near(view.surface.fill:GetAlpha(), 0.3, name .. " background"); near(view.frame:GetScale(), 1.2, name .. " size")
    end
    near(ns.UI.sum:GetAlpha(), 0.5, "the addon's own text"); near(ns.UI.window.body:GetAlpha(), 1, "text is not dimmed twice")
    near(ns.UI.hud:GetScale(), 1, "the tracker keeps its size"); near(ns.UI.surface.fill:GetAlpha(), 1, "the tracker keeps its background")
    -- The tracker's own settings leave the windows alone.
    ns.Settings.Set("tracker.background-opacity", 60); ns.Settings.Set("tracker.scale", 150); ctx.advance(1)
    near(ns.UI.hud:GetScale(), 1.5, "tracker size"); near(ns.UI.surface.fill:GetAlpha(), 0.6, "tracker background")
    near(ns.UI.window.frame:GetScale(), 1.2, "route size stays"); near(ns.UI.window.surface.fill:GetAlpha(), 0.3, "route background stays")
    ctx.eq(themes.Selected(), "classic")
    ctx.ok(ns.Settings.Set("theme", "frostguard"), "theme"); ctx.advance(2)
    ctx.eq(ns.db.profile.theme, "frostguard")
    near(ns.UI.window.surface.fill:GetAlpha(), 0.3, "opacity stays after a theme change")
    ctx.ok(ns.Settings.Set("theme", "nothing") == false, "unknown theme refused")
    ctx.eq(themes.Joined(), false, "the theme of all addons stays off")
end)

ct.test("an update keeps the look that the player chose, once for each profile", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local db = ns.db
    local function near(got, want, what) ctx.ok(got and math.abs(got - want) < 0.01, what .. ": " .. tostring(got)) end
    -- Two profiles as an older version left them.
    local function old(theme, scale, background, text)
        local p = db.profile
        p.theme, p.hud.scale, p.hud.background, p.hud.text = theme, scale, background, text
        for k in pairs(p.look) do p.look[k] = nil end
        db.global.start = nil
    end
    local first = db:GetCurrentProfile()
    db:SetProfile("Second"); old("black", 100, 80, 100)
    db:SetProfile(first); old("frostguard", 120, 30, 50)
    db.global.notices, db.global.sharedTheme = nil, nil
    local function check(what)
        ns = ctx.ns
        ns.UI.Open("route"); ctx.advance(1)
        near(ns.UI.window.frame:GetScale(), 1.2, what .. " window size"); near(ns.UI.window.surface.fill:GetAlpha(), 0.3, what .. " window background")
        near(ns.UI.sum:GetAlpha(), 0.5, what .. " window text"); near(ns.Themes().Look().iconOpacity, 0.5, what .. " window icons"); near(ns.UI.hud:GetScale(), 1.2, what .. " tracker size")
        near(ns.UI.surface.fill:GetAlpha(), 0.3, what .. " tracker background")
        ctx.eq(ns.Themes().Selected(), "frostguard", what); ctx.eq(ns.Themes().Joined(), false, what)
        -- The notices join the stack of all addons. The old look waits for "Show in its own group".
        ctx.ok(ns.UI.Notices().Look().scale ~= 1.2, what .. " shared notice size")
        local kept = ns.db.global.notices.scopes[ns.db:GetCurrentProfile()]
        ctx.eq(kept.detached, nil, what .. " shared notices")
        kept.detached = true
        local look = ns.UI.Notices().Look()
        kept.detached = nil
        near(look.scale, 1.2, what .. " notice size"); near(look.opacity, 0.3, what .. " notice background"); near(look.textOpacity, 0.5, what .. " notice text")
        ctx.eq(ns.Settings.Get("tracker.scale"), 120, what); ctx.eq(ns.Settings.Get("tracker.background-opacity"), 30, what)
    end
    ctx.reload(); ctx.advance(4); check("after the update")
    ctx.reload(); ctx.advance(4); check("after a reload")
    ns.db:SetProfile("Second"); ctx.advance(2); ns.UI.Open("route"); ctx.advance(1)
    near(ns.UI.window.frame:GetScale(), 1, "the other profile's size"); near(ns.UI.window.surface.fill:GetAlpha(), 0.8, "the other profile's background")
    ctx.eq(ns.Themes().Selected(), "black")
    ns.db:SetProfile(first); ctx.advance(2); check("back again")
    -- What the player resets stays reset.
    ctx.ok(ns.Themes().SetLook({ scale = false, opacity = false, textOpacity = false })); ctx.ok(ns.UI.Notices().SetLook({ scale = false }, false))
    ctx.reload(); ctx.advance(4); ns = ctx.ns; ns.UI.Open("route"); ctx.advance(1)
    ns.db.global.notices.scopes[first].detached = true
    near(ns.UI.window.frame:GetScale(), 1, "reset size"); near(ns.UI.window.surface.fill:GetAlpha(), 1, "reset background")
    ctx.ok(ns.UI.Notices().Look().scale ~= 1.2, "reset notice size"); near(ns.UI.hud:GetScale(), 1.2, "the tracker is not reset")
    -- One old text opacity is now two settings.
    ctx.eq(ns.Settings.Get("tracker.text-opacity"), 50); ctx.eq(ns.Settings.Get("tracker.icon-opacity"), 50)
end)

ct.test("a new player starts with Classic at 100%, and an older profile keeps its look without a saved value", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local function near(got, want, what) ctx.ok(got and math.abs(got - want) < 0.01, what .. ": " .. tostring(got)) end
    local function look(what, theme, back)
        ns.UI.Open("route"); ctx.advance(1)
        ctx.eq(ns.Themes().Selected(), theme, what); ctx.eq(ns.Settings.Get("theme"), theme, what)
        near(ns.UI.surface.fill:GetAlpha(), back, what .. " tracker background"); near(ns.UI.window.surface.fill:GetAlpha(), back, what .. " window background")
        near(ns.UI.hud:GetScale(), 1, what .. " tracker size"); near(ns.UI.window.frame:GetScale(), 1, what .. " window size")
        for _, key in ipairs({ "text", "icon" }) do ctx.eq(ns.Settings.Get("tracker." .. key .. "-opacity"), 100, what) end
        ctx.ok(not ns.UI.Notices().Look().scale or ns.UI.Notices().Look().scale == 1, what .. " notices")
    end
    look("new player", "classic", 1)
    ns.OpenSettings("home"); ctx.advance(0.5)
    near(ns.window.frame:GetWidth(), 940, "settings width"); near(ns.window.frame:GetHeight(), 620, "settings height"); ns.window.Close()
    ctx.reload(); ctx.advance(4); ns = ctx.ns; look("new player after a reload", "classic", 1)
    -- As 0.26 left it when nothing was changed: only the character's profile name, and the window's old size.
    local db = ns.db
    local first = db:GetCurrentProfile()
    db:ResetProfile(); db.global.start, db.global.notices = nil, nil
    for k in pairs(db.profile.look) do db.profile.look[k] = nil end
    db.profile.windows.settings = { point = "TOPLEFT", x = 100, y = -100, width = 760, height = 520 }
    ctx.reload(); ctx.advance(4); ns = ctx.ns; look("older player", "black", 0.8)
    ctx.eq(ns.db.global.notices.scopes[first].detached, nil, "the unchanged notice stays in the stack of all addons")
    ns.OpenSettings("home"); ctx.advance(0.5); near(ns.window.frame:GetWidth(), 940, "the old size was not a choice"); ns.window.Close()
    ctx.reload(); ctx.advance(4); ns = ctx.ns; look("older player after a reload", "black", 0.8)
    ns.db:SetProfile("Fresh"); ctx.advance(2); look("new profile", "classic", 1)
    ns.db:SetProfile(first); ctx.advance(2); look("back", "black", 0.8)
    ns.db:ResetProfile(); ctx.advance(2); look("reset", "classic", 1)
    ctx.reload(); ctx.advance(4); ns = ctx.ns; look("reset after a reload", "classic", 1)
end)

ct.test("profiles that saved nothing are known by their characters", { failOnError = true }, function(ctx)
    local ns = ctx.ns
    local saved = { profileKeys = { A = "Default" }, profiles = { Other = { theme = "frostguard", hud = { background = 100, text = 60 } } } }
    ns.KeepStart(saved)
    ctx.eq(saved.profiles.Default.theme, "black"); ctx.eq(saved.profiles.Default.hud.background, 80); ctx.eq(saved.profiles.Default.hud.icon, nil)
    ctx.eq(saved.profiles.Other.theme, "frostguard"); ctx.eq(saved.profiles.Other.hud.background, 100); ctx.eq(saved.profiles.Other.hud.icon, 60)
    saved.profiles.Default = {}; ns.KeepStart(saved); ctx.eq(saved.profiles.Default.theme, nil, "only once")
end)

ct.test("the tracker has a sample, a move mode and a default look", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, S = ns.UI, ns.Settings
    S.Set("tracker", false); ctx.advance(0.5); ctx.ok(not U.hud:IsShown(), "off")
    U.Sample(); ctx.advance(1); ctx.ok(U.hud:IsShown(), "the sample shows"); ctx.ok(not U.window or not U.window.frame:IsShown(), "without the route window")
    ctx.advance(10); U.Sample(); ctx.advance(10); ctx.ok(U.hud:IsShown(), "a second click starts again")
    ctx.advance(6); ctx.ok(not U.hud:IsShown(), "and it ends"); ctx.eq(ns.Settings.Get("tracker"), false)
    S.Move(); ctx.advance(0.5)
    ctx.ok(U.hud:IsShown() and U.hud.placing[1].frame:IsShown() and U.hud.placing[2].frame:IsShown(), "Done and Cancel")
    U.hud:ClearAllPoints(); U.hud:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 200, -200)
    U.hud.placing[2].buttons[1]:Click(); ctx.advance(0.5); ctx.eq(ns.db.profile.hud.position, nil, "Cancel"); ctx.ok(not U.hud:IsShown(), "off again")
    S.Move(); ctx.advance(0.5); U.dragged = true; U.hud:ClearAllPoints(); U.hud:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 200, -200)
    U.hud.placing[1].buttons[1]:Click(); ctx.advance(0.5)
    ctx.ok(ns.db.profile.hud.position and math.abs(ns.db.profile.hud.position.x - 200) < 1, "Done keeps the place"); ctx.ok(not U.moving, "over")
    S.Set("tracker", true); ctx.advance(0.5); ctx.ok(U.hud:IsShown() and not U.hud.placing[1].frame:IsShown(), "no buttons left")
    -- Its own color, and the theme's again.
    local t = ns.db.profile.hud
    t.color = { 0.5, 0.2, 0.1 }; U.Look(); ctx.ok(U.tinted, "own color")
    t.color = nil; U.Look(); ctx.ok(not U.tinted, "the theme's color")
    S.Set("tracker.icon-opacity", 40); ctx.advance(0.5)
    ctx.ok(math.abs(U.hud.divider:GetAlpha() - 0.4) < 0.01, "icons"); ctx.ok(math.abs(U.hud.title:GetAlpha() - 1) < 0.01, "text stays")
end)

ct.test("other addons can ask whether the route needs an item", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, A = ns.Engine, ns.Adapter
    local bus = assert(ns.LTTProvider(21, "RegisterMessages").RegisterMessages("SomeSeller"))
    local function ask(id)
        local answers, failed = bus.AskAll("keep-item", { itemID = id })
        return answers.AttuneEndgame, failed.AttuneEndgame
    end
    local yes = ask(5001); ctx.ok(yes and yes.keep == true, "to collect"); ctx.eq(yes.reason, "Needed for your route")
    A.itemCount = function(id) return id == 5001 and 3 or 0 end
    E.Refresh("test"); ctx.advance(3); yes = ask(5001); ctx.ok(yes and yes.keep == true, "in the bags, not handed in")
    -- One look into a table: nothing is read from the game.
    local before = A.itemCount; A.itemCount = function() error("scanned") end; ctx.ok(ask(5001).keep, "no scan"); A.itemCount = before
    for _, bad in ipairs({ 999999, "5001", false }) do local answer, why = ask(bad); ctx.eq(answer, nil); ctx.eq(why, "none") end
    local answer, why = bus.Ask("AttuneEndgame", "keep-item", "5001"); ctx.eq(answer, nil); ctx.eq(why, "none")
    world.quests[1002] = true; E.Refresh("test"); ctx.advance(3)
    local no = ask(5001); ctx.ok(no and no.keep == false, "handed in")
    -- A goal that is off is not on the route, but the player may still want it: no answer.
    world.quests[1002] = nil; ns.Settings.Set("goal.brd", false); E.Refresh("test"); ctx.advance(3)
    ctx.eq((ask(5001)), nil, "goal off"); ns.Settings.Set("goal.brd", true); ctx.advance(3); ctx.ok(ask(5001).keep, "goal on again")
    -- The key of a dungeon on the route.
    E.route = { stops = { { place = { instance = { pass = { item = 7146 } } } } } }; ns.Keep.Build(); ctx.ok(ask(7146).keep, "key")
    -- Before the first route every item waits, but never for long.
    local route, began = E.route, E.began
    local function loading(what, want)
        local got, failed = ask(999999)
        ctx.eq(got and got.reason, want and "Your route is still loading" or nil, what); ctx.eq(got and got.keep, want or nil, what); ctx.eq(failed, not want and "none" or nil, what)
    end
    E.Refresh = function() end -- no plan comes
    ns.Keep.items, E.route, E.began = nil, nil, GetTime(); loading("loading", true)
    ctx.eq((bus.Ask("AttuneEndgame", "keep-item", "5001")), nil, "not a question")
    E.problem = "missing"; loading("Attune cannot be read", false); E.problem = nil; loading("loading again", true)
    E.failed = "error"; loading("the plan failed", false); E.failed = nil
    ns.enabled = false; loading("switched off", false); ns.enabled = true
    ctx.advance(ns.UI.PATIENCE + 1); loading("the wait is over", false)
    E.route, E.began = route, GetTime(); ns.Keep.Build(); loading("a route is there", false)
end)

ct.test("a seller waits from the login until the first route, and not below the start level", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local function ask()
        local bus = ns.LTTProvider(21, "RegisterMessages").RegisterMessages("SomeSeller")
        local answers = bus.AskAll("keep-item", { itemID = 999999 }); bus.Release()
        return answers.AttuneEndgame
    end
    ctx.eq(ask(), nil, "a route is there")
    ctx.character({ player = { level = 60 } }); ctx.reload(); ns = ctx.ns
    local first = ask(); ctx.ok(first and first.keep and first.reason == "Your route is still loading", "right after the login")
    ctx.advance(ns.UI.PATIENCE + 2); ctx.eq(ask(), nil, "it ends")
    ctx.character({ player = { level = 40 } }); ctx.reload(); ctx.advance(0.1); ns = ctx.ns
    ctx.ok(ns.Resting(), "below the start level"); ctx.eq(ask(), nil, "no answer")
end)

ct.test("names that the game hides in a dungeon are unknown, not an error", { failOnError = true }, function(ctx)
    local npcName = ctx.ns.Adapter.npcName -- the real one; the stage replaces it
    local ns, world = stage(ctx)
    local E, A = ns.Engine, ns.Adapter
    local hidden, name, guid = false, UnitName, UnitGUID
    UnitName = function(unit, ...) if hidden and unit ~= "player" then return secretwrap("Someone") end; return name(unit, ...) end
    UnitGUID = function(unit, ...) if hidden and unit ~= "player" then return secretwrap("Creature-0-0-0-0-1-0") end; return guid(unit, ...) end
    hidden = true
    ctx.ok(issecretvalue(UnitName("npc")), "hidden")
    ctx.eq(A.talkingTo(), nil, "unknown"); ctx.ok(#A.attuneKeys() > 0, "the player's own name stays known")
    -- At the end of the walk, where the name of the person is compared.
    local stop = E.route.stops[1]
    world.at = stop.place.at
    for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "MERCHANT_SHOW", "BANKFRAME_OPENED" }) do
        E.trip = { key = stop.key, now = 1, since = 0, steps = stop.steps, legs = { { kind = "walk", name = stop.place.name, at = stop.place.at, secs = 60 } } }
        E.events[event](event)
        ctx.ok(not E.trip.met, event .. " proves nothing without a name")
    end
    -- A name in a tooltip, and a message of another addon.
    local tip = C_TooltipInfo and C_TooltipInfo.GetHyperlink
    if tip then
        C_TooltipInfo.GetHyperlink = function() return { lines = { { leftText = secretwrap("Boss") } } } end
        ctx.eq(npcName(987654), nil, "a hidden name")
        C_TooltipInfo.GetHyperlink = function() return { lines = { { leftText = "Boss" } } } end
        ctx.eq(npcName(987654), "Boss", "asked again, not kept as unknown")
        C_TooltipInfo.GetHyperlink = tip
    end
    -- In the game a hidden text is still a string by its type. The simulated one is a table, which would hide the error.
    setfenv(ns.Party.Heard, setmetatable({ type = function(v) return issecretvalue(v) and "string" or type(v) end }, { __index = _G }))
    ns.Party.Heard("CHAT_MSG_ADDON", "AttuneEndgame", "1:brd", "PARTY", secretwrap("Someone"))
    ns.Party.Heard("CHAT_MSG_ADDON", "AttuneEndgame", secretwrap("1:brd"), "PARTY", "Someone")
    ns.Party.Heard("CHAT_MSG_ADDON", secretwrap("AttuneEndgame"), "1:brd", "PARTY", "Someone")
    ctx.eq(next(ns.Party.others), nil, "nobody is noted")
    ns.Party.Heard("CHAT_MSG_ADDON", "AttuneEndgame", "1:brd", "PARTY", "Someone"); ctx.ok(ns.Party.others.Someone, "an open message counts")
    UnitName, UnitGUID = name, guid
end)

ct.test("every settings page has a line of help and its heading in the sidebar", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local function texts(frame, out)
        for _, r in ipairs({ frame:GetRegions() }) do if r.GetText and r:IsVisible() and r:GetText() then out[#out + 1] = r:GetText() end end
        for _, c in ipairs({ frame:GetChildren() }) do if c:IsVisible() then texts(c, out) end end
        return out
    end
    local function has(page, ...)
        ns.OpenSettings(page); ctx.advance(0.5)
        local all = "\n" .. table.concat(texts(ns.window.frame, {}), "\n") .. "\n"
        for _, want in ipairs({ ... }) do ctx.ok(all:find("\n" .. want .. "\n", 1, true), page .. ": " .. want .. " in" .. all) end
    end
    has("home", "Setup", "Display", "Addon", "Choose who you are at level 60, and what the addon shows you.")
    has("navigation", "Choose who shows the way, and how you travel.")
    has("advanced", "Record a problem and copy a report about it.", "Recording", "Enable debug recording", "Debug report", "Show debug report", "Clear", "Clear recording")
    has("about", "See the version, how to start, and every chat command.", "Compare the included versions with the ones loaded for this session.")
    local function find(frame, text)
        for _, r in ipairs({ frame:GetRegions() }) do if r.GetText and r:IsVisible() and r:GetText() == text then return r end end
        for _, c in ipairs({ frame:GetChildren() }) do local r = c:IsVisible() and find(c, text); if r then return r end end
    end
    ctx.eq(math.floor(find(ns.window.frame, "Compare the included versions with the ones loaded for this session."):GetWidth() + 0.5), 600, "as wide as the other pages")
    ctx.ok(tostring(ns.window.surface.icon:GetTexture()):find("AttuneEndgame/Media/icon", 1, true), "the addon's icon: " .. tostring(ns.window.surface.icon:GetTexture()))
    ns.window.tabs.buttons[2]:Click(); ctx.advance(0.5)
    has("about", "Commands", "Enter commands in chat. Replace text in angle brackets with your own value.")
end)

ct.test("the look of the notices follows a copied, reset and deleted profile", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local db, notices = ns.db, ns.UI.Notices()
    local first = db:GetCurrentProfile()
    local function near(got, want, what) ctx.ok(got and math.abs(got - want) < 0.01, what .. ": " .. tostring(got)) end
    ctx.eq(db.global.notices.scopes[first].detached, nil, "an unchanged profile stays in the stack of all addons")
    -- One old value changed: all of the old look and its place come along.
    db:SetProfile("Old"); db.global.notices.scopes.Old = nil
    db.profile.hud.scale, db.profile.hud.background, db.profile.oldStart = 120, 80, true; for k in pairs(db.profile.look) do db.profile.look[k] = nil end
    db:SetProfile(first); db:SetProfile("Old"); ctx.advance(1)
    local kept = db.global.notices.scopes.Old
    local own = kept.own
    ctx.eq(kept.detached, nil, "it joins the stack of all addons"); ctx.ok(math.abs(notices.Look().scale - 1.2) > 0.01, "with the look of all")
    kept.detached = true -- "Show in its own group"
    local look = notices.Look()
    near(look.scale, 1.2, "size"); near(look.opacity, 0.8, "the old default background"); near(look.textOpacity, 1, "text"); near(look.iconOpacity, 1, "icon")
    ctx.eq(own.rows, nil, "how many show at once is not carried over")
    ctx.eq(own.point, "TOP"); near(own.y, -150, "the old place")
    -- A copy brings what the player set on the Notices tab.
    ctx.ok(notices.SetLook({ scale = 1.5 }, false))
    db:SetProfile("New"); ctx.advance(1); ctx.ok(math.abs(notices.Look().scale - 1.5) > 0.01, "a new profile starts new")
    db:CopyProfile("Old"); ctx.advance(1); near(notices.Look().scale, 1.5, "copied")
    db:ResetProfile(); ctx.advance(1)
    ctx.eq(db.global.notices.scopes.New.detached, nil, "back in the stack of all addons"); ctx.ok(math.abs(notices.Look().scale - 1.5) > 0.01, "reset")
    ctx.reload(); ctx.advance(4); ns = ctx.ns; db, notices = ns.db, ns.UI.Notices()
    ctx.eq(db:GetCurrentProfile(), "New"); ctx.ok(math.abs(notices.Look().scale - 1.5) > 0.01, "still reset after a reload")
    db:SetProfile(first); db:DeleteProfile("Old"); ctx.eq(db.global.notices.scopes.Old, nil, "deleted")
    ctx.ok(db.global.notices.scopes[first], "the others stay")
end)

ct.test("the Theme tab changes no text of the tracker, only its colors", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Choose("brd"); ctx.advance(3) -- with its button
    local function read()
        local out = {}
        local function walk(f)
            for _, r in ipairs({ f:GetRegions() }) do
                if r.GetTextColor and r:GetText() then out[#out + 1] = ("%s %.2f %.2f"):format(r:GetText(), select(4, r:GetTextColor()) or 1, r:GetAlpha()) end
            end
            for _, c in ipairs({ f:GetChildren() }) do walk(c) end
        end
        walk(ns.UI.hud)
        return table.concat(out, "\n")
    end
    local before = read()
    ctx.ok(before:find("Clear", 1, true), before)
    ctx.ok(ns.Themes().SetLook({ textOpacity = 0.4, iconOpacity = 0.4, opacity = 0.2, scale = 1.5 })); ctx.advance(1)
    ctx.eq(read(), before)
    ctx.ok(math.abs(ns.UI.hud:GetScale() - 1) < 0.01 and math.abs(ns.UI.surface.fill:GetAlpha() - 1) < 0.01, "nor its size or background")
    local r1, g1, b1 = ns.UI.hud.title:GetTextColor()
    ns.Settings.Set("theme", "frostguard"); ctx.advance(2)
    local r2, g2, b2 = ns.UI.hud.title:GetTextColor()
    ctx.ok(r1 ~= r2 or g1 ~= g2 or b1 ~= b2, "the colors follow the theme")
end)

ct.test("the copy window follows the Theme tab, and the confirmation its text and colors", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local function find(f, text)
        for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r.GetTextColor and r:GetText() == text then return r end end
        for _, c in ipairs({ f:GetChildren() }) do local r = c:IsVisible() and find(c, text); if r then return r end end
    end
    ctx.ok(ns.Themes().SetLook({ opacity = 0.3, textOpacity = 0.5, scale = 1.2 })); ctx.advance(1)
    ns.Report(); ctx.advance(0.5)
    local title = find(UIParent, "Attune Endgame debug report"); ctx.ok(title, "the copy window")
    local f = title:GetParent(); while f:GetParent() ~= UIParent do f = f:GetParent() end
    ctx.ok(math.abs(f:GetScale() - 1.2) < 0.01, "copy size " .. f:GetScale())
    ctx.ok(math.abs(f:GetRegions():GetAlpha() - 0.3) < 0.01, "copy background " .. f:GetRegions():GetAlpha())
    ctx.ok(math.abs(select(4, title:GetTextColor()) - 0.5) < 0.01, "copy text")
    local r1, g1, b1 = title:GetTextColor()
    ns.Settings.Set("theme", "frostguard"); ctx.advance(2)
    local r2, g2, b2 = title:GetTextColor()
    ctx.ok(r1 ~= r2 or g1 ~= g2 or b1 ~= b2, "copy theme")
    ns.copy.Close(); ns.AskClear(); ctx.advance(0.5)
    -- LibThatThat keeps a question at its own size and solid, so that it can always be read.
    ctx.ok(math.abs(select(4, ns.confirm.total:GetTextColor()) - 0.5) < 0.01, "question text")
    ctx.ok(math.abs(ns.confirm.frame:GetScale() - 1) < 0.01 and math.abs(ns.confirm.frame:GetRegions():GetAlpha() - 1) < 0.01, "question solid")
end)

ct.test("the appearance page has the shared tabs, then the tracker", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local function read(frame, out)
        for _, r in ipairs({ frame:GetRegions() }) do if r.GetText and r:IsVisible() and r:GetText() then out[#out + 1] = r:GetText() end end
        for _, c in ipairs({ frame:GetChildren() }) do if c:IsVisible() then read(c, out) end end
        return out
    end
    local function shows(text) return table.concat(read(ns.window.frame, {}), "\n"):find(text, 1, true) ~= nil end
    ns.OpenSettings("home"); ctx.advance(0.5)
    ctx.ok(shows("Notices") and shows("Show notices on screen"), "the check box is on Home")
    ns.OpenSettings("appearance"); ctx.advance(0.5)
    local tabs = ns.window.tabs
    ctx.eq(#tabs.buttons, 3)
    ctx.ok(shows("Theme") and shows("Notices") and shows("Tracker"), table.concat(read(tabs.frame, {}), ", "))
    ctx.ok(not shows("Lock position"), "the theme is first")
    tabs.buttons[2]:Click(); ctx.advance(0.5)
    ctx.ok(shows("Show sample"), "a sample"); ctx.ok(not shows("Show notices on screen"), "the check box is in one place only")
    tabs.buttons[3]:Click(); ctx.advance(0.5)
    for _, text in ipairs({ "Show sample", "Size", "Background color", "Background opacity", "Text opacity", "Icon opacity", "Lock position", "Move", "Reset position", "Default look" }) do ctx.ok(shows(text), text) end
end)

ct.test("numbered steps say where a person is", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local W, stop = ns.Words, ns.Engine.route.stops[1]
    local walk = { kind = "walk", name = stop.place.name, at = stop.place.at, secs = 60 }
    local one = setmetatable({ legs = { walk } }, { __index = stop })
    ctx.ok(W.Where(stop):find("%(%d+, %d+%)"), W.Where(stop))
    ctx.eq(W.Lines(one)[1], "Go to " .. stop.place.name .. " in " .. W.Where(stop))
    -- Each step names its own person, also when the stop leads to another place.
    ctx.ok(W.Lines(one)[2]:find(stop.place.name .. " in " .. W.Where(stop), 1, true), W.Lines(one)[2])
    ctx.ok(not W.Lines(one, true)[1]:find("%("), "short on the tracker: " .. W.Lines(one, true)[1])
    -- Nobody knows who takes this quest: the giver is not named. A learned hand-in has a spot but no name.
    local spot = stop.place
    local lost = { place = spot, legs = { walk }, steps = { { type = "Turn In", ref = 1001, place = spot, unsure = true } } }
    for _, line in ipairs(W.Lines(lost)) do ctx.ok(not line:find(spot.name, 1, true), line) end
    local learned = { key = "hand:1", at = spot.at, map = spot.map }
    local bare = { place = learned, legs = { { kind = "walk", at = spot.at, secs = 60 } }, steps = { { type = "Turn In", ref = 1001, place = learned } } }
    for _, brief in ipairs({ false, true }) do
        local lines = W.Lines(bare, brief)
        ctx.ok(lines[1]:find("%(%d+, %d+%)") and not lines[1]:find("?", 1, true), lines[1])
    end
    ctx.ok(W.Lines(bare)[2]:find("%(%d+, %d+%)"), W.Lines(bare)[2])
    -- Work with a named place says it, such as a dungeon the addon has no goal for. A creature is not named twice.
    local cave = { key = "do:1", at = spot.at, map = spot.map, name = "The Old Cave", approximate = true }
    local work = { place = cave, approximate = true, legs = {}, steps = { { type = "Work", ref = 1001, place = cave } } }
    ctx.ok(W.Lines(work)[1]:find("The Old Cave in ", 1, true), W.Lines(work)[1])
    local beast = { key = "1:1", at = spot.at, map = spot.map, name = "Old Beast" }
    local kill = { place = beast, legs = {}, steps = { { type = "Kill", ref = 1, place = beast } } }
    -- Two versions of one quest at the same person are one line. Two quests that only share a name stay two.
    local function twice(either) return { place = spot, legs = {}, steps = { { type = "Quest", ref = 1001, place = spot, either = either }, { type = "Quest", ref = 1001, place = spot, either = either } } } end
    ctx.eq(#W.Lines(twice(true)), 1); ctx.eq(#W.Lines(twice(nil)), 2)
    ctx.eq(W.Title(twice(true)), W.Step(twice(true).steps[1])); ctx.ok(W.Title(twice(nil)):find("2", 1, true))
    ctx.ok(not W.Lines(kill)[1]:find("Old Beast in", 1, true) and W.Lines(kill)[1]:find("%(%d+, %d+%)"), W.Lines(kill)[1])
    ns.Engine.zones["Dun Morogh"], ns.Engine.zones.Moonglade = 1426, 1450
    ctx.ok(W.Leg({ kind = "walk", to = "fly", name = "Moonglade", at = ns.TravelData.nodes[49], secs = 60 }):find("%(%d+, %d+%)"), "Moonglade")
    local id, zone
    for i, n in pairs(ns.TravelData.nodes) do
        zone = n[5]:match(", (.+)$")
        if zone and ns.Engine.zones[zone] then id = i; break end
    end
    local n = ns.TravelData.nodes[id]
    local text = W.Leg({ kind = "walk", to = "fly", name = n[5], at = n, secs = 60 })
    ctx.ok(text:find("%(%d+, %d+%)"), text)
end)

ct.test("the tracker does not flip between the walk and the task", { failOnError = true }, function(ctx)
    local W, stop = stage(ctx).Words, ctx.ns.Engine.route.stops[1]
    local walk = { kind = "walk", name = stop.place.name, at = stop.place.at, secs = 30 }
    local one = setmetatable({ legs = { walk }, number = 1 }, { __index = stop })
    local function now(secs) walk.secs = secs; return W.Lines(one, true)[1] end
    local far = now(30)
    local near = now(3)
    ctx.ok(far ~= near, near)
    ctx.eq(now(6), near); ctx.eq(now(12), near)
    ctx.eq(now(30), far); ctx.eq(now(6), far)
end)

ct.test("the tracker keeps the stop, its steps and what comes next apart", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, U = ns.Engine, ns.UI
    local h = U.hud
    local function top(s) return (select(5, s:GetPoint(1))) end
    local function left(s) return (select(4, s:GetPoint(1))) end
    local stop = E.route.stops[1]
    local function leg(kind, name, to) return { kind = kind, name = name, secs = 60, to = to, at = { 0, -4821, -1155 } } end
    E.trip = { key = stop.key, now = 3, since = 0, steps = stop.steps, legs = { leg("walk", "Here", "fly"), leg("fly", "There"), leg("walk", stop.place.name) } }
    U.Refresh()
    ctx.ok(h.was:GetText():find("2 steps done", 1, true) and not h.was:GetText():find("\n", 1, true), "finished steps are one line: " .. h.was:GetText())
    local function dots() local o = {}; for _, d in ipairs(h.dots) do if d:IsShown() then o[#o + 1] = d.means end end; return table.concat(o, " ") end
    ctx.eq(dots(), "done now stop"); ctx.ok(h.links[2]:IsShown() and not h.links[3]:IsShown(), "a line from dot to dot")
    ctx.ok(top(h.state) > top(h.divider) and top(h.divider) > top(h.was), "the goal stands apart")
    ctx.ok(top(h.was) > top(h.now) and top(h.now) > top(h.title) and top(h.title) > top(h.where), "the way leads down to the stop")
    ctx.eq(left(h.now), left(h.title)); ctx.eq(left(h.now), left(h.was)); ctx.eq(left(h.where), left(h.title))
    -- At the start: the next step, and how many more there are.
    E.trip.now = 1; table.insert(E.trip.legs, 2, leg("walk", "Between")); U.Refresh()
    ctx.eq(dots(), "now later later stop"); ctx.eq(h.rest:GetText(), "2 more steps"); ctx.ok(h.next:IsShown() and not h.was:IsShown(), "nothing done yet")
    -- No line has a number in front, and no step has a picture.
    for _, s in ipairs({ h.now, h.next, h.title }) do ctx.ok(not s:GetText():find("^%d+%.") and not s:GetText():find("|T", 1, true), s:GetText()) end
    -- There: its tasks take the place of the way.
    E.trip.now, E.trip.there = 4, true; U.Refresh()
    ctx.ok(not h.title:IsShown() and h.now:IsShown() and h.was:IsShown(), "the task itself is the current step: " .. dots())
    ctx.ok(h.where:IsShown() and not h.where:GetText():find("away", 1, true), h.where:GetText())
    -- What an auction house stop is for comes second, and the place is not said twice.
    local text, quest = ns.Words.Title({ place = { name = "Auction house", market = true }, steps = { { id = "g", type = "Item", goods = "buy", ref = 5001, count = 4, quest = 1001, needs = {} } } }, true)
    ctx.eq(text, "Buy or gather Item 5001 (0 of 4)"); ctx.eq(quest, "Quest 1001")
    -- All done, and no new plan yet: the stop does not come back as a place to go to.
    E.trip.steps = {}; U.Refresh()
    ctx.eq(dots(), "done"); ctx.ok(not h.title:IsShown() and not h.where:GetText():find("away", 1, true), "nothing left here"); E.trip.steps = stop.steps
    -- In a dungeon that is not the goal at the top, its name is still there.
    local run; for _, s in ipairs(E.route.stops) do if s.place.instance and s.place.instance.key == "brd" then run = s end end
    local stops, trip = E.route.stops, E.trip
    U.Choose("ony"); ctx.advance(3)
    E.route.stops, E.trip = { run }, { key = run.key, now = 1, since = 0, there = true, steps = run.steps, legs = { leg("walk", "Blackrock Mountain") } }
    U.Refresh()
    ctx.ok(h.where:IsShown() and h.where:GetText():find("Blackrock Depths", 1, true), tostring(h.where:GetText()))
    E.route.stops, E.trip = stops, trip; U.Choose(nil); ctx.advance(3)
    E.trip = { key = E.route.stops[1].key, now = 1, since = 0, steps = E.route.stops[1].steps, legs = { leg("walk", "Here") } }; U.Refresh()
    -- The line has the color of the LibThatThat theme.
    local edge = ns.Dress({}).style.edge
    local color, set = nil, h.divider.SetColorTexture
    h.divider.SetColorTexture = function(self, r, g, b, a) color = r; return set(self, r, g, b, a) end
    U.Look(); ctx.eq(color, edge and edge[1] or 0.35)
    -- A message has nothing to keep apart.
    E.failed = "x"; E.route = nil; U.Refresh()
    ctx.ok(h.title:IsShown() and dots() == "" and not h.divider:IsShown() and not h.band:IsShown(), "one sentence")
end)
ct.test("nothing is planned from the air, and the tracker shows which step is done and which is next", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, U, A = ns.Engine, ns.UI, ns.Adapter
    local air = false
    A.onTaxi = function() return air end
    A.busy = function() return air end
    -- A trip with a flight in it, to a stop far away.
    local stop = E.route.stops[1]
    local function leg(kind, name, secs, to) return { kind = kind, name = name, secs = secs, to = to, at = { 0, -4821, -1155 } } end
    E.trip = { key = stop.key, now = 1, since = 0, steps = stop.steps, legs = { leg("walk", "Here, Somewhere", 60, "fly"), leg("fly", "There, Elsewhere", 90), leg("walk", stop.place.name, 40) } }
    U.Refresh()
    ctx.ok(U.hud.now:GetText():find("Go to the flight master at Here", 1, true), U.hud.now:GetText())
    ctx.ok(not U.hud.was:IsShown() and U.hud.band:IsShown() and U.hud.next:GetText():find("Fly to There", 1, true), "current and next")
    air = true
    local plans, planned = 0, E.planned
    E.OnChange(function() plans = plans + 1 end)
    world.at = { 0, -2000, -1800 }
    E.events.ZONE_CHANGED_NEW_AREA(); ctx.advance(20)
    ctx.eq(E.planned, planned)
    ctx.ok(U.hud.now:GetText():find("Fly to There", 1, true), "the flight is the current step: " .. U.hud.now:GetText())
    ctx.ok(U.hud.was:GetText():find("1 step done", 1, true), "the walk is ticked")
    -- Goals off and on again in flight: the flight stays the way there.
    local goals = E.Enabled
    E.Enabled = function() return false end; E.Refresh("goals"); ctx.advance(3)
    ctx.ok(not E.failed and not E.trip, "no stop, no trip")
    E.Enabled = goals; E.Refresh("goals"); ctx.advance(3)
    ctx.ok(not E.failed and E.trip and E.trip.legs[1].kind == "fly", tostring(E.failed))
    air = false; ctx.advance(12)
    ctx.ok(E.planned ~= planned, "planned again after landing")
end)

-- A trip that flies from Ironforge to Morgan's Vigil, and a flight map with that point, Stormwind and one nobody knows.
local function airport(ctx)
    local ns, world = stage(ctx)
    local E, A, nodes = ns.Engine, ns.Adapter, ns.TravelData.nodes
    world.air = false
    A.onTaxi = function() return world.air end
    A.busy = A.onTaxi
    A.flightSpeed = function() return 1 end
    GetTaxiMapID = function() return 1 end
    C_TaxiMap = { GetAllTaxiNodes = function() return { { nodeID = 6, slotIndex = 1, state = 0 }, { nodeID = 71, slotIndex = 2, state = 1 }, { nodeID = 2, slotIndex = 3, state = 1 }, { nodeID = 99999, slotIndex = 4, state = 1 } } end }
    TakeTaxiNode = function() end
    ctx.fire("TAXIMAP_OPENED", 0); ctx.advance(8)
    local stop = E.route.stops[1]
    E.trip = { key = stop.key, now = 1, since = 0, steps = stop.steps, legs = { { kind = "walk", name = nodes[6][5], secs = 60, to = "fly", at = nodes[6] },
        { kind = "fly", name = nodes[71][5], secs = 90, at = nodes[71] }, { kind = "walk", name = stop.place.name, secs = 40, at = stop.place.at } } }
    local function fly(slot) TakeTaxiNode(slot); world.air = true; ctx.fire("PLAYER_CONTROL_LOST"); ctx.advance(2) end
    local function land(node) world.at = { nodes[node][1], nodes[node][2], nodes[node][3] }; world.air = false; ctx.fire("PLAYER_CONTROL_GAINED"); ctx.advance(1) end
    return ns, world, fly, land
end

ct.test("the right flight is ticked at takeoff", { failOnError = true }, function(ctx)
    local ns, _, fly, land = airport(ctx)
    local E, U, planned = ns.Engine, ns.UI, ns.Engine.planned
    fly(2)
    ctx.eq(E.trip.now, 3); ctx.eq(E.planned, planned, "nothing new to plan")
    ctx.ok(U.hud.was:GetText():find("2 steps done", 1, true), "ticked: " .. tostring(U.hud.was:GetText()))
    ctx.eq(U.hud.now:GetText(), (select(1, ns.Words.Lines(E.route.stops[1], true)))[3])
    ctx.advance(30); ctx.eq(E.trip.now, 3, "it stays so in the air")
    land(71)
    ctx.ok(E.planned ~= planned, "planned within a second of landing")
    ctx.eq(E.flying, nil); ctx.eq(ns.db.char.flight, nil)
end)

ct.test("the planned flight stays ticked after a reload in the air", { failOnError = true }, function(ctx)
    local ns, _, fly = airport(ctx)
    local E = ns.Engine
    fly(2); E.flying, E.trip = nil, nil
    ctx.advance(12)
    ctx.eq(E.trip.legs[1].name, ns.TravelData.nodes[71][5]); ctx.eq(E.trip.now, 2)
end)

ct.test("another flight than the planned one leads on from where it lands", { failOnError = true }, function(ctx)
    local ns, _, fly, land = airport(ctx)
    local E, U, n = ns.Engine, ns.UI, ns.TravelData.nodes[2]
    fly(3); ctx.advance(3)
    ctx.eq(E.planned[2], n[2], "planned from Stormwind while in the air")
    ctx.eq(E.trip.now, 1); ctx.ok(E.trip.legs[1].name ~= n[5], "the wrong flight is no step")
    ctx.ok(not U.hud.was:IsShown(), "nothing is ticked: " .. tostring(U.hud.was:GetText()))
    E.Budget(60); ctx.eq(E.timed[2], n[2], "a time limit in the air counts from there too"); E.Budget(nil)
    local first = E.route.stops[1].key
    land(2); ctx.advance(3)
    ctx.eq(E.route.stops[1].key, first, "landing does not change the directions")
end)

ct.test("on another flight the tracker says where it goes, and what follows after landing", { failOnError = true }, function(ctx)
    local ns, _, fly, land = airport(ctx)
    local E, U, n = ns.Engine, ns.UI, ns.TravelData.nodes[2]
    local plan = E.Refresh
    E.Refresh = function() end
    fly(3)
    ctx.eq(U.hud.now:GetText(), "Flying to " .. n[5], "at once, before the new plan")
    E.Refresh = plan; E.Refresh("flight"); ctx.advance(3)
    local lines, _, at, walk = ns.Words.Lines(E.route.stops[1], true)
    ctx.eq(U.hud.now:GetText(), "Flying to " .. n[5])
    ctx.eq(U.hud.next:GetText(), lines[at]); ctx.ok(U.hud.next:IsShown(), "the way on from there")
    local left = walk - at
    ctx.eq(U.hud.rest:IsShown() and U.hud.rest:GetText() or nil, left == 1 and "1 more step" or left > 1 and left .. " more steps" or nil)
    -- A plan from before the takeoff that ends in the air is not shown.
    local from = E.planned
    E.planned = { 0, -4821, -1155 }; U.Refresh()
    ctx.eq(U.hud.now:GetText(), "Flying to " .. n[5]); ctx.ok(not U.hud.next:IsShown() and not U.hud.rest:IsShown(), "no steps of the old way")
    E.planned = from; land(2); ctx.advance(3)
    ctx.ok(not U.hud.now:GetText():find("Flying to", 1, true), "over after landing: " .. U.hud.now:GetText())
    ctx.ok(E.trip.now == 1, "nothing is ticked")
end)

ct.test("a plan from before the takeoff does not give the way on", { failOnError = true }, function(ctx)
    local ns, _, fly = airport(ctx)
    local E, n = ns.Engine, ns.TravelData.nodes[2]
    -- This plan pauses until the player is in the air.
    local build, held = ns.Route.Build, true
    ns.Route.Build = function(o) while held do o.pause(); coroutine.yield() end return build(o) end
    E.Refresh("goals"); ctx.advance(0.5)
    ctx.ok(E.running, "under way")
    fly(3); held = false; ctx.advance(4)
    ns.Route.Build = build
    ctx.eq(E.planned[2], n[2])
    local legs, way = E.trip.legs, E.route.stops[1].legs
    ctx.eq(#legs, #way); ctx.eq(E.flying.name, n[5])
    for i, leg in ipairs(way) do ctx.eq(legs[i].name, leg.name); ctx.eq(math.floor(legs[i].secs), math.floor(leg.secs)) end
end)

ct.test("a flight is followed after a reload, and an unknown or missed one says nothing", { failOnError = true }, function(ctx)
    local ns, world, fly, land = airport(ctx)
    local E, n = ns.Engine, ns.TravelData.nodes[2]
    -- A reload in the air: only what is saved is left.
    fly(3); E.flying, E.trip = nil, nil
    ctx.advance(12)
    ctx.eq(E.flying and E.flying.name, n[5]); ctx.eq(E.trip.now, 1)
    land(2); ctx.advance(3)
    -- A place the addon does not know: nothing is ticked, and the route goes on after landing.
    local planned = E.planned
    fly(4); ctx.eq(E.flying, nil); ctx.eq(E.planned, planned)
    land(6); ctx.ok(E.planned ~= planned, "planned after landing")
    -- Chosen, but not enough money.
    TakeTaxiNode(2); ctx.advance(25); ctx.eq(ns.db.char.flight, nil)
    -- Not taken, and later a quest flies the player away: nobody knows where to.
    TakeTaxiNode(3); local t = time; time = function() return t() + 60 end
    world.air = true; ctx.fire("PLAYER_CONTROL_LOST"); ctx.advance(2)
    ctx.eq(E.flying, nil); ctx.eq(ns.db.char.flight, nil)
    time = t; land(6)
    -- A stun is no flight.
    planned = E.planned; ctx.fire("PLAYER_CONTROL_LOST"); ctx.fire("PLAYER_CONTROL_GAINED"); ctx.advance(2)
    ctx.eq(E.planned, planned)
end)

ct.test("a step is ticked by the deed itself, not by the next plan", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local E, U, A = ns.Engine, ns.UI, ns.Adapter
    A.flightPoints = function() end
    local stop = E.route.stops[1]
    -- A little away from the person, who stands elsewhere than the data says.
    world.at = { 0, -4821 + 120, -1155 }
    E.Retime(world.at); U.Refresh()
    ctx.ok(U.hud.now:GetText():find("Go to", 1, true), U.hud.now:GetText())
    A.talkingTo = function() return "Someone else" end
    ctx.fire("GOSSIP_SHOW")
    ctx.ok(U.hud.now:GetText():find("Go to", 1, true), "another person proves nothing")
    A.talkingTo = function() return ns.Words.Name(stop) end
    ctx.fire("QUEST_DETAIL")
    ctx.ok(U.hud.now:GetText():find("Accept Quest 1001", 1, true), "talking is arriving: " .. U.hud.now:GetText())
    ctx.advance(6)
    ctx.ok(U.hud.now:GetText():find("Accept Quest 1001", 1, true), "it stays: " .. U.hud.now:GetText())
    -- The quest is taken: ticked before the new plan is made.
    local first
    for _, id in ipairs(stop.ids) do first = first or id end
    local refresh = E.Refresh
    E.Refresh = function() end
    A.onQuest = function(id) return id == 1001 end
    E.events.QUEST_ACCEPTED(); ctx.advance(0.3)
    ctx.ok(E.done[first], "ticked at once")
    -- Everything here done, and no new plan yet: all ticked, none is the current one.
    local all = {}
    for k, v in pairs(E.done) do all[k] = v end
    for _, id in ipairs(stop.ids) do all[id] = true end
    E.done = all
    local lines, _, at = ns.Words.Lines(stop, true)
    ctx.eq(at, #lines + 1)
    U.Refresh(); ctx.ok(not U.hud.now:IsShown(), "no line is marked as current")
    E.Refresh = refresh
    -- An open flight map ends the walk to the flight master.
    local function leg(kind, name, secs, to, at) return { kind = kind, name = name, secs = secs, to = to, at = at or world.at } end
    stop = E.route.stops[1]
    E.trip = { key = stop.key, now = 1, since = 0, steps = stop.steps, legs = { leg("walk", "Here, Somewhere", 20, "fly", { 0, -4500, -1155 }), leg("fly", "There, Elsewhere", 90), leg("walk", "Smith", 40) } }
    U.Refresh()
    ctx.ok(U.hud.now:GetText():find("Go to the flight master at Here", 1, true), U.hud.now:GetText())
    ctx.fire("TAXIMAP_OPENED", 0)
    ctx.ok(U.hud.now:GetText():find("Fly to There", 1, true), "it says where to fly: " .. U.hud.now:GetText())
    -- Walked off without flying: looked at within seconds, but never in a fight.
    local timed, retime, fight = 0, E.Retime, true
    E.Retime = function() timed = timed + 1 end
    A.inCombat = function() return fight end
    E.trip.met = nil
    ctx.fire("TAXIMAP_OPENED", 0); ctx.ok(E.trip.met, "also when the trip began beside the flight master")
    E.last = { 0, world.at[2] + 9000, -1155 }
    world.at = { 0, world.at[2] + 80, -1155 }
    ctx.fire("ZONE_CHANGED"); ctx.eq(timed, 0, "a fight comes first")
    fight = false
    ctx.fire("ZONE_CHANGED"); ctx.eq(timed, 0, "a teleport is left to the next look, which plans again")
    E.last = world.at
    ctx.fire("ZONE_CHANGED"); ctx.eq(timed, 1, "the walk is looked at again")
    E.Retime = retime
end)

ct.test("a tick made while a plan is looking is kept", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local E, A = ns.Engine, ns.Adapter
    local id = E.route.stops[1].ids[1]
    local finished, taken = ns.Chains.Finished, false
    A.onQuest = function(quest) return taken and quest == 1001 end
    ns.Chains.Finished = function(...)
        local done = finished(...) -- it looked before the player took the quest
        if not taken then taken = true; E.Check() end
        return done
    end
    local publish = ns.Route.Build
    local kept
    ns.Route.Build = function(o) if kept == nil then kept = o.done[id] == true end; return publish(o) end
    E.Refresh("test"); ctx.advance(3)
    ns.Chains.Finished, ns.Route.Build = finished, publish
    ctx.ok(kept, "the plan knows it too")
end)

ct.test("riding up to a place counts as arriving within seconds", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local U = ns.UI
    local spot = ns.Engine.route.stops[1].place.at
    world.at = { spot[1], spot[2] + 100, spot[3] }
    ns.Engine.Retime(world.at); U.Refresh()
    ctx.ok(U.hud.now:GetText():find("Go to", 1, true), U.hud.now:GetText())
    world.at = { spot[1], spot[2] + 10, spot[3] }
    ctx.fire("ZONE_CHANGED")
    ctx.ok(U.hud.now:GetText():find("Accept Quest 1001", 1, true), U.hud.now:GetText())
end)

ct.test("a menu closes on its button and on a click outside", { failOnError = true }, function(ctx)
    local U = stage(ctx).UI
    U.Open("route")
    local over
    local function watch(m, c)
        m.frame.IsMouseOver = function() return over == "menu" end
        c.frame.IsMouseOver = function() return over == "button" end
    end
    local function press(where) over = where; ctx.fire("GLOBAL_MOUSE_DOWN", "LeftButton") end
    U.filter.buttons[1]:Click()
    watch(U.menu, U.filter); watch(U.time.menu, U.time); watch(U.menu, U.snooze)
    U.menu.Close()
    for name, c in pairs({ filter = U.filter, time = U.time, snooze = U.snooze }) do
        local m = c == U.time and c.menu or U.menu
        press("button"); c.buttons[1]:Click()
        ctx.ok(m.frame:IsShown(), name .. " opens")
        press("menu"); ctx.ok(m.frame:IsShown(), name .. " stays for a click inside")
        press("button"); c.buttons[1]:Click()
        ctx.ok(not m.frame:IsShown(), name .. " closes on its button")
        c.buttons[1]:Click(); press("elsewhere")
        ctx.ok(not m.frame:IsShown(), name .. " closes on a click outside")
    end
    -- Another button moves the shared menu instead of closing it.
    U.filter.buttons[1]:Click(); over = "button"; U.snooze.buttons[1]:Click()
    ctx.ok(U.menu.frame:IsShown() and #U.menu.buttons >= 4, "snooze")
end)

ct.test("a loading cover shows until the first route is ready", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E = ns.UI, ns.Engine
    local route = E.route
    U.Open("route")
    ctx.ok(not U.Waiting(), "a route is no reason to wait")
    E.route, U.began = nil, GetTime()
    U.Refresh()
    ctx.ok(U.covers.tracker.frame:IsShown() and U.covers.route.frame:IsShown(), "both are covered")
    U.Open("goals")
    ctx.ok(not U.covers.route.frame:IsShown(), "goals need no route")
    U.Open("route")
    E.route = route; U.Refresh()
    ctx.ok(not U.covers.tracker.frame:IsShown() and not U.covers.route.frame:IsShown(), "uncovered with the route")
    -- A plan that never comes does not lock the window.
    E.route, U.began = nil, GetTime() - U.PATIENCE - 1
    U.Refresh()
    ctx.ok(not U.covers.route.frame:IsShown(), "the text takes over")
    E.route = route
    -- Nothing is drawn before the game has settled.
    U.ready = nil; U.hud:Hide(); U.Refresh()
    ctx.ok(not U.hud:IsShown(), "no tracker before the game is ready")
end)

ct.test("a window never grows larger than the screen", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U = ns.UI
    U.Open("route"); ctx.advance(0.1)
    local f = U.window.frame
    local function fits(what)
        local w, h = f:GetSize()
        ctx.ok(w * f:GetScale() <= UIParent:GetWidth() and h * f:GetScale() <= UIParent:GetHeight(), ("%s: %d x %d at %.2f"):format(what, w, h, f:GetScale()))
    end
    local _, _, wide, high = f:GetResizeBounds()
    ctx.ok(wide > 0 and wide <= UIParent:GetWidth() and high > 0 and high <= UIParent:GetHeight(), "dragging the corner stops at the screen")
    f:SetSize(600, 700); ns.Themes().SetLook({ scale = 2 }); ctx.advance(0.5); fits("doubled")
    ns.Themes().SetLook({ scale = false }); ctx.advance(0.5)
    ctx.ok(math.abs(f:GetWidth() - 600) < 1 and math.abs(f:GetHeight() - 700) < 1, "the player's own size comes back: " .. f:GetWidth() .. " x " .. f:GetHeight())
    -- A size saved before there was a limit.
    f:SetSize(5000, 4000); U.window.Close(); U.Open("route"); ctx.advance(0.1); fits("opened again")
    ns.Themes().SetLook({ scale = 2 }); ctx.advance(0.5); fits("at double size")
    ns.Themes().SetLook({ scale = false }); ctx.advance(0.5); fits("back again")
end)

ct.test("a window at 250% fits the screen, and has its old size again at 100%", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local function near(got, want, what) ctx.ok(math.abs(got - want) < 1, what .. ": " .. got .. ", not " .. want) end
    local function size(scale) ctx.ok(ns.Themes().SetLook({ scale = scale }, false)); ctx.advance(1) end
    local open = { route = function() ns.UI.Open("route") end, settings = function() ns.OpenSettings("home") end }
    local function frame(id) return (id == "route" and ns.UI.window or ns.window).frame end
    -- Both windows go through every step side by side, so that they share each reload: it is the slowest step here (#150).
    local want = { route = {}, settings = {} }
    local function each(todo) for _, id in ipairs({ "route", "settings" }) do todo(id, frame(id), want[id]) end end
    local function again() each(function(id, f) f:Hide(); open[id]() end); ctx.advance(0.5) end
    open.route(); open.settings(); ctx.advance(0.5)
    each(function(_, f, w) w.wide, w.high = f:GetWidth(), f:GetHeight() end)
    for _, own in ipairs({ false, true }) do
        local by = own and " with the player's size" or ""
        if own then each(function(_, f, w) w.wide, w.high = w.wide + 20, w.high - 20; f:SetSize(w.wide, w.high) end); again() end
        local function fits(when)
            each(function(id, f)
                ctx.ok(f:GetWidth() * f:GetScale() <= UIParent:GetWidth() + 1 and f:GetHeight() * f:GetScale() <= UIParent:GetHeight() + 1, id .. by .. " fits " .. when .. " at " .. f:GetScale())
                ctx.ok(f:GetScale() > 1, id .. by .. " is larger " .. when)
            end)
        end
        local function back(when, scale)
            each(function(id, f, w)
                near(f:GetWidth(), w.wide, id .. by .. " width " .. when); near(f:GetHeight(), w.high, id .. by .. " height " .. when)
                ctx.ok(math.abs(f:GetScale() - scale) < 0.01, id .. by .. " scale " .. when .. ": " .. f:GetScale())
            end)
        end
        size(2.5); fits("while open")
        again(); fits("opened again")
        ctx.reload(); ctx.advance(4); ns = ctx.ns; open.route(); open.settings(); ctx.advance(0.5); fits("after a reload")
        size(1); back("at 100%", 1)
        if own then -- pulled by the corner while large
            size(2.5)
            each(function(_, f, w) f:StartSizing("BOTTOMRIGHT"); f:SetSize(f:GetWidth() - 10, f:GetHeight()); f:StopMovingOrSizing(); w.wide, w.high = f:GetWidth(), f:GetHeight() end)
            again(); size(1); back("after a pull", 1)
        end
        size(0.25); back("at 25%", 0.25); size(1)
    end
end)

ct.test("windows come back where they were after a reload", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("route"); ns.OpenSettings("home")
    for i, w in ipairs({ ns.UI.window.frame, ns.window.frame }) do
        w:ClearAllPoints(); w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40 * i, -30 * i); w:SetSize(700 + 10 * i, 500 + 10 * i)
    end
    ctx.reload(); ctx.advance(3)
    ns = ctx.ns
    ns.UI.Open("route"); ns.OpenSettings("home"); ctx.advance(0.2)
    for i, w in ipairs({ ns.UI.window.frame, ns.window.frame }) do
        ctx.ok(math.abs(w:GetLeft() - 40 * i) < 1, i .. " left " .. w:GetLeft())
        ctx.ok(math.abs(UIParent:GetTop() - w:GetTop() - 30 * i) < 1, i .. " top " .. w:GetTop())
        ctx.ok(math.abs(w:GetWidth() - 700 - 10 * i) < 1, i .. " width")
    end
    -- Closed and opened again, and with another size.
    ns.UI.window.frame:ClearAllPoints(); ns.UI.window.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 90, -90)
    ns.UI.window.Close(); ns.UI.Open("route")
    ctx.ok(math.abs(ns.UI.window.frame:GetLeft() - 90) < 1, "after close " .. ns.UI.window.frame:GetLeft())
    local f = ns.UI.window.frame
    local x, y = f:GetCenter()
    ns.Themes().SetLook({ scale = 0.8 }); ctx.advance(1)
    local nx, ny = f:GetCenter()
    ctx.ok(math.abs(nx * 0.8 - x) < 1 and math.abs(ny * 0.8 - y) < 1, "the middle stays when the size changes")
end)

ct.test("a full quest log is announced in both windows", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.Adapter.questLog = function() return { have = 20, max = 20 } end
    ns.Engine.Refresh("test"); ctx.advance(3); ns.UI.Open("route")
    ctx.ok(ns.UI.hud.note:GetText():find("Your quest log is full. Drop or hand in", 1, true), ns.UI.hud.note:GetText())
    ctx.ok(ns.UI.room.frame:IsShown() and ns.UI.room.message:GetText():find("Quest log full: 20 of 20", 1, true), ns.UI.room.message:GetText())
end)

ct.test("the quests in the log that the route does not need are named", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, E, U = ns.Adapter, ns.Engine, ns.UI
    -- As the game lists them: a heading, a quest of the route, two others and one of a goal that is off.
    local log = { { "Ironforge", true }, { "On the route", false, 1001 }, { "Wolves", false, 7001 }, { "Letters", false, 7002 }, { "Winter", false, 1003 } }
    local function title(i) local q = log[i]; if q then return q[1], 60, nil, q[2], false, nil, 1, q[3] or 0 end end
    GetNumQuestLogEntries = function() return #log, #log - 1 end
    GetQuestLogTitle = title
    if C_QuestLog then
        C_QuestLog.GetNumQuestLogEntries = GetNumQuestLogEntries
        if C_QuestLog.GetInfo then C_QuestLog.GetInfo = function(i) local q = log[i]; return q and { title = q[1], isHeader = q[2], questID = q[3] or 0, isHidden = false } end end
    end
    A.questReady = function(id) return id == 7002 end
    A.questLog = function() return { have = 40, max = 40 } end
    E.SetEnabled("lbrs", false)
    E.Refresh("test"); ctx.advance(3); U.Open("route"); ctx.advance(0.2)
    local held = {}
    for i, q in ipairs(ns.Words.Spare()) do held[i] = q.name .. ": " .. q.why end
    ctx.eq(table.concat(held, " | "), "Letters: Ready to hand in | Wolves: Not on your route | Winter: For Lower Blackrock Spire, which is turned off")
    ctx.eq(U.room.button.title:GetText(), "Show 3 quests not on your route")
    ctx.ok(not shown(U.lists.route.items):find("Wolves", 1, true), "closed at first")
    U.room.button:Click(); ctx.advance(0.2)
    local text = shown(U.lists.route.items)
    ctx.ok(text:find("Letters.*Wolves.*Winter.*never drops a quest.*1%. ") and not text:find("On the route", 1, true), text)
    ctx.eq(U.room.button.title:GetText(), "Hide quests")
    A.questLog = function() return { have = 3, max = 40 } end
    E.Refresh("test"); ctx.advance(3)
    ctx.ok(not U.room.frame:IsShown() and not shown(U.lists.route.items):find("Wolves", 1, true), "gone when there is room")
end)

-- A prepared order made of the steps of the invented chains, so the next dungeons are compared.
local function prepare(ctx, ns)
    -- A second dungeon to choose from.
    local data = ns.Adapter.attune()
    local spire; for _, e in ipairs(ns.Instances) do if e.key == "scholo" then spire = e end end
    table.insert(data.attunes, { ID = spire.attune.Alliance, NAME = "Second", FACTION = "Alliance" })
    for _, r in ipairs({ { "10", "Pick Up", spire.name, "3001", "0" }, { "20", "End", "", "0", "10" } }) do
        table.insert(data.steps, { ID_ATTUNE = spire.attune.Alliance, ID = r[1], TYPE = r[2], STEP = "", LOCATION = r[3], ID_WOWHEAD = r[4], FOLLOWS = r[5], STAGE = r[1] })
    end
    ns.Engine.stale = true
    ns.Engine.Refresh("settings"); ctx.advance(5)
    local LETTER, list, told = { ["Pick Up"] = "P", ["Turn In"] = "T", Quest = "Q", Work = "W", Kill = "K", Item = "I", Interact = "A", Click = "C" }, {}, {}
    for _, stop in ipairs(ns.Engine.route.stops) do for _, s in ipairs(stop.steps) do
        if LETTER[s.type] and s.ref and not told[s.same] then told[s.same] = true; list[#list + 1] = LETTER[s.type] .. s.ref end
    end end
    ns.Orders.Alliance = setmetatable({}, { __index = function() return table.concat(list, " ") end })
    ns.Adapter.questLog = function() return { have = 3, max = 40 } end
    ns.Engine.Refresh("settings"); ctx.advance(20)
end
ct.test("the Route tab names the next dungeon, and another can be chosen", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, A = ns.UI, ns.Engine, ns.Adapter
    ctx.ok(not U.Next(), "nothing to compare without a prepared order")
    prepare(ctx, ns)
    ctx.ok(E.next and E.next.best and E.next.now == E.next.best, "compared: " .. tostring(E.failed))
    U.Open("route"); ctx.advance(0.2)
    ctx.ok(U.next.frame:IsShown() and U.next.message:GetText():find("Best next dungeon", 1, true) and U.next.message:GetText():find(E.next.best.name, 1, true), U.next.message:GetText())
    ctx.ok(not U.next.message:GetText():find("%d min") and not U.next.message:GetText():find("%d h"), "no times")
    local seen_ = {} for _, s in ipairs(E.route.stops) do seen_[#seen_ + 1] = s.key .. (s.place.instance and "*" or "") end
    ctx.ok(#E.next.list > 1, #E.next.list .. " to choose from, refused " .. #E.next.no .. ", route " .. table.concat(seen_, " "))
    local have = E.route.log
    E.route.log = { have = 40, max = 40 }; U.window.Refresh()
    ctx.ok(U.next.message:GetText():find("Comparing again", 1, true), "no reasons from before: " .. U.next.message:GetText())
    E.route.log = have; U.window.Refresh()
    U.next.button:Click(); ctx.advance(0.2)
    local text = shown(U.lists.route.items)
    ctx.ok(text:find("Other choices.*Dungeon visits left.*Your route"), text)
    local other; for _, v in ipairs(E.next.list) do if v ~= E.next.best then other = v break end end
    U.Pick("next:" .. other.key); ctx.advance(20)
    ctx.eq(ns.db.char.next, other.key); ctx.eq(E.next.now.key, other.key)
    local first; for _, s in ipairs(E.route.stops) do first = first or s.place.instance and s.key end
    ctx.eq(first, other.key, "the route follows")
    ctx.ok(U.next.message:GetText():find("Your next dungeon", 1, true), U.next.message:GetText()); ctx.eq(U.next.button.title:GetText(), "Use the best")
    -- Inside, the choice stands still. A way back to the body does not end the run, leaving does.
    local map; for _, e in ipairs(ns.Instances) do if "in:" .. e.key == other.key then map = e.map end end
    local instance, dead = A.instance, A.dead
    A.instance = function() return map end
    E.Refresh("zone"); ctx.advance(8); ctx.eq(ns.db.char.next, other.key)
    A.instance = instance; A.dead = function() return true end; ctx.advance(8); ctx.eq(ns.db.char.next, other.key, "a ghost comes back")
    A.dead = dead; ctx.advance(8); ctx.eq(ns.db.char.next, nil, "the run is over")
    ctx.advance(20); ctx.ok(E.next and E.next.now, "compared again")
    ns.db.char.next = other.key; E.Lead(other.key); ctx.advance(3); U.window.Refresh(); U.next.button:Click(); ctx.advance(3)
    ctx.eq(ns.db.char.next, nil); ctx.ok(E.next.now == E.next.best, "back to the best")
    ns.db.char.pin = "ony"; U.window.Refresh(); ctx.ok(not U.next.frame:IsShown(), "a goal put first decides alone")
end)

ct.test("the box says where to hand in first, and what waits", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E, W, A = ns.UI, ns.Engine, ns.Words, ns.Adapter
    A.onQuest = function(id) return id < 2000 end
    A.questReady = function(id) return id ~= 1003 end
    local function stop(name, dungeon, ...)
        local s = { key = name, place = { key = name, name = name, instance = dungeon and { map = 1, name = name } or nil }, steps = {} }
        for i, ref in ipairs({ ... }) do s.steps[i] = { type = "Turn In", ref = ref, same = "T" .. ref, id = "t" .. ref } end
        return s
    end
    local function at(...) return W.HandIns({ stops = { ... } }) end
    local places, later, after = at(stop("Anna", false, 1001, 1002), stop("Bert", false, 1003), stop("Depths", true, 1004), stop("Cleo", false, 1005), stop("Spire", true), stop("Dora", false, 2001))
    ctx.eq(table.concat(places, ","), "Anna", "not ready and not in the log: left out"); ctx.eq(later, 1); ctx.eq(after, "Depths")
    places, later, after = at(stop("Depths", true), stop("Cleo", false, 1005), stop("Spire", true), stop("Dora", false, 1006))
    ctx.eq(#places, 0); ctx.eq(later, 2); ctx.eq(after, nil, "spread over several dungeons")
    places, later, after = at(stop("Depths", true, 1004), stop("Spire", true, 1005)); ctx.eq(later, 1, "handed in inside a later dungeon")
    ctx.eq(select(3, W.HandIns({ more = true, stops = { stop("Depths", true), stop("Cleo", false, 1005) } })), nil, "the route goes on")
    ctx.eq(W.First({}), nil); ctx.eq(W.Later(0), nil)
    ctx.eq(W.Later(3, nil, true), "Later on your route: 3 or more hand-ins.")
    ctx.eq(W.First({ "A", "B", "C", "D", "E", "F" }), "A, B, C, D and 2 more")
    ctx.eq(W.Later(5, "Depths"), "Later on your route: 5 hand-ins, after Depths."); ctx.eq(W.Later(1), "Later on your route: 1 hand-in.")
    -- In the window, also while the next dungeons are still compared.
    prepare(ctx, ns)
    U.Open("route"); ctx.advance(0.2)
    local real = W.HandIns
    W.HandIns = function() return { "Anna", "Bert" }, 5, "Depths", "in:other" end
    U.window.Refresh()
    ctx.ok(not U.next.message:GetText():find("Anna", 1, true), "the route still leads to another dungeon")
    W.HandIns = function() return { "Anna", "Bert" }, 5, "Depths", E.next and E.next.now.key or "in:x" end
    U.window.Refresh()
    local text = U.next.message:GetText()
    ctx.ok(text:find("Hand in first", 1, true) and text:find("Anna, Bert", 1, true) and text:find("Then: ", 1, true) and text:find(E.next.now.name, 1, true) and text:find("5 hand-ins, after Depths", 1, true), text)
    local all = E.next
    -- The plan is newer than the comparison and leads elsewhere: the hand-ins still show.
    local sign, mock = all.sign, W.HandIns
    all.sign = "old"; W.HandIns = function() return { "Anna", "Bert" }, 5, "Depths", "in:other" end; U.window.Refresh(); text = U.next.message:GetText()
    ctx.ok(text:find("Anna, Bert", 1, true) and text:find("Comparing", 1, true) and not text:find(all.now.name, 1, true), text)
    W.HandIns = function() return { "Anna" }, 0, nil, all.now.key end; U.window.Refresh(); text = U.next.message:GetText()
    ctx.ok(text:find("Anna", 1, true) and text:find("Comparing again", 1, true), "old reasons are not shown next to new stops: " .. text)
    W.HandIns = function() return { "Anna" }, 0 end; E.next = nil; U.window.Refresh()
    ctx.ok(not U.next.frame:IsShown(), "no dungeon ahead: nothing is compared")
    all.sign, W.HandIns = sign, mock
    E.next = nil; U.window.Refresh(); text = U.next.message:GetText()
    ctx.ok(U.next.frame:IsShown() and text:find("Anna, Bert", 1, true) and text:find("Comparing", 1, true), text)
    E.next = all; W.HandIns = function() return {}, 0 end; U.window.Refresh()
    ctx.ok(U.next.message:GetText():find("^Best next dungeon"), "nothing to hand in: " .. U.next.message:GetText())
    W.HandIns = real
end)

ct.test("making room is announced with the numbers of the game", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, route = ns.UI, ns.Engine.route
    local spare = ns.Words.Spare
    ns.Words.Spare = function() return { { id = 7001, name = "Wolves", why = "Not on your route" } } end
    route.log, route.clearing, route.over = { have = 40, max = 40 }, nil, nil
    U.Refresh(); U.Open("route"); ctx.advance(0.2)
    ctx.ok(U.room.message:GetText():find("it can be shorter", 1, true) and not U.hud.note:IsShown(), "full, but the next stops need no place")
    route.log = { have = 39, max = 40 }; U.window.Refresh()
    ctx.ok(U.room.frame:IsShown() and U.room.message:GetText():find("Quest log: 39 of 40", 1, true), "nearly full")
    route.log = { have = 38, max = 40 }; U.window.Refresh()
    ctx.ok(not U.room.frame:IsShown(), "two places are enough")
    route.log = { have = 40, max = 40 }
    ns.Words.Spare = spare; U.window.Refresh()
    ctx.ok(not U.room.frame:IsShown(), "full of quests of the route: nothing to say")
    U.window.Close()
    route.log, route.clearing, route.over = { have = 39, max = 40 }, { free = 2 }, nil
    U.Refresh(); U.Open("route"); ctx.advance(0.2)
    ctx.ok(U.hud.note:GetText():find("Making room in your quest log: 39 of 40.", 1, true), U.hud.note:GetText())
    ctx.ok(U.room.message:GetText():find("Quest log: 39 of 40", 1, true) and U.room.message:GetText():find("until 2 places are free", 1, true), U.room.message:GetText())
    -- For a dungeon: how many places, for which one, and what dropping quests would do.
    route.clearing = { free = 4, name = "Lower Blackrock Spire" }
    ns.Words.Spare = function() return { {}, {}, {} } end
    U.window.Refresh()
    ctx.ok(U.room.message:GetText():find("until 4 places are free for the quests in Lower Blackrock Spire. Dropping 3 quests that are not on your route", 1, true), U.room.message:GetText())
    ns.Words.Spare = function() return { {}, {} } end; U.window.Refresh()
    ctx.ok(not U.room.message:GetText():find("Dropping", 1, true), "too few to drop: " .. U.room.message:GetText())
    ns.Words.Spare = spare
end)

ct.test("the quest log warning counts as the game does, and goes away", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, E, U = ns.Adapter, ns.Engine, ns.UI
    local have = 0
    -- The game counts the headings first, the quests second.
    local function entries() return have + 4, have end
    GetNumQuestLogEntries = entries
    if C_QuestLog then C_QuestLog.GetNumQuestLogEntries = entries end
    local max = A.questLog().max
    ctx.ok(max and max >= 20, "the game tells the limit: " .. tostring(max))
    -- Counted here by hand: hand-ins first, then a quest done on the spot, then what is accepted.
    local function count(route)
        local load, first = have, nil
        for _, stop in ipairs(route.stops) do
            local ends, picks, quick = 0, 0, 0
            for _, s in ipairs(stop.steps) do
                if s.type == "Turn In" then ends = ends + 1 elseif s.type == "Pick Up" then picks = picks + 1 elseif s.type == "Quest" then quick = 1 end
            end
            local most = load + math.max(0, picks - ends + quick)
            load = load + picks - ends
            if most > max and not first then first = { stop.number, most } end
        end
        return first
    end
    local warned, quiet = 0, 0
    for n = max - 5, max do
        have = n
        ctx.fire("BAG_UPDATE_DELAYED"); ctx.advance(12)
        ctx.eq(E.route.log.have, n)
        local first, note = count(E.route), U.hud.note:IsShown() and U.hud.note:GetText() or ""
        if first then
            warned = warned + 1
            local text = first[1] == 1 and n >= max and "Your quest log is full. Drop or hand in " .. first[2] - max
                or ("Stop %d brings your quest log to %d quests. It holds %d. Drop or hand in %d first."):format(first[1], first[2], max, first[2] - max)
            ctx.ok(note:find(text, 1, true), n .. " quests: " .. note .. " / expected: " .. text)
        else
            quiet = quiet + 1
            ctx.ok(not note:find("quest log", 1, true), n .. " quests, no need to warn: " .. note)
        end
    end
    ctx.ok(warned > 0 and quiet > 0, ("%d with a warning, %d without"):format(warned, quiet))
    have = 2
    E.events.QUEST_REMOVED(); ctx.advance(3)
    ctx.ok(not (U.hud.note:IsShown() and U.hud.note:GetText():find("quest log", 1, true)), "gone once quests are dropped")
end)

ct.test("a hand-in teaches the addon the place", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    world.at = { 1, 9900, 2500 }
    ctx.fire("QUEST_TURNED_IN", 92345, 0, 0); ctx.advance(1)
    ctx.eq(ns.db.global.handins[92345][2], 9900)
end)

ct.test("party needs are counted, and bad messages ignored", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.Adapter.groupSize = function() return 3 end
    ns.Party.Heard(nil, "AttuneEndgame", "1:brd,lbrs", "PARTY", "Someone-Realm")
    ns.Party.Heard(nil, "AttuneEndgame", "junk |T", "PARTY", "Other-Realm")
    local need, heard, others = ns.Party.Count("brd")
    ctx.eq(need, 1); ctx.eq(heard, 1); ctx.eq(others, 2)
end)

ct.test("dungeons and raids are picture cards, and a click turns one off and on", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("goals"); ctx.advance(0.1)
    local dungeons, raids = ns.UI.goalCards[1], ns.UI.goalCards[2]
    local cards = {}
    for _, g in ipairs({ dungeons, raids }) do for _, c in ipairs(g.cards) do cards[c.entry.key] = c; ctx.ok(c.entry.open ~= false, "only open places have a card") end end
    ctx.ok(cards.brd and cards.ony and not cards.mc, "dungeons and open raids")
    ctx.ok(raids.closed:GetText():find("Molten Core", 1, true), raids.closed:GetText())
    for _, e in ipairs(ns.Instances) do if e.open == false then ctx.ok(not e.attune, e.key .. " has no chain in Attune until it opens") end end
    ctx.eq(dungeons.count:GetText(), ("%d of %d on"):format(#dungeons.cards, #dungeons.cards))
    ctx.ok(cards.brd.quests:GetText():find("of %d+ quests"), cards.brd.quests:GetText())
    ctx.ok(cards.dm.quests:GetText():find("3 wings", 1, true) and cards.strat.quests:GetText():find("2 sides", 1, true), "wings are named")
    ctx.click(cards.brd.button); ctx.advance(0.1)
    ctx.eq(ns.Settings.Get("goal.brd"), false); ctx.eq(cards.brd.state:GetText(), "Off")
    ctx.eq(dungeons.count:GetText(), ("%d of %d on"):format(#dungeons.cards - 1, #dungeons.cards))
    ctx.click(cards.brd.button); ctx.advance(3)
    ctx.eq(ns.Settings.Get("goal.brd"), true); ctx.ok(cards.brd.state:GetText() ~= "Off", "on again")
    ns.UI.Open("route"); ctx.advance(0.1)
    ctx.ok(not cards.brd.frame:IsShown() and not dungeons.count:IsShown(), "cards leave with their tab")
end)

ct.test("a card says what is next and what is done", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local brd
    for _, e in ipairs(ns.Instances) do if e.key == "brd" then brd = e end end
    ns.Engine.route.stops = { { key = "in:brd", place = { key = "in:brd", instance = brd }, steps = {}, goals = {}, travel = 0, work = 0 } }
    ctx.eq((ns.UI.CardOf(brd)), "next")
    ns.UI.demo = { stops = {} }
    local state, quests = ns.UI.CardOf(brd)
    ctx.eq(state, "on", "the sample route is not the player's"); ctx.eq(quests, "")
    ns.UI.demo = nil
    local real = ns.Chains.Complete
    ns.Chains.Complete = function() return true end
    ctx.eq((ns.UI.CardOf(brd)), "done")
    ns.Chains.Complete = real
    ns.db.profile.goals = { brd = false }
    ctx.eq((ns.UI.CardOf(brd)), "off")
end)

ct.test("names of dungeons, raids and keys are colored in a text", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local N = ns.UI.Names
    ctx.eq(N("Run Blackrock Depths"), "Run |cff5ce0ccBlackrock Depths|r")
    ctx.eq(N("Scholomance Key, then Scholomance"), "|cfff2859bScholomance Key|r, then |cff5ce0ccScholomance|r")
    ctx.eq(N("Onyxia's Lair"), "|cffc294ffOnyxia's Lair|r")
    ctx.eq(N("|cffffd1002. Dire Maul now|r"), "|cffffd1002. |cff5ce0ccDire Maul|r|cffffd100 now|r", "the color around it goes on")
    ctx.eq(N("|cff808080Dire Maul|r"), "|cff808080Dire Maul|r", "gray stays gray")
    ctx.eq(N("|TInterface\\Icons\\Scholomance:18|t Ironforge"), "|TInterface\\Icons\\Scholomance:18|t Ironforge")
    ctx.eq(N("Scholomancer near Scholomance"), "Scholomancer near |cff5ce0ccScholomance|r"); ctx.eq(N("aDire Maul"), "aDire Maul"); ctx.eq(N(nil), nil)
end)

ct.test("the checklist has gold headings with a count, and entries with a picture", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    ns.UI.Open("sheet"); ctx.advance(0.2)
    local items, head, n, heads = ns.UI.lists.sheet.items, nil, 0, 0
    local function close() if head then ctx.eq(head.trailing, tostring(n), bare(head.title)) end end
    for _, row in ipairs(items) do
        if row.id == "got" then break end
        if row.separator then
            close(); head, n, heads = row, 0, heads + 1
            ctx.ok(row.title:find("^|cffffd100"), "gold: " .. row.title)
        else
            n = n + 1
            ctx.ok(row.title:find("^|T.+:18:18|t"), "picture: " .. row.title); ctx.eq(row.indent, 30)
            ctx.ok(not row.detail or row.detail:find("^|T.+blank:1:18|t"), "the second line starts below the first")
        end
    end
    close(); ctx.ok(heads > 0, "headings")
    -- A click on a row that does nothing leaves no mark.
    ns.UI.lists.sheet.selected = items[2].id; ns.UI.Pick(items[2].id); ctx.eq(ns.UI.lists.sheet.selected, nil)
    ctx.eq(ns.UI.Glyph({ type = "Kill", icon = "Interface\\Icons\\boss_a" }), "Interface\\Icons\\boss_a")
    ctx.eq(ns.UI.Glyph({ type = "Kill", icon = "a|tb" }), "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01")
    for _, kind in ipairs({ "Pick Up", "Quest", "Turn In", "Work", "Item", "Interact", "Click", "Earn", "Attune" }) do ctx.ok(ns.UI.Glyph({ type = kind }), kind) end
end)

ct.test("headings of the checklist fold and open, and say what is missing", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local U, E = ns.UI, ns.Engine
    ns.Words.Access = function() return { { title = "Sample Key", detail = "One in your group is enough", have = false } } end
    U.Open("sheet"); ctx.advance(0.2)
    local function row(id) for _, r in ipairs(U.lists.sheet.items) do if r.id == id then return r end end end
    ctx.eq(row("access").expand.expanded, true); ctx.eq(row("access").trailing, "1"); ctx.ok(row("a1"), "open at first")
    local before = #U.lists.sheet.items
    -- With the mouse: on the heading itself, and on its arrow.
    local function button(id) for _, b in ipairs(U.lists.sheet.rows) do if b.key == id and b:IsVisible() then return b end end end
    button("access"):Click(); ctx.advance(0.1)
    ctx.ok(not row("a1") and #U.lists.sheet.items == before - 1, "only its own entries fold"); ctx.eq(row("access").expand.expanded, false)
    ctx.eq(bare(row("access").trailing), "1 missing   1"); ctx.eq(U.lists.sheet.selected, nil)
    -- It stays folded on another tab and after a new plan.
    U.Open("route"); E.Refresh("test"); ctx.advance(3); U.Open("sheet"); ctx.advance(0.2)
    ctx.ok(not row("a1"), "still folded")
    button("access").expand:Click(); ctx.advance(0.1); ctx.ok(row("a1"), "open again")
    U.Pick("a1"); ctx.ok(row("a1"), "an entry does not fold")
end)
