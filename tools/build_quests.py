#!/usr/bin/env python3
"""Builds AttuneEndgame/Data/Quests.lua: where a quest is taken, done and handed in.

Source: the MetaForge WoW Forever API (https://metaforge.app/api-access), free to use with a visible credit.
Its rules: name the client, cache, at most 20 requests a minute. Answers are kept in build/metaforge.
Nothing here comes from Attune, which has no license. LINKS holds what the quests' own text says.

Use: python3 tools/build_quests.py
"""
import hashlib, json, math, pathlib, re, sys, time, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / "build" / "metaforge"
API = "https://metaforge.app/api/wow-forever/db/%s?perPage=200&page=%d"
IDS = [int(i) for i in (ROOT / "tools" / "quest_ids.txt").read_text().split()]

# Quest zones that are instances, by the name in Data/Instances.lua.
INSTANCES = {"Sunken Temple": "The Temple of Atal'Hakkar", "Blackrock Spire": "Lower Blackrock Spire"}
for n in ("Blackrock Depths", "Dire Maul", "Scholomance", "Stratholme", "Blackmaw Hold", "Molten Core", "Blackwing Lair", "Naxxramas"):
    INSTANCES[n] = n

BMH, BRD, SHAPER = "Blackmaw Hold", "Blackrock Depths", "The Shapers Terrace"
# New quests the source lacks. give = the quest whose giver takes this one in. work = instance, or creature names.
# The second part fills known gaps of the source with common knowledge of the game: where the quest is handed in.
GATE = (1453, 74.1, 90.3)
LINKS = {
    3373: {"take": "The Temple of Atal'Hakkar", "give": "The Temple of Atal'Hakkar", "drop": 5709, "item": 10454}, 3446: {"give": "The Temple of Atal'Hakkar"}, 3447: {"give": "The Temple of Atal'Hakkar"},
    3802: {"give": BRD}, 3982: {"take": BRD, "give": BRD}, 4001: {"take": BRD}, 4264: {"take": BRD, "drop": True, "item": 11446},
    4982: {"take": "Lower Blackrock Spire", "give": "Lower Blackrock Spire"}, 5001: {"take": "Lower Blackrock Spire", "give": "Lower Blackrock Spire"},
    # Taken from an item or a person inside, handed in outside. Nothing is left to do after taking them.
    5047: {"take": "Upper Blackrock Spire", "work": None}, 5089: {"take": "Lower Blackrock Spire", "work": None, "drop": 9568, "item": 12780},
    5262: {"take": "Stratholme", "work": None, "drop": 10813, "item": 13250}, 5582: {"take": "Scholomance", "work": None, "drop": True, "item": 13920},
    4903: {"take": (1427, 85.2, 38.8, "Warlord Goretooth")}, 5125: {"take": "Stratholme", "give": "Stratholme"}, 5463: {"give": "Stratholme"},
    5464: {"take": "Stratholme", "work": None}, # from the same object that takes 5463
    5528: {"take": "Dire Maul", "give": "Dire Maul"}, 7703: {"take": "Dire Maul", "give": "Dire Maul"}, 7761: {"drop": 9046, "item": 18987, "work": "Upper Blackrock Spire", "give": "Upper Blackrock Spire"},
    # The vial is filled at the Golakka Hot Springs.
    4201: {"take": BRD, "work": (1449, 31.0, 50.5), "give": BRD},
    # The bones and the gold are all it takes. The key is forged on Fire Plume Ridge.
    5514: {"work": None}, 5538: {"work": None}, 5801: {"work": (1449, 49.6, 48.4)}, 5802: {"work": (1449, 49.6, 48.4)},
    6402: {"give": (*GATE, "Squire Rowe")}, 6403: {"take": (*GATE, "Reginald Windsor")},
    92345: {"give": 92344}, 92346: {"give": 92343}, 86752: {"give": 86798}, 86797: {"give": 86798},
    86798: {"give": 87346}, 86814: {"give": 86798}, 86796: {"give": 86792}, 86791: {"give": 86792},
    92070: {"take": BMH, "give": 92070}, 86746: {"give": 86746, "work": ["Legashi Satyr", "Legashi Rogue", "Legashi Hellcaller"]},
    86777: {"give": 86777, "work": ["Master Feardred"]}, 86792: {"give": 86792}, 87346: {"give": 87346},
    92065: {"give": 92065, "work": BMH}, 92066: {"give": 92066, "work": BMH}, 92069: {"give": 92069, "work": BMH},
    97173: {"give": 97173, "work": BMH}, 97198: {"give": 97198, "work": BMH}, 97327: {"give": 97327, "work": BMH},
    92344: {"give": 92344, "work": BMH}, 92343: {"give": 92343, "work": BMH}, 97197: {"give": 97197, "work": BRD},
    95924: {"give": 95924, "work": SHAPER}, 95925: {"give": 95925, "work": SHAPER}, 95926: {"give": 95926, "work": SHAPER},
    95928: {"give": 95928, "work": SHAPER}, 97049: {"give": 97049, "work": SHAPER}, 95790: {"work": SHAPER},
}


# What the source does not say about the order of quests: all three of Tirion's first quests come before Redemption.
AFTER = {5742: [5542, 5543, 5544]}
FACTIONS = {"Argent Dawn": 529}
STANDING = {"Honored": 9000, "Revered": 21000, "Exalted": 42000}


# How long the work of a quest takes, worked out from what the source counts. The three below are assumptions, not data:
# the damage of one level 60 player, how many share an elite, and the seconds to find, reach and loot the next one.
DAMAGE, GROUP, NEXT = 150, 4, 15
ELITE = 6500 # health of an open world creature that nobody of level 60 fights alone
FIND, LEAST = 60, 120 # seconds to get to each kind of target, and the shortest work
# Their objectives do not show the real work: the target is inside a dungeon or raid, in a camp of the other side, or made of parts.
UNTOLD = {3527, 5306, 5526, 6821, 6822, 6824, 5342, 5344, 6022}
RARE = 5 # percent: below this the source saw too few drops to trust


def table(tab):
    path = CACHE / (tab + ".json")
    if path.exists():
        return json.loads(path.read_text())
    out, page, pages = [], 1, 1
    while page <= pages:
        req = urllib.request.Request(API % (tab, page), headers={"User-Agent": "quest-location-builder/1.0"})
        with urllib.request.urlopen(req, timeout=60) as r:
            got = json.load(r)
        out += got["entries"]
        pages, page = got["pages"], page + 1
        time.sleep(3.1)
    CACHE.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(out))
    return out


def zones():
    text = (ROOT / "AttuneEndgame" / "Data" / "Travel.lua").read_text()
    text = text[text.index("zones = {"):]
    return {int(m[0]): [float(v) for v in m[1:]] for m in
            re.findall(r"\[(\d+)\] = \{ (\d), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}", text)}


ZONES = zones()


def world(m, x, y):
    c, x0, y0, x1, y1 = ZONES[m]
    return c, x1 - y / 100 * (x1 - x0), y1 - x / 100 * (y1 - y0)


# The source's world map in yards. Fitted on 3257 NPCs that have both kinds of position: median error 0.4 yards.
def from_point(p):
    east = p["lng"] > 128
    if east:
        return 0, 7466.6 - 133.3333 * p["lat"], 30933.2 - 133.3333 * p["lng"]
    return 1, 12266.7 - 133.3333 * p["lat"], 6933.3 - 133.3333 * p["lng"]


def to_map(w, names, prefer=None):
    """The zone and the percent position of a world point: the preferred zone if it holds the point, else the smallest."""
    best = None
    for m, (c, x0, y0, x1, y1) in ZONES.items():
        if c == w[0] and x0 <= w[1] <= x1 and y0 <= w[2] <= y1:
            size = (0 if names.get(m) == prefer else 1, (x1 - x0) * (y1 - y0), m)
            if best is None or size < best:
                best = size
    if best:
        c, x0, y0, x1, y1 = ZONES[best[2]]
        return best[2], (y1 - w[2]) / (y1 - y0) * 100, (x1 - w[1]) / (x1 - x0) * 100


def crowd(points):
    """The point with the most others within 200 yards: a real spawn, not an average in a lake."""
    near = lambda a: sum(1 for b in points if a[0] == b[0] and math.dist(a[1:], b[1:]) < 200)
    return max(points, key=near) if points else None


def main():
    quests = {}
    for q in table("quests"):
        for v in [q] + (q.get("variants") or []):
            if v.get("id"): # quests that share a name are listed below one of them, without it
                own = {k: x for k, x in v.items() if x not in (None, "", [])}
                quests[v["id"]] = {**q, **own} if v["id"] == q["id"] else dict(v, name=v.get("name") or q["name"], slug=v.get("slug") or q["slug"])
    people = table("npcs") + table("creatures")
    by_name, by_slug, names = {}, {}, {}
    for n in people:
        by_name.setdefault(n["name"], []).append(n)
        by_slug[n["slug"]] = n
        for c in n.get("coordinates") or []:
            if c.get("map_id"):
                names[c["map_id"]] = c["zone"]
    ids = {v: k for k, v in names.items()}

    def spot(who):
        """A giver or a taker: an instance name, a position, or None."""
        if not who:
            return None
        if who.get("x") is not None and ids.get(who.get("zone")) in ZONES:
            w = world(ids[who["zone"]], who["x"], who["y"])
            home = (by_slug.get(who.get("npc_slug")) or {}).get("zone")
            m = to_map(w, names, home or who["zone"])
            return (*m, who.get("npc_name"))
        return INSTANCES.get(who.get("zone"))

    def spawns(name):
        out = []
        for n in by_name.get(name, []):
            out += [from_point(p) for p in n.get("map_points") or [] if p.get("realm") == "azeroth"]
        return out

    def work(q):
        goals = [g for g in q.get("objectives") or [] if g.get("kind") != "gold"]
        if not goals:
            return None
        zone = q.get("zone")
        if zone in INSTANCES and q.get("category") in ("Dungeon", "Raid", "Elite"):
            return "Upper Blackrock Spire" if zone == "Blackrock Spire" and q["category"] == "Raid" else INSTANCES[zone]
        points = []
        for i, s in enumerate(q.get("map_sources") or []):
            if s["kind"] in ("Creature", "Treasure") and re.match("Drops|Contains", s.get("note") or ""):
                points += [from_point(p) for p in q["map_points"] if p["src"] == i]
        for g in goals:
            if g["kind"] == "npc":
                points += spawns(re.sub(r" (slain|killed)$", "", g["text"]))
        best = crowd(points)
        if best:
            return to_map(best, names, zone)
        return ids[zone] if ids.get(zone) in ZONES else True

    drops, fights = {}, {}
    for c in table("creatures"):
        if not (c.get("health") or [0])[0]:
            continue
        health = c["health"][0]
        secs = health / (DAMAGE * (GROUP if health > ELITE else 1)) + NEXT
        fights.setdefault(c["name"], secs)
        for d in c.get("drops") or []:
            if (d.get("chance") or 0) >= RARE and d.get("item_slug"):
                each = secs * 100 / d["chance"]
                drops[d["item_slug"]] = min(each, drops.get(d["item_slug"], each))

    def time_of(q):
        """Seconds for the work outside, or None when the source does not say enough."""
        goals = [g for g in q.get("objectives") or [] if g.get("kind") != "gold"]
        if not goals or q["id"] in UNTOLD:
            return None
        total = FIND * len(goals)
        for g in goals:
            count = g.get("target_count") or 1
            each = drops.get(g.get("item_slug")) if g["kind"] == "item" else fights.get(re.sub(r" (slain|killed)$", "", g["text"]))
            if each is None and count > 1:
                return None
            total += count * (each or NEXT) # a single thing to use or pick up
        return max(LEAST, round(total / 30) * 30)

    def lua(v):
        if v is True:
            return "true"
        if isinstance(v, int):
            return str(v)
        if isinstance(v, str):
            return json.dumps(v, ensure_ascii=False)
        text = "{ %d, %.1f, %.1f" % v[:3]
        return text + (", " + json.dumps(v[3], ensure_ascii=False) if len(v) > 3 and v[3] else "") + " }"

    slugs = {}
    for i, q in quests.items():
        name = q.get("slug") or re.sub(r"[^a-z0-9]+", "-", (q.get("name") or "").lower().replace("'", "")).strip("-")
        for s in {name, re.sub(r"-\d+$", "", name)}:
            slugs.setdefault(s, set()).add(i)

    def side_of(q):
        return q.get("side") or (q["sides"][0] if len(q.get("sides") or []) == 1 else None)

    def before(i):
        """The quests that must be handed in before this one is offered, and one that only leads to it."""
        q, need, lead = quests.get(i) or {}, [], None
        for s in q.get("prerequisite_quests") or []:
            m = re.search(r"-(\d+)$", s)
            found = [int(m[1])] if m and int(m[1]) in quests else sorted(p for p in slugs.get(s, ()) if p != i)
            if len(found) > 1:
                found = [p for p in found if quests[p].get("next_id") == i] or found
            if len(found) > 1:
                found = [p for p in found if side_of(quests[p]) in (side_of(q), "Both", None)] or found
            if len(found) != 1:
                print("before", i, q.get("name"), "unclear:", s, found)
                continue
            p = quests[found[0]]
            # "Go and see X" by someone else, with nothing before it: such a quest is an invitation, not a condition.
            if p.get("next_id") == i and not p.get("objectives") and not p.get("prerequisite_quests") \
                    and (p.get("giver") or {}).get("npc_slug") != (q.get("giver") or {}).get("npc_slug"):
                lead = found[0]
            else:
                need += found
        return AFTER.get(i, sorted(set(need))), lead

    todo, every = list(IDS), set()
    while todo:
        i = todo.pop()
        if i not in every:
            every.add(i)
            need, lead = before(i)
            todo += need + ([lead] if lead else [])
    print("added for their order:", sorted(every - set(IDS)))

    lines, stats = [], {"take": 0, "give": 0, "work": 0, "time": 0}
    for i in sorted(every):
        q, link = quests.get(i), LINKS.get(i, {})
        row = {}
        if q:
            row = {"take": spot(q.get("giver")), "give": spot(q.get("turn_in")), "work": work(q)}
        if isinstance(link.get("work"), list):
            link = dict(link, work=to_map(crowd([p for n in link["work"] for p in spawns(n)]), names))
        row.update(link)
        parts = []
        if q:
            side = q.get("side") or (q["sides"][0] if len(q.get("sides") or []) == 1 else None)
            if side in ("Alliance", "Horde"):
                parts.append('side = "%s"' % side)
            if (q.get("level_required") or 0) > 1:
                parts.append("level = %d" % q["level_required"])
            need = re.search(r"must (?:also )?be (Honored|Revered|Exalted) with the (Argent Dawn)", q.get("objectives_text") or "")
            if need:
                parts.append("rep = { %d, %d }" % (FACTIONS[need[2]], STANDING[need[1]]))
        if q and q.get("start_item") and not q.get("giver") and not row.get("take") and not row.get("drop"):
            sys.exit("%d %s starts from an item. Say in LINKS where it drops." % (i, q.get("name")))
        if row.get("drop"):
            parts.append("drop = %s, item = %d" % (lua(row["drop"]), row["item"]))
        need, lead = before(i)
        if need:
            parts.append("after = { %s }" % ", ".join(map(str, need)))
        if lead:
            parts.append("lead = %d" % lead)
        for k in ("take", "work", "give"):
            if row.get(k) is not None:
                stats[k] += 1
                parts.append("%s = %s" % (k, lua(row[k])))
        if q and row.get("work") is not None and not isinstance(row["work"], str) and time_of(q):
            stats["time"] += 1
            parts.append("time = %d" % time_of(q))
        if parts:
            lines.append("    [%d] = { %s }," % (i, ", ".join(parts)))
    out = """-- Where quests are taken, done and handed in. Generated by tools/build_quests.py, do not edit.
-- Data: MetaForge, https://metaforge.app
--   take, give  { uiMapID, x, y, name }, an instance by its name in Data/Instances.lua,
--               or for give a quest id: the one who gives that quest
--   side        only this faction can take it. level: from this level. rep: { faction id, reputation }, Neutral starts at 0
--   after       quests that must be handed in before this one is offered. lead: a quest that only points to this one
--   drop        the quest starts from an item: the creature that drops it, or true when several do. item: that item
--   work        the same, a uiMapID when only the zone is known, or true when no place is known
--   time        seconds for the work, an estimate from kills, drop chances and health. Missing when the source does not say enough
-- A part that is missing is not known, except work: then there is nothing to do between taking and handing in.
local _, ns = ...
ns.Quests = {
%s
}
""" % "\n".join(lines)
    out += "-- sha256 %s\n" % hashlib.sha256(out.encode()).hexdigest()
    (ROOT / "AttuneEndgame" / "Data" / "Quests.lua").write_text(out)
    print(len(lines), "of", len(every), "quests", stats)


main()
