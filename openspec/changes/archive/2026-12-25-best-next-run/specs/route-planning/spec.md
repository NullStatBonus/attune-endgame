## ADDED Requirements

### Requirement: The best next dungeon is compared
With **Shortest route** and no goal put first, the planner SHALL play the rest of the route once for each dungeon that can come next and SHALL compare dungeon visits and travel. Fewer visits SHALL win unless one visit less costs more than 90 minutes of travel. What leads already SHALL stay unless another is clearly better. The work SHALL be spread over many frames and SHALL wait during a fight.

#### Scenario: One visit less
- **WHEN** a hand-in outside opens more work in a dungeon that could be entered at once
- **THEN** the hand-in comes first and the dungeon is entered once

### Requirement: The player can choose the next dungeon
The player SHALL be able to put another possible dungeon next. The choice SHALL hold until the player has left that dungeon alive, and SHALL end when that dungeon is not possible any more.

#### Scenario: A way back to the body
- **WHEN** the player dies in the chosen dungeon and stands outside as a ghost
- **THEN** the choice stays

### Requirement: A dungeon is finished before it is left
With **Shortest route**, everything open in a dungeon SHALL be planned in the same visit while the quest log has room.

#### Scenario: Two quests start inside
- **WHEN** the prepared order puts a stop outside between two quests that are both open inside
- **THEN** both are planned in one visit
