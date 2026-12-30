## MODIFIED Requirements

### Requirement: The tracker goes on by itself
When the game reports what a step asks for, the tracker SHALL go to the next step without a click, and its waypoint SHALL lead to where that step is done. Being in a zone SHALL never complete a step of a quest.

#### Scenario: A quest is accepted
- **WHEN** the player accepts the quest of the current step
- **THEN** the next action is shown within a few seconds
