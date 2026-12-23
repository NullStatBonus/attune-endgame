-- Turns the plan into sentences.
local _, ns = ...
local L, A = ns.L, ns.Adapter
local W = {}
ns.Words = W

function W.Time(secs)
    local m = math.max(1, math.floor(secs / 60 + 0.5))
    if m < 60 then return L["%d min"]:format(m) end
    if m % 60 == 0 then return L["%d h"]:format(m / 60) end
    return L["%d h %d min"]:format(math.floor(m / 60), m % 60)
end

function W.Goal(entry)
    local _, lang = A.attune()
    return ns.Chains.Word(lang, entry.title or entry.name)
end

-- The dungeons and raids a stop is for, or only those of one of its steps. class: only goals of that class.
function W.Goals(stop, step, class)
    local out, keys = {}, step and stop.serves and stop.serves[step.same] or stop.goals
    for _, e in ipairs(ns.Instances) do if keys[e.key] and (not class or ns.Chains.Class(e) == class) then out[#out + 1] = W.Goal(e) end end
    return table.concat(out, ", ")
end

local function npc(id)
    local _, lang = A.attune()
    local key = "N1_" .. id
    local known = ns.Chains.Word(lang, key)
    return known ~= key and known or A.npcName(id)
end

function W.Step(step)
    local kind, ref = step.type, step.ref
    if ns.Chains.QUEST[kind] then
        local quest = ref and A.questName(ref) or L["a quest"]
        if kind == "Pick Up" then return L["Accept %s"]:format(quest) end
        if kind == "Turn In" then return L["Hand in %s"]:format(quest) end
        if kind == "Work" then return L["Do the objectives of %s"]:format(quest) end
        return L["Complete %s"]:format(quest)
    end
    if kind == "Item" then
        return L["Collect %s (%d of %d)"]:format(ref and A.itemName(ref) or L["an item"], math.min(ref and A.itemCount(ref) or 0, step.count), step.count)
    end
    if kind == "Kill" then return L["Defeat %s"]:format(ref and npc(ref) or L["the target"]) end
    if kind == "Interact" then return L["Speak with %s"]:format(ref and npc(ref) or L["the contact"]) end
    if kind == "Click" then return L["Use %s"]:format(step.text ~= "" and step.text or L["the object"]) end
    if kind == "Attune" then return L["Finish the part before this one"] end
    return step.text ~= "" and step.text or kind
end

-- A step that waits on a level, a reputation or something else the route cannot walk to.
-- goal: names the quest that waits, when there is one.
function W.Gate(step, goal)
    if step.shut then return L["%s is only for the other faction. Please report this quest."]:format(A.questName(step.ref) or tostring(step.ref)) end
    local text
    if step.type == "Level" then text = L["Level %d. You are level %d."]:format(step.ref or 0, A.level() or 0)
    elseif step.type == "Rep" then
        local id = tonumber(step.where)
        local have, name = A.reputation(id), step.text ~= "" and step.text or A.factionName(id) or L["a faction"]
        text = have and L["%s: %d of %d reputation"]:format(name, have, step.ref or 0) or L["%s: your reputation is not known"]:format(name)
    else return W.Step(step) end
    local quest = step.quest
    for _, s in ipairs(not quest and goal and goal.order or {}) do
        for _, id in ipairs(s.needs) do if id == step.id and ns.Chains.QUEST[s.type] then quest = quest or s.ref end end
    end
    local name = quest and A.questName(quest)
    return name and L["%s needs: %s"]:format(name, text) or text
end

function W.Leg(leg)
    local to = leg.name or "?"
    if leg.kind == "wait" then return L["Wait %s for %s. Still faster than travelling."]:format(W.Time(leg.secs), leg.tool or to) end
    if leg.kind == "teleport" then return L["Use %s to %s"]:format(leg.tool or L["your teleport"], to) end
    if leg.kind == "fly" then return L["Fly to %s"]:format(to) end
    if leg.kind == "boat" then return L["Take the boat to %s"]:format(to) end
    if leg.kind == "zeppelin" then return L["Take the zeppelin to %s"]:format(to) end
    if leg.kind == "tram" then return L["Take the tram to %s"]:format(to) end
    if leg.to == "fly" then
        -- Zones overlap, so take the one in the flight point's own name.
        local zone = ns.Engine.zones and ns.Engine.zones[to:match(", (.+)$") or to]
        local x, y
        if zone and leg.at then x, y = select(2, ns.Travel.ToMap(leg.at, zone)) end
        if x then return L["Go to the flight master at %s (%.0f, %.0f)"]:format(to, x * 100, y * 100) end
        return L["Go to the flight master at %s"]:format(to)
    end
    if leg.to == "boat" then return L["Go to the boat dock at %s"]:format(to) end
    if leg.to == "zeppelin" then return L["Go to the zeppelin tower at %s"]:format(to) end
    if leg.to == "tram" then return L["Go to the tram in %s"]:format(to) end
    return L["Go to %s"]:format(to)
end

function W.Place(stop)
    local p = stop.place
    if not (p.zone or p.map or p.name) and p.at then p.map = ns.Travel.ToMap(p.at) end
    return p.zone or p.map and A.mapName(p.map) or p.name or "?"
end

-- The zone, with coordinates when the spot is exact.
function W.Where(stop)
    local p = stop.place
    if p.instance or stop.approximate or p.approximate or not p.at then return W.Place(stop) end
    local map, x, y = ns.Travel.ToMap(p.at, p.map)
    return map and L["%s (%.0f, %.0f)"]:format(W.Place(stop), x * 100, y * 100) or W.Place(stop)
end

-- A hand-in with an unknown person falls back to the place of the quest giver. Never name the giver as the one to hand in to.
local function doubt(step) return step.unsure or step.type == "Turn In" and step.place and step.place.unsure end
function W.Name(stop)
    for _, s in ipairs(stop.steps) do if not doubt(s) then return stop.place.name end end
    if #stop.steps == 0 then return stop.place.name end
end

-- The walk to the person or place of the stop, with the zone and coordinates unless brief.
function W.Go(stop, leg, brief)
    if stop.place.instance then return W.Leg(leg) end
    local name = W.Name(stop)
    if name and (brief or name == W.Place(stop)) then return W.Leg(leg) end
    return name and L["Go to %s in %s"]:format(name, W.Where(stop)) or L["Go to %s"]:format(W.Where(stop))
end

-- What a stop or a step is for, the most important first: "Attunement: Onyxia's Lair · Dungeon quests: Blackrock Depths".
-- nil for a whole stop that is the run of that one goal itself.
local FOR = { L["Attunement: %s"], L["Dungeon quests: %s"], L["Raid quests and extras: %s"] }
function W.For(stop, step)
    if not step and W.Goals(stop) == stop.place.name then return end
    local out
    for class, text in ipairs(FOR) do
        local goals = W.Goals(stop, step, class)
        if goals ~= "" then out = out and L["%s · %s"]:format(out, text:format(goals)) or text:format(goals) end
    end
    return out
end

-- The warning for a session that needs more quests than the log holds, or nil.
function W.Full(route)
    local stop, log = route.over, route.log
    if stop then
        return L["Stop %d brings your quest log to %d quests. It holds %d. Drop or hand in %d first."]:format(stop.number, route.peak, log.max, route.peak - log.max)
    end
end

function W.Title(stop)
    if stop.place.instance then return L["Run %s"]:format(stop.place.name) end
    if #stop.steps == 1 then return W.Step(stop.steps[1]) end
    local take, give = 0, 0
    for _, s in ipairs(stop.steps) do
        if s.type == "Pick Up" or s.type == "Quest" then take = take + 1 elseif s.type == "Turn In" then give = give + 1 end
    end
    if take == #stop.steps then return L["Take %d quests from %s"]:format(take, W.Name(stop) or W.Place(stop)) end
    if give == #stop.steps then return L["Hand in %d quests to %s"]:format(give, W.Name(stop) or W.Place(stop)) end
    return L["%d tasks at %s"]:format(#stop.steps, W.Name(stop) or W.Place(stop))
end

-- The numbered instructions of a stop: how to get there, then what to do.
-- Second: { [number] = "For: <goals>" } when the steps of a stop serve different goals.
-- brief: without the places, for the tracker, which shows the place on a line of its own.
function W.Lines(stop, brief)
    if stop.lines then return stop.lines, {} end
    local out, whom = {}, {}
    local legs = stop.legs or {}
    -- Once the player has arrived, the walk only comes back when they really leave: no flipping at the edge.
    if stop.number == 1 and #legs == 1 then
        if legs[1].secs < 5 then W.at = stop.key elseif legs[1].secs > 20 and W.at == stop.key then W.at = nil end
    end
    for i, leg in ipairs(legs) do
        if leg.secs >= 5 and not (#legs == 1 and stop.number == 1 and W.at == stop.key) then out[#out + 1] = i == #legs and leg.kind == "walk" and W.Go(stop, leg, brief) or W.Leg(leg) end
    end
    if stop.approximate and not stop.place.instance then out[#out + 1] = L["The arrow points to the area, not the exact spot"] end
    for _, s in ipairs(stop.steps) do
        out[#out + 1] = W.Step(s)
        -- Every step names its own person and place, whatever the line above leads to.
        local own = { place = s.place }
        if not brief and s.place and not s.place.instance and s.type ~= "Work" and not doubt(s) and s.place.name ~= W.Place(own) then
            out[#out] = (s.type == "Interact" or not s.place.name) and L["%s in %s"]:format(out[#out], W.Where(own))
                or L["%s: %s in %s"]:format(out[#out], s.place.name, W.Where(own))
        end
        if not brief and s.lead and A.questDone(s.lead.ref) == false then
            local from = { place = s.lead.place }
            out[#out] = L["%s. If it is not offered, first do %s: %s"]:format(out[#out], A.questName(s.lead.ref) or tostring(s.lead.ref),
                s.lead.place and (s.lead.place.name and L["%s in %s"]:format(s.lead.place.name, W.Where(from)) or W.Where(from)) or "?")
        end
        if s.unsure or s.place and s.place.unsure then out[#out] = L["%s. The exact place is not known. Check your quest log."]:format(out[#out]) end
        if (stop.goalCount or 1) > 1 then whom[#out] = W.For(stop, s) end
    end
    return out, whom
end

-- What a dungeon run needs: quests to collect, things to bring, and the tasks inside.
function W.Sheet(route, stop)
    local E, sheet, seen = ns.Engine, { collect = {}, bring = {}, run = {}, missed = 0, got = 0 }, {}
    local function number(step)
        for i, s in ipairs(route.stops) do for _, id in ipairs(s.ids or {}) do if id == step.id then return i end end end
    end
    for _, goal in ipairs(E.active or {}) do
        local function before(step)
            for _, id in ipairs(step.needs) do
                local need = goal.steps[id]
                if need and not seen[id] then
                    seen[id] = true
                    local outside = not (need.place and need.place.key == stop.key)
                    if outside and (need.type == "Pick Up" or need.type == "Item") and not seen[need.same] then
                        seen[need.same] = true
                        local done, at = E.done[need.id], number(need)
                        local list = need.type == "Item" and sheet.bring or sheet.collect
                        list[#list + 1] = { step = need, done = done, stop = at }
                        if list == sheet.collect then
                            if done then sheet.got = sheet.got + 1 elseif not at or at > stop.number then sheet.missed = sheet.missed + 1 end
                        end
                    end
                    before(need)
                end
            end
        end
        for _, step in ipairs(goal.order) do
            if step.place and step.place.key == stop.key and not E.done[step.id] and not seen[step.same] then
                seen[step.same] = true
                sheet.run[#sheet.run + 1] = step
                before(step)
            end
        end
    end
    return sheet
end
