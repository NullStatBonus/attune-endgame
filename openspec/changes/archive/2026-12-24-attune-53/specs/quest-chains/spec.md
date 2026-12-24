## MODIFIED Requirements

### Requirement: A finished chain asks for nothing more
When the end of a chain is reached, or one way of an either-or is done or its quest is taken, the other branches SHALL NOT add steps. Owning an item that can be collected at any time SHALL NOT mark earlier steps as done.

#### Scenario: Alternative branches
- **WHEN** one of several ways to finish a chain is done
- **THEN** the other ways leave the route

#### Scenario: Raid that is not open
- **WHEN** Blackwing Lair is not open and another chain has Blackhand's Command
- **THEN** the quest and everything that only leads to it are left out
