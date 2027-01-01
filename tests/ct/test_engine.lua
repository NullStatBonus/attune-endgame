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

ct.test("the weekly dungeon quest is asked for, taken, done, and comes back after the reset", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, IRONFORGE)
    local A, E, held, entry = ns.Adapter, ns.Engine, {}, nil
    A.onQuest = function(id) return held[id] == true end
    for _, e in ipairs(ns.Instances) do if e.weekly then entry = e end end
    local function open()
        E.Refresh("goals"); ctx.advance(6)
        local out = {}
        for _, stop in ipairs(E.route.stops) do for _, s in ipairs(stop.goals.weekly and stop.steps or {}) do if stop.serves[s.same].weekly then out[#out + 1] = s.type .. s.ref end end end
        table.sort(out)
        return table.concat(out, " ")
    end
    ctx.eq(open(), "", "off until the player turns it on")
    held[96076] = true; ctx.eq(open(), "", "also when the quest is in the log"); held[96076] = nil
    ctx.eq(ns.Adapter.questName(0), "the weekly dungeon quest")
    E.SetEnabled("weekly", true)
    if not entry then ctx.eq(open(), "", "this client has no such quest"); return end
    ctx.eq(open(), "Pick Up0")
    ctx.eq(ns.Words.Step({ type = "Pick Up", ref = 0 }), "Accept the weekly dungeon quest")
    held[96076] = true
    ctx.eq(open(), "Item272020 Item272021 Item272022 Turn In96076")
    held[96076], world.quests[96076] = nil, true
    ctx.eq(open(), "", "done this week")
    ns.Personas.Choose("raider")
    ctx.ok(E.Enabled(entry), "a persona leaves it on"); ctx.ok(ns.Personas.Kept(), "and is still the same persona")
    world.quests[96076] = nil
    ctx.advance(15)
    ctx.eq(E.week, nil, "the reset is seen without any event")
    ctx.eq(open(), "Pick Up0", "after the reset")
    held[96088] = true
    ctx.eq(open(), "Item272026 Item272027 Item272028 Turn In96088", "another one this week")
end)

ct.test("an item in the bank is a step, and Mother Smolderweb is done with her poison", { failOnError = true }, function(ctx)
    local ns = stage(ctx, IRONFORGE)
    local A, E, held, ready, bags, bank, ill = ns.Adapter, ns.Engine, {}, {}, {}, {}, nil
    A.onQuest = function(id) return held[id] == true end
    A.questReady = function(id) return ready[id] == true end
    A.inBags = function(id) return bags[id] or 0 end
    A.itemCount = function(id) return (bags[id] or 0) + (bank[id] or 0) end
    A.questName = function(id) return "Quest " .. id end
    A.suffers = function(name) return name == ill end
    local place = { key = "a", at = { 0, 0, 0 } }
    local tool, kill = { id = "t", type = "Item", ref = 11231, makes = 11230, count = 1, quest = 4024, tool = true, loose = true, needs = {}, same = "Tool:11231:", place = place },
        { id = "k", type = "Kill", ref = 10596, count = 1, needs = {}, same = "Kill:10596:", place = place }
    -- E.Check asks the same questions as a plan.
    local function look()
        E.active, E.done = { { key = "x", entry = {}, steps = { t = tool, k = kill }, order = { tool, kill } } }, {}
        E.route = { stops = { { key = "a", place = place, ids = { "t", "k" }, steps = {} } }, blocked = {} }
        E.Check()
        return E.done.t == true, E.done.k == true
    end
    Attune_DB.toons, E.listeners = {}, {}
    ctx.eq((look()), true, "without the quest there is nothing to fetch")
    held[4024] = true
    ctx.eq((look()), true, "lost: the bank is no help")
    bank[11231] = 1; ctx.eq((look()), false, "it lies in the bank")
    bags[11231] = 1; ctx.eq((look()), true)
    bags[11231], bank[11231], bank[11230] = nil, nil, 1; ctx.eq((look()), false, "what it turned into lies in the bank")
    held[4866] = true
    ctx.eq(select(2, look()), false); ill = "Quest 4866"; ctx.eq(select(2, look()), true)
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

ct.test("the first visit teaches an entrance that is not confirmed, and a summon does not", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, STEPPES)
    local E, A, inside = ns.Engine, ns.Adapter, nil
    A.instance = function() return inside end
    local door
    for _, e in ipairs(ns.Instances) do if e.key == "shaper" then door = e.at; e.near = true end end -- every door is confirmed by now
    local function enter(from, map) E.last = from; inside, world.at = map, nil; E.Entered(); inside = nil end
    enter({ 0, -7178, -929 }, 3001)
    ctx.ok(not (ns.db.global.entrances and ns.db.global.entrances[3001]), "summoned from another continent")
    enter({ 1, door[2] + 900, door[3] }, 3001)
    ctx.ok(not (ns.db.global.entrances and ns.db.global.entrances[3001]), "too far away")
    enter({ 1, door[2] + 60, door[3] }, 3001)
    ctx.eq(ns.db.global.entrances[3001][2], door[2] + 60)
    -- The portal of Blackmaw Hold lies deep in a tunnel: its mouth stays the place to go to.
    enter({ 1, 4550, -5052 }, 2974)
    ctx.eq(ns.db.global.entrances[2974], nil)
    -- Saved by an earlier version, from a summon: gone at the next start.
    ns.db.global.entrances[2974], ns.db.global.entrances[3001] = { 0, 1, 1 }, { 0, 1, 1 }
    E.Forget()
    ctx.eq(ns.db.global.entrances[2974], nil); ctx.eq(ns.db.global.entrances[3001], nil)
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
    ctx.eq(W.Run(work()), nil) -- no time is shown before it is measured
    -- Long runs are proven in tests/run.lua. Here real ticks begin, feed and end them, and the hours between are filled in.
    local function enter()
        inside, world.at = 230, nil; ctx.advance(6)
        return ns.db.char.run
    end
    local function leave(run, count)
        inside, world.at = nil, STEPPES
        run.secs, run.left = 1500, ns.Learn.OUT - 1; ctx.advance(6)
        ctx.eq(ns.db.char.run, nil); ctx.eq(#ns.db.global.times.runs.brd, count)
    end
    for i = 1, 3 do
        local run = enter()
        if i == 1 then
            local was = run.secs; ctx.advance(10)
            ctx.ok(run.secs - was >= 9 and run.secs - was <= 11, "ticks add play time: " .. run.secs - was)
            inside, world.at = nil, STEPPES; ctx.advance(6)
            ctx.eq(ns.db.char.run, run, "not over at once"); ctx.ok(run.left > 0, "ticks count the time outside")
            inside, world.at = 230, nil; ctx.advance(6)
            ctx.eq(ns.db.char.run, run, "back in time: the same run")
        end
        for _ = 1, 3 do ctx.fire("ENCOUNTER_END", 1, "Boss", 1, 5, 1, {}) end
        ctx.fire("ENCOUNTER_END", 2, "Wipe", 1, 5, 0, {})
        ctx.eq(run.bosses, 3)
        leave(run, i)
    end
    -- No boss this time: the tasks of the route tell, also when a hand-in takes the items away right after.
    local run = enter()
    ctx.ok(next(run.steps), "tasks noted")
    for id in pairs(run.steps) do E.done[id] = true end
    ctx.advance(6); E.done = {}
    leave(run, 4)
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
    for i = 1, 4 do world.at = { here[1], here[2] + i * 40, here[3] }; ctx.advance(5) end
    ctx.advance(10)
    ctx.ok(E.moved >= 15 and E.moved <= 25, tostring(E.moved))
    E.Refresh = plan
    ctx.reload()
    ctx.eq(#ctx.ns.db.global.times.runs.brd, 3)
    ctx.ns.db.char.run = { map = 230, began = time() - 5000, tick = time() - 4000, secs = 3000, bosses = 5 }
    local late = ctx.ns.db.char.run
    ctx.ns.Engine.ForgetTimes()
    ctx.eq(#ctx.ns.Words.Times(), 0)
    ctx.ns.db.char.run = late; ctx.advance(6)
    ctx.eq(ctx.ns.db.char.run, nil)
    ctx.eq(#ctx.ns.Words.Times(), 0) -- a run from before the times were cleared
end)

ct.test("the pace of finished rides is saved, and later travel times use it", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx, STEPPES)
    local E, plan, retime = ns.Engine, ns.Engine.Refresh, ns.Engine.Retime
    local far = { STEPPES[1], STEPPES[2] + 200, STEPPES[3] }
    local function road()
        local secs = 0
        for _, leg in ipairs(E.net.Legs(STEPPES, far, "x")) do ctx.eq(leg.kind, "walk"); secs = secs + leg.secs end
        return secs
    end
    -- A ride to the flight master, estimated at a minute. Most of it is filled in, real ticks add the rest.
    local spot = 0
    local function ride(took)
        E.moved = 1000
        E.trip = { key = "x", now = 1, since = 0, steps = {}, legs = { { kind = "walk", name = "Flight master", to = "fly", secs = 60, at = STEPPES }, { kind = "fly", name = "Far", secs = 200, at = far } } }
        E.leg = { trip = E.trip, now = 1, walk = true, secs = 60, moved = E.moved - took + 5 }
        spot = spot + 40
        world.at = { STEPPES[1], STEPPES[2] + spot, STEPPES[3] }; ctx.advance(5)
        ctx.fire("TAXIMAP_OPENED", 0)
        ctx.eq(E.trip.now, 2, "the walk is over")
    end
    local before = road()
    ctx.eq(E.Roads(), 1)
    E.Refresh = function() end; E.Retime = function() end
    for i = 1, 3 do
        ride(90)
        local paces = ns.db.global.times.pace.ride
        ctx.eq(#paces, i); ctx.ok(math.abs(paces[i] - 1.5) < 0.1, tostring(paces[i]))
    end
    ride(600)
    ctx.eq(#ns.db.global.times.pace.ride, 3, "a detour does not count")
    E.Refresh, E.Retime = plan, retime
    world.at = STEPPES; E.trip, E.leg = nil, nil
    E.Refresh("test"); ctx.advance(3)
    local roads = E.Roads()
    ctx.ok(math.abs(roads - 1.5) < 0.11, tostring(roads))
    ctx.ok(math.abs(road() / before - roads) < 0.01, before .. " to " .. road())
    ctx.ok(table.concat(ns.Words.Times(), " "):find("rides measured: 3", 1, true), "said in words")
    -- The next ride is compared with the estimate from before, so that a pace is not learned twice.
    local leg = E.trip.legs[E.trip.now]
    ctx.ok(E.leg.walk and math.abs(E.leg.secs * roads - leg.secs) < 0.01, E.leg.secs .. " of " .. leg.secs)
    ctx.reload()
    ctx.eq(ctx.ns.Engine.Roads(), roads, "kept after a reload")
end)
