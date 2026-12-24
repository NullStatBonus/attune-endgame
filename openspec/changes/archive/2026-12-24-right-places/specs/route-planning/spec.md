## MODIFIED Requirements

### Requirement: The current stop does not flicker
After a change that the player did not choose, the order the player saw SHALL stay unless another route is clearly better. After a player choice, the route SHALL be planned afresh.

#### Scenario: Small move
- **WHEN** another order saves only a little time
- **THEN** the current stop stays

#### Scenario: Restore a stop
- **WHEN** the player brings a stop back
- **THEN** the best order is used, whatever stop was current

#### Scenario: Almost there
- **WHEN** the current stop is less than a minute away, its quests fit the log, and a more important stop is further away
- **THEN** the current stop stays first
