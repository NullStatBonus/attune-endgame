# Attune Endgame

- Document each piece of work in a GitHub issue, and link its commits.
- All checks: `make check test plan CT=<checkthat>/tools/ct`. Run them on the test machine, not on the author's computer. `make screens` draws every screen for a visual check.
- Copy nothing from Attune into this repository, tests included. It has no license. `tests/fixture.lua` is invented data in the same shape.
- Only `Adapter.lua` and the frame code in `UI.lua` call the game. `Travel`, `Chains` and `Route` stay plain Lua.
- New files go in both TOC files in the same order. Player text is `L["a whole English sentence"]`.
- Resolve LibThatThat with `ns.LTTProvider(minor, ...)` where it is used, and handle `nil, reason`.
- This addon has a minimap button, on purpose. Keep the switch that hides it.
- Never log or report a character name.
- Change `README.md`, `docs/commands.md` and `CHANGELOG.md` with the behavior they describe.

## OpenSpec

- `openspec/specs/` states what the addon does today. Start a change of behavior in `openspec/changes/`, and archive it with the code, version and changelog in one commit.
- Check with `openspec validate --specs --strict`.

## CheckThat

CheckThat integration: doc 11, checkthat 1.8.0, api 5, plan 6, offline 9, ctx 10

- Pin CI and release to the newest published CheckThat release, by full commit SHA with the version in a comment.
- All calls are in `AttuneEndgame/CheckThat.lua`. The core plan is `plans/attuneendgame.yaml`. Change a plan together with the log line, fact or entry it matches. Never reuse a step id.
