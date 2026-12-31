local ct = ...
-- A virtual player: starts anywhere, follows the tracker and its waypoint, and does each action the way the game reports it.
-- It never clicks Done and never opens the route. What it measures is what a player would call a good guide:
-- the waypoint ends at the person, the tracker goes on by itself, nobody at hand is walked past, and the route ends.
local STARTS = {
    { "beside a quest giver in Ironforge", 1455, 0.40, 0.50 },
    { "between two quest givers in Ironforge", 1455, 0.35, 0.55 },
    { "at the camp in the Burning Steppes", 1428, 0.80, 0.60 },
    { "at the other end of the Burning Steppes", 1428, 0.15, 0.30 },
    { "in Winterspring", 1452, 0.60, 0.38 },
    { "in Stormwind, with nothing nearby", 1453, 0.60, 0.60 },
    -- Later on the route, from where the time of one test reaches the end.
    { "with every quest in the log, before the dungeon", 1428, 0.80, 0.60, later = true },
    { "after the dungeon, back in Ironforge", 1455, 0.30, 0.60, later = true, run = true },
}
local CLOSE, WAIT, LIMIT = 60, 12, 24 -- yards, seconds for the tracker to go on, actions for the whole route

local function world(ctx, start)
    local ns = ctx.ns
    local A, T = ns.Adapter, ns.Travel
    local w = { at = T.ToWorld(start[2], start[3], start[4]), log = {}, ready = {}, done = {}, bags = {}, marks = {} }
    if start.later then w.done[1005], w.done[1003], w.log[1001], w.log[1002], w.log[1006] = true, true, true, true, true end
    if start.run then w.marks["40"], w.bags[5001], w.done[1006], w.log[1006] = true, 3, true, nil end
    A.position = function() return not w.inside and w.at or nil end
    A.instance = function() return w.inside and w.inside.map end
    A.faction = function() return "Alliance" end
    A.class = function() return "MAGE" end
    A.level = function() return 60 end
    A.busy = function() return false end
    A.reputation = function() return 20000 end
    A.questDone = function(id) return w.done[id] == true end
    A.onQuest = function(id) return w.log[id] == true end
    A.questReady = function(id) return w.ready[id] == true end
    A.questLog = function() local n = 0; for _ in pairs(w.log) do n = n + 1 end; return { have = n, max = 40 } end
    A.questName = function(id) return "Quest " .. id end
    A.npcName = function(id) return "Boss " .. id end
    A.itemName = function(id) return "Item " .. id end
    A.itemCount = function(id) return w.bags[id] or 0 end
    A.inBags = A.itemCount
    A.zones = function() return { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 } end
    Attune_DB.toons[A.attuneKeys()[1]] = { done = w.marks }
    ns.Nav.Set = function(_, t)
        assert(type(t[2]) == "string" and t[2]:find("%a") and not t[2]:find("[?|{}]"), "a waypoint without a proper text: " .. tostring(t[2]))
        w.pin = T.ToWorld(t[3], t[4], t[5]); return { kind = "native" }
    end
    ns.Engine.zones, ns.Engine.goals = nil, nil
    ns.Engine.Refresh("test"); ctx.advance(3)
    ns.Intro.Stop()
    return ns, w
end

-- What the game does and says when the player does this step.
local function act(ctx, w, step)
    local kind, id = step.type, step.ref
    if kind == "Pick Up" then w.log[id] = true; if not pcall(ctx.fire, "QUEST_ACCEPTED", id) then ctx.fire("QUEST_ACCEPTED", 1, id) end -- Classic Era also gives the line in the log
    elseif kind == "Work" then w.ready[id] = true; ctx.fire("UNIT_QUEST_LOG_CHANGED", "player")
    elseif kind == "Turn In" or kind == "Quest" then w.log[id], w.ready[id], w.done[id] = nil, nil, true; ctx.fire("QUEST_TURNED_IN", id, 0, 0)
    elseif kind == "Item" or step.goods then w.bags[id] = step.count; ctx.fire("BAG_UPDATE_DELAYED")
    elseif kind == "Kill" then w.marks[step.id:match("%d+$") or step.id] = true; w.marks[step.id] = true -- Attune marks it, without an event
    else error("the virtual player does not know how to do " .. kind) end
end

for _, start in ipairs(STARTS) do
    ct.test("a virtual player follows the tracker " .. start[1], { failOnError = true }, function(ctx)
        local ns, w = world(ctx, start)
        local E, W, T, R, U = ns.Engine, ns.Words, ns.Travel, ns.Route, ns.UI
        local acts, moves, slowest, spent, story = 0, 0, 0, 0, {}
        local function wait(secs)
            spent = spent + secs
            ctx.advance(secs)
        end
        while acts + moves < LIMIT * 2 and spent < 125 do
            local stop = E.route and E.route.stops[1]
            if not stop then break end
            local step = U.Current()
            local tale = table.concat(story, " > ")
            -- Someone with a quest that is on the route stands right here, and there is room: nobody walks away from them.
            if not w.inside then
                local leaves = T.Distance(w.at, stop.place.at) > CLOSE
                for i = 2, leaves and #E.route.stops or 0 do
                    local other = E.route.stops[i]
                    for _, s in ipairs(other.steps) do
                        local ready = s.type == "Pick Up" and not other.place.instance and T.Distance(w.at, other.place.at) < CLOSE
                        for _, n in ipairs(s.needs) do ready = ready and E.done[n] == true end
                        ctx.ok(not ready, "walks past " .. tostring(other.place.name) .. " after " .. tale)
                    end
                end
            end
            if w.inside and not (stop.place.instance and stop.place.instance.map == w.inside.map) then
                w.at, w.inside = w.inside.at, nil -- out of the door again
                ctx.fire("PLAYER_ENTERING_WORLD", false, false); wait(4); moves = moves + 1; story[#story + 1] = w.inside and "in" or "out"
            elseif stop.place.instance and not w.inside and T.Distance(w.at, stop.place.at) <= CLOSE then
                w.inside = stop.place.instance
                ctx.fire("PLAYER_ENTERING_WORLD", false, false); wait(4); moves = moves + 1; story[#story + 1] = w.inside and "in" or "out"
            elseif not w.inside and (not step or step.way or step.ride or T.Distance(w.at, stop.place.at) > CLOSE) then
                -- On the way: to the waypoint, or to where the ride of this leg ends.
                local trip = E.trip
                local leg = trip and trip.legs[trip.now]
                if leg and leg.kind == "walk" and leg.secs > 10 then ctx.ok(w.pin, "a walk without a waypoint after " .. tale) end
                local to = w.pin and T.Distance(w.at, w.pin) > 5 and w.pin or leg and leg.at
                ctx.ok(to ~= nil, "nothing shows the way after " .. tale)
                w.at = { unpack(to) }; wait(5.5); moves = moves + 1; story[#story + 1] = "go to " .. tostring(stop.place.name) .. " " .. (leg and leg.kind or "-") .. " " .. (stop.steps[1].type .. " " .. tostring(stop.steps[1].ref))
            else
                ctx.ok(step ~= nil, "the tracker names no action after " .. tale)
                if not w.inside then
                    ctx.ok(T.Distance(w.at, step.place.at) <= CLOSE, W.Do(step) .. " is not where the tracker led")
                    ctx.eq(U.hud.now:IsShown() and U.hud.now:GetText() ~= nil or U.hud.title:IsShown(), true)
                end
                act(ctx, w, step); acts = acts + 1
                story[#story + 1] = step.type .. " " .. tostring(step.ref)
                local waited = 0
                while waited < WAIT and not (E.done[step.id] and U.Current() ~= step) do wait(0.5); waited = waited + 0.5 end
                ctx.ok(waited < WAIT, "the tracker does not go on after " .. table.concat(story, " > "))
                slowest = math.max(slowest, waited)
                wait(1) -- the new plan
            end
        end
        local tale = table.concat(story, " > ")
        if start.later then
            ctx.eq(E.route.stops[1], nil, "the route does not end: " .. tale)
            for _, id in ipairs({ 1001, 1002, 1003, 1005, 1006 }) do ctx.ok(w.done[id], "never handed in: " .. id .. " after " .. tale) end
        else ctx.ok(acts >= 6, "only " .. acts .. " actions: " .. tale) end
        ctx.ok(slowest <= 6, "the tracker took " .. slowest .. " seconds")
        print(("virtual player %s: %d actions, %d moves, slowest %.1f s: %s"):format(start[1], acts, moves, slowest, tale))
    end)
end
