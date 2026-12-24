# Quest work has its own time

## Why
Every task outside a dungeon counted as 8 minutes, though some take 2 and others 20. The route and the time limit were wrong by as much.

## What Changes
- The generated quest data has an estimated time for the work, from kills, drop chances and health.
- One learned factor corrects these estimates for the player.

## Impact
- Affected specs: learned-times, route-planning
- Affected code: tools/build_quests.py, Chains, Route, Engine, Learn, Words
- Issue: #10
