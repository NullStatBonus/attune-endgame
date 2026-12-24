-- Learns how long dungeon runs and rides really take. Plain Lua, no game calls: clocks and answers come in.
local _, ns = ...
local N = {}
ns.Learn = N

N.KEEP, N.SURE = 9, 3 -- times kept for each thing, and how many of them replace the built-in estimate
N.RUN = { 600, 18000 } -- seconds a run can take. Anything else was no whole run.
N.PACE = { 0.5, 3 } -- how far off a trip can be from its estimate. Anything else was a detour.
N.LEAST = 45 -- seconds a trip must be estimated at: short ones say little
N.BOSSES = 3 -- this many are a run, also when the route wanted nothing there
N.OUT, N.GHOST, N.GONE = 120, 600, 1800 -- seconds outside alive, outside as a ghost, and logged out, that end a run
N.PAUSE = 60 -- a longer gap between two looks is a break, not play

function N.Add(list, value)
    list[#list + 1] = value
    while #list > N.KEEP do table.remove(list, 1) end
    return list
end

-- The middle of the measured times, so one odd run changes little, and how many there are.
-- The estimate counts as one of them until there are enough.
function N.Value(list, guess)
    local all = {}
    for i, v in ipairs(list or {}) do all[i] = v end
    local count = #all
    if count < N.SURE then all[count + 1] = guess end
    table.sort(all)
    local half = #all / 2
    return (all[math.ceil(half)] + all[math.floor(half) + 1]) / 2, count
end

-- One look at a run every few seconds. run: { map, began, tick, secs, bosses } or nil. map: the instance the player is in, or nil.
-- now: a clock that goes on while the game is closed. Returns the run that goes on, and the one that just ended.
function N.Run(run, map, now, afk, dead)
    local gap, over = run and now - run.tick or 0, nil
    if run and (gap < 0 or gap > N.GONE or map and map ~= run.map) then run, over = nil, run end
    if not run then return map and { map = map, began = now, tick = now, secs = 0, bosses = 0 } or nil, over end
    run.tick = now
    if gap > N.PAUSE then gap = 0 end
    if map and run.out and ((run.left or 0) + gap > N.OUT or run.out + gap > N.GHOST) then -- back too late: a new run
        return { map = map, began = now, tick = now, secs = 0, bosses = 0 }, run
    end
    if map then
        -- Running back after a death is part of the run.
        run.secs = run.secs + (run.back or 0) + (afk and 0 or gap)
        run.out, run.left, run.back = nil, nil, nil
        return run
    end
    run.out, run.back = (run.out or 0) + gap, (run.back or 0) + (afk and 0 or gap)
    if not dead then run.left = (run.left or 0) + gap end
    if (run.left or 0) > N.OUT or run.out > N.GHOST then return nil, run end
    return run
end

-- After a login or a reload: the time the game was closed is no play. A run left too long ago ends at the next look.
function N.Resume(run, now) if run and now - run.tick <= N.GONE then run.tick = now end end

-- Which dungeon a finished run counts for, or nil. tally: { [key] = { done, all } }, what the route wanted there.
-- keys: the dungeons on that map. Lower and Upper Blackrock Spire share one, so there only the route can tell.
function N.Which(run, tally, keys)
    if run.secs < N.RUN[1] or run.secs > N.RUN[2] then return end
    local found
    for key, t in pairs(tally) do
        if t[1] > 0 and t[1] * 2 >= t[2] then
            if found then return end
            found = key
        end
    end
    return found or #keys == 1 and run.bosses >= N.BOSSES and keys[1] or nil
end

N.TASK = 240 -- seconds the work of a quest must be estimated at: a single thing to find says little
-- How a ride or the work of a quest compares with its estimate, 1 = as long, or nil when it says nothing.
function N.Pace(secs, estimate)
    if estimate < N.LEAST then return end
    local pace = secs / estimate
    if pace >= N.PACE[1] and pace <= N.PACE[2] then return pace end
end
