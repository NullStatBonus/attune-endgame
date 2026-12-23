-- Reads Attune's chains while the game runs. Nothing of Attune's is stored or shipped here.
-- Plain Lua: Attune's tables and every game answer come in through `o`.
local _, ns = ...
local C = {}
ns.Chains = C

local CLASS = { DRUID = 1, HUNTER = 2, MAGE = 3, PALADIN = 4, PRIEST = 5, ROGUE = 6, SHAMAN = 7, WARLOCK = 8, WARRIOR = 9 }
-- Attune's locale table reports a Lua error for a key it lacks, so look without asking it.
function C.Word(lang, key)
    local word = type(lang) == "table" and rawget(lang, key)
    return type(word) == "string" and word or key
end
local QUEST = { Quest = true, ["Pick Up"] = true, ["Turn In"] = true }
local GATE = { Level = true, Rep = true, Prof = true, Stat = true }
C.QUEST, C.GATE = QUEST, GATE

-- Why Attune's data cannot be used, or nil.
function C.Problem(data, lang)
    if type(data) ~= "table" then return "missing" end
    if type(lang) ~= "table" or type(data.attunes) ~= "table" or type(data.steps) ~= "table"
        or type(data.questGivers) ~= "table" then return "changed" end
    local s = data.steps[1]
    if type(s) ~= "table" or s.ID_ATTUNE == nil or s.ID == nil or s.TYPE == nil then return "changed" end
end

local function follows(text)
    local out, any = {}, tostring(text or "0"):find("|", 1, true) ~= nil
    for id in tostring(text or "0"):gmatch("%d+") do if id ~= "0" then out[#out + 1] = id end end
    return out, any
end

-- The Attune chain ids of one entry for this character.
function C.Ids(entry, faction, class)
    if entry.classSets then
        local c, out = CLASS[class or ""], {}
        for part = 1, c and 4 or 0 do out[part] = "6" .. c .. part .. (faction == "Horde" and 2 or 1) end
        return out
    end
    local id = entry.attune and entry.attune[faction]
    return id and { id } or {}
end

-- o: data, lang, faction, class, entries, zones = { [localized zone name] = uiMapID }, places, entrances = { [instance map] = point }
-- Returns goals = { { key, entry, steps = { id = step }, order = { step, ... } } } with every step placed.
function C.Read(o)
    local T, byAttune, byName = ns.Travel, {}, {}
    for _, s in ipairs(o.data.steps) do
        local id = tostring(s.ID_ATTUNE)
        byAttune[id] = byAttune[id] or {}
        table.insert(byAttune[id], s)
    end
    for _, e in ipairs(o.entries) do
        if e.map or e.zone then byName[C.Word(o.lang, e.name)] = e end
    end
    local side = {}
    for _, a in ipairs(o.data.attunes) do side[tostring(a.ID)] = a.FACTION end
    local places = {}
    for name, at in pairs(o.places or {}) do places[C.Word(o.lang, name)] = at end

    local function place(step, giver)
        local inside = byName[step.where]
        if inside then
            local at = o.entrances and o.entrances[inside.map] or inside.at
            return { key = "in:" .. inside.key, at = at or inside.zone and T.Centre(inside.zone), name = step.where,
                instance = inside, approximate = not at }
        end
        local zone = o.zones[step.where]
        local pinned = giver and (not zone or giver[1] == zone)
        if pinned and (QUEST[step.type] or step.type == "Interact") then
            local at = T.ToWorld(giver[1], giver[2] / 100, giver[3] / 100)
            if at then
                return { key = ("%d:%.1f:%.1f"):format(giver[1], giver[2], giver[3]), at = at, name = giver[4], zone = step.where,
                    map = giver[1], approximate = step.type == "Turn In" }
            end
        end
        if places[step.where] then return { key = "at:" .. step.where, at = places[step.where], name = step.where } end
        if zone and T.Centre(zone) then
            return { key = "zone:" .. zone, at = T.Centre(zone), name = step.where, map = zone, approximate = true }
        end
    end

    local goals = {}
    for _, entry in ipairs(o.entries) do
        if o.pause then o.pause() end
        local goal = { key = entry.key, entry = entry, steps = {}, order = {} }
        for _, attune in ipairs(C.Ids(entry, o.faction, o.class)) do
            -- Attune names the faction of a chain. Never follow the other side's.
            local mine = side[attune] == nil or side[attune] == "Both" or side[attune] == o.faction
            if not mine and o.log then o.log("FAILED: chain %s is for the other faction", attune) end
            for _, s in ipairs(mine and byAttune[attune] or {}) do
                local needs, any = follows(s.FOLLOWS)
                for i, id in ipairs(needs) do needs[i] = attune .. "-" .. id end
                local step = { id = attune .. "-" .. s.ID, attune = attune, type = s.TYPE, text = s.STEP, needs = needs, any = any,
                    ref = tonumber(tostring(s.ID_WOWHEAD or ""):match("%d+")), where = s.LOCATION, count = s.COUNT or 1,
                    group = s.MARKER, order = tonumber(s.STAGE) or 0, offset = s.OFFSET,
                    -- Can be done at any time, so it says nothing about the steps before it.
                    loose = s.ANYTIME == true or s.TYPE == "Gold" }
                step.same = step.type .. ":" .. tostring(step.ref) .. ":" .. (GATE[step.type] and tostring(step.where) or "")
                if step.type == "Click" or step.type == "Attune" then step.same = step.id end
                if step.type ~= "Spacer" and step.type ~= "End" and not GATE[step.type] then
                    step.place = place(step, o.data.questGivers[step.ref])
                end
                goal.steps[step.id] = step
                goal.order[#goal.order + 1] = step
            end
        end
        table.sort(goal.order, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return a.id < b.id
        end)
        goals[#goals + 1] = goal
    end
    return goals
end

-- Marks finished steps. ask(step) answers from the game and from Attune; true means done.
-- A finished step proves the steps it needs, except through an either-or.
function C.Finished(goals, ask, pause)
    local done = {}
    for _, goal in ipairs(goals) do
        if pause then pause() end
        local function prove(id)
            local step = goal.steps[id]
            if not step or done[id] then return end
            done[id] = true
            if not step.any and not step.loose then for _, need in ipairs(step.needs) do prove(need) end end
        end
        for _, step in ipairs(goal.order) do
            if step.type ~= "Spacer" and step.type ~= "End" and not done[step.id] and ask(step) then prove(step.id) end
        end
    end
    return done
end

-- Whether everything a step needs is done. Spacers are Attune's drawing lines: they pass the question on.
function C.Ready(goal, step, done)
    if #step.needs == 0 then return true end
    local met = 0
    for _, id in ipairs(step.needs) do
        local need = goal.steps[id]
        local ok = not need or done[id] or (need.type == "Spacer" or need.type == "End") and C.Ready(goal, need, done)
        if ok then
            if step.any then return true end
            met = met + 1
        end
    end
    return met == #step.needs
end

-- The unfinished steps that still lead to the end. When one way of an either-or is done, the other ways drop out.
function C.Wanted(goal, done)
    if not goal.ends then
        local needed = {}
        goal.ends = {}
        for _, step in ipairs(goal.order) do for _, id in ipairs(step.needs) do needed[id] = true end end
        for _, step in ipairs(goal.order) do if not needed[step.id] then goal.ends[#goal.ends + 1] = step.id end end
    end
    local want = {}
    local function walk(id)
        local step = goal.steps[id]
        if not step or want[id] or done[id] then return end
        want[id] = true
        if step.any and C.Ready(goal, step, done) then return end
        for _, need in ipairs(step.needs) do walk(need) end
    end
    for _, id in ipairs(goal.ends) do walk(id) end
    return want
end

-- True once the chain's last step has all it needs. A chain with no steps is never "done".
function C.Complete(goal, done)
    local any = false
    for _, step in ipairs(goal.order) do
        if step.type == "End" then
            any = true
            if not C.Ready(goal, step, done) then return false end
        end
    end
    return any
end
