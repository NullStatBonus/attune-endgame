## ADDED Requirements

### Requirement: Every quest and step has words
Every quest in the data SHALL have a text that tells how it is done, and every piece of work SHALL say what to do and where. The words SHALL be our own and SHALL NOT come from Attune. A quest SHALL NOT wait for a quest of the other faction.

#### Scenario: A quest without a text
- **WHEN** a quest is added to the data and the guide has no text for it
- **THEN** the guard blocks and names the quest

### Requirement: The poison of Mother Smolderweb
The step at Mother Smolderweb SHALL be done when the player who has Mother's Milk carries the poison or has finished the quest, not when she dies.

#### Scenario: Killed without the poison
- **WHEN** Mother Smolderweb is dead and the player is not poisoned
- **THEN** the step stays open
