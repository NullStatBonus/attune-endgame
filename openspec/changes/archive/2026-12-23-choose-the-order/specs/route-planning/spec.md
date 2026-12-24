## ADDED Requirements

### Requirement: Shortest route follows a prepared order
With Shortest route, the planner SHALL follow the order prepared for the player's faction and filters, and SHALL respect prerequisites, snoozes, a goal put first and the quest log limit. A step the prepared order does not know SHALL still be planned. Without a prepared order that fits, the live planner SHALL decide.

#### Scenario: Much is done already
- **WHEN** the player has done many steps in another order
- **THEN** nearby stops count more than the prepared order

#### Scenario: Set Collector
- **WHEN** the player follows only the Dungeon Set 2 chain and keys
- **THEN** the live planner orders the route

## MODIFIED Requirements

### Requirement: Attunements come first
With Attunements first, the planner SHALL serve attunement and key chains first, then dungeon quests, then raid quests and optional chains. What a step is needed for SHALL decide, not where it happens. When a step serves several goals, the most important one counts. A less important stop SHALL come earlier only when all such detours since the last important stop cost at most 5 minutes together, or when it collects a quest for the dungeon that is entered next.

#### Scenario: Attunement inside a dungeon
- **WHEN** the chain for Onyxia's Lair needs a quest inside Blackrock Depths
- **THEN** that run is planned as attunement

#### Scenario: Dungeon quest on the way
- **WHEN** a dungeon quest is a minute from the way to an attunement step
- **THEN** it may be taken on the way
