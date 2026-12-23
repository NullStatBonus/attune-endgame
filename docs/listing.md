# Store listing

Copy-ready text and field values for addon distribution sites. Confirm category names and field limits on each site form and pick the closest match if a name differs.

## Fields

| Field | Value |
|---|---|
| Project name | Attune Endgame |
| Slug / URL name | attune-endgame (use whatever is free) |
| Summary (one line, keep under 250 characters) | Plans a travel-aware route through your level 60 attunements, dungeons, raids, and keys from where you stand. Requires Attune. |
| Main category | Quests |
| Additional categories | Map & Minimap, Boss Encounters |
| Game versions | WoW Forever (1.60.x; `AttuneEndgame_Camelot.toc`, `## Interface: 16001`). Classic Era is on the backlog. |
| License | MIT |
| Source code URL | `https://github.com/NullStatBonus/attune-endgame` |
| Issues URL | `https://github.com/NullStatBonus/attune-endgame/issues` |
| Relations | Required dependency: Attune (by CixiDelmont). Optional dependencies: TomTom, WaypointUI. |
| Tags | attunement, dungeon, raid, quest, route, tracker, waypoint, forever |
| Release type | Beta (use Release when ready) |
| Changelog | Taken from `CHANGELOG.md` by the packager. |
| Donations | none |

## Description

Attune Endgame plans a route through your level 60 attunements, dungeons, raids, and keys from where you stand.

**Requires Attune (by CixiDelmont)**, installed separately. Currently released for **WoW Forever**; Classic Era support is on the backlog.

### Features

- **One route for all enabled goals.** Groups steps that share a location into one numbered stop, respects prerequisites, and updates as you move or complete steps.
- **Travel-aware planning.** Estimates travel using your mount speed, discovered flight points, boats, zeppelins, the Deeprun Tram, and teleports (hearthstone, class teleports, and owned teleport items) with their real cooldowns.
- **On-screen tracker and full route window.** The tracker shows the current stop, coordinates when exact, which goals the stop serves, the first step, and what comes next. Click the map icon or type `/aeg` to open the full route, dungeon checklists, goals, and completed steps.
- **Dungeon checklists.** Lists quests to collect first, items to bring, and tasks inside each dungeon on your route, and warns when needed quests would be missed.
- **Flexible controls.** Toggle individual dungeons, raids, keys, and optional chains. Snooze stops, put one goal first, or set a session time limit.
- **Waypoints.** Works with TomTom, WaypointUI, or the game's own map waypoint, and restores your own map pin when done.
- **Party needs.** Optionally shares only which dungeons and raids you still need with your group and displays the group count on the dungeon checklist.
- **Configurable UI.** Movable, scalable, dimmable tracker, optional toast notifications, minimap button (can be hidden), optional open-at-login setting, and profiles.

### Getting started

1. Install **Attune** (by CixiDelmont) and **Attune Endgame** for WoW Forever.
2. Open a flight master's map once on each continent, so the route uses the flight points you really have.
3. Follow the tracker, or type `/aeg` for the full route window. Type `/aeg demo` for a safe 15-second sample route.

Quest places come from [MetaForge](https://metaforge.app).

See the [Player Guide](https://github.com/NullStatBonus/attune-endgame/blob/main/docs/guide.md), [Commands & Settings](https://github.com/NullStatBonus/attune-endgame/blob/main/docs/commands.md), and [FAQ & Troubleshooting](https://github.com/NullStatBonus/attune-endgame/blob/main/docs/faq.md) on GitHub for full details.

### Good to know

- The route is a good estimate, not a proven shortest path. Dungeon, quest, and travel times are averages.
- At level 60 the addon counts all flight points on a continent as known until you open a flight map there. From then on it uses the ones you really have. Below level 60, no flights are planned until you open a flight map.
- The time limit resets at login or `/reload` and does not count down.
- Party sharing sends only which dungeons and raids you still need, with no character name, progress detail, or location.
- The minimap button and opening the route window at login are both configurable under **Settings > Home**.
- Need help? Type `/aeg debug on`, repeat the problem, then type `/aeg log` and open an issue on [GitHub Issues](https://github.com/NullStatBonus/attune-endgame/issues).
