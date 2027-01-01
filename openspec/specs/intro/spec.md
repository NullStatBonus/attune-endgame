# intro Specification

## Purpose
Let a new player say what they want at level 60, and set up and explain the addon from that.

## Requirements

### Requirement: Choose a persona
The intro SHALL offer five personas and a custom route: Completionist, Raider, Dungeon Runner, Trailblazer, Set Collector and Custom. Each SHALL have a picture, a description, and a list of what it puts on the route and what it leaves out. A persona SHALL only set filters, goals and an order that the player can also change by hand.

#### Scenario: Not now
- **WHEN** the player closes the intro before the last step
- **THEN** no setting changes

### Requirement: The persona brings its route
Each persona SHALL bring what comes first as a numbered list, and the player SHALL not be asked for a route.

| Persona | First | Second | Third |
|---|---|---|---|
| Completionist | the fewest runs | attunements and keys | the least time |
| Raider | attunements and keys | the least time | |
| Dungeon Runner | the fewest runs | keys | the least time |
| Trailblazer | attunements and keys | the least time | |
| Set Collector | the set chain | the fewest runs | the least time |

#### Scenario: Raider
- **WHEN** the player finishes the intro as Raider
- **THEN** the route holds everything, and attunements and keys come first

### Requirement: A custom route
Only Custom SHALL have a step of its own. There the player SHALL choose what is on the route, and what comes first or one unfinished goal to put first. The step SHALL start from the route of now. It SHALL not go on while nothing is on the route. Later changes by hand SHALL not count as changes to a custom route.

#### Scenario: One goal
- **WHEN** the player chooses Onyxia's Lair
- **THEN** its open steps come before those of other goals

#### Scenario: Nothing chosen
- **WHEN** attunements, dungeon quests and the dungeon set are all off
- **THEN** Next stays off and says why

### Requirement: Say what is ready
The last step SHALL say what comes first, whether Attune can be read, and whether a flight map was opened on both continents.

#### Scenario: No flight map yet
- **WHEN** a player at level 60 has opened no flight map
- **THEN** the step asks to open one on each continent, and says that all flight points count as known until then

### Requirement: A tour of the real windows
The player SHALL be able to start a tour that points at the tracker, the route, the Dungeon checklist, the Shopping list and the filters. It SHALL leave out the tracker while that is hidden. It SHALL end when the route window closes.

#### Scenario: Skip
- **WHEN** the player skips the tour
- **THEN** the route window stays open

### Requirement: The choice is remembered
The persona SHALL be saved in the profile. Filters, goals and an order that the player changes later SHALL win, and the filter menu SHALL then say so and offer a way back.

#### Scenario: Own change
- **WHEN** a Raider hides dungeon quests and reloads
- **THEN** dungeon quests stay hidden, and the menu says that the persona was changed by the player

### Requirement: It opens by itself only once
The intro SHALL open by itself for a player without saved settings, outside combat, until it was closed once. An update SHALL NOT open it or change a filter, a goal or the order. The Home page of the settings, the filter menu and a command SHALL open it at any time.

#### Scenario: Update
- **WHEN** a player with saved settings installs this version
- **THEN** the intro stays closed and the filters stay as they were
