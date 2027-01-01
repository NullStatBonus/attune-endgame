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
local QUEST = { Quest = true, ["Pick Up"] = true, ["Turn In"] = true, Work = true }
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

-- What a goal is for, in the order the route serves it: 1 opens a dungeon or raid, 2 dungeon quests, 3 raid quests and extras.
-- The need decides, not the place: a step inside a dungeon is class 1 when an attunement chain has it.
function C.Class(entry)
    if entry.kind == "key" or entry.kind == "raid" then return 1 end
    return (entry.kind == "dungeon" or entry.weekly or entry.gear) and 2 or 3
end

-- The weekly dungeon quest in the shape of Attune's rows. quest: this week's, or 0 while it is not known.
local function weekly(attune, quest, lang, zone)
    local out, items = {}, {}
    local function row(id, kind, ref, follows, where) out[#out + 1] = { ID_ATTUNE = attune, ID = id, TYPE = kind, STEP = "", ID_WOWHEAD = ref, FOLLOWS = follows, STAGE = #out + 1, LOCATION = where } end
    row(1, "Pick Up", quest, "0", zone)
    for _, week in ipairs(ns.Weekly) do
        if week.quest == quest then
            for i, item in ipairs(week.items) do items[i] = 1 + i; row(1 + i, "Item", item[1], "1", C.Word(lang, item[2])) end
            row(8, "Turn In", quest, table.concat(items, ","), zone)
            row(9, "End", nil, "8")
        end
    end
    return out
end

-- o: data, lang, faction, class, entries, zones = { [localized zone name] = uiMapID }, places, entrances = { [instance map] = point },
--    market = the place of an auction house, for crafted and bought items, bank = the place of a bank, for quest items that were left there,
--    shut = { [quest] = true } that this character is not offered, earn = { [faction id] = true } to earn on the route,
--    weekly = this week's dungeon quest, or nil while it is not known, gear = rows for the runs added for gear, see ns.Gear.Rows
--    quests = ns.Quests, handins = { [quest] = point } learned from the player's own hand-ins
-- Returns goals = { { key, entry, steps = { id = step }, order = { step, ... } } } with every step placed.
function C.Read(o)
    local T, byAttune, byName = ns.Travel, {}, {}
    for _, s in ipairs(o.data.steps) do
        local id = tostring(s.ID_ATTUNE)
        byAttune[id] = byAttune[id] or {}
        table.insert(byAttune[id], s)
    end
    for _, s in ipairs(o.gear or {}) do byAttune.gear = byAttune.gear or {}; table.insert(byAttune.gear, s) end
    for _, e in ipairs(o.entries) do
        if e.map or e.zone then byName[C.Word(o.lang, e.name)] = e end
    end
    local side = {}
    for _, a in ipairs(o.data.attunes) do side[tostring(a.ID)] = a.FACTION end
    local places = {}
    for name, at in pairs(o.places or {}) do places[C.Word(o.lang, name)] = at end

    local quests, inName = o.quests or {}, {}
    for _, e in ipairs(o.entries) do if e.map or e.zone then inName[e.name] = e end end
    local function within(e)
        local seen = o.entrances and o.entrances[e.map]
        local at = seen or e.at
        return { key = "in:" .. e.key, at = at or e.zone and T.Centre(e.zone), name = C.Word(o.lang, e.name), instance = e, approximate = not at or not seen and e.near or false }
    end
    -- Zones overlap at their edges: Attune's word for the zone of a point, when the point is in it.
    local function within_zone(at, zone)
        local z = o.zones[zone] and ns.TravelData.zones[o.zones[zone]]
        return z and z[1] == at[1] and at[2] >= z[2] and at[2] <= z[4] and at[3] >= z[3] and at[3] <= z[5] and o.zones[zone] or nil
    end
    local zoneName = {}
    for name, map in pairs(o.zones) do zoneName[map] = name end
    -- One person is one place, also when two sources differ by a few yards.
    local met = {}
    local function person(map, x, y, name, zone)
        -- Some rows of Attune name a map but no spot. A map that is no zone (a dungeon) tells nothing here.
        if type(x) ~= "number" or type(y) ~= "number" then
            local middle = T.Centre(map)
            return middle and { key = "zone:" .. map, at = middle, name = name, map = map, approximate = true, unsure = true }
        end
        local at = T.ToWorld(map, x / 100, y / 100)
        if not at then return end
        local old
        for _, spot in ipairs(name and met[name] or {}) do if T.Distance(spot.at, at) < 250 then old = spot end end
        -- Zones overlap at their edges. Attune's word for the zone wins when the spot is in it.
        local here = within_zone(at, zone)
        if old then
            if here and not old.zone then old.zone, old.map = zone, o.zones[zone] end
            return old
        end
        local spot = { key = ("%d:%.1f:%.1f"):format(map, x, y), at = at, name = name, zone = here and zone or nil, map = here and o.zones[zone] or map }
        if name then met[name] = met[name] or {}; table.insert(met[name], spot) end
        return spot
    end
    local function known(spot, zone)
        if type(spot) == "string" then return inName[spot] and within(inName[spot]) end
        if type(spot) == "table" then return person(spot[1], spot[2], spot[3], spot[4], zone) end
    end
    -- Our own spots first, so that nobody ends up at two places.
    local ids = {}
    for id in pairs(quests) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do for _, spot in ipairs({ quests[id].take or false, quests[id].give or false }) do if type(spot) == "table" then known(spot) end end end
    local function giver(quest, zone)
        local g = o.data.questGivers[quest]
        -- Attune's spot is on a map of its own. That map says more about the person than the zone of the quest does.
        return g and person(g[1], g[2], g[3], g[4], zoneName[g[1]] or zone)
    end
    -- Where a quest is taken, done and handed in. Second and third are nil when unknown or when there is nothing to do.
    local function parts(step)
        local q, inside = quests[step.ref] or {}, byName[step.where]
        local from = giver(step.ref, step.where)
        local own = known(q.take, step.where)
        -- Our own spot for a person wins: Attune's can be from an older map. It may name somebody else who gives the quest too.
        local take = own and (own.instance or not from or from.unsure or from.name == own.name) and own or from or inside and within(inside)
        local give
        if type(q.give) == "number" then give = giver(q.give) else give = known(q.give, step.where) end
        -- The player's own hand-in wins where the data has none, or is clearly somewhere else.
        local learned = o.handins and o.handins[step.ref]
        if learned and not (give and give.at and T.Distance(give.at, learned) < 200) then
            give = nil
            for _, spots in pairs(met) do for _, spot in ipairs(spots) do if T.Distance(spot.at, learned) < 60 then give = spot end end end
            give = give or { key = ("hand:%d"):format(step.ref), at = learned }
        end
        local work
        local out = ns.Needs[step.ref] and ns.Needs[step.ref].fetch -- known to be done outside, whatever Attune says
        local own = type(q.work) == "string" and inName[q.work]
        -- Two dungeons share a map: our own data says which half it is, whatever Attune says.
        if inside and not out and (q.work ~= nil or not quests[step.ref]) then work = within(own and own.map == inside.map and own or inside)
        elseif type(q.work) == "string" then work = known(q.work)
        elseif type(q.work) == "table" then
            local at = T.ToWorld(q.work[1], q.work[2] / 100, q.work[3] / 100)
            work = at and { key = ("do:%d"):format(step.ref), at = at, name = q.work[4], map = q.work[1], approximate = true }
        elseif q.work ~= nil then
            local zone = type(q.work) == "number" and q.work or o.zones[step.where]
            local at = zone and T.Centre(zone) or take and take.at
            work = at and { key = ("do:%d"):format(step.ref), at = at, map = zone, approximate = true, unsure = true }
        end
        if not give and quests[step.ref] and not q.give then
            if work and work.instance then give = work elseif inside then give = within(inside) end
        end
        return take, work, give
    end

    local function place(step, giver)
        local inside, room = byName[step.where], step.type == "Item" and inName[ns.Rooms[step.ref]]
        if inside then return within(room or inside) end
        -- Attune names only the zone for these. The person who also gives a quest is one place, not two.
        local spot = (step.type == "Kill" or step.type == "Interact") and ns.Spots[step.ref]
        if spot then return person(spot[1], spot[2], spot[3], spot[4], step.where) end
        local zone = o.zones[step.where]
        local pinned = giver and type(giver[2]) == "number" and type(giver[3]) == "number" and (not zone or giver[1] == zone)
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

    local closed = {} -- quests that only serve a raid this client's game has not opened, or that this character is not offered
    for ref in pairs(o.shut or {}) do closed[ref] = true end
    for _, entry in ipairs(o.entries) do
        for _, ref in ipairs(entry.open == false and entry.only or {}) do closed[ref] = true end
    end
    local goals, week = {}, "weekly" .. (o.weekly or 0)
    byAttune[week] = weekly(week, o.weekly or 0, o.lang, zoneName[1434])
    for _, entry in ipairs(o.entries) do
        if o.pause then o.pause() end
        local goal = { key = entry.key, entry = entry, steps = {}, order = {} }
        local offers, last = {}, {} -- the first step of every quest, and [quest] = the id of the step that hands it in
        for _, attune in ipairs(entry.weekly and { week } or entry.gear and { "gear" } or C.Ids(entry, o.faction, o.class)) do
            -- Attune names the faction of a chain. Never follow the other side's.
            local mine = side[attune] == nil or side[attune] == "Both" or side[attune] == o.faction
            if not mine and o.log then o.log("FAILED: chain %s is for the other faction", attune) end
            local function read(s)
                local needs, any = follows(s.FOLLOWS)
                for i, id in ipairs(needs) do needs[i] = attune .. "-" .. id end
                local step = { id = attune .. "-" .. s.ID, attune = attune, type = s.TYPE, text = s.STEP, needs = needs, any = any,
                    ref = tonumber(tostring(s.ID_WOWHEAD or ""):match("%d+")), where = s.LOCATION, count = s.COUNT or 1,
                    group = s.MARKER, order = tonumber(s.STAGE) or 0, offset = s.OFFSET, icon = s.ICON,
                    -- Can be done at any time, so it says nothing about the steps before it.
                    loose = s.ANYTIME == true or s.TYPE == "Gold" }
                -- Crafted and bought items need no quest first.
                if step.type == "Item" and ns.Goods[step.ref] and o.market then step.goods, step.loose, step.was, step.needs, step.any = ns.Goods[step.ref], true, not step.any and step.needs or {}, {}, false end
                step.same = step.type .. ":" .. tostring(step.ref) .. ":" .. (GATE[step.type] and tostring(step.where) or "")
                if step.type == "Click" or step.type == "Attune" then step.same = step.id end
                local function add(new) goal.steps[new.id] = new; goal.order[#goal.order + 1] = new end
                if step.type ~= "Spacer" and step.type ~= "End" and not GATE[step.type] then
                    step.place = step.goods and o.market or place(step, o.data.questGivers[step.ref])
                end
                if QUEST[step.type] and step.ref then
                    local q = quests[step.ref] or {}
                    local take, work, give = parts(step)
                    local first = step
                    if step.type == "Pick Up" then step.place, step.spot = take or step.place, work
                    elseif step.type == "Turn In" then
                        if give then step.place = give elseif step.place then step.place.unsure = true end
                    else
                        -- One Attune step can hide three: accept, do, hand in. The last one keeps Attune's id.
                        local from = take or step.place or work or give
                        local to = give or from
                        if work and to and work.key == to.key and not work.instance then work = nil end
                        if from and to and (work or from.key ~= to.key) then
                            local function part(kind, mark, at, wants, any, back)
                                local new = { id = step.id .. mark, attune = attune, type = kind, needs = wants, any = any, ref = step.ref, where = step.where,
                                    count = 1, group = step.group, order = step.order - back, place = at, same = kind .. ":" .. step.ref .. ":", old = step.same }
                                add(new)
                                return new
                            end
                            first = part("Pick Up", "~a", from, step.needs, step.any, 0.2)
                            local before = first
                            if work then before = part("Work", "~b", work, { first.id }, false, 0.1) end
                            step.type, step.needs, step.any, step.place = "Turn In", { before.id }, false, to
                            step.old = step.same -- stops set aside before the quest was split
                            step.same = "Turn In:" .. step.ref .. ":"
                            if not give then step.unsure = true end
                        elseif from then
                            step.place = from
                            step.unsure = not give and quests[step.ref] ~= nil
                        end
                    end
                    -- What the character must have before the quest is offered.
                    if step.type == "Turn In" or step.type == "Quest" then last[step.ref] = last[step.ref] or step.id end
                    if first.type ~= "Turn In" then
                        offers[#offers + 1] = first
                        first.drop, first.item = q.drop, q.item
                        first.lead = q.lead and { ref = q.lead, place = giver(q.lead) or known((quests[q.lead] or {}).take) } or nil
                        first.shut = q.side ~= nil and q.side ~= o.faction
                        if first.shut and o.log then o.log("quest %d is for the other faction", step.ref) end
                        local function gate(kind, ref, where)
                            local new = { id = step.id .. "~" .. kind, attune = attune, type = kind, text = "", needs = {}, any = false, ref = ref, where = where,
                                count = 1, order = step.order - 0.3, loose = true, same = kind .. ":" .. ref .. ":" .. tostring(where), quest = step.ref }
                            add(new)
                            first.also = first.also or {}
                            first.also[#first.also + 1] = new.id
                        end
                        if q.level then gate("Level", q.level) end
                        if q.rep then gate("Rep", q.rep[2], q.rep[1]) end
                    end
                end
                add(step)
            end
            for _, s in ipairs(mine and byAttune[attune] or {}) do read(s) end
            -- Quests for a trade that Attune leaves out. The end of the chain waits for them too.
            for _, ref in ipairs(mine and byAttune[attune] and entry.more or {}) do
                if not closed[ref] and not last[ref] and quests[ref] then
                    read({ ID_ATTUNE = attune, ID = "q" .. ref, TYPE = "Quest", STEP = "", ID_WOWHEAD = ref, FOLLOWS = "0", STAGE = 100 })
                    for _, step in ipairs(goal.order) do
                        if step.type == "End" and step.attune == attune then step.also = step.also or {}; step.also[#step.also + 1] = last[ref] end
                    end
                end
            end
            -- Attune leaves out some quests that must be handed in before another is offered. Add them, and what they need in turn.
            -- Links between chains count too: Scholomance has a quest that only follows one from Blackrock Spire.
            local function needs_it(id, target, seen)
                if id == target then return true end
                local step = goal.steps[id]
                if not step or seen[id] then return false end
                seen[id] = true
                for _, list in ipairs({ step.needs, step.also or {} }) do
                    for _, need in ipairs(list) do if needs_it(need, target, seen) then return true end end
                end
                return false
            end
            local i = 1
            while offers[i] do
                local first = offers[i]
                for _, ref in ipairs((quests[first.ref] or {}).after or {}) do
                    local q = quests[ref]
                    if q and (q.side == nil or q.side == o.faction) then
                        if not last[ref] then read({ ID_ATTUNE = attune, ID = "q" .. ref, TYPE = "Quest", STEP = "", ID_WOWHEAD = ref, FOLLOWS = "0", STAGE = first.order - 1 }) end
                        -- Never both ways round: Attune's own order wins.
                        if last[ref] and not needs_it(last[ref], first.id, {}) then
                            first.also = first.also or {}
                            first.also[#first.also + 1] = last[ref]
                        end
                    end
                end
                i = i + 1
            end
            offers = {}
        end
        if entry.open ~= false then
            local gone = {}
            for _, step in ipairs(goal.order) do if QUEST[step.type] and closed[step.ref] then gone[step.id] = true end end
            C.Cut(goal, gone)
        end
        -- An item with only a zone is where its quest's work is, or on the creature that has to die for it.
        -- With several items for one quest nobody knows which of them is there.
        local items = {}
        for _, step in ipairs(goal.order) do
            for _, id in ipairs(step.type == "Item" and step.needs or {}) do items[id] = (items[id] or 0) + 1 end
        end
        for _, step in ipairs(goal.order) do
            if step.type == "Item" and not step.quest and step.place and step.place.key:find("^zone:") then
                for _, id in ipairs(step.needs) do
                    local need = goal.steps[id]
                    local spot = need and (need.type == "Pick Up" and need.spot or need.type == "Kill" and need.place)
                    if spot and items[id] == 1 and not spot.unsure and not spot.instance and not spot.key:find("^zone:") and within_zone(spot.at, step.where) then
                        step.place = setmetatable({ zone = step.where, map = o.zones[step.where] }, { __index = spot })
                        break
                    end
                end
            end
        end
        C.Provide(goal, quests, o.market, o.bank)
        C.Pass(goal)
        -- A reputation the player wants to earn is a deed at a place, and no longer a gate: the quest for it first, then the rest.
        for i = 1, #goal.order do
            local step = goal.order[i]
            local way = step.type == "Rep" and (o.earn or {})[tonumber(step.where)] and ns.Earn[tonumber(step.where)]
            local at = way and quests[way.quest] and known(quests[way.quest].take)
            if at then
                local camp = {}
                for k, v in pairs(at) do if k ~= "name" then camp[k] = v end end
                local last, level = step.needs, quests[way.quest].level
                if level then
                    local new = { id = step.id .. "~e0", attune = step.attune, type = "Level", text = "", needs = {}, any = false, ref = level, count = 1, extra = true,
                        quest = way.quest, order = step.order - 0.4, same = "Level:" .. level .. ":nil" }
                    goal.steps[new.id] = new; goal.order[#goal.order + 1] = new
                    last = { new.id }
                end
                for n, kind in ipairs { "Pick Up", "Work", "Turn In" } do
                    local new = { id = step.id .. "~e" .. n, attune = step.attune, type = kind, text = "", needs = last, any = false, ref = way.quest, count = 1, extra = true,
                        order = step.order - 0.4 + n / 10, place = kind == "Work" and camp or at, same = kind .. ":" .. way.quest .. ":" }
                    goal.steps[new.id] = new; goal.order[#goal.order + 1] = new
                    last = { new.id }
                end
                -- Loose: the reputation can be there without the quest.
                step.type, step.needs, step.any, step.loose, step.place, step.same = "Earn", last, false, true, camp, "Earn:" .. step.where .. ":" .. step.ref
            end
        end
        table.sort(goal.order, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            return a.id < b.id
        end)
        goal.class = C.Class(entry)
        C.Mark(goal)
        -- Any dungeon may be one of this week's, so whoever enters them with every quest asks first.
        if entry.weekly and not o.weekly and goal.order[1] then
            local all = {}
            for _, e in ipairs(ns.Runnable) do if e.kind == "dungeon" then all["in:" .. e.key] = true end end
            goal.feeds = { [week .. "-1"] = all }
        end
        goals[#goals + 1] = goal
    end
    return goals
end

-- Takes steps out of a goal, and everything that only led to them. What came after them no longer waits for them.
-- gone: { [step id] = true }
function C.Cut(goal, gone)
    if not next(gone) then return end
    local function leading()
        local out = {}
        for _, step in ipairs(goal.order) do
            for _, list in ipairs { step.needs, step.also or {} } do for _, id in ipairs(list) do out[id] = true end end
        end
        return out
    end
    local function keep(list)
        local out = {}
        for _, id in ipairs(list) do if not gone[id] then out[#out + 1] = id end end
        return out
    end
    local before = leading()
    while next(gone) do
        local left = {}
        for _, step in ipairs(goal.order) do if gone[step.id] then goal.steps[step.id] = nil else left[#left + 1] = step end end
        goal.order = left
        for _, step in ipairs(left) do step.needs, step.also = keep(step.needs), step.also and keep(step.also) end
        local now = leading()
        gone = {}
        for _, step in ipairs(left) do if before[step.id] and not now[step.id] then gone[step.id] = true end end
    end
end

-- Puts the errands of a quest before the trip that needs them: its own work where Attune only has accept and hand in,
-- and the items and gold that nothing on the way gives.
-- bank: what a quest handed out and the player has to use is taken from there first, see ns.Guide.
function C.Provide(goal, quests, market, bank)
    local function also(step, id)
        step.also = step.also or {}
        for _, have in ipairs(step.also) do if have == id then return end end
        step.also[#step.also + 1] = id
    end
    local function new(step, mark, more)
        local out = { id = step.id .. mark, attune = step.attune, text = "", needs = {}, any = false, count = 1, order = step.order - 0.3, quest = step.ref }
        for k, v in pairs(more) do out[k] = v end
        goal.steps[out.id] = out; goal.order[#goal.order + 1] = out
        return out
    end
    -- The items are needed on arrival. Steps before it at the same person need them too, or the player goes there twice.
    local function bring(step, id, seen)
        if seen[step.id] then return end
        seen[step.id] = true
        also(step, id)
        for _, list in ipairs({ step.needs, step.also }) do
            for _, need in ipairs(list) do
                local other = goal.steps[need]
                if other and QUEST[other.type] and other.place and step.place and other.place.key == step.place.key then bring(other, id, seen) end
            end
        end
    end
    for i = 1, #goal.order do
        local step = goal.order[i]
        if QUEST[step.type] and step.type ~= "Pick Up" and step.type ~= "Work" then
            local first, spot = nil, quests[step.ref] and quests[step.ref].work
            for _, id in ipairs(step.needs) do
                local need = goal.steps[id]
                if need and need.type == "Pick Up" and need.ref == step.ref then first = need end
            end
            -- Attune's own steps between the two say more than one general step.
            if first and spot and #step.needs == 1 and first.spot then
                local at = first.spot
                local work = new(step, "~b", { type = "Work", ref = step.ref, where = step.where, needs = { first.id }, order = step.order - 0.1, group = step.group, place = at, same = "Work:" .. step.ref .. ":" })
                step.needs = { work.id }
            end
        end
    end
    for i = 1, #goal.order do
        local step = goal.order[i]
        local want = QUEST[step.type] and ns.Needs[step.ref]
        if want then
            if want.fetch and step.type == "Work" then
                local f = want.fetch
                local at = ns.Travel.ToWorld(f[3], f[4] / 100, f[5] / 100)
                local more = new(step, "~f", { type = "Item", quest = step.ref, ref = f[1], count = f[2], needs = step.needs, order = step.order, group = step.group, same = "Item:" .. f[1] .. ":",
                    place = { key = ("do:%d:%d"):format(step.ref, f[1]), at = at, map = f[3], approximate = true } })
                for k = 1, #goal.order do
                    local last = goal.order[k]
                    if last ~= more and last.needs[1] == step.id and #last.needs == 1 then last.needs = { step.id, more.id } end
                end
            end
            for n, item in ipairs(market and want.goods or {}) do
                local id = step.attune .. "-g" .. step.ref .. "~" .. n
                if not goal.steps[id] then
                    new(step, "", { id = id, type = "Item", ref = item[1], count = item[2], goods = ns.Goods[item[1]], loose = true, place = market, same = "Item:" .. item[1] .. ":" })
                end
                -- Whoever has done the work has used them already.
                local worked = step.type == "Turn In" and goal.steps[step.needs[1]]
                if want.late then if step.type == "Turn In" then also(step, id) end
                elseif not (worked and worked.type == "Work") then bring(step, id, {}) end
            end
            if want.gold and (step.type == "Turn In" or step.type == "Quest") then
                also(step, new(step, "~gold", { type = "Gold", ref = want.gold, loose = true, same = "Gold:" .. want.gold .. ":" }).id)
            end
        end
    end
    -- One of several ways: nothing may be moved, or every way would be needed.
    for i = 1, #goal.order do
        local step = goal.order[i]
        for _, id in ipairs(step.any and step.needs or {}) do
            local item = goal.steps[id]
            if item then item.either = true end
            if item and item.was then item.needs, item.was = item.was, nil end
        end
    end
    -- Items that Attune lists between accept and hand in of one quest: have them before the first of the two.
    for i = 1, #goal.order do
        local step = goal.order[i]
        if step.type == "Turn In" and not step.any then
            local goods = {}
            for _, id in ipairs(step.needs) do if goal.steps[id] and goal.steps[id].goods then goods[#goods + 1] = id end end
            if #goods > 0 then
                for _, id in ipairs(goods) do goal.steps[id].quest = goal.steps[id].quest or step.ref end
                for k = 1, #goal.order do
                    local first = goal.order[k]
                    if first.type == "Pick Up" and first.ref == step.ref and first.attune == step.attune then
                        for _, id in ipairs(goods) do bring(first, id, {}) end
                    end
                end
            end
        end
        -- The items no longer lead back to what came before them, so whoever needs them does.
        local seen = {}
        local function back(id)
            local item = goal.steps[id]
            if not item or not item.was or seen[id] then return end
            seen[id] = true
            for _, before in ipairs(item.was) do
                if goal.steps[before] and goal.steps[before].was then back(before) else also(step, before) end
            end
        end
        for _, id in ipairs(step.needs) do back(id) end
    end
    -- Everything between accept and hand in waits for the items to use. Such a step is only open while the item lies in the bank.
    for i = 1, bank and #goal.order or 0 do
        local last = goal.order[i]
        local about = (last.type == "Turn In" or last.type == "Quest") and ns.Guide[last.ref]
        for n, tool in ipairs(about and about.tools or {}) do
            local id, seen = last.attune .. "-t" .. last.ref .. "~" .. n, {}
            if not goal.steps[id] then
                new(last, "", { id = id, type = "Item", ref = tool[1], makes = tool[2] ~= 0 and tool[2] or nil, hand = tool[3], tool = true, loose = true, place = bank, same = "Tool:" .. tool[1] .. ":" })
            end
            local function carry(step)
                if not step or seen[step.id] or step.type == "Pick Up" or QUEST[step.type] and step.ref ~= last.ref then return end
                seen[step.id] = true
                for _, need in ipairs(step.needs) do carry(goal.steps[need]) end
                if step.place and not step.goods then also(step, id) end
            end
            carry(last)
        end
    end
end

-- A level, a reputation or gold is a state, not a deed. It opens the next step and says nothing about the quests before it,
-- so whoever needs it needs those quests too. Otherwise a chain with a level in the middle would hide its first half at level 60.
function C.Pass(goal)
    local kept = {}
    local function state(step) return step and (GATE[step.type] or step.type == "Gold") and not step.any and #step.needs > 0 end
    for _, step in ipairs(goal.order) do
        for _, list in ipairs({ step.needs, step.also }) do
            local has, i = {}, 1
            for _, id in ipairs(list) do has[id] = true end
            while list[i] do
                local gate = goal.steps[list[i]]
                if state(gate) then
                    if step.any and list == step.needs then kept[gate] = true
                    else for _, id in ipairs(gate.needs) do if not has[id] and id ~= step.id then has[id] = true; list[#list + 1] = id end end end
                end
                i = i + 1
            end
        end
    end
    for _, step in ipairs(goal.order) do if state(step) and not kept[step] then step.needs = {} end end
end

-- Marks steps for the inside and outside filter.
--   inside  belongs to a quest that is done or handed in inside a dungeon or raid, or happens there
--   leads   is needed by such a step, so it stays when only inside quests are wanted
function C.Mark(goal)
    -- A dungeon with wings: the step belongs to one of them.
    local function wing(place, step, work)
        local e = place and place.instance
        if not e or not e.wings or e.of then return place end
        local W = ns.Wings
        local key = step.type == "Item" and W.item[step.ref] or (work or step.type == "Work") and W.work[step.ref] or QUEST[step.type] and W.quest[step.ref]
        for _, w in ipairs(e.wings) do if w.key == key then return { key = "in:" .. w.key, at = w.at, name = w.name, instance = w } end end
        return place
    end
    for _, step in ipairs(goal.order) do step.place, step.spot = wing(step.place, step), wing(step.spot, step, true) end
    local quests = {}
    for _, step in ipairs(goal.order) do
        if QUEST[step.type] and step.ref and (step.group == "dungeon" or step.group == "raid" or step.place and step.place.instance or (ns.Quests[step.ref] or {}).inside) then quests[step.ref] = true end
    end
    local function lead(id)
        local step = goal.steps[id]
        if not step or step.leads then return end
        step.leads = true
        for _, need in ipairs(step.needs) do lead(need) end
        for _, need in ipairs(step.also or {}) do lead(need) end
    end
    for _, step in ipairs(goal.order) do
        step.inside = step.place ~= nil and step.place.instance ~= nil or QUEST[step.type] and quests[step.ref] or step.type == "Item" and quests[step.quest] or false
    end
    for _, step in ipairs(goal.order) do if step.inside then lead(step.id) end end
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
local function met(goal, step, done)
    if #step.needs == 0 then return true end
    local count = 0
    for _, id in ipairs(step.needs) do
        local need = goal.steps[id]
        local ok = not need or done[id] or (need.type == "Spacer" or need.type == "End") and met(goal, need, done)
        if ok then
            if step.any then return true end
            count = count + 1
        end
    end
    return count == #step.needs
end
C.Met = met
-- The same, with the level, reputation and faction that the quest itself asks for.
function C.Ready(goal, step, done)
    if step.shut then return false end
    for _, id in ipairs(step.also or {}) do
        local need = goal.steps[id]
        if not done[id] and not (need and need.type == "Spacer" and met(goal, need, done)) then return false end
    end
    return met(goal, step, done)
end

-- The ways of an either-or whose quest was taken already, or nil. Whoever took one of two versions is not offered the other.
function C.Begun(goal, step, done)
    if not goal.takes then
        goal.takes = {}
        for _, s in ipairs(goal.order) do
            if s.type == "Pick Up" and s.ref then goal.takes[s.ref] = goal.takes[s.ref] or {}; table.insert(goal.takes[s.ref], s.id) end
        end
    end
    local function begun(id)
        local way = goal.steps[id]
        if way and way.type == "Spacer" and not way.any then for _, k in ipairs(way.needs) do if begun(k) then return true end end end
        for _, k in ipairs(way and way.type == "Turn In" and goal.takes[way.ref] or {}) do if done[k] then return true end end
        return false
    end
    local out
    for _, need in ipairs(step.needs) do if begun(need) then out = out or {}; out[#out + 1] = need end end
    return out
end

-- The unfinished steps that still lead to the end. When one way of an either-or is done or its quest is taken, the other ways drop out.
function C.Wanted(goal, done)
    if not goal.ends then
        local needed = {}
        goal.ends = {}
        for _, step in ipairs(goal.order) do
            for _, id in ipairs(step.needs) do needed[id] = true end
            for _, id in ipairs(step.also or {}) do needed[id] = true end
        end
        for _, step in ipairs(goal.order) do if not needed[step.id] then goal.ends[#goal.ends + 1] = step.id end end
    end
    local want = {}
    local function walk(id)
        local step = goal.steps[id]
        if not step or want[id] or done[id] then return end
        want[id] = true
        for _, need in ipairs(step.also or {}) do walk(need) end
        if step.any and met(goal, step, done) then return end
        local begun = step.any and C.Begun(goal, step, done)
        for _, need in ipairs(begun or step.needs) do walk(need) end
    end
    for _, id in ipairs(goal.ends) do walk(id) end
    return want
end

-- Adds the items of a chain to out: true while an open step needs the item, "maybe" when nobody can say, false when no step needs it any more.
-- An item in the bags ticks its own step, but the quest that asked for it needs it until it is handed in.
-- on(step): whether an open step is on the player's route. What only leads to the end of a finished chain, such as a key, stays "maybe".
function C.Items(goal, done, on, out)
    local function mark(item, how)
        if out[item] ~= true and (how or out[item] == nil) then out[item] = how end
    end
    local want, complete = C.Wanted(goal, done), C.Complete(goal, done)
    for _, open in ipairs(goal.order) do
        if open.item then mark(open.item, false) end
        if open.type == "Item" and open.ref then mark(open.ref, false) end
        if open.makes then mark(open.makes, false) end
        if want[open.id] and open.type ~= "Spacer" then
            local how = not open.shut and not (open.type == "End" and complete) and on(open) or "maybe"
            if open.item then mark(open.item, how) end
            if open.type == "Item" and open.ref then mark(open.ref, how) end
            local seen = {}
            local function back(step)
                -- Once one way of an either-or is there, the others are not needed.
                local chosen = step.any and met(goal, step, done)
                for _, list in ipairs({ step.needs, step.also or {} }) do
                    for _, id in ipairs(list) do
                        local s = goal.steps[id]
                        if s and not seen[id] and (not chosen or list ~= step.needs or done[id] or s.type == "Spacer" and met(goal, s, done)) then
                            seen[id] = true
                            if s.type == "Item" and s.ref then mark(s.ref, how) end
                            if s.makes then mark(s.makes, how) end
                            if not QUEST[s.type] or s.ref == open.ref and QUEST[open.type] then back(s) end
                        end
                    end
                end
            end
            back(open)
        end
    end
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
