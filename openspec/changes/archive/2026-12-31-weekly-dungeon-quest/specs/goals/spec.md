## ADDED Requirements

### Requirement: The weekly dungeon quest can be a goal
On WoW Forever the player SHALL be able to turn on the weekly dungeon quest. It SHALL be off by default, and choosing a persona SHALL NOT change it. Until this week's quest is known, the route SHALL lead to its giver, before any dungeon that is entered with every quest. Once taken, its bosses SHALL join the dungeon runs of the route. Handed in, it SHALL leave the route until the weekly reset.

#### Scenario: Not taken yet
- **WHEN** the goal is on and no weekly quest is in the log or done this week
- **THEN** the route has one step for it: accept it from Pix Xizzix

#### Scenario: Taken
- **WHEN** the quest is in the log and a dungeon it asks for is on the route anyway
- **THEN** that run serves both, and the hand-in follows the last of its bosses

#### Scenario: After the reset
- **WHEN** the quest was done and the week is over
- **THEN** the step to accept it is back

#### Scenario: Classic Era
- **WHEN** the client has no such quest
- **THEN** Goals does not show it
