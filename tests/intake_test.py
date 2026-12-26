"""Invented versions of Attune and the verdict each must get. Part of make test. Nothing here is Attune's: ids of quests come from
tools/quest_ids.txt, all else is made up. It works in a copy of the repository, so build/ and the accepted version stay as they are."""
import contextlib, copy, io, json, pathlib, re, shutil, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent.parent
TEMP = pathlib.Path(tempfile.mkdtemp())
for part in ("AttuneEndgame", "tools", "tests"):
    shutil.copytree(HERE / part, TEMP / "repo" / part, ignore=shutil.ignore_patterns("Libs", "Media", "__pycache__"))
(TEMP / "repo" / "tools" / "attune_accepted.json").unlink(missing_ok=True)
sys.path.insert(0, str(TEMP / "repo" / "tools"))
sys.dont_write_bytecode = True
import intake

KNOWN = [int(q) for q in (HERE / "tools" / "quest_ids.txt").read_text().split()]
NOT_ORDERED = KNOWN[:12]
# One goal of the copy is off until the player turns it on, whatever the addon has now.
places = TEMP / "repo" / "AttuneEndgame" / "Data" / "Instances.lua"
places.write_text(sub := re.sub(r'(key = "brdkey"[^\n]*?\}) \}', r"\1, optional = true }", places.read_text()))
assert re.search(r'key = "brdkey"[^\n]*optional = true', sub)
orders = TEMP / "repo" / "AttuneEndgame" / "Data" / "Orders.lua"
orders.write_text(re.sub(r"\b[PTWQ](%s)\b" % "|".join(map(str, NOT_ORDERED)), "", orders.read_text()))
FILES = {"AttuneData.lua": {"Attune_Data.attunes": [], "Attune_Data.steps": []}, "AttuneQuestGivers.lua": {"Attune_Data.questGivers": {}},
         "AttuneClassQuests.lua": {"classQuestGivers": {}, "classAttunes": [], "classSteps": []}, "AttuneDungeonSet.lua": {"setQuestGivers": {}, "setAttunes": [], "setSteps": []}}


class Version:
    """One chain for every chain the addon names, each with one known quest, and one long chain it does not use."""
    def __init__(self):
        self.tables, self.code, self.edits = copy.deepcopy(FILES), "Attune_Data AttuneLang Attune_DB .toons .done", []
        self.version, self.spare, self.unordered = "1-1", KNOWN[12:], list(NOT_ORDERED)
        text, seen = (HERE / "AttuneEndgame" / "Data" / "Instances.lua").read_text(), set()
        for name, group, a, h in re.findall(r'kind = "(?:\w+)", name = "([^"]+)"()[^\n]*attune = \{ Alliance = "(\d+)", Horde = "(\d+)"', text):
            for id, side in (((a, "Both"),) if a == h else ((a, "Alliance"), (h, "Horde"))):
                if id not in seen:
                    seen.add(id)
                    self.chain(id, name, side, "KEYS", "58-60")
                    self.quest(id, self.spare.pop())
                    self.step(id, "Level", 58)
        self.chain("9000", "Low Cave", "Both", "DUNGEONS", "10-15")
        for n in range(1000):
            self.step("9000", "Kill", n + 1)

    def chain(self, id, name, side, group, levels):
        self.tables["AttuneData.lua"]["Attune_Data.attunes"].append({"ID": id, "NAME": name, "FACTION": side, "GROUP": group, "LEVELS": levels})

    def step(self, chain, kind, ref, follows="0", at=None):
        steps = self.tables["AttuneData.lua"]["Attune_Data.steps"]
        row = {"ID_ATTUNE": chain, "ID": str(len(steps) + 1), "TYPE": kind, "ID_WOWHEAD": ref, "FOLLOWS": follows, "LOCATION": "Somewhere", "STAGE": 1, "STEP": ""}
        steps.append(row)
        return row

    def quest(self, chain, ref, place=True):
        if place:
            self.tables["AttuneQuestGivers.lua"]["Attune_Data.questGivers"][ref] = {1: 1427, 2: 40, 3: 50, 4: "Somebody"}
        return self.step(chain, "Quest", ref)

    def folder(self):
        out = pathlib.Path(tempfile.mkdtemp(dir=TEMP))
        def lua(v):
            if isinstance(v, dict): return "{" + ",".join("[%s]=%s" % (json.dumps(k), lua(x)) for k, x in v.items()) + "}"
            if isinstance(v, list): return "{" + ",\n".join(map(lua, v)) + "}"
            return json.dumps(v)
        for name, tables in self.tables.items():
            text = "\n".join("%s = %s" % (t, lua(v)) for t, v in tables.items()) + "\n"
            for old, new in self.edits:
                text = text.replace(old, new)
            (out / name).write_text(text)
        (out / "Attune.lua").write_text("-- " + self.code + "\n")
        (out / "Attune.toc").write_text("## Version: %s\n" % self.version)
        return out


failed = 0


def test(name, change, want, says=""):
    global failed
    v = Version()
    v.version = "1-2"
    change(v)
    got = quiet(intake.check, v.folder(), routes=False)
    text = (intake.BUILD / "intake.txt").read_text()
    good = got == want and says in text
    failed += not good
    print(("ok   " if good else "FAIL ") + name + ("" if good else ": wanted %s and %r\n%s" % (want, says, text)))


def quiet(work, *args, **more):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        return work(*args, **more)


def refuse(folder):
    try:
        quiet(intake.accept, folder)
    except SystemExit as e:
        return str(e)
    return ""


def add(count):
    return lambda v: [v.quest("390", v.unordered.pop()) for _ in range(count)]


test("without a kept copy nothing is compared", lambda v: None, "NOTHING TO DO", "nothing was compared")

# Accept the first version. It takes a check with whole routes, which invented chains cannot play.
first = Version().folder()
quiet(intake.check, first, routes=False)
early = refuse(first)
last = intake.BUILD / "intake.json"
last.write_text(json.dumps({**json.loads(last.read_text()), "routes": True, "verdict": "REBUILD DATA"}))
wrong = refuse(first)
last.write_text(json.dumps({**json.loads(last.read_text()), "verdict": "NOTHING TO DO"}))
ok = "make intake" in early and "REBUILD DATA" in wrong and refuse(first) == "" and intake.accepted()["version"] == "1-1"
failed += not ok
print(("ok   " if ok else "FAIL ") + "a version is accepted only after a full check with nothing to do")

test("the same chains need nothing", lambda v: None, "NOTHING TO DO", "1 files changed: Attune.toc")
test("a removed step needs nothing and is named", lambda v: v.tables["AttuneData.lua"]["Attune_Data.steps"].pop(0), "NOTHING TO DO", "without quests")
test("a few known quests need nothing", add(3), "NOTHING TO DO", "quests are not in the prepared order")
test("many known quests need new orders", add(12), "REBUILD ORDERS", "12 quests are not in the prepared order")
test("a new quest needs data", lambda v: v.quest("390", 999001), "REBUILD DATA", "quest 999001 has no row")
test("a new quest without a place needs data", lambda v: v.quest("390", 999001, place=False), "REBUILD DATA", "quest 999001 has no place")
test("a new dungeon needs code", lambda v: v.chain("9100", "New Keep", "Both", "DUNGEONS", "58-60"), "NEEDS CODE", "no goal for New Keep")
test("a new low dungeon needs nothing", lambda v: v.chain("9100", "New Cave", "Both", "DUNGEONS", "20-25"), "NOTHING TO DO", "new chain: 9100")
test("a chain with a new number needs code", lambda v: v.edits.append(('"390"', '"391"')), "NEEDS CODE", "chain 390 (Blackrock Depths, Alliance) is gone")
test("a new kind of step needs code", lambda v: v.step("390", "Dance", 1), "NEEDS CODE", "unknown step types: Dance")
test("a renamed table needs code", lambda v: v.edits.append(("Attune_Data.steps", "Attune_Data.rows")), "NEEDS CODE", "has no table Attune_Data.steps")
test("a value made by code needs code", lambda v: v.edits.append(('"Low Cave"', "Name(1)")), "NEEDS CODE", "the reader skipped 1 values")
test("a missing global needs code", lambda v: setattr(v, "code", "Attune_Data AttuneLang Attune_DB .done"), "NEEDS CODE", "no longer has .toons")
test("a list with a gap needs code", lambda v: v.edits.append(("Attune_Data.attunes = {", "Attune_Data.attunes = {[500]={},")), "NEEDS CODE", "has gaps or names")
test("a row of another shape needs code", lambda v: v.step("390", {"a": 1}, 1), "NEEDS CODE", "has an unknown shape")
test("a new quest of a goal that is off needs data", lambda v: v.quest("120", 999001), "REBUILD DATA", "quest 999001 has no row")
test("a chain that loses a faction needs code", lambda v: [a.update(FACTION="Horde") for a in v.tables["AttuneData.lua"]["Attune_Data.attunes"] if a["ID"] == "120"], "NEEDS CODE", "chain 120")
test("changed code is named", lambda v: setattr(v, "code", v.code + " more"), "NOTHING TO DO", "Attune.lua changed. It holds code")

kept = intake.KEPT / "facts.json"
text = kept.read_text()
kept.unlink()
test("a missing copy of the accepted version is asked for", lambda v: None, "COMPARE FIRST", "make accept on that version first")
kept.write_text(text)

# The code changed after the verdict.
quiet(intake.check, first, routes=False)
last.write_text(json.dumps({**json.loads(last.read_text()), "routes": True}))
with (intake.ROOT / "AttuneEndgame" / "Chains.lua").open("a") as f:
    f.write("-- changed\n")
ok = "code as it is now" in refuse(first)
failed += not ok
print(("ok   " if ok else "FAIL ") + "a verdict on older code does not count")

slow = intake.judge({}, None, [], [], {"fails": ["FAIL\tx\tthe prepared order takes longer than the live planner"]})
stuck = intake.judge({}, None, [], [], {"fails": ["FAIL\tx\tno end after 400 stops"]})
ok = intake.verdict(slow) == "REBUILD ORDERS" and intake.verdict(stuck) == "NEEDS CODE"
failed += not ok
print(("ok   " if ok else "FAIL ") + "a slow order is rebuilt, a route that fails needs code")

shutil.rmtree(TEMP)
print("intake: %d failed" % failed)
sys.exit(1 if failed else 0)
