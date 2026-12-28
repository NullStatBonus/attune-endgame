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

### Requirement: Other addons can ask whether the route needs an item
The addon SHALL answer "keep-item" from a table made for each new route, without reading bags or quests at that moment. It SHALL ask to keep an item of an open step until its quest is handed in, and the key of a dungeon on the route. It SHALL say that an item is not needed only when no known step needs it any more, and otherwise give no answer.

#### Scenario: Collected and not handed in
- **WHEN** another addon asks about an item in the bags whose quest is not handed in
- **THEN** the answer is to keep it, "Needed for your route"

#### Scenario: Handed in
- **WHEN** the quest is handed in and no other step needs the item
- **THEN** the answer is that it is not needed

#### Scenario: Goal off
- **WHEN** only a goal that is turned off needs the item
- **THEN** there is no answer

#### Scenario: First route still loading
- **WHEN** another addon asks after the login, before the first route is planned
- **THEN** the answer is to keep the item, "Your route is still loading", until the route is there, planning fails or the wait is over

#### Scenario: No route possible
- **WHEN** the character is below the start level, or Attune is missing or cannot be read
- **THEN** there is no answer
