## ADDED Requirements

### Requirement: The halves of Blackrock Spire are two runs
Lower and Upper Blackrock Spire SHALL be separate runs. The route SHALL put another stop between them when one is open, unless the player chooses the other half. Inside, the half SHALL be the one the route led to, until something is done in the other.

#### Scenario: Quests for both halves
- **WHEN** both halves have open quests and other stops are open too
- **THEN** the route does not go from one half straight into the other

### Requirement: An item to use is fetched from the bank
When a quest in the log needs an item that it gave to the player, and the item is in the bank and not in the bags, the route SHALL plan a stop at the bank before the step that needs it. An item that is in neither SHALL have no stop.

#### Scenario: In the bank
- **WHEN** the player has A Taste of Flame and the Altered Black Dragonflight Molt is in the bank
- **THEN** a stop at the bank comes before Blackrock Depths
