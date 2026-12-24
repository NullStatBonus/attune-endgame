#!/usr/bin/env python3
"""Says what a new version of Attune means for this addon: nothing to do, rebuild data or orders, or needs code.

"check" compares it with the last accepted version and plays whole routes on it. "accept" records it as the version that works.
Only the version number and the fingerprints of the files are recorded in the repository. Attune has no license, so the
comparison and the report stay in build/. Attune is read as text and never run.
Use: make intake ATTUNE=<folder>, then make accept ATTUNE=<folder>. See docs/attune-updates.md.
"""
import hashlib, json, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUILD, KEPT, ACCEPTED = ROOT / "build", ROOT / "build" / "accepted", ROOT / "tools" / "attune_accepted.json"
# Measured on 2026-12-24: an order that lacks 5 quests costs up to 3 % more travel, 10 up to 7 %, 20 up to 12 %, 40 up to 18 %.
UNLISTED = 10
# The step types the planner has rules for (Chains.lua). Another one needs code.
TYPES = {"Quest", "Pick Up", "Turn In", "Level", "Rep", "Prof", "Stat", "Gold", "Item", "Kill", "Interact", "Click", "Spacer", "Attune", "End"}
# What the addon reads from the running Attune, and the files that build or hold it with code. The reader cannot compare code.
NAMES = {"Attune.lua": ("Attune_Data", "AttuneLang", "Attune_DB", ".toons", ".done")}
CODE = ("Attune.lua", "AttuneDungeonSet.lua")


def fingerprint(folder):
    folder = pathlib.Path(folder)
    toc = next((t for t in [folder / "Attune.toc", *sorted(folder.glob("*.toc"))] if t.exists()), None)
    if not toc:
        raise SystemExit("%s has no TOC file. Give the Attune folder." % folder)
    files = sorted(p for p in folder.rglob("*") if p.suffix in (".lua", ".toc", ".xml") and p.relative_to(folder).parts[0] not in ("Libs", "Images"))
    version = re.search(r"^## Version: *([\w.-]{1,20})\s*$", toc.read_text(encoding="utf-8", errors="replace"), re.M)
    names = {p.relative_to(folder).as_posix(): p for p in files}
    # This goes into the repository: nothing but plain names, a version number and hashes.
    if not version or any(not re.fullmatch(r"[\w./-]{1,60}", n, re.A) for n in names):
        raise SystemExit("The version or a file name of Attune has an unknown form. Look at it, then change tools/intake.py.")
    return {"version": version[1], "files": {n: hashlib.sha256(p.read_bytes()).hexdigest() for n, p in names.items()}}


def inputs():
    """What a verdict depends on besides Attune. A verdict on older code or data does not count."""
    files = sorted([*(ROOT / "AttuneEndgame").glob("*.lua"), *(ROOT / "AttuneEndgame" / "Data").glob("*.lua"), ROOT / "tests" / "real.lua", ROOT / "tools" / "orders" / "model.lua",
                    *(ROOT / "tools").glob("*intake*"), ROOT / "tools" / "read_attune.py"])
    return hashlib.sha256(b"".join(p.read_bytes() for p in files)).hexdigest()


def accepted():
    return json.loads(ACCEPTED.read_text()) if ACCEPTED.exists() else {"version": "none", "files": {}}


def chains(data):
    """id: name, faction, group, highest level, and the steps as the planner sees them."""
    out = {}
    for kind, fields in (("attunes", ("ID", "NAME", "FACTION", "GROUP", "LEVELS")), ("steps", ("ID", "ID_ATTUNE", "TYPE", "ID_WOWHEAD", "FOLLOWS", "LOCATION"))):
        for n, row in data[kind].items():
            if not isinstance(row, dict) or any(isinstance(row.get(k), dict) for k in fields) or row.get("ID") is None:
                raise ValueError("row %s of %s has an unknown shape" % (n, kind))
    for a in data["attunes"].values():
        top = [int(n) for n in re.findall(r"\d+", str(a.get("LEVELS") or ""))]
        out[str(a.get("ID"))] = {"name": a.get("NAME"), "side": a.get("FACTION"), "group": a.get("GROUP"), "top": max(top, default=0), "steps": {}}
    for s in data["steps"].values():
        chain = out.get(str(s.get("ID_ATTUNE")))
        if chain:
            chain["steps"][str(s.get("ID"))] = [s.get("TYPE"), s.get("ID_WOWHEAD"), str(s.get("FOLLOWS")), s.get("LOCATION")]
    return out


def quests(chain):
    return {s[1] for s in chain["steps"].values() if s[0] in ("Quest", "Pick Up", "Turn In")}


def judge(new, old, facts, folder_code, real):
    """Returns the findings: lists of lines under code, data, orders, look and info. old is None without a kept copy."""
    f = {k: [] for k in ("code", "data", "orders", "compare", "look", "info")}
    pairs = [u[1:] for u in facts if u[0] == "uses"] # some chains serve both factions
    uses = {p[0] for p in pairs}
    for id, side, name, key in pairs:
        c = new.get(id)
        if not c or not c["steps"]:
            f["code"].append("chain %s (%s, %s) is gone or empty" % (id, name, side))
        elif c["side"] not in (side, "Both") or old and id in old and old[id]["name"] != c["name"]:
            f["code"].append("chain %s was %s, %s and is now %s, %s" % (id, name, side, c["name"], c["side"]))
    goals = {p[2] for p in pairs}
    for id, c in sorted(new.items()):
        kinds = {s[0] for s in c["steps"].values()} - TYPES
        if id in uses and kinds:
            f["code"].append("chain %s %s has unknown step types: %s" % (id, c["name"], ", ".join(sorted(map(str, kinds)))))
        if id not in uses and (c["group"] == "RAIDS" or c["group"] == "DUNGEONS" and c["top"] >= 60):
            f["code"].append("no goal for %s (%s, chain %s)%s" % (c["name"], c["side"], id, ", but the addon has another chain of that name" if c["name"] in goals else ""))
    f["code"] += folder_code
    for kind, text in (("nodata", "has no row in Data/Quests.lua"), ("noplace", "has no place"), ("rough", "has only its zone as a place")):
        by = {}
        for u in facts:
            if u[0] == kind:
                by.setdefault(u[1], []).append(u[2])
        f["data"] += ["quest %s %s (%s)" % (q, text, ", ".join(sorted(set(g)))) for q, g in sorted(by.items())]
    if old is None:
        f["look"].append("No earlier version is in build/accepted, so nothing was compared.")
    else:
        for id in sorted(set(old) | set(new)):
            a, b = old.get(id), new.get(id)
            mark = "" if id in uses else " (not used by the addon)"
            if not a or not b:
                f["info"].append("%s chain: %s %s, %s%s" % ("new" if b else "removed", id, (b or a)["name"], (b or a)["side"], mark))
            elif a != b:
                more, less = quests(b) - quests(a), quests(a) - quests(b)
                changed = sum(1 for s in set(a["steps"]) | set(b["steps"]) if a["steps"].get(s) != b["steps"].get(s))
                f["info"].append("changed chain: %s %s, %s: %d steps%s%s%s" % (id, b["name"], b["side"], changed,
                    more and ", new quests " + ", ".join(map(str, sorted(more, key=str))) or "", less and ", without quests " + ", ".join(map(str, sorted(less, key=str))) or "", mark))
    before = {tuple(u) for u in (real.get("before") or [])}
    late = {}
    for u in facts:
        if u[0] == "unlisted" and (old is None or tuple(u) not in before):
            late.setdefault((u[1], u[2]), set()).add(u[3])
    for (side, persona), missing in sorted(late.items()):
        line = "%s %s: %d quests are not in the prepared order" % (side, persona, len(missing))
        # Without a copy to compare with, the count holds ways not taken and steps the persona hides.
        f["orders" if len(missing) >= UNLISTED and old is not None else "info"].append(line)
    for line in real.get("fails", []):
        # A quest without a place is among the data already, once and by its number.
        if not (f["data"] and line.endswith("has no place")):
            f["orders" if "prepared order takes longer" in line else "code"].append(line)
    return f


def verdict(f):
    if f["code"]:
        return "NEEDS CODE"
    if f["data"] or f["orders"]:
        return "REBUILD " + " AND ".join(w for w, k in (("DATA", "data"), ("ORDERS", "orders")) if f[k])
    if f["compare"]:
        return "COMPARE FIRST"
    return "NOTHING TO DO"


def run(*args):
    return subprocess.run(args, cwd=ROOT, capture_output=True, text=True)


def check(folder, routes=True):
    BUILD.mkdir(exist_ok=True)
    for name in ("intake.json", "intake.txt", "real.json"): # an older result must not outlive a run that fails
        (BUILD / name).unlink(missing_ok=True)
    now, was, code = fingerprint(folder), accepted(), inputs()
    files = sorted(n for n in set(now["files"]) | set(was["files"]) if now["files"].get(n) != was["files"].get(n))
    extra, facts, new, old, real = [], [], {}, None, {}
    for name, words in NAMES.items():
        text = (pathlib.Path(folder) / name).read_text(encoding="utf-8", errors="replace") if (pathlib.Path(folder) / name).exists() else ""
        extra += ["%s no longer has %s, which the addon reads" % (name, w) for w in words if w not in text]
    read = run(sys.executable, "-I", "tools/read_attune.py", str(pathlib.Path(folder).resolve()), "build/real.lua")
    (BUILD / "read.log").write_text(read.stdout + read.stderr)
    if read.returncode:
        extra.append("Attune could not be read: " + ((read.stderr.strip().split("\n") or [""])[-1])[:200])
    else:
        extra += ["the reader skipped %s values it does not know in %s %s" % (n, a, b) for a, b, n in re.findall(r"^(\S+) (\S+) \d+ unread: .* (\d+)$", read.stdout, re.M) if n != "0"]
        chain_text = (BUILD / "attune.json").read_text()
        try:
            new = chains(json.loads(chain_text))
        except ValueError as e:
            extra.append("Attune changed: %s" % e)
    if new:
        # The copy counts only when it is the version that was accepted.
        if (KEPT / "facts.json").exists():
            kept = json.loads((KEPT / "facts.json").read_text())
            if kept["files"] == was["files"]:
                old, real["before"] = chains(json.loads((KEPT / "attune.json").read_text())), kept["facts"]
        made = run("luajit", "tools/intake.lua")
        if made.returncode:
            extra.append("the chains could not be placed: " + made.stderr.strip().split("\n")[0][:200])
        facts = [l.split("\t") for l in made.stdout.splitlines()]
        if routes:
            play = run("luajit", "tests/real.lua")
            real["fails"] = [l[:240] for l in play.stdout.splitlines() if l.startswith("FAIL")] or (["whole routes ended with an error"] if play.returncode else [])
            real["hours"] = [re.sub(r" stops,.*?([\d.]+ h) in all.*", r" stops, \1", l) for l in play.stdout.splitlines() if " h in all" in l]
            if fingerprint(folder) != now or inputs() != code:
                raise SystemExit("Attune or this repository changed during the check. Run it again.")
            if not play.returncode:
                stamp = run(sys.executable, "tools/guard_facts.py", "stamp", str(pathlib.Path(folder).resolve()))
                if stamp.returncode:
                    raise SystemExit("The result could not be recorded: " + stamp.stderr[-300:])
                (BUILD / "real.json").write_text(stamp.stdout)
    # Without chains every chain would count as gone.
    f = judge(new, old, facts, extra, real) if new else {"code": extra, "data": [], "orders": [], "compare": [], "look": [], "info": []}
    f["look"] += ["%s changed. It holds code that the reader cannot compare: read the change." % n for n in files if n in CODE and was["files"]]
    if new and old is None and was["files"] and files:
        f["compare"].append("The copy of Attune %s in build/accepted is missing. Run make intake and make accept on that version first, then on this one." % was["version"])
    result = verdict(f)
    out = ["Attune %s, compared with the accepted version %s" % (now["version"], was["version"]), "%d files changed%s" % (len(files), files and ": " + ", ".join(files[:12]) or "")]
    for key, title in (("code", "Needs code"), ("data", "Data to rebuild"), ("orders", "Orders to rebuild"), ("compare", "Nothing to compare with"), ("look", "Look at this yourself"), ("info", "Changed in Attune")):
        if f[key]:
            out += ["", title] + ["  " + l for l in f[key]]
    if real.get("hours"):
        out += ["", "Whole routes"] + ["  " + l for l in real["hours"]]
    out += ["", "VERDICT: " + result]
    (BUILD / "intake.txt").write_text("\n".join(out) + "\n")
    (BUILD / "intake.json").write_text(json.dumps({"files": now["files"], "facts": facts, "verdict": result, "routes": routes, "inputs": code, "chains": chain_text if new else ""}))
    print("\n".join(out))
    return result


def accept(folder):
    now, last = fingerprint(folder), BUILD / "intake.json"
    seen = json.loads(last.read_text()) if last.exists() else {}
    if seen.get("files") != now["files"] or not seen.get("routes") or seen["inputs"] != inputs():
        raise SystemExit("Run make intake on this folder first, with the code as it is now.")
    if seen["verdict"] != "NOTHING TO DO":
        raise SystemExit("The verdict was %s. Do that first, then run make intake again." % seen["verdict"])
    KEPT.mkdir(parents=True, exist_ok=True)
    (KEPT / "attune.json").write_text(seen["chains"])
    (KEPT / "facts.json").write_text(json.dumps({"files": now["files"], "facts": seen["facts"]}))
    ACCEPTED.write_text(json.dumps(now, indent=1, sort_keys=True) + "\n")
    print("Accepted Attune %s. Commit tools/attune_accepted.json." % now["version"])


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("check", "accept") or not sys.argv[2]:
        raise SystemExit("Use: make intake ATTUNE=<folder> or make accept ATTUNE=<folder>")
    (check if sys.argv[1] == "check" else accept)(sys.argv[2])
