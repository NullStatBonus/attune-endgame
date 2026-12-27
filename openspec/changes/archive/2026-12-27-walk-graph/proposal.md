# Rides follow the real ways

## Why
A ride was a straight line inside a few large regions. Every mountain range without a hand-made exception was ridden over: Stormwind to the Burning Steppes, Ironforge to the Searing Gorge.

## What Changes
- The crossings between all zones, with measured distances, replace the regions and gates.
- A map of the zones says where a point lies.
- What was learned about rides starts again.
- The prepared orders are searched again.

## Impact
- Affected specs: travel-costs
- Affected code: Travel, Engine, Data/Walks, Data/Orders, tools/build_walks.lua
- Issue: #103. Still open there: zones that are split by cliffs or water, and a check for new game builds.
