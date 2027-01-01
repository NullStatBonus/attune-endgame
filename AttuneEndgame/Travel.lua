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

-- The zone a point lies in: what one can cross without a gate, a pass or a bridge. Cities belong to the zone around them.
-- Three places are zones of their own: Sardor Isle, the village below Teldrassil and the inside of Blackrock Mountain.
-- p.map: the map the point was given on. It is sure, and the grid is coarse near a border.
function T.Zone(p)
    if p[1] == 1 then
        if p[2] > 8350 and p[3] > 300 then return p[2] < T.TREE and "village" or 1438 end
        if p[2] < -3900 and p[2] > -4900 and p[3] > 2900 then return "sardor" end
    elseif p[1] == 0 and p[2] > -7750 and p[2] < -7150 and p[3] > -1350 and p[3] < -900 then return "blackrock" end
    if ns.Walks.bends[p.map] then return p.map end
    local g = ns.Walks.grid[p[1]]
    if not g then return end
    -- The map runs from north to south and from west to east, the world the other way round.
    local row = math.max(1, math.min(g.n, math.floor((g[3] - p[2]) / (g[3] - g[1]) * g.n) + 1))
    local col = math.max(1, math.min(g.n, math.floor((g[4] - p[3]) / (g[4] - g[2]) * g.n) + 1))
    local list = g[row + 4] -- the first four are the bounds
    for i = 1, #list, 2 do if col <= list[i] then return list[i + 1] end end
end

-- The zone of a place on the route. The map of a quest place is sure, the grid is coarse near a border.
function T.ZoneOf(place) return type(place.map) == "number" and place.map or T.Zone(place.at) end

function T.Distance(a, b)
    if a[1] ~= b[1] then return INF end
    local dx, dy = a[2] - b[2], a[3] - b[3]
    return math.sqrt(dx * dx + dy * dy)
end

-- Yards on foot from a to b. Inside a zone it is a straight line and the usual bends, between zones it leads through their crossings.
-- The places in ns.Walks.fixed never move, and their ways were measured along the roads.
T.NEAR = 200 -- closer than this two points are walked straight to, also over the border of a zone, and a place that was measured counts for what is around it
T.BESIDE = 60
local sidesOf, places, spots = nil, nil, setmetatable({}, { __mode = "k" })
local function index()
    sidesOf, places = {}, {}
    for i, side in ipairs(ns.Walks.sides) do for z = 4, #side do
        sidesOf[side[z]] = sidesOf[side[z]] or {}
        table.insert(sidesOf[side[z]], i)
    end end
    for key, ways in pairs(ns.Walks.fixed) do
        local c, x, y = key:match("(%-?%d+):(%-?%d+):(%-?%d+)")
        places[#places + 1] = { tonumber(c), tonumber(x), tonumber(y), key = key, ways = ways }
    end
    table.sort(places, function(a, b) return a.key < b.key end)
end
local function spot(p)
    local s = spots[p]
    if s then return s end
    if not places then index() end
    local W, zone = ns.Walks, T.Zone(p)
    local near, off = nil, T.NEAR
    for _, place in ipairs(places) do
        local d = T.Distance(p, place)
        -- The map of zones is coarse, so right next to a place its own zone counts. Further away the point must lie in the same one.
        if d < off and (T.Zone(place) == zone or type(zone) == "number" and (place.ways.zone == zone or d < T.BESIDE)) then near, off = place, d end
    end
    if near and type(zone) == "number" then zone = near.ways.zone end
    s = { zone = zone, near = near, off = near and off or 0, bend = W.bends[zone] or T.WIND, sides = sidesOf[zone] or {}, own = {}, far = {} }
    for _, i in ipairs(s.sides) do
        local known = near and near.ways[i]
        s.own[i] = known and (known < 0 and INF or known + off) or T.Distance(p, W.sides[i]) * s.bend
    end
    for j, side in ipairs(W.sides) do
        local best = INF
        for _, i in ipairs(side[1] == p[1] and s.sides or {}) do
            local yards = i == j and 0 or i > j and W.far[i][j] or W.far[j][i]
            if yards >= 0 and s.own[i] + yards < best then best = s.own[i] + yards end
        end
        s.far[j] = best
    end
    spots[p] = s
    return s
end
function T.Walk(a, b)
    if a[1] ~= b[1] then return INF end
    local from, to, best = spot(a), spot(b), INF
    if from.zone == to.zone then
        local known = from.near and to.near and from.near ~= to.near and from.near.ways[to.near.key]
        if known and known >= 0 and (from.off + to.off == 0 or T.Distance(a, b) >= T.NEAR) then return known + from.off + to.off end
        best = known and INF or T.Distance(a, b) * from.bend
    elseif from.zone == "village" and to.zone == 1438 or from.zone == 1438 and to.zone == "village" then
        -- Rut'theran Village lies below the tree: a portal leads up to Darnassus.
        local low, high = from.zone == "village" and a or b, from.zone == "village" and b or a
        return (T.Distance(low, T.PORTAL[1]) + T.Distance(T.PORTAL[2], high)) * T.WIND
    end
    -- Two zones that nothing joins stay apart, however close they are.
    if type(from.zone) == "number" and type(to.zone) == "number" and T.Distance(a, b) < T.NEAR and (from.zone == to.zone or from.sides[1] and to.sides[1]) then
        return T.Distance(a, b) * T.WIND
    end
    for _, i in ipairs(to.sides) do best = math.min(best, from.far[i] + to.own[i]) end
    return best
end

-- The zones the way on foot from a to b leads into, one after the other: { uiMapID, from = the zone before it, at = this side of the crossing, to = the other side }.
-- Empty when it stays in one zone. The inside of Blackrock Mountain has no map, so it is not named.
local function gap(i, j)
    local yards = i == j and 0 or i > j and ns.Walks.far[i][j] or ns.Walks.far[j][i]
    return yards >= 0 and yards or INF
end
function T.Crossings(a, b)
    local out = {}
    if T.Distance(a, b) < T.NEAR or a[1] ~= b[1] then return out end
    local from, to, sides = spot(a), spot(b), ns.Walks.sides
    if from.zone == to.zone then return out end
    local goal, best = nil, INF
    for _, i in ipairs(to.sides) do
        if from.far[i] + to.own[i] < best then goal, best = i, from.far[i] + to.own[i] end
    end
    local zone, at, been = from.zone, nil, { [from.zone or 0] = true }
    while goal do
        local side, over, low = nil, nil, INF
        for _, s in ipairs(sidesOf[zone] or {}) do
            if zone == to.zone or type(to.zone) ~= "number" and s == goal then return out end
            -- The sides stand in pairs. Out of the mountain a side leads to its own zone.
            local o = type(zone) == "number" and (s % 2 == 1 and s + 1 or s - 1) or s
            local yards = (at and gap(at, s) or from.own[s]) + gap(s, o) + gap(o, goal)
            if yards < low and not been[sides[o][4]] then side, over, low = s, o, yards end -- never back
        end
        if not side then return out end
        zone, at = sides[over][4], over
        been[zone] = true
        out[#out + 1] = { zone, from = sides[side][4], at = sides[side], to = sides[over] }
        if zone == to.zone then return out end
    end
    return out
end

-- Map position (0-1) to world and back, from the client's own zone rectangles.
function T.ToWorld(map, mx, my)
    local z = ns.TravelData.zones[map]
    if z then return { z[1], z[4] - my * (z[4] - z[2]), z[5] - mx * (z[5] - z[3]), map = map } end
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
        if last.secs < 5 or met then trip.there = true elseif last.secs > (trip.wide and 150 or 20) then trip.there, trip.near = nil, nil end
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

    local function add(at, name, kind)
        nodes[#nodes + 1] = { at[1], at[2], at[3], name = name, kind = kind }
        edges[#nodes] = {}
        return #nodes
    end
    local function link(a, b, kind, secs) edges[a][#edges[a] + 1] = { b, secs, kind } end
    local function walk(a, b) return T.Walk(a, b) / speed end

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

    -- The first look at a place costs the most, so long rows of places pause on the way.
    local function breathe(i) if i % 5 == 0 and self.pause and coroutine.running() == self.owner then self.pause() end end

    -- Seconds on foot from node to node. They never change, so they are worked out once.
    local between = {}
    local function hop(i, j)
        local row = between[i]
        if not row then
            row = {}
            for k, n in ipairs(nodes) do row[k] = walk(nodes[i], n); breathe(k) end
            between[i] = row
        end
        return row[j]
    end

    -- Shortest times from a point to every node. Kept per point table, so later plans reuse them.
    local vectors = setmetatable({}, { __mode = "k" })
    local function vector(p)
        local v = vectors[p]
        if v then return v end
        v = { dist = {}, prev = {}, kind = {},
            best = setmetatable({}, { __mode = "k" }), last = setmetatable({}, { __mode = "k" }) }
        local closed = {}
        for i, n in ipairs(nodes) do
            v.dist[i], v.kind[i] = walk(p, n), "walk"
            breathe(i)
        end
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
            for i in ipairs(nodes) do
                if not closed[i] then relax(i, hop(at, i), "walk") end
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
