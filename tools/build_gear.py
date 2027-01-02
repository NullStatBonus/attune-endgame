#!/usr/bin/env python3
"""Builds AttuneEndgame/Data/Gear.lua: the best gear before raids, chosen by comparing stats.

Source: the MetaForge WoW Forever API (https://metaforge.app/api-access), free to use with a visible credit.
Its rules: name the client, cache, at most 20 requests a minute. Answers are kept in build/metaforge-items.

Use: python3 tools/build_gear.py --fetch (fills the cache), python3 tools/build_gear.py (writes the file)
"""
import json, pathlib, re, sys, time, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / "build" / "metaforge-items"
API = "https://metaforge.app/api/wow-forever/items/"
LEVELS = range(57, 67)
# Weapons no build on the lists can use.
WITHOUT = {"Two-Handed Maces", "One-Handed Maces", "Wands", "Thrown", "Fishing Poles", "Idols", "Librams", "Totems"}
ARMOR = ("head", "shoulder", "chest", "wrist", "hands", "waist", "legs", "feet")
LISTS = [("armor", s, c) for s in ARMOR for c in ("Leather", "Mail")]
LISTS += [("armor", s, "") for s in ("back", "neck", "finger", "trinket")]
LISTS += [("weapons", s, "") for s in ("two-hand", "one-hand", "main-hand", "off-hand", "ranged")]

# Gear of the honor ranks takes a climb of its own.
RANKS = re.compile("(Premier|Knight|Legionnaire|Champion|Lieutenant|Blood Guard|Stone Guard|Centurion|Sergeant|Senior Sergeant|First Sergeant|Marshal|Field Marshal|Grand Marshal|General|Warlord|High Warlord|Outrider|Sentinel|Master Sergeant|Scout|Commander|Captain)('s)?[ -]")

def get(path, name):
    file = CACHE / (name + ".json")
    if file.exists():
        return json.loads(file.read_text())
    req = urllib.request.Request(API + path, headers={"User-Agent": "gear-list-builder/1.0"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                got = json.load(r)
            break
        except OSError:
            if attempt == 3:
                raise
            time.sleep(30)
    time.sleep(3.1)
    CACHE.mkdir(parents=True, exist_ok=True)
    file.write_text(json.dumps(got))
    return got

def candidates():
    out = {}
    for tab, slot, kind in LISTS:
        for quality in (3, 4):
            page, pages = 1, 1
            while page <= pages:
                query = {"page": page, "tab": tab, "slot": slot, "quality": quality, **({"subclass": kind} if kind else {})}
                got = get("list?" + urllib.parse.urlencode(query), "list-%s-%s-%d-%d" % (slot, kind or "all", quality, page))
                for i in got["items"]:
                    if i["itemLevel"] in LEVELS and i["requiredLevel"] <= 60 and i["subclass"] not in WITHOUT and not RANKS.match(i["name"]):
                        out[i["id"]] = i
                pages, page = got["pages"], page + 1
    return out

# What a point is worth, in attack power. A Hunter gets 2 ranged and 1 melee attack power from a point of Agility, and 1% critical
# strike from 53 points. 10 points of Hit or Crit are 1%. 1 damage a second is 14 attack power.
AGI, STR, INT, STA, HIT, CRIT, AP, RANGED_AP = 3, 4, 5, 7, 31, 32, 38, 39
RANGED = {AGI: 2.5, INT: 0.3, STA: 0.1, HIT: 2.8, CRIT: 2.6, AP: 1, RANGED_AP: 1}
MELEE = {AGI: 1.5, STR: 1, STA: 0.1, HIT: 2.8, CRIT: 2.6, AP: 1}
CAP = 80 # points of Hit: every blow lands on an enemy of level 62, and more is worth little
ARMORED = 0.05 # a point of armor: mail has about twice that of leather, so leather has to be clearly better
BUILDS = {"ranged": (RANGED, {"Ranged": 14}), "two": (MELEE, {"Weapon": 14, "Ranged": 2}), "dual": (MELEE, {"Weapon": 14, "Off": 7, "Ranged": 2})}
SLOTS = ["Head", "Neck", "Shoulder", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet", "Finger", "Finger", "Trinket", "Trinket", "Weapon", "Off", "Ranged"]
SLOT = {"finger": "Finger", "main-hand": "Weapon", "two-hand": "Weapon", "one-hand": "Weapon", "off-hand": "Off", "ranged": "Ranged", "back": "Back", "neck": "Neck", "trinket": "Trinket", **{s: s.capitalize() for s in ARMOR}}

# The dungeons the addon leads to, by the source's names, and the others. Places that are not named here are raids or not open.
DUNGEONS = {"lower-blackrock-spire": "lbrs", "upper-blackrock-spire": "ubrs", "dire-maul-east": "dmeast", "dire-maul-west": "dmwest", "dire-maul-north": "dmnorth", "scholomance": "scholo",
    "stratholme-main-gate": "stratlive", "stratholme-service-gate": "stratdead", "blackrock-depths": "brd", "sunken-temple": "st", "blackmaw-hold": "blackmaw", "the-shapers-terrace": "shaper", "maraudon": None}
SIDES = {"Darkspear Raiders": "Horde", "Theramore Expeditionary Force": "Alliance", "Frostwolf Clan": "Horde", "Stormpike Guard": "Alliance", "The Defilers": "Horde", "The League of Arathor": "Alliance", "Warsong Outriders": "Horde", "Silverwing Sentinels": "Alliance"}
STANDING = {"Friendly": 3000, "Honored": 9000, "Revered": 21000, "Exalted": 42000}
# The game translates the names it has an id for.
FACTIONS = {"Argent Dawn": 529, "Timbermaw Hold": 576, "Thorium Brotherhood": 59, "Cenarion Circle": 609, "Stormpike Guard": 730, "Frostwolf Clan": 729, "The League of Arathor": 509, "The Defilers": 510, "Silverwing Sentinels": 890, "Warsong Outriders": 889}
CLOSED = {"Zandalar Tribe", "Brood of Nozdormu", "Hydraxian Waterlords"} # their raids are not open

def db(tab):
    file = ROOT / "build" / "metaforge" / (tab + ".json")
    if file.exists():
        return json.loads(file.read_text())
    out, page, pages = [], 1, 1
    while page <= pages:
        req = urllib.request.Request("https://metaforge.app/api/wow-forever/db/%s?perPage=200&page=%d" % (tab, page), headers={"User-Agent": "gear-list-builder/1.0"})
        with urllib.request.urlopen(req, timeout=60) as r:
            got = json.load(r)
        out, pages, page = out + got["entries"], got["pages"], page + 1
        time.sleep(3.1)
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(json.dumps(out))
    return out

class World:
    def __init__(self):
        self.boss, self.quests, self.trash, self.rewards = {}, {}, {}, {}
        for d in db("dungeons"):
            if d["slug"] in DUNGEONS:
                for b in d.get("bosses") or []:
                    self.boss[b["name"]] = (DUNGEONS[d["slug"]], d["name"])
                for t in d.get("trash") or []:
                    self.trash.setdefault(t["item_id"], set()).add((DUNGEONS[d["slug"]], d["name"]))
        # A quest for both factions can follow one that is only for one of them.
        text = (ROOT / "AttuneEndgame" / "Data" / "Quests.lua").read_text()
        known = {int(n): (re.search(r'side = "(\w+)"', rest), re.search(r"after = \{([^}]*)\}", rest)) for n, rest in re.findall(r"^    \[(\d+)\] = (.*)$", text, re.M)}
        def faction(n, seen=()):
            side, after = known.get(n, (None, None))
            if side: return side[1]
            found = {faction(int(a), seen + (n,)) for a in re.findall(r"\d+", after[1] if after else "") if int(a) not in seen}
            return found.pop() if len(found) == 1 else None
        for q in db("quests"):
            ids = [q] + (q.get("variants") or [])
            if q.get("side") not in ("Alliance", "Horde"):
                q["side"] = faction(q.get("id")) or q.get("side")
            self.quests[q["slug"]] = {"ids": [v["id"] for v in ids if v.get("id")], "zone": q.get("zone"), "side": q.get("side"), "classes": q.get("classes") or []}
            for r in ((q.get("rewards") or {}).get("items") or []) + ((q.get("rewards") or {}).get("choice_items") or []):
                self.rewards.setdefault(r["item_slug"], []).append({"kind": "quest", "link": q["slug"], "text": ""})
        self.about = {n["name"]: n for n in db("npcs")}
        self.npcs = {name: n.get("id") for name, n in self.about.items()}
        self.items = {}

def source(i, world):
    """Where an item comes from, as the addon says it, or None when it is out of reach before raids."""
    drops = i.get("dropped_by") or []
    for d in sorted(drops, key=lambda d: -(d.get("probability") or 0)):
        if d["unit_name"] in world.boss:
            key, name = world.boss[d["unit_name"]]
            boss = next((x["unit_id"] for x in drops if x["unit_name"] == d["unit_name"] and x.get("unit_id")), None)
            return {"from": "drop", "at": key, "place": None if key else name, "boss": boss}
    got = i.get("obtained_from") or []
    if any(g["text"] == "Found in Chest of The Seven" for g in got):
        return {"from": "drop", "at": "brd", "boss": 9039} # Doom'rel, the last of the seven
    if any(g["text"] == "Found in Tribute" for g in got):
        return {"from": "drop", "at": "dmnorth", "chest": True}
    if i["id"] in REWARDS:
        own = REWARDS[i["id"]]
        return {"from": "quest", "quests": own["Alliance"] + own["Horde"], "own": own, "side": None}
    if i["id"] in DUNGEON_SET_2:
        return {"from": "set"}
    quests, sides, own = [], set(), {"Alliance": [], "Horde": []}
    for g in got or world.rewards.get(i["slug"], []):
        q = world.quests.get(g.get("link")) if g["kind"] == "quest" else None
        if q and not (q["classes"] and "Hunter" not in q["classes"]):
            ids = [n for n in q["ids"] if not any(n in r for r in RAID_QUESTS) and n not in quests]
            quests += sorted(set(ids))
            if ids: sides.add(q["side"] if q["side"] in ("Alliance", "Horde") else None)
            for side in own:
                if q["side"] in (side, "Both", None): own[side] += sorted(set(ids))
    if quests:
        return {"from": "quest", "quests": quests, "own": own if own["Alliance"] != own["Horde"] and all(own.values()) else None, "side": sides.pop() if len(sides) == 1 else None}
    rep = i.get("required_reputation")
    if rep and rep["faction"] in CLOSED:
        return None
    shops = i.get("shop_sources") or []
    if shops:
        s = shops[0]
        cost = (s.get("cost_items") or [None])[0]
        battle = BATTLE.get((world.about.get(s["npc_name"]) or {}).get("subname"))
        if battle and not rep:
            return {"from": "rep", "npc": world.npcs.get(s["npc_name"]), "side": battle[1], "rep": (battle[0], 42000)}
        out = {"from": "rep" if rep else "buy", "npc": world.npcs.get(s["npc_name"]), "side": SIDES.get(rep["faction"]) if rep else None}
        if rep:
            out["rep"] = (FACTIONS.get(rep["faction"], rep["faction"]), STANDING.get(rep["standing"], 42000))
        if cost:
            out["cost"] = (cost["item_name"], cost["count"])
        return out
    for p in i.get("produced_by") or []:
        if p.get("profession") and not RAID_GOODS & {n["item_name"] for n in p.get("inputs") or []} and i["bonding"] == "Binds when equipped": # anyone can have it made
            return {"from": "craft", "trade": p["profession"]}
    if i["id"] in world.trash and i["bonding"] == "Binds when picked up":
        key, name = sorted(world.trash[i["id"]], key=str)[0]
        return {"from": "drop", "at": key, "place": None if key else name}
    if i["bonding"] == "Binds when equipped" and any("World drop" in g["text"] for g in got):
        return {"from": "world"}

# What only raids give, or what came with raids that are not open: Onyxia, Zul'Gurub, Ahn'Qiraj, Naxxramas.
RAID_QUESTS = [range(7490, 7498), range(7780, 7800), range(8000, 8802), range(9023, 9300)]
RAID_GOODS = {"Core Leather", "Lava Core", "Fiery Core", "Blood of the Mountain", "Sulfuron Ingot", "Primal Bat Leather", "Primal Tiger Leather", "Bloodvine", "Souldarite", "Frozen Rune",
    "Scale of Onyxia", "Nexus Crystal", "Heavy Silithid Carapace", "Large Obsidian Shard", "Small Obsidian Shard", "Silithid Chitin", "Light Silithid Carapace"}
# Who sells for the reputation of a battleground, where the source names none: reputation, faction.
BATTLE = {"Silverwing Supply Officer": (890, "Alliance"), "Warsong Supply Officer": (889, "Horde"), "League of Arathor Supply Officer": (509, "Alliance"), "Defilers Supply Officer": (510, "Horde"),
    "Stormpike Supply Officer": (730, "Alliance"), "Frostwolf Supply Officer": (729, "Horde"), "Stormpike Quartermaster": (730, "Alliance"), "Frostwolf Quartermaster": (729, "Horde")}
# Rewards the source does not name.
REWARDS = {279910: {"Alliance": [95925], "Horde": [95926]}}
DUNGEON_SET_2 = range(226880, 226890) # the Beastmaster pieces of WoW Forever

def worth(text, melee):
    """An effect that is no plain stat, in attack power. A chance on hit is taken as 1.5 times a minute."""
    m = re.search(r"chance to (?:deal|inflict)\w* (\d+) to (\d+)", text)
    if m:
        return (int(m[1]) + int(m[2])) / 2 * 1.5 / 60 * 14
    m = re.search(r"(?:Increases|increases) (?:ranged |melee |your )?attack power by (\d+).*? for (\d+) sec", text, re.I)
    if m:
        return int(m[1]) * min(1, int(m[2]) / 120)
    m = re.search(r"critical strike chance against \w+ by (\d+)% for (\d+) sec", text, re.I)
    if m:
        return int(m[1]) * 26 * int(m[2]) / 120
    m = re.search(r"critical strike with melee and ranged attacks by (\d+)%", text, re.I)
    if m:
        return int(m[1]) * 26
    return 25 if melee and "1 extra attack" in text else 0

def bonus(text):
    """A set bonus as points of a stat."""
    for pattern, stat, each in ((r"chance to hit by (\d+)%", HIT, 10), (r"critical strike by (\d+)%", CRIT, 10), (r"\+(\d+) Attack Power", AP, 1), (r"\+(\d+) Agility", AGI, 1)):
        m = re.search(pattern, text, re.I)
        if m:
            return stat, int(m[1]) * each
    return None, 0

def total(outfit, build):
    weights, dps = BUILDS[build]
    points, value, sets = {}, 0.0, {}
    for slot, i in outfit:
        value += (i.get("armor") or 0) * ARMORED
        for s in i["stats"] or []:
            points[s["stat"]] = points.get(s["stat"], 0) + s["value"]
        if slot in dps and i.get("damage"):
            value += i["damage"]["dps"] * dps[slot]
        if slot == "Trinket" or slot in dps:
            value += sum(worth(e.get("text") or "", build != "ranged") for e in i.get("effects") or [] if e.get("trigger") != "Use" or slot == "Trinket")
        if i.get("set"):
            sets.setdefault(i["set"]["id"], (i["set"], set()))[1].add(i["id"])
    for s, ids in sets.values():
        for b in s.get("bonuses") or []:
            if len(ids) >= b["pieces"]:
                stat, n = bonus(b["text"])
                points[stat] = points.get(stat, 0) + n
    hit = points.pop(HIT, 0)
    return value + sum(weights.get(k, 0) * v for k, v in points.items()) + weights[HIT] * min(hit, CAP)

def outfit(pool, build):
    """The best outfit: one piece after another is exchanged until nothing gets better, begun from every set."""
    slots = [s for s in SLOTS if s != "Off" or build == "dual"]
    def fits(slot, i):
        if slot == "Off":
            return i["slotSlug"] in ("one-hand", "off-hand")
        if slot == "Weapon":
            return i["slotSlug"] in (("one-hand", "main-hand") if build == "dual" else ("two-hand",))
        return SLOT[i["slotSlug"]] == slot
    choice = [[i for i in pool if fits(s, i)] for s in slots]
    best = None
    for begin in [None] + sorted({i["set"]["id"] for i in pool if i.get("set")}):
        have = [max([c for c in choice[n] if begin and c.get("set") and c["set"]["id"] == begin] or [None], key=lambda c: c["itemLevel"] if c else 0) for n in range(len(slots))]
        if begin:
            seen = set()
            for n, c in enumerate(have):
                if c and c["id"] in seen: have[n] = None
                elif c: seen.add(c["id"])
        value, better = -1, True
        while better:
            better = False
            for n in range(len(slots)):
                for c in choice[n]:
                    if any(k != n and h and h["id"] == c["id"] for k, h in enumerate(have)): continue
                    new = have[:n] + [c] + have[n + 1:]
                    v = total([(slots[k], h) for k, h in enumerate(new) if h], build)
                    if v > value + 1e-6:
                        have, value, better = new, v, True
        if best is None or value > best[0]:
            best = (value, have)
    return best

def main():
    found = candidates()
    if "--fetch" in sys.argv:
        for n, i in enumerate(sorted(found)):
            get(str(i), str(i))
            if n % 50 == 0:
                print(n, "of", len(found), flush=True)
        print("done", len(found), flush=True)
        return
    world, pool, lost = World(), [], []
    for n in sorted(found):
        if not (CACHE / (str(n) + ".json")).exists():
            if "--part" in sys.argv: continue
            sys.exit("%d is missing: run --fetch first" % n)
        i = get(str(n), str(n))["item"]
        if i.get("usable_by") and "Hunter" not in i["usable_by"] or i.get("allowableClasses") and 3 not in i["allowableClasses"] and "Hunter" not in i["allowableClasses"] or i.get("ptr_only"):
            continue
        i["source"] = source(i, world)
        (pool if i["source"] else lost).append(i)
    easy = lambda i: i["source"]["from"] in ("drop", "quest", "buy", "craft") and i["quality"] == 3
    lists, used = {}, {}
    for side in ("Alliance", "Horde"):
        mine = [i for i in pool if i["source"].get("side") in (None, side)]
        for build in BUILDS:
            for name, part in (("easy", [i for i in mine if easy(i)]), ("best", mine)):
                value, have = outfit(part, build)
                lists[build, name, side] = [i["id"] for i in have if i]
                used.update({i["id"]: i for i in have if i})
                print("==", side, build, name, round(value))
                for i in have:
                    if i: print("  ", round(total([(SLOT[i["slotSlug"]], i)], build)), i["slot"], "|", i["name"], i["id"], i["itemLevel"], "|", {k: v for k, v in i["source"].items() if v})
    if "--lost" in sys.argv:
        for i in sorted(lost, key=lambda i: -total([(SLOT[i["slotSlug"]], i)], "ranged"))[:40]:
            print("no source:", i["name"], i["id"], i["slot"], i["itemLevel"], round(total([(SLOT[i["slotSlug"]], i)], "ranged")), [g["text"] for g in i.get("obtained_from") or []][:2], [(d["unit_name"], d.get("zone")) for d in i.get("dropped_by") or []][:2], i.get("required_reputation"))
    if "--part" not in sys.argv:
        write(lists, used)

COIN = {"Tarnished Undermine Real": 226404}

def lua(i):
    s = i["source"]
    out = ['slot = "%s"' % SLOT[i["slotSlug"]], 'from = "%s"' % s["from"]]
    for key in ("at", "place", "trade"):
        if s.get(key):
            out.append('%s = "%s"' % (key, s[key]))
    for key in ("boss", "npc"):
        if s.get(key):
            out.append("%s = %d" % (key, s[key]))
    if s.get("chest"):
        out.append("chest = true")
    if s.get("quests"):
        ids = lambda list: "{ %s }" % ", ".join(map(str, list))
        out.append("quests = " + ("{ Alliance = %s, Horde = %s }" % (ids(s["own"]["Alliance"]), ids(s["own"]["Horde"])) if s.get("own") else ids(s["quests"])))
    if s.get("rep"):
        out.append("rep = { %s, %d }" % (json.dumps(s["rep"][0]), s["rep"][1]))
    if s.get("cost") and s["cost"][0] in COIN:
        out.append("cost = { %d, %d }" % (COIN[s["cost"][0]], s["cost"][1]))
    return "{ %s }" % ", ".join(out)

def write(lists, used):
    out = ["-- Generated by tools/build_gear.py. Do not edit.", "-- Data: MetaForge, https://metaforge.app",
        "-- lists: by class and build, what is easier to get and the best before raids. A list can differ by faction.",
        "-- items: where a piece is worn and comes from. at = a key in Data/Instances.lua, place = a dungeon the addon does not lead to.",
        "local _, ns = ...", "ns.GearData = {", '    lists = { HUNTER = { first = "ranged", order = { "ranged", "two", "dual" },']
    for build in BUILDS:
        parts = []
        for name in ("easy", "best"):
            a, h = (", ".join(map(str, lists[build, name, side])) for side in ("Alliance", "Horde"))
            parts.append("%s = { %s }" % (name, a if a == h else "Alliance = { %s }, Horde = { %s }" % (a, h)))
        out.append("        %s = { %s }," % (build, ",\n            ".join(parts)))
    out += ["    } },", "    items = {"] + ["        [%d] = %s, -- %s" % (n, lua(used[n]), used[n]["name"]) for n in sorted(used)] + ["    },", "}", ""]
    (ROOT / "AttuneEndgame" / "Data" / "Gear.lua").write_text("\n".join(out))

main()
