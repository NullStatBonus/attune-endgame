# Room before the door

## Why
At 39 of 40 quests the route led into a dungeon where four quests start, and into it twice. In Mount Hyjal it led over the mountains to Felwood.

## What Changes
- A dungeon needs a free place for every quest that starts inside, whatever order the group takes.
- Making room compares hand-ins on the way with whole runs that finish carried quests.
- Mount Hyjal and Winterspring are closed zones with one road each.
- `make real` also plays whole routes with a tight quest log.

Measured on twelve tight states: entered without the room 22 times before and once now, 228 dungeon visits before and 224 now, 3 % more travel. Attunements first is unchanged: the same rule did not help there.

## Impact
- Affected specs: route-planning, travel-costs
- Affected code: Route, Travel, Words, Engine
- Issues: #73, #74
