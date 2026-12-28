-- Tells the group which dungeons and raids this character still needs. Nothing else is sent.
local _, ns = ...
local A = ns.Adapter
local P = { others = {}, PREFIX = "AttuneEndgame", EVERY = 10 }
ns.Party = P

local function needs()
    local out = {}
    for _, g in ipairs(ns.Engine.active or {}) do
        if not ns.Chains.Complete(g, ns.Engine.done) and (g.entry.kind == "dungeon" or g.entry.kind == "raid") and #g.order > 0 then out[#out + 1] = g.key end
    end
    return "1:" .. table.concat(out, ",")
end

function P.Share(again)
    if not ns.enabled or ns.db.profile.party == false or A.groupSize() < 2 then return end
    local text = needs()
    if text == P.sent and not again then return end
    if P.waiting then return end
    P.waiting = true
    -- One message for a burst of changes.
    A.after(P.last and math.max(1, P.EVERY - (A.now() - P.last)) or 1, function()
        P.waiting = nil
        if not ns.enabled or ns.db.profile.party == false or A.groupSize() < 2 then return end
        P.sent, P.last = needs(), A.now()
        A.send(P.PREFIX, P.sent)
        ns.Log("party: sent %s", P.sent)
    end)
end

function P.Heard(_, prefix, text, _, sender)
    prefix, text, sender = A.open(prefix), A.open(text), A.open(sender)
    if prefix ~= P.PREFIX or type(text) ~= "string" or type(sender) ~= "string" or ns.db.profile.party == false then return end
    if A.isMe(sender) then return end
    local list = text:match("^1:([%w,]*)$")
    if not list then return end
    local set = {}
    for key in list:gmatch("%w+") do set[key] = true end
    local new = P.others[sender] == nil
    P.others[sender] = set
    if new then P.Share(true) end
    if ns.UI then ns.UI.Refresh() end
end

function P.Roster()
    local size, was = A.groupSize(), P.size or 0
    -- Someone left: forget everyone. Each addon in the group answers this same event again.
    if size < was then P.others = {} end
    P.size = size
    if size < 2 then P.others, P.sent = {}, nil else P.Share(true) end
    if ns.UI and size ~= was then ns.UI.Refresh() end -- last, so that it shows the group as it is now
end

-- How many group members need a place, how many answered, and how many others there are.
function P.Count(key)
    local need, heard = 0, 0
    for _, set in pairs(P.others) do heard = heard + 1; if set[key] then need = need + 1 end end
    return need, heard, math.max(0, A.groupSize() - 1)
end

function P.Start()
    A.listen(P.PREFIX)
    ns.Engine.OnChange(function() P.Share() end)
    P.Roster()
end
ns.Engine.events.CHAT_MSG_ADDON = P.Heard
ns.Engine.events.GROUP_ROSTER_UPDATE = P.Roster
