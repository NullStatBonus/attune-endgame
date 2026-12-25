## MODIFIED Requirements

### Requirement: Quests the route does not need are named
While the quest log has fewer than 2 free places or is too full for the route, the Route tab SHALL offer the list of quests in the log that no goal on the route needs, those ready to hand in first. A quest of a goal that is turned off SHALL say so. The addon SHALL NOT drop a quest.

#### Scenario: Other quests in the log
- **WHEN** the log holds 39 of 40 quests and three of them are not on the route
- **THEN** a button shows those three by name
