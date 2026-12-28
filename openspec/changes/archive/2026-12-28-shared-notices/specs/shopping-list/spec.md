## ADDED Requirements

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
