## ADDED Requirements

### Requirement: The route can be paused
The tracker SHALL have a pause button in its title bar. While paused, the addon SHALL recommend no stop: the tracker SHALL say that the route is paused, and there SHALL be no waypoint to the route and no notice. Quests and loot SHALL still be ticked off. The pause SHALL stay after a reload, until the player presses "Play". The route SHALL then be planned from where the player is.

#### Scenario: A detour
- **WHEN** the player pauses, goes somewhere else and presses Play
- **THEN** the waypoint is gone until then, and the route goes on from the new place

#### Scenario: Reload
- **WHEN** the player reloads while paused
- **THEN** the route is still paused
