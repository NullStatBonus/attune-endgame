# route-window Specification

## Purpose
Show the whole route, the goals and the completed steps in one window.

## Requirements

### Requirement: Stops and steps are numbered
The Route tab SHALL list numbered stops with place, coordinates when they are exact, the dungeons and raids they are for, and travel time. When a stop serves several goals, each of its steps SHALL name its own. A stop SHALL open to show its numbered steps, such as 1.1 and 1.2. A step that takes or hands in a quest SHALL name its own person, zone and, when exact, coordinates.

#### Scenario: Open a stop
- **WHEN** the player opens stop 2
- **THEN** steps 2.1 onward are listed under it

### Requirement: Completed steps are listed
The Completed tab SHALL list every finished step grouped by goal, with a count, and SHALL offer a search.

#### Scenario: Partly done
- **WHEN** 6 of 14 steps of a goal are finished
- **THEN** the heading shows the count and the 6 steps are listed

### Requirement: The window can open at login
A setting SHALL open the route window when the player enters the game. It SHALL be off by default.

#### Scenario: Turned on
- **WHEN** the setting is on and the player logs in
- **THEN** the Route tab opens by itself

#### Scenario: Default
- **WHEN** the player never changed the setting
- **THEN** no window opens at login
