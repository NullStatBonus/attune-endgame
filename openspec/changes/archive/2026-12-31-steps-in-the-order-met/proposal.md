# Steps inside follow the way through the dungeon

## Why
The steps of a run followed the order of the quests, so the tracker could ask for something deep inside while an objective was right beside the player.

## What Changes
- Each dungeon, wing and half has an order of its steps, in `tools/guide.json`.
- The current step follows the player when they take another way.

## Impact
- Affected specs: tracker
- Affected code: Words, Engine, UI, Data/Guide
- Issue: #169
