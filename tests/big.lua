-- Nine dungeons of 60 steps, about what Attune holds for one level 60 character. Invented.
return function(ns)
    local T = ns.Travel
    local g, maps = {}, { 1428, 1423, 1422, 1452, 1447, 1455, 1453, 1446, 1449, 1444 }
    for d = 1, 9 do
        local entry = ns.Instances[d]
        local goal = { key = entry.key, entry = entry, steps = {}, order = {} }
        for i = 1, 60 do
            local chain, inside = math.floor((i - 1) / 4), i % 4 == 3
            local map = maps[(d * 7 + chain) % #maps + 1]
            local spot = 0.2 + ((d + chain) % 7) / 10
            local at = inside and (entry.at or T.Centre(entry.zone)) or T.ToWorld(map, spot, 0.5)
            local step = { id = d .. "-" .. i, type = inside and "Kill" or "Quest", ref = d * 1000 + i, needs = i % 4 ~= 1 and { d .. "-" .. (i - 1) } or {},
                same = "x" .. d * 1000 + i, place = { key = inside and "in:" .. entry.key or map .. ":" .. spot, at = at, name = "x", instance = inside and entry or nil } }
            goal.steps[step.id], goal.order[i] = step, step
        end
        g[d] = goal
    end
    return g
end
