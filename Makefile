CT ?= ct
.PHONY: test test-lua test-ct test-intake intake accept plan screens screen stage check guard real orders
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
# The window tests and the virtual player are most of the work: they are dealt out over several files, so that several run at once.
# The virtual player has 8 tests, so 8 files: ct test fails a file without a test.
# tests/ct_head.lua does that, and limits the simulated time of each test.
# At level 11 every case loads the client for 3 to 7 seconds, and ct test stops a file after 300. With 12 parts the longest takes about 170 on the CI runner (#150).
PARTS ?= 12
HEAD = grep -v '^--' tests/ct_head.lua | tr '\n' ' '
test-ct: stage
	@rm -rf build/ct; mkdir -p build/ct
	@for f in tests/ct/test_*.lua; do n=$$(basename $$f .lua); parts=1; case $$n in test_ui) parts=$(PARTS);; test_player) parts=8;; esac; \
		for i in $$(seq 1 $$parts); do { $(HEAD) | sed "s/PARTS/$$parts/g; s/PART/$$i/g"; echo; tail -n +2 $$f; } > build/ct/$$n"_"$$i.lua; done; done
	@"$(CT)" test build/stage/AttuneEndgame --tests build/ct --client both $(if $(CTJOBS),-j $(CTJOBS))
plan: stage
	@set -e; p=plans/attuneendgame.yaml; "$(CT)" validate $$p --strict --addon-src AttuneEndgame; "$(CT)" compile $$p -o build/attuneendgame.ct; \
		"$(CT)" replay-flow $$p; "$(CT)" lines $$p --addon-src AttuneEndgame --strict; "$(CT)" offline $$p --addons build/stage --client both
# Draws every screen into build/screens/index.html for a visual check.
screens: stage
	@"$(CT)" test build/stage/AttuneEndgame --tests tests/render --client forever --render build/screens
# The same for one file on one client: make screen FILE=test_guide CLIENT=era
CLIENT ?= forever
screen: stage
	@rm -rf build/one; mkdir -p build/one; cp tests/render/$(FILE).lua build/one/
	@"$(CT)" test build/stage/AttuneEndgame --tests build/one --client $(CLIENT) --render build/screens-$(CLIENT)
# Plays whole routes on the chains of an installed Attune, read as text: make real ATTUNE=<folder>. Run it before every install.
real:
	@mkdir -p build; rm -f build/real.json; python3 -I tools/read_attune.py "$(ATTUNE)" build/real.lua > build/read.log
	@python3 tools/guard_facts.py stamp "$(ATTUNE)" > build/real.next && luajit tests/real.lua && luajit tests/tight.lua AttuneEndgame/Route "" prepared runs && PERSONA=dungeon luajit tests/tight.lua AttuneEndgame/Route "" prepared runs && mv build/real.next build/real.json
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
