## MODIFIED Requirements

### Requirement: Stops that need others say so
A dungeon or raid stop SHALL say "Needs a group", and an outdoor stop with an elite target "Elite: bring help", on the tracker and the Route tab. When the next stop is a dungeon, a raid or such a target, the tracker SHALL say so one stop ahead. The tracker SHALL show these notes at one place at its bottom, and not while the player is in a group. Only the known rank of a target SHALL make it elite. The addon SHALL never say that a step can be done alone.

#### Scenario: Dungeon ahead
- **WHEN** the next stop is Blackrock Depths and the player is alone
- **THEN** the tracker says "Next stop needs a group: Blackrock Depths"

#### Scenario: On the way to a dungeon
- **WHEN** the current stop is a dungeon and the player is alone
- **THEN** the tracker says "Needs a group"

#### Scenario: Group found
- **WHEN** the player joins a group
- **THEN** the note is gone, and the Route tab keeps its mark
