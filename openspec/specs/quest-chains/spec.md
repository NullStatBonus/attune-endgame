# quest-chains Specification

## Purpose
Read the attunement chains and the character's progress from the installed Attune addon.

## Requirements

### Requirement: Attune is required and is the source of chains
The addon SHALL declare Attune as a dependency and SHALL read chains, quest givers and completion marks from it while the game runs. The repository and the package SHALL NOT contain Attune code or data. A chain that Attune gives to the other faction SHALL NOT be followed.

#### Scenario: Loaded together
- **WHEN** Attune and Attune Endgame are enabled
- **THEN** the route is built from the chains Attune has loaded

### Requirement: A quest has three places
The addon SHALL know from its own data where a quest is accepted, done and handed in, and SHALL plan these as separate steps when the places differ. The data SHALL NOT come from Attune and SHALL credit its source. A place that is only known by zone, or not at all, SHALL be marked so. The place where the player hands in a quest SHALL replace the data.

#### Scenario: Hand-in in another city
- **WHEN** a quest is accepted in Azshara and handed in in Darnassus
- **THEN** the route has a stop in both places

### Requirement: Work is planned where it happens
The work of a quest SHALL be planned where the quest's own text says, not in the zone of its giver. A quest that only delivers something or listens to someone SHALL have no stop between accepting and handing in. An item, a creature or a person for which Attune names only a zone SHALL use the known spot, and a person who also gives a quest SHALL be one stop.

#### Scenario: Dungeon quest from a city
- **WHEN** a quest is accepted in Moonglade and its item is in Dire Maul
- **THEN** the route plans the item in Dire Maul

#### Scenario: Back to the same person
- **WHEN** a quest is accepted from and handed in to the same person, and its work is in a dungeon
- **THEN** the route plans accepting it, the work and handing it in as three steps, and the hand-in waits for the work

#### Scenario: Letter
- **WHEN** a quest only carries a letter from one person to another
- **THEN** no stop lies between the two

### Requirement: Requirements are checked
A quest for the other faction SHALL NOT be planned. A quest that needs a level or a reputation SHALL wait, and the addon SHALL say what is needed and what the character has.

#### Scenario: Reputation
- **WHEN** a quest needs to be Honored with a faction and the character is not
- **THEN** the quest is listed under Waiting on with both numbers

### Requirement: Progress comes from the game first
A quest step SHALL count as done when the game says the quest is complete, a pick-up step also when the quest is in the log, an item step when enough are carried, and a level or reputation step when it is reached. A completion mark in Attune SHALL also count.

#### Scenario: Quest handed in
- **WHEN** the player hands in a quest
- **THEN** every step for that quest is done and the route is planned again

#### Scenario: Finished before install
- **WHEN** the character finished steps before installing the addon
- **THEN** those steps are shown as completed

### Requirement: A finished chain asks for nothing more
When the end of a chain is reached, or one way of an either-or is done or its quest is taken, the other branches SHALL NOT add steps. Owning an item that can be collected at any time SHALL NOT mark earlier steps as done.

#### Scenario: Alternative branches
- **WHEN** one of several ways to finish a chain is done
- **THEN** the other ways leave the route

#### Scenario: Raid that is not open
- **WHEN** Blackwing Lair is not open and another chain has Blackhand's Command
- **THEN** the quest and everything that only leads to it are left out

### Requirement: Unreadable data is explained
When Attune's data is missing or has a changed shape, the addon SHALL say so with the next action, SHALL show no route, and SHALL NOT raise an error or lose progress.

#### Scenario: Changed data
- **WHEN** an Attune update changes its tables
- **THEN** the tracker asks the player to update both addons

### Requirement: A state proves no quest
A level, reputation or gold step SHALL count as done when the character meets it, and SHALL NOT count the quests before it as done.

#### Scenario: Level step in the middle
- **WHEN** a level 60 character has not done the quests before a level step
- **THEN** those quests are on the route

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
