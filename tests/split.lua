-- Runs a test script once for each part, all at the same time, and puts what they print together in order.
-- Each run finds its part in the environment as PART. Returns the outputs and how many runs failed.
return function(script, parts)
    local runs, out, failed = {}, {}, 0
    local args = {}
    for i = 1, 9 do args[i] = arg[i] and "'" .. arg[i] .. "'" or nil end
    for i, part in ipairs(parts) do runs[i] = assert(io.popen(("PART='%s' luajit %s %s 2>&1; echo EXIT=$?"):format(part, script, table.concat(args, " ")))) end
    for i, run in ipairs(runs) do
        local text = run:read("*a"); run:close()
        local code = text:match("EXIT=(%d+)%s*$")
        if code ~= "0" then failed = failed + 1 end
        out[i] = text:gsub("EXIT=%d+%s*$", "")
        io.write((out[i]:gsub("SUM[^\n]*\n", "")))
    end
    return out, failed
end
