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

### Requirement: Rides are compared with their estimate
The addon SHALL compare the rides of the current trip with their estimates. Only time on the move SHALL count. Rides estimated under 45 seconds, and those under half or over three times their estimate, SHALL NOT count. Flights, boats and zeppelins SHALL NOT be measured, because their times are known.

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
- **THEN** the addon says that it learns them from runs and rides

### Requirement: Quest work is compared with its estimate
The addon SHALL time the work of a quest from arriving at its place until the quest is ready to hand in, and SHALL keep one factor for all quests instead of a time for each. Only work that is the whole stop, is estimated at 4 minutes or more and was not begun before SHALL count. Time away from the keyboard or far from the place SHALL NOT count.

#### Scenario: Slower than estimated
- **WHEN** three quests each took a fifth longer than estimated
- **THEN** later quest work is planned a fifth longer

#### Scenario: Begun before
- **WHEN** some of the objectives are done before the player arrives
- **THEN** the work of that quest is not measured
