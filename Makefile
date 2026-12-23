CT ?= ct
.PHONY: test test-lua test-ct plan screens stage check guard
test: test-lua test-ct
test-lua:
	@luajit tests/run.lua
# The addon depends on Attune, so an invented stand-in is staged next to it.
stage:
	@rm -rf build/stage; mkdir -p build/stage; cp -R AttuneEndgame tests/stub/Attune build/stage/
	@{ echo 'local fixture = (function()'; cat tests/fixture.lua; echo 'end)()'; echo 'Attune_Data, AttuneLang, Attune_DB = fixture.data, fixture.lang, Attune_DB or { toons = {} }'; } > build/stage/Attune/Attune.lua
test-ct: stage
	@"$(CT)" test build/stage/AttuneEndgame --tests tests/ct --client both
plan: stage
	@set -e; p=plans/attuneendgame.yaml; "$(CT)" validate $$p --strict --addon-src AttuneEndgame; "$(CT)" compile $$p -o build/attuneendgame.ct; \
		"$(CT)" replay-flow $$p; "$(CT)" lines $$p --addon-src AttuneEndgame --strict; "$(CT)" offline $$p --addons build/stage --client both
# Draws every screen into build/screens/index.html for a visual check.
screens: stage
	@"$(CT)" test build/stage/AttuneEndgame --tests tests/render --client forever --render build/screens
# The lessons learned, as Rego rules. Needs conftest and luajit.
guard:
	@mkdir -p build; python3 tools/guard_facts.py > build/guard-facts.json
	@conftest verify --policy policy --quiet && conftest test build/guard-facts.json --policy policy
check:
	@mkdir -p build; for c in Vanilla Camelot; do sed -n '/^Libs/,$$p' AttuneEndgame/AttuneEndgame_$$c.toc > build/$$c.files; done
	@diff build/Vanilla.files build/Camelot.files && echo "ok  both TOCs list the same files"
