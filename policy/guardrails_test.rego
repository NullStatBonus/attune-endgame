package main

import rego.v1

sha := "22eb337744103bb9e85887bdba2968ce393ac448"

toc := {"version": "2.0.0", "files": ["Route.lua"]}

good := {
	"toc": {"Vanilla": toc, "Camelot": toc}, "lua_files": ["Route.lua"], "changelog_top": "2.0.0",
	"change": {"files": ["AttuneEndgame/Route.lua", "CHANGELOG.md", "openspec/specs/route-planning/spec.md"], "base_version": "1.0.0"},
	"pins": [{"file": "ci.yml", "sha": sha, "version": "1.8.0"}, {"file": "release.yml", "sha": sha, "version": "1.8.0"}],
	"private": [], "copied": [], "names": ["Adapter.lua"],
	"game_calls": {path: [] | some path in plain},
	"credits": ["THIRD_PARTY.md", "README.md", "docs/listing.md", "AttuneEndgame/Settings.lua"],
	"quests": {"wanted": ["1"], "rows": {"1": {"take": true, "give": true}}, "untouched": true},
	"guide": {"gaps": [], "crossed": [], "current": true, "blind": 69},
	"settings": {"toast": true}, "tests": [test | some test in lessons],
	"real": "passed",
	"attune": "accepted",
	"planner": {"cold": {"total": 1, "stretch": 1}, "warm": {"total": 1, "stretch": 1}},
}

test_good_passes if count(deny) == 0 with input as good

test_empty_blocks if count(deny) >= count(shape) with input as {}

test_every_missing_or_wrong_fact_blocks if {
	every key, _ in shape {
		count(deny) > 0 with input as object.remove(good, [key])
		count(deny) > 0 with input as object.union(good, {key: null})
		count(deny) > 0 with input as object.union(good, {key: 7})
	}
}

test_g7_rejects_missing_or_malformed_pin_fields if {
	every key in ["file", "sha", "version"] {
		every i, pin in good.pins {
			other := 1 - i
			every bad in [object.remove(pin, [key]), object.union(pin, {key: null}), object.union(pin, {key: 7})] {
				not valid_checkthat_pins with input as {"pins": [bad, good.pins[other]]}
			}
		}
		every value in [null, 7] {
			pins := [object.union(pin, {key: value}) | some pin in good.pins]
			not valid_checkthat_pins with input as {"pins": pins}
		}
	}
}

# Each change breaks one rule. The rule's id must come up.
broken := [
	["G1", {"quests": {"wanted": ["1", "2"]}}],
	["G1", {"quests": {"rows": {"1": {"give": false}}}}],
	["G12", {"guide": {"gaps": ["quest 1: no text"]}}],
	["G12", {"guide": {"crossed": ["1"]}}],
	["G12", {"guide": {"current": false}}],
	["G12", {"guide": {"blind": 70}}],
	["G1", {"quests": {"untouched": false}}],
	["G2", {"planner": {"warm": {"stretch": 100001}}}],
	["G2", {"planner": {"cold": {"stretch": 100001}}}],
	["G2", {"planner": {"warm": {"total": 10000001}}}],
	["G3", {"tests": ["outside only and inside only"]}],
	["G4", {"game_calls": {"Route.lua": ["GetTime"]}}],
	["G5", {"private": ["README.md"]}],
	["G5", {"names": ["Log.lua"]}],
	["G6", {"copied": ["AttuneEndgame/Data/Quests.lua"]}],
	["G6", {"credits": ["README.md"]}],
	["G7", {"pins": []}],
	["G7", {"pins": [{"file": "ci.yml", "sha": "main", "version": "1.8.0"}, {"file": "release.yml", "sha": "main", "version": "1.8.0"}]}],
	["G7", {"pins": [{"file": "ci.yml", "sha": sha, "version": "1.8.0"}, {"file": "release.yml", "sha": replace(sha, "2", "3"), "version": "1.8.0"}]}],
	["G7", {"pins": [good.pins[0], good.pins[0]]}],
	["G7", {"pins": array.concat(good.pins, [good.pins[1]])}],
	["G7", {"pins": [good.pins[0], {"file": "release.yml", "sha": sha, "version": "1.9.0"}]}],
	["G7", {"pins": [{"file": "ci.yml", "sha": sha, "version": ""}, {"file": "release.yml", "sha": sha, "version": ""}]}],
	["G8", {"toc": {"Vanilla": {"files": []}}}],
	["G8", {"lua_files": ["New.lua"]}],
	["G9", {"change": {"files": ["AttuneEndgame/Route.lua", "CHANGELOG.md"]}}],
	["G9", {"change": {"base_version": "2.0.0"}}],
	["G10", {"real": "not run for this planner"}],
	["G11", {"attune": "version 2-1 is not the accepted one"}],
	["G11", {"attune": "not known"}],
	["G9", {"changelog_top": "1.0.0"}],
	["G9", {"settings": {"toast": false}}],
]

test_each_rule_blocks if {
	every case in broken {
		found := deny with input as object.union(good, case[1])
		some msg in found
		startswith(msg, case[0])
	}
}
