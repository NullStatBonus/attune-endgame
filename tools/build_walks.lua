-- Builds AttuneEndgame/Data/Walks.lua: what is known about walking, from a checkout of Mapzeroth (MIT, see AttuneEndgame/Data/LICENSE-Mapzeroth.txt).
-- Usage: luajit tools/build_walks.lua MAPZEROTH COMMIT > AttuneEndgame/Data/Walks.lua
local from, commit = arg[1], arg[2]
local ad, ns = {}, {}
for _, f in ipairs { "Borders", "Nodes_EasternKingdoms", "Nodes_Kalimdor", "Pois", "Geometry" } do
    assert(loadfile(from .. "/Data/Forever/" .. f .. ".lua"))("Mapzeroth", ad)
end
for _, f in ipairs { "Data/Travel", "Data/Instances", "Travel" } do assert(loadfile("AttuneEndgame/" .. f .. ".lua"))("AttuneEndgame", ns) end
local T, D = ns.Travel, ns.TravelData
local bounds = dofile(from .. "/tools/corpus/MapBounds.lua")

-- Cities lie inside their zone.
local CITY = { [1454] = 1411, [1456] = 1412, [1457] = 1438, [1453] = 1429, [1455] = 1426, [1458] = 1420 }
-- Stonewrought Pass needs a key that most characters do not have.
local LOCKED = { BORDER_LOCH_MODAN_TO_SEARING_GORGE = true, BORDER_SEARING_GORGE_TO_LOCH_MODAN = true }
-- Both mouths of Blackrock Mountain also belong to the mountain itself.
local MOUTH = { BORDER_BURNING_STEPPES_TO_SEARING_GORGE = true, BORDER_SEARING_GORGE_TO_BURNING_STEPPES = true }

local g, yards, INF = ad.GeometryPacked, {}, math.huge
local function put(rows)
    for _, row in ipairs(rows) do for i = 2, #row, 2 do
        local a, b, d = g.ids[row[1]], g.ids[row[i]], row[i + 1]
        if d < 0 then d = INF end
        yards[a], yards[b] = yards[a] or {}, yards[b] or {}
        -- Where a drop makes one direction shorter, the longer one counts.
        yards[a][b] = math.max(yards[a][b] or 0, d); yards[b][a] = yards[a][b]
    end end
end
put(g.walk); put(g.walkBack)

local function sorted(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l) return l end
local function round(v) return math.floor(v + 0.5) end

local nodes = {}
for _, list in pairs(ad.Nodes) do for _, n in ipairs(list) do if n.id and n.mapID and n.x and D.zones[n.mapID] then nodes[n.id] = n end end end

-- The zone a place belongs to. Its container says it better than its map: Talrendis Post is on the map of Ashenvale, but in Azshara.
local zoneOf = {}
for _, n in ipairs(ad.Nodes.Borders) do zoneOf[n.container] = n.mapID end
local function zone(n)
    local top = (n.container or ""):match("^[^.]+%.[^.]+")
    return zoneOf[top] or CITY[n.mapID] or n.mapID
end

-- The two sides of every crossing.
local sides, index = {}, {}
for _, n in ipairs(ad.Nodes.Borders) do
    if not LOCKED[n.id] then
        local p = assert(T.ToWorld(n.mapID, n.x, n.y), n.id)
        sides[#sides + 1] = { id = n.id, p[1], round(p[2]), round(p[3]), n.mapID }
        index[n.id] = #sides
    end
end
local far = {}
for i, a in ipairs(sides) do
    far[i] = {}
    for j, b in ipairs(sides) do
        far[i][j] = i == j and 0 or INF
        if i ~= j and a[4] == b[4] then
            local d = yards[a.id] and yards[a.id][b.id]
            -- Not measured there: an estimate, as for any two places in one zone.
            if not d and i < j then io.stderr:write("estimated: ", a.id, " ", b.id, "\n") end
            far[i][j] = math.max(d or T.Distance(a, b) * (g.mapFactors[a[4]] or T.WIND), T.Distance(a, b))
        end
    end
end
for _, e in ipairs(ad.Edges) do
    local i, j = index[e.from], index[e.to]
    if i and j then
        -- A crossing with a length is a tunnel or a pass; its own walk is known, or its straight line is taken with bends.
        local d = yards[e.from] and yards[e.from][e.to] or T.Distance(sides[i], sides[j]) * (e.cost == 0 and 1 or T.WIND)
        far[i][j], far[j][i] = math.min(far[i][j], d), math.min(far[j][i], d)
    end
end
for k in ipairs(sides) do for i in ipairs(sides) do for j in ipairs(sides) do far[i][j] = math.min(far[i][j], far[i][k] + far[k][j]) end end end

-- Places that never move: flight masters, docks, the tram and dungeon doors, with the walk to each side in their zone and to each other.
local fixed = {}
local function key(p) return ("%d:%d:%d"):format(p[1], p[2], p[3]) end
local function near(p, want, reach)
    local best, low
    for _, id in ipairs(sorted(nodes)) do
        if id:find(want) and yards[id] then
            local n = nodes[id]
            local d = T.Distance(p, T.ToWorld(n.mapID, n.x, n.y))
            if d < (low or reach) then best, low = id, d end
        end
    end
    return best
end
local function fix(p, id, what)
    if id and yards[id] then fixed[key(p)] = id else io.stderr:write("no place: ", what, "\n") end
end
for id, n in pairs(D.nodes) do fix(n, "TAXI_" .. id, n[5]) end
for _, t in ipairs(D.transports) do for _, d in ipairs(t.docks) do fix(d, near(d, t[1] == "zeppelin" and "^ZEPPELIN_" or "^DOCK_", 250), t[1] .. " " .. d[4]) end end
for _, p in ipairs(T.TRAM) do fix(p, near(p, "^TRAM_", 250), "tram " .. p[4]) end
local function door(e) if e.at and not e.near then fix(e.at, near(e.at, "^INSTANCE_", 250), e.key) end end
for _, e in ipairs(ns.Instances) do if not e.wings then door(e) end end

-- Everything measured from a place, by side and by key. A way that is blocked can still lead past another place next to it.
local place, ways = {}, {}
local function add(k, id)
    local n = nodes[id]
    local c, x, y = k:match("(%-?%d+):(%-?%d+):(%-?%d+)")
    place[k] = { tonumber(c), tonumber(x), tonumber(y), id = id, zone = zone(n) }
end
for _, k in ipairs(sorted(fixed)) do add(k, fixed[k]) end
local function straight(k, i) return T.Distance(place[k], type(i) == "number" and sides[i] or place[i]) end
for _, k in ipairs(sorted(place)) do
    ways[k] = {}
    local from = yards[place[k].id]
    for i, s in ipairs(sides) do if from[s.id] then ways[k][i] = math.max(from[s.id], straight(k, i)) end end
    for _, k2 in ipairs(sorted(place)) do if k2 ~= k and from[place[k2].id] then ways[k][k2] = math.max(from[place[k2].id], straight(k, k2)) end end
end
local SHORT = 300 -- a place this close is walked to, whatever the roads say
for _ = 1, 3 do for _, k in ipairs(sorted(place)) do for _, via in ipairs(sorted(place)) do
    if via ~= k and place[via].zone == place[k].zone and place[via][1] == place[k][1] then
        local first = ways[k][via]
        if (not first or first == INF) and straight(k, via) < SHORT then first = straight(k, via) * (g.mapFactors[place[k].zone] or T.WIND) end
        for i, d in pairs(first and first < INF and ways[via] or {}) do
            if ways[k][i] == INF and d < INF and i ~= k then ways[k][i] = first + d; if ways[i] then ways[i][k] = first + d end end
        end
    end
end end end

-- Which zone lies where: the continent map in 200 by 200 fields. Sea counts as the nearest zone.
local text = assert(io.open(from .. "/tools/grids.json")):read("*a")
local grids = assert(loadstring("return " .. text:gsub("%[", "{"):gsub("%]", "}"):gsub('"([^"]*)"%s*:', '["%1"]=')))()
local inside = {}
for _, id in ipairs(sorted(nodes)) do
    local n = nodes[id]
    if not id:find("^BORDER_") then
        local p = T.ToWorld(n.mapID, n.x, n.y)
        p.zone = zone(n)
        if D.zones[p.zone] then inside[#inside + 1] = p end
    end
end
local function rows(map)
    local G, n = grids[map].rows, grids[map].n
    local out, queue, b = {}, {}, bounds[tonumber(map)]
    for r = 1, n do out[r] = {} for c = 1, n do
        local z = G[r][c]; z = CITY[z] or z
        -- Next to a known place its zone counts: the map takes the mountain around a city or a dungeon for its neighbour.
        local at, low = { b[5], b[3] - (r - 0.5) / n * (b[3] - b[1]), b[4] - (c - 0.5) / n * (b[4] - b[2]) }, SHORT
        for _, p in ipairs(inside) do
            local d = T.Distance(at, p)
            if d < low then z, low = p.zone, d end
        end
        if z ~= 0 and D.zones[z] then out[r][c] = z; queue[#queue + 1] = { r, c } end
    end end
    local at = 1
    while queue[at] do
        local r, c = queue[at][1], queue[at][2]; at = at + 1
        for _, s in ipairs { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
            local a, b = r + s[1], c + s[2]
            if out[a] and b >= 1 and b <= n and not out[a][b] then out[a][b] = out[r][c]; queue[#queue + 1] = { a, b } end
        end
    end
    return out, n
end

local function say(...) io.write(string.format(...), "\n") end
say("-- Generated by tools/build_walks.lua from Mapzeroth %s. Do not edit.", commit)
say("-- Mapzeroth: Copyright (c) 2026 tr0tsky, MIT License, https://github.com/tr0tsky0/Mapzeroth. See LICENSE-Mapzeroth.txt.")
say("local _, ns = ...\nns.Walks = {")
say("  -- How much longer the way is than a straight line, by zone.\n  bends = {")
for _, m in ipairs(sorted(g.mapFactors)) do if D.zones[m] then say("    [%d] = %.2f,", m, g.mapFactors[m]) end end
say("  },\n  -- Both sides of every crossing between zones: continent, x, y, zone, and the second zone for the mouths of Blackrock Mountain.\n  sides = {")
for i, s in ipairs(sides) do say("    { %d, %d, %d, %d%s }, -- %d %s", s[1], s[2], s[3], s[4], MOUTH[s.id] and ', "blackrock"' or "", i, s.id:sub(8):lower()) end
say("  },\n  -- Yards on foot from each side to those before it, -1: no way.\n  far = {")
for i in ipairs(sides) do
    local row = {}
    for j = 1, i - 1 do row[j] = far[i][j] < INF and round(far[i][j]) or -1 end
    say("    { %s },", table.concat(row, ","))
end
say("  },\n  -- Yards on foot from places that never move to the sides in their zone, and to each other. -1: no way without leaving the zone.\n  fixed = {")
for _, k in ipairs(sorted(place)) do
    local row = {}
    for i in ipairs(sides) do local d = ways[k][i]; if d then row[#row + 1] = ("[%d]=%d"):format(i, d < INF and math.ceil(d) or -1) end end
    for _, k2 in ipairs(sorted(place)) do local d = ways[k][k2]; if d then row[#row + 1] = ('["%s"]=%d'):format(k2, d < INF and math.ceil(d) or -1) end end
    say('    ["%s"] = { zone = %d%s }, -- %s', k, place[k].zone, #row > 0 and ", " .. table.concat(row, ", ") or "", place[k].id:lower())
end
say("  },\n  -- The zone of each field of a continent map: { last column, zone, last column, zone, ... } for each row from the north.\n  grid = {")
for _, c in ipairs { { 0, "1415" }, { 1, "1414" } } do
    local out, n = rows(c[2])
    local b = bounds[tonumber(c[2])]
    say("    [%d] = { n = %d, %s, %s, %s, %s,", c[1], n, b[1], b[2], b[3], b[4])
    for r = 1, n do
        local row = {}
        for i = 1, n do if out[r][i] ~= out[r][i + 1] then row[#row + 1] = i; row[#row + 1] = out[r][i] end end
        say("      { %s },", table.concat(row, ","))
    end
    say("    },")
end
say("  },\n}")
