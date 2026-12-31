## ADDED Requirements

### Requirement: Every waypoint has a text
A waypoint SHALL have a short text that says what is there: a person, a flight master, a dock, a dungeon, a zone, or what to do at a place without a name. A point on a described way SHALL say where the way leads. The text SHALL never be empty or "?". The game's own waypoint shows no text, so there the tracker says it.

#### Scenario: A field with enemies
- **WHEN** the waypoint leads to a place without a name
- **THEN** its text is what to do there, such as "Do the objectives of ..."
