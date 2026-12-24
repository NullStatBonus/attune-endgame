# Steps follow the deed, and low characters rest

## Why
The tracker stayed at a finished step until the player had moved on, and the addon ran on characters that cannot use it.

## What Changes
- Game events tick a step at once: an open flight map, talking to the person, the auction house, a new zone or subzone, quest progress and new items.
- Below level 50 nothing starts except one chat line. Level 50 starts the addon.

## Impact
- Affected specs: tracker, client-support
- Affected code: Engine, Travel, Words, Adapter, Main, Loader
- Issues: #36, #38
