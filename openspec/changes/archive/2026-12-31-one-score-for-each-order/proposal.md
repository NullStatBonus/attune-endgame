# One score for each order

## Why
The best route takes the least time, travel and dungeons together. The planner counted 90 minutes for every dungeon, 10 minutes more for a long ride back, and took quests beside the player whatever they cost. Complete dungeons is a route of its own: all quests first, so that each dungeon is run as few times as possible.

## What Changes
- Fastest route: the least time in all, with the time each dungeon takes.
- Complete dungeons: the fewest runs, then the least time.
- A quest beside the player is passed only for want of room or when it costs more than 5 minutes, and the tracker says why.
- The extra price of a ride back is gone.

## Impact
- Affected specs: route-planning
- Affected code: Shorten, Runs, Route, UI
- Issues: #165
