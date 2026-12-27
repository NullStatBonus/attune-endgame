#!/bin/bash
# Searches one whole order for each persona and faction, and packs the best into AttuneEndgame/Data/Orders.lua.
# make orders [SECS=120] [JOBS=4]. Needs build/real.lua from make real ATTUNE=<folder>. Everything else stays in build/orders.
# Every order is played by verify.lua, which shares no code with the search. Nothing is written when a persona has no order that passes.
set -euo pipefail
cd "$(dirname "$0")/../.."
export SECS=${SECS:-120} DIR=build/orders
[ -f build/real.lua ] || { echo "Run make real ATTUNE=<folder> first."; exit 1; }
rm -rf $DIR; mkdir -p $DIR/start $DIR/try $DIR/best
# The shipped orders are the first start, the live planner's route is the other.
luajit -e '
    local ns = {}
    for _, f in ipairs { "Data/Travel", "Data/Walks", "Data/Orders", "Travel", "Chains", "Route" } do assert(loadfile("AttuneEndgame/" .. f .. ".lua"))("AttuneEndgame", ns) end
    for side, list in pairs(ns.Orders) do for persona, text in pairs(list) do
        local f = assert(io.open(("%s/start/%s.%s.lua"):format(os.getenv("DIR"), persona, side), "w"))
        f:write("return { order = {\n")
        for _, key in ipairs(ns.Route.Order(text)) do f:write(("%q,\n"):format(key)) end
        f:write("} }\n"); f:close()
    end end'
one() { # side persona seed heat first
    local name=$DIR/try/$2.$1.$3
    OUT=$name.lua HOT=$4 luajit tools/orders/anneal.lua $1 $2 WARRIOR $3 $SECS 1 none ${5:-} > $name.log 2>&1 || { echo "FAILED $name"; tail -3 $name.log; }
}
export -f one
personas="completionist raider dungeon trailblazer"
pick() { # the lowest price of the orders that pass
    for s in Alliance Horde; do for p in $personas; do
        local list
        list=$(for f in $DIR/try/$p.$s.*.lua; do
            r=$(QUICK=1 luajit tools/orders/verify.lua $f $s $p | grep '^RESULT|OK' || true)
            [ -z "$r" ] || echo "$(sed 's/.*|score \([0-9]*\).*/\1/' <<< "$r") $f"
        done | sort -n)
        [ -n "$list" ] || { echo "No order passes for $p $s."; exit 1; }
        cp "$(head -1 <<< "$list" | cut -d' ' -f2)" $DIR/best/$p.$s.lua
        echo "$1 $s $p $(head -1 <<< "$list")"
    done; done
}
for s in Alliance Horde; do for p in $personas; do
    echo "$s $p 0 1 $DIR/start/$p.$s.lua" # nearly cold: the shipped order itself competes, so a short search does not make it worse
    for n in 1 2; do echo "$s $p $n 2000 $DIR/start/$p.$s.lua"; done
    for n in 3 4; do echo "$s $p $n 2000"; done
done; done | xargs -P ${JOBS:-4} -L 1 bash -c 'one "$@"' _
pick "first round"
for s in Alliance Horde; do for p in $personas; do for n in 11 12 13; do echo "$s $p $n 600 $DIR/best/$p.$s.lua"; done; done; done | xargs -P ${JOBS:-4} -L 1 bash -c 'one "$@"' _
pick "second round"
# The full check: also finishes everything the live planner finishes.
for s in Alliance Horde; do for p in $personas; do luajit tools/orders/verify.lua $DIR/best/$p.$s.lua $s $p; done; done
luajit tools/build_orders.lua $DIR/best > $DIR/Orders.lua
cp $DIR/Orders.lua AttuneEndgame/Data/Orders.lua
echo "New orders are in AttuneEndgame/Data/Orders.lua. Now run make test and make real."
