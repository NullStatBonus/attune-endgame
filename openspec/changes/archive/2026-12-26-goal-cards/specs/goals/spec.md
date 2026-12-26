## ADDED Requirements

### Requirement: Dungeons and raids are picture cards
Goals SHALL show each open dungeon and raid as a card with a picture, in a group for dungeons and a group for raids. Each group SHALL say how many are on. A card SHALL show the name, the level, the quests done with a bar, and one state: on, off, done, or next on the route. A click SHALL turn it on or off. Keys and optional chains SHALL be checkboxes.

#### Scenario: Click a card
- **WHEN** the player clicks the card of a dungeon that is on
- **THEN** the picture turns gray, the card says Off, and its steps leave the route

#### Scenario: Next dungeon
- **WHEN** Blackrock Depths is the first dungeon on the route
- **THEN** its card says Next on your route

## MODIFIED Requirements

### Requirement: Raids that are not open are shown but not routed
A raid that is not open yet SHALL be named in one line below the raid cards and SHALL NOT add steps to the route.

#### Scenario: Closed raid
- **WHEN** a raid is on but marked as not open
- **THEN** Goals says that it joins the route when it opens, and the route has none of its steps
