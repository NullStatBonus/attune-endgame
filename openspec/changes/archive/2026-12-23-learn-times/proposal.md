# Learn dungeon and travel times from own runs

## Why
Dungeon lengths and travel speeds are fixed averages. The order of the route and the time limit are only as good as these.

## What Changes
- Dungeon runs are timed from entering to leaving, without breaks. A run counts when at least half of the dungeon steps the route had there are done, or when three bosses died and only one dungeon is on that map.
- Rides of the current trip are compared with their estimate. Flights and ships are not measured: the client's own paths at the right speed match published times.
- The middle of the last nine times is used. The estimate counts as one of them until there are three.
- The tracker and the Dungeon checklist say when a run time is measured. `/aeg times` lists what was learned, and `/aeg times clear` forgets it.

## Impact
- Affected specs: learned-times (new)
- Affected code: Learn.lua (new), Engine, Travel, Route, Adapter, Words, UI, Main
- Issue: #3
