## ADDED Requirements

### Requirement: The player says which part of a dungeon they run
On entering Blackrock Spire, the tracker SHALL ask which half the player is running. In Dire Maul and Stratholme it SHALL ask only when the door did not tell the wing. The part the route is here for SHALL be marked. The answer SHALL decide the steps and the run time, SHALL stay after a reload or a death, and SHALL be asked for again on the next visit. The player SHALL be able to change it inside.

#### Scenario: The other half
- **WHEN** the route led to Lower Blackrock Spire and the player answers Upper
- **THEN** the current run has the steps of the upper half only

#### Scenario: No answer yet
- **WHEN** the player has not answered
- **THEN** the route goes on with the half it led to, until something is done in the other one

#### Scenario: Tracker hidden
- **WHEN** the tracker is minimized or hidden in dungeons
- **THEN** the question is still shown

### Requirement: The player can make room for quests nearby
Before the route leaves quests beside the player for want of room, the tracker SHALL offer to clean up when the quest log holds quests that are not for a dungeon or raid and do not lead to one. The list SHALL show what can be handed in first, and how far each quest is. The addon SHALL never drop a quest. What the player keeps with "Not now" SHALL NOT be asked about again.

#### Scenario: Quests that can go
- **WHEN** 3 quests nearby do not fit and 2 quests in the log lead to no dungeon
- **THEN** the tracker says both numbers and offers to clean up

#### Scenario: Nothing can go
- **WHEN** every quest in the log is for a dungeon or leads to one
- **THEN** nothing is asked, and the tracker says why the quests nearby can wait
