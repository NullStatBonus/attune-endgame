## ADDED Requirements

### Requirement: The current step says where and for what
Inside a dungeon and at a place of work, the tracker SHALL say below the current step where it is done and for which quest. When the item to use is in neither the bags nor the bank, the step SHALL say so.

#### Scenario: The item is missing
- **WHEN** the current step needs an item that the player does not have
- **THEN** the step names the item and says that it is not in the bags or the bank

### Requirement: One line is one action
Every line of a step SHALL be one action, and SHALL name the person or enemy it is about. An action SHALL be ticked by a defeated boss, an item in the bags, a quest in the log or a line of the quest log that proves it. For any other action the tracker SHALL offer "Done", and the Route tab SHALL offer "Done" and "Not done". Kills and ticks inside a dungeon SHALL be forgotten when the run ends.

#### Scenario: A kill, then a use
- **WHEN** a step needs Bael'Gar killed and an item used on his body
- **THEN** the kill is the current step first, and using the item follows once he is dead or the player clicks "Done"
