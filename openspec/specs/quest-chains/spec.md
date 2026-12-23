# quest-chains Specification

## Purpose
Read the attunement chains and the character's progress from the installed Attune addon.

## Requirements

### Requirement: Attune is required and is the source of chains
The addon SHALL declare Attune as a dependency and SHALL read chains, quest givers and completion marks from it while the game runs. The repository and the package SHALL NOT contain Attune code or data. A chain that Attune gives to the other faction SHALL NOT be followed.

#### Scenario: Loaded together
- **WHEN** Attune and Attune Endgame are enabled
- **THEN** the route is built from the chains Attune has loaded

### Requirement: Progress comes from the game first
A quest step SHALL count as done when the game says the quest is complete, a pick-up step also when the quest is in the log, an item step when enough are carried, and a level or reputation step when it is reached. A completion mark in Attune SHALL also count.

#### Scenario: Quest handed in
- **WHEN** the player hands in a quest
- **THEN** every step for that quest is done and the route is planned again

#### Scenario: Finished before install
- **WHEN** the character finished steps before installing the addon
- **THEN** those steps are shown as completed

### Requirement: A finished chain asks for nothing more
When the end of a chain is reached, or one way of an either-or is done, the other branches SHALL NOT add steps. Owning an item that can be collected at any time SHALL NOT mark earlier steps as done.

#### Scenario: Alternative branches
- **WHEN** one of several ways to finish a chain is done
- **THEN** the other ways leave the route

### Requirement: Unreadable data is explained
When Attune's data is missing or has a changed shape, the addon SHALL say so with the next action, SHALL show no route, and SHALL NOT raise an error or lose progress.

#### Scenario: Changed data
- **WHEN** an Attune update changes its tables
- **THEN** the tracker asks the player to update both addons
