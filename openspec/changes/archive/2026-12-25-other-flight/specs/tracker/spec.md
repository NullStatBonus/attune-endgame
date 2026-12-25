## MODIFIED Requirements

### Requirement: The chosen flight is followed
The addon SHALL read which flight the player chooses, and remember it across a reload. The flight of the trip SHALL be ticked at takeoff, and the next instruction SHALL be the current one. Any other flight SHALL tick nothing; when its place is known, the route SHALL be planned at once from where it lands. Landing SHALL be noticed when it happens.

#### Scenario: The planned flight
- **WHEN** the player takes the flight of the trip
- **THEN** it is ticked at takeoff and the next instruction is the current one

#### Scenario: Another flight
- **WHEN** the trip flies to Morgan's Vigil and the player flies to Stormwind
- **THEN** no step is ticked, and the tracker shows the way on from Stormwind while still in the air
