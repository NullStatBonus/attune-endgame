-- The best gear before raids: which pieces the player has, where the others come from, and dungeon runs added for them.
-- The lists are in Data/Gear.lua. Nothing here adds a run by itself, and a piece that does not drop holds nothing up.
local _, ns = ...
local A, L = ns.Adapter, ns.L
local G = {}
ns.Gear = G
G.ENTRY = { key = "gear", kind = "extra", name = "Your gear", title = L["Your gear"], gear = true }

local function mine()
    ns.db.char.gear = ns.db.char.gear or {}
    return ns.db.char.gear
end
-- The lists for this character's class, or nil. Classic Era has none: its items are others.
function G.Lists() return ns.GearData.lists[A.class() or ""] end
-- The chosen build, and "easy" or "best".
function G.Choice()
    local lists, own = G.Lists(), mine()
    if not lists then return end
    return lists[own.build] and own.build or lists.first, own.list == "best" and "best" or "easy"
end
function G.Choose(what, id) mine()[what] = id; ns.UI.Refresh() end

-- Worn, in the bags or in the bank.
function G.Have(item) return (A.itemCount(item) or 0) > 0 end
function G.Named(item)
    if ns.GearData.items[item] then return true end
    for _, about in pairs(ns.GearData.items) do if about.cost and about.cost[1] == item then return true end end
    return false
end

-- The quests that give a piece. Each faction can have its own.
function G.Quests(about) return about.quests and (about.quests[A.faction()] or about.quests) or {} end

-- The pieces of the chosen list: { item, have, run = added by the player, stop = where the route gets to it, and what Data/Gear.lua says }.
function G.Pieces()
    local build, list = G.Choice()
    local out, stops, quests = {}, {}, {}
    if not build then return out end
    for i, stop in ipairs(ns.Engine.route and ns.Engine.route.stops or {}) do
        local place = stop.place.instance
        if place then stops[place.key] = stops[place.key] or i end
        for _, s in ipairs(stop.steps) do if ns.Chains.QUEST[s.type] and s.ref then quests[s.ref] = i end end -- the last one hands it in
    end
    local chosen = G.Lists()[build][list]
    for i, item in ipairs(chosen[A.faction()] or chosen) do
        local about = ns.GearData.items[item]
        local piece = setmetatable({ item = item, have = G.Have(item), run = (mine().runs or {})[item] }, { __index = about })
        if about.from == "drop" then piece.stop = stops[about.at]
        else
            for _, quest in ipairs(G.Quests(about)) do
                piece.stop = piece.stop or quests[quest]
                piece.gone = piece.gone or A.questDone(quest) == true
            end
        end
        out[i] = piece
    end
    return out
end
-- What can still drop in a dungeon. pieces: from G.Pieces, for who asks about many dungeons at once.
function G.In(entry, pieces)
    local out = {}
    for _, p in ipairs(entry and (pieces or G.Pieces()) or {}) do if p.from == "drop" and p.at == entry.key and not p.have then out[#out + 1] = p end end
    return out
end

-- The dungeon or wing with this key, when the addon can lead there.
local function dungeon(key) for _, e in ipairs(ns.Runnable) do if e.key == key and e.open ~= false then return e end end end
function G.Reachable(piece) return dungeon(piece.at) ~= nil end
-- Puts one run for a piece on the route, or takes it off again.
function G.Run(item, on)
    local own = mine()
    own.runs = own.runs or {}
    own.runs[item] = on and time() or nil
    ns.Engine.stale = true
    ns.Engine.Refresh("gear")
end
-- A run in this dungeon is over. Whatever dropped, the runs that were added for it are done. One added after seen,
-- when the player was last inside, is for the next run.
function G.Ran(key, seen)
    for item, added in pairs(mine().runs or {}) do
        local about = ns.GearData.items[item]
        if not about or about.at == key and added <= seen then G.Run(item, false) end
    end
end
-- The run for a piece that is here now is done, also when the piece is sold later.
function G.Got()
    for item in pairs(mine().runs or {}) do if G.Have(item) then mine().runs[item], ns.Engine.stale = nil, true end end
end
-- The added runs in the shape of Attune's rows, or nil when there are none.
function G.Rows(lang)
    local items, out, ids = {}, {}, {}
    for item in pairs(mine().runs or {}) do
        local about = ns.GearData.items[item]
        if G.Lists() and about and dungeon(about.at) and not G.Have(item) then items[#items + 1] = item end
    end
    table.sort(items)
    for i, item in ipairs(items) do
        local e = dungeon(ns.GearData.items[item].at)
        ids[i] = i
        out[i] = { ID_ATTUNE = "gear", ID = i, TYPE = "Item", STEP = "", ID_WOWHEAD = item, FOLLOWS = "0", STAGE = i, LOCATION = ns.Chains.Word(lang, (e.of or e).name) }
    end
    if not items[1] then return end
    out[#out + 1] = { ID_ATTUNE = "gear", ID = #out + 1, TYPE = "End", STEP = "", FOLLOWS = table.concat(ids, ","), STAGE = #out + 1 }
    return out
end
-- Loot of a wing is in that wing.
for item, about in pairs(ns.GearData.items) do
    local e = about.at and dungeon(about.at)
    if e and e.of then ns.Wings.item[item] = e.key end
end
