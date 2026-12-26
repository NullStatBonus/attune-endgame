## MODIFIED Requirements

### Requirement: The current instruction is most prominent
The tracker SHALL show one instruction to do now as the most prominent line. It SHALL also show the current stop with its place, coordinates when they are exact, and the travel time to it, and what comes next. No line SHALL have a number in front, and no step a picture. What a stop is for SHALL only be said when it is more than the goal at the top.

#### Scenario: Several steps
- **WHEN** the way to the stop has four steps
- **THEN** the first is shown large, the second below it, then "2 more steps", then the stop

### Requirement: The tracker keeps its parts apart
The tracker SHALL show the way to the current stop as a rail of dots: finished steps, the current one on a gold band, the next one, how many more, and the stop at its end. Once the player is there, the tasks of the stop SHALL take the place of the way. A thin line SHALL separate the rail from the progress above it. A status message SHALL have no line and no dots.

#### Scenario: Several steps done
- **WHEN** three steps of the stop are done
- **THEN** one line says "3 steps done" above the current step

#### Scenario: In the dungeon
- **WHEN** the player is in the dungeon of the current stop
- **THEN** the rail shows its tasks, and not the way there

### Requirement: The tracker always shows progress
While the route has a stop to show, the title of the tracker SHALL be a goal in its color, with a progress bar, the quests done of all, those in the log, and whether it is ready. It SHALL be the goal the player put first, or else the next dungeon or raid on the route. When that dungeon is no goal itself, it SHALL be the goal of that run, and without a dungeon the goal of the first stop. A goal without quests SHALL be passed over. Only a goal put first SHALL have "Clear".

#### Scenario: No goal first
- **WHEN** no goal is put first and the next dungeon is Blackrock Depths
- **THEN** the title is "Blackrock Depths", above the bar

### Requirement: One trip is followed from start to end
The tracker SHALL follow the instructions of the current stop. The tracker SHALL count finished steps on one line, the current step SHALL stand out, and the next one SHALL show below it. The Route tab SHALL show each finished step of the current stop with a tick. The route SHALL NOT be planned from a point in the air. At a dock or at sea the crossing SHALL stay the current step.

#### Scenario: Flying over another zone
- **WHEN** the player enters a new zone during a flight
- **THEN** the current step stays

#### Scenario: One of two tasks done
- **WHEN** the player finishes one of two tasks at a stop
- **THEN** the tracker says "1 step done" and the other one stands out

### Requirement: Stops that need others say so
A dungeon or raid stop SHALL say "Needs a group", and an outdoor stop with an elite target "Elite: bring help", on the tracker and the Route tab. When the next stop is a dungeon, a raid or such a target, the tracker SHALL say so one stop ahead. The tracker SHALL show these notes at one place below its progress bar, and not while the player is in a group. Only the known rank of a target SHALL make it elite. The addon SHALL never say that a step can be done alone.

#### Scenario: Dungeon ahead
- **WHEN** the next stop is Blackrock Depths and the player is alone
- **THEN** the tracker says "Next stop needs a group"

#### Scenario: On the way to a dungeon
- **WHEN** the current stop is a dungeon and the player is alone
- **THEN** the tracker says "Needs a group"

#### Scenario: Group found
- **WHEN** the player joins a group
- **THEN** the note is gone, and the Route tab keeps its mark
