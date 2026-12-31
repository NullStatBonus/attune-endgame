# waypoint-navigation Specification

## Purpose
Point the player to the next place with the navigation tool they have.

## Requirements

### Requirement: The waypoint follows the current step
The addon SHALL point to the first place the player must walk to, such as a flight master before a flight. When the first step is a teleport, it SHALL show no waypoint.

#### Scenario: Flight first
- **WHEN** the current step is to go to a flight master
- **THEN** the waypoint marks the flight master, not the final stop

### Requirement: Every waypoint has a text
A waypoint SHALL have a short text that says what is there: a person, a flight master, a dock, a dungeon, a zone, or what to do at a place without a name. A point on a described way SHALL say where the way leads. The text SHALL never be empty or "?". The game's own waypoint shows no text, so there the tracker says it.

#### Scenario: A field with enemies
- **WHEN** the waypoint leads to a place without a name
- **THEN** its text is what to do there, such as "Do the objectives of ..."

### Requirement: The player chooses the provider
The player SHALL be able to choose automatic, TomTom, WaypointUI or the game's own waypoint, and to turn the waypoint off.

#### Scenario: TomTom missing
- **WHEN** the choice is automatic and TomTom is not loaded
- **THEN** another available provider is used

### Requirement: The player's own waypoint comes back
The addon SHALL save the player's own game waypoint before it sets one, and SHALL restore it when it no longer needs the waypoint, also after a reload.

#### Scenario: Waypoint off
- **WHEN** the player turns the waypoint off
- **THEN** the earlier map pin is back

### Requirement: Approximate places say so
When only a zone is known, the steps SHALL say that the waypoint marks the area.

#### Scenario: Zone only
- **WHEN** Attune gives a zone without a position
- **THEN** the stop has a step that says the place is not exact

### Requirement: Dungeon stops lead to the entrance
A dungeon stop SHALL lead to the entrance, or to the mouth of the tunnel when the portal lies deep inside. When the entrance is not confirmed, the Route tab SHALL say that the waypoint marks the area. Walking in SHALL then teach the exact spot, unless the player was last seen more than 500 yards from the expected one.

#### Scenario: Not confirmed
- **WHEN** The Shapers Terrace is a stop and the player has not been there
- **THEN** the Route tab says that the waypoint marks the area

#### Scenario: Summoned
- **WHEN** the player is summoned into The Shapers Terrace from another zone
- **THEN** no entrance is learned

### Requirement: Each action outside has its own point
When the current action has a place of its own, the waypoint SHALL mark that place. The next action SHALL move it.

#### Scenario: Two camps
- **WHEN** the player finishes the action at the first camp
- **THEN** the waypoint marks the second camp

### Requirement: Going to another zone is a step
When a walk leads into another zone, going to that zone SHALL be a step before what follows, one for each zone on the way. Its waypoint SHALL mark this side of the crossing first, and the other side once the player is there. It SHALL be ticked when the player is in the zone, and SHALL stay ticked at the border. In a zone that the way does not lead through, the way SHALL be found anew. There SHALL be no such step when the player is in the zone already.

#### Scenario: Silithus to Un'Goro Crater
- **WHEN** the next stop is in Un'Goro Crater and the player is in Silithus
- **THEN** the current step is "Go to Un'Goro Crater", its waypoint marks the pass, and the person there comes after it

### Requirement: Doors that are hard to find have a way
For a door or place that is hard to find, the steps SHALL lead there point by point, from the side that is closest to the player. The waypoint SHALL mark the next point that has a position. A point without one SHALL be told in words, and SHALL be ticked by the player or by reaching a later point. A point that lies right above or below an earlier one SHALL only count once all points before it are done, and being close to such a door from below SHALL not count as being there.

#### Scenario: Blackrock Depths
- **WHEN** the player rides to Blackrock Depths from the Burning Steppes
- **THEN** the waypoint marks the gate on that side, and the way through the mountain follows step by step

#### Scenario: The Shapers Terrace
- **WHEN** the player rides past below the door on the way to the ramp
- **THEN** the ramp stays the current step

### Requirement: The addon helps to find who the step is about
On request the addon SHALL make a macro that targets the person or enemy of the current step. It SHALL keep the macro up to date outside combat, and SHALL never make one unasked. The macro SHALL also put the icon chosen in the settings above them, unless there is an icon already, the choice is none, or the group does not allow it. The addon SHALL never set an icon itself, because the game blocks that.

#### Scenario: The next step
- **WHEN** the current step changes outside combat
- **THEN** the macro targets who the new step is about

#### Scenario: In combat
- **WHEN** the current step changes in combat
- **THEN** the macro changes after the fight

### Requirement: Places are links
A click on a place in the details window SHALL point the waypoint there, also when the route's own waypoint is off. It SHALL stay there while the route is planned again, until the player arrives, clicks it again or goes back to the route. The tracker SHALL say where it leads meanwhile. A place without an exact point SHALL not be a link.

#### Scenario: Whom to hand in to
- **WHEN** the player clicks the person a quest is handed in to
- **THEN** the waypoint leads to that person
