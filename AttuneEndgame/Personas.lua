-- Who the player is at level 60. A persona sets what is on the route and what comes first, so the player picks a persona and no route.
-- Custom sets nothing: there the player chooses both.
local _, ns = ...
local L, E = ns.L, ns.Engine
local P = {}
ns.Personas = P
local FEWEST, UNLOCK, KEYS, LEAST = L["Every quest before a dungeon, and the fewest runs"], L["Attunements and keys as soon as possible"], L["Keys as soon as possible"], L["The least time"]

--   show, where  the filters, as in the profile
--   raids        false: raid goals are off
--   extra        an optional goal that is on
--   order        what comes first, see Route.PRIORITIES. first: the same in words, the most important one first
P.LIST = {
    { id = "completionist", image = "Completionist", name = L["Completionist"], short = L["Everything"], quote = L["I want it all done."],
        text = L["One route through every attunement, key and quest for level 60 dungeons and raids."],
        with = { L["Attunements and keys"], L["Dungeon quests"] }, without = { L["Dungeon Set 2 (Tier 0.5) stays optional"] },
        show = { true, true, true }, where = "both", order = "complete-attunements", first = { FEWEST, UNLOCK, LEAST } },
    { id = "raider", image = "Raider", name = L["Raider"], short = L["Attunements first"], quote = L["I want to be let in on raid night."],
        text = L["Gets you attuned first. Everything else follows on the fastest route."],
        with = { L["Attunements and keys"], L["Dungeon quests"] }, without = { L["Dungeon Set 2 (Tier 0.5) stays optional"] },
        show = { true, true, true }, where = "both", order = "attunements", first = { UNLOCK, LEAST } },
    { id = "dungeon", image = "Dungeon", name = L["Dungeon Runner"], short = L["Dungeon quests and keys"], quote = L["I want every run to count."],
        text = L["Collects all quests for a dungeon before you go in, so one run finishes as many as it can."],
        with = { L["Dungeon quests"], L["Keys"], L["A checklist for each dungeon"] }, without = { L["Raid attunements and raid quests"] },
        show = { true, true, false }, where = "both", raids = false, order = "complete-attunements", first = { FEWEST, KEYS, LEAST } },
    { id = "trailblazer", image = "Trailblazer", name = L["Trailblazer"], short = L["Work outside dungeons"], quote = L["I prepare now, so I am ready when a group forms."],
        text = L["Everything you can do out in the world: pick up quests, get items and finish the parts outside. For times when no group is around."],
        with = { L["Steps outside dungeons and raids"], L["Items to buy, craft or gather"] },
        without = { L["Dungeon and raid runs"], L["Some outside targets are elite and still need help"] },
        show = { true, true, true }, where = "outside", order = "attunements", first = { UNLOCK, LEAST } },
    { id = "collector", image = "Collector", name = L["Set Collector"], short = L["Dungeon Set 2 (Tier 0.5)"], quote = L["I want the full set."],
        text = L["The long quest chain that upgrades your dungeon set, step by step."],
        with = { L["The Dungeon Set 2 chain for your class"], L["Keys for the dungeons it visits"] }, without = { L["Raid attunements"], L["Other dungeon quests"] },
        show = { true, false, true }, where = "both", raids = false, extra = "set2", order = "complete", first = { L["The chain of your dungeon set"], FEWEST, LEAST } },
    { id = "custom", image = "Custom", name = L["Custom"], short = L["You choose"], quote = L["I know what I want."],
        text = L["Choose what is on your route and what comes first, or one dungeon, attunement or key before all others."],
        with = { L["Any mix of quests"], L["Any order"], L["One goal first, if you like"] }, without = {}, custom = true },
}

function P.Find(id) for _, who in ipairs(P.LIST) do if who.id == id then return who end end end
function P.Current() return P.Find(ns.db.profile.persona) end

-- Whether a persona turns a goal on, and whether its filters show it too.
local function on(who, entry)
    if who.raids == false and entry.kind == "raid" then return false end
    return entry.key == who.extra or not entry.optional
end
-- What is on the route, in the words of a custom one.
local PARTS = { "attunements", "dungeons", "extras" }
local function part(entry) return entry.key == "set2" and "set2" or PARTS[ns.Chains.Class(entry)] end
function P.Content()
    local p, out = ns.db.profile, {}
    for _, entry in ipairs(ns.Instances) do
        if (entry.attune or entry.classSets or entry.weekly) and entry.open ~= false and p.show[ns.Chains.Class(entry)] ~= false and E.Enabled(entry) then out[part(entry)] = true end
    end
    out.outside = p.where == "outside" or nil
    return out
end
-- The goal a persona is about, which the live planner puts before all others.
function P.Front() local who = P.Current(); return who and who.extra and ns.db.profile.order == who.order and who.extra or nil end
function P.Empty(c) return not (c.attunements or c.dungeons or c.set2) end

-- c: see P.Content. A goal the player turned off stays off, unless its part was off and is wanted now.
function P.Custom(c, order)
    if P.Empty(c) then return end
    local p, was, who = ns.db.profile, P.Content(), P.Current()
    for _, entry in ipairs(ns.Instances) do
        local name = part(entry)
        if name == "set2" then p.goals.set2 = c.set2 or nil
        elseif c[name] and not entry.optional and (not was[name] or who and who.raids == false and entry.kind == "raid") then p.goals[entry.key] = nil end
    end
    p.show = { c.attunements == true, c.dungeons == true, (c.dungeons or c.set2) == true }
    p.where = c.outside and "outside" or p.where == "inside" and "inside" or "both"
    p.order, ns.db.char.pin = order, nil
    P.Choose("custom")
end

-- c: what a custom route has on it, while the player still chooses.
function P.Wants(who, entry, c)
    if who.custom then return (c or P.Content())[part(entry)] == true and (not entry.optional or entry.key == "set2" or E.Enabled(entry)) end
    return on(who, entry) and who.show[ns.Chains.Class(entry)]
end

-- The persona whose filters and goals are still as it set them. Nil once the player changed one.
function P.Kept()
    local who, p = P.Current(), ns.db.profile
    if not who or who.custom then return who end
    if p.where ~= who.where or p.order ~= who.order then return end
    for i, show in ipairs(who.show) do if (p.show[i] ~= false) ~= show then return end end
    for _, entry in ipairs(ns.Instances) do if entry.open ~= false and not entry.weekly and E.Enabled(entry) ~= on(who, entry) then return end end
    return who
end

-- The prepared order for what is shown now, or nil when the live planner decides: the set chain,
-- which Attune only builds in the game and which differs by class.
function P.Order()
    local p = ns.db.profile
    local dungeon, raid = p.show[2] ~= false, p.show[3] ~= false
    if raid and not dungeon then return end
    local id = p.where == "outside" and "trailblazer" or dungeon and (raid and "completionist" or "dungeon") or "raider"
    return ns.Route.Order((ns.Orders[ns.Adapter.faction()] or {})[id])
end

function P.Choose(id)
    local who, p = P.Find(id), ns.db.profile
    if not who then return end
    p.persona = id
    if not who.custom then
        p.show, p.where, p.goals, p.order, ns.db.char.pin = { unpack(who.show) }, who.where, { weekly = (p.goals or {}).weekly }, who.order, nil -- the weekly quest goes with any of them
        for _, entry in ipairs(ns.Instances) do
            local want = on(who, entry)
            if want == (entry.optional == true) then p.goals[entry.key] = want end
        end
    end
    ns.Log("persona: %s", id)
    E.aimed = nil
    E.Refresh("settings"); ns.UI.Refresh()
end
