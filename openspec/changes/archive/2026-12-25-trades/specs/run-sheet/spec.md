## MODIFIED Requirements

### Requirement: Quests that are not offered are left out
A quest for a trade SHALL be planned only when the player has the skill and the specialization it needs, and none that closes it, or has the quest in the quest log or done. A change of skill or specialization SHALL plan the route again. Quests for a trade that Attune leaves out SHALL be added for those who are offered them.

#### Scenario: Not a Weaponsmith
- **WHEN** the player is a Blacksmith and not a Weaponsmith, and has never taken the quest
- **THEN** Snakestone of the Shadow Huntress is on no route and no checklist

#### Scenario: Another specialization
- **WHEN** a Weaponsmith has become a Master Swordsmith and has never taken the quest
- **THEN** Snakestone of the Shadow Huntress is on no route and no checklist

#### Scenario: Blacksmith
- **WHEN** the player has a Blacksmithing skill of 285
- **THEN** Lorax's Tale and The Demon Forge are planned for Upper Blackrock Spire

## ADDED Requirements

### Requirement: Quests for a trade carry a flag
A quest that only some crafters are offered SHALL show the trade after its name, at the same place on the tracker, the Route tab and the checklist. A player who is not offered the quest SHALL see neither the quest nor the flag.

#### Scenario: Flag
- **WHEN** a Blacksmith is sent to Lorax
- **THEN** the step says "Blacksmith" after the name of the quest
