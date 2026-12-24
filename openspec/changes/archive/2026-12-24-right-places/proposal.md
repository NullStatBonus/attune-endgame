# Quests are planned where the work is

## Why
The quest data names the zone of the quest giver. For 44 quests that zone was used as the place of the work, so the route led to the wrong place or to the middle of a zone.

## What Changes
- The work of these quests has its own place, or none when there is nothing to do.
- Creatures, people and items with only a zone use the known spot.
- A current stop less than a minute away is not left for a more important one.

## Impact
- Affected specs: quest-chains, route-planning
- Affected code: Chains, Route, Words, Data/Quests, Data/Orders, tools/build_quests.py
- Issue: #32
