# Which part of a dungeon, and room in the quest log

## Why
The addon guessed which part of a dungeon the player runs, and showed steps of the other one when the guess was wrong. And it passed quests beside the player for want of room without saying that other quests could go.

## What Changes
- The tracker asks for the part in Blackrock Spire, and in Dire Maul and Stratholme when the door did not tell it.
- The tracker offers to clean up quests that lead to no dungeon, with a list.

## Impact
- Affected specs: tracker
- Affected code: Engine, Route, Words, UI, Adapter
- Issues: #161, #167
