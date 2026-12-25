## ADDED Requirements

### Requirement: Dungeon stops lead to the entrance
A dungeon stop SHALL lead to the entrance, or to the mouth of the tunnel when the portal lies deep inside. When the entrance is not confirmed, the Route tab SHALL say that the waypoint marks the area. Walking in SHALL then teach the exact spot, unless the player was last seen more than 500 yards from the expected one.

#### Scenario: Not confirmed
- **WHEN** The Shapers Terrace is a stop and the player has not been there
- **THEN** the Route tab says that the waypoint marks the area

#### Scenario: Summoned
- **WHEN** the player is summoned into The Shapers Terrace from another zone
- **THEN** no entrance is learned
