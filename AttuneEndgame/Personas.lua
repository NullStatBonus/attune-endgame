-- Who the player is at level 60. A persona only sets filters and goals that exist already, so any of them can be changed after.
local _, ns = ...
local L, E = ns.L, ns.Engine
local P = {}
ns.Personas = P

--   show, where  the filters, as in the profile
--   raids        false: raid goals are off
--   extra        an optional goal that is on
P.LIST = {
    { id = "completionist", image = "Completionist", name = L["Completionist"], short = L["Everything"], quote = L["I want it all done."],
        text = L["One route through every attunement, key and quest for level 60 dungeons and raids."],
        with = { L["Attunements and keys"], L["Dungeon quests"], L["Raid quests"] }, without = { L["Dungeon Set 2 (Tier 0.5) stays optional"] },
        show = { true, true, true }, where = "both" },
    { id = "raider", image = "Raider", name = L["Raider"], short = L["Attunements and keys"], quote = L["I want to be let in on raid night."],
        text = L["Only what gets you attuned. Dungeon quests join when an attunement needs them."],
        with = { L["Raid attunements"], L["Keys"], L["Dungeon runs that an attunement needs"] }, without = { L["Other dungeon quests"], L["Raid quests"] },
        show = { true, false, false }, where = "both" },
    { id = "dungeon", image = "Dungeon", name = L["Dungeon Runner"], short = L["Dungeon quests and keys"], quote = L["I want every run to count."],
        text = L["Collects all quests for a dungeon before you go in, so one run finishes as many as it can."],
        with = { L["Dungeon quests"], L["Keys"], L["A checklist for each dungeon"] }, without = { L["Raid attunements and raid quests"] },
        show = { true, true, false }, where = "both", raids = false },
    { id = "trailblazer", image = "Trailblazer", name = L["Trailblazer"], short = L["Work outside dungeons"], quote = L["I prepare now, so I am ready when a group forms."],
        text = L["Everything you can do out in the world: pick up quests, get items and finish the parts outside. For times when no group is around."],
        with = { L["Steps outside dungeons and raids"], L["Items to buy, craft or gather"] },
        without = { L["Dungeon and raid runs"], L["Some outside targets are elite and still need help"] },
        show = { true, true, true }, where = "outside" },
    { id = "collector", image = "Collector", name = L["Set Collector"], short = L["Dungeon Set 2 (Tier 0.5)"], quote = L["I want the full set."],
        text = L["The long quest chain that upgrades your dungeon set, step by step."],
        with = { L["The Dungeon Set 2 chain for your class"], L["Keys for the dungeons it visits"] }, without = { L["Raid attunements"], L["Other dungeon quests"] },
        show = { true, false, true }, where = "both", raids = false, extra = "set2" },
}

function P.Find(id) for _, who in ipairs(P.LIST) do if who.id == id then return who end end end
function P.Current() return P.Find(ns.db.profile.persona) end

-- Whether a persona turns a goal on, and whether its filters show it too.
local function on(who, entry)
    if who.raids == false and entry.kind == "raid" then return false end
    return entry.key == who.extra or not entry.optional
end
function P.Wants(who, entry) return on(who, entry) and who.show[ns.Chains.Class(entry)] end

-- The persona whose filters and goals are still as it set them. Nil once the player changed one.
function P.Kept()
    local who, p = P.Current(), ns.db.profile
    if not who or p.where ~= who.where then return end
    for i, show in ipairs(who.show) do if (p.show[i] ~= false) ~= show then return end end
    for _, entry in ipairs(ns.Instances) do if entry.open ~= false and E.Enabled(entry) ~= on(who, entry) then return end end
    return who
end

-- The prepared order for what is shown now, or nil when the live planner decides: attunements first, or the set chain,
-- which Attune only builds in the game and which differs by class.
function P.Order()
    local p = ns.db.profile
    if p.order == "attunements" then return end
    local dungeon, raid = p.show[2] ~= false, p.show[3] ~= false
    if raid and not dungeon then return end
    local id = p.where == "outside" and "trailblazer" or dungeon and (raid and "completionist" or "dungeon") or "raider"
    return ns.Route.Order((ns.Orders[ns.Adapter.faction()] or {})[id])
end

function P.Choose(id)
    local who, p = P.Find(id), ns.db.profile
    if not who then return end
    p.persona, p.show, p.where, p.goals = id, { unpack(who.show) }, who.where, {}
    for _, entry in ipairs(ns.Instances) do
        local want = on(who, entry)
        if want == (entry.optional == true) then p.goals[entry.key] = want end
    end
    ns.Log("persona: %s", id)
    E.aimed = nil
    E.Refresh("settings"); ns.UI.Refresh()
end
