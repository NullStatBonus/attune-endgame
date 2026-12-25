# Best next run

## Why
One fixed order is too stiff for a game with many choices. A dungeon takes 45 minutes to 3 hours, so a run that is not needed costs more than most rides.

## What Changes
- Every dungeon that can come next is played to the end of the route, and the best one leads.
- Everything open in a dungeon is planned in one visit.
- The Route tab says which dungeon comes next and why, and offers others.
- The way to Darnassus uses the portal.

Measured on twelve whole routes with a tight quest log: 224 dungeon visits before and 217 now, 124.7 hours of travel before and 127.6 now. Attunements first is unchanged.

## Impact
- Affected specs: route-planning, route-window, travel-costs
- Affected code: Runs (new), Route, Engine, Travel, Words, UI
- Issues: #73
