## MODIFIED Requirements

### Requirement: The tracker keeps its parts apart
The tracker SHALL separate the progress, the current stop, its steps, and what comes next with thin lines. The place, the readiness and the goals of the stop SHALL be indented under it. The finished, current and next steps SHALL start at the same distance from the edge. A status message SHALL have no lines.

#### Scenario: Several steps done
- **WHEN** three steps of the stop are done
- **THEN** one line says "3 steps done" above the current step

## ADDED Requirements

### Requirement: The tracker always shows progress
While the route has a stop to show, the tracker SHALL show a progress bar with the quests done, in the log and in all, and the travel time left. It SHALL be for the goal the player put first, as "First", or else for the next dungeon or raid on the route, as "Next". When that dungeon is no goal itself, it SHALL be for the goal of that run, and without a dungeon for the goal of the first stop. A goal without quests SHALL be passed over. Only a goal put first SHALL have "Clear".

#### Scenario: No goal first
- **WHEN** no goal is put first and the next dungeon is Blackrock Depths
- **THEN** the tracker says "Next: Blackrock Depths" above the bar
