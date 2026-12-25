## RENAMED Requirements

- FROM: `### Requirement: The button opens the route`
- TO: `### Requirement: The button shows the tracker`

## MODIFIED Requirements

### Requirement: The button shows the tracker
The addon SHALL show a minimap button by default. A click SHALL show or hide the tracker, a right-click SHALL open settings, and hovering SHALL show the next stop.

#### Scenario: Click
- **WHEN** the player clicks the button
- **THEN** the tracker appears, or disappears when it was shown
