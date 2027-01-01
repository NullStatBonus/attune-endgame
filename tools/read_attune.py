#!/usr/bin/env python3
"""Reads the chains of an installed Attune as text, for "make real". Attune's code is never run.

The result goes to build/, which git ignores. Attune has no license: never commit it.
Use: python3 tools/read_attune.py <Attune folder> <output file>
"""
import re, sys, json, pathlib
root, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
TOK = re.compile(r'''\s+|--\[\[.*?\]\]|--[^\n]*|(?P<s>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|(?P<n>-?\d+(?:\.\d+)?)|(?P<w>[A-Za-z_]\w*)|(?P<o>\.\.|[{}\[\]=,;().:+*/#<>~-])''', re.S)
def toks(t, i):
    while i < len(t):
        m = TOK.match(t, i)
        if not m: raise ValueError(t[i:i+60])
        i = m.end()
        if m.lastgroup: yield m.lastgroup, m.group(m.lastgroup)
class P:
    def __init__(s, t, i): s.g = toks(t, i); s.odd = []; s.c = next(s.g)
    def nx(s):
        c = s.c
        if c[0] is None: raise ValueError('the file ends inside a table')
        s.c = next(s.g, (None, None)); return c
    def val(s):
        k, v = s.c
        if v == '{': return s.tab()
        parts = []
        while s.c[1] not in (',', ';', '}', None):
            k, v = s.nx()
            if v == '[' and parts and parts[-1][0] == 'w':
                key = s.nx(); s.nx()
                if parts[-1][1] not in ('AttuneLang', 'L') or key[0] != 's': s.odd.append('%s[%s]' % (parts[-1][1], key[1]))
                parts[-1] = ('s', key[1] if key[0] == 's' else '""'); continue
            parts.append((k, v))
        if len(parts) == 1:
            k, v = parts[0]
            if k == 's': return json.loads(v) if v[0] == '"' else v[1:-1]
            if k == 'n': return float(v) if '.' in v else int(v)
            if v in ('true', 'false', 'nil'): return {'true': True, 'false': False, 'nil': None}[v]
        if parts and all(p[0] == 's' or p[1] == '..' for p in parts): return ''.join(json.loads(p[1]) for p in parts if p[0] == 's')
        s.odd.append(' '.join(p[1] for p in parts)[:80]); return None
    def tab(s):
        s.nx(); d, n = {}, 0
        while s.c[1] != '}':
            if s.c[1] == '[':
                s.nx(); k = s.nx()[1]; k = json.loads(k) if k[0] == '"' else int(k); s.nx(); s.nx(); d[k] = s.val()
            else:
                n += 1; save = s.c
                if save[0] == 'w':
                    s.nx()
                    if s.c[1] == '=': n -= 1; s.nx(); d[save[1]] = s.val()
                    elif s.c[1] == '[':
                        s.nx(); k = s.nx(); s.nx()
                        if save[1] not in ('AttuneLang', 'L') or k[0] != 's': s.odd.append('%s[%s]' % (save[1], k[1]))
                        d[n] = json.loads(k[1]) if k[0] == 's' else None
                    elif save[1] in ('true', 'false', 'nil'): d[n] = {'true': True, 'false': False, 'nil': None}[save[1]]
                    else: s.odd.append('word ' + save[1]); d[n] = s.val()
                else: d[n] = s.val()
            if s.c[1] in (',', ';'): s.nx()
        s.nx(); return d
def get(f, name):
    t = (root / f).read_text(encoding='utf-8', errors='replace')
    m = re.search(r'(?m)^(?:local )?' + re.escape(name) + r'\s*=\s*(?=\{)', t)
    if not m: raise SystemExit('%s has no table %s. Attune changed: update tools/read_attune.py.' % (f, name))
    p = P(t, m.end()); d = p.tab()
    print(f, name, len(d), 'unread:', sorted(set(p.odd))[:8], len(p.odd)); return d
def lua(v):
    if v is None: return 'nil'
    if v is True or v is False: return str(v).lower()
    if isinstance(v, str): return '"' + ''.join('\\%03d' % b if b < 32 or b in (34, 92) or b > 126 else chr(b) for b in v.encode()) + '"'
    if isinstance(v, dict): return '{' + ','.join('[%s]=%s' % (lua(k), lua(x)) for k, x in v.items()) + '}'
    return repr(v)
def cat(*ds):
    o = []
    for d in ds: # the game walks these lists from 1 and stops at a gap
        if set(d) != set(range(1, len(d) + 1)): raise SystemExit('A list of Attune has gaps or names. Attune changed: update tools/read_attune.py.')
    for d in ds: o += [d[k] for k in sorted(k for k in d if isinstance(k, int))]
    return {i + 1: v for i, v in enumerate(o)}
q = get('AttuneQuestGivers.lua', 'Attune_Data.questGivers')
for f, n in (('AttuneClassQuests.lua', 'classQuestGivers'), ('AttuneDungeonSet.lua', 'setQuestGivers')):
    for k, v in get(f, n).items(): q.setdefault(k, v)
data = {'attunes': cat(get('AttuneData.lua', 'Attune_Data.attunes'), get('AttuneClassQuests.lua', 'classAttunes'), get('AttuneDungeonSet.lua', 'setAttunes')),
        'steps': cat(get('AttuneData.lua', 'Attune_Data.steps'), get('AttuneClassQuests.lua', 'classSteps'), get('AttuneDungeonSet.lua', 'setSteps')), 'questGivers': q}
if len(data['steps']) < 1000 or len(data['attunes']) < 20: raise SystemExit('Too few steps or chains were read.')
print('givers without a spot:', [(k, {a: ('name' if isinstance(b, str) else b) for a, b in v.items()}) for k, v in q.items() if not (isinstance(v.get(2), (int, float)) and isinstance(v.get(3), (int, float)))][:40])
words, zones = {}, {}
for t in ('npcs', 'creatures'):
    for f in pathlib.Path('build/metaforge').glob(t + '*'):
        for n in re.finditer(r'\{[^{}]*"map_id": ?(\d+)[^{}]*\}', f.read_text()):
            z = re.search(r'"zone": ?"([^"]+)"', n[0])
            if z: zones[z[1]] = int(n[1])
if len(zones) < 20: raise SystemExit('No zones were read. Copy build/metaforge from another checkout, or run tools/build_quests.py.')
for s in data['steps'].values():
    if isinstance(s.get('LOCATION'), str): words[s['LOCATION']] = s['LOCATION']
out.with_name('attune.json').write_text(json.dumps(data)) # for tools/intake.py
out.write_text('return { data = %s, words = %s, zones = %s }\n' % (lua(data), lua(words), lua(zones)))
