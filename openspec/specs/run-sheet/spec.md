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
The tracker, the Route tab, the goal table and the checklist SHALL say that a dungeon is ready to enter when no quest for the run is left to collect and no item to get before it, and otherwise how many are left. Quests that are only offered inside or after the run SHALL NOT hold this up. A goal SHALL be as ready as the checklist of its next run, which also counts the quests of other goals and those that come too late.

#### Scenario: Everything collected
- **WHEN** every quest for the run that can be taken before it is in the log
- **THEN** the dungeon stop says "Ready to enter"

#### Scenario: A quest of another goal is missing
- **WHEN** all quests of a goal are collected and its next run still needs a quest of another goal
- **THEN** the goal says that a quest is left to collect, like the checklist

### Requirement: Missed quests are named
When the route takes a quest for the run only after it, or not at all, the sheet SHALL list it apart from the quests to collect first, with the stop where it starts. When nothing else is missing, the tracker SHALL name it when it is one quest, and otherwise count them.

#### Scenario: Quest starts later
- **WHEN** the run is stop 1 and one of its quests starts at stop 49
- **THEN** the tracker says "Too early for" with the name of the quest and "it starts at stop 49"

#### Scenario: Snoozed quest
- **WHEN** the player snoozed the stop with a needed quest
- **THEN** the tracker names the quest and says that it is not on the route

### Requirement: Quests that are not offered are left out
A quest for a trade SHALL be planned only when the player has the skill and the specialization it needs, and none that closes it, or has the quest in the quest log or done. A change of skill or specialization SHALL plan the route again. Quests for a trade that Attune leaves out SHALL be added for those who are offered them.

#### Scenario: Not a Weaponsmith
- **WHEN** the player is a Blacksmith and not a Weaponsmith, and has never taken the quest
- **THEN** Snakestone of the Shadow Huntress is on no route and no checklist

#### Scenario: Another specialization
- **WHEN** a Weaponsmith has become a Master Swordsmith and has never taken the quest
- **THEN** Snakestone of the Shadow Huntress is on no route and no checklist

#### Scenario: Blacksmith
- **WHEN** the player has a Blacksmithing skill of 285
- **THEN** Lorax's Tale and The Demon Forge are planned for Upper Blackrock Spire

### Requirement: Quests for a trade carry a flag
A quest that only some crafters are offered SHALL show the trade after its name, at the same place on the tracker, the Route tab and the checklist. A player who is not offered the quest SHALL see neither the quest nor the flag.

#### Scenario: Flag
- **WHEN** a Blacksmith is sent to Lorax
- **THEN** the step says "Blacksmith" after the name of the quest

### Requirement: The sheet names every item for a run
The sheet SHALL list apart: the items to bring, what to collect after accepting a quest, and what the quests give the player to use. Each SHALL say where it comes from and for which quest, and SHALL say when one set is enough for the group. An item of a quest in the log that is in neither the bags nor the bank SHALL be named as missing.

#### Scenario: The Love Potion
- **WHEN** The Love Potion is planned for Blackrock Depths
- **THEN** the sheet lists the Gromsblood, the Giant Silver Vein and Nagmara's Filled Vial

### Requirement: Tasks inside say what and where
A task inside SHALL say what to do, where inside the dungeon, and for which quest.

#### Scenario: A Taste of Flame
- **WHEN** the player opens the sheet for Blackrock Depths with A Taste of Flame in the log
- **THEN** the task says to kill Bael'Gar and use the molt on his body, and where he is
