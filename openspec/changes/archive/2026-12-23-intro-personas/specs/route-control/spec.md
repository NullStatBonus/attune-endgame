## MODIFIED Requirements

### Requirement: One header on every screen
Route, Dungeon checklist, Goals, Completed and the goal table SHALL have the same header card, of nearly the same height. Its title SHALL switch the goal or the dungeon where there is one to switch. Settings SHALL open from a gear next to the close button on every screen. Snooze SHALL show only on the Route tab.

#### Scenario: Another tab
- **WHEN** the player switches from Route to Goals
- **THEN** the header card stays at the same place

## ADDED Requirements

### Requirement: Filters in one menu
Filters SHALL be in one menu that stays open while the player chooses. While a filter is on that the chosen persona did not set, a line SHALL say what is hidden and offer to show all. While all filters are as the persona set them, the filter button SHALL name the persona instead, where there is room.

#### Scenario: Filter on
- **WHEN** dungeon quests are hidden by the player
- **THEN** the filter button counts one filter, and the line under the header says that dungeon quests are hidden

#### Scenario: Persona
- **WHEN** the player chose Raider and changed nothing since
- **THEN** the filter button says Raider, and there is no line about hidden steps
