# Prepared orders for Attune 16001-54

## Why
Attune 16001-54 took out chains that are not in the game yet. The prepared orders were still searched with them.

## What Changes
- All prepared orders are searched again.
- An order counts only when it holds up with a tight quest log. For the Horde Completionist and both Dungeon Runners the best order on paper did worse there, so another one of the search is used.
- `make real` also plays the orders of the Dungeon Runner with a tight log.

## Impact
- Affected specs: route-planning
- Affected data: Data/Orders.lua
- Issue: #99
