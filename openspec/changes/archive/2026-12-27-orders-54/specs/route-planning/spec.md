## MODIFIED Requirements

### Requirement: Shortest route follows a prepared order
With Shortest route, the planner SHALL follow the order prepared for the player's faction and filters, and SHALL respect prerequisites, snoozes, a goal put first and the quest log limit. A step the prepared order does not know SHALL still be planned. Without a prepared order that fits, the live planner SHALL decide. A new prepared order SHALL replace an old one only when whole routes with a tight quest log need no more dungeon visits with it.

#### Scenario: Much is done already
- **WHEN** the player has done many steps in another order
- **THEN** nearby stops count more than the prepared order

#### Scenario: One trip instead of two
- **WHEN** a pickup in Stormwind belongs to the Burning Steppes, and the prepared order visits the Burning Steppes before and after it
- **THEN** Stormwind comes first, unless the current stop, a goal put first or a full quest log is in the way

#### Scenario: Set Collector
- **WHEN** the player follows only the Dungeon Set 2 chain and keys
- **THEN** the live planner orders the route

#### Scenario: An order that is shorter only on paper
- **WHEN** a new order has less travel with plenty of room in the quest log, and more dungeon visits with a nearly full one
- **THEN** it is not used
