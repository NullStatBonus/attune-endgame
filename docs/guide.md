# Attune Endgame — Player Guide

**[Overview](../README.md)** · **Player Guide** · **[Commands & Settings](commands.md)** · **[FAQ & Troubleshooting](faq.md)** · **[Changelog](../CHANGELOG.md)**

---

This guide explains how Attune Endgame plans routes, estimates travel, tracks progress, and lets you adjust the plan. **Attune** (by CixiDelmont) is required and installed separately. Attune Endgame is currently for **WoW Forever**; Classic Era is on the backlog.

## Contents

- [Your first start](#your-first-start)
- [How the route is planned](#how-the-route-is-planned)
- [Travel and flight points](#travel-and-flight-points)
- [The tracker and toast](#the-tracker-and-toast)
- [The route window](#the-route-window)
- [Controlling your route](#controlling-your-route)
- [Waypoints](#waypoints)
- [Find people and enemies](#find-people-and-enemies)
- [Party needs](#party-needs)
- [Minimap button and login window](#minimap-button-and-login-window)
- [Profiles and saved data](#profiles-and-saved-data)

---

## Your first start

Attune Endgame is for characters of level 50 and up. Below that it rests: it says so in chat, and nothing else runs until you reach level 50.

On a new installation the intro asks what brings you to level 60:

| Persona | What your route holds | What comes first |
|---|---|---|
| **Completionist** | Every attunement, key and dungeon quest. Dungeon Set 2 (Tier 0.5) stays optional. | The fewest dungeon runs, then attunements and keys, then the least time |
| **Raider** | The same. | Attunements and keys, then the least time |
| **Dungeon Runner** | Dungeon quests and keys, no raids. | The fewest dungeon runs, then keys, then the least time |
| **Trailblazer** | Only what you can do outside dungeons and raids. Some targets there are elite and still need help. | Attunements and keys, then the least time |
| **Set Collector** | The Dungeon Set 2 (Tier 0.5) chain and keys. | The chain, then the fewest dungeon runs, then the least time |
| **Custom** | What you choose. | What you choose |

The persona brings its route, so there is nothing else to choose. Only **Custom** asks what is on your route, and what comes first: one of five orders, or one goal before all others. The last step shows what is set up, and **Show me around** points out the tracker and the main screens. **Not now** changes nothing.

A persona sets the same filters, goals and order that you can change yourself. Choosing one replaces those you had, and takes back a goal put first. What you change afterwards wins: the title above your route then says *changed by you*, and **Filters** offers the way back. Choose another persona with a click on that title, under **Settings > Home**, or with `/aeg intro`.

---

## How the route is planned

Attune Endgame reads your character's attunement chains, quest givers, and completion marks from Attune while the game runs. It checks the game first for completed quests, quests already in your log, carried items, character level, and reputation, and also honors completion marks stored in Attune.

- **One combined route.** Open steps from all enabled goals that happen at the same place are grouped into one numbered stop.
- **Fastest route.** The order without a persona. It starts from an order that was worked out beforehand for your faction and for what you chose to do. Then it looks for the order that costs you the least time from where you are now: travel, waiting and the time inside dungeons together, with your quest log, your bags and what is done. It takes the quests beside you before you leave. When your quest log needs the places up to and in the next dungeon, or when a quest would cost you more than 5 minutes in all, it goes on, and the tracker says why. It moves all goals forward together, so an attunement can take longer to finish than with **Attunements first**. When you have done much of it in another order, nearby stops count more. A later stop comes first when that saves a second trip. The Dungeon Set 2 chain has no prepared order. Set Collector, and raid quests shown without dungeon quests, always use the planner below. The order is the best one found, not a proven shortest path.
- **Complete dungeons.** The fewest dungeon runs. A dungeon waits until you have every quest and item for it that you can get outside. Between routes with as many runs, the one that takes less time wins. What only opens inside, or after another dungeon, can still need a second run. What you snoozed does not hold you up, nor do quests outside when your quest log has fewer than 5 free places.
- **One dungeon or goal first.** Put a goal first to target it. The route collects every quest you can get for that dungeon, also those for other goals, and then goes there.
- **Why you come back.** When a dungeon needs another run, the tracker says after which step you return. **Step details** also names the quests for that run.
- **Attunements first.** Attunements and keys come as soon as possible, and everything else follows on the fastest route. What a quest is needed for decides, not where it ends: a quest inside Blackrock Depths counts as attunement when Onyxia's Lair needs it. Quests beside you are still taken, and so is a less important stop that is a short detour. In all it takes more travel and can take more dungeon runs.
- **Two orders together.** **Complete dungeons, then attunements** keeps the runs few, and prefers the route that gets you attuned earlier. **Attunements, then complete dungeons** gets you attuned first, and enters every dungeon with all its quests.
- **Best next dungeon.** The addon plays the rest of your route once for every dungeon that can come next, and the Route tab names the best one and says why. With **Fastest route** the least time wins, travel and dungeons together. With **Complete dungeons** the fewest runs win. **Other choices** shows other dungeons with what they cost, and how often each dungeon is still needed. Click one to go there next. Your choice holds until you leave that dungeon. When quests in your log are ready, the box says where to hand in first. The others wait for a moment when your route passes there, and the box counts them. The comparison needs some seconds after a change, and does not run while a goal or your attunements come first.
- **Room before the door.** With **Fastest route** a dungeon comes next only when your quest log has a free place for every quest that starts inside. With fewer places the route makes room first: with hand-ins on the way, or with another dungeon that finishes quests you carry. The Route tab says how many places are missing, and how many quests off your route you could drop instead. The addon never drops a quest.
- **Accept, do, hand in.** A quest can have three places. The route plans each part where it happens, and mixes the parts of different quests. When the place of an objective or a hand-in is not known, the step says so and your quest log has the answer. After you hand a quest in, the addon remembers the place for your other characters.
- **Requirements.** Quests for the other faction are left out. Quests that need a level, a reputation or gold wait until you have it.
- **Items to craft or buy.** When a quest asks for something a profession makes or the auction house sells, the route gets a stop at the auction house before the trip that needs it. The step says how many you need, how many are in your bags, and whether some are in your bank. Craft or gather them yourself if you like: the stop goes away once they are in your bags.
- **Items to use.** Some quests give you an item to use later. When it is in your bank, the route stops at the bank before the trip that needs it. When it is in neither your bags nor your bank, the step says so.
- **Blackrock Spire.** The lower and the upper half are separate runs. The route puts another stop between them when it can. To go to the other half right away, choose it under **Other choices**.
- **Quest log.** The planner counts the quests in your log along the route. It avoids going over the limit. When your log is full or a quest will not fit, the Route tab shows a notice, with a button that lists the quests in your log that are not on your route. Those ready to hand in come first, and a quest for a goal you turned off says so. Finish or drop them yourself: the addon never drops a quest. When your log is full, **Fastest route** makes room first: it goes to the hand-ins that free places for the least travel, until 2 places are free.
- **Prerequisites and branches.** The planner respects chain order. When a chain finishes, or when one branch of an either-or choice is completed, the remaining branches drop off the route.
- **Dungeon quests first.** The planner prefers to collect quests and items needed for a dungeon before routing the dungeon run itself.
- **Estimates, not proofs.** The route order is a good estimate, not a proven shortest path. Totals are travel time only. How long quests take is not known, so the addon shows no time for them.
- **Quests in the right order.** The route knows which quest must be handed in before another is offered, also where Attune leaves it out, and adds missing ones. A quest that only points you to another is mentioned in the step.
- **Automatic updates.** The route plans again when you change zone, complete or pick up quests, change items, level up, gain reputation, learn flight points, bind your hearthstone, or move far enough from where it was planned. Short moves refresh only the travel times without reordering stops.
- **In flight.** The planned flight is checked off when you take off, and the tracker shows what to do after landing. When you fly somewhere else, nothing is checked off, the tracker says **Flying to ...** with the way on from there below it, and the route is worked out again from where that flight lands. At a dock or at sea, the boat stays the current step.
- **Stable and combat-safe.** To avoid flickering, the current stop stays first after automatic updates unless another order is clearly better. Planning runs in small slices across frames and waits during combat unless you make a direct change yourself.

---

## Travel and flight points

On foot and mounted, the way between two zones leads through their crossings, and the distances between crossings, flight masters and docks are measured along the roads. Inside a zone the addon takes a straight line and the usual bends of the roads there, so a cliff in the middle of a zone can still make a ride longer than estimated. Stonewrought Pass is left out, because it needs a key.

The planner compares walking or riding at your character's speed, discovered flight paths, boats, zeppelins, the Deeprun Tram, and teleports. Only transport your faction can use is considered.

- **Flight points.** At level 60 the addon counts all flight points on a continent as known until you open a flight map there. From then on it uses the ones you really have. Below level 60, no flights are planned until you open a flight map.
- **Your own times.** The addon measures your dungeon runs and rides. From three of each on, it plans with your times, and a dungeon stop shows how long your runs take. `/aeg times` lists the measured runs and rides. Flight and boat times are known and need no measuring.
- **Boats and zeppelins.** Times include an average wait. If you turn **Boats and zeppelins** off under **Settings > Navigation**, the addon never routes across them and tells you if remaining stops are across the sea.
- **Teleports.** Your hearthstone, class teleports, and owned teleport items are considered with their real cooldowns. Cooldowns carry forward along the planned route, so a teleport is not planned twice before it is ready. The route asks you to wait for a teleport only when waiting is still faster than travelling.
- **Kept for a big saving.** The hearthstone is used only when it saves at least 5 minutes, so it is still ready for the long trip.
- **Hearthstone location.** The addon finds your inn by the name of its place, and records the exact position when you bind or visit it. If it does not know the place, the Route tab says so.

---

## The tracker and toast

The on-screen tracker shows the current stop so you do not have to keep the full window open.

- **How far you are.** The title is the goal you put first, or else the next dungeon or raid on your route. The bar below it shows the quests done (gold) and in your log (blue). Under the bar you see whether you are ready to enter.
- **What it shows.** A line of dots leads to your next stop: how many steps are done, the current step on a gold band, the step after it, how many more there are, and the stop itself with its place (coordinates when exact) and travel time. For a dungeon, your own run time is added once three runs are measured. Once you are there, the tasks of the stop take the place of the way. Below the dots you see what comes after this stop. The Route tab names each finished step.
- **Buttons.** Click **Route** or the tracker itself to open the full route window, the gear to open settings, or the close button to close the tracker. It stays closed until you click **Show tracker** at the bottom of the Route tab. Your route and waypoint go on meanwhile.
- **Pause.** The pause button in the title bar stops the recommendations while you do something else: no next stop, no waypoint and no notices. Quests and loot are still ticked off. **Play** plans the route from where you are then. A pause stays after a reload and the next login.
- **Inside a dungeon.** The steps come in the order you meet them, from the entrance to the last boss. When your group takes another way, the tracker goes on with what comes next from there and says how many steps lie behind you.
- **Which part of a dungeon.** When you enter Blackrock Spire, the tracker asks whether you run the lower or the upper part. In Dire Maul and Stratholme it asks only when it did not see which door you took, such as after a summon. The steps, the checklist and your run time follow your answer. **Change** corrects it while you are inside.
- **Clean up.** When quests beside you do not fit your quest log and it holds quests that lead to no dungeon, attunement or key, the tracker offers **Clean up**. The list starts with what you can hand in. **Show the way** leads to the hand-in when its place is known, **Open in quest log** opens the quest. Attune Endgame never drops a quest. **Not now** keeps them, and you are not asked again for the same ones.
- **In dungeons and raids.** Under **Settings > Home**, **Tracker in dungeons and raids** can minimize or hide it while you are inside. Minimized, a small bar shows the dungeon and how many steps are done: click it for the whole tracker, and click again to minimize it. When it is hidden, the minimap button or **Show tracker** on the Route tab shows it until you leave. Steps are counted either way.
- **Status messages.** When there is no active stop, the tracker explains why: Attune data unreadable, planning failed, stops across the sea with boats turned off, all remaining stops set aside, everything waiting on a level or reputation gate, all enabled chains finished, or no stops fitting your travel limit (with an **Add 1 hour** button).
- **Move and customize.** Drag the unlocked tracker to move it. Set its size (25% to 250%), background color, opacity and lock, or reset its place, under **Settings > Appearance > Tracker**. The size and opacity of the windows are on the **Theme** tab. At `0%` background opacity, only text and icons are drawn.
- **When to bring others.** A stop outside with an elite target says **Elite: bring help**. A dungeon or raid says **Needs a group**, and the tracker says so one stop ahead too, below the bar, next to whether you are ready. The tracker leaves these notes out while you are in a group. No note does not mean that you can do a step alone: the rank of some targets is not known.
- **When a step is ticked.** As soon as you do it: opening the flight map ends the walk to the flight master, taking off ends the flight step, talking to the right person ends the walk to them, and a quest you take, finish or hand in is ticked at once.
- **One action at a time.** Below the current step you read where it is, what to know for it, and for which quest. Some actions the game does not report, such as opening a door. Click **Done** below the step to go on. **Not done** in the details window takes it back.
- **Details.** Point at the tracker for a short version of the current step. Right-click it for the **Step details** window: where, how, what to have with you, every action, whom to hand in to, the whole quest, and what completes the step. It follows the tracker until you close it. Drag it where you like.
- **Places are links.** Click a place in light blue in that window to point your waypoint there, for a dungeon to its entrance. Click it again, or **Back to the route**, to go on with the route. That also happens when you arrive.
- **Notices.** With **Show notices on screen** under **Settings > Home**, a short notice names the new next stop whenever it changes, never in combat. It shares one stack with the notices of other addons that use LibThatThat. Under **Settings > Appearance > Notices** you set the place, size and opacity.
- **Items for your route.** Another addon that sells, deletes or mails items can ask whether your route still needs one. Attune Endgame then answers for the items of your open quests until you hand them in, and for the key of a dungeon on your route. For a moment after login, while your first route loads, it asks them to wait. This works only with addons that ask through LibThatThat.

---

## The route window

Open the route window with `/aeg`, or by clicking **Route** on the tracker. The gear next to the close button opens the settings. It has five tabs, each with the same header: a title, a summary, and what you can change on that tab.

### Route

Lists every numbered stop with its location, coordinates when exact, the goals it serves, and travel time. Click a stop (or its chevron) to expand its numbered instructions (`1.1`, `1.2`, and so on). Steps that take or hand in a quest name the person, the zone and the coordinates when exact. Other steps say what to kill, click or use, where, and for which quest. Point at a step for a short version, and click it to open its **Step details** with the whole quest and the **Done** button. When a stop serves multiple goals, each step names which goals it is for.

**Filters** opens a menu that stays open while you choose. Click **Filters** again, or anywhere else, to close it. Choose what is planned: **Attunements**, **Dungeon quests**, **Raid quests**, and where:

- **Everywhere.** Everything.
- **Outside dungeons and raids only.** Only quests you can finish without entering a dungeon or raid.
- **Inside dungeons and raids only.** Dungeon and raid runs, and every step they need.

When you turned a filter on yourself, a line above the list says what is hidden, and **Show all** removes the filters. When a quest waits for a reputation, **Waiting on** says how much is missing. For Timbermaw Hold, click it to see what helps, and click **Add to my route** to make it a stop. The stop counts down until the reputation is reached. Open its steps and click **Take it off my route** to remove it. **Waiting on** at the end of the list also names attunements that need hidden steps, and quests that wait for a level or a reputation.

A dungeon stop says **Ready to enter** when you have every quest you can collect before it, or how many are still missing. Snoozed stops appear at the bottom under **Snoozed**; click one to bring it back.

### Dungeon checklist

Shows what is missing before you enter a dungeon or raid. Click its name in the header to choose any open one, also when it is not on your route. The menu says how ready you are for each. **Put this first on my route** puts its steps before all others, without changing your filters. While **Where** is set to outside only, that means its steps outside.

Gold headings say how many entries follow. Click one to fold or open it; **Collected** starts folded. A folded heading still says what is missing for access. The picture of an entry shows what to do: a yellow **!** is a quest to take, a yellow **?** is a quest to finish or hand in, a scroll is work for a quest, and items and enemies show their own picture. In all lists the names of dungeons are teal, raids purple and keys pink.

- **Access.** The attunement of a raid: without it you are not ready. Also the Shadowforge Key, the Scholomance Key, and the Seal of Ascension for Upper Blackrock Spire. One person in the group with the key is enough, so a missing key is shown but does not hold you up.
- **Collect first.** Quests outside the dungeon that you still need, and which stop collects each.
- **Bring.** Items to have before you enter, also those to craft or buy, with where each comes from. It says when one set is enough for the group, and when an item is in your bank.
- **Collect after you accept the quest.** Items that only drop or only count once you have the quest.
- **The quests give you.** Items a quest hands you to use. Keep them in your bags.
- **Inside.** Tasks to do inside the dungeon: what to do, where, and for which quest.
- **Collected.** What you have already. Click it to see the list.
- **Starts after this run.** Quests your route only reaches after this run, with their stop. Go there first, or come back later.
- **Not on your route.** Quests for this run that you snoozed or that no stop covers.
- **Quests for a trade.** A quest that only a crafter is offered is listed only when you have the skill and the specialization for it. It has a flag after its name, such as **Blacksmith** or **Weaponsmith**. A quest that is in your quest log already always counts.
- **Your party.** When you are in a group and party sharing is on, shows how many group members also need the dungeon and how many do not share their needs.

### Shopping list

Shows every item and all the gold your enabled goals need, so you can get them before you leave town:

- **Take from your bank.** You own enough, but not in your bags.
- **Buy at the auction house, craft or gather.** With the auction house stop of your route, and how many you have.
- **Gold.** What quests cost, and what you have.
- **Ready in your bags.**

Each item says which goal and quest need it, and at which stop. *One of several ways* means that another item does as well. *Not on the route yet* means that something else has to come first, such as a level, a reputation or a snoozed stop. The header says before which stop you need the missing things. Filters apply here too.

### Gear

For Hunters on WoW Forever so far. Shows the best pieces to get before raids, and where each one comes from. Choose how you fight (**Ranged**, **Melee, two-handed** or **Melee, two weapons**), and **Easier to get** or **Best before raids**. Easier to get leaves out epics, world drops, reputations and the Dungeon Set 2 quests.

- **Can drop on your route.** The dungeon, the boss, and the stop where you get there.
- **Drops in other dungeons.** **Add 1 run** puts one run on your route. It leaves the route when the run is over, whether or not the piece dropped, or when you click **Remove the run**. The addon never adds a run by itself.
- **Quests**, **Buy or craft**, **Reputation and PvP.** With the stop, when the quest is on your route.
- **You have these.** What you wear, and what is in your bags or your bank.

The route, the Dungeon checklist and the tracker also name the pieces that can drop in a dungeon.

### Goals

Shows all level 60 dungeons and raids as picture cards in two groups, then keys and optional chains as checkboxes.

- **Cards.** A card shows the level, how many quests are done, and *On*, *Off*, *Done* or *Next on your route*. In the bar, gold is handed in and blue is in your quest log. The bar of a finished dungeon or raid is green. Click a card to turn it on or off.
- **Defaults.** Dungeons, raids, and keys are on by default. The optional chain **Dungeon Set 2**, also called Tier 0.5, is off until you turn it on. So is the **Weekly dungeon quest** of Pix Xizzix in Booty Bay. Which bosses it asks for is known once you take it, so take it before you enter a dungeon. Hand it in before the weekly reset: an open one leaves your quest log then. Aqual Quintessence comes back when Molten Core opens.
- **Unopened raids.** Raids that are not open yet are named under the raid cards and do not add steps until an update opens them.
- **Waiting on.** Requirements the route cannot walk to, such as a character level or reputation threshold, are listed at the bottom of the Goals tab with your current progress and what is needed.

### Completed

Lists every finished step grouped by goal, including steps finished before you installed Attune Endgame. The search box in the header filters them.

---

## Controlling your route

Use the buttons on the Route tab or slash commands to overrule the planner:

- **Snooze...** Sets the open stop aside for 1, 4, 8 or 24 hours. It returns by itself, or earlier if you bring it back. **Undo** at the top of the list takes the last snooze back.
- **What comes first.** The title in the header names your persona, or the goal you put first. Click it to choose another persona, to build a **Custom** route, or to pick one goal from the table of your goals: quests done, quests in your log, travel left on the route, and what is next. Click a column to sort, and a row to put that goal first. The bar at the bottom of the header then shows the goal: gold is handed in, blue is in your log. **Clear**, or a persona, takes it back.
- **Travel limit.** The limit counts travel only, so leave room for quests and dungeon runs. Use the dropdown on the Route tab (**No travel limit**, **1 hour**, **2 hours**, **3 hours**) or `/aeg time <minutes>` (`0` removes the limit). The summary shows immediately how many stops fit, even in combat. Stops that do not fit are placed under **Beyond your travel limit** rather than removed. The limit resets at login or `/reload` and does not count down as time passes.

---

## Waypoints

When **Point to the next place** is on, Attune Endgame sets a waypoint to the first place you need to walk to, such as a flight master before a flight. When the first step is a teleport, no waypoint is shown.

- **Providers.** Under **Settings > Navigation**, choose **Automatic** (tries TomTom, then WaypointUI, then the game's own waypoint, then chat coordinates), or pick **TomTom**, **WaypointUI**, or **Game waypoint** directly.
- **Your own map pin.** Before setting a game waypoint, the addon saves your existing map pin and restores it when the route no longer needs the waypoint, including across a `/reload`.
- **Each action outside.** When a step has several places, the waypoint goes to the one of the current action.
- **Another zone.** When the next place is in another zone, going to that zone is a step of its own. The waypoint leads to the pass or tunnel first, and the step is done when you are in the zone.
- **At the door.** Entering the dungeon is a step of its own. The steps inside follow when you are in. If the game does not notice, click **Done**.
- **Doors that are hard to find.** Steps lead you point by point to entrances such as Blackrock Depths. Where the map has no point, inside a mountain, read the step and click **Done** when you are there. Know a better way? Record it with `/aeg way` and send it with a report.
- **Inside a dungeon** waypoints do not work. The step describes the place. When it says **Boss: see the dungeon map**, your map shows roughly where the boss is.
- **Approximate places.** When Attune gives only a zone, the waypoint marks the center of that zone and the stop instructions note that the waypoint marks the area, not the exact spot.

---

## Find people and enemies

Every step names who it is about, in a color of its own.

- **The target macro.** Type `/aeg macro`, or click **Get the target macro** under **Settings > Navigation**, and put the macro on an action bar. It targets the person or enemy of the current step when they are close. The addon changes its names as you go on, but never in combat.
- **The icon.** The macro also puts an icon above them, so press it when they are near. Choose which one, or **No icon**, under **Settings > Navigation**. It never replaces an icon that is already there. In a raid only the leader and assistants can set icons.

## Party needs

When **Share needs with my party** is on and you are in a party or raid, Attune Endgame sends an addon message to your group containing only the keys of the dungeons and raids you still need. It sends no character name, progress detail, or location, and sends at most once every 10 seconds.

If someone leaves the group, the addon forgets previous counts and collects fresh answers from the remaining group. The dungeon checklist shows how many members also need a dungeon and how many did not share their needs. Turn party sharing off under **Settings > Home** or with `/aeg set party off`.

---

## Minimap button and login window

- **Minimap button.** Shown by default. Left-click to show or hide the tracker, right-click to open settings, hover to see the next stop, and drag to move it around the minimap. Hide or show it under **Settings > Home** or with `/aeg set minimap-button off|on`.
- **Open at login.** Off by default. Turn on **Open the route window at login** under **Settings > Home** (or `/aeg set login-window on`) to open the Route tab automatically when you enter the game.

---

## Profiles and saved data

Settings, goals, tracker appearance, theme, window places and sizes, and minimap button visibility are saved in your active **profile**. Open **Settings > Profiles** to switch between your character profile and **Default**, create a new profile, copy from an existing profile, reset the active profile, or delete an unused named profile.

Known flight points, mount speed, stops set aside, your pinned goal, and saved waypoint state are stored **per character**. Measured times, learned inn locations, learned dungeon entrances, learned hand-in places, and the debug recording are stored **account-wide**.
