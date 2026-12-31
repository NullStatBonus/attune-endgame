## ADDED Requirements

### Requirement: The tracker can make room in dungeons
A setting SHALL choose what the tracker does in dungeons and raids: show, which is the default, minimize or hide. Minimized, it SHALL show only the dungeon and how many steps are done, and a click SHALL switch between that and the whole tracker. Hidden, the minimap button and "Show tracker" on the Route tab SHALL bring it back. Outside, the tracker SHALL be as before.

#### Scenario: Minimized in a dungeon
- **WHEN** the setting is minimize and the player enters a dungeon
- **THEN** only the small bar is shown, and the whole tracker is back when the player leaves

#### Scenario: Opened inside
- **WHEN** the player opens the tracker inside
- **THEN** it stays open until they leave, and is small or hidden again on the next visit

#### Scenario: Closed by the player
- **WHEN** the player closed the tracker and goes in and out of a dungeon
- **THEN** it stays closed
