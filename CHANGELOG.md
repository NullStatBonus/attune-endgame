# Changelog

## 0.41.1

- **The Gear tab prefers mail.** Armor and mana now count when pieces are compared, so leather is listed only where its other stats are clearly better.

## 0.41.0

- **Gear** is a new tab in the route window, for Hunters on WoW Forever so far. It lists the best pieces you can get before raids, which ones you have, and where the others come from. Choose how you fight, and whether you want what is easier to get or the best there is. Open it with `/aeg gear`.
- **Your dungeon runs name the gear that can drop.** The route, the Dungeon checklist and the tracker tell you which of your pieces are in there.
- **Gear never adds a dungeon run by itself.** Press **Add 1 run** beside a piece when you want one. When the run is over it leaves your route, whether or not the piece dropped.

## 0.40.0

- **The weekly dungeon quest can be on your route.** Turn on **Weekly dungeon quest** under Goals. The route leads to Pix Xizzix in Booty Bay, then adds the three bosses of this week's quest to your dungeon runs, and the way back. Done this week, it leaves the route. After the weekly reset it comes back. It is off until you turn it on.

## 0.39.0

- **Inside a dungeon, the steps come in the order you meet them**, from the entrance to the last boss. The tracker, the route window and the Dungeon checklist show the same order.
- **Took another way?** The tracker goes on with what comes next from there, and says how many steps lie behind you. They come back once nothing is left ahead.

## 0.38.0

- **Pause the route** with the new button in the title bar of the tracker, or with `/aeg pause`. While you do something else there is no next stop, no waypoint and no notice. Quests and loot are still ticked off. **Play** plans the route from where you are then.

## 0.37.1

- **The Ancient Egg** led to Arathi, as if you could walk from there through the mountain. The way now goes through The Hinterlands. The same is fixed for other quests near the border of a zone, such as those of Myranda the Hag, Tirion Fordring and Nathanos Blightcaller.

## 0.37.0

- **Your persona decides the route.** Each one now brings what comes first, so you no longer choose a route beside it. The Completionist runs as few dungeons as possible and gets attuned along the way. The Raider gets attuned first, and then does everything else on the fastest route.
- **Custom** is new: choose what is on your route, and what comes first or one goal before all others.
- **The title above your route** names your persona. Click it to become another one, or to put one dungeon, attunement or key first.
- **Attunements first** continues on the fastest route once you are attuned.
- Updating changes nothing you have set. Choose a persona again to get its route.

## 0.36.1

- **Elven Legends** was handed in right after accepting it. It now waits for the library of Dire Maul, and the route plans the run for it.

## 0.36.0

- **Which part are you running?** In Blackrock Spire the tracker asks whether you run the lower or the upper part, and follows your answer. In Dire Maul and Stratholme it asks only when it did not see which door you took. **Change** corrects it while you are inside.
- **Make room for quests beside you.** When quests here do not fit your quest log and it holds quests that lead to no dungeon, the tracker offers to clean up. The list shows how far each one is, and leads you to the hand-in or opens your quest log. Nothing is dropped for you, and **Not now** is remembered.

## 0.35.0

- **Minimize or hide the tracker in dungeons and raids.** Choose it under Settings, Home. Minimized, one small bar shows the dungeon and how many steps are done. A click opens the whole tracker, another click closes it. Outside it is as before.
- **Every waypoint has a text.** A place without a name, such as a field with enemies, showed "?". It now says what to do there. A point on the way to a door says where the way leads.

## 0.34.0

- **Fastest route** now takes the least time in all: travel plus the time inside dungeons, with your own run times once you have some. A long ride back no longer counts extra.
- **Complete dungeons** is a route of its own: all quests first, and the fewest dungeon runs. Time only decides between routes with as many runs.
- **When a quest beside you can wait,** the tracker says who and why.

## 0.33.0

- **Quests beside you are taken.** The route no longer leads you past a person with a quest for it. It only keeps the places in your quest log that you need up to and in the next dungeon.
- **Less running back and forth.** A long ride back to a zone you already left now counts against a route, more than a few minutes of travel. The route finishes the zone you are in, with the quests that open there, before it leads you away. When your quest log is nearly full it can still leave earlier.
- **The next dungeon** is chosen the same way, so a dungeon far away no longer wins by a minute.
- **Clearer counts.** The tracker and the Route tab now say "5 of 15 quests done · 3 in log".

## 0.32.2

- **More waypoints on the way to dungeons.** The way now has waypoints inside Blackrock Mountain, under the Temple of Atal'Hakkar, through Dire Maul, to Scholomance, to the back gate of Stratholme and into Blackmaw Hold.
- **More waypoints on quests:** the stairs of Jintha'Alor, the volcano and the hot springs in Un'Goro Crater, and the caves of Haleh and Cyrus Therepentous.
- **Haleh:** the waypoint led to the wrong place for the mouth of the cave.

## 0.32.1

- **Entering a dungeon is a step of its own.** At the door the tracker says "Enter The Shapers Terrace". The steps inside show when you are in, or when you click **Done**.
- **Blackrock Mountain:** the waypoint now leads to the bridge over the lava. Standing on it no longer skips the steps down to Blackrock Depths.
- **Cyrus Therepentous:** the waypoint now leads to the way into the cave first.

## 0.32.0

- **Changing zones is a step of its own.** When the next step is in another zone, the tracker first says "Go to Un'Goro Crater", and your waypoint leads to the pass or tunnel into it. The step is done when you are there. When the way leads through more zones, each has its own step.
- **The way up to The Shapers Terrace.** The waypoint now starts at the ramp up from the crater, and leads along the path and the stairs to the door. Riding past below the door no longer counts as being there.
- **Jintha'Alor:** the way to the top now starts with a waypoint at the foot.
- **A quest that does not show.** The game can hide A Reliquary of Purity. The step now says what helps: log out, wait 5 minutes and log in again.
- **Record a way.** Stand at a place and type `/aeg way` with a few words, such as `/aeg way the ramp up`. `/aeg way` alone shows all points to copy, so you can send them with a report.

## 0.31.0

- **It says why you come back.** When a dungeon needs another run, the tracker says after which step you return, before you go in. **Step details** also names the quests for that run.
- **Complete dungeons.** A new choice beside **Fastest route** (before: **Shortest route**) and **Attunements first**. A dungeon waits until you have every quest you can get for it.
- **Target a dungeon.** Put a dungeon goal first, and the route collects every quest for it, then goes there.
- **A fairer choice of the next dungeon.** The dungeon that led once was hard to replace, even when another one was clearly faster. Now they are compared on equal terms.

## 0.30.0

- **Places are links.** In the **Step details** window, click a place in light blue, such as a dungeon or whom to hand in to, and your waypoint leads there. Click it again, or **Back to the route**, to follow the route again. When you get there, the route goes on by itself.

## 0.29.1

- **The icon comes from the target macro.** The game does not let an addon put an icon above someone, and showed an error for it. Now `/aeg macro` targets who you look for and sets your icon with the same key press. A macro you already have changes by itself.

## 0.29.0

- **The route starts from where you are.** With **Shortest route** the addon now takes your position, your quest log, your bags and what is done, and looks for the order that costs you the least time from there: travel, waiting and dungeon runs together. The prepared order is only its first guess. It keeps the better route it found, so your next stop does not jump around.
- **Nobody beside you is walked past.** With 15 or more free places in your quest log, you take every quest at hand before you leave, whatever it is for.
- **Quest givers stand where they stand.** About 50 quests were planned at an old or inexact spot, among them those of Betina Bigglezink at Light's Hope Chapel. Quests of one person are now always one stop.
- **All details in one window.** Right-click the tracker, or click a step in the Route tab, to read everything about a step: where, how, what to have with you, every action, whom to hand in to, the whole quest, and what completes it. From the tracker, the window goes along with you.
- **A mouseover you can scan.** Point at the tracker or a step for the short version: where, what you have or miss, what comes next, for which quest, and what completes the step.
- **Done** and **Not done** moved from the rows of the Route tab to the new window. **Done** on the tracker stays.

## 0.28.0

- **Every step says what to do.** For 246 quests the tracker, the Route tab and the checklist now say whom to kill or what to click or use, where in the dungeon or zone that is, and for which quest. Point at a step to read the whole quest in a few sentences.
- **One action, one step.** A step that used to say "kill him, then loot the safe" is now two. A boss that falls, an item in your bags or a line in your quest log ticks an action by itself. For the rest there is a **Done** button on the tracker and in the Route tab, and **Not done** takes it back.
- **Shown, not told.** Outside, each action has its own waypoint. Inside a dungeon, where waypoints do not work, the step describes the place, and says when the boss is on the dungeon map.
- **The way to hard-to-find doors.** Steps lead you point by point to Blackrock Depths, Blackrock Spire, the Temple of Atal'Hakkar, Dire Maul, Scholomance, Stratholme and other places that are hard to reach.
- **Find who you look for.** People and enemies stand out by name in every step. `/aeg macro` gives you a macro that always targets who the current step is about. When they come into sight, the addon marks them with an icon of your choice, under **Settings > Navigation**.
- **What to bring, before you leave.** The Dungeon checklist lists the items to bring, what to collect after you accept a quest, and what the quests give you to use, each with where it comes from. One set is enough for the group where that is so. The Love Potion now names all it needs.
- **Items in your bank.** When a quest gave you an item to use and it lies in your bank, the route stops there first. When it is in neither your bags nor your bank, the step says so.
- **Lower and Upper Blackrock Spire are separate runs.** The route puts something else between them when it can. You can still choose the other half yourself.
- **Mother's Milk:** the step at Mother Smolderweb is done when you carry her poison, not when she dies. Handing it in comes next.
- **Fewer wrong ways.** Quests that only deliver something no longer have a step in between. Two quests no longer come before they are offered. Several quests are done, taken or handed in at the right place, among them those of Awbee and Curator Thorius.
- The prepared orders behind **Shortest route** were searched again.

## 0.27.0

- **Notices of all addons share one stack.** The notice that names your new next stop no longer covers those of other addons that use LibThatThat. Under **Settings > Appearance > Notices** you set the place, size and opacity, or choose **Show in its own group**.
- **New Theme tab.** It sets the colors, size and opacity of the windows. The tracker has its own tab, now also with a background color and an icon opacity. Your windows and your tracker keep the look they had. New players start with the Classic theme at 100%.
- The size of the tracker and the windows goes from **25% to 250%**. A window that is too large for your screen is made to fit, and has its old size again when you make it smaller.
- **Close** and **settings** are the same buttons as in the author's other addons.
- Open windows stay in one piece: art from other addons no longer shows through them.
- **Items for your route are safe.** An addon that sells, deletes or mails items can ask whether your route still needs one. This works only with addons that ask through LibThatThat.
- The settings pages have the same order and words as the author's other addons, with a line of help on each page.
- **Chat commands:** `/aeg help` is shorter, and `/aeg help goals` and `/aeg help route` list the rest. `/aeg get` without a key lists every setting and goal. `/aeg status` is a few lines. Every old command still works.
- In dungeons of WoW Forever, names that the game hides no longer cause errors.
- LibThatThat 1.0.21.

## 0.26.0

- **Rides follow the real ways.** The addon now knows 56 crossings between zones, among them passes, tunnels and bridges, and the measured distances along the roads between them, the flight masters and the docks. A ride used to be a straight line, also over mountains. Inside a zone, the usual bends of its roads count.
- Travel times are higher than before, because the old ones were too good. Routes can change.
- The prepared orders behind **Shortest route** were searched again with the new times. With a nearly full quest log, whole routes of the **Completionist** and the **Dungeon Runner** have about 4% less travel than with the old orders.
- What the addon had learned about your rides starts again, because it was measured against the old distances. Your dungeon times stay.
- The ways come from [Mapzeroth](https://github.com/tr0tsky0/Mapzeroth) by tr0tsky, with thanks. You do not need to install it.

## 0.25.3

- When you take another flight than the planned one, the tracker says where you are **flying to**, and shows the way on from there below it. It used to show the first step after landing as the current one.
- The route no longer rides over the mountains from Stormwind to the Burning Steppes. It takes a flight near the goal, or the pass from Redridge.

## 0.25.2

- **Shorter routes.** The prepared orders behind **Shortest route** were searched again for Attune 16001-54. With a nearly full quest log, the whole route of the **Completionist** has about half an hour less travel on average, with the same number of dungeon visits. The orders of the **Dungeon Runner** now hold every quest too; their travel stays about the same.

## 0.25.1

- **Ready to enter** now means the same everywhere. The tracker and the goal table could say it while the Dungeon checklist still missed a quest, or while a quest came too late for the run.

## 0.25.0

- **The tracker is cleaner and smaller.** The dungeon or raid you work toward is the title, in its color, with your progress and whether you are ready.
- The way to your next stop is a line of dots: steps done, the current step, the next one, how many more, and the stop at the end. Once you are there, its tasks take their place.
- Nothing is numbered twice any more. The travel time of the whole goal is no longer on the tracker; the Goals tab has it.
- **Needs a group** and **Elite: bring help** are now below the bar, next to whether you are ready.

## 0.24.0

- The categories of the **Dungeon checklist** and the **Shopping list** fold and open with a click, like the stops on the Route tab. A folded one still says how many things are missing. Your choice stays until the next `/reload`.

## 0.23.0

- **Names stand out in the lists:** dungeons are teal, raids are purple and keys are pink.
- The **Dungeon checklist** and the **Shopping list** have gold headings that say how many entries follow. Each entry is set in below its heading and has a picture: the item, the enemy, or a quest mark.
- A click on an entry that does nothing no longer leaves it marked.
- The minimap button stays where it is when another addon keeps it in a drawer. It vanished after a click.

## 0.22.0

- **Goals** shows dungeons and raids as **picture cards**, in two groups. A card says how many quests are done, and whether it is next on your route. Click a card to turn it on or off.
- Raids that are not open yet are one line of text. Keys and optional chains stay checkboxes.
- Ready for **Attune 16001-54**, which took out chains that are not in the game yet. Aqual Quintessence is no longer listed until Molten Core opens.

## 0.21.0

- The **wings of Dire Maul** (East, West, North) and the two sides of **Stratholme** (Live, Undead) are runs of their own: on the route, in the Dungeon checklist, and when the next dungeon is compared.
- The waypoint leads to the door of the right wing.
- The checklist names the Crescent Key, the Scarlet Key and the Key to the City where they are needed. One in your group is enough.
- Without the Crescent Key the route goes to Dire Maul East first, where it drops. You can still choose another wing when someone in your group has the key.
- New prepared orders, made for wings.

## 0.20.0

- The box with the next dungeon says where to **hand in first**, and how many hand-ins wait until your route passes there later. It shows them right after a dungeon, while the next one is still being worked out.
- A click on the minimap button now shows or hides the **tracker**. The route window opens with `/aeg` or **Route** on the tracker.
- New page: how the addon works, in two diagrams.

## 0.19.1

- A window can no longer grow larger than the screen. One that did, and could not be made smaller, fits again when it opens.

## 0.19.0

- New: **best next dungeon.** With **Shortest route** the addon plays the rest of your route once for every dungeon that can come next. The Route tab names the best one and says why, for example that it saves a third visit to a dungeon. **Other choices** shows what the others cost and how often each dungeon is still needed. Choose one and the route leads there, until you leave it.
- Everything that is open in a dungeon is planned in one visit. The route could leave with something still to do there.
- The way to Darnassus uses the portal from Rut'theran Village. It was counted as a long ride.

## 0.18.0

- New: **room before the door.** With **Shortest route** a dungeon comes next only when your quest log has a free place for every quest that starts inside. Otherwise the route makes room first, and another dungeon that finishes quests you carry can be the way to do it. The Route tab says how many places are missing, and how many quests off your route you could drop instead.
- In Mount Hyjal the route uses the flight master there. It no longer leads over the mountains to Felwood, and no longer rides from Winterspring straight to Azshara.

## 0.17.2

- A flight that is not the planned one no longer counts as a finished step. The tracker shows the way on from where it lands.
- The Route tab offers the list of quests that are not on your route from one free place in the quest log on, for example at 39 of 40. It waited until the log was full.

## 0.17.1

- The waypoint for **Blackmaw Hold** leads to the tunnel in Azshara, and the one for **The Shapers Terrace** to the hill above Marshal's Refuge. Both led to the middle of the zone.
- The exact door of The Shapers Terrace is not confirmed, so the Route tab says that the waypoint marks the area. Walking in teaches the addon the exact spot. Being summoned does not.

## 0.17.0

- The tracker always shows the progress bar. Without a goal put first, it is for the next dungeon or raid on your route: **Next: Blackrock Depths**.

## 0.16.0

- New: **a close button on the tracker.** It stays closed until you click **Show tracker** in the route window or turn on **Show the tracker** in the settings.
- **Route** opens the full route from the tracker, in place of the picture, and **Clear** takes the first goal back, in place of the small x.

## 0.15.0

- The tracker is easier to read. Thin lines keep the stop, its steps and what comes next apart, details are indented, and finished steps are one line: **3 steps done**. The Route tab still names each finished step.

## 0.14.0

- New: **Earn a missing reputation.** When a quest waits for a reputation, **Waiting on** says how much is missing and how many quests wait for it. For Timbermaw Hold, **What helps?** shows how to earn it, and **Add to my route** makes it a stop that counts down with the game's own number. It is never added by itself, and **Take it off my route** removes it.

## 0.13.0

- New: **Quests for crafters.** A quest that only a Blacksmith or a Weaponsmith is offered carries that flag after its name. The addon checks your skill and your specialization, and plans the quest only when you are offered it.
- New for blacksmiths with a skill of 285: **Lorax's Tale** and **The Demon Forge**, for Upper Blackrock Spire. Attune leaves them out.
- **Snakestone of the Shadow Huntress** also needs a Blacksmithing skill of 250, and is left out once you have chosen swords, hammers or axes.

## 0.12.1

- Fixed: **Snakestone of the Shadow Huntress** is only on your route when you are a Weaponsmith. Nobody else is offered it.
- A dungeon as your current stop now says **Needs a group** too: on the tracker, the Route tab and the checklist.
- When a run comes too early for a quest, the checklist lists it apart, with the stop where it starts. When nothing else is missing, the tracker names it too, instead of "1 quest would be missed".

## 0.12.0

- New: **Know when to bring others.** Outdoor stops with an elite target say **Elite: bring help**. When the next stop is a dungeon, a raid or such a target, the tracker says so one stop ahead, so you have time to find a group. The tracker leaves it out while you are in a group.

## 0.11.0

- New: **Prepare for any dungeon.** Click the dungeon's name on the Dungeon checklist to choose any open dungeon or raid, also one that is not on your route. The menu says how ready you are for each.
- New: **Attunements and keys** are on the checklist. Without its attunement you are not ready for a raid. A key that one person in the group can have is shown as missing, but you can still be ready.
- New: **Put this first on my route** on the checklist. It changes none of your filters.
- Changed: What is missing comes first. What you have already folds away under **Collected**.
- Changed: Items to get outside the dungeon count before it says **Ready to enter**.

## 0.10.3

- Changed: **A flight is checked off when you take off.** The tracker then shows what to do after landing.
- Fixed: **Fly somewhere else and the directions follow.** When you choose another flight than the planned one, the route is worked out again from where that flight lands, while you are still in the air.
- Fixed: Landing is noticed at once, not up to 5 seconds later.

## 0.10.2

- Changed: Ready for Attune 16001-53. The quests it added have their places, and the prepared orders know them.
- Fixed: Blackhand's Command is no longer on the route. It only opens Blackwing Lair, which WoW Forever does not have yet.
- Fixed: Some quests exist in two versions, such as The Great Masquerade from Reginald Windsor or from Squire Rowe. Once you take one, the route no longer asks for the other.
- Fixed: With Attunements first, a new stop near your way no longer replaces one you have almost reached.
- Fixed: People in Kargath and at Flame Crest are shown in the Badlands and the Burning Steppes, not in Searing Gorge.
- Fixed: A Taste of Flame no longer sends you to Searing Gorge before you talk to Cyrus Therepentous.

## 0.10.1

- Fixed: **One trip instead of two.** Shortest route could send you to the Burning Steppes, on to Stormwind for a pickup, and back again. A later stop now comes first when that shortens the trip, nothing it needs is missing and your quest log has room.
- Fixed: **Blackrock Mountain is no longer crossed in a straight line.** The way on foot between Searing Gorge and the Burning Steppes leads through the mountain, so the route now flies to Morgan's Vigil when that is faster than Thorium Point.
- Changed: The prepared orders were worked out again with the corrected roads.

## 0.10.0

- Fixed: **Quests are planned where the work is.** The data for more than 40 quests named only a zone, often that of the person who gives them. The Smoldering Ruins of Thaurissan was planned in Ironforge and now leads to the Burning Steppes, Screecher Spirits leads to Feralas instead of Tanaris, and Taelan's Hammer to the Undercroft instead of the middle of the zone.
- Fixed: **No made-up stops for deliveries.** Carrying a letter or an item to someone no longer adds a stop in the middle of a zone.
- Fixed: People and creatures that had only a zone now have their known place, and someone who also gives you a quest is one stop, not two.
- Fixed: The Prophecy of Mosh'aru says that its tablets are in Zul'Farrak.
- Fixed: Some people showed the wrong zone where two zones overlap, such as Commander Ashlam Valorfist.
- Changed: The prepared orders were worked out again for the corrected places, so there are fewer stops.
- Fixed: Shortest route no longer puts off a quest right in front of you that is among the next ones, as long as your quest log has 8 free places.
- Changed: With Attunements first, a stop less than a minute away is no longer left for a more important one further away.

## 0.9.0

- New: **The Route tab names the quests you do not need.** When your quest log gets too full, a notice lists the quests in it that are not on your route, those ready to hand in first. Finishing or dropping them helps the route most. The addon never drops a quest.
- New: **Shortest route makes room in a full quest log.** When the next quest does not fit, the route goes to the hand-ins that free places for the least travel, until 2 places are free.
- Fixed: "1 quests" and "1 more quests" in the dungeon checklist.

## 0.8.1

- New: The addon has its own logo, in the addon list, on the minimap button and on the tracker. The key on the tracker opens the route window, as the map did.

## 0.8.0

- New: **Choose what comes first.** **Shortest route** is the new default: a prepared order for your faction and persona that moves every goal forward with much less travel. **Attunements first** is the order you had before. Click the title above your route, or use the intro, **Settings > Home** or `/aeg set order attunements`.
- Fixed: Some quests were missing from the route at level 60, because a level step counted the quests before it as done. The Scholomance key chain was the main case.

## 0.7.2

- Fixed: The quest log warning named one stop and could give the quest count of another. Both numbers now belong to the stop it names.

## 0.7.1

- Changed: **A step is ticked when you do it.** Open the flight map and the tracker says where to fly. Talk to someone, open the auction house, enter a new area, or take, finish or hand in a quest, and the tracker moves on at once.
- Changed: **The addon rests below level 50.** One chat line says so, and nothing else runs. It starts by itself at level 50.

## 0.7.0

- New: **An intro for new players.** Choose who you are at level 60: Completionist, Raider, Dungeon Runner, Trailblazer or Set Collector. Then choose what comes first, and take a short tour if you like. It opens once on a new installation, and any time from **Settings > Home**, from **Filters**, or with `/aeg intro`.
- New: Your persona is remembered. **Filters** shows it, says when you changed something yourself, and has a way back. Updating changes none of your filters.
- New: The intro reminds you to open a flight map once on each continent.

## 0.6.0

- New: **Shopping list.** A tab with every item and all the gold your route needs: what is in your bank, what to buy or craft, and what you already carry. Each item says what it is for and which stop needs it. `/aeg shop` opens it.
- Changed: **Times are travel only.** Totals, the time left for a goal and the limit no longer include guesses for quests and dungeon runs. The time limit is now a travel limit. A dungeon shows a run time once three of your own runs are measured.
- Changed: At the auction house the tracker says how many to buy, and what to take from your bank.

## 0.5.1

- Changed: **Flight and boat times are known, not learned.** Flights use the right speed instead of a slightly high one with a flat boarding time, and boats and zeppelins include the 45 seconds or so that a round trip loses at the docks. Both now match times that others clocked. Only dungeon runs and rides are still measured.
- New: Flights are planned a fifth faster with the WoW Forever perk Frequent Flier.

## 0.5.0

- New: **The route learns your own times.** Dungeon runs, rides, flights and boats are measured, and after three of each they replace the built-in estimates. Breaks do not count, and one odd run changes little. The tracker and the Dungeon checklist say when a run time is yours.
- New: `/aeg times` lists what was measured. `/aeg times clear` forgets it.

## 0.4.2

- Fixed: The filter menu could not be closed with the mouse. A second click on its button, or a click anywhere else, now closes it. The time limit, the dungeon picker and Snooze do the same.

## 0.4.1

- New: **The tracker follows your steps.** Finished steps stay listed with a tick, the current one stands out, and the next one shows below it. The Route tab does the same for the current stop.
- Fixed: Entering a new zone in flight planned the route from the air, and asked for flights that are not possible from there. The route now waits until you land.
- Fixed: The filter menu repeated its headings, and text behind it showed through.
- Fixed: The hearthstone was not used when the game names the inn and not the town, such as Deepwater Tavern in Menethil Harbor.
- Fixed: Waiting at a dock or crossing the sea no longer brings back the walk to the dock.

## 0.4.0

- New: **Items to craft or buy.** The route has a stop at the auction house before the trip that needs them, such as Thorium Bars for the Scholomance key and Gromsblood for The Love Potion. Only items in your bags count.
- New: Quests that cost gold wait until you have it, and say how much.
- New: **One header on every screen.** Its title switches the goal or the dungeon, and filters are in one menu that stays open. A line says what is hidden.
- Changed: The settings gear is next to the close button. Snooze shows only on the Route tab.
- Changed: The addon says waypoint, not arrow.
- Fixed: **The hearthstone was never used** when the inn's place has another name than its flight point, such as Stormwind City. The Route tab says when the place of your inn is not known.
- Fixed: Some quests had no step for their objectives: the forge in Un'Goro Crater for the Scholomance key, Egg Freezing in Upper Blackrock Spire, and Into the Depths in the Temple of Atal'Hakkar.
- Fixed: Dungeon Set 2 stopped at the first materials.

## 0.3.0

- New: **Choose the goal that comes first from a table.** It shows quests done, quests in your log, time left and what is next for each goal. Sort by any column, or show only attunements, keys or dungeons.
- New: **Ready to enter.** The tracker, the route and the dungeon checklist say when you have every quest you can collect before a dungeon.
- New: One bar for the goal you put first: gold is handed in, blue is in your quest log.
- New: Snooze a stop for 1, 4, 8 or 24 hours, with Undo at the top of the route.
- Changed: The run sheet is now called **Dungeon checklist**. It opens at the dungeon stop you have open.
- Changed: Dungeon Set 2 is also named Tier 0.5.
- Removed: Skip. Stops you skipped before are back on the route.
- Fixed: Quests that start from a dropped item, such as General Drakkisath's Command, were shown at the person who takes them in. The step now says whom to kill, what to loot, and that you use the item to start the quest.
- Fixed: Riding a few yards could replace the current stop with one far away.

## 0.2.1

- New: **Themes.** Choose one under Settings, Appearance. Black is the default.
- Changed: The route and settings windows and the toast follow the opacity and size settings too.
- New: **Quests that come before another.** The route knows which quest must be handed in first, also where Attune does not say so, and adds missing ones.
- New: A loading cover shows while the first route is worked out.
- New: The numbered steps show the zone and coordinates of quest givers and flight masters.
- New: The route and settings windows remember their place and size.
- Changed: **Flight points.** At level 60, all flight points on a continent count as known until you open a flight map there.
- Changed: Small detours together cost at most 5 minutes before the next important stop.
- Fixed: **The route could not be planned** when Attune has no exact place for a quest giver.
- Fixed: The walk out of Riverglades was measured straight across the hills, which made the boat to Powderfuse Port look too good.
- Fixed: **Stops swapped places** when people stand near one another. The order you saw now stays unless another is clearly better.
- Fixed: The route sent you away from a person you stood next to, and back later.
- Fixed: The tracker appeared in the middle of the screen at login and then moved.
- Fixed: Show all was partly outside the window.
- Fixed: One person could appear as two stops.

## 0.2.0

- New: **Real quest places.** The route knows where a quest is taken, done and handed in. A quest accepted in Azshara and handed in in Darnassus is now planned that way.
- New: **Mixed steps.** The route does single steps of many quests on the way, not one quest after another.
- New: **Priorities.** Attunements come first, then dungeon quests, then raid quests. Quests inside a dungeon count as attunement when an attunement needs them.
- New: **Filters** on the Route tab: Attunements, Dungeon quests, Raid quests, and outside or inside dungeons only.
- New: **Quest log warning.** The tracker and the route tell you when the route needs more quests than your log holds.
- New: **Requirements.** Quests for the other faction are left out. Quests that need a level or a reputation wait, and the Route tab says what they need.
- Changed: With a nearly full quest log, the route collects for one dungeon at a time instead of running it twice.
- Changed: The hearthstone is kept for a trip that saves at least 5 minutes.
- Changed: A short visit into a dungeon no longer counts as a full run.
- Fixed: The route could keep an old stop far away when a better one was right next to you.
- Fixed: A long route was cut without saying so.
- New: The addon remembers where you handed a quest in.
- Quest places come from MetaForge, https://metaforge.app

## 0.1.1

- New: **Locations and goals.** The tracker and the route show coordinates and the dungeons that a stop is for.
- New: The tracker has a **map icon** that opens the full route.
- Changed: The route order is planned again after longer moves. Short moves refresh only the travel times.
- Fixed: **A new time limit seemed to do nothing.** It now shows at once, with the number of stops that fit.
- Fixed: **The game stuttered while a route was planned.** Planning now uses less time in each frame.
- Fixed: A failed update kept an old route without a message.

## 0.1.0

- New: **Route planner.** It orders your level 60 attunements, dungeons and raids from where you stand.
- New: **Tracker and route window.** They show numbered stops with the steps inside each stop.
- New: **Travel times.** They use your flight points, boats, zeppelins, hearthstone, teleports and their cooldowns.
- New: **Run sheet.** It lists what to collect and bring before a dungeon, and what to do inside.
- New: **Goals.** You can turn each dungeon and raid on or off.
- New: **Completed steps.** The Completed tab lists every finished step.
- New: **Skip, snooze, time limit and party needs.**
- New: **Arrow.** It works with TomTom, WaypointUI or the game's own waypoint.
- New: **Minimap button** and an option to open the window at login.
