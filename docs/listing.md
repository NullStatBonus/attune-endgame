# Store listing

Copy-ready text and field values for addon distribution sites. Confirm category names and field limits on each site form and pick the closest match if a name differs.

## Fields

| Field | Value |
|---|---|
| Project name | Attune Endgame |
| Slug / URL name | attune-endgame (use whatever is free) |
| Summary (one line, keep under 250 characters) | One route through your level 60 attunements, keys, dungeon and raid quests, from where you stand. Shows which quests to take before a dungeon run and how to get there. Requires Attune. |
| Main category | Quests |
| Additional categories | Map & Minimap, Boss Encounters |
| Game versions | WoW Forever (1.60.x; `AttuneEndgame_Camelot.toc`, `## Interface: 16001`). Classic Era is on the backlog. |
| License | MIT |
| Source code URL | `https://github.com/NullStatBonus/attune-endgame` |
| Issues URL | `https://github.com/NullStatBonus/attune-endgame/issues` |
| Relations | Required dependency: Attune (by CixiDelmont). Optional dependencies: TomTom, WaypointUI. |
| Tags | attunement, dungeon, raid, quest, route, tracker, waypoint, forever |
| Release type | Set by the tag: `v0.9.0` is a Release, `v0.9.0-beta1` is a Beta |
| Changelog | Taken from `CHANGELOG.md` by the packager. |
| Donations | none |

## Description

Paste everything between the two lines into the description box. CurseForge and Wago both take Markdown. The pictures load from `main`, so merge first and paste after.

---

![Attune Endgame: your route to dungeons and raids](https://raw.githubusercontent.com/NullStatBonus/attune-endgame/main/docs/images/banner.jpg)

**Your route to dungeons and raids.**

Attune Endgame plans one route through your level 60 attunements, keys, dungeon quests and raid quests, from where you stand. It shows which quests to take before a dungeon run and how to get there, and moves to the next step as you play.

**Requires [Attune](https://www.curseforge.com/wow/addons/attune) by CixiDelmont**, installed separately. For **WoW Forever**.

![A traveler looks along a lit road that leads past quests, travel and a dungeon to a raid gate](https://raw.githubusercontent.com/NullStatBonus/attune-endgame/main/docs/images/core-experience.jpg)

### What you get

- **Made for how you play.** A short intro sets it up for a Completionist, Raider, Dungeon Runner, Trailblazer or Set Collector.
- **The right order, your choice.** **Shortest route** moves every goal forward with much less travel. **Attunements first** gets you into raids sooner. Or put one goal before all others.
- **One route for all your goals.** Steps at the same place become one numbered stop. Prerequisites are respected, and the route updates as you go.
- **Real travel.** Your mount, flight points, boats, zeppelins, the Deeprun Tram, your hearthstone and other teleports, with their cooldowns.
- **A tracker that keeps up.** It shows the step to do now and what comes next. Take a quest, open the flight map or enter an area, and it moves on.
- **Waypoints.** Works with TomTom, WaypointUI or the game's own map pin.
- **Dungeon checklists.** Quests to collect first, items to bring and tasks inside. It says when you are ready to enter.
- **Shopping list.** Every item and all the gold your route needs, and what is already in your bags and bank.
- **Party needs.** Shows how many group members need the same dungeon or raid.

![Five kinds of player](https://raw.githubusercontent.com/NullStatBonus/attune-endgame/main/docs/images/personas.jpg)

![Choose what comes first](https://raw.githubusercontent.com/NullStatBonus/attune-endgame/main/docs/images/what-first.jpg)

![Route window and tracker](https://raw.githubusercontent.com/NullStatBonus/attune-endgame/main/docs/images/route.jpg)

![Dungeon checklist](https://raw.githubusercontent.com/NullStatBonus/attune-endgame/main/docs/images/dungeon-checklist.jpg)

### Getting started

1. Install **Attune** and **Attune Endgame**.
2. Log in on a character near level 60 and choose who you are in the intro.
3. Open a flight master's map once on each continent, so the route uses the flight points you really have.
4. Follow the tracker, or type `/aeg` for the whole route. `/aeg demo` shows a safe 15-second sample.

### Good to know

- The route is a good estimate, not a proven shortest path. Totals are travel time only.
- The addon rests below level 50.
- Snooze a stop for 1, 4, 8 or 24 hours when you cannot do it now.
- Party sharing sends only which dungeons and raids you still need: no character name, progress or location. You can turn it off.
- You can hide the minimap button under **Settings > Home**.
- Quest places come from [MetaForge](https://metaforge.app).

**Documentation:** [Player Guide](https://github.com/NullStatBonus/attune-endgame/blob/main/docs/guide.md) · [Commands & Settings](https://github.com/NullStatBonus/attune-endgame/blob/main/docs/commands.md) · [FAQ & Troubleshooting](https://github.com/NullStatBonus/attune-endgame/blob/main/docs/faq.md)

**Problems?** Type `/aeg debug on`, repeat what went wrong, type `/aeg log`, and open an issue on [GitHub](https://github.com/NullStatBonus/attune-endgame/issues).

Free and open source (MIT).

---

## Store images

All in `docs/images/`. Upload the pictures in this order.

| Use | File | Size |
|---|---|---|
| Project logo | `logo.png` | 400 x 400, transparent |
| Gallery 1 and header | `banner.jpg` | 1344 x 756 |
| Gallery 2, what it does for a player | `core-experience.jpg` | 2016 x 1134 |
| Gallery 3, "Pick who you are" | `personas.jpg` | 1840 x 1108 |
| Gallery 4, "Choose what comes first" | `what-first.jpg` | 1840 x 1108 |
| Gallery 5, "Follow the route and tracker" | `route.jpg` | 1840 x 1108 |
| Gallery 6, "Be ready before you enter" | `dungeon-checklist.jpg` | 1840 x 1108 |

The last four show the addon's own windows, drawn by the test client over the painted scene with an example character. Text looks slightly different in the game, which uses its own font.

## Create the projects

1. **CurseForge:** create a World of Warcraft addon project with the fields above, the logo and the description. Add Attune as a **required dependency**. The project page shows the project ID, a number.
2. **Wago:** create the addon with the same fields. The developer page shows the project ID, a short code.
3. Put both IDs in both TOC files: `## X-Curse-Project-ID: <number>` and `## X-Wago-ID: <code>`.
4. Add the repository secrets `CF_API_TOKEN` and `WAGO_API_TOKEN`, one API token from each site.
5. A tag `vX.Y.Z` then builds the package and uploads it to both sites. Without the IDs and secrets it makes only the GitHub release.

The sites do not read this file. Paste the summary and description again when they change here.

## Before the first release

`AttuneEndgame_Vanilla.toc` declares `11509`, so the packager would also offer the addon for Classic Era. Take that file out of the package, or finish Classic Era support, before the first tag.

The release workflow wants a tag equal to the version in both TOC files, so a Beta needs `-beta1` in both.

## Before each release

1. Compare the Game versions row with `## Interface` in the TOC files.
2. Read the description against `README.md` and `CHANGELOG.md`.
3. Take new pictures when a window in them has changed.
4. Check that the version is the same in both TOC files and at the top of `CHANGELOG.md`.
