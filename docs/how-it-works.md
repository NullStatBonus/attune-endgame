# How Attune Endgame works

The addon turns what you still have to do into one next step, and starts over whenever something changes.

## From your quests to the next step

```mermaid
flowchart TD
    A["<b>Attune</b><br/>quest and attunement chains"] --> D
    B["<b>The game</b><br/>quest log, bags, reputation,<br/>where you are, flight points"] --> D
    C["<b>Your choices</b><br/>goals, filters, snoozed stops"] --> D
    D["<b>1. What is open?</b><br/>steps whose earlier steps are done"] --> E["<b>2. How do you get there?</b><br/>ride, fly, boat, tram, portal, hearthstone"]
    E --> F{"<b>3. Which order?</b>"}
    F -->|Shortest route| G["Follow the prepared order,<br/>do what is close by first"]
    F -->|Attunements first| H["Attunements, then dungeon quests,<br/>then raid quests, with short detours"]
    G --> I{"Room in the quest log for<br/>every quest inside the next dungeon?"}
    I -->|No| J["Make room first where possible: hand in on the way,<br/>or run a dungeon that finishes quests"]
    I -->|Yes| L["<b>Your route</b>"]
    J --> L
    H --> L
    L -.->|Shortest route, in the background| K["<b>4. Which dungeon next?</b><br/>compare them, or take the one you chose"]
    K -.->|another one leads| G
    L --> M["Route tab<br/>next dungeon, hand-ins, the stops ahead"]
    L --> N["Tracker and waypoint<br/>the one step to do now"]
    L --> O["Dungeon checklist<br/>and shopping list"]
    M --> P(["You do something, or something changes"])
    N --> P
    O --> P
    P -->|plan again| D
```

- A goal you put first comes before the others. The dungeons are not compared then.
- When no prepared order fits, the route is planned step by step from where you are, also without comparing dungeons.
- When room in the quest log cannot be made, the dungeon stays on the route and the addon tells you how many places are missing.

## How the next dungeon is chosen

This happens with **Shortest route**, in the background and never during a fight.

```mermaid
flowchart TD
    A["Every dungeon on your route"] --> B["Try it as the next one, in two ways:<br/>go there as soon as you can,<br/>or do everything outside for it first"]
    B --> C["Plan the rest of the route to the end"]
    C --> D{"Does it lead there first, finish as much<br/>and fit the quest log as well<br/>as the usual route?"}
    D -->|No| E["Leave this way out"]
    D -->|Yes| F["Count dungeon visits and travel.<br/>One visit counts as much as 90 minutes of travel"]
    F --> G{"Clearly better than<br/>what leads now?"}
    G -->|No| H["Keep the current one"]
    G -->|Yes| I["It becomes the best next dungeon"]
    H --> J{"Did you choose another?"}
    I --> J
    J -->|No| K["The route leads to the best one"]
    J -->|Yes| L["The route leads to yours,<br/>until you leave that dungeon"]
```

Your choice also ends when that dungeon becomes the best one or cannot come next any more, when you put a goal first, and when you switch to **Attunements first**.

## When it plans again

- You accept or hand in a quest, finish a step of your current stop, or your items or reputation change.
- You ride far, arrive somewhere by flight or teleport, or enter or leave a dungeon.
- You change a goal, a filter or a setting that affects the route, snooze a stop, or choose a dungeon.

During a fight or a flight it usually waits. Your own changes count at once in a fight, and in a flight when the addon knows where you will land.
