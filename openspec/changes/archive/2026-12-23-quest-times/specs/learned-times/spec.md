## ADDED Requirements

### Requirement: Quest work is compared with its estimate
The addon SHALL time the work of a quest from arriving at its place until the quest is ready to hand in, and SHALL keep one factor for all quests instead of a time for each. Only work that is the whole stop, is estimated at 4 minutes or more and was not begun before SHALL count. Time away from the keyboard or far from the place SHALL NOT count.

#### Scenario: Slower than estimated
- **WHEN** three quests each took a fifth longer than estimated
- **THEN** later quest work is planned a fifth longer

#### Scenario: Begun before
- **WHEN** some of the objectives are done before the player arrives
- **THEN** the work of that quest is not measured
