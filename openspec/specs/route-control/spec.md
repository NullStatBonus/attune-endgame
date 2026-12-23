# route-control Specification

## Purpose
Let the player overrule the planned route and fit it to the time they have.

## Requirements

### Requirement: Snooze
The player SHALL be able to snooze a stop for 1, 4, 8 or 24 hours. The Route tab SHALL offer to undo the last snooze at the top, list the other snoozed stops, and offer to bring each one back. A stop SHALL NOT be set aside for good.

#### Scenario: Snooze ends
- **WHEN** the chosen time has passed
- **THEN** the stop returns without any action

#### Scenario: Bring back
- **WHEN** the player brings a snoozed stop back
- **THEN** only that stop returns

### Requirement: One goal first
The player SHALL be able to choose one goal to put before all others from a table. For each unfinished goal the table SHALL show the quests handed in, the quests in the log, the time and stops left on the route, and what is next or what it waits on. It SHALL sort by each column and filter by kind. The chosen goal SHALL show above the stops and on the tracker with one bar for quests handed in and in the log, and a way to clear it.

#### Scenario: Nothing to do yet
- **WHEN** a goal has no stop on the route
- **THEN** it comes last, cannot be chosen, and says why

#### Scenario: Goal first
- **WHEN** a goal is set first
- **THEN** its open steps come before the steps of other goals

### Requirement: Time limit
The player SHALL be able to set the time they have. A new limit SHALL show at once, also in combat, with the number of stops that fit. Stops that do not fit SHALL be marked, not removed. The limit SHALL last until the next login or reload.

#### Scenario: One hour
- **WHEN** the limit is one hour
- **THEN** later stops are under "Does not fit tonight"
