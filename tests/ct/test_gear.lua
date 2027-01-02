local ct = ...

-- Invented lists, so that a new choice of pieces changes no test.
local function stage(ctx, class)
    local ns = ctx.ns
    local A, world = ns.Adapter, { at = { 0, -4821, -1155 }, quests = {}, items = {} }
    ns.GearData.lists = { HUNTER = { first = "ranged", order = { "ranged", "two" },
        ranged = { easy = { 1, 2, 3, 4, 5, 6 }, best = { 1, 7 } }, two = { easy = { 2 }, best = { 2 } } } }
    ns.GearData.items = { [1] = { slot = "Head", from = "quest", quests = { 1002 } }, [2] = { slot = "Feet", from = "drop", at = "brd", boss = 9001 }, [3] = { slot = "Back", from = "drop", at = "scholo", boss = 10506 },
        [4] = { slot = "Chest", from = "drop", place = "Maraudon", boss = 12201 }, [5] = { slot = "Hands", from = "craft", trade = "Leatherworking" }, [6] = { slot = "Finger", from = "buy", npc = 227853, cost = { 226404, 75 } },
        [7] = { slot = "Shoulder", from = "rep", rep = { 576, 42000 } } }
    A.position = function() return world.at end
    A.faction = function() return "Alliance" end
    A.class = function() return class or "HUNTER" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 100 end
    A.factionName = function() return "Sample Hold" end
    A.questDone = function(id) return world.quests[id] == true end
    A.onQuest = function() return false end
    A.questName = function(id) return "Quest " .. id end
    A.npcName = function(id) return "Boss " .. id end
    A.itemName = function(id) return "Item " .. id end
    A.itemCount = function(id) return world.items[id] or 0 end
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test"); ctx.advance(3)
    ns.Intro.Stop()
    return ns, world
end
local function bare(text) return text and (text:gsub("|T.-|t%s*", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function text(list) local o = {}; for i, r in ipairs(list) do o[i] = bare(r.title) .. " / " .. (bare(r.detail) or "") .. " / " .. (bare(r.trailing) or "") end; return table.concat(o, "\n") end
local function dungeon(ns, key) for i, s in ipairs(ns.Engine.route.stops) do if s.key == "in:" .. key then return i, s end end end

ct.test("gear: the shipped lists are for WoW Forever only", { failOnError = true }, function(ctx)
    local forever = (select(4, GetBuildInfo()) or 0) >= 16000
    ctx.eq(ctx.ns.GearData.lists.HUNTER ~= nil, forever)
    -- Leather with a mail twin: the same stats with half the armor.
    for _, leather in ipairs({ 271955, 272105 }) do ctx.eq(ctx.ns.GearData.items[leather], nil, "the mail twin of " .. leather .. " is better") end
    for _, e in pairs(ctx.ns.GearData.lists) do
        for _, build in ipairs(e.order) do
            ctx.ok(ctx.ns.Words.BUILD[build], build)
            for _, list in ipairs({ "easy", "best" }) do for _, side in ipairs({ "Alliance", "Horde" }) do for _, item in ipairs(e[build][list][side] or e[build][list]) do
                local about = ctx.ns.GearData.items[item]
                ctx.ok(about and about.slot and about.from, "nothing is known about " .. item)
                ctx.ok(ctx.ns.Words.Origin(about) ~= "", "no source for " .. item)
            end end end
        end
    end
end)

ct.test("gear: pieces are sorted by where they come from, and what the player has is done", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local U = ns.UI
    world.items[5] = 1
    U.Open("gear"); ctx.advance(0.2)
    local at, said = dungeon(ns, "brd"), text(U.lists.gear.items)
    ctx.ok(said:find("Can drop on your route /  / 1", 1, true) and said:find("Item 2 / Feet · Boss 9001 · Blackrock Depths / stop " .. at, 1, true), said)
    ctx.ok(said:find("Item 3 / Back · Boss 10506 · Scholomance / Add 1 run", 1, true), said)
    ctx.ok(said:find("Item 4 / Chest · Boss 12201 · Maraudon / \n", 1, true), "no run to a place the addon cannot lead to: " .. said)
    ctx.ok(said:find("Item 1 / Head · Quest 1002 / stop", 1, true), said)
    ctx.ok(said:find("Item 6 / Ring · Boss 227853 · 75 Item 226404", 1, true), said)
    ctx.ok(said:find("You have these", 1, true) and not said:find("Item 5", 1, true), "folded: " .. said)
    U.Pick("got"); ctx.advance(0.2)
    ctx.ok(text(U.lists.gear.items):find("Item 5 / Hands / Done", 1, true), text(U.lists.gear.items))
    ctx.eq(bare(U.head:GetText()), "1 of 6 pieces")
    ns.Gear.Choose("list", "best"); ctx.advance(0.2)
    ctx.ok(text(U.lists.gear.items):find("Item 7 / Shoulders · Exalted with Sample Hold", 1, true), text(U.lists.gear.items))
    ns.Gear.Choose("build", "two"); ctx.advance(0.2)
    ctx.eq(bare(U.head:GetText()), "0 of 1 pieces")
end)

ct.test("gear: nothing adds a run by itself, and an added run ends with the run, with or without the drop", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local A, E, U = ns.Adapter, ns.Engine, ns.UI
    local stops = #E.route.stops
    ctx.ok(not dungeon(ns, "scholo"), "not by itself")
    U.Open("gear"); U.Pick("gearon:3"); ctx.advance(3)
    local at, stop = dungeon(ns, "scholo")
    ctx.ok(at, "added"); ctx.eq(#E.route.stops, stops + 1); ctx.eq(stop.steps[1].ref, 3)
    ctx.ok(text(U.lists.gear.items):find("Remove the run", 1, true), text(U.lists.gear.items))
    U.Pick("gearoff:3"); ctx.advance(3); ctx.ok(not dungeon(ns, "scholo"), "taken off again")
    -- In for a moment, and a whole run.
    for _, secs in ipairs({ 60, 1500 }) do
        U.Pick("gearon:3"); ctx.advance(3); ctx.ok(dungeon(ns, "scholo"), "on the route")
        A.instance = function() return 289 end; E.Tick(); ctx.advance(6)
        ctx.ok(ns.db.char.run, "a run is on")
        ns.db.char.run.secs = secs
        A.instance = function() end; E.Tick(); ctx.advance(2)
        ns.db.char.run.left = ns.Learn.OUT - 1; ctx.advance(12)
        ctx.eq(dungeon(ns, "scholo") ~= nil, secs == 60, "after " .. secs .. " seconds")
    end
    ctx.eq(ns.Gear.Have(3), false, "nothing dropped, and the route moved on")
    U.Pick("gearon:3"); ctx.advance(3); world.items[3] = 1; ctx.fire("BAG_UPDATE_DELAYED"); ctx.advance(12)
    ctx.ok(not dungeon(ns, "scholo"), "it dropped")
    world.items[3] = nil; ctx.fire("BAG_UPDATE_DELAYED"); ctx.advance(12)
    ctx.ok(not dungeon(ns, "scholo"), "sold, and not back on the route")
    -- Asked for after coming out: that is the next run.
    U.Pick("gearon:3"); ctx.advance(3)
    local added = ns.db.char.gear.runs[3]
    ns.Gear.Ran("scholo", added - 1); ctx.ok(ns.db.char.gear.runs[3], "the run before it does not count")
    ns.Gear.Ran("brd", added + 1); ctx.ok(ns.db.char.gear.runs[3], "another dungeon does not count")
    -- The goal goes with its last run, and a pin on it too.
    E.Pin("gear"); ctx.advance(3); ctx.eq(ns.db.char.pin, "gear")
    U.Pick("gearoff:3"); ctx.advance(3); ctx.eq(ns.db.char.pin, nil, "nothing left to pin")
end)

ct.test("gear: a run of one wing ends what was added for that wing, also after a reload", { failOnError = true }, function(ctx)
    local ns = stage(ctx)
    local A, E = ns.Adapter, ns.Engine
    local ran = {}
    ns.Gear.Ran = function(key, seen) ran[#ran + 1] = key; ctx.ok(seen, "when the player was last inside") end
    A.instance = function() return 229 end
    ns.db.char.wing, ns.db.char.picked = "ubrs", "ubrs"
    E.Tick(); ctx.advance(6)
    ctx.eq(ns.db.char.run.wing, "ubrs")
    ns.db.char.run.secs = 1500
    A.instance = function() end; E.Tick(); ctx.advance(2)
    E.within = nil -- as after a reload
    ns.db.char.run.left = ns.Learn.OUT - 1; ctx.advance(12)
    ctx.eq(table.concat(ran, " "), "ubrs")
end)

ct.test("gear: the route, the checklist and the tracker name what can drop", { failOnError = true }, function(ctx)
    local ns, world = stage(ctx)
    local A, E, U, W = ns.Adapter, ns.Engine, ns.UI, ns.Words
    local at, stop = dungeon(ns, "brd")
    U.Open("route"); ctx.advance(0.2)
    ctx.ok(text(U.lists.route.items):find("1 piece of your gear can drop", 1, true), text(U.lists.route.items))
    U.sheet = "in:brd"; U.Open("sheet"); ctx.advance(0.2)
    ctx.ok(text(U.lists.sheet.items):find("Your gear can drop here", 1, true) and text(U.lists.sheet.items):find("Item 2 / Boss 9001 · Feet", 1, true), text(U.lists.sheet.items))
    ctx.eq(W.Loot(stop.place.instance, { type = "Kill", ref = 9001 }), "Can drop: Item 2")
    ctx.eq(W.Loot(stop.place.instance, { type = "Kill", ref = 9002 }), "Your gear can drop here: Item 2")
    E.route.stops = { stop }; E.trip = { key = stop.key, now = 1, since = 0, there = true, steps = stop.steps, legs = {} }
    U.Refresh(); ctx.advance(0.2)
    ctx.ok(U.hud.loot:IsShown() and bare(U.hud.loot:GetText()):find("Item 2", 1, true), "in the tracker")
    world.items[2] = 1; U.Refresh(); ctx.advance(0.2)
    ctx.ok(not U.hud.loot:IsShown(), "not when the player has it")
end)

ct.test("gear: a class without a list has no tab, and the same route", { failOnError = true }, function(ctx)
    local ns = stage(ctx, "MAGE")
    ns.UI.Open("route"); ctx.advance(0.2)
    ctx.eq(#ns.Gear.Pieces(), 0); ctx.eq(ns.Gear.Rows({}), nil)
    ctx.ok(not text(ns.UI.lists.route.items):find("your gear", 1, true), "nothing about gear")
    for _, c in ipairs(ns.UI.tabs.choices or {}) do ctx.ok(c.id ~= "gear", "no tab") end
end)
