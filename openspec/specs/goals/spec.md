# goals Specification

## Purpose
Choose which level 60 dungeons, raids, keys and optional chains the route works toward.

## Requirements

### Requirement: Every level 60 dungeon and raid is on by default
The addon SHALL list every dungeon and raid that supports level 60 for the character's game version, and SHALL have each one enabled until the player turns it off. Keys SHALL also be enabled by default. Optional chains SHALL be disabled until the player turns them on.

#### Scenario: Fresh profile
- **WHEN** a character opens Goals for the first time
- **THEN** every dungeon, raid and key is on and every optional chain is off

### Requirement: Each goal can be switched on its own
The player SHALL be able to turn each goal on or off in the Goals tab and with a command. The choice SHALL be saved in the profile and SHALL change the route at once.

#### Scenario: Turn one off
- **WHEN** the player turns Blackrock Depths off
- **THEN** its steps leave the route and stay out after a reload

#### Scenario: Shared step
- **WHEN** a turned-off goal shares a step with a goal that is on
- **THEN** the shared step stays on the route

### Requirement: Raids that are not open are shown but not routed
A raid that is not open yet SHALL be named in one line below the raid cards and SHALL NOT add steps to the route.

#### Scenario: Closed raid
- **WHEN** a raid is on but marked as not open
- **THEN** Goals says that it joins the route when it opens, and the route has none of its steps

### Requirement: Goals that wait are explained
Goals SHALL list each requirement that the route cannot walk to, such as a level or a reputation, with what the character has and what is needed.

#### Scenario: Reputation needed
- **WHEN** a chain needs more reputation than the character has
- **THEN** Goals shows how much is missing, and to which standing

### Requirement: Dungeons and raids are picture cards
Goals SHALL show each open dungeon and raid as a card with a picture, in a group for dungeons and a group for raids. Each group SHALL say how many are on. A card SHALL show the name, the level, the quests done with a bar, and one state: on, off, done, or next on the route. A click SHALL turn it on or off. Keys and optional chains SHALL be checkboxes.

#### Scenario: Click a card
- **WHEN** the player clicks the card of a dungeon that is on
- **THEN** the picture turns gray, the card says Off, and its steps leave the route

#### Scenario: Next dungeon
- **WHEN** Blackrock Depths is the first dungeon on the route
- **THEN** its card says Next on your route
