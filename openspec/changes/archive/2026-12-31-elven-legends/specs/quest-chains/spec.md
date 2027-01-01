## MODIFIED Requirements

### Requirement: Work is planned where it happens
The work of a quest SHALL be planned where the quest's own text says, not in the zone of its giver. A quest that only delivers something or listens to someone SHALL have no stop between accepting and handing in. An item, a creature or a person for which Attune names only a zone SHALL use the known spot, and a person who also gives a quest SHALL be one stop.

#### Scenario: Dungeon quest from a city
- **WHEN** a quest is accepted in Moonglade and its item is in Dire Maul
- **THEN** the route plans the item in Dire Maul

#### Scenario: Back to the same person
- **WHEN** a quest is accepted from and handed in to the same person, and its work is in a dungeon
- **THEN** the route plans accepting it, the work and handing it in as three steps, and the hand-in waits for the work

#### Scenario: Letter
- **WHEN** a quest only carries a letter from one person to another
- **THEN** no stop lies between the two
