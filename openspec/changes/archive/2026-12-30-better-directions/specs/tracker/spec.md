## ADDED Requirements

### Requirement: Entering a dungeon is a step
At the door of a dungeon or raid the current step SHALL be to enter it. The steps inside SHALL become current only when the game says that the player is in it, or when the player clicks "Done". Inside, the way to the door SHALL be over, however the player got in.

#### Scenario: At the door
- **WHEN** the player arrives at the door of The Shapers Terrace
- **THEN** the current step is "Enter The Shapers Terrace", and the first step inside follows once they are in

## MODIFIED Requirements

### Requirement: The tracker goes on by itself
When the game reports what a step asks for, the tracker SHALL go to the next step without a click, and its waypoint SHALL lead to where that step is done. Being in a zone SHALL never complete a step of a quest.

#### Scenario: A quest is accepted
- **WHEN** the player accepts the quest of the current step
- **THEN** the next action is shown within a few seconds
