# Attune Endgame — Commands & Settings

**[Overview](../README.md)** · **[Player Guide](guide.md)** · **Commands & Settings** · **[FAQ & Troubleshooting](faq.md)** · **[Changelog](../CHANGELOG.md)**

---

Every setting can be changed in the settings window (`/aeg settings`) or with slash commands. `/aeg` and `/attuneendgame` are the same. Changes apply to the active profile immediately.

## Slash commands

| Command | What it does |
|---|---|
| `/aeg` | Opens or closes the route window. |
| `/aeg intro` | Opens the intro: choose a persona, or what is on your own route and what comes first, and a short tour. |
| `/aeg next` | Prints the next stop and its numbered instructions in chat. |
| `/aeg goals` | Opens the route window on the Goals tab. |
| `/aeg shop` | Opens the route window on the Shopping list tab. |
| `/aeg gear` | Opens the route window on the Gear tab. |
| `/aeg done` | Opens the route window on the Completed tab. |
| `/aeg on <goal>` | Turns one goal on (for example, `/aeg on brd`). |
| `/aeg off <goal>` | Turns one goal off (for example, `/aeg off brd`). |
| `/aeg pause` | Pauses the route: no next stop, no waypoint and no notices. Quests and loot are still ticked off. |
| `/aeg play` | Plans the route from where you are, and goes on. |
| `/aeg macro` | Puts a macro on your cursor that targets who the current step is about. The addon keeps it up to date outside combat. |
| `/aeg way <note>` | Saves where you stand, with your note, to describe a way that is hard to find. |
| `/aeg way` | Shows the saved points to copy. |
| `/aeg way undo` | Removes the last point. |
| `/aeg way clear` | Removes all points, after a confirmation. |
| `/aeg times` | Lists the dungeon and riding times measured on your own runs. |
| `/aeg times clear` | Forgets the measured times, after a confirmation. |
| `/aeg time <minutes>` | Sets how many minutes of travel to plan for. Use `0` to remove the limit. |
| `/aeg settings <page>` | Opens a settings page. Without a page it opens Home (`home`, `navigation`, `appearance`, `advanced`, `profiles`, or `about`). |
| `/aeg status` | Says in a few lines what the addon does now: the route, your persona, goals that are off, and flight points. |
| `/aeg get <key>` | Prints the value of one setting or goal key. Without a key it lists them all. |
| `/aeg set <key> <value>` | Changes one setting or goal key after checking that the value is valid. |
| `/aeg demo` | Shows a safe sample route for 15 seconds without changing settings, steps, or waypoints. |
| `/aeg debug on` | Starts recording diagnostic events locally. |
| `/aeg debug off` | Stops recording diagnostic events. |
| `/aeg log` | Opens the debug report to copy. |
| `/aeg log clear` | Asks to clear the recording. |
| `/aeg testsettings on` | For testers: switches to a temporary default profile without changing your own profile. |
| `/aeg testsettings off` | For testers: restores your previous profile and deletes the temporary test profile. |
| `/aeg help` | Lists the commands in chat. |
| `/aeg help goals` | Lists the commands for goals, and every goal key with its name. |
| `/aeg help route` | Lists the commands for the travel limit, the shopping list, measured times and the intro. |

---

## Settings keys (`/aeg get` and `/aeg set`)

Use `/aeg get <key>` to read a value and `/aeg set <key> <value>` to change it. Boolean keys accept `on`/`off` or `true`/`false`.

| Key | Valid values | Default | What it controls |
|---|---|---|---|
| `tracker` | `on`, `off` | `on` | Shows or hides the on-screen tracker. |
| `toast` | `on`, `off` | `on` | Shows a short notice when the next stop changes (never in combat). |
| `party` | `on`, `off` | `on` | Shares which dungeons and raids you still need with your group. |
| `login-window` | `on`, `off` | `off` | Opens the route window automatically when you enter the game. |
| `minimap-button` | `on`, `off` | `on` | Shows or hides the minimap button. |
| `waypoint` | `on`, `off` | `on` | Sets a waypoint to the next place you need to walk to. |
| `target-icon` | `none`, `star`, `circle`, `diamond`, `triangle`, `moon`, `square`, `cross`, `skull` | `star` | Icon the target macro puts above the person or enemy of the current step. |
| `navigation` | `auto`, `tomtom`, `waypointui`, `native` | `auto` | Preferred waypoint provider. Falls back to other available providers if unavailable. |
| `teleports` | `on`, `off` | `on` | Includes hearthstone, class teleports, and owned teleport items in route planning. |
| `boats` | `on`, `off` | `on` | Includes boats and zeppelins in route planning. |
| `show.attunements` | `on`, `off` | `on` | Plans attunement and key chains. |
| `show.dungeon-quests` | `on`, `off` | `on` | Plans dungeon quests. |
| `show.raid-quests` | `on`, `off` | `on` | Plans raid quests and optional chains. |
| `show.where` | `both`, `outside`, `inside` | `both` | `outside`: only quests you can finish without entering a dungeon or raid. `inside`: dungeon and raid runs, and every step they need. |
| `order` | `short`, `complete`, `attunements`, `complete-attunements`, `attunements-complete` | `short` | What comes first. A persona sets it. `short`: the fastest route through everything. `complete`: the fewest dungeon runs, each with every quest you can get for it. `attunements`: attunements and keys, then the rest on the fastest route. The last two are both together, the more important one first. |
| `theme` | `black`, `classic`, `hearthforge`, `frostguard`, `wildgrove`, `arcane-spire`, `tidecaller` | `classic` | Colors of the tracker and every window. |
| `tracker.scale` | `25` to `250` | `100` | Size of the tracker in percent. |
| `tracker.background-opacity` | `0` to `100` | `100` | Background opacity of the tracker in percent (`0` draws no background). |
| `tracker.text-opacity` | `0` to `100` | `100` | Text opacity of the tracker in percent. |
| `tracker.icon-opacity` | `0` to `100` | `100` | Opacity of the dots, lines and progress bar of the tracker in percent. |
| `tracker.in-dungeons` | `show`, `minimize`, `hide` | `show` | What the tracker does in dungeons and raids. |
| `tracker.locked` | `on`, `off` | `off` | Prevents dragging the tracker when on. |
| `goal.<key>` | `on`, `off` | `on` (`off` for optional chains) | Enables or disables one dungeon, raid, key, or optional chain. |

### Goal keys

Run `/aeg help goals` to see every goal key with its name, and `/aeg get` to see which are on. The goal keys are:

- **Dungeons (default `on`):** `st`, `brd`, `lbrs`, `ubrs`, `dm`, `scholo`, `strat`, `blackmaw`, `shaper`
- **Raids (default `on`; unopened raids are not routed until open):** `ony`, `barrow`, `hyjal`, `mc`, `bwl`, `zg`, `aq20`, `aq40`, `naxx`
- **Keys (default `on`):** `brdkey`, `scholokey`
- **Optional chains (default `off`):** `set2`, `weekly` (the weekly dungeon quest). `quintessence` can be set, but has no steps until Molten Core opens.

Example:

```text
/aeg set tracker.background-opacity 60
/aeg set goal.set2 on
```

---

## Settings window

Open settings with `/aeg settings`, by right-clicking the minimap button, by clicking the gear icon on the tracker, by clicking the gear next to the close button of the route window, or under **Options > AddOns > Attune Endgame**. The header displays the active profile name.

- **Home.** Shows your persona and what comes first. Click a card to become another one. **Custom** opens your own route, and **Show the personas...** opens the intro. **Tracker in dungeons and raids** shows, minimizes or hides it in there. Toggles for **Show the tracker**, **Open the route window at login**, **Show the minimap button**, and **Share needs with my party**. Under **Notices**, **Show notices on screen** turns the notice for the next stop on or off. Also summarizes disabled goals and provides a **Choose goals** button.
- **Navigation.** Toggles **Point to the next place**, chooses the **Waypoint** provider (`Automatic`, `TomTom`, `WaypointUI`, `Game waypoint`), toggles **Hearthstone and other teleports** and **Boats and zeppelins**, and reports how many flight points are known on the current character. Under **Find people and enemies**, choose the icon the target macro sets, and **Get the target macro**.
- **Appearance.** Three tabs. **Theme** sets the colors, size and opacity of the windows, for this addon or for all compatible addons. **Notices** sets the place and look of the notices. **Tracker** has the tracker's size (`50`–`200`), background color, background, text and icon opacity (`0`–`100`), and **Lock position**, with **Show sample**, **Move**, **Reset position** and **Default look**. While you move the tracker, **Done** and **Cancel** are on it.
- **Advanced.** **Enable debug recording** records a problem, **Show debug report** opens the report to copy, and **Clear recording** erases what was recorded, after a question.
- **Profiles.** Switch between your character profile and **Default**, create a new profile (up to 50 characters, no `|` or control characters), copy from an existing profile, reset the active profile, or delete an unused named profile.
- **About.** The **About** tab shows the addon version, getting-started text, and embedded vs. active library versions. The **CLI** tab lists the most used slash commands; topic help has the others.
