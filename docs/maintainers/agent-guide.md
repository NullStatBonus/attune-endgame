# Attune Endgame focused checks

## A way to a place that is hard to find

Ways are in `ways` of `tools/guide.json`. `tools/build_guide.py` explains the format and writes `Data/Guide.lua`.

- Start on open ground where the player arrives: from the flight master, the road or the border of the zone. The step to another zone is made by the addon.
- Give every turn outside a measured point and one short sentence with a landmark. Record them with `/aeg way <note>` while walking.
- Where the game gives no position, name what the player sees. They tick it.
- Add `true` to a point that lies right above or below an earlier one, such as a door over the path or a landing under a bridge. Otherwise it is ticked too early.
- Name the source of each point, and in `check` what nobody has confirmed in the game.
- The map of the Eastern Plaguelands differs between Era and Forever. Say which client a point there is from.
- `make guard` limits the points without a position (`blind_limit`). Lower the limit when you measure one.

## One tracker case

Use Bash in a disposable checkout on the test machine. Set `CT_BIN` to the pinned toolkit executable.
Use the current `test-ct` recipe as the authority. This example stages the invented Attune fixture
and keeps the simulation limit from `tests/ct_head.lua`. Set both partition values to 1
so the name filter can find the selected test. Change the file and name together.

```bash
(
  set -euo pipefail
  make stage
  mkdir -p build/focus-tracker
  {
    grep -v '^--' tests/ct_head.lua | tr '\n' ' ' | sed 's/PARTS/1/g; s/PART/1/g'
    echo
    tail -n +2 tests/ct/test_ui.lua
  } > build/focus-tracker/test_ui.lua
  "${CT_BIN:?}" test build/stage/AttuneEndgame --tests build/focus-tracker --client both --name "the tracker shows the current step in words"
)
```

Expect one result on Era and one on Forever. Zero matches, one missing client or an error
leaves the check incomplete. Use `make test-lua` for route logic and `make test-intake` for intake
changes when those are the smallest applicable checks. Keep the complete check at code completion.
Keep the separate `make real` requirement before every install. Never commit real Attune data.

A new step inside a dungeon gets its place in `inside` of `tools/guide.json`: the order in which the player meets the steps from the entrance on. `make real` reports a step without a place, and one that comes before what it needs.
