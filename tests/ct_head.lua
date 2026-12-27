-- Takes the place of the first line of every file in tests/ct, joined to one line, so line numbers stay right (Makefile, test-ct).
-- Deals out every PARTS-th test, and stops a test that plays more simulated time than LIMIT.
-- Newer CheckThat levels run Blizzard's own code in every simulated frame, 32 for each second.
-- Long play belongs in tests/run.lua. Here, fill in the state and let a few real ticks go on from it.
local ct = ...
do
    local all, n, LIMIT = ct, 0, 150
    ct = setmetatable({ test = function(...)
        n = n + 1
        if n % PARTS ~= PART % PARTS then return end
        local args = { ... }
        local last = #args
        local body = args[last]
        args[last] = function(ctx)
            local advance, played = ctx.advance, 0
            ctx.advance = function(secs)
                played = played + secs
                if played > LIMIT then error("this test plays more than " .. LIMIT .. " simulated seconds: see tests/ct_head.lua", 2) end
                return advance(secs)
            end
            return body(ctx)
        end
        return all.test(unpack(args))
    end }, { __index = all })
end
