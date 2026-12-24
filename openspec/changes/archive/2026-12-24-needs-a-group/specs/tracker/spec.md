## ADDED Requirements

### Requirement: Stops that need others say so
An outdoor stop with an elite target SHALL say "Elite: bring help" on the tracker and the Route tab. When the next stop is a dungeon, a raid or such a target, the tracker SHALL say so one stop ahead. Both notes SHALL share one place at the bottom of the tracker, and SHALL NOT show while the player is in a group. Only the rank of the target SHALL decide. Without a known rank there SHALL be no note, and the addon SHALL never say that a step can be done alone.

#### Scenario: Dungeon ahead
- **WHEN** the next stop is Blackrock Depths and the player is alone
- **THEN** the tracker says "Next stop needs a group: Blackrock Depths"

#### Scenario: Group found
- **WHEN** the player joins a group
- **THEN** the note is gone, and the Route tab keeps its mark
