## ADDED Requirements

### Requirement: The chosen flight is followed
The addon SHALL read which flight the player chooses, and remember it across a reload. The flight of the trip SHALL be ticked at takeoff, and the next instruction SHALL be the current one. After any other flight to a known place the route SHALL be planned at once from where that flight lands. A flight to an unknown place SHALL tick nothing. Landing SHALL be noticed when it happens.

#### Scenario: The planned flight
- **WHEN** the player takes the flight of the trip
- **THEN** it is ticked at takeoff and the next instruction is the current one

#### Scenario: Another flight
- **WHEN** the trip flies to Morgan's Vigil and the player flies to Stormwind
- **THEN** the tracker shows the way on from Stormwind while still in the air

## MODIFIED Requirements

### Requirement: One trip is followed from start to end
The tracker SHALL number the instructions of the current stop once and follow them. Finished steps SHALL stay with a tick, the current step SHALL stand out, and the next one SHALL show below it. The Route tab SHALL show the same for the current stop, with every finished step. The route SHALL NOT be planned from a point in the air. At a dock or at sea the crossing SHALL stay the current step.

#### Scenario: Flying over another zone
- **WHEN** the player enters a new zone during a flight
- **THEN** the current step stays

#### Scenario: One of two tasks done
- **WHEN** the player finishes one of two tasks at a stop
- **THEN** the finished one stays with a tick and the other one stands out
