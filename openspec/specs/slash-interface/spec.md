# slash-interface Specification

## Purpose
Let the player use every function and setting of the addon from chat.

## Requirements

### Requirement: Commands
"/aeg" SHALL open or close the route window, and "/attuneendgame" SHALL do the same. Every setting and goal SHALL be readable with "get" and changeable with "set", and "get" without a key SHALL list them all. An invalid key or value SHALL change nothing. The answer to an invalid value SHALL start with "Wrong value." and say what fits.

#### Scenario: Bad value
- **WHEN** the player types "/aeg set tracker.scale 999"
- **THEN** chat says "Wrong value.", names the allowed range, and the scale is unchanged

#### Scenario: Unknown setting
- **WHEN** the player types "/aeg get nosuch"
- **THEN** chat says "Unknown setting. Type /aeg get."

#### Scenario: Unknown command
- **WHEN** the player types an unknown word
- **THEN** chat points to "/aeg help"

### Requirement: A way can be recorded
"/aeg way" with a note SHALL save where the player stands, on this computer only. Without a note it SHALL show the saved points to copy, "undo" SHALL remove the last one, and "clear" SHALL remove all after a confirmation. Where the game gives no position, the note SHALL be saved without one.

#### Scenario: Inside a mountain
- **WHEN** the player types "/aeg way the bridge" where the game gives no position
- **THEN** the point is saved without a position, and chat says so

### Requirement: A safe demo
"/aeg demo" SHALL show sample stops for 15 seconds and SHALL NOT change a setting, a step or the waypoint.

#### Scenario: Demo ends
- **WHEN** 15 seconds pass
- **THEN** the real route is back

### Requirement: The same command list as the author's other addons
The CLI tab and "/aeg help" SHALL show the same rows: the addon's own commands, then the common commands in the shared order and words, then one row for each help topic. At most 14 rows SHALL come before the topics. "/aeg help goals" and "/aeg help route" SHALL list the other commands. A command that existed before SHALL keep working.

#### Scenario: A command that moved to a topic
- **WHEN** the player types "/aeg shop"
- **THEN** the shopping list opens, and "/aeg help route" lists the command

#### Scenario: Unknown page
- **WHEN** the player types "/aeg settings nosuch"
- **THEN** chat names the pages and no window opens
