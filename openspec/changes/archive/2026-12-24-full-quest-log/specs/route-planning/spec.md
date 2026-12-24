## MODIFIED Requirements

### Requirement: The quest log limit is respected
The planner SHALL count the quests in the log along the route, SHALL avoid going over the limit the game reports, and SHALL warn when the stops of the session still need more. The warning SHALL say how many quests to drop or hand in, and SHALL name the stop when it is a later one.

#### Scenario: Full log
- **WHEN** the log holds 40 of 40 quests, stop 1 gives another and nothing can be handed in
- **THEN** the tracker and the Route tab say how many quests to drop or hand in

## ADDED Requirements

### Requirement: A full quest log is cleared first
With Shortest route, when the next quest does not fit the quest log, the route SHALL lead to the carried quests that can be handed in for the least travel, with the work they still need. It SHALL do so until 2 places are free. The tracker and the Route tab SHALL say so.

#### Scenario: Making room
- **WHEN** the log is full, the next quest does not fit and a carried quest can be handed in
- **THEN** that hand-in comes first, and the tracker shows how full the log is

#### Scenario: Room again
- **WHEN** 2 places are free
- **THEN** the prepared order goes on and the notice is gone

### Requirement: Quests the route does not need are named
While the quest log is full or too full for the route, the Route tab SHALL offer the list of quests in the log that no goal on the route needs, those ready to hand in first. A quest of a goal that is turned off SHALL say so. The addon SHALL NOT drop a quest.

#### Scenario: Other quests in the log
- **WHEN** the log is full and three of its quests are not on the route
- **THEN** a button shows those three by name
