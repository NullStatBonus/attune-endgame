local ct = ...

-- The game answers the engine needs, at a chosen place. Everything else runs as shipped.
local function stage(ctx, at)
    local ns = ctx.ns
    local A, world = ns.Adapter, { at = at, quests = {}, level = 60, rep = 0 }
    A.position = function() return world.at end
    A.faction = function() return "Alliance" end
    A.class = function() return "MAGE" end
    A.level = function() return world.level end
    A.busy = function() return false end
    A.reputation = function() return world.rep end
    A.questDone = function(id) return world.quests[id] == true end
    A.onQuest = function() return false end
    A.itemCount = function() return 0 end
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test")
    ctx.advance(3)
    return ns, world
end
local IRONFORGE, STEPPES = { 0, -4821, -1155 }, { 0, -8365, -2738 }

ct.test("every level 60 dungeon and raid is on by default, extras are off", { failOnError = true }, function(ctx)
    local ns = ctx.ns
    ctx.ok(ns.enabled, "enabled")
    for _, e in ipairs(ns.Instances) do ctx.eq(ns.Engine.Enabled(e), not e.optional, e.key) end
end)

ct.test("the route follows the player and the quests", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, IRONFORGE)
    ctx.eq(ns.Engine.problem, nil)
    ns.Engine.SetEnabled("ony", false); ctx.advance(3)
    ctx.eq(ns.Engine.route.stops[1].place.name, "Ironforge Giver")
    world.quests[1001] = true
    ctx.fire("QUEST_TURNED_IN", 1001, 0, 0)
    ctx.advance(3)
    ctx.eq(ns.Engine.route.stops[1].place.name, "Steppes Giver")
end)

ct.test("moving far re-plans without any event", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, IRONFORGE)
    local before = ns.Engine.planned
    world.at = STEPPES
    ctx.advance(8)
    ctx.ok(ns.Engine.planned ~= before, "planned again")
    ctx.eq(ns.Engine.planned[2], STEPPES[2])
end)

ct.test("a dungeon switched off leaves the route and stays off after a reload", { failOnError = true }, function(ctx)
    local ns = stage(ctx, IRONFORGE)
    ns.Engine.SetEnabled("brd", false)
    ns.Engine.SetEnabled("lbrs", false)
    ns.Engine.SetEnabled("ony", false)
    ctx.advance(3)
    ctx.eq(#ns.Engine.route.stops, 0)
    ctx.reload()
    ctx.eq(ctx.ns.db.profile.goals.brd, false)
end)

ct.test("changed Attune data is explained, not an error", { failOnError = true }, function(ctx)
    local ns = stage(ctx, IRONFORGE)
    Attune_Data.steps = nil
    ns.Engine.Refresh("test")
    ctx.advance(3)
    ctx.eq(ns.Engine.problem, "changed")
    ctx.eq(ns.Engine.route, nil)
end)

ct.test("dungeon runs and trips are measured and used", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, STEPPES)
    local E, A, W = ns.Engine, ns.Adapter, ns.Words
    local inside, air = nil, false
    A.instance = function() return inside end
    A.onTaxi = function() return air end
    A.afk = function() return false end
    A.dead = function() return false end
    ctx.eq(#W.Times(), 0)
    local function work() for _, s in ipairs(E.route.stops) do if s.place.instance and s.place.instance.key == "brd" and not s.talk then return s end end end
    local guess = work().work
    for i = 1, 3 do
        inside, world.at = 230, nil
        ctx.advance(1500)
        for _ = 1, 3 do ctx.fire("ENCOUNTER_END", 1, "Boss", 1, 5, 1, {}) end
        ctx.fire("ENCOUNTER_END", 2, "Wipe", 1, 5, 0, {})
        ctx.eq(ns.db.char.run.bosses, 3)
        inside, world.at = nil, STEPPES
        ctx.advance(140)
        ctx.eq(ns.db.char.run, nil); ctx.eq(#ns.db.global.times.runs.brd, i)
    end
    -- No boss this time: the tasks of the route tell, also when a hand-in takes the items away right after.
    inside, world.at = 230, nil
    ctx.advance(1500)
    ctx.ok(next(ns.db.char.run.steps), "tasks noted")
    for id in pairs(ns.db.char.run.steps) do E.done[id] = true end
    ctx.advance(5)
    inside, world.at = nil, STEPPES
    ctx.advance(8); E.done = {}; E.Refresh("test")
    ctx.advance(140)
    ctx.eq(#ns.db.global.times.runs.brd, 4)
    table.remove(ns.db.global.times.runs.brd); E.Refresh("test"); ctx.advance(3)
    local own = work()
    ctx.ok(math.abs(own.work - 1500) < 30 and own.work < guess and own.runs == 3, tostring(own.work))
    ctx.ok(W.Run(own):find("from your last 3", 1, true), W.Run(own))
    ctx.ok(W.Times()[1]:find("runs measured: 3", 1, true), W.Times()[1])
    -- A ride of the trip: standing still on the way does not count.
    local stop = E.route.stops[1]
    local here = { STEPPES[1], STEPPES[2], STEPPES[3] }
    world.at = here; E.moved, E.spot = 0, here
    E.trip = { key = stop.key, now = 1, since = 0, steps = stop.steps, legs = { { kind = "walk", name = "Dock", secs = 100, at = here }, { kind = "boat", name = "Far", secs = 200, at = here } } }
    E.leg = { trip = E.trip, now = 1, walk = true, secs = 100, moved = 0 }
    local plan = E.Refresh
    E.Refresh = function() end; E.Retime = function() end
    for i = 1, 24 do world.at = { here[1], here[2] + i * 40, here[3] }; ctx.advance(5) end
    ctx.advance(60)
    ctx.ok(E.moved >= 110 and E.moved <= 130, tostring(E.moved))
    E.Refresh = plan
    ctx.reload()
    ctx.eq(#ctx.ns.db.global.times.runs.brd, 3)
    ctx.ns.db.char.run = { map = 230, began = time() - 5000, tick = time() - 4000, secs = 3000, bosses = 5 }
    local late = ctx.ns.db.char.run
    ctx.ns.Engine.ForgetTimes()
    ctx.eq(#ctx.ns.Words.Times(), 0)
    ctx.ns.db.char.run = late; ctx.advance(6)
    ctx.eq(#ctx.ns.Words.Times(), 0) -- a run from before the times were cleared
end)

ct.test("the work of a quest is measured from its start to its end", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, STEPPES)
    local E, A, W = ns.Engine, ns.Adapter, ns.Words
    local ready, begun, away = false, false, false
    A.onQuest = function() return true end
    A.questReady = function() return ready end
    A.begun = function() return begun end
    A.afk = function() return away end
    E.Refresh, E.Retime = function() end, function() end
    local step = { id = "w", type = "Work", ref = 6805, secs = 600, same = "Work:6805:", needs = {} }
    local function arrive()
        ready = false
        E.route = { stops = { { key = "do:6805", place = { at = STEPPES }, steps = { step }, ids = {}, goals = {} } }, blocked = {}, seconds = 0, hidden = 0 }
        E.trip = { key = "do:6805", there = true, now = 1, since = 0, steps = { step }, legs = { { kind = "walk", name = "x", secs = 0, at = STEPPES } } }
        ctx.advance(6)
    end
    -- Begun elsewhere: nobody knows how long that took.
    begun = true; arrive(); ctx.eq(E.task, nil)
    begun = false; arrive(); ctx.ok(E.task, "started")
    -- Fights count, a break and a trip to town do not.
    A.busy = function() return true end
    ctx.advance(720)
    away = true; ctx.advance(300); away = false
    world.at = IRONFORGE; ctx.advance(300); world.at = STEPPES
    ready = true; ctx.advance(6)
    ctx.eq(E.task, nil)
    local pace = ns.db.global.times.pace.task
    ctx.eq(#pace, 1); ctx.ok(math.abs(pace[1] - 1.2) < 0.05, tostring(pace[1]))
    pace[2], pace[3] = 1.2, 1.2
    ctx.eq((E.Tasks()), 1.2)
    ctx.ok(table.concat(W.Times(), "|"):find("Quest work: 20% longer than estimated, quests measured: 3", 1, true), table.concat(W.Times(), "|"))
    -- Another stop came first: the work was left.
    A.busy = function() return false end
    arrive(); ctx.ok(E.task, "again")
    E.route.stops[1] = { key = "other", place = { at = STEPPES }, steps = {}, ids = {}, goals = {} }
    ctx.advance(6); ctx.eq(E.task, nil)
    ctx.eq(#pace, 3)
end)
