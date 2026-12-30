## ADDED Requirements

### Requirement: A way can be recorded
"/aeg way" with a note SHALL save where the player stands, on this computer only. Without a note it SHALL show the saved points to copy, "undo" SHALL remove the last one, and "clear" SHALL remove all after a confirmation. Where the game gives no position, the note SHALL be saved without one.

#### Scenario: Inside a mountain
- **WHEN** the player types "/aeg way the bridge" where the game gives no position
- **THEN** the point is saved without a position, and chat says so
