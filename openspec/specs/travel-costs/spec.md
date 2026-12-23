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

### Requirement: Only discovered flight points are used
The addon SHALL learn the character's flight points when a flight map opens. Until then it SHALL use no flights and SHALL say how to fix that.

#### Scenario: Never opened
- **WHEN** no flight map was opened yet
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
