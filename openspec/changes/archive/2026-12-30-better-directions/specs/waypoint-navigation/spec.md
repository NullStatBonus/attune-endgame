## ADDED Requirements

### Requirement: Going to another zone is a step
When a walk leads into another zone, going to that zone SHALL be a step before what follows, one for each zone on the way. Its waypoint SHALL mark this side of the crossing first, and the other side once the player is there. It SHALL be ticked when the player is in the zone, and SHALL stay ticked at the border. In a zone that the way does not lead through, the way SHALL be found anew. There SHALL be no such step when the player is in the zone already.

#### Scenario: Silithus to Un'Goro Crater
- **WHEN** the next stop is in Un'Goro Crater and the player is in Silithus
- **THEN** the current step is "Go to Un'Goro Crater", its waypoint marks the pass, and the person there comes after it

## MODIFIED Requirements

### Requirement: Doors that are hard to find have a way
For a door or place that is hard to find, the steps SHALL lead there point by point, from the side that is closest to the player. The waypoint SHALL mark the next point that has a position. A point without one SHALL be told in words, and SHALL be ticked by the player or by reaching a later point. A point that lies right above or below an earlier one SHALL only count once all points before it are done, and being close to such a door from below SHALL not count as being there.

#### Scenario: Blackrock Depths
- **WHEN** the player rides to Blackrock Depths from the Burning Steppes
- **THEN** the waypoint marks the gate on that side, and the way through the mountain follows step by step

#### Scenario: The Shapers Terrace
- **WHEN** the player rides past below the door on the way to the ramp
- **THEN** the ramp stays the current step
