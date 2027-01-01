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

-- The name of what leads the route: the persona, or the order for someone without one.
function W.Lead()
    local who = ns.Personas.Current()
    return not who and W.Order() or ns.Personas.Kept() and who.name or L["%s, changed by you"]:format(who.name)
end
-- What can come first on a route, as cards for a custom one. The personas bring theirs.
W.ORDERS = {
    { id = "short", title = L["Fastest route"], description = L["The least time in all. Every goal moves forward along the way."] },
    { id = "complete", title = L["Complete dungeons"], description = L["Every quest before a dungeon, and the fewest runs."] },
    { id = "attunements", title = L["Attunements first"], description = L["Attunements and keys as soon as possible, then the rest on the fastest route."] },
    { id = "complete-attunements", title = L["Complete dungeons, then attunements"], description = L["The fewest runs. Attunements and keys come early where they fit in."] },
    { id = "attunements-complete", title = L["Attunements, then complete dungeons"], description = L["Attunements and keys as soon as possible. Every quest before a dungeon."] },
}
function W.Order(id)
    id = id or ns.db.profile.order
    for _, o in ipairs(W.ORDERS) do if o.id == id then return o.title end end
end

-- Why the route comes back to the dungeon of this stop: when, and the names of the quests for it. nil when this is the last run there. stop: a stop of the route, which can be a later run.
function W.Return(route, stop)
    if not (stop and stop.place.instance and route and route.visits) then return end
    local nth, last = 0, nil
    for _, s in ipairs(route.stops) do
        if s.key == stop.key and last ~= s.key then nth = nth + 1 end
        last = s.key
        if s == stop then break end
    end
    for _, row in ipairs(route.visits) do
        local more = row.n - nth
        if row.key == stop.key and nth > 0 and more > 0 then
            local after, names = row.after[nth + 1] and W.Step(row.after[nth + 1]), {}
            for _, q in ipairs(row.quests[nth + 1] or {}) do names[#names + 1] = W.Quest(q) end
            local text = after and L["You come back here after: %s"]:format(after) or L["Your route comes back here later."]
            if more > 1 then text = after and L["You come back here %d more times, first after: %s"]:format(more, after) or L["Your route comes back here %d more times."]:format(more) end
            return text, names[1] and table.concat(names, ", ") or nil
        end
    end
end

-- How long a dungeon takes, once the player's own runs tell. nil before: a guess is worse than nothing.
function W.Run(stop)
    if (stop.runs or 0) >= ns.Learn.SURE then return L["%s run, from your last %d"]:format(W.Time(stop.work), stop.runs) end
end
-- Everything the addon learned about times, a line each.
function W.Times()
    local out, runs = {}, ns.Engine.Runs()
    for _, e in ipairs(ns.Runnable) do
        local own = runs[e.key]
        if own then
            out[#out + 1] = own[2] >= ns.Learn.SURE and L["%s: %s, runs measured: %d"]:format(W.Goal(e), W.Time(own[1]), own[2])
                or L["%s: %d of %d runs measured"]:format(W.Goal(e), own[2], ns.Learn.SURE)
        end
    end
    local roads, count = ns.Engine.Roads()
    local off = math.floor((roads - 1) * 100 + 0.5)
    if count > 0 then
        out[#out + 1] = off > 0 and L["Riding: %d%% longer than estimated, rides measured: %d"]:format(off, count)
            or off < 0 and L["Riding: %d%% shorter than estimated, rides measured: %d"]:format(-off, count) or L["Riding: as estimated, rides measured: %d"]:format(count)
    end
    return out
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

-- The flag of a quest that only some crafters are offered.
local TRADE = { Blacksmith = L["Blacksmith"], Weaponsmith = L["Weaponsmith"] }
-- Who gives a reputation when defeated, by faction id: see ns.Earn.
local FOES = { [576] = L["Deadwood furbolgs"] }
local STANDING = { [0] = L["Neutral"], [3000] = L["Friendly"], [9000] = L["Honored"], [21000] = L["Revered"], [42000] = L["Exalted"] }
function W.Standing(points) return STANDING[points or 0] or tostring(points) end
function W.Faction(step) return A.factionName(tonumber(step.where)) or L["a faction"] end
-- The reputation still missing, or nil when the game does not say what the player has.
function W.Missing(step)
    local have = A.reputation(tonumber(step.where))
    return have and math.max(0, (step.ref or 0) - have)
end
-- What helps to earn a reputation: { title, detail, stop }. The first one can go on the route. Nil when the addon knows none.
function W.Ways(step, route)
    local id = tonumber(step.where)
    local way = ns.Earn[id]
    if not way then return end
    local take, out, foes = ns.Quests[way.quest].take, {}, FOES[id] or L["its enemies"]
    local quest = A.questDone(way.quest) ~= true and A.questName(way.quest)
    out[1] = { title = quest and L["Defeat %s, and do %s for %s"]:format(foes, quest, take[4]) or L["Defeat %s"]:format(foes),
        detail = L["%s (%d, %d)"]:format(A.mapName(take[1]) or "?", math.floor(take[2] + 0.5), math.floor(take[3] + 0.5)) }
    for _, e in ipairs(ns.Instances) do
        if e.key == way.run then
            out[2] = { title = L["Run %s"]:format(W.Goal(e)), detail = L["Its furbolgs and bosses give reputation too"] }
            for i, s in ipairs(route.stops) do if s.place.instance == e then out[2].stop = out[2].stop or i end end
        end
    end
    return out
end
-- How many quests of a goal wait for a step.
function W.Waiting(step, goal)
    local n, seen = 0, {}
    for _, s in ipairs(goal.order) do
        local hit = false
        for _, list in ipairs { s.needs, s.also or {} } do for _, id in ipairs(list) do hit = hit or goal.steps[id] and goal.steps[id].same == step.same end end
        if hit and ns.Chains.QUEST[s.type] and not s.shut and not seen[s.ref] and not ns.Engine.done[s.id] then seen[s.ref] = true; n = n + 1 end
    end
    return n == 1 and L["1 quest for %s waits for it"]:format(W.Goal(goal.entry)) or n > 1 and L["%d quests for %s wait for it"]:format(n, W.Goal(goal.entry)) or W.Goal(goal.entry)
end
-- plain: without its color, inside a sentence that has one.
function W.Quest(ref, plain)
    local quest, trade = ref and A.questName(ref), ref and ns.Trades[ref]
    if not quest or not trade then return quest end
    return L["%s · %s"]:format(quest, plain and TRADE[trade.name] or "|cff8fc7e8" .. TRADE[trade.name] .. "|r")
end
function W.Step(step)
    local kind, ref = step.type, step.ref
    if step.tool then
        local item = W.Item(step.makes and (A.itemCount(ref) or 0) == 0 and (A.itemCount(step.makes) or 0) > 0 and step.makes or ref)
        local quest = A.questName(step.quest)
        return quest and L["Take %s from your bank, for %s"]:format(item, quest) or L["Take %s from your bank"]:format(item)
    end
    if ns.Chains.QUEST[kind] then
        local quest = W.Quest(ref) or L["a quest"]
        if step.drop and (kind == "Pick Up" or kind == "Quest") then
            local item, from = step.item and A.itemName(step.item) or L["the quest item"], step.drop ~= true and npc(step.drop)
            if step.item and (A.inBags(step.item) or 0) > 0 then return L["Use %s from your bags to start the quest %s"]:format(item, quest) end
            if step.item and (A.itemCount(step.item) or 0) > 0 then return L["Take %s from your bank, then use it to start the quest %s"]:format(item, quest) end
            return from and L["Kill %s, loot %s, then use it to start the quest %s"]:format(from, item, quest)
                or L["Loot %s from the enemies inside, then use it to start the quest %s"]:format(item, quest)
        end
        if kind == "Pick Up" then return L["Accept %s"]:format(quest) end
        if kind == "Turn In" then return L["Hand in %s"]:format(quest) end
        if kind == "Work" then return L["Do the objectives of %s"]:format(quest) end
        return L["Complete %s"]:format(quest)
    end
    if step.goods then
        local item, bags = ref and A.itemName(ref) or L["an item"], A.inBags(ref) or 0
        if bags >= step.count then return L["%s (%d in your bags)"]:format(item, bags) end
        local text = (A.itemCount(ref) or 0) >= step.count and L["Take %s from your bank (%d of %d in your bags)"]
            or step.goods == "craft" and L["Craft %s or buy it at the auction house (%d of %d)"] or L["Buy %s at the auction house or gather it (%d of %d)"]
        text = text:format(item, math.min(bags, step.count), step.count)
        local quest = step.quest and A.questName(step.quest)
        return quest and L["%s, for %s"]:format(text, quest) or text
    end
    if kind == "Item" then
        return L["Collect %s (%d of %d)"]:format(ref and A.itemName(ref) or L["an item"], math.min(ref and A.itemCount(ref) or 0, step.count), step.count)
    end
    if kind == "Kill" then return L["Defeat %s"]:format(ref and npc(ref) or L["the target"]) end
    if kind == "Interact" then return L["Speak with %s"]:format(ref and npc(ref) or L["the contact"]) end
    if kind == "Click" then return L["Use %s"]:format(step.text ~= "" and step.text or L["the object"]) end
    if kind == "Attune" then return L["Finish the part before this one"] end
    if kind == "Earn" then
        local left, foes = W.Missing(step), FOES[tonumber(step.where)] or L["its enemies"]
        if left == 0 then return L["Reach %s with %s"]:format(W.Standing(step.ref), W.Faction(step)) end
        return left and L["Defeat %s nearby until %s: %d reputation to go"]:format(foes, W.Standing(step.ref), left) or L["Defeat %s nearby until %s"]:format(foes, W.Standing(step.ref))
    end
    return step.text ~= "" and step.text or kind
end

-- The guide puts the names of people and enemies in braces. They stand out in every list.
function W.Tint(text) return (text:gsub("{(.-)}", "|cffff9e80%1|r")) end
-- What the guide knows about a step: { quests, what, where, how }, see Data/Guide.lua. Never nil.
local NOTHING = { quests = {} }
function W.About(step) return step.part or not step.goods and not step.tool and step.ref and ns.Steps[step.type .. ":" .. step.ref] or NOTHING end
-- The single actions of a step, in order. Each is the step itself with a part of its own: part, nth of parts, finished.
-- A step with one action is its only part.
function W.Parts(step)
    local about = W.About(step)
    if step.part or not about.parts then return { step } end
    local out, last, open = {}, 0, false
    for i, part in ipairs(about.parts) do
        part.quests = about.quests
        local p = setmetatable({ part = part, nth = i, parts = #about.parts, loose = about.any == true }, { __index = step })
        p.finished = ns.Engine.PartDone(p)
        if p.finished then last = i else open = true end
        out[i] = p
    end
    if not about.any then for i = 1, last - 1 do out[i].finished = true end; open = last < #out end
    if not open then out[#out].finished = false end -- the step itself is not done yet
    return out
end
-- The quests of this character that a step is for, those in the log first. A finished one is only named when no other is left.
local function whose(step)
    if step.tool or step.kit then return { step.quest } end
    if ns.Chains.QUEST[step.type] then return { step.ref } end
    local held, open, all = {}, {}, {}
    for _, q in ipairs(W.About(step).quests) do
        local side = ns.Quests[q] and ns.Quests[q].side
        if not side or side == A.faction() then
            all[#all + 1] = q
            if not A.questDone(q) then open[#open + 1] = q end
            if A.onQuest(q) then held[#held + 1] = q end
        end
    end
    return held[1] and held or open[1] and open or all
end
-- The names of those quests. nil when the step names its quest itself.
function W.Whose(step)
    if ns.Chains.QUEST[step.type] and step.type ~= "Work" and not (step.part and step.part.what) then return end
    local out = {}
    for _, q in ipairs(whose(step)) do out[#out + 1] = W.Quest(q, true) end
    return out[1] and L["For %s"]:format(table.concat(out, ", ")) or nil
end
-- What to do, in full: whom to kill, what to click or use. W.Step is the same in short, for titles and lists.
function W.Do(step)
    local about = W.About(step)
    local what = about.what
    if not what then return W.Step(step) end
    for _, q in ipairs(about.goal and about.quests or {}) do
        local _, have, need = nil, nil, nil
        if A.onQuest(q) then _, have, need = A.goal(q, about.goal, about.no) end
        if need and need > 1 then return L["%s (%d of %d)"]:format(W.Tint(L[what]), have, need) end
    end
    if step.type == "Item" and (step.count or 1) > 1 and (not step.part or step.nth == step.parts) then return L["%s (%d of %d)"]:format(W.Tint(L[what]), math.min(A.itemCount(step.ref) or 0, step.count), step.count) end
    return W.Tint(L[what])
end
-- Where that is, in words. In a dungeon no waypoint works, but the game's own map shows the bosses.
function W.Spot(step)
    local about = W.About(step)
    local where = about.where and W.Tint(L[about.where])
    if about.boss and step.place and step.place.instance then where = where and L["%s · %s"]:format(where, L["Boss: see the dungeon map"]) or L["Boss: see the dungeon map"] end
    return where
end
function W.How(step) local how = W.About(step).how; return how and W.Tint(L[how]) end
-- The item to use for a step that the player has neither in the bags nor in the bank, or nil.
function W.Without(step)
    for _, q in ipairs(step.type ~= "Pick Up" and not step.tool and not step.goods and whose(step) or {}) do
        for _, t in ipairs(A.onQuest(q) and ns.Guide[q] and ns.Guide[q].tools or {}) do
            local needed = step.type ~= "Turn In" and not A.questReady(q) or step.type == "Turn In" and t[3]
            if needed and (A.itemCount(t[1]) or 0) == 0 and (not t[2] or t[2] == 0 or (A.itemCount(t[2]) or 0) == 0) then return t[1] end
        end
    end
end
-- What to know when taking a quest or handing it in, and what is missing. nil when there is nothing to say.
function W.Hint(step)
    if step.part and step.part.what and not step.part.use then return end
    local out = {}
    local about = not (step.part and step.part.what) and step.type == "Pick Up" and ns.Guide[step.ref]
    if about and about.visits then out[#out + 1] = L["This quest takes %d visits"]:format(about.visits) end
    local item = W.Without(step)
    if item then out[#out + 1] = L["You need %s, and it is not in your bags or your bank"]:format(W.Item(item)) end
    return out[1] and table.concat(out, ". ") or nil
end
-- The zone and the point of an action outside.
function W.At(step)
    local at = W.About(step).at
    return at and L["%s (%.0f, %.0f)"]:format(A.mapName(at[1]) or W.Place(step), at[2], at[3]) or W.Where({ place = step.place })
end
-- Where in the zone or dungeon, and for which quest. On a line of its own: what to know for it.
function W.Detail(step)
    local about, out = W.About(step), {}
    if about.what and step.place and not step.place.instance then out[1] = W.At(step) end
    out[#out + 1] = W.Spot(step)
    out[#out + 1] = W.Whose(step)
    local text = out[1] and table.concat(out, " · ") or nil
    if about.how then return text and text .. "\n" .. W.How(step) or W.How(step) end
    return text
end
-- What completes a step. Second: whether the addon sees it by itself. Otherwise the player says so.
function W.Proof(step)
    local part, kind = step.part, step.type
    if step.ride then return L["Done when you get there."], true end
    if step.way == "in" then return L["Done when you are inside. You can also click Done."], true end
    if step.way then return L["Done when you get there. You can also click Done."], true end
    -- The last action ends with the step itself.
    if part and not step.loose and step.nth == step.parts then part = nil end
    if part then
        if part.item then return L["Done when you have %s."]:format(W.Item(part.item)), true end
        if part.taken then return L["Done when the quest is in your log."], true end
        if part.goal then return L["Done when your quest log counts it."], true end
        if part.boss then return L["Done when the boss is dead."], true end
        return L["The game does not report this. Click Done when you did it."], false
    end
    if step.goods or step.tool then return L["Done when it is in your bags."], true end
    if kind == "Pick Up" then return L["Done when you accept the quest."], true end
    if kind == "Turn In" or kind == "Quest" then return L["Done when you hand in the quest."], true end
    if kind == "Work" and (ns.Needs[step.ref] or {}).fetch then return L["Done when your quest log counts it."], true end
    if kind == "Work" then return L["Done when the quest is ready to hand in."], true end
    if kind == "Item" then return (step.count or 1) > 1 and L["Done when you have %d of %s."]:format(step.count, W.Item(step.ref)) or L["Done when you have %s."]:format(W.Item(step.ref)), true end
    if kind == "Kill" and ns.Poisons[step.ref] then return L["Done when you have the poison."], true end
    if kind == "Kill" then return L["Done when Attune counts the kill."], true end
    if kind == "Interact" or kind == "Click" then return L["Done when Attune counts it."], true end
    if kind == "Rep" or kind == "Earn" then return L["Done when your reputation is high enough."], true end
end
-- Everything about one step, in the order a player asks: what, where, how, what to have, what comes next, for which quest, what completes it.
-- The mouseover shows a part of it, the details window all. title: the words of the row, when it has its own.
local TONE = { gold = "|cffffd100", teal = "|cff5ce0cc", green = "|cff7fd48b", amber = "|cffffb347", dim = "|cff808080", link = "|cff8fc4ee" }
local function tone(color, text) return TONE[color] .. text:gsub("|r", "|r" .. TONE[color]) .. "|r" end
W.Tone = tone
-- A colored label with plain words after it.
local function lead(color, words, rest) return TONE[color] .. words:format("|r" .. rest) end
function W.Details(step, title)
    local d = { title = title or W.Do(step), done = step.finished == true, where = {}, have = {}, actions = {}, quests = {} }
    -- d.at, and at of a quest: { name, world point, uiMapID }, for a waypoint of its own. nil when the exact point is not known.
    local function where(text) if text then d.where[#d.where + 1] = text end end
    local function point(place) return place and place.at and not place.approximate and { name = place.name or W.Place({ place = place }), at = place.at, map = place.map } or nil end
    d.proof, d.seen = W.Proof(step)
    if step.way or step.ride then
        where(step.to); d.at = point(step.place)
        for i, text in ipairs(step.after or {}) do d.actions[i] = { text = text, now = i == 1 } end
        return d
    end
    local place, list = step.place, step.ref and not step.goods and not ns.Chains.GATE[step.type] and whose(step) or step.quest and { step.quest } or {}
    if place and place.instance then where(tone("teal", place.instance.name and place.name or place.name or "?")) elseif place and not step.goods then where(W.At(step)) end
    local own = W.About(step).at
    d.at = d.where[1] and (own and not (place and place.instance) and { name = W.Name({ place = place, steps = { step } }) or W.Place({ place = place }), at = ns.Travel.ToWorld(own[1], own[2] / 100, own[3] / 100), map = own[1] } or point(place))
    where(W.Spot(step))
    d.how = W.How(step)
    for _, q in ipairs(list) do
        local about, quest = ns.Guide[q] or {}, ns.Quests[q] or {}
        local give = step.type ~= "Turn In" and type(quest.give) == "table" and quest.give[4] and quest.give or nil
        d.quests[#d.quests + 1] = { at = give and { name = give[4], at = ns.Travel.ToWorld(give[1], give[2] / 100, give[3] / 100), map = give[1] }, name = W.Quest(q, true) or L["a quest"], story = about.text and L[about.text],
            back = step.type ~= "Turn In" and type(quest.give) == "table" and quest.give[4] and L["%s, %s (%.0f, %.0f)"]:format(W.Tint("{" .. quest.give[4] .. "}"), A.mapName(quest.give[1]) or "?", quest.give[2], quest.give[3]) or nil }
        for _, t in ipairs(step.type ~= "Pick Up" and not step.tool and not step.goods and about.tools or {}) do
            local made = t[2] and t[2] ~= 0 and (A.itemCount(t[2]) or 0) > 0
            if step.type == "Turn In" then made = not t[3] elseif A.questReady(q) then made = true end -- some are only for the hand-in
            local bags, all = A.inBags(t[1]) or 0, A.itemCount(t[1]) or 0
            if not made then d.have[#d.have + 1] = { W.Item(t[1]), bags > 0 and "bags" or all > 0 and "bank" or "missing" } end
        end
    end
    local whole = step.part and getmetatable(step) and getmetatable(step).__index or nil
    for _, p in ipairs(type(whole) == "table" and W.Parts(whole) or {}) do
        d.actions[#d.actions + 1] = { text = W.Do(p), done = p.finished, now = p.nth == step.nth }
    end
    return d
end
local HAVE = { bags = { "green", L["In your bags: %s"] }, bank = { "amber", L["In your bank: %s"] }, missing = { "amber", L["Missing: %s"] } }
function W.HaveLine(h) return lead(HAVE[h[2]][1], HAVE[h[2]][2], h[1]) end
W.TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t "
-- The mouseover: short lines to scan, in the colors that the windows use. hint: what a click does, or nil.
function W.Tip(step, title, hint)
    local d = W.Details(step, title)
    local out = { d.done and W.TICK .. tone("dim", d.title) or tone("gold", d.title) }
    local function add(text, gap) if text then out[#out + 1] = (gap and "\n" or "") .. text end end
    for _, text in ipairs(d.where) do add(text) end
    add(d.how)
    if not d.done then
        for i, h in ipairs(d.have) do add(W.HaveLine(h), i == 1) end
        local after, more = false, 0
        for _, a in ipairs(d.actions) do
            if after and not a.done then more = more + 1; if more == 1 then add(lead("gold", L["Next: %s"], a.text), #d.have == 0) end end
            after = after or a.now
        end
        if more > 1 then add(tone("dim", more == 2 and L["1 more step"] or L["%d more steps"]:format(more - 1))) end
    end
    local names = {}
    for i, q in ipairs(d.quests) do if i <= 2 then names[i] = q.name end end
    if names[1] then add(lead("dim", #d.quests == 1 and L["Quest: %s"] or L["Quests: %s"], table.concat(names, ", ")), true) end
    if #d.quests > 2 then add(tone("dim", L["and %d more"]:format(#d.quests - 2))) end
    if d.quests[1] and d.quests[1].back then add(lead("dim", L["Hand in to: %s"], d.quests[1].back)) end
    if not d.done and d.proof then add(d.seen and tone("dim", d.proof) or tone("amber", d.proof), not names[1]) end
    if #out == 1 then return end
    if hint then add(tone("dim", hint), true) end
    return table.concat(out, "\n")
end
-- Whether the guide names this item, so the windows wait for its name.
local named
function W.Named(item)
    if not named then
        named = {}
        for _, about in pairs(ns.Guide) do
            for _, t in ipairs(about.tools or {}) do named[t[1]] = true; if t[2] then named[t[2]] = true end end
            for _, b in ipairs(about.bring or {}) do named[b[1]] = true end
        end
    end
    return named[item] == true
end

-- A step that waits on a level, a reputation or something else the route cannot walk to.
-- goal: names the quest that waits, when there is one.
function W.Gate(step, goal)
    if step.shut then return L["%s is only for the other faction. Please report this quest."]:format(A.questName(step.ref) or tostring(step.ref)) end
    local text
    if step.type == "Level" then text = L["Level %d. You are level %d."]:format(step.ref or 0, A.level() or 0)
    elseif step.type == "Rep" then
        local left = W.Missing(step)
        text = left and L["%s: %d more reputation to %s"]:format(W.Faction(step), left, W.Standing(step.ref)) or L["%s: your reputation is not known"]:format(W.Faction(step))
        if goal == nil then return text end
    elseif step.type == "Gold" then text = L["%d gold. You have %d."]:format(math.ceil((step.ref or 0) / 10000), math.floor((A.money() or 0) / 10000))
    else return W.Step(step) end
    local quest = step.quest
    for _, s in ipairs(not quest and goal and goal.order or {}) do
        for _, id in ipairs(s.needs) do if id == step.id and ns.Chains.QUEST[s.type] then quest = quest or s.ref end end
    end
    local name = W.Quest(quest, true)
    return name and L["%s needs: %s"]:format(name, text) or text
end

function W.Leg(leg)
    local to = leg.name or "?"
    if leg.guess then return L["Wait for %s if it is not ready yet"]:format(leg.tool or to) end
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

-- The next dungeon --------------------------------------------------------------------------------------------
local SAVES = { [2] = L["Saves a second visit to %s."], [3] = L["Saves a third visit to %s."], [4] = L["Saves a fourth visit to %s."] }
local NEEDS = { [2] = L["Needs a second visit to %s."], [3] = L["Needs a third visit to %s."], [4] = L["Needs a fourth visit to %s."] }
-- Why a dungeon should come next, or what it costs to go there instead of the best one. Visits and travel are compared, never as times.
function W.Why(v, all)
    local best, base, out = all.best, all.base, {}
    if v == best then
        local fewest = true
        for _, x in ipairs(all.list) do if x.all < v.all and not x.locked then fewest = false end end
        local where, n = ns.Runs.More(base, v)
        if v.locked then out[1] = L["Someone in your group needs the %s."]:format(W.Item(v.locked))
        elseif v ~= base and where and v.all < base.all then out[1] = (SAVES[n] or L["Saves another visit to %s."]):format(where)
        elseif not fewest then out[1] = L["Fewer dungeon visits would cost much more travel."]
        else out[1] = L["No other choice needs fewer dungeon visits."] end
    elseif v.locked then out[1] = L["Someone in your group needs the %s."]:format(W.Item(v.locked))
    else
        local where, n = ns.Runs.More(v, best)
        if v.all > best.all and where then out[1] = (NEEDS[n] or L["Needs another visit to %s."]):format(where)
        elseif v.all < best.all then out[1] = L["Fewer dungeon visits, but much more travel."]
        else
            local more = v.secs - best.secs
            out[1] = L["As many dungeon visits."] .. " " .. (math.abs(more) < best.secs * ns.Runs.SAME and L["About the same travel."] or more > 0 and L["More travel."] or L["Less travel."])
        end
    end
    out[#out + 1] = (v.lack or 0) > 0 and (v.lack == 1 and L["Drop 1 quest first."] or L["Drop %d quests first."]:format(v.lack)) or v.stops == 0 and L["You can go now."] or v.stops == 1 and L["1 stop first."] or L["%d stops first."]:format(v.stops)
    if v.quests > 0 then out[#out + 1] = v.quests == 1 and L["Finishes 1 quest."] or L["Finishes %d quests."]:format(v.quests) end
    return table.concat(out, " ")
end
-- What is ready to hand in, along the route: the places before the next dungeon, and how many quests after it.
-- after: the dungeon, when all of those come before the one that follows it. The last one is the key of that dungeon.
function W.HandIns(route)
    local out, later, told, dungeon, second = {}, 0, {}, nil, false
    for _, stop in ipairs(route.stops) do
        if stop.place.instance then
            if not dungeon then dungeon = stop elseif stop.key ~= dungeon.key then second = second or later end
        end
        -- What is handed in inside the next dungeon belongs to that run.
        if stop ~= dungeon then
            local here = false
            for _, s in ipairs(stop.steps) do
                if (s.type == "Turn In" or s.type == "Quest") and s.ref and not told[s.ref] and A.onQuest(s.ref) and A.questReady(s.ref) then
                    told[s.ref] = true
                    if dungeon then later = later + 1 else here = true end
                end
            end
            local name = here and (W.Name(stop) or W.Place(stop))
            if name and not told[name] then told[name] = true; out[#out + 1] = name end
        end
    end
    -- A route that goes on after its last stop may hold more of them.
    return out, later, dungeon and not route.more and (not second or second == later) and dungeon.place.name or nil, dungeon and dungeon.key
end
W.PLACES = 4 -- how many places are named
-- The lines around the next dungeon: where to hand in first, and what can wait. nil for each when there is nothing.
function W.First(places)
    if #places == 0 then return end
    local names = table.concat(places, ", ", 1, math.min(#places, W.PLACES))
    return #places > W.PLACES and L["%s and %d more"]:format(names, #places - W.PLACES) or names
end
function W.Later(n, after, more)
    if n == 0 then return end
    if more then return L["Later on your route: %d or more hand-ins."]:format(n) end
    if after then return (n == 1 and L["Later on your route: 1 hand-in, after %s."] or L["Later on your route: %d hand-ins, after %s."]):format(unpack(n == 1 and { after } or { n, after })) end
    return n == 1 and L["Later on your route: 1 hand-in."] or L["Later on your route: %d hand-ins."]:format(n)
end
function W.NotYet(no, log)
    local free = math.max(0, log.max - log.have)
    return L["Not yet: needs %d free places in your quest log, you have %d."]:format(no.need, free)
end

-- Room in the quest log: one sentence for the tracker, one for the route window. nil while there is enough.
function W.Full(route)
    local stop, log = route.over, route.log
    if route.clearing and not (stop and stop.number == 1) then
        local for_, lack = route.clearing.name, (route.clearing.free or 0) - (log.max - log.have)
        if for_ and lack > 0 and #W.Spare() >= lack then
            local more = L["Making room first, until %d places are free for the quests in %s."]:format(route.clearing.free, for_)
            return L["Making room in your quest log: %d of %d."]:format(log.have, log.max), more .. " "
                .. (lack == 1 and L["Dropping 1 quest that is not on your route makes the room at once."] or L["Dropping %d quests that are not on your route makes the room at once."]:format(lack))
        end
        return L["Making room in your quest log: %d of %d."]:format(log.have, log.max), route.clearing.name and L["Making room first, until %d places are free for the quests in %s."]:format(route.clearing.free, route.clearing.name)
                or L["Making room first, until %d places are free."]:format(route.clearing.free or ns.Route.ROOM)
    elseif stop and stop.number == 1 and log.have >= log.max then
        local n = stop.load - log.max
        local text = n == 1 and L["Your quest log is full. Drop or hand in 1 quest first."] or L["Your quest log is full. Drop or hand in %d quests first."]:format(n)
        return #W.Spare() > 0 and text .. " " .. L["The Route tab shows which ones are not on your route."] or text,
            n == 1 and L["The next quest does not fit. Drop or hand in 1 quest to go on."] or L["The next quests do not fit. Drop or hand in %d quests to go on."]:format(n)
    elseif stop then
        return L["Stop %d brings your quest log to %d quests. It holds %d. Drop or hand in %d first."]:format(stop.number, stop.load, log.max, stop.load - log.max)
    end
end

-- The quests in the log that the route does not need: { id, name, ready, why }. Those ready to hand in come first.
-- Kept until the next plan: a quest taken or dropped leads to one.
local spare = {}
function W.Spare()
    local E, mine, off, out = ns.Engine, {}, {}, {}
    if spare.route == E.route then return spare.list end
    local function mark(goals, set)
        for _, g in ipairs(goals or {}) do
            local want = not ns.Chains.Complete(g, E.done) and ns.Chains.Wanted(g, E.done) or {}
            for _, s in ipairs(g.order) do if s.ref and ns.Chains.QUEST[s.type] and want[s.id] then set[s.ref] = set[s.ref] or g end end
        end
    end
    mark(E.active, mine)
    local shut = {}
    for _, g in ipairs(E.goals or {}) do if g.entry.open ~= false and not E.Enabled(g.entry) then shut[#shut + 1] = g end end
    mark(shut, off)
    for i, q in ipairs(A.questsHeld()) do
        if not mine[q.id] then
            q.at, q.off, q.why = i, off[q.id], q.ready and L["Ready to hand in"] or off[q.id] and L["For %s, which is turned off"]:format(W.Goal(off[q.id].entry)) or L["Not on your route"]
            out[#out + 1] = q
        end
    end
    table.sort(out, function(a, b) if a.ready ~= b.ready then return a.ready end return a.at < b.at end)
    spare.route, spare.list, spare.clean = E.route, out, nil
    return out
end
-- Those of them that can go to make room: no quest for a dungeon or raid, and none that leads to one, whether that goal is on or off.
-- What the player kept with "Not now" is left out.
-- Second: the ones for goals that are turned off. The player may still want them.
function W.Cleanup()
    local list, E = W.Spare(), ns.Engine
    if not spare.clean then
        local chain, out, off, kept = {}, {}, {}, ns.db.char.kept or {}
        for _, g in ipairs(E.goals or {}) do for _, s in ipairs(g.order) do if s.ref and ns.Chains.QUEST[s.type] then chain[s.ref] = true end end end
        for _, q in ipairs(list) do
            if q.off then off[#off + 1] = q elseif not (kept[q.id] or chain[q.id] or ns.Quests[q.id] or q.group) then out[#out + 1] = q end
        end
        spare.clean, spare.off = out, off
    end
    return spare.clean, spare.off
end
-- Asked before the route leaves quests behind for want of room: how many there are here, and how many can go. nil when there is nothing to ask,
-- also once the player said no to all of these.
function W.Offer()
    local E = ns.Engine
    local here = E.route and E.route.later and E.route.later.n
    if not here then return end
    local n = #W.Cleanup()
    if n > 0 then return here, n end
end
function W.NotNow()
    ns.db.char.kept = ns.db.char.kept or {}
    for _, q in ipairs((W.Cleanup())) do ns.db.char.kept[q.id] = true end
    spare.clean = nil
end
-- Blackrock Spire is two dungeons, so its own name is not in the data. The others are parts of one.
function W.Whole(parts) return parts[1].of and W.Goal(parts[1].of) or L["Blackrock Spire"] end
W.PART = { lbrs = L["Lower"], ubrs = L["Upper"], dmeast = L["East"], dmwest = L["West"], dmnorth = L["North"], stratlive = L["Live"], stratdead = L["Undead"] }

-- brief: for the tracker, where the quest an item is for comes second.
function W.Title(stop, brief)
    if stop.place.instance then return L["Run %s"]:format(stop.place.name) end
    local steps, said = {}, {} -- two versions of one quest count once, as in W.Lines
    for _, s in ipairs(stop.steps) do
        local text = s.either and W.Step(s)
        if not text or not said[text] then steps[#steps + 1] = s end
        if text then said[text] = true end
    end
    for _, s in ipairs(steps) do
        local left = s.type == "Earn" and W.Missing(s)
        if left then return L["Earn %d reputation with %s"]:format(left, W.Faction(s)) end
    end
    if #steps == 1 then
        if brief and steps[1].goods then return W.Short(steps[1]) end
        return W.Step(steps[1])
    end
    if stop.place.market then return L["Get %d items before you go on"]:format(#steps) end
    local take, give = 0, 0
    for _, s in ipairs(steps) do
        if s.type == "Pick Up" or s.type == "Quest" then take = take + 1 elseif s.type == "Turn In" then give = give + 1 end
    end
    if take == #steps then return L["Take %d quests from %s"]:format(take, W.Name(stop) or W.Place(stop)) end
    if give == #steps then return L["Hand in %d quests to %s"]:format(give, W.Name(stop) or W.Place(stop)) end
    return L["%d tasks at %s"]:format(#steps, W.Name(stop) or W.Place(stop))
end

-- The numbered instructions of a stop: how to get there, then what to do.
-- Second: { [number] = "For: <goals>" } when the steps of a stop serve different goals.
-- Third: the number of the current one. Those before it are done.
-- Fourth: how many of them lead there.
-- brief: without the places, for the tracker, which shows the place on a line of its own.
-- Fifth: { [number] = step } for the lines that are a step.
-- Puts the single actions inside a dungeon in the order the player meets them. Anything without a place in it comes last.
function W.Inward(single, door)
    local order = door and ns.Inside[door.key]
    if not order then return false end
    local at = {}
    for i, p in ipairs(single) do
        local id, rank = p.type .. ":" .. tostring(p.ref), nil
        for n = p.nth or 1, 1, -1 do rank = rank or order[id .. "#" .. n] end
        at[p] = { rank or order[id] or math.huge, i }
    end
    table.sort(single, function(a, b) a, b = at[a], at[b]; if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
    return true
end
-- Inside, the next action is the first open one after the last that was done on this run, so nobody is sent back for what lies behind.
-- Once nothing is left ahead, it is the first open one. Returns it, and the open ones before it.
local function ahead(of, walk, last, now)
    local E, behind, open, from = ns.Engine, {}, {}, nil
    local function done(s) return s.finished or E.done[s.id] end
    for j = walk + 1, last do if of[j] and done(of[j]) and E.ThisRun(of[j]) then from = j end end
    local function first(a, b)
        for j = a, b do
            local s = of[j]
            if s and not done(s) then
                -- A later part proves the ones before it, so those come first.
                local held = false
                for i = walk + 1, j - 1 do held = held or of[i] and of[i].id == s.id and not s.loose and not done(of[i]) end
                if not held and E.Open(s) then return j end
            end
        end
    end
    now = from and first(from + 1, last) or first(walk + 1, last) or now
    for j = walk + 1, now - 1 do if of[j] and not done(of[j]) then behind[j] = true end end
    return now, behind
end

-- The last value: the lines that lie behind the player, still to be done.
function W.Lines(stop, brief)
    if stop.lines then return stop.lines, {}, 1, stop.walk or 1, {}, {} end
    local E = ns.Engine
    local trip = E.trip and E.route and stop == E.route.stops[1] and E.trip.key == stop.key and E.trip or nil
    local out, whom, now, of = {}, {}, nil, {}
    local legs, steps = trip and trip.legs or stop.legs or {}, trip and trip.steps or stop.steps
    -- Once the player has arrived, the walk only comes back when they really leave: no flipping at the edge.
    if not trip and stop.number == 1 and #legs == 1 then
        if legs[1].secs < 5 then W.at = stop.key elseif legs[1].secs > 20 and W.at == stop.key then W.at = nil end
    end
    -- In the dungeon of this stop the way there is over, however the player got in.
    local door = stop.place and stop.place.instance
    local inside = trip ~= nil and door ~= nil and door.map ~= nil and A.instance() == door.map
    for i, leg in ipairs(legs) do
        local show = (leg.guess or leg.secs >= 5) and not (#legs == 1 and stop.number == 1 and W.at == stop.key)
        if trip then show = not trip.near or i < #legs end
        if show then
            -- The zones on the way, and the points that lead to a door that is hard to find, one by one.
            local way, via = {}, 0
            if leg.kind == "walk" then way, via = E.Way(stop, i) end
            for n, w in ipairs(way) do
                out[#out + 1] = w.to and L["Go to %s"]:format(A.mapName(w[1]) or "?") or W.Tint(L[w[4]])
                of[#out] = { type = "Way", way = n, leg = i, finished = trip ~= nil and (inside or n <= via) }
                if trip and not inside and i == trip.now and not trip.there and not now and n > via then now = #out end
            end
            out[#out + 1] = i == #legs and leg.kind == "walk" and W.Go(stop, leg, brief) or W.Leg(leg)
            if trip and not inside and i == trip.now and not trip.there and not now then now = #out end
        end
    end
    local area = not brief and (door and stop.place.approximate or not door and stop.approximate) and L["The waypoint marks the area, not the exact spot"]
    if area and #out > 0 then out[#out], area = L["%s. %s"]:format(out[#out], area), nil end
    -- At the door: nothing inside is asked for before the player is in.
    if door and door.map and (trip or stop.number ~= 1) then
        local entered = trip ~= nil and (inside or trip.entered == true)
        out[#out + 1] = L["Enter %s"]:format(stop.place.name)
        of[#out] = { type = "Way", way = "in", leg = #legs, finished = entered }
        local open = false
        for _, s in ipairs(steps) do open = open or not E.done[s.id] end
        if trip and open and not entered and not now then now = #out end
    end
    local walk, said = #out, {} -- two versions of one quest at the same person are one line
    local single = {}
    for _, s in ipairs(steps) do for _, p in ipairs(W.Parts(s)) do single[#single + 1] = p end end
    local inward, behind = W.Inward(single, door), {}
    for i, s in ipairs(inward and trip and single or {}) do -- what is done stays in its place, so it says so itself
        if E.done[s.id] and not s.finished then single[i] = setmetatable({ finished = true }, { __index = s }) end
    end
    for _, s in ipairs(single) do
        out[#out + 1] = brief and s.goods and W.Buy(s) or W.Do(s)
        local about, hint = W.About(s), W.Hint(s)
        local told = about.what ~= nil -- its place is in W.Detail
        -- Every step names its own person and place, whatever the line above leads to.
        local own = { place = s.place }
        if not brief and not told and not s.tool and s.place and not s.place.instance and not s.goods and s.type ~= "Earn" and (s.type ~= "Work" or s.place.name) and not doubt(s) and s.place.name ~= W.Place(own) then
            out[#out] = (s.type == "Interact" or s.type == "Kill" or not s.place.name) and L["%s in %s"]:format(out[#out], W.Where(own))
                or L["%s: %s in %s"]:format(out[#out], s.place.name, W.Where(own))
        end
        if hint then out[#out] = L["%s. %s"]:format(out[#out], hint) end
        if not brief and not told and s.drop and not (s.item and (A.itemCount(s.item) or 0) > 0) then
            out[#out] = L["%s. It may not drop every time, so you may need another run."]:format(out[#out])
        end
        if not brief and not told and s.lead and A.questDone(s.lead.ref) == false then
            local from = { place = s.lead.place }
            out[#out] = L["%s. If it is not offered, first do %s: %s"]:format(out[#out], A.questName(s.lead.ref) or tostring(s.lead.ref),
                s.lead.place and (s.lead.place.name and L["%s in %s"]:format(s.lead.place.name, W.Where(from)) or W.Where(from)) or "?")
        end
        if not (about.where and told) and (s.unsure or s.place and s.place.unsure) then out[#out] = L["%s. The exact place is not known. Check your quest log."]:format(out[#out]) end
        if area then out[#out], area = L["%s. %s"]:format(out[#out], area), nil end
        local line, first = out[#out], s.either and said[out[#out]]
        if first then out[#out] = nil elseif s.either then said[line] = #out end
        if not first then of[#out] = s end
        if (stop.goalCount or 1) > 1 and not first then whom[#out] = W.For(stop, s) end
        if not now and not s.finished and not (trip and E.done[s.id]) then now = first or #out end
    end
    -- All done: none is the current one until the new plan is there.
    if inside and inward and now and now > walk then now, behind = ahead(of, walk, #out, now) end
    return out, whom, now or trip and #out + 1 or 1, walk, of, behind
end

-- The steps a goal still needs. Kept while the finished steps are the same table.
local wants = setmetatable({}, { __mode = "k" })
local function wanted(goal)
    local done, w = ns.Engine.done, wants[goal]
    if not w or w.done ~= done then w = { done = done, want = ns.Chains.Wanted(goal, done) }; wants[goal] = w end
    return w.want
end
-- The stop of each step on the route, by id, and by what is done there: goals share quests.
local function where(route)
    local at = {}
    for i, stop in ipairs(route.stops) do
        for _, id in ipairs(stop.ids or {}) do at[id] = at[id] or i end
        for _, s in ipairs(stop.steps or {}) do if s.same then at[s.same] = at[s.same] or i end end
    end
    return at
end

-- How far a goal is, counted in quests: done is handed in, log is taken, collect is still to be taken before the next run.
-- stops and secs: what the route still has for it. run: the first dungeon stop for it. ready: whether the player can go into that dungeon.
-- brief: without ready, for the checklist, which asks for the progress of an attunement itself.
function W.Progress(goal, route, brief)
    local E, C = ns.Engine, ns.Chains
    local p, quests, order, at = { all = 0, done = 0, log = 0, collect = 0, slept = 0, stops = 0, secs = 0 }, {}, {}, where(route)
    for i, stop in ipairs(route.stops) do
        if stop.goals[goal.key] then
            p.stops, p.secs = p.stops + 1, p.secs + stop.travel
            if stop.place.instance and not p.run then p.run, p.at = stop, i end
        end
    end
    local want, slept = wanted(goal), {}
    for _, b in ipairs(route.blocked or {}) do if b.skipped then slept[b.step.same] = true end end
    for _, s in ipairs(goal.order) do
        if C.QUEST[s.type] and s.ref and not s.extra then
            local q = quests[s.ref]
            if not q then q = { ref = s.ref }; quests[s.ref] = q; order[#order + 1] = q end
            local done = E.done[s.id]
            if s.type == "Pick Up" then q.taken = q.taken or done elseif s.type ~= "Work" then q.hand = true; q.done = q.done or done end
            q.want = q.want or want[s.id] and not s.shut
            -- A long route is planned only so far. What lies after it is not in the time.
            if route.more and want[s.id] and not s.shut and not at[s.id] and not at[s.same] then p.cut = true end
            if (s.type == "Pick Up" or s.type == "Quest") and not done and not (s.place and s.place.instance) then
                q.stop = q.stop or at[s.id] or at[s.same]
                q.slept = q.slept or slept[s.same]
            end
        end
    end
    for _, q in ipairs(order) do
        -- Some goals only list taking the quest. Once it has left the log, it is handed in.
        if q.taken and not q.hand and not A.onQuest(q.ref) then q.done = true end
        if q.done or q.want or q.taken and not q.hand then
            p.all = p.all + 1
            if q.done then p.done = p.done + 1
            elseif q.taken or A.onQuest(q.ref) then p.log = p.log + 1
            elseif q.slept or q.stop and q.stop < (p.at or math.huge) then
                p.collect = p.collect + 1
                if q.slept then p.slept = p.slept + 1 end
            end
        end
    end
    -- The checklist of the run decides. It counts the quests of all goals, the items and what comes too late.
    p.ready = p.run ~= nil and p.run.lines ~= nil and p.collect == 0
    if p.run and not p.run.lines and not brief then
        local text, yes, _, short, left, only = W.Ready(route, p.run)
        p.ready = yes == true
        if not yes then p.text, p.short, p.left, p.only = text, short, left or 0, only end -- left: for all goals, collect: for this one
    end
    return p
end

-- The travel time and the stops left, in words. "Over" when the route ends before the goal does.
function W.Left(p)
    if p.stops == 0 then return "", "" end
    if p.cut then return L["over %s"]:format(W.Time(p.secs)), L["%d+ stops"]:format(p.stops) end
    return W.Time(p.secs), p.stops == 1 and L["1 stop"] or L["%d stops"]:format(p.stops)
end
-- Two short lines on what is next for a goal, and the kind: "ready", "open" or "wait". "later" can still be put first.
function W.Status(goal, route, p)
    if p.ready then
        local e = p.run.place.instance
        local own = not e.of and e.key == goal.key -- a wing is named, as another may not be ready
        return L["Ready to enter"], own and L["all quests collected"] or p.run.place.name, "ready"
    end
    -- A snoozed quest is not in time either. Anything else that is missing comes first.
    if p.slept > 0 and p.slept == p.collect and (not p.short or p.only and p.left == 0) then return L["Snoozed"], L["%d of its quests"]:format(p.slept), "wait" end
    if p.short then
        -- "Then enter" only when nothing else is missing. A wing is named.
        return p.short, p.only and p.left > 0 and p.run.place.instance.key == goal.key and L["then enter"] or p.run.place.name, p.left > 0 and "open" or "wait"
    end
    if p.collect > 0 then return L["Collect %d more"]:format(p.collect), p.run and L["then enter"] or L["on your route"], "open" end
    if p.stops > 0 then return L["On your route"], nil, "open" end
    if route.more then
        local want = wanted(goal)
        for _, s in ipairs(goal.order) do
            if want[s.id] and s.place and s.place.at and not s.shut and not ns.Chains.GATE[s.type] and ns.Chains.Ready(goal, s, ns.Engine.done) then
                return L["Later"], L["put it first to start now"], "later"
            end
        end
    end
    for _, b in ipairs(route.blocked) do
        if b.goal.key == goal.key then
            if b.skipped then return L["Snoozed"], nil, "wait" end
            return L["Waiting"], W.Gate(b.step, goal), "wait"
        end
    end
    return L["Not on your route"], nil, "wait"
end

local function goalOf(key) for _, g in ipairs(ns.Engine.goals or {}) do if g.key == key and #g.order > 0 then return g end end end
-- Whether the player should bring others: "group" for a dungeon or a raid, "elite" for an elite outside. Nil says nothing: the rank may not be known.
function W.Help(stop)
    if stop.place.instance then return "group" end
    for _, s in ipairs(stop.steps) do
        local quest = (s.type == "Work" or s.type == "Quest") and s.ref or s.type == "Item" and not s.goods and s.quest
        -- With a second place for one of its items, that is where the elites are.
        local fetch = quest and ns.Needs[quest] and ns.Needs[quest].fetch
        local strong = quest and ns.Quests[quest] and ns.Quests[quest].elite and (not fetch or s.ref == fetch[1])
        if not ns.Engine.done[s.id] and (s.type == "Kill" and ns.Elites[s.ref] or strong) then return "elite" end
    end
end
-- The same for the tracker, one stop ahead. Someone in a group needs no telling.
function W.HelpNote(stop, next)
    if A.groupSize() > 1 or not stop then return end
    local here, kind = W.Help(stop), next and W.Help(next)
    if here == "group" then return L["Needs a group"] end -- the way there is the time to find one
    local ahead = kind == "group" and L["Next stop needs a group"] or nil
    if here == "elite" then return L["Elite: bring help"] .. (ahead and "\n" .. ahead or "") end
    return ahead or kind == "elite" and L["Next stop is elite: bring help"] or nil
end

-- What lets the player into a dungeon or a raid: { title, detail, have, own }. own: each player needs it. Otherwise one in the group is enough.
function W.Access(entry)
    local E, out = ns.Engine, {}
    local function add(title, goal, item, own)
        if not goal and not item then return end
        local have, p = item and (A.inBags(item) or 0) > 0 or goal and ns.Chains.Complete(goal, E.done), goal and E.route and W.Progress(goal, E.route, true)
        local text = p and p.all > 0 and L["%d of %d quests done"]:format(p.done, p.all)
        if not own then text = text and L["One in your group is enough · %s"]:format(text) or L["One in your group is enough"] end
        out[#out + 1] = { title = title, detail = text or nil, have = have, own = own, item = item }
    end
    if entry.kind == "raid" then add(L["Attunement"], goalOf(entry.key), nil, true) end
    local pass = entry.pass
    if pass and pass.item then add(W.Item(pass.item), nil, pass.item, false)
    elseif pass and goalOf(pass.goal) then add(W.Goal(goalOf(pass.goal).entry), goalOf(pass.goal), nil, false) end
    return out
end

-- A dungeon that is not on the route, as a stop without a number. Kept until the next plan.
local visits = setmetatable({}, { __mode = "k" })
function W.Visit(route, entry)
    visits[route] = visits[route] or {}
    local v = visits[route][entry.key] or { key = "in:" .. entry.key, place = { key = "in:" .. entry.key, name = W.Goal(entry), instance = entry }, steps = {}, ids = {}, goals = {}, travel = 0 }
    visits[route][entry.key] = v
    return v
end
-- How ready the player is for this dungeon: a sentence, the same in short, and "ready", "wait", "done" or "none".
function W.Prep(route, stop)
    local entry, sheet = stop.place.instance, W.Sheet(route, stop)
    local text, yes = W.Ready(route, stop)
    local access = W.Access(entry)
    for _, a in ipairs(access) do if a.own and not a.have then return text, L["Not attuned"], "wait", sheet end end
    if not stop.number and #sheet.run == 0 and entry.kind ~= "raid" then return L["Nothing left to do here"], L["Done"], "done", sheet end
    if not stop.number and #sheet.run == 0 and not (access[1] and access[1].own) then return L["Attune has no quests or attunement for this raid."], L["No quests known"], "none", sheet end
    local left, lack, late, parts = 0, #W.Lack(sheet), #W.Lates(sheet, stop), {}
    for _, n in ipairs(sheet.collect) do if not W.Have(n) then left = left + 1 end end
    left = left - late
    if yes and left == 0 then return text, L["Ready"], "ready", sheet end
    if left > 0 then parts[1] = left == 1 and L["1 quest to collect"] or L["%d quests to collect"]:format(left) end
    if lack > 0 then parts[#parts + 1] = lack == 1 and L["1 item to get"] or L["%d items to get"]:format(lack) end
    if late > 0 then parts[#parts + 1] = late == 1 and L["1 quest not in time"] or L["%d quests not in time"]:format(late) end
    local short = table.concat(parts, ", ")
    -- Nothing is left to do on the way there: say which quest it is.
    if late > 0 and left == 0 and lack == 0 then return text, short, "wait", sheet end
    return L["Not ready: %s"]:format(short), short, "wait", sheet
end

-- Whether a quest of the checklist is collected. The quest log is asked each time, as a plan can wait for a fight to end.
function W.Have(n)
    if not ns.Chains.QUEST[n.step.type] then return n.done end
    if A.onQuest(n.step.ref) then return true end
    return n.done and A.questDone(n.step.ref) ~= false -- given up since the last plan
end
-- Whether the player can go into the dungeon of this stop: one sentence, true when so, and how many quests are collected.
-- When not, also the same in short, how many quests are left to collect, and whether nothing but quests is missing.
local kept = setmetatable({}, { __mode = "k" })
-- The things to bring that the player does not have yet: goods count once they are in the bags.
function W.Lack(sheet)
    local out = {}
    for _, n in ipairs(sheet.bring) do
        local bags, count = A.inBags(n.step.ref) or 0, n.step.count or 1
        local short
        if n.step.goods then short = bags < count
        elseif n.step.kit then short = not n.done and not n.soft
        else short = not n.done or bags < count and (A.itemCount(n.step.ref) or 0) > bags end -- or it lies in the bank
        if short then out[#out + 1] = n end
    end
    return out
end
-- Quests for this dungeon that the route takes only after this run, or not at all.
function W.Lates(sheet, stop)
    local out = {}
    for _, n in ipairs(stop.number and sheet.collect or {}) do
        if not n.done and not W.Have(n) and (not n.stop or n.stop > stop.number) then out[#out + 1] = n end
    end
    return out
end
function W.Late(n)
    local quest = W.Quest(n.step.ref, true) or L["a quest"]
    return n.stop and L["Too early for %s: it starts at stop %d"]:format(quest, n.stop) or L["Without %s: it is not on your route"]:format(quest)
end
function W.Ready(route, stop)
    if not stop.place.instance or stop.lines then return end
    for _, a in ipairs(W.Access(stop.place.instance)) do if a.own and not a.have then return L["Not ready: you are not attuned yet"], false, 0, L["Not attuned"] end end
    local was, left, log, got = kept[stop], 0, 0, 0
    if not was or was.done ~= ns.Engine.done then was = { done = ns.Engine.done, sheet = W.Sheet(route, stop) }; kept[stop] = was end
    local sheet = was.sheet
    for _, n in ipairs(sheet.collect) do
        if W.Have(n) then
            got = got + 1
            if A.onQuest(n.step.ref) then log = log + 1 end
        elseif n.done or not stop.number or n.stop and n.stop <= stop.number then left = left + 1 end
    end
    local lack, late = #W.Lack(sheet), W.Lates(sheet, stop)
    if left == 0 and lack > 0 then return lack == 1 and L["Get 1 more item before you enter"] or L["Get %d more items before you enter"]:format(lack), false, got, lack == 1 and L["1 item to get"] or L["%d items to get"]:format(lack) end
    if left > 0 then return left == 1 and L["Collect 1 more quest before you enter"] or L["Collect %d more quests before you enter"]:format(left), false, got, L["Collect %d more"]:format(left), left, lack == 0 and #late == 0 end
    if #late == 1 then return W.Late(late[1]), false, got, L["1 quest not in time"], 0, true end
    if #late > 0 then return L["%d quests are not in time for this run. See the Dungeon checklist."]:format(#late), false, got, L["%d quests not in time"]:format(#late), 0, true end
    if log > 0 then return log == 1 and L["Ready to enter: 1 quest in your log"] or L["Ready to enter: %d quests in your log"]:format(log), true, got end
    return L["Ready to enter: nothing to collect first"], true, got
end

-- What the open steps of the goals need from the auction house, a profession or the purse, and the first stop that needs it.
-- Kept until the next plan: the tracker asks for it often.
local asked = {}
local function demand(route)
    local E = ns.Engine
    if asked.route == route and asked.active == E.active and asked.done == E.done then return asked.order end
    local at, rows, order = where(route), {}, {}
    for _, goal in ipairs(E.active or {}) do
        local want = wanted(goal)
        local function add(s, user, choice)
            if not s.goods and s.type ~= "Gold" or not s.ref then return end
            local key, quest = s.goods and s.ref or "gold", s.quest or user.ref
            local row = rows[key]
            if not row then
                row = { ref = s.goods and s.ref or nil, count = 0, goal = goal.entry, quest = quest, uses = {}, choice = true }
                rows[key] = row; order[#order + 1] = row
            end
            row.choice = row.choice and choice
            -- Goals share quests, and several steps of one quest need the same items.
            if not row.uses[quest or 0] then row.uses[quest or 0] = true; row.count = row.count + (s.goods and s.count or s.ref) end
            local stop = at[user.id] or at[user.same]
            if stop and (not row.stop or stop < row.stop) then row.stop, row.goal, row.quest = stop, goal.entry, quest end
        end
        local function needs(step, user, choice, seen)
            -- Once one way of an either-or is there, the other ways are not needed.
            local met = step.any and ns.Chains.Met(goal, step, E.done)
            choice = choice or step.any and #step.needs > 1 and not met or false
            for _, id in ipairs(step.needs) do
                local s = goal.steps[id]
                if s and not seen[id] and (not met or E.done[id] or s.type == "Spacer" and ns.Chains.Met(goal, s, E.done)) then
                    seen[id] = true
                    if s.type == "Spacer" then needs(s, user, choice, seen) else add(s, user, choice) end
                end
            end
        end
        for _, step in ipairs(goal.order) do
            if want[step.id] and step.type ~= "Spacer" and not step.goods and not step.shut and not E.Hides(step) then
                needs(step, step, false, {})
                for _, id in ipairs(step.also or {}) do if goal.steps[id] then add(goal.steps[id], step, false) end end
            end
        end
    end
    table.sort(order, function(a, b)
        local x, y = a.stop or math.huge, b.stop or math.huge
        if x ~= y then return x < y end
        return (a.ref or 0) < (b.ref or 0)
    end)
    asked = { route = route, active = E.active, done = E.done, order = order, rows = rows }
    return order
end

-- bank, buy, ready: { ref, count, bags, bank, goal, quest, stop, choice }, choice when another item does as well.
-- gold: the same with count and bags in copper, or nil. market: the auction house stop. before: the first stop that lacks something.
function W.Shopping(route)
    local out = { bank = {}, buy = {}, ready = {} }
    for _, row in ipairs(demand(route)) do
        row.bags = row.ref and (A.inBags(row.ref) or 0) or A.money() or 0
        row.bank = row.ref and math.max(0, (A.itemCount(row.ref) or 0) - row.bags) or 0
        local short = row.bags < row.count
        if not row.ref then out.gold = row
        else table.insert(not short and out.ready or row.bags + row.bank >= row.count and out.bank or out.buy, row) end
        if short and row.stop and (not out.before or row.stop < out.before) then out.before = row.stop end
    end
    for _, stop in ipairs(route.stops) do if stop.place.market then out.market = out.market or stop end end
    return out
end
-- How many of the item of this step all open quests need together.
local function total(step)
    local route = ns.Engine.route
    if route then demand(route) end
    local row = route and asked.rows[step.ref]
    return math.max(step.count, row and row.count or 0), row and row.choice
end
-- The name, or the number until the game has loaded the name.
function W.Item(id) return A.itemName(id) or L["item %d"]:format(id) end

-- The builds of the gear lists, and where a piece comes from: see Data/Gear.lua.
W.BUILD = { ranged = L["Ranged"], two = L["Melee, two-handed"], dual = L["Melee, two weapons"] }
local CRAFT = { Leatherworking = L["Leatherworking"], Blacksmithing = L["Blacksmithing"], Tailoring = L["Tailoring"], Engineering = L["Engineering"], Alchemy = L["Alchemy"], Enchanting = L["Enchanting"] }
local STANDING = { [3000] = L["Friendly"], [9000] = L["Honored"], [21000] = L["Revered"], [42000] = L["Exalted"] }
function W.Dropper(p)
    if p.chest then return L["The ogres' tribute chest"] end
    return p.boss and (npc(p.boss) or L["a boss"]) or L["Any enemy inside"]
end
function W.Origin(p)
    if p.from == "drop" then
        for _, e in ipairs(ns.Runnable) do if e.key == p.at then return L["%s · %s"]:format(W.Dropper(p), W.Goal(e)) end end
        return L["%s · %s"]:format(W.Dropper(p), p.place)
    end
    if p.from == "set" then return L["Dungeon Set 2 quests"] end
    if p.from == "craft" then return CRAFT[p.trade] or L["Crafted"] end
    if p.from == "world" then return L["World drop, or the auction house"] end
    local parts = {}
    if p.quests then parts[1] = A.questName(ns.Gear.Quests(p)[1]) or L["a quest"] end
    if p.rep then parts[1] = L["%s with %s"]:format(STANDING[p.rep[2]] or L["Exalted"], type(p.rep[1]) == "string" and p.rep[1] or A.factionName(p.rep[1]) or L["a faction"]) end
    if p.npc then parts[#parts + 1] = npc(p.npc) or L["a vendor"] end
    if p.cost then parts[#parts + 1] = L["%d %s"]:format(p.cost[2], W.Item(p.cost[1])) end
    if p.place then parts[#parts + 1] = p.place end
    return table.concat(parts, " · ")
end
-- For the tracker inside a dungeon: what the next boss can drop, or else what can drop in the whole place.
function W.Loot(entry, step)
    local loot, now, all = ns.Gear.In(entry), {}, {}
    for _, p in ipairs(loot) do
        all[#all + 1] = W.Item(p.item)
        if p.boss and step and (step.ref == p.boss and step.type == "Kill" or step.boss == p.boss) then now[#now + 1] = W.Item(p.item) end
    end
    if now[1] then return L["Can drop: %s"]:format(table.concat(now, ", ")) end
    if all[3] then return L["Your gear can drop here: %s and %d more"]:format(all[1], #all - 1) end
    return all[1] and L["Your gear can drop here: %s"]:format(table.concat(all, ", ")) or nil
end

-- The same as W.Step for the tracker: how many to buy or to take from the bank.
-- What to get in few words, and the quest it is for.
function W.Short(step)
    local item, bags, all, count, choice = W.Item(step.ref), A.inBags(step.ref) or 0, A.itemCount(step.ref) or 0, total(step)
    if bags >= count then return W.Step(step) end
    local text = all >= count and L["Take %s from your bank (%d of %d)"] or step.goods == "craft" and L["Craft or buy %s (%d of %d)"] or L["Buy or gather %s (%d of %d)"]
    text = text:format(item, math.min(bags, count), count)
    return choice and L["%s, one of several ways"]:format(text) or text, step.quest and A.questName(step.quest)
end
function W.Buy(step)
    local item, bags, all, count, choice = W.Item(step.ref), A.inBags(step.ref) or 0, A.itemCount(step.ref) or 0, total(step)
    if bags >= count then return W.Step(step) end
    local text = all >= count and L["Take %d %s from your bank"]:format(count - bags, item) or L["Buy %d %s"]:format(count - all, item)
    return choice and L["%s, one of several ways"]:format(text) or text
end
function W.Use(row)
    local quest = row.quest and A.questName(row.quest)
    local what = quest and L["%s: %s"]:format(W.Goal(row.goal), quest) or W.Goal(row.goal)
    if row.choice then what = L["%s · one of several ways"]:format(what) end
    return row.stop and L["%s · needed at stop %d"]:format(what, row.stop) or L["%s · not on the route yet"]:format(what)
end

-- Adds what the quests of a run need by the guide: things to use, things to have before, and what to collect after taking a quest.
-- bring: have it now. later: collect it after accepting. given: the quest hands it out.
-- soft: the player can go in without it, such as a key that one in the group needs.
local function kit(sheet)
    local order, quests, here, known = {}, {}, {}, {}
    for _, s in ipairs(sheet.run) do
        if s.type == "Item" then here[s.ref] = true end
        for _, q in ipairs(s.ref and whose(s) or {}) do
            if not quests[q] then quests[q] = {}; order[#order + 1] = q end
            local kind = s.type == "Pick Up" and "take" or s.type == "Turn In" and "give" or "work"
            quests[q][kind] = true
            if s.type == "Quest" then quests[q].take = true end
        end
    end
    for _, n in ipairs(sheet.bring) do known[n.step.ref or 0] = n end
    local function add(to, item, count, quest, from, more)
        local n = known[item]
        if n then n.from, n.group = n.from or from, n.group or more.group; return end
        n = { step = { type = "Item", ref = item, count = count, quest = quest, kit = true, same = "Kit:" .. item }, from = from }
        for k, v in pairs(more) do n[k] = v end
        n.bags = (A.inBags(item) or 0) + (n.makes and A.inBags(n.makes) or 0)
        n.bank = (A.itemCount(item) or 0) + (n.makes and A.itemCount(n.makes) or 0) - n.bags
        n.done = n.bags >= count
        known[item], to[#to + 1] = n, n
        if n.makes then known[n.makes] = n end -- one thing, before and after it was used
    end
    for _, q in ipairs(order) do
        local about, k, held = ns.Guide[q] or {}, quests[q], A.onQuest(q) == true
        local made = {}
        for _, b in ipairs(about.bring or {}) do made[b[1]] = true end
        for _, t in ipairs(about.tools or {}) do
            local makes = t[2] ~= 0 and not made[t[2]] and t[2] or nil -- what has to be brought is an entry of its own
            if (k.work and not (held and A.questReady(q))) or k.give and (t[3] or makes) then
                local there = (A.itemCount(t[1]) or 0) + (makes and A.itemCount(makes) or 0) > 0
                add((held or there) and sheet.bring or sheet.given, t[1], 1, q, nil, { makes = makes, tool = true, soft = not held })
            end
        end
        for _, b in ipairs(about.bring or {}) do
            local now = b[3] == "now" or k.give and not k.take
            if not here[b[1]] then add(now and sheet.bring or sheet.later, b[1], b[2], q, b[4], { group = b[5], soft = b[3] == "now" or not held }) end
        end
    end
end
-- A thing to bring: what it is, and where it comes from.
function W.Carry(n)
    local item = W.Item(n.step.ref)
    if not n.done and n.bank > 0 then return L["Take %s from your bank"]:format(item) end
    return n.step.count > 1 and L["%s (%d of %d)"]:format(item, math.min(n.bags, n.step.count), n.step.count) or item
end
function W.Source(n)
    local out = {}
    if n.group then out[1] = L["One set is enough for the group"] end
    if n.from then out[#out + 1] = L[n.from]
    elseif n.tool and not n.soft and not n.done and n.bank == 0 then out[#out + 1] = L["Not in your bags or your bank. How to get it again is not known"] end
    out[#out + 1] = n.step.kit and W.Whose(n.step) or nil
    return out[1] and table.concat(out, " · ") or nil
end

-- What a dungeon run needs: quests to collect, things to bring, and the tasks inside.
function W.Sheet(route, stop)
    local E, sheet, seen = ns.Engine, { collect = {}, bring = {}, later = {}, given = {}, run = {}, missed = 0, got = 0 }, {}
    local at, listed, slept = where(route), {}, {}
    -- A dungeon that is not on the route: its own goal counts too, also when it is hidden or off.
    local goals, away = E.active or {}, not stop.number
    local own = away and goalOf((stop.place.instance.of or stop.place.instance).key)
    if own then
        local all = { own }
        for _, g in ipairs(goals) do if g ~= own then all[#all + 1] = g end end
        goals = all
    end
    -- Whether a task inside comes only after another one inside and a way out again: that is a later visit.
    local function later(goal, step, want, out, path)
        path[step.id] = true
        local n, hits, sure = 0, 0, false
        for k, list in ipairs({ step.needs, step.also or {} }) do
            for _, id in ipairs(list) do
                local need = goal.steps[id]
                if need and want[id] and not E.done[id] and not path[id] then
                    local inside = need.place and need.place.key == stop.key
                    local late = inside and out or later(goal, need, want, out or need.place ~= nil and not inside, path)
                    if k == 1 then n, hits = n + 1, hits + (late and 1 or 0) elseif late then sure = true end
                end
            end
        end
        path[step.id] = nil
        if step.any then return sure or n > 0 and hits == n end
        return sure or hits > 0
    end
    for _, b in ipairs(route.blocked or {}) do if b.skipped then slept[b.step.same] = true end end
    local function list(need)
        -- Two versions of one quest read the same, so they are one line.
        local id = need.either and W.Step(need) or need.same
        local n = listed[id]
        if not n then
            n = { step = need }
            listed[id] = n
            local to = need.type == "Item" and sheet.bring or sheet.collect
            to[#to + 1] = n
        end
        n.done, n.stop = n.done or E.done[need.id], n.stop or at[need.id] or at[need.same]
    end
    -- First what this visit does, with all it needs. Then what could be part of it, for quests the player would miss.
    -- Work of another visit to this dungeon, and quests that nobody offers yet, belong to neither.
    for _, missing in ipairs(away and { false } or { false, true }) do
        for _, goal in ipairs(goals) do
            local want, walked = wanted(goal), {}
            local function before(step)
                for _, id in ipairs(step.also or {}) do
                    local need = goal.steps[id]
                    if not missing and need and need.goods and (want[id] or E.done[id]) then list(need) end
                end
                -- Not on the route, one way of an either-or is enough: the first that is open now.
                local ways = step.needs
                if away and step.any and #ways > 1 and not ns.Chains.Met(goal, step, E.done) then
                    for _, id in ipairs(ns.Chains.Begun(goal, step, E.done) or ways) do
                        local way = goal.steps[id]
                        if way and want[id] and not (way.place and way.place.key == stop.key) and not later(goal, way, want, true, {}) then ways = { id }; break end
                    end
                end
                for _, id in ipairs(ways) do
                    local need = goal.steps[id]
                    -- When one way of an either-or is done, the other ways are not needed.
                    if need and not walked[id] and need.type ~= "Earn" and (want[id] or E.done[id]) then
                        walked[id] = true
                        local outside = not (need.place and need.place.key == stop.key)
                        if outside and (need.type == "Pick Up" or not missing and need.type == "Item") then
                            local on = at[need.id] or at[need.same]
                            if not missing or not E.done[id] and not (on and on < stop.number) and (slept[need.same] or ns.Chains.Ready(goal, need, E.done)) then list(need) end
                        end
                        before(need)
                    end
                end
            end
            for _, step in ipairs(goal.order) do
                local on = at[step.id] or at[step.same]
                if step.place and step.place.key == stop.key and not E.done[step.id] and want[step.id] then
                    if missing then
                        if not on then before(step) end
                    elseif on == stop.number and not (away and (step.shut or later(goal, step, want, false, {}))) then
                        if not seen[step.same] then seen[step.same] = true; sheet.run[#sheet.run + 1] = step end
                        before(step)
                    end
                end
            end
        end
    end
    -- This week's quest may be for any dungeon.
    for _, goal in ipairs(stop.place.instance.kind == "dungeon" and goals or {}) do
        for _, s in ipairs(goal.entry.weekly and goal.order or {}) do
            if s.type == "Pick Up" and s.ref == 0 and ns.Chains.Ready(goal, s, E.done) then list(s) end
        end
    end
    kit(sheet)
    for _, n in ipairs(sheet.collect) do
        if n.done then sheet.got = sheet.got + 1 elseif not away and (not n.stop or n.stop > stop.number) then sheet.missed = sheet.missed + 1 end
    end
    return sheet
end
