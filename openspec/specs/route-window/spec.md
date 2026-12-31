# route-window Specification

## Purpose
Show the whole route, the goals and the completed steps in one window.

## Requirements

### Requirement: Stops and steps are numbered
The Route tab SHALL list numbered stops with place, coordinates when they are exact, the dungeons and raids they are for, and travel time. When a stop serves several goals, each of its steps SHALL name its own. A stop SHALL open to show its numbered steps, such as 1.1 and 1.2. A step that takes or hands in a quest SHALL name its own person, zone and, when exact, coordinates.

#### Scenario: Open a stop
- **WHEN** the player opens stop 2
- **THEN** steps 2.1 onward are listed under it

### Requirement: Completed steps are listed
The Completed tab SHALL list every finished step grouped by goal, with a count, and SHALL offer a search.

#### Scenario: Partly done
- **WHEN** 6 of 14 steps of a goal are finished
- **THEN** the heading shows the count and the 6 steps are listed

### Requirement: The window can open at login
A setting SHALL open the route window when the player enters the game. It SHALL be off by default.

#### Scenario: Turned on
- **WHEN** the setting is on and the player logs in
- **THEN** the Route tab opens by itself

#### Scenario: Default
- **WHEN** the player never changed the setting
- **THEN** no window opens at login

### Requirement: The Route tab names the best next dungeon
The Route tab SHALL name the next dungeon and say why, in visits and travel compared with the usual route, and never as a time. A button SHALL list up to three others with what they cost, the dungeons whose quests do not fit the quest log yet, and the visits left for each dungeon with what has to come before each return. Inside a dungeon it SHALL say that the next one is chosen on leaving.

#### Scenario: Another dungeon
- **WHEN** the player picks **Go here next** for another dungeon
- **THEN** the route leads there, and a button goes back to the best one

### Requirement: The box names the hand-ins around the next dungeon
The box with the next dungeon SHALL name the places where quests that are ready are handed in before that dungeon, at most four by name, and SHALL count those that wait until later on the route. It SHALL show them while the next dungeons are still being compared. Quests that still need work SHALL NOT be counted.

#### Scenario: After a dungeon
- **WHEN** the player leaves a dungeon with quests ready to hand in, and the route takes some of them before the next dungeon
- **THEN** the box starts with where to hand in first, then names the dungeon, then says how many wait

### Requirement: Names and entries stand out in the lists
The lists of the window SHALL color the names of dungeons, raids and keys, each kind in its own color, except in gray text. Headings SHALL be gold, and entries below them SHALL be set in. In the Dungeon checklist and the Shopping list a heading SHALL say how many entries follow, and an entry SHALL have a picture of its item, its target or its kind of task.

#### Scenario: An item to collect
- **WHEN** the checklist asks for an item
- **THEN** the entry shows the picture of that item, and its heading counts it

#### Scenario: A key named in a text
- **WHEN** a row names the Scholomance Key
- **THEN** the whole name has the color of keys, not that of the dungeon

### Requirement: Categories fold
Headings of the Dungeon checklist and the Shopping list SHALL fold and open with a click on the heading or its arrow. All SHALL be open at first, except what is collected already. A folded heading SHALL still show its count, and how many things are missing for access. The choice SHALL stay for other tabs and dungeons until the next reload.

#### Scenario: Fold access
- **WHEN** the player folds Access while a key is missing
- **THEN** its entries are hidden, and the heading says that 1 is missing

### Requirement: Steps show details
A numbered step SHALL show below it where it is done and for which quest. Its tooltip SHALL be short lines: the action, where, what the player has or misses, the next action, the quest, whom to hand in to, and what completes the step. A click on a step SHALL open the details window.

#### Scenario: Open a dungeon stop
- **WHEN** the player opens the stop for Blackrock Depths
- **THEN** each step inside has a line with its place in the dungeon and its quest
