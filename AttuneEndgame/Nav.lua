-- Navigation adapters. No direct WoW globals: everything arrives through `api`:
--   api.isAddOnLoaded(name), api.TomTom, api.WaypointUIAPI, api.C_Map, api.C_SuperTrack,
--   api.UiMapPoint, api.print(text), api.mapName(uiMapID)
-- Target record: {id, name, uiMapID, mx, my, ...} with mx,my in 0-1.
-- First available adapter wins; an adapter that errors falls through to the next. A preferred adapter
-- (the player's choice) is tried first; if it is missing or fails, the usual order applies.
local _, ns = ...

local L = ns.L

local N = {}
ns.Nav = N

local FLAG = "AttuneEndgame"
-- Two game waypoints are the same point when both coordinates differ by less than this (0-1 of the map).
N.SPOT = 0.00001

local function isFn(t, name) return type(t) == "table" and type(t[name]) == "function" end

local byKind = {}
local adapters = {
    {
        name = "tomtom",
        -- Check IsAddOnLoaded: other addons define a fake global `TomTom`.
        available = function(api)
            return api.isAddOnLoaded("TomTom") and isFn(api.TomTom, "AddWaypoint")
        end,
        set = function(api, v)
            local uid = api.TomTom:AddWaypoint(v[3], v[4], v[5],
                { title = v[2], from = FLAG, persistent = false, crazy = true })
            if not uid then return nil end
            return { kind = "tomtom", uid = uid }
        end,
        clear = function(api, h)
            if not isFn(api.TomTom, "RemoveWaypoint") then return nil end
            api.TomTom:RemoveWaypoint(h.uid)
            return true
        end,
    },
    {
        name = "waypointui",
        available = function(api)
            local nav = api.WaypointUIAPI and api.WaypointUIAPI.Navigation
            return isFn(nav, "NewUserNavigation") and isFn(nav, "ClearUserNavigation")
        end,
        set = function(api, v)
            -- WaypointUI takes x/y in 0-100.
            local r = api.WaypointUIAPI.Navigation.NewUserNavigation(
                { name = v[2], mapID = v[3], x = v[4] * 100, y = v[5] * 100, flags = FLAG })
            if r == false then return nil end
            return { kind = "waypointui" }
        end,
        clear = function(api, h)
            local nav = api.WaypointUIAPI.Navigation
            -- Only clear our own destination; if ownership cannot be checked, leave it alone (unknown).
            -- A destination that is not ours means ours is gone already.
            if not isFn(nav, "GetUserNavigation") then return nil end
            local cur = nav.GetUserNavigation()
            if cur and cur.flags == FLAG then nav.ClearUserNavigation(false, true) end
            return true
        end,
    },
    {
        name = "native",
        available = function(api)
            local m, s = api.C_Map, api.C_SuperTrack
            return isFn(m, "SetUserWaypoint") and isFn(m, "CanSetUserWaypointOnMap")
                and isFn(s, "SetSuperTrackedUserWaypoint")
                and type(api.UiMapPoint) == "table" and type(api.UiMapPoint.CreateFromCoordinates) == "function"
        end,
        set = function(api, v)
            if not api.C_Map.CanSetUserWaypointOnMap(v[3]) then return nil end
            if api.C_Map.SetUserWaypoint(api.UiMapPoint.CreateFromCoordinates(v[3], v[4], v[5])) == false then return nil end
            api.C_SuperTrack.SetSuperTrackedUserWaypoint(true)
            return { kind = "native", map = v[3], x = v[4], y = v[5] }
        end,
        clear = function(api, h)
            local m = api.C_Map
            -- Single slot: do not remove a waypoint the user has since replaced.
            local cur, unknown = N.ReadGame(api)
            if unknown then return nil end
            if not cur or cur.map ~= h.map or math.abs(cur.x - h.x) >= N.SPOT
                    or math.abs(cur.y - h.y) >= N.SPOT then return true end
            if not isFn(m, "ClearUserWaypoint") then return nil end
            m.ClearUserWaypoint()
            api.C_SuperTrack.SetSuperTrackedUserWaypoint(false)
            return true
        end,
    },
    {
        name = "chat",
        available = function() return true end,
        set = function(api, v)
            local zone = api.mapName and api.mapName(v[3])
            local text = zone and L["Next: %s in %s (%.1f, %.1f)"]:format(v[2], zone, v[4] * 100, v[5] * 100) or L["Next: %s (%.1f, %.1f)"]:format(v[2], v[4] * 100, v[5] * 100)
            -- A changed setting aims again, often at the same place. Say each place once.
            if text ~= N.said then N.said = text; api.print(text) end
            return { kind = "chat" }
        end,
        clear = function() return true end,
    },
}

for _, a in ipairs(adapters) do byKind[a.name] = a end

-- The choices for the player: { key, label }. "auto" is the usual order.
N.PROVIDERS = {
    { "auto", L["Automatic"] },
    { "tomtom", L["TomTom"] },
    { "waypointui", L["WaypointUI"] },
    { "native", L["Game waypoint"] },
}

-- The saved key a player means by text (the key or the label, case ignored); nil if none.
function N.FindProvider(text)
    local want = tostring(text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    for _, p in ipairs(N.PROVIDERS) do
        if p[1] == want or p[2]:lower() == want then return p[1] end
    end
end

-- The adapters in the order to try: the preferred one first, then the rest in the usual order.
local function ordered(prefer)
    local first = prefer ~= "auto" and byKind[prefer]
    if not first or first.name == "chat" then return adapters end
    local list = { first }
    for _, a in ipairs(adapters) do if a ~= first then list[#list + 1] = a end end
    return list
end

-- Name of the adapter that would be used now.
function N.Select(api, prefer)
    for _, a in ipairs(ordered(prefer)) do
        local ok, avail = pcall(a.available, api)
        if ok and avail then return a.name end
    end
end

-- Show the vendor with the first adapter that works. Returns a handle for Clear, never errors.
function N.Set(api, vendor, prefer)
    for _, a in ipairs(ordered(prefer)) do
        local ok, avail = pcall(a.available, api)
        if ok and avail then
            local ok2, h = pcall(a.set, api, vendor)
            if ok2 and h then return h end
        end
    end
end

-- Remove a waypoint Set returned. True when the provider removed it (or it was gone already), false
-- when the provider raised an error, nil when the removal cannot be confirmed (the provider lacks the
-- call, such as WaypointUI without GetUserNavigation) or without a handle it knows. Never errors.
function N.Clear(api, handle)
    local a = handle and byKind[handle.kind]
    if not a then return nil end
    local ok, r = pcall(a.clear, api, handle)
    if not ok then return false end
    return r == true or nil
end

-- The game's own map waypoint (one slot, shared with the player): { map, x, y, tracked } or nil.
-- tracked is true only when the game says it is super-tracked. Never errors. An empty slot is nil;
-- a slot that cannot be read is nil, true.
function N.ReadGame(api)
    local m, s = api.C_Map, api.C_SuperTrack
    if not isFn(m, "GetUserWaypoint") then return nil, true end
    local ok, cur = pcall(m.GetUserWaypoint)
    if not ok then return nil, true end
    local p = type(cur) == "table" and cur.position
    if cur == nil then return nil end
    if not ((type(p) == "table" or type(p) == "userdata") and type(cur.uiMapID) == "number" and type(p.x) == "number" and type(p.y) == "number"
            and p.x >= 0 and p.x <= 1 and p.y >= 0 and p.y <= 1) then return nil, true end
    local tracked = false
    if isFn(s, "IsSuperTrackingUserWaypoint") then
        local ok2, t = pcall(s.IsSuperTrackingUserWaypoint)
        tracked = ok2 and t == true
    end
    return { map = cur.uiMapID, x = p.x, y = p.y, tracked = tracked }
end

-- Set the game's map waypoint to p (as ReadGame returns it), tracked only when p.tracked.
-- True when the game took it; never errors.
function N.SetGame(api, p)
    local m, s = api.C_Map, api.C_SuperTrack
    if not (p and isFn(m, "SetUserWaypoint") and type(api.UiMapPoint) == "table"
            and type(api.UiMapPoint.CreateFromCoordinates) == "function") then return false end
    local ok, set = pcall(function()
        if isFn(m, "CanSetUserWaypointOnMap") and not m.CanSetUserWaypointOnMap(p.map) then error("map") end
        if m.SetUserWaypoint(api.UiMapPoint.CreateFromCoordinates(p.map, p.x, p.y)) == false then return false end
        if isFn(s, "SetSuperTrackedUserWaypoint") then s.SetSuperTrackedUserWaypoint(p.tracked == true) end
        return true
    end)
    return ok and set == true
end
