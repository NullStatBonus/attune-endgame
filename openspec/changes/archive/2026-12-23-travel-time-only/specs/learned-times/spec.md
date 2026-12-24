## MODIFIED Requirements

### Requirement: Measured times replace estimates carefully
The addon SHALL use the middle of the last nine times. The built-in estimate SHALL count as one of them until there are three. Estimates and measured runs SHALL be used to choose the order of the stops, and SHALL NOT be part of a total. The times SHALL be kept for the account.

#### Scenario: One long run
- **WHEN** three runs took about an hour and the fourth took five
- **THEN** the dungeon is still planned for about an hour

### Requirement: The player sees what is measured
From three runs on, the tracker and the Dungeon checklist SHALL show the player's own time of a run. Before that they SHALL show no time for it. A command SHALL list the learned times, and another SHALL forget them after a confirmation.

#### Scenario: Nothing yet
- **WHEN** the player asks for the times before any run
- **THEN** the addon says that it learns them from runs and rides

#### Scenario: Two runs
- **WHEN** two runs of a dungeon are measured
- **THEN** its stop shows no time for the run
