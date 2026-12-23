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
    ctx.capture("tracker")
    for _, tab in ipairs({ "route", "sheet", "goals", "done" }) do ns.UI.Open(tab); ctx.advance(0.2); ctx.capture("window-" .. tab) end
    ns.UI.window.Close()
    for _, page in ipairs({ "home", "navigation", "appearance", "advanced", "profiles", "about" }) do ns.OpenSettings(page); ctx.advance(0.2); ctx.capture("settings-" .. page) end
end)
