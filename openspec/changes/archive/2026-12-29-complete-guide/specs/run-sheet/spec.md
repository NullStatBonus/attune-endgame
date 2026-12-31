## ADDED Requirements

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
