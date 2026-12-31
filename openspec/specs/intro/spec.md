# intro Specification

## Purpose
Let a new player say what they want at level 60, and set up and explain the addon from that.

## Requirements

### Requirement: Choose a persona
The intro SHALL offer five personas: Completionist, Raider, Dungeon Runner, Trailblazer and Set Collector. Each SHALL have a picture, a description, and a list of what it puts on the route and what it leaves out. A persona SHALL only set filters and goals that the player can also change by hand.

#### Scenario: Raider
- **WHEN** the player finishes the intro as Raider
- **THEN** the route holds attunements and keys, with the dungeon steps they need

#### Scenario: Not now
- **WHEN** the player closes the intro before the last step
- **THEN** no setting changes

### Requirement: Choose what comes first
The second step SHALL offer Fastest route, Complete dungeons, Attunements first, or one unfinished goal of the chosen persona to put first.

#### Scenario: One goal
- **WHEN** the player chooses Onyxia's Lair
- **THEN** its open steps come before those of other goals

### Requirement: Say what is ready
The last step SHALL say what was set up, whether Attune can be read, and whether a flight map was opened on both continents.

#### Scenario: No flight map yet
- **WHEN** a player at level 60 has opened no flight map
- **THEN** the step asks to open one on each continent, and says that all flight points count as known until then

### Requirement: A tour of the real windows
The player SHALL be able to start a tour that points at the tracker, the route, the Dungeon checklist, the Shopping list and the filters. It SHALL leave out the tracker while that is hidden. It SHALL end when the route window closes.

#### Scenario: Skip
- **WHEN** the player skips the tour
- **THEN** the route window stays open

### Requirement: The choice is remembered
The persona SHALL be saved in the profile. Filters and goals that the player changes later SHALL win, and the filter menu SHALL then say so and offer a way back.

#### Scenario: Own change
- **WHEN** a Raider shows dungeon quests again and reloads
- **THEN** dungeon quests stay on, and the menu says that the persona was changed by the player

### Requirement: It opens by itself only once
The intro SHALL open by itself for a player without saved settings, outside combat, until it was closed once. An update SHALL NOT open it or change a filter. The Home page of the settings, the filter menu and a command SHALL open it at any time.

#### Scenario: Update
- **WHEN** a player with saved settings installs this version
- **THEN** the intro stays closed and the filters stay as they were
