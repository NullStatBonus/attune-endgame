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
