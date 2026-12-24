## ADDED Requirements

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
