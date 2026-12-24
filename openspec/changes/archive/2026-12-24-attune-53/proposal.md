# Ready for Attune 16001-53

## Why
Attune added quests to its chains, some of them as a second version of a quest. A player can take only one of the two, and the route kept asking for both.

## What Changes
- A quest that only serves a raid that is not open is left out.
- Once one version of a quest is taken, the other drops out.
- The new quests have places, and the prepared orders know them.

## Impact
- Affected specs: quest-chains
- Affected code: Chains, Data/Quests, Data/Orders, tools/build_quests.py
- Issue: #53
