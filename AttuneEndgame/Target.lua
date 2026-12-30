-- Helps to find the person or enemy of the current step: a macro that targets them and puts an icon above them.
-- The player presses the macro. The addon keeps its names up to date. The game lets no addon set an icon itself.
local _, ns = ...
local A, E, W, L = ns.Adapter, ns.Engine, ns.Words, ns.L
local G = {}
ns.Target = G

G.MACRO, G.LONGEST = "AEG Target", 255
G.ICONS = { { "none", L["No icon"] }, { "star", L["Star"] }, { "circle", L["Circle"] }, { "diamond", L["Diamond"] }, { "triangle", L["Triangle"] },
    { "moon", L["Moon"] }, { "square", L["Square"] }, { "cross", L["Cross"] }, { "skull", L["Skull"] } }
local function icon()
    for i, c in ipairs(G.ICONS) do if c[1] == ns.db.profile.targetIcon then return i - 1 end end
    return 0
end

-- Who the current step is about: the names in the guide, or the person of the stop.
function G.Names()
    local stop = not ns.UI.demo and E.route and E.route.stops[1]
    if not stop then return {} end
    local _, _, at, walk, of = W.Lines(stop, true)
    local step = of[at]
    if at <= walk then step = of[walk + 1] end -- on the way: whoever waits at its end
    for i = walk + 1, #of do if at <= walk and of[i] and not of[i].finished then step = of[i]; break end end
    if not step then return {} end
    local names = W.About(step).npc
    if names then return names end
    local name = (ns.Chains.QUEST[step.type] or step.type == "Interact") and not (step.part and step.part.what) and step.place and step.place.name
    return name and not step.place.instance and { name } or {}
end

-- The macro targets the first of them that is close. The mark does nothing in the game: it tells this macro from the player's own.
G.MARK = "# Attune Endgame"
function G.Body(names)
    if not names[1] then return "" end
    -- ~ leaves an icon that is there already.
    local mark = icon() > 0 and "\n/tm [exists] ~" .. icon() or ""
    for try = 1, 4 do -- when they are many: the short command first, then without the icon
        local how, last, out = try % 2 == 1 and "\n/targetexact " or "\n/tar ", try < 3 and mark or "", ""
        for i, name in ipairs(names) do
            local line = how .. (i > 1 and "[noexists] " or "") .. name
            if #G.MARK + #"\n/cleartarget" + #out + #line + #last > G.LONGEST then out = nil; break end
            out = out .. line
        end
        if out then return "\n/cleartarget" .. out .. last end
    end
    return ""
end

-- create: only when the player asked for it. A macro cannot change in combat, so it waits for the end.
function G.Update(create)
    if not ns.enabled and not create then return end
    return A.macro(G.MACRO, G.MARK, G.Body(G.Names()), create)
end
function G.Create()
    local ok, why = G.Update(true)
    if ok then ns.Say(L["The macro is on your cursor. Put it on an action bar. It always targets who the current step is about."])
    elseif why == "combat" then ns.Say(L["Macros cannot change in combat. Try again after the fight."])
    elseif why == "taken" then ns.Say(L["You have a macro of your own named %s. Rename it and try again."]:format(G.MACRO))
    else ns.Say(L["There is no room for another macro. Delete one and try again."]) end
end

E.OnChange(function() G.Update() end)
