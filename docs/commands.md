# Attune Endgame — Commands & Settings

`/aeg` and `/attuneendgame` are the same.

| Command | What it does |
|---|---|
| `/aeg` | Opens or closes the route window |
| `/aeg next` | Says the next stop in chat |
| `/aeg goals`, `/aeg done` | Opens Goals or Completed |
| `/aeg on brd`, `/aeg off brd` | Turns one goal on or off |
| `/aeg time 60` | Plans for 60 minutes; `0` removes the limit |
| `/aeg settings appearance` | Opens a settings page |
| `/aeg status`, `/aeg help` | Lists settings or commands in chat |
| `/aeg get <key>`, `/aeg set <key> <value>` | Reads or changes a setting |
| `/aeg demo` | Shows a sample route for 15 seconds |
| `/aeg debug on`, `/aeg debug off` | Records a problem |
| `/aeg log`, `/aeg log clear` | Opens the report, or clears the recording |
| `/aeg testsettings on` | For testers: default settings until `off` |

| Key | Values | Default |
|---|---|---|
| `goal.<key>` | on, off (keys: `/aeg status`) | on; optional chains off |
| `tracker` | on, off | on |
| `login-window` | on, off | off |
| `minimap-button` | on, off | on |
| `toast` | on, off | on |
| `party` | on, off | on |
| `waypoint` | on, off | on |
| `navigation` | auto, tomtom, waypointui, native | auto |
| `teleports`, `boats` | on, off | on |
| `tracker.scale` | 50 to 200 | 100 |
| `tracker.background-opacity` | 0 to 100 | 80 |
| `tracker.text-opacity` | 20 to 100 | 100 |
| `tracker.locked` | on, off | off |
