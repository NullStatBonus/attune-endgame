# route-control Specification

## Purpose
Let the player overrule the planned route and fit it to the time they have.

## Requirements

### Requirement: Skip and snooze
The player SHALL be able to set a stop aside until they bring it back, or for one hour. The Route tab SHALL list what is set aside and offer to bring each one back.

#### Scenario: Snooze ends
- **WHEN** an hour has passed
- **THEN** the stop returns without any action

#### Scenario: Bring back
- **WHEN** the player brings a skipped stop back
- **THEN** only that stop returns

### Requirement: One goal first
The player SHALL be able to choose one goal by name to put before all others, and to undo that in the same place.

#### Scenario: Goal first
- **WHEN** a goal is set first
- **THEN** its open steps come before the steps of other goals

### Requirement: Time limit
The player SHALL be able to set the time they have. A new limit SHALL show at once, also in combat, with the number of stops that fit. Stops that do not fit SHALL be marked, not removed. The limit SHALL last until the next login or reload.

#### Scenario: One hour
- **WHEN** the limit is one hour
- **THEN** later stops are under "Does not fit tonight"
