# Attune Endgame — FAQ & Troubleshooting

**[Overview](../README.md)** · **[Player Guide](guide.md)** · **[Commands & Settings](commands.md)** · **FAQ & Troubleshooting** · **[Changelog](../CHANGELOG.md)**

---

Common questions, known limits, and how to report a problem.

## Requirements and game versions

**Does Attune Endgame work without Attune?** No. **Attune** (by CixiDelmont) is required and installed separately. Attune Endgame reads quest chains, quest givers, and completion marks from Attune while the game runs.

**Which WoW clients are supported?** WoW Forever is supported now. Classic Era is on the [roadmap](roadmap.md) backlog and is not released yet.

**What if I see "Attune's data could not be read"?** Attune is either missing, disabled, or an update changed its internal tables. Update both Attune and Attune Endgame, then type `/reload`. Your completed steps and settings are not lost.

## Routes and times

**Is the route guaranteed to be the shortest possible path?** No. The route is a good estimate, not a proven shortest path.

**Why is a quest not on my route?** Look under **Waiting on** at the end of the Route tab: it may need a level, a reputation or gold. **Filters** can hide it too; **Show all** brings everything back.

**Why does the route send me to the auction house?** A quest further on asks for items that are crafted or bought, such as Thorium Bars for the Scholomance key. The stop goes away once they are in your bags. Items in your bank do not count until you take them.

**Why does the route not use my hearthstone?** It is used when it saves at least 5 minutes and is ready, or nearly so. If the addon does not know where your inn is, the Route tab says so: visit the inn once.

**Where do the quest places come from?** From [MetaForge](https://metaforge.app), and from your own hand-ins. Where that source names only the zone of the quest giver, the place comes from the quest's own text. For three quests only the zone of the work is known: Screecher Spirits, Blood Tinged Skies and Un-Life's Little Annoyances. If a place is wrong, please report the quest.

**Why is there no time for quests?** Nobody publishes how long they take, and a poor guess is worse than none. All totals are travel time only.

**Where does the time of a dungeon run come from?** Only from your own runs. The addon measures your own dungeon runs and rides, and uses only your times once it has three of each. Flights and boats always take the same time, so those are known and not measured; only the wait at a dock is an average. Type `/aeg times` to see what it learned.

**Which dungeon runs are measured?** Runs of 10 minutes to 5 hours where at least half of the dungeon steps on your route got done, or where three bosses died. In Blackrock Spire only the steps count, because both halves share one map. Time away or logged out is left out.

**Why are only riding times shown?** At level 60 the addon counts all flight points on a continent as known until you open a flight map there. From then on it uses the ones you really have. Below level 60, no flights are planned until you open a flight map.

**Why did the route say "The rest is across the sea"?** **Boats and zeppelins** is turned off under **Settings > Navigation**, and the remaining stops are on the other continent. Turn it back on to route across continents.

**Are Skycutters to Zephras Isle routed?** Not yet. They are listed as a known gap on the [roadmap](roadmap.md) until faction access is confirmed in game.

**Why did the route not change right away when I moved or looted in combat?** Short moves (over 150 yards) refresh travel times without changing stop order. Longer moves (over 600 yards, at most every 30 seconds) or large jumps (over 2000 yards) plan the order again. During combat, automatic replanning waits until combat ends, while direct choices you make still apply.

**Why are some raids listed under Goals with no steps on my route?** Raids that are not open yet are shown with a note and do not add steps until an update opens them. Some open raids (such as Barrow Deeps and Hyjal Summit) currently have no quest chains listed in Attune.

## Travel limit, snoozes, and waypoints

**Why did my travel limit disappear after logging in or reloading?** The limit is for your current session only. It resets at login or `/reload`, and it does not count down as time passes.

**How do I bring back a snoozed stop?** Click **Undo** at the top of the Route tab right after you snooze. Later, scroll to **Snoozed** at the bottom and click the stop. It also returns by itself when its time ends.

**Why is there no waypoint for the current step?** When the first instruction is to use a teleport (such as your hearthstone), the addon shows no waypoint. Check also that **Point to the next place** is on under **Settings > Navigation**.

**Why is the waypoint in the middle of a zone?** When Attune provides only a zone without exact coordinates, the waypoint marks the area and the stop instructions say so.

**Will Attune Endgame overwrite my own map pin?** Before setting a game waypoint, the addon saves your existing map pin and restores it when the route no longer needs the waypoint, including after a `/reload`.

## Party sharing and UI

**What does party sharing send to my group?** It sends only the keys of the dungeons and raids you still need. It never sends your character name, step progress, or location. You can turn it off under **Settings > Home** or with `/aeg set party off`.

**How do I hide the minimap button or stop the window opening at login?** Both are settings under **Settings > Home** (`minimap-button` and `login-window`). By default, the minimap button is on and opening at login is off.

**How do I move or reset the tracker?** Drag the tracker when unlocked, or open **Settings > Appearance** to use **Move**, **Reset position**, or **Lock position**.

## Reporting a problem

The debug recording is off by default, keeps at most 1000 entries, and never records a character name.

1. Type `/aeg debug on` (or enable **Recording** under **Settings > Advanced**).
2. Repeat the problem.
3. Type `/aeg log` (or click **Debug report** under **Settings > Advanced**).
4. Copy the report (`Ctrl+C`) and open an issue at [GitHub Issues](https://github.com/NullStatBonus/attune-endgame/issues) with a short description of what happened.
5. Type `/aeg debug off` to stop recording. Use `/aeg log clear` if you want to clear the stored recording.
