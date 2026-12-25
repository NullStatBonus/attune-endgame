## ADDED Requirements

### Requirement: A missing reputation can be earned on the route
When a quest waits for a reputation, the Route tab SHALL say how much is missing, from the game's own number, and how many quests wait. Where the addon knows a way to earn it, a click SHALL show what helps, and another SHALL put it on the route as a stop. It SHALL never be added by itself, and the player SHALL be able to take it off. The stop SHALL end when the standing is reached. No time and no number of kills SHALL be given.

#### Scenario: Asked for
- **WHEN** the player clicks "Add to my route" for Timbermaw Hold
- **THEN** a stop in Felwood says how much reputation is left to earn

#### Scenario: Reached
- **WHEN** the player becomes Neutral with Timbermaw Hold
- **THEN** the stop is gone and the quests that waited are planned
