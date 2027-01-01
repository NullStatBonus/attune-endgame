# route-planning Specification

## Purpose
Order all open steps into one efficient route from the player's location, and keep it current.

## Requirements

### Requirement: One route through every enabled goal
The addon SHALL order the open steps of all enabled goals from the player's current place, grouping steps at the same place into one numbered stop, and SHALL respect the order each chain needs. The route SHALL be described as an estimate, not as a proven shortest path.

#### Scenario: Shared city
- **WHEN** two goals have quests in the same place
- **THEN** one stop holds both

#### Scenario: Prerequisites
- **WHEN** a dungeon step needs a quest from a city
- **THEN** the city stop comes first

### Requirement: A dungeon waits for its quests
The planner SHALL prefer to collect the quests and items that a dungeon run needs before it plans that run.

#### Scenario: Missing quest
- **WHEN** a quest for the dungeon can still be collected elsewhere
- **THEN** collecting it comes before the run unless the detour costs more than another visit

#### Scenario: Nearly full quest log
- **WHEN** the open quests do not fit in the log
- **THEN** quests are collected for one dungeon at a time

### Requirement: Attunements come first
With Attunements first, the planner SHALL serve attunement and key chains first, and then everything else as Fastest route does. Once no attunement or key is left, or nothing else is, the route SHALL be that of Fastest route. The next dungeons SHALL not be compared until then.

#### Scenario: Attuned
- **WHEN** the last attunement and key are done
- **THEN** the route goes on as Fastest route, and compares the next dungeons again

### Requirement: What counts as an attunement step
What a step is needed for SHALL decide, not where it happens. When a step serves several goals, the most important one counts. A less important stop SHALL come earlier only when all such detours since the last important stop cost at most 5 minutes together, or when it collects a quest for the dungeon that is entered next.

#### Scenario: Attunement inside a dungeon
- **WHEN** the chain for Onyxia's Lair needs a quest inside Blackrock Depths
- **THEN** that run is planned as attunement

#### Scenario: Dungeon quest on the way
- **WHEN** a dungeon quest is a minute from the way to an attunement step
- **THEN** it may be taken on the way

### Requirement: Steps of many quests are mixed
The planner SHALL order single steps, not whole quests: accept, objectives and hand-in of different quests MAY alternate when that saves travel.

#### Scenario: Two quests, two cities
- **WHEN** two quests start in one city and end in another
- **THEN** both are accepted before the journey

### Requirement: The quest log limit is respected
The planner SHALL count the quests in the log along the route, SHALL avoid going over the limit the game reports, and SHALL warn when the stops of the session still need more. The warning SHALL say how many quests to drop or hand in, and SHALL name the stop when it is a later one.

#### Scenario: Full log
- **WHEN** the log holds 40 of 40 quests, stop 1 gives another and nothing can be handed in
- **THEN** the tracker and the Route tab say how many quests to drop or hand in

### Requirement: A full quest log is cleared first
With Fastest route, when the next quest does not fit the quest log, the route SHALL lead to the carried quests that can be handed in for the least travel, with the work they still need. Quests done in one dungeon run SHALL share the price of the run. It SHALL do so until 2 places are free. The tracker and the Route tab SHALL say so.

#### Scenario: Making room
- **WHEN** the log is full, the next quest does not fit and a carried quest can be handed in
- **THEN** that hand-in comes first, and the tracker shows how full the log is

#### Scenario: Room again
- **WHEN** 2 places are free
- **THEN** the prepared order goes on and the notice is gone

### Requirement: Room before the door
With Fastest route, a dungeon SHALL be entered only with a free place for every quest that starts inside. A hand-in inside SHALL count only for a quest that waits for it. With fewer places the route SHALL make room first, and the Route tab SHALL say how many places, for which dungeon, and how many quests to drop would do the same. When nothing can be handed in, the dungeon SHALL stay and the warning SHALL say how many are too many. A player who is inside SHALL NOT be sent out.

#### Scenario: Three quests inside, two places
- **WHEN** 38 of 40 quests are in the log, three quests start in the next dungeon and one carried quest can be handed in
- **THEN** that hand-in comes first and the dungeon second

#### Scenario: Another run clears the log
- **WHEN** carried quests are done in one dungeon and the next one has no room
- **THEN** the dungeon that finishes them can come first

### Requirement: Quests the route does not need are named
While the quest log has fewer than 2 free places or is too full for the route, the Route tab SHALL offer the list of quests in the log that no goal on the route needs, those ready to hand in first. A quest of a goal that is turned off SHALL say so. The addon SHALL NOT drop a quest.

#### Scenario: Other quests in the log
- **WHEN** the log holds 39 of 40 quests and three of them are not on the route
- **THEN** a button shows those three by name

### Requirement: The player filters the route
The Route tab SHALL offer filters for attunements, dungeon quests and raid quests, and for quests inside or outside dungeons and raids. Inside only SHALL keep every step that such a run needs. The number of hidden steps SHALL be shown, with one action that removes the filters. An attunement that needs a hidden step SHALL be named.

#### Scenario: Outside only
- **WHEN** the player chooses outside only
- **THEN** no dungeon run is planned, and attunements that need one are listed under Waiting on

### Requirement: The route follows the player
The addon SHALL plan again when the player changes zone, moves more than 600 yards from the last planned place (at most every 30 seconds) or jumps more than 2000 yards. It SHALL also plan again when a quest, item, level, reputation, flight point or home inn changes, or when Attune marks a step of the current stop. After a move of 150 yards, or every minute, the travel times SHALL be refreshed for the same order.

#### Scenario: Move away
- **WHEN** the player rides 200 yards
- **THEN** the travel times change without a click

### Requirement: Planning stays out of the way
Changes that come in bursts SHALL cause at most one plan every 5 seconds. During combat, planning SHALL wait or stop where it is until combat ends, unless the player made the choice. A failed plan SHALL keep the last route and SHALL say so.

#### Scenario: Loot in combat
- **WHEN** bags change several times during combat
- **THEN** one plan runs after combat

### Requirement: Quests that come before another
A quest SHALL be planned only after every quest that must be handed in before it, also when Attune does not name that quest or has it in another chain. A missing quest SHALL be added to the route. A quest that only points to another SHALL be named in the step, not required.

A quest that starts from a dropped item SHALL be taken where the item drops, and the step SHALL say whom to kill when that is known, what to loot, that the item may not drop every time, and that using it starts the quest.

#### Scenario: Not offered yet
- **WHEN** Overmaster Pyron is not handed in
- **THEN** the route does not ask for Incendius!

### Requirement: An open stop at hand comes first
When the player stands at a person with an open step, that step SHALL come before the route leaves, whatever it is for. A quest whose turn is much later SHALL be taken as long as the quest log keeps the places needed up to and in the next dungeon, unless the whole route takes more than 5 minutes less without it. A hand-in SHALL never be passed. Another stop close by SHALL NOT lead the player past them. Quests of one person SHALL be at one place.

#### Scenario: Two camps
- **WHEN** the player stands next to a quest giver of a less important goal
- **THEN** that quest giver is the first stop

#### Scenario: No room before the next dungeon
- **WHEN** the quest log needs its last free place for the next dungeon
- **THEN** the route passes this person, and the tracker names them and says for which dungeon the room is

### Requirement: The current stop does not flicker
After a change that the player did not choose, the order the player saw SHALL stay unless another route is clearly better. After a player choice, the route SHALL be planned afresh.

#### Scenario: Small move
- **WHEN** another order saves only a little time
- **THEN** the current stop stays

#### Scenario: Restore a stop
- **WHEN** the player brings a stop back
- **THEN** the best order is used, whatever stop was current

#### Scenario: Almost there
- **WHEN** the current stop is less than a minute away, its quests fit the log, and a more important stop is further away
- **THEN** the current stop stays first

### Requirement: Planning does not freeze the game
Planning SHALL be split over frames, with about 2 milliseconds of work before it yields.

#### Scenario: Full plan
- **WHEN** all goals are open
- **THEN** the plan is finished over several frames

### Requirement: Items to craft or buy come before the trip
Items that a quest asks for and that are crafted, gathered or bought SHALL be a stop at an auction house, before the first visit to the place that needs them. The step SHALL show the count needed, the count in the bags and whether they are in the bank. Only items in the bags SHALL count. Gold that a quest costs SHALL be a condition that shows with its amount.

#### Scenario: Thorium Bars
- **WHEN** the Scholomance key chain is on the route and the player has no Thorium Bars
- **THEN** the auction house comes before the visit to the goblin who gives the mold

#### Scenario: Used at the forge
- **WHEN** the items were used for the quest
- **THEN** the route does not ask for them again

### Requirement: The least time from here decides
With Fastest route, the planner SHALL take the player's place, quest log, items and finished steps, and SHALL look for the order with the least travel, waiting and dungeon runs together. It SHALL go on from the best route it found before. It SHALL never return a route that costs more than the one it started from, and SHALL change the current stop only when that saves minutes.

#### Scenario: A quest giver on the way out
- **WHEN** the player stands at Light's Hope Chapel with an empty quest log
- **THEN** its quests come before a trip to another zone

### Requirement: Fastest route follows a prepared order
With Fastest route, the planner SHALL start from the order prepared for the player's faction and filters, and SHALL respect prerequisites, snoozes, a goal put first and the quest log limit. A step the prepared order does not know SHALL still be planned. Without a prepared order that fits, the live planner SHALL decide. A new prepared order SHALL replace an old one only when whole routes with a tight quest log need no more dungeon visits with it.

#### Scenario: Much is done already
- **WHEN** the player has done many steps in another order
- **THEN** nearby stops count more than the prepared order

#### Scenario: One trip instead of two
- **WHEN** a pickup in Stormwind belongs to the Burning Steppes, and the prepared order visits the Burning Steppes before and after it
- **THEN** Stormwind comes first, unless the current stop, a goal put first or a full quest log is in the way

#### Scenario: Set Collector
- **WHEN** the player follows only the Dungeon Set 2 chain and keys
- **THEN** the live planner orders the route

#### Scenario: An order that is shorter only on paper
- **WHEN** a new order has less travel with plenty of room in the quest log, and more dungeon visits with a nearly full one
- **THEN** it is not used

### Requirement: A missing reputation can be earned on the route
When a quest waits for a reputation, the Route tab SHALL say how much is missing, from the game's own number, and how many quests wait. Where the addon knows a way to earn it, a click SHALL show what helps, and another SHALL put it on the route as a stop. It SHALL never be added by itself, and the player SHALL be able to take it off. The stop SHALL end when the standing is reached. No time and no number of kills SHALL be given.

#### Scenario: Asked for
- **WHEN** the player clicks "Add to my route" for Timbermaw Hold
- **THEN** a stop in Felwood says how much reputation is left to earn

#### Scenario: Reached
- **WHEN** the player becomes Neutral with Timbermaw Hold
- **THEN** the stop is gone and the quests that waited are planned

### Requirement: The best next dungeon is compared
With no goal put first and a prepared order, the planner SHALL play the rest of the route once for each dungeon that can come next and SHALL compare them with the score of the order the player chose. What leads already SHALL stay unless another is clearly better. The work SHALL be spread over many frames and SHALL wait during a fight.

#### Scenario: One visit less
- **WHEN** a hand-in outside opens more work in a dungeon that could be entered at once
- **THEN** the hand-in comes first and the dungeon is entered once

### Requirement: The player can choose the next dungeon
The player SHALL be able to put another possible dungeon next. The choice SHALL hold until the player has left that dungeon alive, and SHALL end when that dungeon is not possible any more.

#### Scenario: A way back to the body
- **WHEN** the player dies in the chosen dungeon and stands outside as a ghost
- **THEN** the choice stays

### Requirement: A dungeon is finished before it is left
With **Fastest route**, everything open in a dungeon SHALL be planned in the same visit while the quest log has room.

#### Scenario: Two quests start inside
- **WHEN** the prepared order puts a stop outside between two quests that are both open inside
- **THEN** both are planned in one visit

### Requirement: Wings are runs of their own
A dungeon with wings SHALL be planned as one run for each wing, with the entrance of that wing. The wings SHALL count separately when dungeon visits are compared, and SHALL have their own checklist and keys. In goals and settings the dungeon SHALL stay one entry. A step whose wing is not known SHALL keep the whole dungeon.

#### Scenario: A quest through two wings
- **WHEN** a quest starts and ends in Dire Maul North and its item is in Dire Maul West
- **THEN** the route goes to the North, to the West, and back to the North

#### Scenario: The key drops in another wing
- **WHEN** the Crescent Key is not in the player's bags and Dire Maul East still has work
- **THEN** East is planned before the West and the North, and the player can still choose those

### Requirement: The halves of Blackrock Spire are two runs
Lower and Upper Blackrock Spire SHALL be separate runs. The route SHALL put another stop between them when one is open, unless the player chooses the other half. Inside, the half SHALL be the one the route led to, until something is done in the other.

#### Scenario: Quests for both halves
- **WHEN** both halves have open quests and other stops are open too
- **THEN** the route does not go from one half straight into the other

### Requirement: An item to use is fetched from the bank
When a quest in the log needs an item that it gave to the player, and the item is in the bank and not in the bags, the route SHALL plan a stop at the bank before the step that needs it. An item that is in neither SHALL have no stop.

#### Scenario: In the bank
- **WHEN** the player has A Taste of Flame and the Altered Black Dragonflight Molt is in the bank
- **THEN** a stop at the bank comes before Blackrock Depths

### Requirement: Complete dungeons
With Complete dungeons, a dungeon SHALL wait while a step for it can be done outside. The same SHALL hold for the dungeon of a goal put first, also for steps of other goals. A step that is snoozed, hidden, or out of reach SHALL not hold it up, nor SHALL a quest to accept when fewer than 5 places are free in the quest log, nor SHALL anything while the player is inside.

#### Scenario: A quest outside
- **WHEN** the prepared order enters a dungeon before a quest for it is taken outside
- **THEN** the quest is taken first

### Requirement: Dungeons are compared fairly
Another dungeon SHALL be compared from the prepared order, not only from the route that was made around the dungeon that leads now. When it wins, the route SHALL be the one that was compared.

#### Scenario: The first choice was not the best
- **WHEN** a dungeon leads and another one makes the whole route clearly shorter
- **THEN** the other one leads

### Requirement: The route says why it comes back
When the route needs another run of the dungeon that is the current stop, the tracker SHALL say after which step the player returns. The details window SHALL also name the quests for that run.

#### Scenario: A quest that opens later
- **WHEN** a quest for the dungeon starts only after a hand-in outside
- **THEN** the tracker names that hand-in before the player enters

### Requirement: The route finishes the player's zone
When the route leaves the player's zone and comes back to it, it SHALL be compared with one that first finishes what is open in that zone and what opens there, and the one with less time SHALL win. A quest from there SHALL be taken for that only when the quest log keeps the places needed up to and in the next dungeon, or when it is done and handed in inside the zone. The zone of a quest place SHALL be that of its own map.

#### Scenario: A chain in the zone
- **WHEN** the player is in Azshara, a chain of quests goes on there, and the prepared order has a dungeon on another continent in between
- **THEN** the chain comes first, and the dungeon after it

#### Scenario: The way leads somewhere else already
- **WHEN** the tracker led to another zone and the player is in a zone with such a chain
- **THEN** the chain comes first when that is better by more than 5 minutes

### Requirement: Each order has its own score
With Fastest route, the route with the least time SHALL win: travel, waiting and the time inside dungeons. A dungeon SHALL count with the time the player's own runs took, or its usual time before there are any. With Complete dungeons, the route with the fewest dungeon runs SHALL win, and time SHALL decide between routes with as many. The same score SHALL order the stops and choose the next dungeon.

#### Scenario: A short dungeon
- **WHEN** one run more in a short dungeon saves more travel than the run takes
- **THEN** Fastest route takes it, and Complete dungeons does not

### Requirement: Two priorities together
With Complete dungeons then attunements, a plan SHALL never have more dungeon runs for the sake of attunements. Between plans with as few runs, an hour until the last attunement or key is done SHALL count as much as an hour in all, so that the player is not sent back and forth for a few minutes. With Attunements then complete dungeons, attunements and keys SHALL come first, and a dungeon SHALL still wait for its quests.

#### Scenario: As few runs
- **WHEN** two plans need as many dungeon runs, and one gets the player attuned much earlier for a little more travel
- **THEN** that one is taken
