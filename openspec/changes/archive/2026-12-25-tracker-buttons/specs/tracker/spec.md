## MODIFIED Requirements

### Requirement: The tracker opens the full route
The tracker SHALL have a "Route" button that opens the Route tab.

#### Scenario: Open the route
- **WHEN** the player clicks "Route"
- **THEN** the route window opens on the Route tab

## ADDED Requirements

### Requirement: The tracker can be closed
The tracker SHALL have LibThatThat's standard close button. Closing SHALL turn the setting "Show the tracker" off, so it stays closed after a reload. The route and the waypoint SHALL go on. While the tracker is off, the Route tab SHALL offer "Show tracker".

#### Scenario: Closed and brought back
- **WHEN** the player closes the tracker, reloads, and clicks "Show tracker" on the Route tab
- **THEN** the tracker is hidden until that click, and then shown
