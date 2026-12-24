## ADDED Requirements

### Requirement: Rest below level 50
Below level 50 the addon SHALL NOT plan, draw, or run timers. It SHALL say so in one chat line at login, and again when its command is used. It SHALL start by itself at level 50.

#### Scenario: Low character
- **WHEN** a character of level 12 logs in
- **THEN** there is one chat line, and no tracker and no minimap button

#### Scenario: Level 50
- **WHEN** the character reaches level 50
- **THEN** the addon starts without a reload
