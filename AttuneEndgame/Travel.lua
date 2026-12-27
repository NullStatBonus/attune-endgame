-- The travel network: walking, flights, boats, zeppelins, the tram and teleports with cooldowns.
-- Plain Lua. Points are { continent, x, y } in world yards; times are seconds and always estimates.
local _, ns = ...
local T = {}
ns.Travel = T

-- Yards a second. With these the client's own paths take as long as flights and ships were clocked by others.
T.FLY, T.SAIL = 30, 30
T.DOCK = 23 -- seconds a ship loses at each dock, slowing down and speeding up
T.WIND = 1.25 -- roads are longer than a straight line
T.TRAM = { { 0, -8346, 514, "Stormwind" }, { 0, -4840, -1330, "Ironforge" }, ride = 75, wait = 60 }
T.TREE, T.PORTAL = 8900, { { 1, 8786, 967 }, { 1, 9945, 2617 } } -- what lies south of TREE is Rut'theran Village; both ends of its portal to Darnassus
-- What a teleport must save: a twelfth of its cooldown, so that a small gain now does not cost a big one later.
function T.Worth(cooldown) return cooldown > 0 and math.max(60, math.min(300, cooldown / 12)) or 0 end
local INF = math.huge

-- The game shows only the flight points of the continent the player is on. At level 60 the points of a
-- continent whose flight map was never opened count as known; one opened map there replaces the guess.
T.MAX = 60
T.RARE = { [559] = true } -- Summit of Eternity: not assumed
-- The continents whose flight map was opened.
function T.Seen(mine)
    local seen = {}
    for id in pairs(mine or {}) do
        if ns.TravelData.nodes[id] then seen[ns.TravelData.nodes[id][1]] = true end
    end
    return seen
end
function T.Known(mine, level)
    if (level or 0) < T.MAX then return mine or {} end
    local out, seen = {}, T.Seen(mine)
    for id in pairs(mine or {}) do out[id] = true end
    for id, n in pairs(ns.TravelData.nodes) do if not seen[n[1]] and not T.RARE[id] then out[id] = true end end
    return out
end

-- Where a hearthstone lands, from the name of the inn's place: a town without a flight master, else the flight point there.
-- The game and the flight points do not always agree: Stormwind City is Stormwind, Theramore Isle is Theramore.
function T.Inn(name, faction)
    name = ns.CityParts[name] or name
    local town = ns.Inns[name]
    if town then return T.ToWorld(town[1], town[2], town[3]) end
    local side, near = faction == "Horde" and "H" or "A", nil
    for _, n in pairs(ns.TravelData.nodes) do
        if n[4] == side or n[4] == "B" then
            local own = n[5]:match("^[^,]+")
            if own == name then return n end
            if #own >= 6 and name:sub(1, #own + 1) == own .. " " then near = n end
        end
    end
    return near
end

-- Ground that cannot be reached on foot from the rest of its continent.
function T.Region(p)
    if p[1] == 1 then
        if p[2] > 8350 and p[3] > 300 then return "teldrassil" end
        if p[2] < -3900 and p[2] > -4900 and p[3] > 2900 then return "sardor" end
        -- Mountains close Mount Hyjal off. The only road leads through Darkwhisper Gorge.
        if p[2] > 4000 and p[2] < 5750 and p[3] < -1750 and p[3] > (p[2] < 5200 and -3950 or -4200) then return "hyjal" end
        -- Winterspring: on foot only through the tunnel of Timbermaw Hold.
        if p[2] > (p[3] > -5000 and 4200 or 5400) and p[3] < (p[2] > 7100 and -3400 or -2240) then return "winterspring" end
    end
    -- The east of Riverglades, with its port and both keeps. Hills close it off: see T.GATES.
    if p[1] == 0 and p[2] > -9700 and p[2] < -6467 and p[3] < -4600 then return "riverglades" end
    -- The south of the Eastern Kingdoms and the rest meet only inside Blackrock Mountain.
    if p[1] == 0 then
        if p[2] > -7750 and p[2] < -7150 and p[3] > -1350 and p[3] < -900 then return "blackrock" end
        -- Mountains also close the Burning Steppes off from Elwynn Forest and Redridge, but for one pass.
        if p[2] < -7400 and p[2] > -8671 and p[3] < -267 and p[3] > -3200 then return "steppes" end
        if p[2] < (p[3] < -3200 and -7550 or -7400) then return "south" end -- the Badlands reach further south than the Burning Steppes reach north
    end
    return p[1]
end
-- Where one can walk from one region to another: map, x, y and both regions.
-- The roads of Riverglades to Redridge and to the Badlands, the mouths of Blackrock Mountain, and the pass from Redridge to the Burning Steppes.
T.GATES = {
    { 2548, 0.157, 0.692, "riverglades", "south" }, { 2548, 0.321, 0.299, "riverglades", 0 },
    { 1452, 0.510, 0.840, "hyjal", "winterspring" }, -- Darkwhisper Gorge
    { 1452, 0.275, 0.345, "winterspring", 1 }, -- Timbermaw Hold
    { 1427, 0.349, 0.839, "blackrock", 0 }, { 1428, 0.291, 0.380, "blackrock", "steppes" },
    { 1433, 0.413, 0.065, "steppes", "south" }, -- position checked against Mapzeroth, captured on both sides
}

function T.Distance(a, b)
    if a[1] ~= b[1] then return INF end
    local dx, dy = a[2] - b[2], a[3] - b[3]
    return math.sqrt(dx * dx + dy * dy)
end

-- Map position (0-1) to world and back, from the client's own zone rectangles.
function T.ToWorld(map, mx, my)
    local z = ns.TravelData.zones[map]
    if z then return { z[1], z[4] - my * (z[4] - z[2]), z[5] - mx * (z[5] - z[3]) } end
end

function T.ToMap(p, map)
    local best, size = map, INF
    if not best then
        for id, z in pairs(ns.TravelData.zones) do
            local area = (z[4] - z[2]) * (z[5] - z[3])
            if z[1] == p[1] and p[2] >= z[2] and p[2] <= z[4] and p[3] >= z[3] and p[3] <= z[5]
                and (area < size or area == size and id < best) then best, size = id, area end
        end
    end
    local z = best and ns.TravelData.zones[best]
    if z then return best, (z[5] - p[3]) / (z[5] - z[3]), (z[4] - p[2]) / (z[4] - z[2]) end
end

function T.Centre(map)
    return T.ToWorld(map, 0.5, 0.5)
end

-- Follows one trip: the instructions as they were at the start, and the number of the current one.
-- trip: { key, legs, now, since, there } or nil. fresh: the way from here, where the player is now. clock: seconds, any clock.
T.ABOARD = 600 -- seconds a player may be at sea or wait at a dock without falling back to the walk before it
T.ARRIVED = 600 -- yards from where a ride ends that prove it was taken
T.STAY = 60 -- yards the player may move from where they were seen to arrive, before the walk comes back
local CROSSING = { boat = true, zeppelin = true, tram = true }
function T.Follow(trip, key, fresh, clock, here)
    local legs = {}
    for i, leg in ipairs(fresh) do if i == #fresh or leg.kind ~= "walk" or leg.secs >= 5 then legs[#legs + 1] = leg end end
    local last = legs[#legs]
    if not last then return end
    -- The rest of the trip is still the same: this is where the player is in it. One walk more at the start can be the way back to a dock.
    local at = trip and trip.key == key and #trip.legs - #legs + 1 or -1
    for i = 1, at >= 0 and #legs or 0 do
        local old = trip.legs[at + i - 1]
        if not old and legs[i].kind ~= "walk" or old and (old.kind ~= legs[i].kind or old.name ~= legs[i].name) then at = -1; break end
    end
    -- Talking to the right person proves the arrival, also where the known place is a little off.
    local met = trip and trip.met and here and T.Distance(trip.met, here) < T.STAY
    if trip and not met then trip.met = nil end
    if met and at >= 0 and at == trip.now - 1 then at = trip.now end
    local aboard = at >= 0 and CROSSING[trip.legs[trip.now].kind] and at == trip.now - 1 and clock - trip.since < T.ABOARD
    -- A ride that was left out was only taken when the player is where it ends.
    local ride
    for i = trip and at > trip.now and trip.now or 1, trip and at > trip.now and at - 1 or 0 do
        local kind = trip.legs[i].kind
        if kind ~= "walk" and kind ~= "wait" then ride = trip.legs[i] end
    end
    if ride and here and T.Distance(ride.at, here) > T.ARRIVED then at = -1 end
    -- A new trip starts unproven: whoever was met belongs to the old one.
    if at < 1 and not aboard then trip, at, met = { key = key, legs = legs, now = 1, since = clock, near = #legs == 1 and last.secs < 5 or nil }, 1, nil end
    trip.aboard = aboard or nil
    if at ~= trip.now and not aboard then trip.now, trip.since = at, clock end
    for i, leg in ipairs(legs) do if trip.legs[#trip.legs - #legs + i] then trip.legs[#trip.legs - #legs + i] = leg end end -- the newest times
    -- Arrived. The walk only comes back when the player really leaves: no flipping at the edge.
    if trip.now == #trip.legs and last.kind == "walk" then
        if last.secs < 5 or met then trip.there = true elseif last.secs > 20 then trip.there, trip.near = nil, nil end
    else trip.there = nil end
    return trip
end

-- What the waypoint marks for the current instruction: the way to a flight master or a dock until the ride has begun, then where it ends.
function T.Target(trip, flying)
    for i = trip.now, #trip.legs do
        local leg = trip.legs[i]
        if leg.kind == "teleport" then return end
        if leg.kind ~= "wait" then
            local before = i == trip.now and leg.kind ~= "walk" and not flying and not trip.aboard and trip.legs[i - 1]
            return before and before.kind == "walk" and before or leg, i == #trip.legs
        end
    end
end

-- o: faction "Alliance"/"Horde", known = { [taxi node] = true }, speed (yards a second), roads (learned, 1 = as estimated), wings (1.2 with the perk that flies a fifth faster),
--    teleports = { { name, at, cast, cooldown, ready } } with ready = seconds until usable.
function T.New(o)
    local self = { teleports = o.teleports or {} }
    local side = o.faction == "Horde" and "H" or "A"
    local speed = (o.speed or 11.2) / (o.roads or 1)
    local nodes, edges, taxi = {}, {}, {}

    local gates = {}
    for i, g in ipairs(T.GATES) do gates[i] = T.ToWorld(g[1], g[2], g[3]); gates[i].to = { [g[4]] = true, [g[5]] = true }; gates[i].by = {} end
    -- Yards from gate to gate, through one region or several.
    for i, a in ipairs(gates) do for j, b in ipairs(gates) do
        local meet = i == j
        for r in pairs(a.to) do meet = meet or b.to[r] end
        a.by[j] = meet and T.Distance(a, b) or INF
    end end
    for k in ipairs(gates) do for _, a in ipairs(gates) do for j in ipairs(gates) do a.by[j] = math.min(a.by[j], a.by[k] + gates[k].by[j]) end end end

    local function add(at, name, kind)
        nodes[#nodes + 1] = { at[1], at[2], at[3], name = name, kind = kind, region = T.Region(at) }
        edges[#nodes] = {}
        return #nodes
    end
    local function link(a, b, kind, secs) edges[a][#edges[a] + 1] = { b, secs, kind } end
    local function walk(a, b)
        local from, to = a.region or T.Region(a), b.region or T.Region(b)
        if from == to then
            -- Rut'theran Village lies below the tree: a portal leads up to Darnassus.
            if from == "teldrassil" and (a[2] < T.TREE) ~= (b[2] < T.TREE) then
                local low, high = a[2] < T.TREE and a or b, a[2] < T.TREE and b or a
                return (T.Distance(low, T.PORTAL[1]) + T.Distance(T.PORTAL[2], high)) * T.WIND / speed
            end
            return T.Distance(a, b) * T.WIND / speed
        end
        if a[1] ~= b[1] then return INF end
        local best = INF
        for _, g in ipairs(gates) do
            for j, h in ipairs(g.to[from] and gates or {}) do
                if h.to[to] then best = math.min(best, T.Distance(a, g) + g.by[j] + T.Distance(h, b)) end
            end
        end
        return best * T.WIND / speed
    end

    local D = ns.TravelData
    for id, n in pairs(D.nodes) do
        if o.known and o.known[id] and (n[4] == "B" or n[4] == side) then taxi[id] = add(n, n[5], "fly") end
    end
    for _, f in ipairs(D.flights) do
        local a, b = taxi[f[1]], taxi[f[2]]
        if a and b then link(a, b, "fly", f[3] / T.FLY / (o.wings or 1)) end
    end
    for _, t in ipairs(o.boats == false and {} or D.transports) do
        if t[2] == "B" or t[2] == side then
            local loop = t[3] / T.SAIL + t[4] + T.DOCK * #t.docks
            local at, stay = {}, t[4] / #t.docks
            for i, d in ipairs(t.docks) do at[i] = add(d, d[4], t[1]) end
            for i in ipairs(t.docks) do
                local secs = loop / 2 -- the average wait
                for hop = 1, #t.docks - 1 do
                    local from = (i + hop - 2) % #t.docks + 1
                    secs = secs + t.docks[from][5] / T.SAIL + T.DOCK + (hop > 1 and stay or 0)
                    link(at[i], at[(i + hop - 1) % #t.docks + 1], t[1], secs)
                end
            end
        end
    end
    local a, b = add(T.TRAM[1], T.TRAM[1][4], "tram"), add(T.TRAM[2], T.TRAM[2][4], "tram")
    link(a, b, "tram", T.TRAM.ride + T.TRAM.wait)
    link(b, a, "tram", T.TRAM.ride + T.TRAM.wait)

    -- The planner lends its pause, for its own coroutine only. Windows ask for times too, and must not yield.
    function self.Slice(pause) self.pause, self.owner = pause, coroutine.running() end

    -- Shortest times from a point to every node. Kept per point table, so later plans reuse them.
    local vectors = setmetatable({}, { __mode = "k" })
    local function vector(p)
        local v = vectors[p]
        if v then return v end
        v = { dist = {}, prev = {}, kind = {},
            best = setmetatable({}, { __mode = "k" }), last = setmetatable({}, { __mode = "k" }) }
        local closed = {}
        for i, n in ipairs(nodes) do v.dist[i], v.kind[i] = walk(p, n), "walk" end
        while true do
            local at, low = nil, INF
            for i = 1, #nodes do
                if not closed[i] and v.dist[i] < low then at, low = i, v.dist[i] end
            end
            if not at then break end
            closed[at] = true
            if self.pause and coroutine.running() == self.owner then self.pause() end
            local function relax(to, secs, kind)
                if low + secs < v.dist[to] then v.dist[to], v.prev[to], v.kind[to] = low + secs, at, kind end
            end
            for _, e in ipairs(edges[at]) do relax(e[1], e[2], e[3]) end
            for i, n in ipairs(nodes) do
                if not closed[i] then relax(i, walk(nodes[at], n), "walk") end
            end
        end
        vectors[p] = v
        return v
    end

    -- Seconds from p to q without teleports, and the node the last walk starts at (nil: walk all the way).
    local function ground(p, q)
        local v = vector(p)
        if v.best[q] then return v.best[q], v.last[q] end
        local best, last = walk(p, q), nil
        for i, n in ipairs(nodes) do
            local secs = v.dist[i] + walk(n, q)
            if secs < best then best, last = secs, i end
        end
        v.best[q], v.last[q] = best, last
        return best, last
    end

    local function legs(p, q, name)
        local _, last = ground(p, q)
        local v, back = vector(p), {}
        while last do
            back[#back + 1] = { kind = v.kind[last], name = nodes[last].name, at = nodes[last],
                secs = v.dist[last] - (v.prev[last] and v.dist[v.prev[last]] or 0), to = nodes[last].kind }
            last = v.prev[last]
        end
        local out = {}
        for i = #back, 1, -1 do
            local leg, before = back[i], out[#out]
            -- One flight with changes is one instruction. A zero walk between two docks is none.
            if before and leg.kind == "fly" and before.kind == "fly" then
                before.name, before.at, before.secs = leg.name, leg.at, before.secs + leg.secs
            elseif leg.kind ~= "walk" or leg.secs > 1 then
                out[#out + 1] = leg
            end
        end
        local from = out[#out] and out[#out].at or p
        out[#out + 1] = { kind = "walk", name = name, at = q, secs = walk(from, q) }
        return out
    end

    -- state: { clock, ready = { [teleport] = clock time it can be used } }. Teleport cooldowns run down along the route.
    function self.State()
        local s = { clock = 0, ready = {}, teleports = self.teleports } -- its own list: a comparison goes on while the player's teleports change
        for i, t in ipairs(self.teleports) do s.ready[i] = t.ready or 0 end
        return s
    end

    -- Seconds from p to q at state, and the teleport used (nil for none).
    function self.Cost(p, q, state)
        local best = ground(p, q)
        local use
        for i, t in ipairs(state and state.teleports or self.teleports) do
            local wait = state and math.max(0, state.ready[i] - state.clock) or t.ready or 0
            local secs = wait + t.cast + (ground(t.at, q))
            if secs + T.Worth(t.cooldown) < best then best, use = secs, i end
        end
        return best, use
    end

    -- Moves the state from p to q. Returns the seconds.
    function self.Go(p, q, state)
        local secs, use = self.Cost(p, q, state)
        if use then
            local t = state.teleports[use]
            state.ready[use] = math.max(state.clock, state.ready[use]) + t.cast + t.cooldown
        end
        state.clock = state.clock + secs
        return secs, use
    end

    -- The instructions for p to q: { kind, name, at, secs }. kind is walk, fly, boat, zeppelin, tram, wait or teleport.
    function self.Legs(p, q, name, state)
        local _, use = self.Cost(p, q, state)
        if not use then return legs(p, q, name) end
        local t, out = (state and state.teleports or self.teleports)[use], {}
        local wait = state and math.max(0, state.ready[use] - state.clock) or t.ready or 0
        if wait > 0 then out[1] = { kind = "wait", name = t.name, tool = t.tool, at = p, secs = wait, item = t.item, spell = t.spell } end
        out[#out + 1] = { kind = "teleport", name = t.name, tool = t.tool, at = t.at, secs = t.cast, item = t.item, spell = t.spell }
        for _, leg in ipairs(legs(t.at, q, name)) do out[#out + 1] = leg end
        return out
    end
    return self
end
