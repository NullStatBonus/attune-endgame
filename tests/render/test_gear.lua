-- Draws the Gear tab and what the other screens say about gear. Run by hand: make screen FILE=test_gear CLIENT=forever
local ct = ...
ct.test("gear", {}, function(ctx)
    local ns = ctx.ns
    local A, U = ns.Adapter, ns.UI
    A.position = function() return { 0, -4821, -1155 } end
    A.faction = function() return "Alliance" end
    A.class = function() return "HUNTER" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 100 end
    A.factionName = function() return "Sample Hold" end
    A.questDone = function(id) return id == 1004 end
    A.onQuest = function() return false end
    A.questName = function(id) return "Sample quest " .. id end
    A.npcName = function(id) return "Sample boss " .. id end
    A.itemName = function(id) return "Sample item " .. id end
    A.itemCount = function(id) return id % 4 == 0 and 1 or 0 end
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test"); ctx.advance(3); ns.Intro.Stop()
    U.Open("gear"); ctx.advance(0.2); ctx.capture("gear-easy")
    U.lists.gear.scroll:SetVerticalScroll(400); ctx.advance(0.2); ctx.capture("gear-more"); U.lists.gear.scroll:SetVerticalScroll(0)
    ns.Gear.Choose("list", "best"); ns.Gear.Choose("build", "dual"); ctx.advance(0.2); ctx.capture("gear-best")
    if not ns.Gear.Lists() then return end
    U.build.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("gear-menu"); U.build.buttons[1]:Click()
    ns.Gear.Choose("list", "easy"); ns.Gear.Choose("build", "ranged")
    for _, p in ipairs(ns.Gear.Pieces()) do if p.from == "drop" and not p.have and not p.stop and ns.Gear.Reachable(p) then U.Pick("gearon:" .. p.item); break end end
    ctx.advance(3); ctx.capture("gear-added")
    U.Open("route"); ctx.advance(0.2); ctx.capture("gear-route")
    for _, s in ipairs(ns.Engine.route.stops) do
        if s.place.instance and ns.Gear.In(s.place.instance)[1] then
            U.sheet = s.key; U.Open("sheet"); ctx.advance(0.2); ctx.capture("gear-sheet")
            ns.Engine.route.stops = { s }; ns.Engine.trip = { key = s.key, now = 1, since = 0, there = true, steps = s.steps, legs = {} }
            U.Refresh(); ctx.advance(0.2); ctx.capture("gear-tracker")
            break
        end
    end
end)
