# gear-list Specification

## Purpose
The best gear a player can get before raids: which pieces are missing, where they come from, and how they fit the route.

## Requirements

### Requirement: A list of the best gear before raids
For a class that has one, on WoW Forever, the route window SHALL have a Gear tab with one piece for each slot, for the chosen build and for what is easier to get or best. It SHALL group the pieces by where they come from, with what can drop on the route first, and SHALL count a piece that is worn, in the bags or in the bank as done.

#### Scenario: A piece in the bank
- **WHEN** a piece of the list lies in the bank
- **THEN** it is listed under "You have these"

#### Scenario: No list
- **WHEN** the class has no list, or the client is Classic Era
- **THEN** there is no Gear tab

### Requirement: Gear adds no run by itself
The addon SHALL NOT add a dungeon run for gear unless the player asks for it. An added run SHALL leave the route when a run of that dungeon is over, when the piece is there, or when the player removes it. A piece that did not drop SHALL NOT hold up the route.

#### Scenario: It did not drop
- **WHEN** the player asked for a run of Scholomance and the run is over without the piece
- **THEN** Scholomance leaves the route, and the piece can be asked for again

### Requirement: Dungeons name the gear that can drop
The route and the Dungeon checklist SHALL say which missing pieces of the chosen list can drop in a dungeon. Inside it, the tracker SHALL name those of the next boss, or else those of the whole dungeon.

#### Scenario: The next boss has one
- **WHEN** the current step is to defeat a boss that can drop a missing piece
- **THEN** the tracker says "Can drop:" and the piece
