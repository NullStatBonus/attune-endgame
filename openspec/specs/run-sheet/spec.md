# run-sheet Specification

## Purpose
Prepare a dungeon run so that the player misses no quest and forgets no item.

## Requirements

### Requirement: A run sheet lists what a run needs
For a chosen dungeon on the route, the sheet SHALL list the quests to collect first, the items to bring and the tasks inside, each with its state or the stop that covers it.

#### Scenario: Not collected
- **WHEN** a quest for the run is collected at stop 2
- **THEN** the sheet shows it with "stop 2"

### Requirement: Missed quests are counted
The sheet SHALL show how many of the needed quests are collected, and SHALL warn when quests for the run are not on the route before it.

#### Scenario: Skipped quest
- **WHEN** the player skipped the stop with a needed quest
- **THEN** the sheet says how many quests would be missed
