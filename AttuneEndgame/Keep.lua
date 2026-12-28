-- Tells other addons which items the route still needs, when they ask before they sell, delete or mail one.
-- The question is "keep-item", from the messages of LibThatThat (docs/MESSAGES.md there). Nothing leaves this game client.
local name, ns = ...
local E, L = ns.Engine, ns.L
local K = {}
ns.Keep = K

-- Looks at every chain once for each new route, so an answer is one look into a table.
function K.Build()
    if E.running then return end -- the goals may be newer than the route; the plan calls again at its end
    if not E.route then K.items, K.done = nil, nil; return end
    if K.route == E.route and K.done == E.done and K.items then return end
    local items, on = {}, {}
    for _, goal in ipairs(E.active or {}) do
        on[goal.key] = true
        ns.Chains.Items(goal, E.done, function(step) return not E.Hides(step) end, items)
    end
    -- Off or filtered out: not on the route, but the player may still want it.
    for _, goal in ipairs(E.goals or {}) do if not on[goal.key] then ns.Chains.Items(goal, E.done, function() return false end, items) end end
    for _, stop in ipairs(E.route.stops) do
        local pass = stop.place.instance and stop.place.instance.pass
        if pass and pass.item then items[pass.item] = true end
    end
    K.route, K.done, K.items = E.route, E.done, items
end

-- Before the first plan nobody can say, so a seller waits. The time limit ends it when no plan comes, such as without a position.
function K.Loading()
    return not K.items and not E.route and not E.problem and not E.failed and E.began ~= nil and ns.Adapter.now() - E.began < ns.UI.PATIENCE
end

function K.Answer(question)
    if not ns.enabled or type(question) ~= "table" or type(question.itemID) ~= "number" then return end
    if K.Loading() then return { keep = true, reason = L["Your route is still loading"] } end
    if not K.items then return end
    local known = K.items[question.itemID]
    if known == true then return { keep = true, reason = L["Needed for your route"] } end
    if known == false then return { keep = false } end
end

function K.Start()
    if K.bus then return end
    local lib = ns.LTTProvider(21, "RegisterMessages")
    if not lib then return end
    local why
    K.bus, why = lib.RegisterMessages(name)
    if not K.bus then ns.Log("messages: not joined, %s", tostring(why)); return end
    K.bus.Answer("keep-item", K.Answer)
    E.OnChange(K.Build)
end
