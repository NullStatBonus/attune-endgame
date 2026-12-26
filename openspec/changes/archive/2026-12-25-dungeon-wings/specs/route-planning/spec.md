## ADDED Requirements

### Requirement: Wings are runs of their own
A dungeon with wings SHALL be planned as one run for each wing, with the entrance of that wing. The wings SHALL count separately when dungeon visits are compared, and SHALL have their own checklist and keys. In goals and settings the dungeon SHALL stay one entry. A step whose wing is not known SHALL keep the whole dungeon.

#### Scenario: A quest through two wings
- **WHEN** a quest starts and ends in Dire Maul North and its item is in Dire Maul West
- **THEN** the route goes to the North, to the West, and back to the North

#### Scenario: The key drops in another wing
- **WHEN** the Crescent Key is not in the player's bags and Dire Maul East still has work
- **THEN** East is planned before the West and the North, and the player can still choose those
