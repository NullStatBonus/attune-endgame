# tracker Specification

## Purpose
Show the one thing to do now on the screen, with what comes after it.

## Requirements

### Requirement: The current instruction is most prominent
The tracker SHALL show the numbered current stop, its place with coordinates when they are exact, the dungeons and raids it is for, the travel time, one instruction to do now, the step count and what comes next.

#### Scenario: Several steps
- **WHEN** the stop has four steps
- **THEN** the first is shown large, with "Step 1 of 4"

### Requirement: The tracker opens the full route
The tracker SHALL have an icon that opens the Route tab.

#### Scenario: Open the route
- **WHEN** the player clicks the map icon
- **THEN** the route window opens on the Route tab

### Requirement: Every state has a sentence
While the first route is worked out, the tracker and the route window SHALL show a loading cover for at most 15 seconds. The tracker SHALL not appear before the game has its final scale. The tracker SHALL explain a finished route, a failed update, unreadable Attune data, unknown flight points, and a time limit with no room left, each with a next action.

#### Scenario: Time is up
- **WHEN** no stop fits the time limit
- **THEN** the tracker says so and offers one more hour

### Requirement: The tracker can be placed and hidden
The player SHALL be able to show, hide, move, lock, scale and dim the tracker, and reset its place. The place SHALL stay on screen when the scale changes.

#### Scenario: Locked
- **WHEN** the tracker is locked
- **THEN** dragging does not move it

### Requirement: A toast tells when the next stop changes
When enabled, a short toast SHALL name the new next stop. It SHALL NOT appear in combat.

#### Scenario: In combat
- **WHEN** the next stop changes during combat
- **THEN** no toast appears
