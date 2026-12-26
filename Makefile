CT ?= ct
.PHONY: test test-lua test-ct test-intake intake accept plan screens stage check guard real orders
test: test-lua test-ct test-intake
test-lua:
	@luajit tests/run.lua
# Invented versions of Attune, and the verdict that make intake must give.
test-intake:
	@python3 tests/intake_test.py
# The addon depends on Attune, so an invented stand-in is staged next to it.
stage:
	@rm -rf build/stage; mkdir -p build/stage; cp -R AttuneEndgame tests/stub/Attune build/stage/
	@{ echo 'local fixture = (function()'; cat tests/fixture.lua; echo 'end)()'; echo 'Attune_Data, AttuneLang, Attune_DB = fixture.data, fixture.lang, Attune_DB or { toons = {} }'; } > build/stage/Attune/Attune.lua
# The window tests are most of the work: they are dealt out over PARTS files, each with every PARTS-th test, so that several run at once.
PARTS ?= 6
test-ct: stage
	@rm -rf build/ct; mkdir -p build/ct; cp tests/ct/*.lua build/ct/; rm build/ct/test_ui.lua
	@for i in $$(seq 1 $(PARTS)); do sed "1s/.*/local ct = ...; do local all, n = ct, 0; ct = setmetatable({ test = function(...) n = n + 1; if n % $(PARTS) == $$i % $(PARTS) then return all.test(...) end end }, { __index = all }) end/" tests/ct/test_ui.lua > build/ct/test_ui_$$i.lua; done
	@"$(CT)" test build/stage/AttuneEndgame --tests build/ct --client both $(if $(CTJOBS),-j $(CTJOBS))
plan: stage
	@set -e; p=plans/attuneendgame.yaml; "$(CT)" validate $$p --strict --addon-src AttuneEndgame; "$(CT)" compile $$p -o build/attuneendgame.ct; \
		"$(CT)" replay-flow $$p; "$(CT)" lines $$p --addon-src AttuneEndgame --strict; "$(CT)" offline $$p --addons build/stage --client both
# Draws every screen into build/screens/index.html for a visual check.
screens: stage
	@"$(CT)" test build/stage/AttuneEndgame --tests tests/render --client forever --render build/screens
# Plays whole routes on the chains of an installed Attune, read as text: make real ATTUNE=<folder>. Run it before every install.
real:
	@mkdir -p build; rm -f build/real.json; python3 -I tools/read_attune.py "$(ATTUNE)" build/real.lua > build/read.log
	@python3 tools/guard_facts.py stamp "$(ATTUNE)" > build/real.next && luajit tests/real.lua && luajit tests/tight.lua AttuneEndgame/Route "" prepared runs && mv build/real.next build/real.json
# What a new version of Attune means for this addon, and recording it once there is nothing to do. See docs/attune-updates.md.
intake:
	@python3 tools/intake.py check "$(ATTUNE)"
accept:
	@python3 tools/intake.py accept "$(ATTUNE)"
# Searches the prepared orders again and replaces AttuneEndgame/Data/Orders.lua: make orders SECS=120 JOBS=4. Run make real first and after.
orders:
	@SECS="$(SECS)" JOBS="$(JOBS)" bash tools/orders/search.sh
# The lessons learned, as Rego rules. Needs conftest and luajit.
guard:
	@mkdir -p build; python3 tools/guard_facts.py > build/guard-facts.json
	@conftest verify --policy policy --quiet && conftest test build/guard-facts.json --policy policy
check:
	@mkdir -p build; for c in Vanilla Camelot; do sed -n '/^Libs/,$$p' AttuneEndgame/AttuneEndgame_$$c.toc > build/$$c.files; done
	@diff build/Vanilla.files build/Camelot.files && echo "ok  both TOCs list the same files"
