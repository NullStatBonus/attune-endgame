## REMOVED Requirements

### Requirement: Missed quests are counted
**Reason**: A number without a name does not help.
**Migration**: See "Missed quests are named".

## ADDED Requirements

### Requirement: Missed quests are named
When the route takes a quest for the run only after it, or not at all, the sheet SHALL list it apart from the quests to collect first, with the stop where it starts. When nothing else is missing, the tracker SHALL name it when it is one quest, and otherwise count them.

#### Scenario: Quest starts later
- **WHEN** the run is stop 1 and one of its quests starts at stop 49
- **THEN** the tracker says "Too early for" with the name of the quest and "it starts at stop 49"

#### Scenario: Snoozed quest
- **WHEN** the player snoozed the stop with a needed quest
- **THEN** the tracker names the quest and says that it is not on the route

### Requirement: Quests that are not offered are left out
A quest that needs a trade SHALL be planned only when the player has that trade, or has the quest in the quest log.

#### Scenario: Not a Weaponsmith
- **WHEN** the player is not a Weaponsmith
- **THEN** Snakestone of the Shadow Huntress is on no route and no checklist
