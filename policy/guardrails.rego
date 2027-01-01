# Guardrails: each lesson from building and playtesting, as a rule on the facts of tools/guard_facts.py.
# deny blocks. Run with: make guard. Tests: conftest verify --policy policy
package main

import rego.v1

# G0: a missing or misshapen fact blocks, so that no rule passes on nothing.
shape := {
	"toc": "object", "lua_files": "array", "changelog_top": "string", "change": "object", "pins": "array",
	"private": "array", "copied": "array", "game_calls": "object", "names": "array", "credits": "array", "quests": "object", "guide": "object",
	"settings": "object", "tests": "array", "planner": "object", "real": "string", "attune": "string",
}

deny contains msg if {
	some key, type in shape
	type_name(object.get(input, key, null)) != type
	msg := sprintf("G0: fact %s is missing or is not an %s. Fix tools/guard_facts.py.", [key, type])
}

deny contains msg if {
	some path in [["quests", "rows"], ["guide", "gaps"], ["guide", "crossed"], ["planner", "cold", "stretch"], ["planner", "warm", "stretch"], ["planner", "warm", "total"], ["change", "files"], ["toc", "Vanilla", "files"], ["toc", "Camelot", "files"]]
	object.get(input, path, null) == null
	msg := sprintf("G0: fact %s is missing. Fix tools/guard_facts.py.", [concat(".", path)])
}

# G1: places. The route once sent the player to accept a quest and knew nothing of the hand-in in another city (#11).
deny contains msg if {
	some id in input.quests.wanted
	not input.quests.rows[id]
	msg := sprintf("G1: quest %s has no row in Data/Quests.lua. Run tools/build_quests.py.", [id])
}

deny contains msg if {
	some id, row in input.quests.rows
	object.get(row, "give", false) != true
	msg := sprintf("G1: quest %s has no hand-in place. Find it, or the route ends in the wrong city.", [id])
}

deny contains "G1: Data/Quests.lua was edited by hand. Change tools/build_quests.py and run it." if {
	object.get(input.quests, "untouched", false) != true
}

# G12: a step without words is no guide (#118). Every quest has a text, and every piece of work says what to do and where.
deny contains msg if {
	some gap in input.guide.gaps
	msg := sprintf("G12: the guide has a gap: %s. Fill it in tools/guide.json, from a source.", [gap])
}

deny contains msg if {
	some id in input.guide.crossed
	msg := sprintf("G12: quest %s waits for a quest of the other faction. Correct AFTER in tools/build_quests.py.", [id])
}

# A point of a way without a position is only a sentence (#156). There may be fewer, never more: lower the number when you measure one.
blind_limit := 23

deny contains msg if {
	object.get(input.guide, "blind", blind_limit + 1) > blind_limit
	msg := sprintf("G12: more than %d points of the ways have no position. Measure them with /aeg way.", [blind_limit])
}

deny contains "G12: Data/Guide.lua is not what tools/guide.json says. Run tools/build_guide.py." if {
	object.get(input.guide, "current", false) != true
}

# G2: planning must not freeze the game (#8). Instructions between two pauses, and for a whole plan with a kept network.
stretch_limit := {"cold": 100000, "warm": 100000}

deny contains msg if {
	some round, limit in stretch_limit
	input.planner[round].stretch > limit
	msg := sprintf("G2: %d instructions between two pauses in a %s plan. The limit is %d. Add a pause.", [input.planner[round].stretch, round, limit])
}

deny contains msg if {
	input.planner.warm.total > 10000000
	msg := sprintf("G2: a plan costs %v instructions. The limit is 10000000.", [input.planner.warm.total])
}

# G10: invented data hides what Attune's own rows do. Version 0.2.0 could not plan at all because of five rows (#18).
deny contains msg if {
	not input.real in {"passed", "no Attune in CI"}
	msg := sprintf("G10: whole routes on the installed Attune: %v. Run: make real ATTUNE=<folder>.", [input.real])
}

# G11: Attune changes on its own schedule. A version is installed next to this addon only after make intake found nothing to do (#43).
deny contains msg if {
	not input.attune in {"accepted", "no Attune in CI"}
	msg := sprintf("G11: the Attune that make real played: %v. Run: make intake ATTUNE=<folder>, then make accept ATTUNE=<folder>.", [input.attune])
}

# G3: a lesson stays learned only while its test exists. Never remove a line to get a green run.
lessons := {
	"#169 steps inside follow the way through the dungeon": "inside a dungeon the steps come in the order the player meets them",
	"#178 a place counts in the zone of its map": "a place near a border counts in the zone its quest names",
	"#173 a quest back to its giver still has its work": "Elven Legends is taken first, done in the library of Dire Maul, and only then handed in",
	"#116 the two halves of Blackrock Spire are two runs": "Lower and Upper Blackrock Spire are two runs, with something else between them",
	"#116 the half is the one the route led to": "inside Blackrock Spire the half is the one the route led to, until the other one moves on",
	"#118 a step says what to do, where and for what": "a step says whom, where, how and for which quest",
	"#125 one line is one action, each with its own waypoint": "each action outside has its own waypoint",
	"#153 changing zones is a step of its own": "a next step in another zone starts with going to that zone",
	"#155 the way up starts at the ramp": "the way up to The Shapers Terrace starts at the ramp, also from below the door",
	"#158 nothing inside before the door": "the way up to The Shapers Terrace starts at the ramp, also from below the door",
	"#152 a quest that the game hides": "a quest that the game can hide says what to do",
	"#125 the way to a hidden door is shown": "a door that is hard to find has its way shown point by point",
	"#147 the first dungeon does not defend itself": "the dungeon that leads is compared fairly with the others",
	"#147 complete means every quest that can be had": "Complete enters a dungeon only with every quest that can be had, and a goal put first does so too",
	"#147 a second run is announced": "a dungeon says when and why the route comes back to it",
	"#140 the macro follows the step": "the target macro follows the current step, and marks who it is about",
	"#121 words for every quest, and nobody waits for the other faction": "the guide has words for every quest, and no quest waits for one of the other faction",
	"#119 an item in the bank is fetched first": "an item to use is taken from the bank before the trip, and only while it lies there",
	"#119 the tracker asks for the item in the bank": "an item in the bank is a step, and Mother Smolderweb is done with her poison",
	"#120 the checklist names every item": "the checklist says what to bring, what to collect after accepting, and what the quests give",
	"#103 zones are left by their crossings": "ways on foot lead through the crossings of the zones",
	"#102 no ride over the mountains to the Burning Steppes": "nobody rides over the mountains from Stormwind to the Burning Steppes",
	"#101 another flight is named while it lasts": "on another flight the tracker says where it goes, and what follows after landing",
	"#93 one answer to ready to enter": "a goal is as ready as the checklist of its run",
	"#32 every open dungeon has an entrance": "every open dungeon with quests has an entrance, and one that is not confirmed says so",
	"#32 a summon teaches no entrance": "the first visit teaches an entrance that is not confirmed, and a summon does not",
	"#68 the tracker always shows progress": "the tracker always shows how far the next dungeon is",
	"#66 a closed tracker stays closed and can come back": "the tracker closes with its button, stays closed, and comes back from the route window",
	"#64 the parts of the tracker stay apart": "the tracker keeps the stop, its steps and what comes next apart",
	"#15 a reputation is only earned when asked for": "a reputation the player wants to earn is a stop of its own, and opens what waits for it",
	"#15 the number is the game's own": "a missing reputation says what helps, and becomes a stop when the player wants it",
	"#61 a specialization is not the whole trade": "a blacksmith gets the two quests Attune leaves out, and the chain waits for them",
	"#61 the skill comes from the game": "the skill in a profession is read from the game",
	"#60 not everyone is offered every quest": "a quest for a trade the player does not have is left out, with its kill and its item",
	"#60 a learned trade counts at once": "a quest for a trade is there only for those who have it",
	"#58 only the rank of a target marks it": "only quests with an elite target outside are marked, not deliveries, materials or a place near an elite",
	"#58 told one stop ahead": "a stop that needs others says so, one stop ahead, and not in a group",
	"#56 any dungeon can be prepared": "any open dungeon can be prepared, with what is missing first",
	"#56 only what the next visit needs": "one way of an either-or and only the next visit are asked for",
	"#56 not attuned is not ready": "an attunement holds the player up, a key that one in the group can have does not",
	"#54 the right flight is done at takeoff": "the right flight is ticked at takeoff",
	"#54 another flight changes the directions": "another flight than the planned one leads on from where it lands",
	"#71 a reload keeps the planned flight": "the planned flight stays ticked after a reload in the air",
	"#71 a wrong flight is no finished step": "another flight than the planned one leads on from where it lands",
	"#54 an older plan does not win": "a plan from before the takeoff does not give the way on",
	"#54 a reload in the air forgets nothing": "a flight is followed after a reload, and an unknown or missed one says nothing",
	"#3 known times are not measured again": "flights and ships take as long as others clocked them",
	"#3 one odd run changes little": "own times replace the estimate after three runs, and one odd run changes little",
	"#3 breaks are not play": "a run goes on after a death or a reload, and breaks do not count",
	"#7 a new time limit shows at once": "a time limit shows at once, also in combat",
	"#9 the tracker names place and dungeon": "tracker and route name the place and the dungeon, and Route opens the route",
	"#11 accept, objectives and hand-in are separate places": "a quest with one step in Attune is accepted, done and handed in at three places",
	"#11 steps of many quests are mixed": "steps of different quests are mixed when that saves travel",
	"#11 the need decides the priority, not the place": "an attunement step inside a dungeon still counts as attunement",
	"#11 attunement, then dungeon, then raid": "attunements come before dungeon quests that are out of the way",
	"#11 a real hand-in beats the data": "a learned hand-in replaces the data",
	"#12 the warning has the right numbers": "the quest log warning counts as the game does, and goes away",
	"#12 the quest log limit": "the quest log limit is counted along the route",
	"#32 quests are done where their text says": "quests are done where their own text says, not where they are taken",
	"#32 no made-up stop for a delivery": "a delivery has no stop between taking and handing in",
	"#32 known spots replace the middle of a zone": "an item, a kill or a talk with only a zone gets the known spot",
	"#32 a stop at hand is not left": "a current stop within a minute is not left for a more important one further away",
	"#52 one trip, not two": "a pickup in a city comes before the zone where it is handed in",
	"#52 no way over a mountain": "the only way on foot between north and south is through Blackrock Mountain",
	"#53 nothing for a raid that is not open": "a quest that only serves a raid that is not open is left out, with all that leads to it",
	"#53 almost there means stay": "a new stop near the way does not push out one that is almost reached",
	"#53 one version of a quest": "of two versions of a quest only the one that was taken is wanted",
	"#32 one person is one stop": "talking to someone who also gives the quest is one stop",
	"#73 room before the door": "a dungeon is entered with room for every quest that starts inside",
	"#74 nobody rides over mountains": "nobody rides over the mountains around Mount Hyjal and Winterspring",
	"#73 the next dungeon saves a visit": "the next dungeon is the one that saves a visit",
	"#73 a dungeon is finished before leaving": "nobody leaves a dungeon with something open there",
	"#141 nobody walks past a quest giver": "nobody walks past the people of Light's Hope Chapel",
	"#142 the order is a first guess": "a prepared order is followed, and whoever stands at an open stop does it first",
	"#73 the player can choose another dungeon": "the Route tab names the next dungeon, and another can be chosen",
	"#73 a choice does not lead out of a dungeon": "a chosen dungeon does not lead out of the one the player is in",
	"#73 comparing survives new teleports": "a comparison survives a teleport that comes in between",
	"#77 a window fits the screen": "a window never grows larger than the screen",
	"#78 the minimap button is for the tracker": "the minimap button shows and hides the tracker, and can be hidden",
	"#80 the door tells the wing": "the door tells which wing the player is in",
	"#80 a wing is a run of its own": "a step in a dungeon with wings belongs to one wing, with its own door",
	"#73 hand-ins come before the next dungeon": "the box says where to hand in first, and what waits",
	"#73 a portal leads up to Darnassus": "a portal leads from Rut'theran Village up to Darnassus",
	"#42 a full log is cleared first": "a full quest log is cleared first, until two places are free",
	"#42 the quests to drop are named": "the quests in the log that the route does not need are named",
	"#42 the limit comes from the game": "making room is announced with the numbers of the game",
	"#13 faction, level and reputation": "quests wait for level, reputation and the right faction",
	"#14 filters": "outside only and inside only",
	"#17 a full log must not cause more dungeon runs": "a nearly full log collects for one dungeon at a time",
	"#17 never away from where the player stands": "the current stop is dropped when the best stop is right here",
	"#17 no run before quests of other chains": "quests of another chain wait for the same run",
	"#17 the hearthstone is kept for the big saving": "a teleport is kept for a leg that is worth its cooldown",
	"#18 a row of Attune without a spot": "a quest giver without a spot does not stop the plan",
	"#19 controls stay inside the window": "filters and the other controls stay inside the window",
	"#20 quests that come before another": "a quest waits for the quest that must be handed in before it",
	"#38 low characters are left alone": "below level 50 nothing starts, and level 50 wakes the addon",
	"#36 the deed ticks the step": "a step is ticked by the deed itself, not by the next plan",
	"#37 a prepared order is followed": "a prepared order is followed, and whoever stands at an open stop does it first",
	"#39 one visit for a shared kill": "a kill that more goals need than the order names is still done on the same visit",
	"#39 prepared orders are whole": "every prepared order is whole: known kinds, no quest handed in before it is taken",
	"#39 a level step hides no quests": "a level in the middle of a chain hides nothing before it",
	"#36 a plan under way keeps new ticks": "a tick made while a plan is looking is kept",
	"#36 arriving is noticed": "riding up to a place counts as arriving within seconds",
	"#34 an update keeps the player's filters": "the intro opens once for someone new, and never after an update",
	"#34 tips are not covered": "the tips of the tour lie on top of the windows",
	"#34 the player's own filters win": "a persona is remembered, and a filter the player changes wins",
	"#22 quests from a drop": "a quest from a drop is taken where the item drops, not from the one who takes it in",
	"#22 a drop is killed, looted and used": "a quest from a drop says kill, loot and use",
	"#28 menus close with the mouse": "a menu closes on its button and on a click outside",
	"#27 one trip is followed": "one trip is followed from start to end, also at the dock and at sea",
	"#27 nothing is planned from the air": "nothing is planned from the air, and the tracker shows which step is done and which is next",
	"#10 no guessed times": "shown times are travel alone, never a guess for quests or runs",
	"#4 the whole shopping list": "the shopping list says what to buy, where it is, and what it is for",
	"#26 items before the trip": "crafted and bought items get a stop at the auction house before the trip that needs them",
	"#26 the bank is not enough": "items to craft or buy are named with what is in the bags, and the bank is not enough",
	"#25 the hearthstone finds its inn": "the hearthstone finds its inn also when the name is not the flight point's",
	"#25 an unknown inn is explained": "a hearthstone with an unknown inn is explained, and standing there teaches it",
	"#24 one calm header on every screen": "the header card is on every screen, with the cog by the close button",
	"#23 the checklist skips ways not taken": "the checklist skips ways not taken and finds quests that goals share",
	"#23 say when a dungeon can be entered": "a dungeon says ready to enter once its quests are collected",
	"#20 no flip at the edge of the detour limit": "the stop on the way does not drop out at the edge of the detour limit",
	"#20 no circle of quests": "quests that wait for one another do not stop the plan",
	"#20 near people keep their order": "people near one another do not swap places",
	"#20 the old order stays possible": "the order seen before never strands a stop or overfills the log",
	"#20 the stop right here comes first": "an open stop right here comes before the way to another",
	"#20 the tracker does not flip": "the tracker does not flip between the walk and the task",
	"#20 a loading cover until the route is ready": "a loading cover shows until the first route is ready",
	"#19 steps say where a person is": "numbered steps say where a person is",
	"#17 no shortcut through Riverglades": "Theramore to the Blasted Lands goes by Booty Bay, not Gadgetzan",
	"#19 windows keep their place": "windows come back where they were after a reload",
	"#19 every window follows Appearance": "every window follows the appearance settings and the theme",
	"#17 a full log hands in first": "a full log hands in before it accepts, and a short talk quest needs a free place",
	"#17 windows never stop inside a plan": "windows may ask for times while a plan is under way",
	"#17 a dungeon quest ends in its dungeon": "a dungeon quest without a known hand-in ends in the dungeon",
}

deny contains msg if {
	some lesson, test in lessons
	not test in input.tests
	msg := sprintf("G3: the test for lesson %q is gone: %q", [lesson, test])
}

# G4: plain Lua stays plain, so it can be tested without the game.
plain := {"Travel.lua", "Chains.lua", "Route.lua", "Shorten.lua", "Data/Quests.lua", "Data/Travel.lua", "Data/Walks.lua", "Data/Instances.lua", "Data/Guide.lua"}

deny contains msg if {
	some path in plain
	calls := object.get(input.game_calls, path, ["file not found"])
	count(calls) > 0
	msg := sprintf("G4: %s calls the game: %s. Use Adapter.lua.", [path, concat(", ", calls)])
}

# G5: the repository is public. No private details, no character names outside the adapter.
deny contains msg if {
	some path in input.private
	msg := sprintf("G5: %s holds a home path or an email address. Remove it.", [path])
}

deny contains msg if {
	some path in input.names
	path != "Adapter.lua"
	msg := sprintf("G5: %s reads a character name. Only Adapter.lua may.", [path])
}

# G6: other people's work. Nothing from Attune, and a visible credit for the quest places.
deny contains msg if {
	some path in input.copied
	msg := sprintf("G6: %s looks like a copy of Attune's data. Attune has no license.", [path])
}

deny contains msg if {
	some path in ["THIRD_PARTY.md", "README.md", "docs/listing.md", "AttuneEndgame/Settings.lua"]
	not path in input.credits
	msg := sprintf("G6: %s does not credit metaforge.app for the quest places.", [path])
}

# G7: both workflows declare the same CheckThat commit and version.
valid_checkthat_pins if {
	is_array(input.pins)
	count(input.pins) == 2
	some ci in input.pins
	ci.file == "ci.yml"
	some release in input.pins
	release.file == "release.yml"
	ci.sha == release.sha
	ci.version == release.version
	is_string(ci.sha)
	regex.match(`^[0-9a-f]{40}$`, ci.sha)
	is_string(ci.version)
	regex.match(`^[0-9]+\.[0-9]+\.[0-9]+$`, ci.version)
}

deny contains "G7: ci.yml and release.yml must each pin CheckThat once with the same full commit SHA and # vX.Y.Z comment." if not valid_checkthat_pins

# G8: both clients load the same files, and every file is loaded.
deny contains "G8: the two TOC files list different files or versions." if input.toc.Vanilla != input.toc.Camelot

deny contains msg if {
	some path in input.lua_files
	not path in input.toc.Camelot.files
	msg := sprintf("G8: %s is in no TOC file.", [path])
}

# G9: what the player gets is written down.
addon_changed if {
	some path in input.change.files
	startswith(path, "AttuneEndgame/")
}

deny contains msg if {
	addon_changed
	some path in ["CHANGELOG.md", "openspec/specs/"]
	not touched(path)
	msg := sprintf("G9: the addon changed, %s did not.", [path])
}

touched(prefix) if {
	some path in input.change.files
	startswith(path, prefix)
}

deny contains msg if {
	addon_changed
	input.change.base_version == input.toc.Camelot.version
	msg := sprintf("G9: the addon changed, and its version is still %s.", [input.change.base_version])
}

deny contains msg if {
	input.changelog_top != input.toc.Camelot.version
	msg := sprintf("G9: the newest changelog entry is %s, the version is %s.", [input.changelog_top, input.toc.Camelot.version])
}

deny contains msg if {
	some key, documented in input.settings
	documented != true
	msg := sprintf("G9: setting %s is not in docs/commands.md.", [key])
}
