# Room in a full quest log

## Why
A log full of quests the route does not need makes a route much longer. The player was told how many quests to drop, but not which.

## What Changes
- The Route tab lists the quests in the log that are not on the route.
- Shortest route goes to the nearest hand-ins first when the next quest does not fit, until 2 places are free.

## Impact
- Affected specs: route-planning
- Affected code: Route, Words, UI, Adapter, Engine
- Issue: #42
