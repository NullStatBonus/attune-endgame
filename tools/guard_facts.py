#!/usr/bin/env python3
"""Collects the facts that policy/guardrails.rego judges, as JSON. This file only reports. The policy decides.

"stamp <Attune folder>" prints what make real is about to play: the planner and the Attune. It is kept only when the routes pass.
Use: make guard   (base of the change: $GATE_BASE, else the merge base with origin/main)
"""
import hashlib, json, os, pathlib, re, subprocess, sys
import build_guide, intake

ROOT = pathlib.Path(__file__).resolve().parent.parent
ADDON = ROOT / "AttuneEndgame"
os.chdir(ROOT)


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def read(path):
    p = ROOT / path
    return p.read_text(encoding="utf-8", errors="replace") if p.exists() else ""


def toc(client):
    text = read("AttuneEndgame/AttuneEndgame_%s.toc" % client)
    files = [l.strip().replace("\\", "/") for l in text.splitlines() if l.strip() and not l.startswith("#")]
    return {"version": (re.search(r"^## Version: (\S+)", text, re.M) or [0, ""])[1], "files": files}


lua = {str(p.relative_to(ADDON)): p.read_text() for p in ADDON.rglob("*.lua") if "Libs" not in p.parts}
PLANNER = ("Travel.lua", "Chains.lua", "Route.lua", "Shorten.lua", "Runs.lua", "Data/Quests.lua", "Data/Travel.lua", "Data/Walks.lua", "Data/Instances.lua", "Data/Guide.lua", "Data/Orders.lua")
planner_hash = hashlib.sha256("".join(lua[f] for f in PLANNER).encode()).hexdigest()
if sys.argv[1:2] == ["stamp"]:
    print(json.dumps({"planner": planner_hash, "attune": intake.fingerprint(sys.argv[2])}))
    sys.exit()

tracked = [f for f in git("ls-files", "-co", "--exclude-standard").split("\n") if f and (ROOT / f).is_file()]
own = [f for f in tracked if "/Libs/" not in f]
texts = {f: read(f) for f in own if not f.endswith((".tga", ".png", ".jpg", ".blp"))}

# Private details: only the file names are reported, never the text.
PRIVATE = re.compile(r"/[U]sers/|/[h]ome/[a-z]|[\w.+-]+@(?!users\.noreply\.github\.com|noreply\.)[\w-]+\.[a-z]{2,}")
GAME = re.compile(r"(?<![\w.:])(C_[A-Z]\w*|Unit[A-Z]\w*\s*\(|CreateFrame|(?:Get|Is|Has)[A-Z]\w*\s*\()")
COPIED = re.compile(r"questGivers\"?\]?\s*=\s*\{|Attune_Data\s*=\s*\{")


def real():
    if os.environ.get("CI"):
        return "no Attune in CI"
    text = read("build/real.json")
    return "passed" if text and json.loads(text)["planner"] == planner_hash else "not run for this planner"


def attune():
    if os.environ.get("CI"):
        return "no Attune in CI"
    text = read("build/real.json")
    played = json.loads(text).get("attune") if text else None
    if not played:
        return "not known"
    return "accepted" if played["files"] == intake.accepted()["files"] else "version %s is not the accepted one" % played["version"]


def quests():
    text = lua.get("Data/Quests.lua", "")
    rows = {}
    for q, body in re.findall(r"^\s*\[(\d+)\] = \{(.*)\},$", text, re.M):
        rows[q] = {"take": "take =" in body, "give": "give =" in body, "work_unknown": "work = true" in body}
    body, _, mark = text.rpartition("-- sha256 ")
    return {"wanted": read("tools/quest_ids.txt").split(), "rows": rows,
            "untouched": bool(mark) and hashlib.sha256(body.encode()).hexdigest() == mark.strip()}


def guide():
    words, rows = build_guide.load(), build_guide.rows()
    return {"gaps": build_guide.gaps(words, rows), "crossed": build_guide.crossed(rows), "current": lua.get("Data/Guide.lua") == build_guide.made(words),
            "blind": sum(1 for w in words["ways"].values() for way in w["from"] for point in way if not point[0])}


def pins():
    out = []
    for f in ("ci.yml", "release.yml"):
        for sha, note in re.findall(r"wow-checkthat\s+ref: (\S+)(?: # v(\S+))?", read(".github/workflows/" + f)):
            out.append({"file": f, "sha": sha, "version": note})
    return out


def change():
    base = os.environ.get("GATE_BASE") or git("merge-base", "HEAD", "origin/main").strip()
    files = set(git("diff", "--name-only", base).split()) | set(git("ls-files", "-o", "--exclude-standard").split())
    old = subprocess.run(["git", "show", base + ":AttuneEndgame/AttuneEndgame_Camelot.toc"], capture_output=True, text=True).stdout
    return {"files": sorted(files), "base_version": (re.search(r"^## Version: (\S+)", old, re.M) or [0, ""])[1]}


settings = lua["Settings.lua"]
keys = settings[settings.index("S.KEYS = {"):settings.index("local function home")]
commands = read("docs/commands.md")
measured = subprocess.run(["luajit", "-joff", "tools/measure.lua"], capture_output=True, text=True, check=True).stdout
facts = {
    "toc": {c: toc(c) for c in ("Vanilla", "Camelot")},
    "lua_files": sorted(lua),
    "changelog_top": (re.search(r"^## (\d\S*)", read("CHANGELOG.md"), re.M) or [0, ""])[1],
    "change": change(),
    "pins": pins(),
    "private": sorted(f for f, t in texts.items() if PRIVATE.search(t)),
    "copied": sorted(f for f, t in texts.items() if COPIED.search(t) and not f.startswith(("tests/", "tools/guard"))),
    "game_calls": {f: sorted(set(m.strip("( ") for m in GAME.findall(re.sub(r"--.*", "", t)))) for f, t in lua.items()},
    "names": sorted(f for f, t in lua.items() if re.search(r"UnitName|UnitFullName|GetUnitName", t)),
    "credits": sorted(f for f, t in texts.items() if "metaforge.app" in t),
    "quests": quests(),
    "guide": guide(),
    "settings": {k: ("`%s`" % k) in commands for k in re.findall(r'(?:\["([\w.-]+)"\]|(\w+)) = \{', keys) for k in k if k and k != "KEYS"},
    "tests": re.findall(r'^(?:ct\.)?test\("([^"]+)"', "\n".join(t for f, t in texts.items() if f.startswith("tests/")), re.M),
    "planner": json.loads(measured),
    "real": real(),
    "attune": attune(),
}
print(json.dumps(facts, indent=1, sort_keys=True))
