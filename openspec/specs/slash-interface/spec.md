# slash-interface Specification

## Purpose
Let the player use every function and setting of the addon from chat.

## Requirements

### Requirement: Commands
"/aeg" SHALL open or close the route window, and "/attuneendgame" SHALL do the same. Every setting and goal SHALL be readable with "get" and changeable with "set". An invalid key or value SHALL change nothing and SHALL say what is allowed.

#### Scenario: Bad value
- **WHEN** the player types "/aeg set tracker.scale 999"
- **THEN** chat names the allowed range and the scale is unchanged

#### Scenario: Unknown command
- **WHEN** the player types an unknown word
- **THEN** chat points to "/aeg help"

### Requirement: A safe demo
"/aeg demo" SHALL show sample stops for 15 seconds and SHALL NOT change a setting, a step or the waypoint.

#### Scenario: Demo ends
- **WHEN** 15 seconds pass
- **THEN** the real route is back
