## MODIFIED Requirements

### Requirement: A full quest log is cleared first
With Shortest route, when the next quest does not fit the quest log, the route SHALL lead to the carried quests that can be handed in for the least travel, with the work they still need. Quests done in one dungeon run SHALL share the price of the run. It SHALL do so until 2 places are free. The tracker and the Route tab SHALL say so.

#### Scenario: Making room
- **WHEN** the log is full, the next quest does not fit and a carried quest can be handed in
- **THEN** that hand-in comes first, and the tracker shows how full the log is

#### Scenario: Room again
- **WHEN** 2 places are free
- **THEN** the prepared order goes on and the notice is gone

## ADDED Requirements

### Requirement: Room before the door
With Shortest route, a dungeon SHALL be entered only with a free place for every quest that starts inside. A hand-in inside SHALL count only for a quest that waits for it. With fewer places the route SHALL make room first, and the Route tab SHALL say how many places, for which dungeon, and how many quests to drop would do the same. When nothing can be handed in, the dungeon SHALL stay and the warning SHALL say how many are too many. A player who is inside SHALL NOT be sent out.

#### Scenario: Three quests inside, two places
- **WHEN** 38 of 40 quests are in the log, three quests start in the next dungeon and one carried quest can be handed in
- **THEN** that hand-in comes first and the dungeon second

#### Scenario: Another run clears the log
- **WHEN** carried quests are done in one dungeon and the next one has no room
- **THEN** the dungeon that finishes them can come first
