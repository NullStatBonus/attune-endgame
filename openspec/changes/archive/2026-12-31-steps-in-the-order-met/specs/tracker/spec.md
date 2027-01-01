## ADDED Requirements

### Requirement: Steps inside follow the way through the dungeon
Inside a dungeon, the tracker, the route window and the Dungeon checklist SHALL list the steps in the order in which the player meets them from the entrance on, for each wing and each half of Blackrock Spire. A step SHALL come after what it needs there.

#### Scenario: Two quests along the way
- **WHEN** the steps of two quests alternate on the way through
- **THEN** they are listed as they are met, not quest by quest

### Requirement: The current step inside follows the player
The current step inside a dungeon SHALL be the first open one after the last step done on this run. Open steps before it SHALL be marked as behind the player, and SHALL become current once nothing is left ahead. A step that still waits for another one SHALL NOT be passed on to.

#### Scenario: Another way
- **WHEN** a boss further in is defeated first
- **THEN** the step after it is current, and the tracker says how many steps lie behind the player

#### Scenario: Nothing left ahead
- **WHEN** only steps behind the player are open
- **THEN** the first of them is current
