# waypoint-navigation Specification

## Purpose
Point the player to the next place with the navigation tool they have.

## Requirements

### Requirement: The waypoint follows the current step
The addon SHALL point to the first place the player must walk to, such as a flight master before a flight. When the first step is a teleport, it SHALL show no waypoint.

#### Scenario: Flight first
- **WHEN** the current step is to go to a flight master
- **THEN** the waypoint marks the flight master, not the final stop

### Requirement: The player chooses the provider
The player SHALL be able to choose automatic, TomTom, WaypointUI or the game's own waypoint, and to turn the waypoint off.

#### Scenario: TomTom missing
- **WHEN** the choice is automatic and TomTom is not loaded
- **THEN** another available provider is used

### Requirement: The player's own waypoint comes back
The addon SHALL save the player's own game waypoint before it sets one, and SHALL restore it when it no longer needs the waypoint, also after a reload.

#### Scenario: Waypoint off
- **WHEN** the player turns the waypoint off
- **THEN** the earlier map pin is back

### Requirement: Approximate places say so
When only a zone is known, the steps SHALL say that the waypoint marks the area.

#### Scenario: Zone only
- **WHEN** Attune gives a zone without a position
- **THEN** the stop has a step that says the place is not exact

### Requirement: Dungeon stops lead to the entrance
A dungeon stop SHALL lead to the entrance, or to the mouth of the tunnel when the portal lies deep inside. When the entrance is not confirmed, the Route tab SHALL say that the waypoint marks the area. Walking in SHALL then teach the exact spot, unless the player was last seen more than 500 yards from the expected one.

#### Scenario: Not confirmed
- **WHEN** The Shapers Terrace is a stop and the player has not been there
- **THEN** the Route tab says that the waypoint marks the area

#### Scenario: Summoned
- **WHEN** the player is summoned into The Shapers Terrace from another zone
- **THEN** no entrance is learned
