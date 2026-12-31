## ADDED Requirements

### Requirement: The route does not run back and forth
A long ride back to a zone the route already left SHALL count as 10 minutes more, in the order of the stops and in the choice of the next dungeon. When the route leaves the player's zone and comes back to it, it SHALL be compared with one that first finishes what is open in that zone and what opens there. A quest that only a dungeon needs SHALL not be taken for that when fewer than 8 places are free in the quest log. The zone of a quest place SHALL be that of its own map.

#### Scenario: A chain in the zone
- **WHEN** the player is in Azshara, a chain of quests goes on there, and the prepared order has a dungeon on another continent in between
- **THEN** the chain comes first, and the dungeon after it

#### Scenario: The way leads somewhere else already
- **WHEN** the tracker led to another zone and the player is in a zone with such a chain
- **THEN** the chain comes first when that is better by more than 5 minutes

## MODIFIED Requirements

### Requirement: An open stop at hand comes first
When the player stands at a person with an open step and the quest log has room, that step SHALL come before the route leaves, whatever it is for. That SHALL include quests whose turn is much later, as long as the quest log keeps the places needed up to and in the next dungeon. Another stop close by SHALL NOT lead the player past them. Quests of one person SHALL be at one place.

#### Scenario: Two camps
- **WHEN** the player stands next to a quest giver of a less important goal
- **THEN** that quest giver is the first stop
