# tracker Specification

## Purpose
Show the one thing to do now on the screen, with what comes after it.

## Requirements

### Requirement: The current instruction is most prominent
The tracker SHALL show one instruction to do now as the most prominent line. It SHALL also show the current stop with its place, coordinates when they are exact, and the travel time to it, and what comes next. No line SHALL have a number in front, and no step a picture. What a stop is for SHALL only be said when it is more than the goal at the top.

#### Scenario: Several steps
- **WHEN** the way to the stop has four steps
- **THEN** the first is shown large, the second below it, then "2 more steps", then the stop

### Requirement: The tracker opens the full route
The tracker SHALL have a "Route" button that opens the Route tab.

#### Scenario: Open the route
- **WHEN** the player clicks "Route"
- **THEN** the route window opens on the Route tab

### Requirement: Every state has a sentence
While the first route is worked out, the tracker and the route window SHALL show a loading cover for at most 15 seconds. The tracker SHALL not appear before the game has its final scale. The tracker SHALL explain a finished route, a failed update, unreadable Attune data, unknown flight points, and a time limit with no room left, each with a next action.

#### Scenario: Time is up
- **WHEN** no stop fits the time limit
- **THEN** the tracker says so and offers one more hour

### Requirement: The tracker can be placed and hidden
The player SHALL be able to show, hide, move, lock, scale and dim the tracker, and reset its place. The place SHALL stay on screen when the scale changes.

#### Scenario: Locked
- **WHEN** the tracker is locked
- **THEN** dragging does not move it

### Requirement: A toast tells when the next stop changes
When enabled, a short notice SHALL name the new next stop. It SHALL go to the shared notices of LibThatThat, and to a toast of the addon's own only when the library is too old for them. A muted notice SHALL NOT show in another way. It SHALL NOT appear in combat.

#### Scenario: In combat
- **WHEN** the next stop changes during combat
- **THEN** no notice appears

#### Scenario: Muted
- **WHEN** the player muted this addon in Shared notices and the next stop changes
- **THEN** nothing shows

### Requirement: One trip is followed from start to end
The tracker SHALL follow the instructions of the current stop. The tracker SHALL count finished steps on one line, the current step SHALL stand out, and the next one SHALL show below it. The Route tab SHALL show each finished step of the current stop with a tick. The route SHALL NOT be planned from a point in the air. At a dock or at sea the crossing SHALL stay the current step.

#### Scenario: Flying over another zone
- **WHEN** the player enters a new zone during a flight
- **THEN** the current step stays

#### Scenario: One of two tasks done
- **WHEN** the player finishes one of two tasks at a stop
- **THEN** the tracker says "1 step done" and the other one stands out

### Requirement: Stops that need others say so
A dungeon or raid stop SHALL say "Needs a group", and an outdoor stop with an elite target "Elite: bring help", on the tracker and the Route tab. When the next stop is a dungeon, a raid or such a target, the tracker SHALL say so one stop ahead. The tracker SHALL show these notes at one place below its progress bar, and not while the player is in a group. Only the known rank of a target SHALL make it elite. The addon SHALL never say that a step can be done alone.

#### Scenario: Dungeon ahead
- **WHEN** the next stop is Blackrock Depths and the player is alone
- **THEN** the tracker says "Next stop needs a group"

#### Scenario: On the way to a dungeon
- **WHEN** the current stop is a dungeon and the player is alone
- **THEN** the tracker says "Needs a group"

#### Scenario: Group found
- **WHEN** the player joins a group
- **THEN** the note is gone, and the Route tab keeps its mark

### Requirement: The chosen flight is followed
The addon SHALL read which flight the player chooses, and remember it across a reload. The flight of the trip SHALL be ticked at takeoff, and the next instruction SHALL be the current one. Any other flight SHALL tick nothing; when its place is known, the route SHALL be planned at once from where it lands, and the current step SHALL say where the player is flying. Landing SHALL be noticed when it happens.

#### Scenario: The planned flight
- **WHEN** the player takes the flight of the trip
- **THEN** it is ticked at takeoff and the next instruction is the current one

#### Scenario: Another flight
- **WHEN** the trip flies to Morgan's Vigil and the player flies to Stormwind
- **THEN** no step is ticked, the current step says "Flying to Stormwind", and the way on from there follows below it

### Requirement: The deed ticks the step
A step SHALL be ticked when the player does it, before the route is planned again. An open flight map SHALL end the walk to the flight master. Talking to the person of the stop, or opening the auction house there, SHALL end the walk to it, also when the known place is a little off. A new zone or subzone, and a check every few seconds, SHALL notice an arrival by distance.

#### Scenario: Flight master
- **WHEN** the player opens the flight map at the flight master of the trip
- **THEN** the current step says where to fly

#### Scenario: Another person
- **WHEN** the player talks to someone who is not the person of the stop, away from it
- **THEN** the current step stays

#### Scenario: Walked off
- **WHEN** the player closes the flight map and walks 60 yards away
- **THEN** the walk to the flight master is the current step again

### Requirement: The tracker keeps its parts apart
The tracker SHALL show the way to the current stop as a rail of dots: finished steps, the current one on a gold band, the next one, how many more, and the stop at its end. Once the player is there, the tasks of the stop SHALL take the place of the way. A thin line SHALL separate the rail from the progress above it. A status message SHALL have no line and no dots.

#### Scenario: Several steps done
- **WHEN** three steps of the stop are done
- **THEN** one line says "3 steps done" above the current step

#### Scenario: In the dungeon
- **WHEN** the player is in the dungeon of the current stop
- **THEN** the rail shows its tasks, and not the way there

### Requirement: The tracker can be closed
The tracker SHALL have LibThatThat's standard close button. Closing SHALL turn the setting "Show the tracker" off, so it stays closed after a reload. The route and the waypoint SHALL go on. While the tracker is off, the Route tab SHALL offer "Show tracker".

#### Scenario: Closed and brought back
- **WHEN** the player closes the tracker, reloads, and clicks "Show tracker" on the Route tab
- **THEN** the tracker is hidden until that click, and then shown

### Requirement: The route can be paused
The tracker SHALL have a pause button in its title bar. While paused, the addon SHALL recommend no stop: the tracker SHALL say that the route is paused, and there SHALL be no waypoint to the route and no notice. Quests and loot SHALL still be ticked off. The pause SHALL stay after a reload, until the player presses "Play". The route SHALL then be planned from where the player is.

#### Scenario: A detour
- **WHEN** the player pauses, goes somewhere else and presses Play
- **THEN** the waypoint is gone until then, and the route goes on from the new place

#### Scenario: Reload
- **WHEN** the player reloads while paused
- **THEN** the route is still paused

### Requirement: The player says which part of a dungeon they run
On entering Blackrock Spire, the tracker SHALL ask which half the player is running. In Dire Maul and Stratholme it SHALL ask only when the door did not tell the wing. The part the route is here for SHALL be marked. The answer SHALL decide the steps and the run time, SHALL stay after a reload or a death, and SHALL be asked for again on the next visit. The player SHALL be able to change it inside.

#### Scenario: The other half
- **WHEN** the route led to Lower Blackrock Spire and the player answers Upper
- **THEN** the current run has the steps of the upper half only

#### Scenario: No answer yet
- **WHEN** the player has not answered
- **THEN** the route goes on with the half it led to, until something is done in the other one

#### Scenario: Tracker hidden
- **WHEN** the tracker is minimized or hidden in dungeons
- **THEN** the question is still shown

### Requirement: Steps inside follow the way through the dungeon
Inside a dungeon, the tracker, the route window and the Dungeon checklist SHALL list the steps in the order in which the player meets them from the entrance on, for each wing and each half of Blackrock Spire. A step SHALL come after what it needs there.

#### Scenario: Two quests along the way
- **WHEN** the steps of two quests alternate on the way through
- **THEN** they are listed as they are met, not quest by quest

### Requirement: The current step inside follows the player
The current step inside a dungeon SHALL be the first open one after the last step done on this run. Open steps before it SHALL be marked as behind the player, and SHALL become current once nothing is left ahead. A step that still waits for another one SHALL NOT be passed on to.

#### Scenario: Another way
- **WHEN** a boss further in is defeated first
- **THEN** the step after it is current, and the tracker says how many steps lie behind the player

#### Scenario: Nothing left ahead
- **WHEN** only steps behind the player are open
- **THEN** the first of them is current

### Requirement: The player can make room for quests nearby
Before the route leaves quests beside the player for want of room, the tracker SHALL offer to clean up when the quest log holds quests that are not for a dungeon or raid and do not lead to one. The list SHALL show what can be handed in first, and how far each quest is. The addon SHALL never drop a quest. What the player keeps with "Not now" SHALL NOT be asked about again.

#### Scenario: Quests that can go
- **WHEN** 3 quests nearby do not fit and 2 quests in the log lead to no dungeon
- **THEN** the tracker says both numbers and offers to clean up

#### Scenario: Nothing can go
- **WHEN** every quest in the log is for a dungeon or leads to one
- **THEN** nothing is asked, and the tracker says why the quests nearby can wait

### Requirement: The tracker can make room in dungeons
A setting SHALL choose what the tracker does in dungeons and raids: show, which is the default, minimize or hide. Minimized, it SHALL show only the dungeon and how many steps are done, and a click SHALL switch between that and the whole tracker. Hidden, the minimap button and "Show tracker" on the Route tab SHALL bring it back. Outside, the tracker SHALL be as before.

#### Scenario: Minimized in a dungeon
- **WHEN** the setting is minimize and the player enters a dungeon
- **THEN** only the small bar is shown, and the whole tracker is back when the player leaves

#### Scenario: Opened inside
- **WHEN** the player opens the tracker inside
- **THEN** it stays open until they leave, and is small or hidden again on the next visit

#### Scenario: Closed by the player
- **WHEN** the player closed the tracker and goes in and out of a dungeon
- **THEN** it stays closed

### Requirement: The tracker always shows progress
While the route has a stop to show, the title of the tracker SHALL be a goal in its color, with a progress bar, the quests done of all, those in the log, and whether it is ready. It SHALL be the goal the player put first, or else the next dungeon or raid on the route. When that dungeon is no goal itself, it SHALL be the goal of that run, and without a dungeon the goal of the first stop. A goal without quests SHALL be passed over. Only a goal put first SHALL have "Clear".

#### Scenario: No goal first
- **WHEN** no goal is put first and the next dungeon is Blackrock Depths
- **THEN** the title is "Blackrock Depths", above the bar

### Requirement: The current step says where and for what
Inside a dungeon and at a place of work, the tracker SHALL say below the current step where it is done and for which quest. When the item to use is in neither the bags nor the bank, the step SHALL say so.

#### Scenario: The item is missing
- **WHEN** the current step needs an item that the player does not have
- **THEN** the step names the item and says that it is not in the bags or the bank

### Requirement: One line is one action
Every line of a step SHALL be one action, and SHALL name the person or enemy it is about. An action SHALL be ticked by a defeated boss, an item in the bags, a quest in the log or a line of the quest log that proves it. For any other action the tracker SHALL offer "Done", and the details window SHALL offer "Done" and "Not done". Kills and ticks inside a dungeon SHALL be forgotten when the run ends.

#### Scenario: A kill, then a use
- **WHEN** a step needs Bael'Gar killed and an item used on his body
- **THEN** the kill is the current step first, and using the item follows once he is dead or the player clicks "Done"

### Requirement: The details window tells everything about a step
A right-click on the tracker SHALL open a window with the current step: where, how, what to have, every action, whom to hand in to, the whole quest, and what completes the step. Opened from the tracker it SHALL follow the tracker, and opened from a step of the Route tab it SHALL keep that step. It SHALL not open on top of the route window until the player drags it. A left-click on the tracker SHALL open the route.

#### Scenario: What completes it
- **WHEN** the game does not report an action, such as opening a door
- **THEN** the window says so, and says to click "Done"

### Requirement: Entering a dungeon is a step
At the door of a dungeon or raid the current step SHALL be to enter it. The steps inside SHALL become current only when the game says that the player is in it, or when the player clicks "Done". Inside, the way to the door SHALL be over, however the player got in.

#### Scenario: At the door
- **WHEN** the player arrives at the door of The Shapers Terrace
- **THEN** the current step is "Enter The Shapers Terrace", and the first step inside follows once they are in

### Requirement: The tracker goes on by itself
When the game reports what a step asks for, the tracker SHALL go to the next step without a click, and its waypoint SHALL lead to where that step is done. Being in a zone SHALL never complete a step of a quest.

#### Scenario: A quest is accepted
- **WHEN** the player accepts the quest of the current step
- **THEN** the next action is shown within a few seconds
