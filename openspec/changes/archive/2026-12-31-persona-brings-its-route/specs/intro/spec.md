## MODIFIED Requirements

### Requirement: Choose a persona
The intro SHALL offer five personas and a custom route: Completionist, Raider, Dungeon Runner, Trailblazer, Set Collector and Custom. Each SHALL have a picture, a description, and a list of what it puts on the route and what it leaves out. A persona SHALL only set filters, goals and an order that the player can also change by hand.

#### Scenario: Not now
- **WHEN** the player closes the intro before the last step
- **THEN** no setting changes

## ADDED Requirements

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

## REMOVED Requirements

### Requirement: Choose what comes first
**Reason**: The persona decides it, and Custom asks.
**Migration**: None. Saved settings stay.
