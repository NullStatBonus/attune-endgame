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

### Requirement: One trip is followed from start to end
The tracker SHALL number the instructions of the current stop once and follow them. Finished steps SHALL stay with a tick, the current step SHALL stand out, and the next one SHALL show below it. The Route tab SHALL show the same for the current stop, with every finished step. The route SHALL NOT be planned from a point in the air: the flight is the current step until it lands. At a dock or at sea the crossing SHALL stay the current step.

#### Scenario: Flying over another zone
- **WHEN** the player enters a new zone during a flight
- **THEN** the flight stays the current step and no other instruction replaces it

#### Scenario: One of two tasks done
- **WHEN** the player finishes one of two tasks at a stop
- **THEN** the finished one stays with a tick and the other one stands out

### Requirement: The deed ticks the step
A step SHALL be ticked when the player does it, before the route is planned again. An open flight map SHALL end the walk to the flight master. Talking to the person of the stop, or opening the auction house there, SHALL end the walk to it, also when the known place is a little off. A new zone or subzone, and a check every few seconds, SHALL notice an arrival by distance.

#### Scenario: Flight master
- **WHEN** the player opens the flight map at the flight master of the trip
- **THEN** the current step says where to fly

#### Scenario: Another person
- **WHEN** the player talks to someone who is not the person of the stop, away from it
- **THEN** the current step stays

#### Scenario: Walked off
- **WHEN** the player closes the flight map and walks 60 yards away
- **THEN** the walk to the flight master is the current step again
