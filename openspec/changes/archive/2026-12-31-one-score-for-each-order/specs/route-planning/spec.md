## ADDED Requirements

### Requirement: Each order has its own score
With Fastest route, the route with the least time SHALL win: travel, waiting and the time inside dungeons. A dungeon SHALL count with the time the player's own runs took, or its usual time before there are any. With Complete dungeons, the route with the fewest dungeon runs SHALL win, and time SHALL decide between routes with as many. The same score SHALL order the stops and choose the next dungeon.

#### Scenario: A short dungeon
- **WHEN** one run more in a short dungeon saves more travel than the run takes
- **THEN** Fastest route takes it, and Complete dungeons does not

## MODIFIED Requirements

### Requirement: An open stop at hand comes first
When the player stands at a person with an open step, that step SHALL come before the route leaves, whatever it is for. A quest whose turn is much later SHALL be taken as long as the quest log keeps the places needed up to and in the next dungeon, unless the whole route takes more than 5 minutes less without it. A hand-in SHALL never be passed. Another stop close by SHALL NOT lead the player past them. Quests of one person SHALL be at one place.

#### Scenario: Two camps
- **WHEN** the player stands next to a quest giver of a less important goal
- **THEN** that quest giver is the first stop

#### Scenario: No room before the next dungeon
- **WHEN** the quest log needs its last free place for the next dungeon
- **THEN** the route passes this person, and the tracker names them and says for which dungeon the room is

## RENAMED Requirements

- FROM: `### Requirement: The route does not run back and forth`
- TO: `### Requirement: The route finishes the player's zone`
