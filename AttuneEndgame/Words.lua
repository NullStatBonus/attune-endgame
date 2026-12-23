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

-- The dungeons and raids a stop is for, or only those of one of its steps.
function W.Goals(stop, step)
    local out, keys = {}, step and stop.serves and stop.serves[step.same] or stop.goals
    for _, e in ipairs(ns.Instances) do if keys[e.key] then out[#out + 1] = W.Goal(e) end end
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
function W.Gate(step)
    if step.type == "Level" then return L["Level %d. You are level %d."]:format(step.ref or 0, A.level() or 0) end
    if step.type == "Rep" then
        local have = A.reputation(tonumber(step.where))
        return have and L["%s: %d of %d reputation"]:format(step.text, have, step.ref or 0) or step.text
    end
    return W.Step(step)
end

function W.Leg(leg)
    local to = leg.name or "?"
    if leg.kind == "wait" then return L["Wait %s for %s. Still faster than travelling."]:format(W.Time(leg.secs), leg.tool or to) end
    if leg.kind == "teleport" then return L["Use %s to %s"]:format(leg.tool or L["your teleport"], to) end
    if leg.kind == "fly" then return L["Fly to %s"]:format(to) end
    if leg.kind == "boat" then return L["Take the boat to %s"]:format(to) end
    if leg.kind == "zeppelin" then return L["Take the zeppelin to %s"]:format(to) end
    if leg.kind == "tram" then return L["Take the tram to %s"]:format(to) end
    if leg.to == "fly" then return L["Go to the flight master at %s"]:format(to) end
    if leg.to == "boat" then return L["Go to the boat dock at %s"]:format(to) end
    if leg.to == "zeppelin" then return L["Go to the zeppelin tower at %s"]:format(to) end
    if leg.to == "tram" then return L["Go to the tram in %s"]:format(to) end
    return L["Go to %s"]:format(to)
end

function W.Place(stop)
    local p = stop.place
    return p.zone or p.map and A.mapName(p.map) or p.name
end

-- The zone, with coordinates when the spot is exact.
function W.Where(stop)
    local p = stop.place
    if p.instance or stop.approximate or p.approximate or not p.at then return W.Place(stop) end
    local map, x, y = ns.Travel.ToMap(p.at, p.map)
    return map and L["%s (%.0f, %.0f)"]:format(W.Place(stop), x * 100, y * 100) or W.Place(stop)
end

-- "For: <goals>". nil for a whole stop that is the run of that one goal itself.
function W.For(stop, step)
    local goals = W.Goals(stop, step)
    if goals ~= "" and (step or goals ~= stop.place.name) then return L["For: %s"]:format(goals) end
end

function W.Title(stop)
    if stop.place.instance then return L["Run %s"]:format(stop.place.name) end
    if #stop.steps == 1 then return W.Step(stop.steps[1]) end
    local take, give = 0, 0
    for _, s in ipairs(stop.steps) do
        if s.type == "Pick Up" or s.type == "Quest" then take = take + 1 elseif s.type == "Turn In" then give = give + 1 end
    end
    if take == #stop.steps then return L["Take %d quests from %s"]:format(take, stop.place.name) end
    if give == #stop.steps then return L["Hand in %d quests to %s"]:format(give, stop.place.name) end
    return L["%d tasks at %s"]:format(#stop.steps, stop.place.name)
end

-- The numbered instructions of a stop: how to get there, then what to do.
-- Second: { [number] = "For: <goals>" } when the steps of a stop serve different goals.
function W.Lines(stop)
    if stop.lines then return stop.lines, {} end
    local out, whom = {}, {}
    for _, leg in ipairs(stop.legs or {}) do if leg.secs >= 5 then out[#out + 1] = W.Leg(leg) end end
    if stop.approximate and not stop.place.instance then out[#out + 1] = L["The arrow points to the area, not the exact spot"] end
    for _, s in ipairs(stop.steps) do
        out[#out + 1] = W.Step(s)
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
