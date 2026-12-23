# Changelog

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
