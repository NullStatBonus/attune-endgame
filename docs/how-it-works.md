# How Attune Endgame works

Be ready before you enter. Finish more quests in each run. Avoid coming back.

## Your way through

```mermaid
flowchart TD
    A["<b>1. Choose</b><br/>your goals and what comes first"] --> B["<b>2. Get ready on the way</b><br/>collect the quests and items for a dungeon,<br/>in an order that saves travel"]
    B --> C{"<b>3. Ready to enter?</b><br/>quests, items, keys,<br/>room in your quest log"}
    C -->|Not yet| D["The addon says what is missing.<br/>You decide"]
    D -->|Get it| B
    D -->|Go in anyway| E
    C -->|Yes| E["<b>4. Run the dungeon</b><br/>finish as many quests as you can in one go"]
    E --> F["<b>5. Hand in</b><br/>what is close now, the rest when you pass by"]
    F --> G{"<b>6. Which dungeon next?</b><br/>the one that leaves you<br/>the fewest runs and the least travel"}
    G -->|"The best one, or the one you choose"| B
    G -->|Nothing left| H(["Prepared"])
```

When you accept or hand in a quest, or travel far, the route is planned again. You always see the one step to do now.

## How it picks the next dungeon

It plays the rest of your route for each dungeon that could come next. A run takes far longer than a ride, so one run fewer is worth up to 90 minutes of travel. An example:

```mermaid
flowchart LR
    S(["You leave a dungeon"]) --> A["<b>Next: dungeon A</b><br/>6 runs left<br/>3 hours of travel"]
    S --> B["<b>Next: dungeon B</b><br/>5 runs left<br/>4 hours of travel"]
    A --> X["1 run more"]
    B --> Y["<b>B is suggested</b><br/>saves a whole run<br/>for 1 hour of travel"]
```

- The wings of Dire Maul, the two sides of Stratholme, and Lower and Upper Blackrock Spire count as runs of their own.
- Without the Crescent Key, Dire Maul East comes before the other wings: the key drops there.
- The suggestion is the best route found, not a promise that no better one exists.

## When it works differently

| You | The addon |
|---|---|
| put a goal first | leads to that goal and does not compare dungeons |
| play as the Raider | plans attunements and keys first and does not compare dungeons until they are done. Then it takes the fastest route |
| play as the Set Collector | plans step by step and does not compare dungeons |
| choose another dungeon | leads there until you leave it. The choice also ends when that dungeon becomes the suggestion itself or cannot come next any more |
| have a full quest log | looks for quests to hand in or finish before the dungeon, and tells you when there is still too little room |
| are in a fight or on a flight | usually waits with a new plan until it is over |
