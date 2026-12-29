## ADDED Requirements

### Requirement: Each action outside has its own point
When the current action has a place of its own, the waypoint SHALL mark that place. The next action SHALL move it.

#### Scenario: Two camps
- **WHEN** the player finishes the action at the first camp
- **THEN** the waypoint marks the second camp

### Requirement: Doors that are hard to find have a way
For a door or place that is hard to find, the steps SHALL lead there point by point, from the side that is closest to the player. The waypoint SHALL mark the next point that has a position. A point without one SHALL be told in words, and SHALL be ticked by the player or by reaching a later point.

#### Scenario: Blackrock Depths
- **WHEN** the player rides to Blackrock Depths from the Burning Steppes
- **THEN** the waypoint marks the gate on that side, and the way through the mountain follows step by step

### Requirement: The addon helps to find who the step is about
On request the addon SHALL make a macro that targets the person or enemy of the current step. It SHALL keep the macro up to date outside combat, and SHALL never make one unasked. When one of them is seen, the addon SHALL put the icon chosen in the settings above them, unless there is an icon already, the choice is none, or the group does not allow it.

#### Scenario: The next step
- **WHEN** the current step changes outside combat
- **THEN** the macro targets who the new step is about

#### Scenario: In combat
- **WHEN** the current step changes in combat
- **THEN** the macro changes after the fight
