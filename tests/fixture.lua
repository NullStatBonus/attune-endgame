-- A small invented Attune in the shape of the real tables. No text or data from Attune.
local lang = setmetatable({}, { __index = function(_, k) return k end })
local function row(attune, id, kind, where, ref, needs, stage, more)
    local s = { ID_ATTUNE = attune, ID = tostring(id), TYPE = kind, STEP = "", LOCATION = where, ID_WOWHEAD = tostring(ref), FOLLOWS = needs, STAGE = tostring(stage) }
    for k, v in pairs(more or {}) do s[k] = v end
    return s
end
return {
    lang = lang,
    data = {
        attunes = { { ID = "390" }, { ID = "345" }, { ID = "50" }, { ID = "40" } },
        steps = {
            -- Blackrock Depths: two quests collected in two cities, one run, two hand-ins.
            row("390", 10, "Level", "", 52, "0", 10),
            row("390", 20, "Pick Up", "Ironforge", 1001, "10", 20, { MARKER = "dungeon" }),
            row("390", 30, "Pick Up", "Burning Steppes", 1002, "10", 20, { MARKER = "dungeon" }),
            row("390", 35, "Spacer", "", "", "20", 25),
            row("390", 40, "Kill", "Blackrock Depths", 9001, "35", 30, { MARKER = "dungeon" }),
            row("390", 50, "Item", "Blackrock Depths", 5001, "30", 30, { MARKER = "dungeon", COUNT = 3 }),
            row("390", 60, "Turn In", "Ironforge", 1001, "40", 40, { MARKER = "dungeon" }),
            row("390", 70, "Turn In", "Burning Steppes", 1002, "50", 40, { MARKER = "dungeon" }),
            row("390", 80, "End", "", 0, "60&70", 50),
            -- Lower Blackrock Spire shares a quest and needs a reputation.
            row("345", 10, "Pick Up", "Burning Steppes", 1002, "0", 10),
            row("345", 20, "Rep", "529", 9000, "0", 10),
            row("345", 30, "Quest", "Winterspring", 1003, "20", 20),
            row("345", 40, "End", "", 0, "10&30", 30),
            -- Onyxia's Lair, an attunement: one quest is done and handed in inside a dungeon, the next one back in the city.
            row("40", 10, "Quest", "Ironforge", 1005, "0", 10),
            row("40", 20, "Quest", "Blackrock Depths", 1006, "10", 20, { MARKER = "dungeon" }),
            row("40", 30, "End", "", 0, "20", 30),
            row("50", 10, "Quest", "Burning Steppes", 1004, "0", 10),
        },
        questGivers = {
            [1001] = { 1455, 40, 50, "Ironforge Giver" }, [1002] = { 1428, 84, 69, "Steppes Giver" },
            [1003] = { 1452, 60, 38, "Winter Giver" }, [1004] = { 1428, 50, 50, "Closed Raid" },
            [1005] = { 1455, 30, 60, "Hall Giver" }, [1007] = { 234, nil, nil, "Giver Inside" }, [1008] = { 1428, nil, nil, "Giver Somewhere" }, [1006] = { 1428, 80, 60, "Camp Giver" },
        },
    },
    -- In the shape of Data/Quests.lua.
    quests = {
        [1005] = { level = 50, take = { 1455, 30, 60, "Hall Giver" }, work = { 1428, 50, 40 }, give = 1006 },
        [1006] = { take = { 1428, 80, 60, "Camp Giver" }, work = "Blackrock Depths", give = "Blackrock Depths" },
    },
    zones = { Ironforge = 1455, ["Burning Steppes"] = 1428, Winterspring = 1452 },
}
