# waypoint-navigation Specification

## Purpose
Point the player to the next place with the navigation tool they have.

## Requirements

### Requirement: The arrow follows the current step
The addon SHALL point to the first place the player must walk to, such as a flight master before a flight. When the first step is a teleport, it SHALL show no arrow.

#### Scenario: Flight first
- **WHEN** the current step is to go to a flight master
- **THEN** the arrow points to the flight master, not to the final stop

### Requirement: The player chooses the provider
The player SHALL be able to choose automatic, TomTom, WaypointUI or the game's own waypoint, and to turn the arrow off.

#### Scenario: TomTom missing
- **WHEN** the choice is automatic and TomTom is not loaded
- **THEN** another available provider is used

### Requirement: The player's own waypoint comes back
The addon SHALL save the player's own game waypoint before it sets one, and SHALL restore it when it no longer needs the arrow, also after a reload.

#### Scenario: Arrow off
- **WHEN** the player turns the arrow off
- **THEN** the earlier map pin is back

### Requirement: Approximate places say so
When only a zone is known, the steps SHALL say that the arrow points to the area.

#### Scenario: Zone only
- **WHEN** Attune gives a zone without a position
- **THEN** the stop has a step that says the place is not exact
