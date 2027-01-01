-- The dungeons, raids and keys Attune Endgame plans for. Facts only: chains and quest names come from Attune.
--   key      saved in settings, never change it
--   attune   Attune's chain ids by faction (a table of ids by class for Dungeon Set 2)
--   name     Attune's English key for the place, translated through Attune's own locale table
--   map      the game's instance id; at = { continent, x, y } of the entrance from the client's Map table
--   zone     uiMapID to aim at while the entrance is unknown (the addon learns it on the first visit)
--   minutes  a typical run, an estimate the player can see but the game cannot confirm
--   open     false: this client's game has not opened it, so it is listed but never routed
--            Attune 16001-54 took out the chains of Blackwing Lair (50), Naxxramas (60) and Aqual Quintessence (80) until then.
--   near     true: at is not confirmed, so the waypoint marks the area. Walking in teaches the exact spot.
--   only     quests that serve nothing but this raid: while it is not open, no other goal asks for them
--   more     quests Attune leaves out because only some crafters are offered them, see ns.Trades
--   wings    parts with a door of their own. The goal is the whole dungeon, but each wing is a run. What a wing does not say, the dungeon says.
--   pass     what opens its doors, a goal or an item. One in the group is enough. An attunement of a raid is for each player. from: the wing where the key drops.
--   optional true: off until the player turns it on
--   weekly   true: its steps come from ns.Weekly, not from Attune
local _, ns = ...
ns.Instances = {
    { key = "st", kind = "dungeon", name = "The Temple of Atal'Hakkar", levels = "50-60", attune = { Alliance = "370", Horde = "380" }, map = 109, at = { 0, -10170, -3996 }, minutes = 75 },
    { key = "brd", kind = "dungeon", name = "Blackrock Depths", levels = "52-60", attune = { Alliance = "390", Horde = "400" }, map = 230, at = { 0, -7178, -929 }, minutes = 90, pass = { goal = "brdkey" } },
    { key = "lbrs", kind = "dungeon", name = "Lower Blackrock Spire", levels = "55-60", attune = { Alliance = "345", Horde = "346" }, map = 229, at = { 0, -7523, -1233 }, minutes = 75 },
    { key = "ubrs", kind = "dungeon", name = "Upper Blackrock Spire", levels = "59-60", attune = { Alliance = "365", Horde = "366" }, map = 229, at = { 0, -7523, -1233 }, minutes = 60, pass = { item = 12344 }, more = { 5127 } },
    { key = "dm", kind = "dungeon", name = "Dire Maul", levels = "55-60", attune = { Alliance = "340", Horde = "341" }, map = 429, at = { 1, -3908, 1130 }, minutes = 60, wings = {
        { key = "dmeast", name = "Dire Maul East", at = { 1, -3730, 934 } },
        { key = "dmwest", name = "Dire Maul West", at = { 1, -3838, 1250 }, pass = { item = 18249, from = "dmeast" } },
        { key = "dmnorth", name = "Dire Maul North", at = { 1, -3521, 1069 }, pass = { item = 18249, from = "dmeast" } } } },
    { key = "scholo", kind = "dungeon", name = "Scholomance", levels = "58-60", attune = { Alliance = "410", Horde = "420" }, map = 289, at = { 0, 1275, -2553 }, minutes = 75, pass = { goal = "scholokey" } },
    { key = "strat", kind = "dungeon", name = "Stratholme", levels = "58-60", attune = { Alliance = "360", Horde = "361" }, map = 329, at = { 0, 3392, -3378 }, minutes = 60, wings = {
        { key = "stratlive", name = "Stratholme Live", at = { 0, 3392, -3378 }, pass = { item = 7146 } },
        { key = "stratdead", name = "Stratholme Undead", at = { 0, 3237, -4061 }, pass = { item = 12382 } } } },
    { key = "blackmaw", kind = "dungeon", name = "Blackmaw Hold", levels = "55-60", attune = { Alliance = "405", Horde = "406" }, map = 2974, at = { 1, 4216, -5229 }, zone = 1447, minutes = 60 },
    { key = "shaper", kind = "dungeon", name = "The Shapers Terrace", levels = "58-60", attune = { Alliance = "415", Horde = "417" }, map = 3001, at = { 1, -6117, -1246 }, zone = 1449, minutes = 60 },

    { key = "ony", kind = "raid", name = "Onyxia's Lair", levels = "60", attune = { Alliance = "40", Horde = "30" }, map = 249, at = { 1, -4753, -3752 }, minutes = 60 },
    { key = "barrow", kind = "raid", name = "Barrow Deeps", levels = "60" },
    { key = "hyjal", kind = "raid", name = "Hyjal Summit", levels = "60" },
    { key = "mc", kind = "raid", name = "Molten Core", levels = "60", map = 409, at = { 0, -7511, -1037 }, open = false },
    { key = "bwl", kind = "raid", name = "Blackwing Lair", levels = "60", map = 469, at = { 0, -7663, -1219 }, open = false, only = { 7761 } },
    { key = "zg", kind = "raid", name = "Zul'Gurub", levels = "60", map = 309, at = { 0, -11916, -1225 }, open = false },
    { key = "aq20", kind = "raid", name = "Ruins of Ahn'Qiraj", levels = "60", map = 509, at = { 1, -8114, 1526 }, open = false },
    { key = "aq40", kind = "raid", name = "Temple of Ahn'Qiraj", levels = "60", map = 531, at = { 1, -8112, 1527 }, open = false },
    { key = "naxx", kind = "raid", name = "Naxxramas", levels = "60", map = 533, open = false },

    { key = "brdkey", kind = "key", name = "Blackrock Depths", title = "Shadowforge Key", levels = "52-60", attune = { Alliance = "120", Horde = "120" } },
    { key = "scholokey", kind = "key", name = "Scholomance Key", levels = "58-60", attune = { Alliance = "150", Horde = "140" } },

    { key = "quintessence", kind = "extra", name = "Aqual Quintessence", levels = "60", optional = true, open = false },
    { key = "set2", kind = "extra", name = "Dungeon Set 2", title = "Dungeon Set 2 (Tier 0.5)", levels = "60", classSets = true, optional = true },
    { key = "weekly", kind = "extra", name = "Weekly dungeon quest", levels = "60", weekly = true, optional = true },
}

-- The quests of Pix Xizzix. One of them is offered each week, and nobody can say which before talking to him: that is quest 0.
-- items: { item, the dungeon it is in }
ns.Weekly = {
    { quest = 96075, items = { { 272017, "Upper Blackrock Spire" }, { 272018, "Lower Blackrock Spire" }, { 272019, "Blackrock Depths" } } },
    { quest = 96076, items = { { 272020, "Dire Maul" }, { 272021, "Dire Maul" }, { 272022, "Dire Maul" } } },
    { quest = 96087, items = { { 272023, "Scholomance" }, { 272024, "Stratholme" }, { 272025, "Stratholme" } } },
    { quest = 96088, items = { { 272026, "The Temple of Atal'Hakkar" }, { 272027, "Blackmaw Hold" }, { 272028, "The Shapers Terrace" } } },
}

-- The places to run: the wings of a dungeon that has some, or else the dungeon itself.
ns.Runnable = {}
for _, e in ipairs(ns.Instances) do
    for _, w in ipairs(e.wings or { e }) do
        if w ~= e then w.of = e; setmetatable(w, { __index = e }) end
        ns.Runnable[#ns.Runnable + 1] = w
    end
end
-- The wings that wait for a key from another wing: { [stop key] = { from = stop key, item = key } }. has: whether the player has an item.
function ns.Locked(has)
    local out = {}
    for _, e in ipairs(ns.Runnable) do
        if e.pass and e.pass.from and not has(e.pass.item) then out["in:" .. e.key] = { from = "in:" .. e.pass.from, item = e.pass.item } end
    end
    return out
end
-- Which wing a step is in: by quest, by item, and by quest for the work alone when that is in another wing.
ns.Wings = {
    quest = { [5528] = "dmnorth", [7703] = "dmnorth", [7461] = "dmwest", [7481] = "dmwest", [7482] = "dmwest", [5526] = "dmeast", [7441] = "dmeast", [7488] = "dmeast", [7489] = "dmeast",
        [5214] = "stratlive", [5251] = "stratlive", [5262] = "stratlive", [5282] = "stratlive", [5848] = "stratlive",
        [5122] = "stratdead", [5125] = "stratdead", [5212] = "stratdead", [5213] = "stratdead", [5243] = "stratdead", [5263] = "stratdead", [5463] = "stratdead", [5464] = "stratdead", [6163] = "stratdead" },
    work = { [7703] = "dmwest" },
    item = { [18261] = "dmeast", [18426] = "dmeast", [18501] = "dmeast", [12845] = "stratlive", [13172] = "stratlive", [13250] = "stratlive", [14679] = "stratlive",
        [272020] = "dmeast", [272021] = "dmwest", [272022] = "dmnorth", [272024] = "stratdead", [272025] = "stratlive",
        [13174] = "stratdead", [13176] = "stratdead", [13180] = "stratdead", [13251] = "stratdead", [15880] = "stratdead" },
}

-- Items that lie in the other half of Blackrock Spire than Attune says: the Rookery is in the upper one (#116).
ns.Rooms = { [12352] = "Upper Blackrock Spire", [12358] = "Upper Blackrock Spire" }
-- Creatures whose death proves nothing: the player has to be poisoned, by a poison with the name of this quest (#120).
ns.Poisons = { [10596] = 4866 }
-- Quests to hand in right after the run, before the poison wears off.
ns.Soon = { [4866] = true }

-- Attune places that are not a map of their own: { continent, x, y }.
ns.Places = { ["Blackrock Mountain"] = { 0, -7494, -1123 } }

-- Inns in places without a flight master, by the name the game gives them: { uiMapID, x, y }.
ns.Inns = {
    Goldshire = { 1429, 0.438, 0.658 }, Kharanos = { 1426, 0.474, 0.525 }, Dolanaar = { 1438, 0.556, 0.598 }, Darnassus = { 1457, 0.674, 0.156 },
    Brill = { 1420, 0.617, 0.520 }, ["Razor Hill"] = { 1411, 0.515, 0.416 }, ["Bloodhoof Village"] = { 1412, 0.466, 0.611 },
}
-- The game names the inn or the part of a city where the hearthstone is set. This is the town it is in.
ns.CityParts = {
    ["Deepwater Tavern"] = "Menethil Harbor", ["Stoutlager Inn"] = "Thelsamar", ["Lakeshire Inn"] = "Lakeshire", ["Scarlet Raven Tavern"] = "Darkshire",
    ["The Salty Sailor Tavern"] = "Booty Bay", ["Salty Sailor Tavern"] = "Booty Bay", ["The Broken Keel Tavern"] = "Ratchet", ["Broken Keel Tavern"] = "Ratchet",
    ["Lion's Pride Inn"] = "Goldshire", ["Thunderbrew Distillery"] = "Kharanos", ["Gallows' End Tavern"] = "Brill", ["Wildhammer Keep"] = "Aerie Peak",
    ["Trade District"] = "Stormwind", ["The Gilded Rose"] = "Stormwind", ["The Commons"] = "Ironforge", ["The Stonefire Tavern"] = "Ironforge",
    ["Craftsmen's Terrace"] = "Darnassus", ["Valley of Strength"] = "Orgrimmar", ["The Trade Quarter"] = "Undercity" }

-- Quests that only some crafters are offered. line, rank: the profession and the skill it takes. book: the profession's spell, for clients that only name it.
-- spell: a specialization the player must have. never: specializations that close the quest. name: the flag after the quest, see W.Step.
local SMITH, WEAPON = { name = "Blacksmith", line = 164, book = 2018, rank = 285 }, { name = "Weaponsmith", line = 164, book = 2018, rank = 250, spell = 9787, never = { 17039, 17040, 17041 } }
ns.Trades = { [5126] = SMITH, [5127] = SMITH, [5306] = WEAPON }

-- How a reputation is earned, by faction id. The player adds it to the route: it can take long.
-- quest: gives some of it, and its giver is where the enemies are. run: a goal whose dungeon gives it too. Words.lua has the names.
ns.Earn = { [576] = { quest = 8460, run = "blackmaw" } }

-- What the player gets before the trip: "craft" is made by a profession, "gather" is found or disenchanted. The auction house has both.
ns.Goods = {
    [12359] = "craft", [8846] = "gather", [16006] = "craft", [16203] = "gather", [13423] = "craft", [11371] = "craft", [12810] = "craft",
    [14342] = "craft", [15407] = "craft", [14344] = "gather", [20520] = "gather",
    [13512] = "craft",
}
-- What a quest asks for that its own chain does not name: goods = { { item, count } }, gold in copper.
-- late: the goods are for the hand-in only. fetch: { item, count, uiMapID, x, y } found at a second place while the quest is open.
ns.Needs = {
    [5801] = { goods = { { 12359, 2 } } }, [5802] = { goods = { { 12359, 2 } } }, [4201] = { goods = { { 8846, 4 } }, late = true, fetch = { 11405, 10, 1447, 56.7, 79.8 } },
    [5514] = { gold = 150000 }, [5538] = { gold = 150000 },
}
-- Auction houses by the name of their flight point: { uiMapID, x, y }. The first is used unless the hearthstone is set to another.
ns.Markets = {
    Alliance = { { "Ironforge", 1455, 25.8, 74.5 }, { "Stormwind", 1453, 53.6, 59.8 } },
    Horde = { { "Orgrimmar", 1454, 55.6, 62.7 }, { "Undercity", 1458, 64.0, 37.0 } },
}

-- Ways to jump. item or spell id, cast seconds, full cooldown, and where it lands (hearth: the player's inn).
ns.Teleports = {
    { item = 6948, cast = 10, cooldown = 3600, hearth = true },
    { spell = 556, cast = 10, cooldown = 900, hearth = true },
    { spell = 18960, cast = 10, cooldown = 0, at = { 1, 7982, -2501 }, name = "Moonglade" },
    { spell = 3561, cast = 10, cooldown = 0, at = { 0, -9003, 870 }, name = "Stormwind" },
    { spell = 3562, cast = 10, cooldown = 0, at = { 0, -4613, -915 }, name = "Ironforge" },
    { spell = 3565, cast = 10, cooldown = 0, at = { 1, 9660, 2513 }, name = "Darnassus" },
    { spell = 3563, cast = 10, cooldown = 0, at = { 0, 1773, 61 }, name = "Undercity" },
    { spell = 3566, cast = 10, cooldown = 0, at = { 1, -964, 283 }, name = "Thunder Bluff" },
    { spell = 3567, cast = 10, cooldown = 0, at = { 1, 1470, -4221 }, name = "Orgrimmar" },
    { item = 18984, cast = 10, cooldown = 14400, at = { 1, 6755, -4658 }, name = "Everlook" },
    { item = 18986, cast = 10, cooldown = 14400, at = { 1, -7109, -3825 }, name = "Gadgetzan" },
}
