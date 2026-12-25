## MODIFIED Requirements

### Requirement: One trip is followed from start to end
The tracker SHALL number the instructions of the current stop once and follow them. The tracker SHALL count finished steps on one line with a tick, the current step SHALL stand out, and the next one SHALL show below it. The Route tab SHALL show each finished step of the current stop with a tick. The route SHALL NOT be planned from a point in the air. At a dock or at sea the crossing SHALL stay the current step.

#### Scenario: Flying over another zone
- **WHEN** the player enters a new zone during a flight
- **THEN** the current step stays

#### Scenario: One of two tasks done
- **WHEN** the player finishes one of two tasks at a stop
- **THEN** the tracker says "1 step done" and the other one stands out

## ADDED Requirements

### Requirement: The tracker keeps its parts apart
The tracker SHALL separate the goal that comes first, the current stop, its steps, and what comes next with thin lines. The place, the readiness and the goals of the stop SHALL be indented under it. The finished, current and next steps SHALL start at the same distance from the edge. A status message SHALL have no lines.

#### Scenario: Several steps done
- **WHEN** three steps of the stop are done
- **THEN** one line says "3 steps done" above the current step
