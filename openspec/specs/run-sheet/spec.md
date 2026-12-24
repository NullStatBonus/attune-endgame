# run-sheet Specification

## Purpose
Prepare a dungeon run so that the player misses no quest and forgets no item.

## Requirements

### Requirement: A run sheet lists what a run needs
For a chosen dungeon the sheet SHALL list what is missing first: access, the quests to collect, the items to bring, then the tasks inside. Each SHALL name the stop that covers it, or say that it is not on the route. What the player has already SHALL fold away in one line at the end that opens with a click.

#### Scenario: Not collected
- **WHEN** a quest for the run is collected at stop 2
- **THEN** the sheet shows it with "stop 2"

### Requirement: Any open dungeon can be prepared
The dungeon menu SHALL list every open dungeon and raid, those on the route first, each with its state in a few words. For one that is not on the route the sheet SHALL show the next visit only: tasks that wait for an earlier visit are left out. When Attune has nothing for a raid, the sheet SHALL say so.

#### Scenario: Not on the route
- **WHEN** dungeon quests are hidden and the player chooses Scholomance
- **THEN** the sheet lists what is missing for it, and no filter changes

### Requirement: Access
A raid with an attunement SHALL NOT be ready until the player is attuned. A key that one member of the group can have SHALL be named as missing and SHALL NOT hold the player up: the Shadowforge Key, the Scholomance Key and the Seal of Ascension.

#### Scenario: Attunement
- **WHEN** the player has not finished the chain for Onyxia's Lair
- **THEN** the sheet says "Not ready: you are not attuned yet"

#### Scenario: Key for the group
- **WHEN** every quest for Upper Blackrock Spire is collected and the player has no Seal of Ascension
- **THEN** the sheet says "Ready to enter" and names the seal as missing

### Requirement: Put a dungeon first
A button SHALL put the goal of the dungeon before all others. A goal that a filter hides SHALL join the route while it is first, without a change to the filter.

#### Scenario: Hidden goal
- **WHEN** a Raider puts Stratholme first
- **THEN** its steps lead the route, and other dungeon quests stay hidden

### Requirement: Ready to enter
The tracker, the Route tab and the checklist SHALL say that a dungeon is ready to enter when no quest for the run is left to collect and no item to get before it, and otherwise how many are left. Quests that are only offered inside or after the run SHALL NOT hold this up.

#### Scenario: Everything collected
- **WHEN** every quest for the run that can be taken before it is in the log
- **THEN** the dungeon stop says "Ready to enter"

### Requirement: Missed quests are counted
The sheet SHALL show how many of the needed quests are collected, and SHALL warn when quests for the run are not on the route before it.

#### Scenario: Snoozed quest
- **WHEN** the player snoozed the stop with a needed quest
- **THEN** the sheet says how many quests would be missed
