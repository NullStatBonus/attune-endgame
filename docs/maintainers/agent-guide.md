# Attune Endgame focused checks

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
