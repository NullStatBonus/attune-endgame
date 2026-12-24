## ADDED Requirements

### Requirement: Quest work has its own time
The route and the time limit SHALL use an estimated time for the work of each quest outside a dungeon, worked out from the number of targets, drop chances and health. Steps that share the work of one quest SHALL share its time. Where the data does not say enough, the route SHALL use 8 minutes.

#### Scenario: Many kills
- **WHEN** a quest asks for 30 kills
- **THEN** it is planned longer than a quest that asks for one target

#### Scenario: Nothing known
- **WHEN** the data has no objectives for a quest
- **THEN** its work is planned at 8 minutes
