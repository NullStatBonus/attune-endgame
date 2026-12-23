# route-planning Specification

## Purpose
Order all open steps into one efficient route from the player's location, and keep it current.

## Requirements

### Requirement: One route through every enabled goal
The addon SHALL order the open steps of all enabled goals from the player's current place, grouping steps at the same place into one numbered stop, and SHALL respect the order each chain needs. The route SHALL be described as an estimate, not as a proven shortest path.

#### Scenario: Shared city
- **WHEN** two goals have quests in the same place
- **THEN** one stop holds both

#### Scenario: Prerequisites
- **WHEN** a dungeon step needs a quest from a city
- **THEN** the city stop comes first

### Requirement: A dungeon waits for its quests
The planner SHALL prefer to collect the quests and items that a dungeon run needs before it plans that run.

#### Scenario: Missing quest
- **WHEN** a quest for the dungeon can still be collected elsewhere
- **THEN** collecting it comes before the run unless the detour costs more than another visit

### Requirement: The route follows the player
The addon SHALL plan again when the player moves more than 150 yards from the last planned place, changes zone, or changes a quest, item, level, reputation, flight point or home inn, or when Attune marks a step of the current stop. Changes that come in bursts SHALL cause at most one plan every 5 seconds. During combat, planning SHALL wait until combat ends unless the player made the choice. A failed plan SHALL keep the last route.

#### Scenario: Move away
- **WHEN** the player rides 200 yards
- **THEN** travel times and, if better, the order change without a click

### Requirement: The current stop does not flicker
After a change that the player did not choose, the current stop SHALL stay first unless another route is clearly better. After a player choice, the route SHALL be planned afresh.

#### Scenario: Small move
- **WHEN** another order saves only a little time
- **THEN** the current stop stays

#### Scenario: Restore a stop
- **WHEN** the player brings a stop back
- **THEN** the best order is used, whatever stop was current

### Requirement: Planning does not freeze the game
Planning SHALL be split over frames, with about 6 milliseconds of work before it yields.

#### Scenario: Full plan
- **WHEN** all goals are open
- **THEN** the plan is finished over several frames
