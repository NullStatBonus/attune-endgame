-- Every game call lives here, guarded. Unknown answers are nil, never 0 or false.
local _, ns = ...
local A = {}
ns.Adapter = A
A.onError = function() end

local function call(name, fn, ...)
    if type(fn) ~= "function" then return end
    local r = { pcall(fn, ...) }
    if not r[1] then A.onError(name, tostring(r[2])); return end
    local n = table.maxn(r)
    -- The game may hide a value during combat. Hidden is unknown.
    if issecretvalue then for i = 2, n do if issecretvalue(r[i]) then r[i] = nil end end end
    return unpack(r, 2, n)
end
-- For a value that does not come straight from a call: in a table, or with an event. In a dungeon even names can be hidden,
-- and a hidden text still says that it is a string.
function A.open(v) if not (issecretvalue and issecretvalue(v)) then return v end end
local function from(space, key) return type(space) == "table" and space[key] or nil end

function A.attune()
    return rawget(_G, "Attune_Data"), rawget(_G, "AttuneLang"), rawget(_G, "Attune_DB")
end

function A.faction() return (call("UnitFactionGroup", UnitFactionGroup, "player")) end
function A.class() return select(2, call("UnitClass", UnitClass, "player")) end
function A.level() return call("UnitLevel", UnitLevel, "player") end
function A.onTaxi() return call("UnitOnTaxi", UnitOnTaxi, "player") == true end
function A.busy() return call("InCombatLockdown", InCombatLockdown) or call("UnitOnTaxi", UnitOnTaxi, "player") or false end
function A.afk() return call("UnitIsAFK", UnitIsAFK, "player") == true end
function A.dead() return call("UnitIsDeadOrGhost", UnitIsDeadOrGhost, "player") == true end
function A.now() return GetTime() end
function A.after(secs, fn) C_Timer.After(secs, fn) end
function A.millis() return GetTimePreciseSec and GetTimePreciseSec() * 1000 or debugprofilestop() end

-- Attune's key for this character: "First Last" on Forever, "Name-Realm" on Classic Era.
function A.attuneKeys()
    local name, extra = call("UnitName", UnitName, "player")
    if not name then return {} end
    local realm = call("GetNormalizedRealmName", GetNormalizedRealmName)
    return { extra and extra ~= "" and name .. " " .. extra or name, realm and name .. "-" .. realm or name, name }
end

-- Quest 0 is the weekly dungeon quest while nobody knows which one it is, see ns.Weekly. The game is never asked for it.
function A.questDone(id) return id ~= 0 and call("IsQuestFlaggedCompleted", from(C_QuestLog, "IsQuestFlaggedCompleted") or IsQuestFlaggedCompleted, id) end
function A.knows(spell)
    return (call("IsPlayerSpell", IsPlayerSpell, spell) or call("IsSpellKnown", IsSpellKnown, spell)) == true
end
-- The player's skill in a profession, 0 without it, nil while the game has not loaded it.
-- line: its number. Classic Era only has names, so there the name of the profession's spell finds it.
function A.skill(line, book)
    local slots, any, hidden = { call("GetProfessions", GetProfessions) }, false, false
    for i = 1, 7 do -- with gaps
        if slots[i] then
            any = true
            local _, _, rank, _, _, _, id = call("GetProfessionInfo", GetProfessionInfo, slots[i])
            if id == line then return rank or 0 end
        end
    end
    local name = call("GetSpellName", from(C_Spell, "GetSpellName"), book) or call("GetSpellInfo", GetSpellInfo, book)
    for i = 1, name and call("GetNumSkillLines", GetNumSkillLines) or 0 do
        local title, header, open, rank = call("GetSkillLineInfo", GetSkillLineInfo, i)
        any, hidden = true, hidden or header and not open -- the lines under a closed heading are not listed
        if title == name and not header then return rank or 0 end
    end
    return any and not hidden and 0 or nil
end
function A.onQuest(id) return id ~= 0 and call("IsOnQuest", from(C_QuestLog, "IsOnQuest"), id) end
-- Everything the quest asks for is done.
function A.questReady(id)
    return call("ReadyForTurnIn", from(C_QuestLog, "ReadyForTurnIn") or from(C_QuestLog, "IsComplete") or IsQuestComplete, id) == true
end
-- { have, max } quests in the log, or nil. max is nil when the game does not say.
function A.questLog()
    local have = select(2, call("GetNumQuestLogEntries", from(C_QuestLog, "GetNumQuestLogEntries") or GetNumQuestLogEntries))
    if type(have) ~= "number" then return end
    local max = call("GetMaxNumQuestsCanAccept", from(C_QuestLog, "GetMaxNumQuestsCanAccept")) or MAX_QUESTLOG_QUESTS or MAX_QUESTS
    return { have = have, max = type(max) == "number" and max > 0 and max or nil }
end
-- Every quest in the log: { { id, name, ready }, ... }.
function A.questsHeld()
    local out, info, old = {}, from(C_QuestLog, "GetInfo"), GetQuestLogTitle
    for i = 1, call("GetNumQuestLogEntries", from(C_QuestLog, "GetNumQuestLogEntries") or GetNumQuestLogEntries) or 0 do
        local name, id, skip
        if info then
            local q = call("GetInfo", info, i)
            if type(q) == "table" then name, id, skip = q.title, q.questID, q.isHeader or q.isHidden end
        elseif old then
            local title, _, _, header, _, _, _, quest = call("GetQuestLogTitle", old, i)
            name, id, skip = title, quest, header
        end
        if name and id and id > 0 and not skip then out[#out + 1] = { id = id, name = name, ready = A.questReady(id), group = A.groupQuest(id) } end
    end
    return out
end
-- Whether the game marks a quest as one for a dungeon or raid.
local GROUP = { [62] = true, [81] = true, [88] = true, [89] = true }
function A.groupQuest(id)
    local tag = call("GetQuestTagInfo", from(C_QuestLog, "GetQuestTagInfo") or GetQuestTagInfo, id)
    return GROUP[type(tag) == "table" and tag.tagID or tag] == true
end
-- How far a quest in the log is: what is done, and of how many. nil when it does not count anything.
function A.progress(id)
    local list, done, all = call("GetQuestObjectives", from(C_QuestLog, "GetQuestObjectives"), id), 0, 0
    for _, o in ipairs(type(list) == "table" and list or {}) do
        done, all = done + (tonumber(A.open(o.numFulfilled)) or 0), all + (tonumber(A.open(o.numRequired)) or 0)
    end
    if all > 0 then return done, all end
end
-- Where the game itself points for a quest: a map and a spot on it, 0-1. Not every client knows.
function A.questSpot(id)
    local map, x, y = call("GetNextWaypoint", from(C_QuestLog, "GetNextWaypoint"), id)
    if type(map) == "number" and type(x) == "number" and type(y) == "number" then return map, x, y end
end
-- Opens the game's quest log at a quest. Not in a fight: the game does not let addons open its windows then.
function A.openQuest(id)
    if A.inCombat() then return false end
    if QuestMapFrame_OpenToQuestDetails then return (pcall(QuestMapFrame_OpenToQuestDetails, id)) end
    for i = 1, call("GetNumQuestLogEntries", GetNumQuestLogEntries) or 0 do
        if select(8, call("GetQuestLogTitle", GetQuestLogTitle, i)) == id and QuestLogFrame and QuestLog_SetSelection then
            return (pcall(function() ShowUIPanel(QuestLogFrame); QuestLog_SetSelection(i); QuestLog_Update(QuestLogFrame) end))
        end
    end
    return false
end
function A.questName(id)
    if id == 0 then return ns.L["the weekly dungeon quest"] end
    return call("GetQuestInfo", from(C_QuestLog, "GetQuestInfo") or from(C_QuestLog, "GetTitleForQuestID"), id)
end
-- Only WoW Forever has the weekly dungeon quest, and the items of the gear lists.
if (select(4, GetBuildInfo()) or 0) < 16000 then
    ns.GearData.lists = {}
    for _, list in ipairs({ ns.Instances, ns.Runnable }) do for i = #list, 1, -1 do if list[i].weekly then table.remove(list, i) end end end
end
function A.itemCount(id) return call("GetItemCount", from(C_Item, "GetItemCount") or GetItemCount, id, true) end
-- Bags only, without the bank.
function A.inBags(id) return call("GetItemCount", from(C_Item, "GetItemCount") or GetItemCount, id) end
function A.itemName(id) return (call("GetItemInfo", from(C_Item, "GetItemInfo") or GetItemInfo, id)) end

function A.itemIcon(id) return call("GetItemIconByID", from(C_Item, "GetItemIconByID") or GetItemIcon, id) end

local names = {}
function A.npcName(id)
    if names[id] then return names[id] end
    local tip = call("GetHyperlink", from(C_TooltipInfo, "GetHyperlink"), ("unit:Creature-0-0-0-0-%d-0"):format(id))
    local line = type(tip) == "table" and type(tip.lines) == "table" and tip.lines[1]
    local text = line and A.open(line.leftText)
    names[id] = text ~= "" and text or nil
    return names[id]
end

function A.inCombat() return call("InCombatLockdown", InCombatLockdown) == true end
function A.groupSize() return call("GetNumGroupMembers", GetNumGroupMembers) or 0 end
function A.send(prefix, text)
    local send = from(C_ChatInfo, "SendAddonMessage")
    return call("SendAddonMessage", send, prefix, text, call("IsInRaid", IsInRaid) and "RAID" or "PARTY")
end
function A.listen(prefix) return call("RegisterAddonMessagePrefix", from(C_ChatInfo, "RegisterAddonMessagePrefix"), prefix) end
-- The game writes a sender as "Name", "Name-Realm" or, on Forever, "First Last".
function A.isMe(sender)
    for _, key in ipairs(A.attuneKeys()) do if sender == key or sender:match("^[^-]+") == key then return true end end
    return false
end
function A.version(addon) return (call("GetAddOnMetadata", from(C_AddOns, "GetAddOnMetadata") or GetAddOnMetadata, addon, "Version")) end
function A.checkThat() return rawget(_G, "CheckThat") end

-- Total reputation, on the scale where Neutral starts at 0.
function A.reputation(id)
    local data = call("GetFactionDataByID", from(C_Reputation, "GetFactionDataByID"), id)
    if type(data) == "table" then return data.currentStanding end
    return (select(6, call("GetFactionInfoByID", GetFactionInfoByID, id)))
end

function A.factionName(id)
    local data = call("GetFactionDataByID", from(C_Reputation, "GetFactionDataByID"), id)
    if type(data) == "table" then return data.name end
    return (call("GetFactionInfoByID", GetFactionInfoByID, id))
end

function A.instance()
    local _, kind, _, _, _, _, _, map = call("GetInstanceInfo", GetInstanceInfo)
    if kind == "party" or kind == "raid" then return map end
end

-- The player's place in the world, or nil inside instances.
function A.position()
    local map = call("GetBestMapForUnit", from(C_Map, "GetBestMapForUnit"), "player")
    local p = map and call("GetPlayerMapPosition", from(C_Map, "GetPlayerMapPosition"), map, "player")
    if p and type(p.x) == "number" and (p.x > 0 or p.y > 0) then
        local at = ns.Travel.ToWorld(map, p.x, p.y)
        if at then return at, map end
    end
    if A.instance() then return end
    local x, y, _, continent = call("UnitPosition", UnitPosition, "player")
    if x and (continent == 0 or continent == 1) then return { continent, x, y } end
end

function A.mapName(id)
    local info = call("GetMapInfo", from(C_Map, "GetMapInfo"), id)
    return type(info) == "table" and info.name or nil
end

-- { [localized zone name] = uiMapID } for every zone the travel data knows.
function A.zones()
    local out = {}
    for id in pairs(ns.TravelData.zones) do
        local name = A.mapName(id)
        if name and (not out[name] or id < out[name]) then out[name] = id end
    end
    return out
end

-- Calls fn(node) when the player chooses a flight. node is nil when nobody knows the place.
local slots, hooked = {}, false
function A.onFlight(fn)
    if hooked or type(hooksecurefunc) ~= "function" or type(TakeTaxiNode) ~= "function" then return end
    hooked, A.hearsFlights = true, true
    hooksecurefunc("TakeTaxiNode", function(slot) fn(slots[slot]) end)
end

-- Flight points this character can use, read while the flight map is open.
function A.flightPoints()
    local out, any = {}, false
    slots = {}
    local map = call("GetTaxiMapID", GetTaxiMapID)
    local list = map and call("GetAllTaxiNodes", from(C_TaxiMap, "GetAllTaxiNodes"), map)
    for _, n in ipairs(type(list) == "table" and list or {}) do
        -- 0 is here, 1 is reachable. 2 is not discovered.
        if n.nodeID and (n.state == 0 or n.state == 1) then out[n.nodeID], any = true, true end
        if n.nodeID and n.slotIndex then slots[n.slotIndex] = n.nodeID end
    end
    if any then return out end
    local side = A.faction() == "Horde" and "H" or "A"
    for i = 1, call("NumTaxiNodes", NumTaxiNodes) or 0 do
        local kind, name = call("TaxiNodeGetType", TaxiNodeGetType, i), call("TaxiNodeName", TaxiNodeName, i)
        if kind == "CURRENT" or kind == "REACHABLE" then
            for id, n in pairs(ns.TravelData.nodes) do
                if n[5] == name and (n[4] == side or n[4] == "B") then out[id], slots[i], any = true, id, true end
            end
        end
    end
    return any and out or nil
end

-- 1.2 with the legacy perk Frequent Flier of WoW Forever, which makes flights a fifth faster.
local FREQUENT_FLIER = 110300
function A.flightSpeed()
    local tree = from(from(Constants, "LegacyConsts"), "LEGACY_TREE_ADVENTURE_ID")
    local config = tree and call("GetConfigIDByTreeID", from(C_Traits, "GetConfigIDByTreeID"), tree)
    local node = config and call("GetNodeInfo", from(C_Traits, "GetNodeInfo"), config, FREQUENT_FLIER)
    return type(node) == "table" and (node.activeRank or 0) > 0 and 1.2 or 1
end

function A.bindLocation() return (call("GetBindLocation", GetBindLocation)) end

-- Whether the objective of a quest that asks for a single thing is done, whatever else the quest wants.
function A.oneDone(quest)
    local list = call("GetQuestObjectives", from(C_QuestLog, "GetQuestObjectives"), quest)
    for _, o in ipairs(type(list) == "table" and list or {}) do if o.numRequired == 1 and o.finished then return true end end
    return false
end
-- The line of the quest log with these words, and without the others: whether it is done, how many, and of how many. nil when there is none.
function A.goal(quest, words, without)
    local list = call("GetQuestObjectives", from(C_QuestLog, "GetQuestObjectives"), quest)
    for _, o in ipairs(type(list) == "table" and list or {}) do
        local text = A.open(o.text)
        if type(text) == "string" and text:find(words, 1, true) and not (without and text:find(without, 1, true)) then
            return A.open(o.finished) == true, tonumber(A.open(o.numFulfilled)) or 0, tonumber(A.open(o.numRequired)) or 0
        end
    end
end
-- Whether something harmful with this name is on the player, such as a poison.
function A.suffers(name)
    local data, old = from(C_UnitAuras, "GetAuraDataByIndex"), UnitDebuff
    for i = 1, name and 40 or 0 do
        local found
        if data then
            local aura = call("GetAuraDataByIndex", data, "player", i, "HARMFUL")
            found = type(aura) == "table" and (A.open(aura.name) or "")
        else found = call("UnitDebuff", old, "player", i) end
        if not found then return false end
        if found == name then return true end
    end
    return false
end
function A.money() return call("GetMoney", GetMoney) end

-- Whether the player stands in the place with this name.
-- The person whose window is open. Never a player.
-- Changes the macro with this name. create: makes it when there is none, and puts it on the cursor.
-- One that does not begin with the mark is the player's own, and stays as it is.
function A.macro(name, mark, body, create)
    body = mark .. body
    if A.inCombat() then return false, "combat" end
    local index = call("GetMacroIndexByName", GetMacroIndexByName, name) or 0
    if index == 0 then
        if not create then return false, "none" end
        index = call("CreateMacro", CreateMacro, name, "INV_Misc_QuestionMark", body) or 0
        if index == 0 then return false, "full" end
    end
    local old = call("GetMacroBody", GetMacroBody, index)
    if not old or old:sub(1, #mark) ~= mark then return false, "taken" end
    if old ~= body then call("EditMacro", EditMacro, index, nil, nil, body) end
    if create then call("PickupMacro", PickupMacro, index) end
    return true
end
function A.talkingTo() return call("UnitName", UnitName, "npc") end
function A.standsIn(name)
    return call("GetSubZoneText", GetSubZoneText) == name or call("GetMinimapZoneText", GetMinimapZoneText) == name
end

local function left(start, duration)
    if issecretvalue and (issecretvalue(start) or issecretvalue(duration)) then return end
    if type(start) ~= "number" or type(duration) ~= "number" then return end
    -- Under two seconds is the global cooldown.
    if start == 0 or duration <= 2 then return 0 end
    return math.max(0, start + duration - GetTime())
end

-- Seconds until a teleport can be used, or nil when the player does not have it.
function A.teleportReady(t)
    if t.item then
        if (A.itemCount(t.item) or 0) < 1 then return end
        return left(call("GetItemCooldown", from(C_Container, "GetItemCooldown") or from(C_Item, "GetItemCooldown") or GetItemCooldown, t.item))
    end
    local known = call("IsSpellKnown", IsSpellKnown, t.spell) or call("IsPlayerSpell", IsPlayerSpell, t.spell)
    if not known then return end
    local info = call("GetSpellCooldown", from(C_Spell, "GetSpellCooldown"), t.spell)
    if type(info) == "table" then return left(info.startTime, info.duration) end
    return left(call("GetSpellCooldown", GetSpellCooldown, t.spell))
end

function A.teleportName(t)
    if t.item then return A.itemName(t.item) end
    local name = call("GetSpellName", from(C_Spell, "GetSpellName"), t.spell)
    return name or (call("GetSpellInfo", GetSpellInfo, t.spell))
end

-- Ground speed while mounted now, so travel times follow the player's own mount.
function A.mountSpeed()
    if not call("IsMounted", IsMounted) or call("UnitOnTaxi", UnitOnTaxi, "player") then return end
    local _, run = call("GetUnitSpeed", GetUnitSpeed, "player")
    return type(run) == "number" and run >= 7 and run or nil
end

function A.navApi(print)
    return { isAddOnLoaded = from(C_AddOns, "IsAddOnLoaded") or IsAddOnLoaded or function() end, TomTom = rawget(_G, "TomTom"),
        WaypointUIAPI = rawget(_G, "WaypointUIAPI"), C_Map = C_Map, C_SuperTrack = C_SuperTrack, UiMapPoint = UiMapPoint,
        mapName = A.mapName, print = print }
end
