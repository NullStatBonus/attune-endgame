![Attune Endgame: your route to dungeons and raids in WoW Forever](docs/images/banner.jpg)

# Attune Endgame — Overview

**Overview** · **[Player Guide](docs/guide.md)** · **[Commands & Settings](docs/commands.md)** · **[FAQ & Troubleshooting](docs/faq.md)** · **[Changelog](CHANGELOG.md)**

---

Attune Endgame plans a route through your level 60 attunements, dungeons, raids, and keys from where you stand. It is a companion addon for **Attune** (by CixiDelmont), which is required and installed separately.

Attune Endgame is made for **WoW Forever**. It is not published yet: the first release is in the works. Classic Era support is on the [roadmap](docs/roadmap.md) backlog.

![A traveler looks along a lit road that leads past quests, travel and a dungeon to a raid gate](docs/images/core-experience.jpg)

## What it does

- **Made for how you play.** A short intro sets up the route for a Completionist, Raider, Dungeon Runner, Trailblazer or Set Collector, and shows you around.
- **The right order, decided for you.** Choose who you are at level 60. The Completionist runs every dungeon as few times as possible, the Raider gets attuned first, and so on. Or build a **Custom** route, or put one goal before all others. The route knows where a quest is taken, done and handed in, and mixes steps of many quests to save travel.
- **One route for all enabled goals.** Steps that share a location are grouped into one numbered stop. The route respects each chain's prerequisites and updates as you move, finish steps, or change goals.
- **Travel-aware ordering.** Travel times account for your mount speed, discovered flight points, boats, zeppelins, the Deeprun Tram, and teleports with their real cooldowns. A teleport on cooldown is used only when waiting is still faster than travelling.
- **Tracker and route window.** A movable on-screen tracker shows your current stop, coordinates when exact, which goals the stop serves, how many steps are done, the current one, and what comes next. Click **Route** on the tracker or type `/aeg` to open the full route window.
- **Waypoints.** The addon points to the next place you must walk to using TomTom, WaypointUI, or the game's own map waypoint. Your own map pin is restored when the route no longer needs it.
- **A guide for every quest.** Each step is one action: whom to kill, what to click or use, where, and for which quest. Outside, a waypoint leads to each of them, also to doors that are hard to find. Right-click the tracker for everything about the current step.
- **Find who you look for.** A macro always targets the person or enemy of the current step, and puts an icon of your choice above them.
- **Dungeon checklists.** The Dungeon checklist tab says when you are ready to enter. Choose any open dungeon or raid and see what is missing first: attunement or key, quests to collect, and items to bring.
- **Come prepared.** Items to craft or buy get a stop at the auction house before the trip that needs them.
- **Shopping list.** Every item and all the gold your route needs, with what is in your bags and your bank, and the stop that needs it.
- **Gear before raids.** For Hunters so far: the best pieces for how you fight, which ones you have, and the dungeon runs on your route that can drop the others.
- **Route control.** Turn individual dungeons, raids, keys, and optional chains on or off. Snooze stops, put one goal first, or set a travel limit for your session.
- **Filters and warnings.** Show only attunements, dungeon quests or raid quests, inside or outside dungeons. The addon warns before your quest log gets too full, lists the quests in it that your route does not need, and names the level, reputation or gold a quest waits for.
- **Missing reputation.** See how much a quest still needs, and put earning it on your route when you want to. So far for Timbermaw Hold.
- **Quests for crafters.** Quests that only a Blacksmith or a Weaponsmith is offered are flagged, and planned only for them.
- **Bring others in time.** Elite targets outside are marked, and the tracker says one stop ahead when you need a group.
- **Party needs.** In a group, the addon shares only which dungeons and raids you still need and shows on the dungeon checklist how many group members need the same place.

## See it

| | |
|---|---|
| ![Intro with five kinds of player](docs/images/personas.jpg) **1. Pick who you are** | ![Choice between the shortest route, attunements first, or one goal first](docs/images/what-first.jpg) **2. Choose what comes first** |
| ![Route window with numbered stops, next to the tracker](docs/images/route.jpg) **3. Follow the route and tracker** | ![Blackrock Depths checklist with every quest collected](docs/images/dungeon-checklist.jpg) **4. Be ready before you enter** |

## Quick start

1. Install **Attune** (by CixiDelmont) and **Attune Endgame** for **WoW Forever**.
2. Open a flight master's map once on each continent, so the route uses the flight points you really have.
3. Follow the on-screen tracker, or type `/aeg` to open the route window.
4. Type `/aeg demo` to view a safe 15-second sample route without changing any setting, step, or waypoint.

Click the minimap button to show or hide the tracker, right-click it for settings, or drag it around the minimap. You can hide the minimap button or choose to open the route window at login under **Settings > Home**.

## Good to know

- **Attune is required.** Attune Endgame reads quest chains, quest givers, and completion marks from Attune while the game runs. No Attune code or data is bundled.
- **WoW Forever only for now.** Classic Era is on the backlog.
- **Estimates, not proofs.** The route order is a good estimate, not a proven shortest path. All totals are travel time only: how long quests take is not known, so the addon does not guess. A dungeon shows a run time once three of your own runs are measured.
- **Flight points.** At level 60 the addon counts all flight points on a continent as known until you open a flight map there. From then on it uses the ones you really have. Below level 60, no flights are planned until you open a flight map.
- **Travel limit.** The limit counts travel only and marks the stops beyond it. Leave room for quests and dungeon runs. It resets at login or `/reload` and does not count down as time passes.
- **Party sharing.** Party sharing sends only the list of dungeons and raids you still need, with no character name, progress detail, or location. You can turn it off in settings.
- **Approximate locations.** When only the zone of a step is known, the waypoint marks the area and the step says so.
- **Unopened raids.** Raids that are not open yet are listed under Goals and join your route when an update opens them.

## Documentation

- **[Player Guide](docs/guide.md)** — How route planning, travel, the tracker, dungeon checklists, goals, route controls, party needs, and profiles work.
- **[Commands & Settings](docs/commands.md)** — Every `/aeg` slash command, every settings key and default, and all settings pages.
- **[How it works](docs/how-it-works.md)** — Two diagrams: your way through, and how the next dungeon is chosen.
- **[FAQ & Troubleshooting](docs/faq.md)** — Common questions, known limits, and how to report a problem.
- **[Changelog](CHANGELOG.md)** — Release history.
- **[Roadmap](docs/roadmap.md)** — Planned features and known gaps.

## License & notices

Licensed under MIT ([LICENSE](LICENSE)). Quest places and item facts come from [MetaForge](https://metaforge.app), roads and zone crossings from [Mapzeroth](https://github.com/tr0tsky0/Mapzeroth). See [THIRD_PARTY.md](THIRD_PARTY.md) for third-party notices.
