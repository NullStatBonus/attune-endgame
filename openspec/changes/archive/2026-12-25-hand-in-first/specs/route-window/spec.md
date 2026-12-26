## ADDED Requirements

### Requirement: The box names the hand-ins around the next dungeon
The box with the next dungeon SHALL name the places where quests that are ready are handed in before that dungeon, at most four by name, and SHALL count those that wait until later on the route. It SHALL show them while the next dungeons are still being compared. Quests that still need work SHALL NOT be counted.

#### Scenario: After a dungeon
- **WHEN** the player leaves a dungeon with quests ready to hand in, and the route takes some of them before the next dungeon
- **THEN** the box starts with where to hand in first, then names the dungeon, then says how many wait
