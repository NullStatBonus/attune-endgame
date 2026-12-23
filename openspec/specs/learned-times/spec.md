# learned-times Specification

## Purpose
Plan with the times the player really needs instead of fixed averages.

## Requirements

### Requirement: Dungeon runs are timed
The addon SHALL time a run from entering a dungeon or raid until the player leaves it. Running back after a death SHALL count. Time away from the keyboard or logged out SHALL NOT count. A run SHALL end after 2 minutes outside alive, 10 minutes outside in all, or 30 minutes logged out.

#### Scenario: Death in the dungeon
- **WHEN** the player dies, runs back and enters again within 10 minutes
- **THEN** it is still the same run, with the way back included

#### Scenario: A break
- **WHEN** the player is marked as away for 20 minutes during a run
- **THEN** those 20 minutes are not part of its time

### Requirement: Only whole runs count
A run SHALL count when it took between 10 minutes and 5 hours, and at least half of the dungeon steps the route had there are done, or three bosses died. Where two dungeons share a map, only the steps SHALL decide, and a run that fits both SHALL NOT count.

#### Scenario: Left early
- **WHEN** the player leaves with one of four dungeon steps done and fewer than three bosses killed
- **THEN** the time is not kept

#### Scenario: Blackrock Spire
- **WHEN** only steps of Upper Blackrock Spire were done
- **THEN** the time counts for Upper Blackrock Spire alone

### Requirement: Trips are compared with their estimate
The addon SHALL compare the rides, flights, boats and zeppelins of the current trip with their estimates. On the ground only time on the move SHALL count. Trips estimated under 45 seconds, and those under half or over three times their estimate, SHALL NOT count. What is learned about one way to travel SHALL NOT change the others.

#### Scenario: Slower roads
- **WHEN** rides keep taking a fifth longer than estimated
- **THEN** later rides are estimated a fifth longer, and flights are not

### Requirement: Measured times replace estimates carefully
The addon SHALL use the middle of the last nine times. The built-in estimate SHALL count as one of them until there are three. The times SHALL be used for the route and the time limit, and kept for the account.

#### Scenario: One long run
- **WHEN** three runs took about an hour and the fourth took five
- **THEN** the dungeon is still planned for about an hour

### Requirement: The player sees what is measured
From three runs on, the tracker and the Dungeon checklist SHALL say that the time of a run is the player's own. A command SHALL list the learned times, and another SHALL forget them after a confirmation.

#### Scenario: Nothing yet
- **WHEN** the player asks for the times before any run
- **THEN** the addon says that it learns them from runs and trips
