-- anneal.lua <side> <persona> <class> <seed> <seconds> [start 1-3] [teleports: none|class] [first order file]
-- One whole order for a persona and faction. tools/orders/search.sh runs it. It needs build/real.lua from make real, and writes to the file named by OUT.
-- Works on deeds. Quests and bought goods are done once for every goal that has them (one step key, step.same).
-- Kills, talks and finds are a deed for each step: two chains can ask for the same kill at different times.
local ffi = require("ffi")
local M = dofile("tools/orders/model.lua")
local side, persona, class, seed, seconds = arg[1], arg[2], arg[3] or "WARRIOR", tonumber(arg[4] or 1), tonumber(arg[5] or 60)
local from, tele, first = tonumber(arg[6] or 1), arg[7] or "none", arg[8]
local RUN, EARLY, OWN, ROOM, OVER = 5400, 1.0, 5, 20, 3000
local W = M.Load(side, persona, class)
local C, T, goals = W.C, W.T, W.goals
local start = M.START[side][from]
if tele == "class" then
    local mine = { MAGE = side == "Alliance" and { [3561] = 1, [3562] = 1, [3565] = 1 } or { [3563] = 1, [3566] = 1, [3567] = 1 }, DRUID = { [18960] = 1 } }
    local list = {}
    for _, t in ipairs(W.ns.Teleports) do if (mine[class] or {})[t.spell or 0] then list[#list + 1] = { name = t.name, at = t.at, cast = t.cast, cooldown = t.cooldown, ready = 0 } end end
    W.travel = T.New { faction = side, known = W.known, teleports = list }
end

-- 1. What the live planner does, with the steps done by the deed: this set is the work, its order is the first order.
local gate = C.Finished(goals, function(s) return C.GATE[s.type] == true or s.type == "Gold" end)
local everywhere, stepOf = {}, {}
local function key(s) return (C.QUEST[s.type] or s.goods) and s.same or s.id end
for _, g in ipairs(goals) do for _, s in ipairs(g.order) do local k = key(s); everywhere[k] = everywhere[k] or {}; table.insert(everywhere[k], { g, s }); stepOf[s.id] = s end end
local deeds, byKey, done, at, load, carried = {}, {}, {}, start, 0, {}
for id in pairs(gate) do done[id] = true end
local plain = T.New { faction = side, known = W.known }
for _ = 1, 450 do
    local r = W.R.Build { goals = goals, done = done, start = at, travel = plain, hide = W.hide, onQuest = function(q) return carried[q] == true end, log = { have = OWN + load, max = ROOM } }
    local stop = r.stops[1]
    if not stop then break end
    local fresh = {}
    for id in pairs(done) do fresh[id] = true end
    -- The stop's own order of steps first: hand in before accepting.
    local turnOf = {}
    for n, s in ipairs(stop.steps) do turnOf[s.same] = turnOf[s.same] or n end
    local list = {}
    for n, id in ipairs(stop.ids) do list[n] = { s = stepOf[id], n = n } end
    table.sort(list, function(a, b) local x, y = turnOf[a.s.same], turnOf[b.s.same]; if x ~= y then return x < y end; return a.n < b.n end)
    for _, e in ipairs(list) do local s = e.s; if not byKey[key(s)] then
        local it = { same = s.same, type = s.type, ref = s.ref, place = s.place.key, at = s.place.at, dungeon = s.place.instance ~= nil, needs = {} }
        deeds[#deeds + 1] = it; byKey[key(s)] = #deeds; it.key = key(s)
        for _, p in ipairs(everywhere[key(s)]) do
            fresh[p[2].id] = true
            assert(p[2].place.key == it.place, "one deed, two places")
        end
        if s.type == "Pick Up" then carried[s.ref] = true; load = load + 1
        elseif (s.type == "Turn In" or s.type == "Quest") and carried[s.ref] then carried[s.ref] = nil; load = load - 1 end
    end end
    done, at = fresh, stop.place.at
end
local N = #deeds

-- 2. Needs: of every goal that has the deed, through the spacers. Nothing is left out in silence.
local pick = {}
for _, it in ipairs(deeds) do if it.type == "Pick Up" then pick[it.ref] = true end end
for n, it in ipairs(deeds) do
    it.load = it.type == "Pick Up" and 1 or (it.type == "Turn In" or it.type == "Quest") and pick[it.ref] and -1 or 0
    it.quick = it.type == "Quest" and not pick[it.ref] and 1 or 0
    it.hand = (it.type == "Turn In" or it.type == "Quest") and 1 or 0
    for _, p in ipairs(everywhere[it.key]) do
        local g, step, seen = p[1], p[2], {}
        local need
        local function all(s) assert(not s.any or #s.needs < 2, "a choice between ways: not handled"); for _, id in ipairs(s.needs) do need(id) end end
        function need(id)
            local s = g.steps[id]
            if seen[id] or not s or gate[id] then return end
            seen[id] = true
            if s.type == "Spacer" or s.type == "End" then return all(s) end
            assert(byKey[key(s)], "a need that the planner never does: " .. s.type .. " " .. tostring(s.ref) .. " for " .. it.type .. " " .. tostring(it.ref))
            if byKey[key(s)] ~= n then it.needs[byKey[key(s)]] = true end
        end
        all(step)
        for _, id in ipairs(step.also or {}) do need(id) end
    end
end

-- 3. Places and the times between them.
local places, index = { { at = start } }, {}
for _, it in ipairs(deeds) do if not index[it.place] then places[#places + 1] = { at = it.at, dungeon = it.dungeon, key = it.place }; index[it.place] = #places end; it.p = index[it.place] - 1 end
local P = #places
local far = ffi.new("double[?]", P * P)
local twins = W.R.Twins() -- the two halves of Blackrock Spire share a door: going straight from one to the other has a price of its own (#116)
for a = 0, P - 1 do for b = 0, P - 1 do if a ~= b then
    far[a * P + b] = (W.travel.Cost(places[a + 1].at, places[b + 1].at, W.travel.State())) + (twins[places[a + 1].key] == places[b + 1].key and W.R.WAIT or 0)
end end end
local place, change, quick, hand, inst = ffi.new("int[?]", N + 2), ffi.new("int[?]", N + 2), ffi.new("int[?]", N + 2), ffi.new("int[?]", N + 2), ffi.new("int[?]", P)
local H = 0
for i, it in ipairs(deeds) do place[i], change[i], quick[i], hand[i] = it.p, it.load, it.quick, it.hand; H = H + it.hand end
for p = 1, P do inst[p - 1] = places[p].dungeon and 1 or 0 end
local atPlace = {}
for p = 0, P - 1 do atPlace[p] = {} end
for i = 1, N do table.insert(atPlace[place[i]], i) end
local succ, pred = {}, {}
for i = 1, N do succ[i], pred[i] = {}, {} end
for i, it in ipairs(deeds) do for k in pairs(it.needs) do succ[k][#succ[k] + 1] = i; pred[i][#pred[i] + 1] = k end end

-- 4. The first order: the planner's own, repaired where a deed came before a need of another goal.
local order, pos = ffi.new("int[?]", N + 2), ffi.new("int[?]", N + 2)
do
    local rank, out, state = {}, {}, {}
    if first then
        local f = dofile(first)
        local of = {}
        for i, it in ipairs(deeds) do of[it.same] = of[it.same] or {}; table.insert(of[it.same], i) end
        -- A key can come twice: each time it is for the deeds that have all they need by then. Shipped orders leave some steps out.
        local named = {}
        for _, k in ipairs(f.order) do named[k] = true end
        for i, k in ipairs(f.order) do
            for n, x in ipairs(of[k] or {}) do
                local ready = not rank[x]
                for _, y in ipairs(pred[x]) do ready = ready and (rank[y] ~= nil or not named[deeds[y].same]) end
                if ready then rank[x] = i + n / 100 end
            end
        end
    end
    local list = {}
    for i = 1, N do list[i] = i; rank[i] = rank[i] or 1e6 + i end
    if first then table.sort(list, function(a, b) return rank[a] < rank[b] end) end
    local function put(i)
        if state[i] == 2 then return end
        assert(state[i] ~= 1, "a circle of needs")
        state[i] = 1
        table.sort(pred[i], function(a, b) return rank[a] < rank[b] end)
        for _, k in ipairs(pred[i]) do put(k) end
        state[i] = 2; out[#out + 1] = i
    end
    for _, i in ipairs(list) do put(i) end
    for k = 1, N do order[k] = out[k]; pos[out[k]] = k end
end

-- 5. The price: travel, 5400 for each visit to a dungeon (Runs.lua uses the same), the mean travel time at the hand-ins, and a fine for a full log.
-- Sums up to each deed are kept, so that a move only looks at the piece it changes.
local sRoad, sRuns, sEarly, sHand, sLoad, sOver = ffi.new("double[?]", N + 2), ffi.new("int[?]", N + 2), ffi.new("double[?]", N + 2), ffi.new("int[?]", N + 2), ffi.new("int[?]", N + 2), ffi.new("int[?]", N + 2)
sLoad[0] = OWN
place[0] = 0; order[0] = 0
local function sums(a)
    for k = a, N do
        local x, w = order[k], order[k - 1]
        local p, here = place[x], place[w]
        local road, runs = sRoad[k - 1], sRuns[k - 1]
        if p ~= here then road = road + far[here * P + p]; runs = runs + inst[p] end
        sRoad[k], sRuns[k] = road, runs
        sEarly[k], sHand[k] = sEarly[k - 1] + hand[x] * road, sHand[k - 1] + hand[x]
        local have = sLoad[k - 1] + change[x]
        sLoad[k] = have
        sOver[k] = sOver[k - 1] + math.max(0, have + quick[x] - ROOM)
    end
end
sums(1)
local function price() return sRoad[N] + sRuns[N] * RUN + EARLY * sEarly[N] / H + sOver[N] * OVER end
local trial = ffi.new("int[?]", N + 2)
-- The price when order[a..b] becomes trial[a..b].
local function weigh(a, b)
    local here, road, runs, early, have, over = place[order[a - 1]], sRoad[a - 1], sRuns[a - 1], 0.0, sLoad[a - 1], 0
    for k = a, b do
        local x = trial[k]
        local p = place[x]
        if p ~= here then road = road + far[here * P + p]; runs = runs + inst[p]; here = p end
        if hand[x] == 1 then early = early + road end
        have = have + change[x]
        local much = have + quick[x] - ROOM
        if much > 0 then over = over + much end
    end
    early = early + sEarly[a - 1]
    over = over + sOver[a - 1]
    local tail = 0
    if b < N then
        local q = place[order[b + 1]]
        if q ~= here then road = road + far[here * P + q]; runs = runs + inst[q] end
        tail = road - sRoad[b + 1]
        early = early + sEarly[N] - sEarly[b] + tail * (H - sHand[b])
        runs = runs + sRuns[N] - sRuns[b + 1]
        over = over + sOver[N] - sOver[b]
        road = sRoad[N] + tail
    end
    return road + runs * RUN + EARLY * early / H + over * OVER
end

local function report(tag)
    local q, marks, att, sea, cont, most = 0, { 0, 0, 0, 0 }, 0, 0, start[1], OWN
    for k = 1, N do
        local x = order[k]
        local c = places[place[x] + 1].at[1]
        if c ~= cont then sea = sea + 1; cont = c end
        q = q + hand[x]
        for i, h in ipairs { 1, 2, 4, 8 } do if sRoad[k] <= h * 3600 then marks[i] = q end end
        most = math.max(most, sLoad[k] + quick[x])
    end
    print(("OPT|%s|%s|%s|%s|start %d %s|seed %d|score %.0f|travel %.3f h|runs %d|sea %d|mean %.3f h|quests %d %d %d %d of %d|deeds %d places %d|fullest log %d"):format(tag, side, persona, class, from, tele, seed, price(), sRoad[N] / 3600, sRuns[N], sea,
        sEarly[N] / H / 3600, marks[1], marks[2], marks[3], marks[4], q, N, P - 1, most))
end
report("start")

-- 6. The search.
math.randomseed(seed); for _ = 1, 10 do math.random() end
local rnd, exp = math.random, math.exp
local now = price()
local best, keep = sOver[N] == 0 and now or 1e18, ffi.new("int[?]", N + 2)
ffi.copy(keep, order, ffi.sizeof(keep))
local stats = {}
local temp = 1500
local function take(a, b, what)
    local c = weigh(a, b)
    if c <= now or rnd() < exp((now - c) / temp) then
        for k = a, b do local x = trial[k]; order[k] = x; pos[x] = k end
        sums(a)
        now = c
        stats[what] = (stats[what] or 0) + 1
        if now < best - 0.01 and sOver[N] == 0 then best = now; ffi.copy(keep, order, ffi.sizeof(keep)) end
        return true
    end
end
local function head(k) while k > 1 and place[order[k]] == place[order[k - 1]] do k = k - 1 end; return k end
local function tail(k) while k < N and place[order[k]] == place[order[k + 1]] do k = k + 1 end; return k end
-- The nearest places of each place.
local close, SAME, NEAR = {}, tonumber(os.getenv("SAME") or 0.2), tonumber(os.getenv("NEAR") or 0.6)
for p = 0, P - 1 do
    local list = {}
    for q = 1, P - 1 do if q ~= p then list[#list + 1] = q end end
    table.sort(list, function(x, y) return far[p * P + x] + far[x * P + p] < far[p * P + y] + far[y * P + p] end)
    for k = #list, 11, -1 do list[k] = nil end
    close[p] = list
end
-- A piece i..j goes to another spot that its needs allow, half the time next to the same place.
local function shift()
    local i = rnd(N)
    local j
    if rnd() < 0.8 then i = head(i) end
    if rnd() < 0.2 then j = i
        if rnd() < 0.3 then while j < N and rnd() < 0.6 and place[order[j + 1]] == place[order[i]] do j = j + 1 end end
    else
        j = tail(i)
        for _ = 2, rnd() < 0.6 and 1 or rnd(rnd() < 0.12 and 60 or 8) do if j >= N then break end; j = tail(j + 1) end
    end
    local len = j - i + 1
    if len >= N then return end
    local lo, hi = 1, N
    for k = i, j do
        local x = order[k]
        local s = succ[x]
        for n = 1, #s do local at = pos[s[n]]; if at > j and at - 1 < hi then hi = at - 1 end end
        s = pred[x]
        for n = 1, #s do local at = pos[s[n]]; if at < i and at + 1 > lo then lo = at + 1 end end
    end
    if (i - lo) + (hi - j) <= 0 then return end
    local to = lo + rnd(0, (i - lo) + (hi - j))
    local w = rnd()
    if w < SAME + NEAR then
        local p = place[order[rnd() < 0.5 and i or j]]
        for _ = 1, 4 do
            local q = p
            if w >= SAME then local list = close[p]; q = list[rnd(#list)] end
            local mates = atPlace[q]
            local k = pos[mates[rnd(#mates)]]
            if k >= lo and k < i then
                if w >= SAME then if rnd() < 0.5 then k = head(k) else k = tail(k) + 1; if k > i then k = i end end; to = k else to = k + rnd(0, 1) end
                break
            elseif k > j and k <= hi then
                if w >= SAME then if rnd() < 0.5 then k = head(k); if k <= j then k = j + 1 end else k = tail(k) + 1 end; to = k - len else to = k - len + rnd(0, 1) end
                break
            end
        end
    end
    if to == i or to < lo or to > hi - len + 1 then return end
    if to < i then
        for k = 0, len - 1 do trial[to + k] = order[i + k] end
        for k = to, i - 1 do trial[k + len] = order[k] end
        return take(to, j, "shift")
    end
    for k = j + 1, to + len - 1 do trial[k - len] = order[k] end
    for k = 0, len - 1 do trial[to + k] = order[i + k] end
    return take(i, to + len - 1, "shift")
end
-- Two visits to one place become one. What lies between and hangs on them goes along.
local mark, stamp = ffi.new("int[?]", N + 2), 0
local function join()
    local mates = atPlace[place[order[rnd(N)]]]
    if #mates < 2 then return end
    local a, b = pos[mates[rnd(#mates)]], pos[mates[rnd(#mates)]]
    if a > b then a, b = b, a end
    local i, j = head(a), tail(a)
    if b <= j then return end
    local m, n = head(b), tail(b)
    stamp = stamp + 1
    if rnd() < 0.5 then
        -- the first visit moves back to the second, with all that needs it
        for k = i, j do mark[order[k]] = stamp end
        for k = j + 1, m - 1 do
            local p = pred[order[k]]
            for q = 1, #p do if mark[p[q]] == stamp then mark[order[k]] = stamp; break end end
        end
        for k = m, n do local p = pred[order[k]]; for q = 1, #p do local at = pos[p[q]]; if at > j and at < m and mark[p[q]] == stamp then return end end end
        local to = i
        for k = j + 1, m - 1 do if mark[order[k]] ~= stamp then trial[to] = order[k]; to = to + 1 end end
        for k = i, j do trial[to] = order[k]; to = to + 1 end
        for k = m, n do trial[to] = order[k]; to = to + 1 end
        for k = j + 1, m - 1 do if mark[order[k]] == stamp then trial[to] = order[k]; to = to + 1 end end
    else
        -- the second visit moves ahead to the first, with all that it needs
        for k = m, n do mark[order[k]] = stamp end
        for k = m - 1, j + 1, -1 do
            local s = succ[order[k]]
            for q = 1, #s do if mark[s[q]] == stamp then mark[order[k]] = stamp; break end end
        end
        for k = i, j do local s = succ[order[k]]; for q = 1, #s do local at = pos[s[q]]; if at > j and at < m and mark[s[q]] == stamp then return end end end
        local to = i
        for k = j + 1, m - 1 do if mark[order[k]] == stamp then trial[to] = order[k]; to = to + 1 end end
        for k = i, j do trial[to] = order[k]; to = to + 1 end
        for k = m, n do trial[to] = order[k]; to = to + 1 end
        for k = j + 1, m - 1 do if mark[order[k]] ~= stamp then trial[to] = order[k]; to = to + 1 end end
    end
    return take(i, n, "join")
end
-- Some visits in a row in the opposite order, when nothing among them needs another.
local cut = {}
local function turn()
    local i = head(rnd(N))
    local count, j = 0, i - 1
    for _ = 1, rnd(2, 12) do if j >= N then break end; count = count + 1; cut[count] = j + 1; j = tail(j + 1) end
    if count < 2 then return end
    cut[count + 1] = j + 1
    for v = 2, count do for k = cut[v], cut[v + 1] - 1 do
        local p = pred[order[k]]
        for q = 1, #p do local at = pos[p[q]]; if at >= i and at < cut[v] then return end end
    end end
    local to = i
    for v = count, 1, -1 do for k = cut[v], cut[v + 1] - 1 do trial[to] = order[k]; to = to + 1 end end
    return take(i, j, "turn")
end
-- One deed goes to another visit of its place together with the needs that are in the way.
local function pull()
    local x = order[rnd(N)]
    local mates = atPlace[place[x]]
    if #mates < 2 then return end
    local a, b = pos[mates[rnd(#mates)]], pos[x]
    if a >= b or place[order[b - 1]] == place[x] and b - a < 8 then return end
    a = tail(a)
    if a >= b then return end
    stamp = stamp + 1
    mark[x] = stamp
    local c = 1
    for k = b - 1, a + 1, -1 do
        local s = succ[order[k]]
        for q = 1, #s do if mark[s[q]] == stamp then mark[order[k]] = stamp; c = c + 1; break end end
        if c > 12 then return end
    end
    -- the needs go before the visit, so nothing of the visit may be a need of theirs
    local i = head(a)
    for k = i, a do local s = succ[order[k]]; for q = 1, #s do local at = pos[s[q]]; if at > a and at < b and mark[s[q]] == stamp then return end end end
    local to = i
    for k = a + 1, b - 1 do if mark[order[k]] == stamp then trial[to] = order[k]; to = to + 1 end end
    for k = i, a do trial[to] = order[k]; to = to + 1 end
    trial[to] = x; to = to + 1
    for k = a + 1, b - 1 do if mark[order[k]] ~= stamp then trial[to] = order[k]; to = to + 1 end end
    return take(i, b, "pull")
end

-- A visit goes past what needs it (or what it needs), and takes that along.
local function carry()
    local i = head(rnd(N))
    local j, reach = tail(i), rnd(4, 80)
    stamp = stamp + 1
    for k = i, j do mark[order[k]] = stamp end
    local c = 0
    if rnd() < 0.5 then
        local b = math.min(N, j + reach)
        if b <= j then return end
        b = tail(b)
        for k = j + 1, b do
            local p = pred[order[k]]
            for q = 1, #p do if mark[p[q]] == stamp then mark[order[k]] = stamp; c = c + 1; break end end
        end
        if c == 0 or c > (b - j) * 0.7 then return end
        local to = i
        for k = j + 1, b do if mark[order[k]] ~= stamp then trial[to] = order[k]; to = to + 1 end end
        for k = i, b do if mark[order[k]] == stamp then trial[to] = order[k]; to = to + 1 end end
        return take(i, b, "carry")
    end
    local a = math.max(1, i - reach)
    if a >= i then return end
    a = head(a)
    for k = i - 1, a, -1 do
        local s = succ[order[k]]
        for q = 1, #s do if mark[s[q]] == stamp then mark[order[k]] = stamp; c = c + 1; break end end
    end
    if c == 0 or c > (i - a) * 0.7 then return end
    local to = a
    for k = a, j do if mark[order[k]] == stamp then trial[to] = order[k]; to = to + 1 end end
    for k = a, i - 1 do if mark[order[k]] ~= stamp then trial[to] = order[k]; to = to + 1 end end
    return take(a, j, "carry")
end

-- At least this many visits: a dungeon whose chains lead out and in again needs more than one.
local floor_ = 0
do
    local by = {}
    for k = 1, N do by[k] = order[k] end
    for p = 0, P - 1 do if inst[p] == 1 then
        local v, most = {}, 0
        for k = 1, N do
            local x = by[k]
            local here, n = place[x] == p, 0
            if here then n = 1 end
            for _, y in ipairs(pred[x]) do n = math.max(n, here and place[y] ~= p and v[y] + 1 or v[y]) end
            v[x] = n; most = math.max(most, n)
        end
        floor_ = floor_ + most
    end end
end
print("INFO|dungeon visits at least " .. floor_)

local begun, tries = os.clock(), 0
local HOT = tonumber(os.getenv("HOT") or 2000)
local MIX = {}
for w in (os.getenv("MIX") or "80 8 7 5 0"):gmatch("%d+") do MIX[#MIX + 1] = (MIX[#MIX] or 0) + w / 100 end
-- Cool down once for more than half of the time, then warm up the best order a little, three times.
local WARM = HOT / 6
local rounds = { { 0.70, HOT, 15 }, { 0.10, WARM, 4 }, { 0.10, WARM, 2 }, { 0.10, WARM / 2, 1 } }
local RAMP = os.getenv("RAMP") ~= "0"
for n, r in ipairs(rounds) do
    if n > 1 then OVER = 3000; for k = 1, N do order[k] = keep[k]; pos[keep[k]] = k end; sums(1); now = price() end
    if n == 1 and best > 1e17 then ffi.copy(keep, order, ffi.sizeof(keep)) end
    local t0, length = os.clock(), r[1] * seconds
    temp = r[2]
    while true do
        tries = tries + 1
        if tries % 512 == 0 then
            local part = (os.clock() - t0) / length
            if part >= 1 then break end
            temp = r[2] * (r[3] / r[2]) ^ part
            -- While it is hot a full log is cheap, so that the search gets past it. In the end it is never allowed.
            if RAMP and tries % 8192 == 0 then OVER = math.max(300, math.min(3000, 3000 * (1 - temp / HOT) ^ 2)); now = price() end
        end
        local w = rnd()
        if w < MIX[1] then shift() elseif w < MIX[2] then join() elseif w < MIX[3] then turn() elseif w < MIX[4] then pull() else carry() end
    end
end
OVER = 3000
for k = 1, N do order[k] = keep[k]; pos[keep[k]] = k end
sums(1)
-- Proof: allowed, and the price added up from the start is the price that the moves kept.
for i = 1, N do for _, s in ipairs(succ[i]) do assert(pos[i] < pos[s], "order broken") end end
assert(math.abs(price() - best) < 1, "the price drifted")
report("best")
local st = {}
for k, v in pairs(stats) do st[#st + 1] = k .. " " .. v end
table.sort(st)
print("INFO|tries " .. tries .. "|taken " .. table.concat(st, ", ") .. "|" .. math.floor(os.clock() - begun) .. " s")
local f = assert(io.open(assert(os.getenv("OUT"), "OUT=<file>"), "w"))
f:write(("return { persona = %q, faction = %q, score = %.0f, order = {\n"):format(persona, side, price()))
for k = 1, N do
    local it, last = deeds[order[k]], deeds[order[k - 1]]
    if not last or last.same ~= it.same then f:write(("%q,\n"):format(it.same)) end
end
f:write("} }\n"); f:close()
