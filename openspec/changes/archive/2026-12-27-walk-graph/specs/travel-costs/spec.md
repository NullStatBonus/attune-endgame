## MODIFIED Requirements

### Requirement: Walking respects mountains
The way on foot between two zones SHALL lead through known crossings, never in a straight line across. Distances between crossings, flight masters, docks and dungeon doors SHALL be measured along the roads where that is known. Any other way inside a zone SHALL be a straight line times the usual bends of that zone. Points closer than 200 yards SHALL be walked straight to. A crossing that needs a key SHALL NOT be used. When there is no way on foot, the addon SHALL NOT fall back to a straight line.

#### Scenario: Tinkee Steamboil from Ironforge
- **WHEN** both Thorium Point and Morgan's Vigil are known
- **THEN** the route flies to Morgan's Vigil

#### Scenario: From Stormwind to Blackrock Depths
- **WHEN** the player is in Stormwind, knows Morgan's Vigil and Thorium Point, and the next stop is Blackrock Depths
- **THEN** the way is a flight and a short ride, never a ride over the mountains

#### Scenario: From Ironforge to the Searing Gorge
- **WHEN** the player rides from Ironforge to Thorium Point
- **THEN** the way leads through Loch Modan and the Badlands

