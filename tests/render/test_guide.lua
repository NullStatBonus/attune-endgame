-- Draws the guide on one run of Blackrock Depths: tracker, Route tab and Dungeon checklist. Run by hand: make screens
local ct = ...
ct.test("guide", {}, function(ctx)
    local ns = ctx.ns
    local A, W, E = ns.Adapter, ns.Words, ns.Engine
    local QUESTS = { [4024] = "A Taste of Flame", [4201] = "The Love Potion", [4123] = "The Heart of the Mountain", [4241] = "Marshal Windsor", [4264] = "A Crumpled Up Note", [4286] = "The Good Stuff", [4126] = "Hurley Blackbreath", [4866] = "Mother's Milk", [7201] = "The Last Element" }
    local ITEMS = { [11231] = "Altered Black Dragonflight Molt", [11230] = "Encased Fiery Essence", [11140] = "Prison Cell Key", [11078] = "Relic Coffer Key", [8846] = "Gromsblood", [11405] = "Giant Silver Vein", [11413] = "Nagmara's Filled Vial", [11412] = "Nagmara's Vial", [11468] = "Dark Iron Fanny Pack" }
    local held, bags, bank = { [4024] = true, [4123] = true }, { [11231] = 1, [11078] = 4 }, {}
    A.position = function() return { 0, -7178, -929 } end
    A.faction = function() return "Alliance" end
    A.class = function() return "MAGE" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 100 end
    A.questDone = function() return false end
    A.onQuest = function(id) return held[id] == true end
    A.questName = function(id) return QUESTS[id] or "Sample quest " .. id end
    A.npcName = function(id) return "Sample boss " .. id end
    A.itemName = function(id) return ITEMS[id] or "Sample item " .. id end
    A.inBags = function(id) return bags[id] or 0 end
    A.itemCount = function(id) return (bags[id] or 0) + (bank[id] or 0) end
    E.zones, E.goals = nil, nil
    E.Refresh("test"); ctx.advance(3); ns.Intro.Stop()
    local function draw(key, name, list)
        local entry; for _, e in ipairs(ns.Instances) do if e.key == key then entry = e end end
        local inside = { key = "in:" .. key, at = entry.at, instance = entry, name = entry.name }
        local goal, stop = { key = key, entry = entry, class = 2, steps = {}, order = {} }, { number = 1, key = "in:" .. key, place = inside, steps = {}, ids = {}, goals = { [key] = true }, goalCount = 1, serves = {}, travel = 60, road = 60, work = 1, legs = {}, peak = 0, net = 0 }
        for i, s in ipairs(list) do
            local step = { id = "x" .. i, type = s[1], ref = s[2], count = s[3] or 1, needs = {}, text = "", same = s[1] .. ":" .. s[2] .. ":", place = inside }
            goal.steps[step.id], goal.order[i], stop.steps[i], stop.ids[i] = step, step, step, step.id
        end
        E.active, E.done, E.next, E.trip = { goal }, {}, nil, nil
        E.route = { stops = { stop }, blocked = {}, seconds = 60, hidden = 0 }
        W.at = stop.key
        E.route.visits = { { key = stop.key, name = stop.place.name, n = 2, quests = { {}, { 4024 } }, after = { [2] = { id = "x", type = "Turn In", ref = 4022, quest = 4022, needs = {}, place = { key = "p", name = "Cyrus Therepentous" } } } } }
        ns.UI.Refresh(); ctx.advance(0.2); ctx.capture("guide-tracker-" .. name)
        ns.UI.sheet = nil; ns.UI.Open("route"); ctx.advance(0.2); ctx.capture("guide-route-" .. name)
        ns.UI.Open("sheet"); ns.UI.window.Refresh(); ctx.advance(0.2); ctx.capture("guide-sheet-" .. name)
        ns.UI.lists.sheet.scroll:SetVerticalScroll(260); ctx.advance(0.2); ctx.capture("guide-sheet-" .. name .. "-below")
        ns.UI.window.Close()
        -- The mouseover, and the window with all details beside the route.
        ns.UI.hud:GetScript("OnEnter")(ns.UI.hud); GameTooltip:ClearAllPoints(); GameTooltip:SetPoint("TOPRIGHT", ns.UI.hud, "TOPLEFT", -8, 0); ctx.advance(0.2); ctx.capture("guide-tip-" .. name); ns.UI.hud:GetScript("OnLeave")(ns.UI.hud)
        ns.UI.Details(); ctx.advance(0.2); ctx.capture("guide-details-" .. name)
        ns.UI.parts.links[2]:Click(); ctx.advance(0.2); ctx.capture("guide-details-link-" .. name); E.Detour()
        ns.UI.Open("route"); ns.UI.Pick("s1.3"); ctx.advance(0.2); ctx.capture("guide-details-route-" .. name); ns.UI.window.Close(); ns.UI.detail.Close()
    end
    local run = { { "Item", 11230 }, { "Item", 11309 }, { "Pick Up", 4201 }, { "Turn In", 4241 }, { "Item", 11468, 20 }, { "Item", 11312 } }
    draw("brd", "ready", run)
    bags[11231] = nil; draw("brd", "missing", run)
    bank[11231] = 1; draw("brd", "bank", run)
    -- On the way: the points that lead to the door. Then the settings with the macro.
    ns.UI.sheet = nil
    A.position = function() return ns.Travel.ToWorld(1428, 0.4, 0.4) end
    local stop = E.route.stops[1]
    stop.legs = { { kind = "walk", at = stop.place.at, secs = 600, name = "Blackrock Depths" } }
    W.at, E.last = nil, A.position()
    E.trip = { key = stop.key, legs = stop.legs, now = 1, since = 0, steps = stop.steps }
    E.Aim(); E.trip.way.via = 1; ns.UI.Refresh(); ctx.advance(0.1); ctx.capture("guide-way")
    ns.UI.Open("route"); ctx.advance(0.2); ctx.capture("guide-way-route"); ns.UI.window.Close()
    -- Another zone first, then the way up to a door above it.
    local shaper; for _, e in ipairs(ns.Instances) do if e.key == "shaper" then shaper = e end end
    local old, names = { stop.key, stop.place }, A.mapName
    A.mapName = function(id) return ({ [1449] = "Un'Goro Crater", [1451] = "Silithus" })[id] or names(id) end
    stop.key, stop.place = "in:shaper", { key = "in:shaper", at = shaper.at, map = shaper.zone, instance = shaper, name = shaper.name }
    stop.legs = { { kind = "walk", at = shaper.at, secs = 600, name = shaper.name } }
    A.position = function() return ns.Travel.ToWorld(1451, 0.632, 0.553), 1451 end
    E.last = A.position(); E.trip = { key = stop.key, legs = stop.legs, now = 1, since = 0, steps = stop.steps }
    E.Aim(); ns.UI.Refresh(); ctx.advance(0.1); ctx.capture("guide-zone")
    ns.UI.Details(); ctx.advance(0.2); ctx.capture("guide-zone-details"); ns.UI.detail.Close()
    ns.UI.Open("route"); ctx.advance(0.2); ctx.capture("guide-zone-route"); ns.UI.window.Close()
    ns.UI.hud.tick.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("guide-zone-done")
    -- At the door, and inside.
    E.trip.there, E.trip.near = true, nil; ns.UI.Refresh(); ctx.advance(0.1); ctx.capture("guide-enter")
    ns.UI.Details(); ctx.advance(0.2); ctx.capture("guide-enter-details"); ns.UI.detail.Close()
    ns.UI.hud.tick.buttons[1]:Click(); ctx.advance(0.2); ctx.capture("guide-entered")
    local steps = stop.steps
    stop.key, stop.place = "p", { key = "p", name = "Rabine Saturna", map = 1450, at = ns.Travel.ToWorld(1450, 0.517, 0.451) }
    stop.steps, stop.legs, E.trip, W.at = { { id = "h", type = "Pick Up", ref = 5527, needs = {}, text = "", same = "h", place = stop.place } }, {}, nil, "p"
    ns.UI.Refresh(); ctx.advance(0.1); ctx.capture("guide-hidden")
    stop.key, stop.place, stop.steps, A.mapName = old[1], old[2], steps, names
    ctx.slash("/aeg settings navigation"); ctx.advance(0.3); ctx.capture("guide-settings")
    held[4866] = true; draw("lbrs", "poison", { { "Kill", 10596 }, { "Work", 4867 }, { "Item", 12562 } })
end)
