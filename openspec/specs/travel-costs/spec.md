# travel-costs Specification

## Purpose
Estimate how long each way to travel takes, with every means the character has.

## Requirements

### Requirement: All ways to travel are compared
Travel time SHALL consider distance at the character's own speed, discovered flight points and their connections, boats, zeppelins and the tram, including an average wait. Only transport that the character's faction can use SHALL be considered. When a stop cannot be reached with the allowed ways to travel, the addon SHALL say so and name the setting.

#### Scenario: Other continent
- **WHEN** the next stop is on the other continent
- **THEN** the steps name the dock or tower and the boat or zeppelin

#### Scenario: Turned off
- **WHEN** boats and zeppelins are off in settings
- **THEN** no step uses one

### Requirement: Closed zones are left by their road
Mount Hyjal SHALL be reached on foot only through Darkwhisper Gorge, and Winterspring only through Timbermaw Hold.

#### Scenario: Out of Mount Hyjal
- **WHEN** the player is in Mount Hyjal, knows the flight point of Tainted Foothills and the next stop is in the Eastern Kingdoms
- **THEN** the route starts at that flight master, not at the one in Felwood

### Requirement: Known flight points are used
The addon SHALL learn the character's flight points of a continent when a flight map opens there. At level 60 it SHALL count the points of a continent without a recorded one as known. Below level 60 it SHALL use only recorded points, and SHALL say how to fix it when there are none.

#### Scenario: Level 60, other continent never opened
- **WHEN** a level 60 character has recorded flight points only in Kalimdor
- **THEN** the route uses those, and every flight point of the faction in the Eastern Kingdoms

#### Scenario: Never opened
- **WHEN** a character below level 60 has not opened a flight map yet
- **THEN** the tracker says that flight points are unknown and times are for riding

#### Scenario: Map opened
- **WHEN** the player opens a flight map
- **THEN** the points are saved for the character and the route is planned again

### Requirement: Teleports respect their cooldowns
The hearthstone, class teleports and owned teleport items SHALL be considered with their real cooldown. A cooldown SHALL carry forward through the planned route. The route SHALL wait for one only when waiting is still faster than travelling. A teleport with a cooldown SHALL be used only when it saves a twelfth of that cooldown, at least 1 and at most 5 minutes.

#### Scenario: Ready
- **WHEN** the hearthstone is ready and lands near the next stop
- **THEN** the first step is to use it

#### Scenario: On cooldown
- **WHEN** the hearthstone is ready in 40 minutes and riding takes 10
- **THEN** the route does not use it

#### Scenario: Used once
- **WHEN** the route uses the hearthstone early
- **THEN** it is not planned again before its cooldown ends

### Requirement: The place of the inn is found
The addon SHALL find the place of the player's inn from its name, also when the flight point there has another name or the town has none, and SHALL learn it when the player binds or stands there. When the place is not known, the Route tab SHALL say that the hearthstone is not used.

#### Scenario: Stormwind City
- **WHEN** the hearthstone is set to Stormwind City
- **THEN** the route can use it

### Requirement: Flights and ships take their known time
Flight times SHALL follow the client's own paths at the speed that matches published flight times. Boats and zeppelins SHALL include the time they lose at each dock. With the WoW Forever perk Frequent Flier, flights SHALL be planned a fifth faster.

#### Scenario: A clocked flight
- **WHEN** a flight between two neighbouring flight points is planned
- **THEN** its time is within 5% of the published one

#### Scenario: Frequent Flier
- **WHEN** the character has the perk
- **THEN** a flight of 120 seconds is planned as 100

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

### Requirement: Darnassus is reached by its portal
The way between Rut'theran Village and Darnassus SHALL be the walk to and from the portal, not the distance between them.

#### Scenario: A hand-in in Darnassus
- **WHEN** the player lands at Rut'theran Village for a hand-in in the Cenarion Enclave
- **THEN** the walk is short

### Requirement: A place counts in the zone of its map
When the map of a place is known, the way there SHALL be worked out in that zone. The coarse map of zones SHALL only decide for a place without one.

#### Scenario: A cave behind a mountain
- **WHEN** the next stop is the cave at the top of Jintha'Alor
- **THEN** the way goes through The Hinterlands, not from Hammerfall or Refuge Pointe in Arathi
