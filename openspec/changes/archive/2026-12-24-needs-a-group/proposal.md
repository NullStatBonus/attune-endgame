# Needs a group

## Why
A player who rides to an elite alone, or reaches a dungeon without having looked for a group, loses the trip.

## What Changes
- Outdoor stops with an elite target say so.
- The tracker says one stop ahead that a group is needed, unless the player is in one.
- The generated quest data holds the rank of outdoor targets.

## Impact
- Affected specs: tracker
- Affected code: Words, UI, Party, Data/Quests, tools/build_quests.py
- Issue: #58
