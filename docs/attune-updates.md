# When Attune changes

Attune holds every chain this addon plans with, and it changes on its own schedule. The addon reads the chains while the game runs, so most updates need no work. These steps tell which ones do.

## Steps

1. Copy the new Attune folder to the test machine, for example to `build/attune-src`. Attune has no license: its files and everything made from them stay in `build/`.
2. Run `make intake ATTUNE=<folder>`. It takes about five minutes, because it plays whole routes. The report is also in `build/intake.txt`.
3. Do what the verdict asks, and run it again until it says NOTHING TO DO.
4. Read the lines under "Look at this yourself". They name changes in Attune's code, which the reader cannot compare.
5. Run `make accept ATTUNE=<folder>` and commit `tools/attune_accepted.json`. It holds the version number and the fingerprints of the files, nothing else.

After `make orders`, run `make real`. The search judges an order with plenty of room in the quest log, so the best one can do worse with a tight log. Compare each order with the shipped one: `PERSONA=dungeon luajit tests/tight.lua AttuneEndgame/Route "" prepared runs Horde`. When it does worse, try the others in `build/orders/try` for that persona and faction, and pack the chosen ones with `tools/build_orders.lua`. Do not raise the limits.

## Verdicts

| Verdict | What it means | What to do | New version of this addon |
|---|---|---|---|
| NOTHING TO DO | The chains can be read, every quest has a place, and the prepared orders still fit. | Accept it. | No |
| REBUILD DATA | A chain has a quest without a row, or without an exact place. | Add the quest to `tools/quest_ids.txt`, delete the old answers in `build/metaforge`, and run `python3 tools/build_quests.py`. Fill what the source lacks in its `LINKS`. | Yes |
| REBUILD ORDERS | 10 or more quests that a prepared order does not know were added, or the prepared order of the Completionist takes longer than planning without it. | Run `make orders`. | Yes |
| COMPARE FIRST | The copy of the accepted version is missing on this machine. | Run `make intake` and `make accept` on the accepted version, then on the new one. | No |
| NEEDS CODE | A chain is gone or has a new number, a level 60 dungeon or a raid has no goal, a step has an unknown type, or Attune's files have a new shape. | Change `Data/Instances.lua`, `Chains.lua` or `tools/read_attune.py`, with a test. | Yes |

The addon still works when a prepared order does not know a quest: the planner puts it where it fits. The limit of 10 comes from a measurement on 2026-12-24. An order without 5 of its quests took up to 3 % more travel, without 10 up to 7 %, without 20 up to 12 %, and without 40 up to 18 %.

## Limits

- Attune builds the chains of Dungeon Set 2 with code, so the reader does not see them. A change in `AttuneDungeonSet.lua` is named in the report and has to be read.
- Whole routes are played with the orders of the Completionist only. For the other personas the report counts the quests their orders lack.
- A verdict counts only for the code and data it was made with. After a change, run `make intake` again.

## Guardrail

G11 in `policy/guardrails.rego` blocks when `make real` last played an Attune that is not the accepted one. CI has no Attune and skips the rule. This is also how a new version gets noticed: the next install starts with `make real` on a fresh copy of the installed Attune.
