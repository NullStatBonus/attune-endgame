## MODIFIED Requirements

### Requirement: Ready to enter
The tracker, the Route tab, the goal table and the checklist SHALL say that a dungeon is ready to enter when no quest for the run is left to collect and no item to get before it, and otherwise how many are left. Quests that are only offered inside or after the run SHALL NOT hold this up. A goal SHALL be as ready as the checklist of its next run, which also counts the quests of other goals and those that come too late.

#### Scenario: Everything collected
- **WHEN** every quest for the run that can be taken before it is in the log
- **THEN** the dungeon stop says "Ready to enter"

#### Scenario: A quest of another goal is missing
- **WHEN** all quests of a goal are collected and its next run still needs a quest of another goal
- **THEN** the goal says that a quest is left to collect, like the checklist
