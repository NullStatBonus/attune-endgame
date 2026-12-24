local ct = ...

ct.test("below level 50 nothing starts, and level 50 wakes the addon", { failOnError = true }, function(ctx)
    local ns = ctx.ns
    ns.Disable()
    local level, said, armed = 12, {}, 0
    ns.Adapter.level = function() return level end
    ns.Say = function(text) said[#said + 1] = text end
    local after = ns.Adapter.after
    ns.Adapter.after = function(...) armed = armed + 1; return after(...) end
    ns.new, ns.db.global.intro = true, nil
    ns.Engine.route = nil
    ns.Enable(); ctx.advance(10)
    ctx.ok(not ns.enabled and not ns.Engine.route, "no plan")
    ctx.eq(armed, 0, "no timer")
    ctx.eq(#said, 1); ctx.ok(said[1]:find("level 50", 1, true), said[1])
    ctx.eq(ns.db.global.intro, "due", "the intro is kept for a character that can use it")
    ctx.slash("/aeg"); ctx.eq(#said, 2)
    ctx.ok(not (ns.UI.window and ns.UI.window.frame:IsShown()), "no window")
    ctx.fire("PLAYER_LEVEL_UP", 13, 0, 0, 0, 0, 0, 0, 0, 0, 0); ctx.advance(2)
    ctx.ok(not ns.enabled, "still asleep")
    -- Switched off while asleep, or in the second after the level: it stays off.
    ns.Disable(); level = 50
    ctx.fire("PLAYER_LEVEL_UP", 50, 0, 0, 0, 0, 0, 0, 0, 0, 0); ctx.advance(2)
    ctx.ok(not ns.enabled, "off stays off")
    level = 49; ns.Enable(); level = 50
    ctx.fire("PLAYER_LEVEL_UP", 50, 0, 0, 0, 0, 0, 0, 0, 0, 0); ns.Disable(); ctx.advance(2)
    ctx.ok(not ns.enabled, "off in the second between")
    level = 49; ns.Enable(); level = 50
    ctx.fire("PLAYER_LEVEL_UP", 50, 0, 0, 0, 0, 0, 0, 0, 0, 0); ctx.advance(2)
    ctx.ok(ns.enabled, "awake")
    ctx.slash("/aeg"); ctx.ok(ns.UI.window.frame:IsShown(), "commands work")
end)
