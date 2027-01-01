#!/usr/bin/env python3
"""Builds AttuneEndgame/Data/Guide.lua from tools/guide.json: what to do for each quest and step, where and with what.

guide.json is written by hand, in our own words, from the quest audit of 2026-12-29 (#117). Nothing in it comes from Attune.
  quests  text: the whole quest in a few sentences. visits: how many runs it takes, when more than one.
          bring: { item, count, when, from }. when is now (before the run), or later (after taking the quest). group: one set for the group.
          tools: what the quest hands out, or an earlier one, and the player has to use. makes: what it turns into. hand: needed until the hand-in, also when the quest is ready.
          check: what no source confirmed. sources: where the facts were looked up. These two are not shipped.
  steps   "Kind:id" of a step: what (one action), where (inside the zone or dungeon), how (what to know for it), quests (which ones it is for).
          parts: the same for each action, when there is more than one. any: in any order. quest: taking or handing in the quest itself.
          People and enemies stand in braces: {Bael'Gar}. npc: their exact names, when the line only names a group.
          at: the point of an action outside, [map, x, y].
          What proves that a part is done: goal (words in a line of the quest log, without no), boss (its encounters), item and count, or taken (a quest). Else the player ticks it.
          use: the item that the quest hands out is needed here.
  ways    How to reach a door that is hard to find, by key of the dungeon or of the place. from: one list of points for each side.
          A point is [map, x, y, what to do there]. Map 0: the game has no point there, so only the words lead on.
          true after that: it lies right above or below an earlier point, so it only counts once all points before it are done.
          Measure them with /aeg way while walking.
  inside  The steps inside each dungeon or wing, in the order the player meets them from the entrance on. "Kind:id#n" places part n and those after it.
          What is found all over stands where it begins.
Use: python3 tools/build_guide.py [--gaps]   (--gaps only lists what is missing)
"""
import hashlib, json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
KINDS = ("Work", "Item", "Kill", "Interact", "Click", "Pick Up", "Turn In", "Quest")
WHEN = ("now", "later")


def rows():
    """The quests of Data/Quests.lua: { id: the rest of the line }."""
    text = (ROOT / "AttuneEndgame" / "Data" / "Quests.lua").read_text()
    return dict(re.findall(r"^    \[(\d+)\] = \{(.*)\},$", text, re.M))


# One line is one action (#125): "Kill him, then loot the safe" are two parts.
NAME = re.compile(r"\{(.*?)\}")
WHO = re.compile(r"^(?:Kill|Talk to|Lead|Defend|Fight|Target)\b")
SEVERAL = re.compile(r", |\. |\bthen\b|\band (?:kill|loot|use|click|take|talk|open|pick|find|bring)\b", re.I)


def names(p):
    """The exact names a macro can target."""
    return p.get("npc") or NAME.findall(p.get("what", ""))


def gaps(guide, quests):
    """What the player would not be told: quests without a text, and work without what and where."""
    steps, out = guide["steps"], []
    told = {str(q) for k, s in steps.items() if k.split(":")[0] in ("Item", "Kill", "Click", "Interact") for q in s["quests"]}
    for q, row in quests.items():
        if not guide["quests"].get(q, {}).get("text"):
            out.append("quest %s: no text" % q)
        work = steps.get("Work:" + q)
        spots = [re.search(k + r' = (\{[^}]*\}|"[^"]*")', row) for k in ("take", "give")]
        if "work =" not in row and all(spots) and spots[0][1] == spots[1][1] and not any(int(q) in s["quests"] for k, s in steps.items() if k != "Work:" + q):
            out.append("quest %s: taken and handed in by the same person, and nothing says what happens in between" % q)
        if "work =" in row and not work and q not in told:
            out.append("quest %s: no words for its work" % q)
    for k, s in steps.items():
        if k.split(":")[0] in ("Pick Up", "Turn In") and any(p.get("quest") for p in s.get("parts", [])[:-1]):
            out.append("step %s: ends with the quest itself, so nothing can come after it" % k)
        for p in s.get("parts", [s]):
            if len("# Attune Endgame\n/cleartarget") + sum(len("\n/tar [noexists] ") + len(n) for n in names(p)) > 255:
                out.append("step %s: too many names for one macro" % k)
            if k.split(":")[0] in ("Work", "Item", "Kill", "Interact", "Click") and not (p.get("what") and (p.get("where") or p.get("at")) and s["quests"]):
                out.append("step %s: what, where or its quest is missing" % k)
            if WHO.search(p.get("what", "")) and not names(p):
                out.append("step %s: nobody is named in %r" % (k, p["what"]))
            if SEVERAL.search(NAME.sub("", p.get("what", "")).replace(", ,", "").replace(",  or", " or").replace(",  and", " and").replace(" ,", " ").replace(", such as", "")):
                out.append("step %s: more than one action in %r" % (k, p["what"]))
    return sorted(out)


def check(guide, quests):
    for k, s in guide["steps"].items():
        assert k.split(":")[0] in KINDS and k.split(":")[1].isdigit(), k
        for p in s.get("parts", [s]):
            assert p.get("what") or p.get("where") or p.get("how") or p.get("quest"), k
        assert "parts" not in s or len(s["parts"]) > 1 or s["parts"][0].get("what"), k
        for q in s["quests"]:
            assert str(q) in quests, "%s is for %s, which Data/Quests.lua lacks" % (k, q)
            assert "at" not in p or len(p["at"]) == 3, k
    for k, w in guide.get("ways", {}).items():
        assert w["sources"] and w["from"], k
        for way in w["from"]:
            assert all((len(point) == 4 or point[4:] == [True] and point[0]) and point[3] for point in way) and (len(w["from"]) == 1 or any(point[0] for point in way)), k
    for k, row in guide.get("inside", {}).items():
        assert len(row) == len(set(row)), k
        for s in row:
            assert s.split(":")[0] in KINDS, "%s: %s" % (k, s)
    for q, r in guide["quests"].items():
        for b in r.get("bring", []):
            assert b["when"] in WHEN and b["count"] > 0 and b["from"], q


def text(v):
    assert "\n" not in v and "|" not in v, v
    return json.dumps(v, ensure_ascii=False)


def load():
    return json.loads((ROOT / "tools" / "guide.json").read_text())


def fields(p):
    out = ["%s = %s" % (f, text(p[f])) for f in ("what", "where", "how", "goal", "no") if p.get(f)]
    if names(p):
        out.append("npc = { %s }" % ", ".join(map(text, names(p))))
    out += ["%s = { %s }" % (f, ", ".join("%g" % v for v in p[f])) for f in ("boss", "at") if p.get(f)]
    return out + ["%s = %d" % (f, p[f]) for f in ("item", "count", "taken") if p.get(f)] + ["%s = true" % f for f in ("use", "any") if p.get(f)]


def made(guide):
    """The whole text of Data/Guide.lua."""
    about, steps = [], []
    for q, r in sorted(guide["quests"].items(), key=lambda x: int(x[0])):
        parts = ["text = " + text(r["text"])]
        if r.get("visits", 1) > 1:
            parts.append("visits = %d" % r["visits"])
        if r.get("tools"):
            parts.append("tools = { %s }" % ", ".join("{ %s }" % ", ".join([str(t["item"])] + ([str(t.get("makes", 0))] if t.get("makes") or t.get("hand") else []) + (["true"] if t.get("hand") else [])) for t in r["tools"]))
        if r.get("bring"):
            parts.append("bring = { %s }" % ", ".join("{ %d, %d, %s, %s%s }" % (b["item"], b["count"], text(b["when"]), text(b["from"]), ", true" if b.get("group") else "") for b in r["bring"]))
        about.append("    [%s] = { %s }," % (q, ", ".join(parts)))
    for k, s in sorted(guide["steps"].items(), key=lambda x: (x[0].split(":")[0], int(x[0].split(":")[1]))):
        parts = ["quests = { %s }" % ", ".join(map(str, s["quests"]))] + fields(s)
        if s.get("parts"):
            parts.append("parts = { %s }" % ", ".join("{ %s }" % ", ".join(fields(p)) if fields(p) else "{}" for p in s["parts"]))
        steps.append('    ["%s"] = { %s },' % (k, ", ".join(parts)))
    ways = []
    for k, w in sorted(guide.get("ways", {}).items()):
        ways.append('    ["%s"] = { %s },' % (k, ", ".join("{ %s }" % ", ".join("{ %g, %g, %g, %s%s }" % (*point[:3], text(point[3]), ", true" if point[4:] else "") for point in way) for way in w["from"])))
    inside = []
    for k, row in sorted(guide.get("inside", {}).items()):
        inside.append('    ["%s"] = { %s },' % (k, ", ".join('["%s"] = %d' % (s, n) for n, s in enumerate(row, 1))))
    out = """-- What to do for each quest and step, where, and with what. Generated by tools/build_guide.py from tools/guide.json, do not edit.
--   text    the whole quest in a few sentences. visits: how many runs it takes, when more than one
--   tools   what the player has to carry and use for it: { item, what it turns into or 0, true when it is needed until the hand-in }
--   bring   { item, count, when, where it comes from, true when one set is enough for the group }. when: "now" is before the run, "later" after taking the quest
local _, ns = ...
ns.Guide = {
%s
}
-- By kind and id of a step: what to do, where inside the zone or dungeon, how, and the quests it is for.
--   parts   each action of its own, when there are several. any: in any order. A part without what is taking or handing in the quest itself
--   npc     exact names for the macro. at: { map, x, y } of an action outside
--   goal, boss, item, taken   what proves that a part is done. use: the item that the quest hands out is needed here
ns.Steps = {
%s
}
-- The way to a door that is hard to find, by key of the dungeon or place: one list of { map, x, y, what to do there } for each side. Map 0 has no point. true: only counts once the points before it are done.
ns.Ways = {
%s
}
-- The order in which the player meets the steps inside a dungeon or wing. "Kind:id#n" is part n and those after it.
ns.Inside = {
%s
}
""" % ("\n".join(about), "\n".join(steps), "\n".join(ways), "\n".join(inside))
    return out + "-- sha256 %s\n" % hashlib.sha256(out.encode()).hexdigest()


def crossed(quests):
    """Quests that wait only for quests of the other faction: nobody could ever take them (#121)."""
    side = {q: (re.search(r'side = "(\w+)"', row) or [0, None])[1] for q, row in quests.items()}
    out = []
    for q, row in quests.items():
        after = re.findall(r"\d+", (re.search(r"after = \{([^}]*)\}", row) or [0, ""])[1])
        if side[q] and any(side.get(p) not in (side[q], None) for p in after):
            out.append(q)
    return out


def main():
    guide, quests = load(), rows()
    missing = gaps(guide, quests)
    if "--gaps" in sys.argv:
        print("\n".join(missing) or "no gaps")
        return
    check(guide, quests)
    (ROOT / "AttuneEndgame" / "Data" / "Guide.lua").write_text(made(guide))
    print(len(guide["quests"]), "quests,", len(guide["steps"]), "steps, gaps:", missing or "none")


if __name__ == "__main__":
    main()
