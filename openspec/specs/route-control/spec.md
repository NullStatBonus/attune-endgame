# route-control Specification

## Purpose
Let the player overrule the planned route and fit it to the time they have.

## Requirements

### Requirement: Snooze
The player SHALL be able to snooze a stop for 1, 4, 8 or 24 hours. The Route tab SHALL offer to undo the last snooze at the top, list the other snoozed stops, and offer to bring each one back. A stop SHALL NOT be set aside for good.

#### Scenario: Snooze ends
- **WHEN** the chosen time has passed
- **THEN** the stop returns without any action

#### Scenario: Bring back
- **WHEN** the player brings a snoozed stop back
- **THEN** only that stop returns

### Requirement: One goal first
The player SHALL be able to choose one goal to put before all others from a table. For each unfinished goal the table SHALL show the quests handed in, the quests in the log, the time and stops left on the route, and what is next or what it waits on. It SHALL sort by each column and filter by kind. The chosen goal SHALL show above the stops and on the tracker with one bar for quests handed in and in the log, and a way to clear it.

#### Scenario: Nothing to do yet
- **WHEN** a goal has no stop on the route
- **THEN** it comes last, cannot be chosen, and says why

#### Scenario: Goal first
- **WHEN** a goal is set first
- **THEN** its open steps come before the steps of other goals

### Requirement: Time limit
The player SHALL be able to set how much travel time they have. The limit, the totals and the time left for a goal SHALL count travel only and SHALL say so. A new limit SHALL show at once, also in combat, with the number of stops that fit. Stops that do not fit SHALL be marked, not removed. The limit SHALL last until the next login or reload.

#### Scenario: One hour
- **WHEN** the limit is one hour
- **THEN** the stops after one hour of travel are under "Beyond your travel limit"

### Requirement: One header on every screen
Route, Dungeon checklist, Goals, Completed and the goal table SHALL have the same header card, of nearly the same height. Its title SHALL switch the goal or the dungeon where there is one to switch. Settings SHALL open from a gear next to the close button on every screen. Snooze SHALL show only on the Route tab.

#### Scenario: Another tab
- **WHEN** the player switches from Route to Goals
- **THEN** the header card stays at the same place

### Requirement: Filters in one menu
Filters SHALL be in one menu that stays open while the player chooses. While a filter is on that the chosen persona did not set, a line SHALL say what is hidden and offer to show all. While all filters are as the persona set them, there SHALL be no such line and no count on the filter button.

#### Scenario: Filter on
- **WHEN** dungeon quests are hidden by the player
- **THEN** the filter button counts one filter, and the line under the header says that dungeon quests are hidden

#### Scenario: Persona
- **WHEN** the player chose Raider and changed nothing since
- **THEN** the filter button says Raider, and there is no line about hidden steps

### Requirement: Menus close with the mouse
A second click on the button of an open menu SHALL close it, and so SHALL a click outside the menu. A click on a filter SHALL keep the filter menu open.

#### Scenario: Close the filters
- **WHEN** the filter menu is open and the player clicks Filters again
- **THEN** the menu closes and stays closed

### Requirement: Choose the order
The title above the route SHALL name the persona, or the goal put first. A click SHALL offer the personas, Custom and the table of goals. Settings SHALL offer the same personas. Choosing a persona SHALL take back a goal put first. Custom and a command SHALL offer five orders: Fastest route, Complete dungeons, Attunements first, Complete dungeons then attunements, and Attunements then complete dungeons. Without a persona, Fastest route SHALL be the default and the title SHALL name the order.

#### Scenario: Switch
- **WHEN** the player chooses Raider
- **THEN** the route is planned afresh with attunements and keys first
