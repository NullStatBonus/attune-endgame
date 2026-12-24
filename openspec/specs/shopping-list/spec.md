# shopping-list Specification

## Purpose
Let the player get everything the route needs before leaving town.

## Requirements

### Requirement: One list for all goals
The Shopping list tab SHALL list every item to buy or craft and all the gold that open quests of the enabled goals need, in the groups: in the bank, to buy, gold, and ready in the bags. An item that several goals need for the same quest SHALL count once. Items for finished quests SHALL NOT be listed.

#### Scenario: In the bank
- **WHEN** the player needs 2 bars and has 1 in the bags and 1 in the bank
- **THEN** the bars are listed under the bank, and not as something to buy

#### Scenario: Shared quest
- **WHEN** two goals need the same quest that asks for 2 bars
- **THEN** the list asks for 2 bars

### Requirement: Each need says what for and when
Each entry SHALL name the goal and the quest, and the first stop that needs it, or say that it is not on the route yet. The header SHALL say how many things are missing and before which stop, or that the player has everything.

#### Scenario: Gold holds up the route
- **WHEN** the only thing left waits for gold the player does not have
- **THEN** the list still shows the gold needed and the gold the player has

### Requirement: The tracker says what to do at the auction house
At the auction house stop the tracker SHALL say how many of each item to buy or to take from the bank.

#### Scenario: One bar short
- **WHEN** a quest needs 2 bars and the player has 1
- **THEN** the tracker says to buy 1
