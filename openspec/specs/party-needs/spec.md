# party-needs Specification

## Purpose
Show how many group members need the same dungeon.

## Requirements

### Requirement: Only dungeon needs are shared
When enabled and in a group, the addon SHALL send only the keys of the dungeons and raids the character still needs, to the party or raid. It SHALL send no name, progress detail or location. It SHALL send at most once every 10 seconds.

#### Scenario: Turned off
- **WHEN** party sharing is off
- **THEN** nothing is sent and received messages are ignored

### Requirement: The count follows the group
When a member leaves, the addon SHALL forget the received needs and collect them again. It SHALL NOT count the player's own messages.

#### Scenario: Member leaves
- **WHEN** a member who needed the dungeon leaves the group
- **THEN** the count no longer includes that member

### Requirement: Received messages are not trusted
A message that does not have the expected form SHALL be ignored.

#### Scenario: Bad message
- **WHEN** a message holds other text
- **THEN** nothing changes and no error is raised

### Requirement: The count is honest
The run sheet SHALL show how many members need the dungeon and how many did not share their needs.

#### Scenario: One without the addon
- **WHEN** one of four members does not share
- **THEN** the sheet says that one member does not share
