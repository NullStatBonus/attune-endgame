# Finish the zone before leaving it

## Why
In the playtest of 0.32.2 the route led from Azshara to a dungeon on another continent and back, with a chain of quests open in Azshara. Seconds alone called both ways nearly equal. Running back and forth tires the player more than a few minutes of travel.

## What Changes
- A long ride back to a zone the route already left has a price.
- The route is compared with one that finishes the player's zone first.
- The next dungeon is compared with the same price.
- Quests beside the player are taken whenever the log keeps the places needed up to and in the next dungeon.
- The counts of quests name what they count.

## Impact
- Affected specs: route-planning
- Affected code: Route, Shorten, Runs, UI
- Issues: #165, #166, part of #144
