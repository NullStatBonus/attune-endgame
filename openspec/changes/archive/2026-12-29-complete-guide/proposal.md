# Every step says what to do, where and with what

## Why
The route was good, but the guide was not: steps did not say whom to kill, where, or what to use. Needed items were not named, also when they lay in the bank. Lower and Upper Blackrock Spire were planned as one trip. An audit of all 246 quests found gaps in 231 of them.

## What Changes
- `tools/guide.json` holds what the audit found, in our own words, with sources and what is still unconfirmed. `tools/build_guide.py` makes `Data/Guide.lua` from it.
- Tracker, Route tab and checklist say what to do, where, and for which quest.
- One line is one action, with a Done button for what the game does not report. Outside each action has its own waypoint, and ways lead to doors that are hard to find.
- A macro and an icon help to find the person or enemy of the step.
- The checklist lists what to bring, what to collect after accepting, and what the quests give.
- An item to use that lies in the bank gets a stop at the bank.
- The halves of Blackrock Spire are two runs, with something else between them.
- The step for Mother's Milk follows the poison, not the kill.
- Places and prerequisites of quests corrected. The prepared orders were searched again.
- Guard rule G12: no quest without words, none that waits for the other faction.

## Impact
- Affected specs: quest-chains, route-planning, run-sheet, tracker, route-window, waypoint-navigation
- Affected code: Chains, Route, Engine, Words, UI, Target, Settings, Adapter, Data, tools, policy
- Issues: #116, #118 to #138, #140, roadmap #139
