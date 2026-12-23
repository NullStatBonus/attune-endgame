# run-sheet Specification

## Purpose
Prepare a dungeon run so that the player misses no quest and forgets no item.

## Requirements

### Requirement: A run sheet lists what a run needs
For a chosen dungeon on the route, the sheet SHALL list the quests to collect first, the items to bring and the tasks inside, each with its state or the stop that covers it.

#### Scenario: Not collected
- **WHEN** a quest for the run is collected at stop 2
- **THEN** the sheet shows it with "stop 2"

### Requirement: Ready to enter
The tracker, the Route tab and the checklist SHALL say that a dungeon is ready to enter when no quest for the run is left to collect before it, and otherwise how many are left. Quests that are only offered inside or after the run SHALL NOT hold this up.

#### Scenario: Everything collected
- **WHEN** every quest for the run that can be taken before it is in the log
- **THEN** the dungeon stop says "Ready to enter"

### Requirement: Missed quests are counted
The sheet SHALL show how many of the needed quests are collected, and SHALL warn when quests for the run are not on the route before it.

#### Scenario: Snoozed quest
- **WHEN** the player snoozed the stop with a needed quest
- **THEN** the sheet says how many quests would be missed
