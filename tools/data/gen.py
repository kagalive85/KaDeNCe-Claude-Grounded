"""Builds game/data/content.json and proves that everything in it can be reached."""
import json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from items import SOLIDS, FLUIDS
from recipes import R, ALT
from buildings import B, NODES, FUEL, FLUID_FUEL
from progress import M, P, S, EQ, EQ_FREE
L = lambda s: [l for l in s.strip().splitlines() if l.strip()]
def amt(s):
    o = []
    for p in s.split(','):
        if p.strip():
            a, n = p.rsplit(' ', 1)
            if float(n) > 0: o.append([a.strip(), float(n) if '.' in n else int(n)])
    return o
items = {}
for l in L(SOLIDS):
    i, n, sh, a, b, st, t, d = l.split('|')
    items[i] = dict(name=n, shape=sh, a=a, b=b, stack=int(st), tier=int(t), desc=d, fluid=False)
for l in L(FLUIDS):
    i, n, a, g, t, d = l.split('|')
    items[i] = dict(name=n, shape='fluid', a=a, b=a, stack=0, tier=int(t), desc=d, fluid=True, gas=g == '1')
recipes = {}
def rec(i, name, rest, alt):
    m, t, a, b = rest.split(':')[:4]
    recipes[i] = dict(name=name, machine=m, time=float(t), inp=amt(a), out=amt(b), alt=alt)
for l in L(R):
    i, rest = l.split(':', 1); out = rest.split(':')[3].split(',')[0].rsplit(' ', 1)[0]
    nm = items[out]['name']
    if i in ('biomass_timber',): nm = 'Biomass (Timber)'
    if i == 'residual_fuel': nm = 'Residual Fuel'
    if i == 'resin_plastic': nm = 'Resin Plastic'
    if i.startswith('uncan_'): nm = 'Uncan ' + nm
    rec(i, nm, rest, False)
for l in L(ALT):
    i, n, rest = l.split('|')
    rec(i, n, rest, True)
recipes['poultice'] = dict(name='Marrow Poultice', machine='bench', time=2.0, inp=[['marrowfruit', 2], ['reedpulp', 10]], out=[['poultice', 1]], alt=False)
builds = {}
def ports(kind, w, d, h, bi, bo, pi, po, id):
    out = []
    def row(n, z, dirz, k, dr, x0=0.0, span=None):
        span = span or max(0.0, min(w - 3.0, 4.0 * (n - 1)))
        for q in range(n):
            x = x0 + (0 if n == 1 else -span / 2 + span * q / (n - 1))
            out.append(dict(k=k, d=dr, p=[round(x, 2), 1.0, z], n=[0, 0, dirz]))
    if kind in ('splitter', 'smart'):
        return [dict(k='belt', d='in', p=[0, 1, 2], n=[0, 0, 1]), dict(k='belt', d='out', p=[0, 1, -2], n=[0, 0, -1]), dict(k='belt', d='out', p=[-2, 1, 0], n=[-1, 0, 0]), dict(k='belt', d='out', p=[2, 1, 0], n=[1, 0, 0])]
    if kind == 'merger':
        return [dict(k='belt', d='in', p=[0, 1, 2], n=[0, 0, 1]), dict(k='belt', d='in', p=[-2, 1, 0], n=[-1, 0, 0]), dict(k='belt', d='in', p=[2, 1, 0], n=[1, 0, 0]), dict(k='belt', d='out', p=[0, 1, -2], n=[0, 0, -1])]
    if id == 'junction': return [dict(k='pipe', d='any', p=[x, 1, z], n=[x and x // abs(x), 0, z and z // abs(z)]) for x, z in ((0, 1), (0, -1), (1, 0), (-1, 0))]
    # belts and pipes share an edge: pipes sit to the right of belts
    tot_i, tot_o = bi + pi, bo + po
    def edge(nb, np, z, dz, db, dp):
        n = nb + np
        if not n: return
        span = min(w - 3.0, 4.0 * (n - 1))
        for q in range(n):
            x = 0 if n == 1 else -span / 2 + span * q / (n - 1)
            b = q < nb
            out.append(dict(k='belt' if b else 'pipe', d=db if b else dp, p=[round(x, 2), 1.0, z], n=[0, 0, dz]))
    if kind == 'tank': edge(0, pi, d / 2, 1, 'in', 'any'); edge(0, po, -d / 2, -1, 'out', 'any')
    elif kind in ('platform', 'fplatform'):
        s = w / 2
        for q, z in enumerate((-7, 7)):
            k = 'belt' if kind == 'platform' else 'pipe'
            out.append(dict(k=k, d='in' if k == 'belt' else 'in', p=[s, 1, z], n=[1, 0, 0]))
        for q, z in enumerate((-2.5, 2.5)):
            k = 'belt' if kind == 'platform' else 'pipe'
            out.append(dict(k=k, d='out', p=[s, 1, z], n=[1, 0, 0]))
    else: edge(bi, pi, d / 2, 1, 'in', 'in'); edge(bo, po, -d / 2, -1, 'out', 'out')
    return out
for l in L(B):
    i, n, c, k, sz, pw, sp, be, pi, cost, desc = l.split('|')
    w, d, h = map(float, sz.split(',')); a, b = map(int, be.split(',')); e, f = map(int, pi.split(','))
    builds[i] = dict(name=n, cat=c, kind=k, size=[w, d, h], power=float(pw), param=float(sp), ports=ports(k, w, d, h, a, b, e, f, i), cost=amt(cost), desc=desc)
tiers = []
for l in L(M):
    t, i, n, s, c, u, d = l.split('|')
    tiers.append(dict(tier=int(t), id=i, name=n, time=int(s), cost=amt(c), unlocks=u.split(), desc=d))
phases = []
for l in L(P):
    n, nm, parts, t = l.split('|')
    phases.append(dict(n=int(n), name=nm, parts=amt(parts), tiers=[int(x) for x in t.split(',') if x != '-']))
research = []
for l in L(S):
    tr, i, n, pre, s, c, u, d = l.split('|')
    research.append(dict(tree=tr, id=i, name=n, pre=None if pre == '-' else pre, time=int(s), cost=amt(c), unlocks=u.split(), desc=d))
equip = {}
for l in L(EQ):
    i, n, c, sl, d = l.split('|')
    equip[i] = dict(name=n, cost=amt(c), slot=sl, desc=d)
START = ['r:iron_ingot', 'r:iron_plate', 'r:iron_rod', 'b:hub']
HAND = ['iron_ingot', 'iron_plate', 'iron_rod', 'copper_ingot', 'wire', 'cable', 'screw', 'concrete', 'reinforced_plate', 'cog', 'rotor', 'modular_frame', 'biomass', 'biomass_timber', 'copper_sheet', 'poultice', 'rivets', 'quartz_crystal', 'silica', 'bearing', 'black_powder', 'iridine_bar', 'burst_clip', 'shard_clip', 'steel_pipe', 'motor', 'stator', 'steel_beam', 'biobrick']
# ---------- validation
err = []
for r, v in recipes.items():
    for a, _ in v['inp'] + v['out']:
        if a not in items: err.append(f'recipe {r}: unknown item {a}')
    if v['machine'] != 'bench':
        b = builds[v['machine']]; P_ = b['ports']
        cnt = lambda k, d: sum(1 for p in P_ if p['k'] == k and p['d'] == d)
        for side, d in ((v['inp'], 'in'), (v['out'], 'out')):
            s = sum(1 for a, _ in side if not items[a]['fluid']); f = len(side) - s
            if s > cnt('belt', d) or f > cnt('pipe', d): err.append(f"recipe {r}: {v['machine']} lacks {d} ports ({s} solid {f} fluid)")
for b, v in builds.items():
    for a, _ in v['cost']:
        if a not in items: err.append(f'building {b}: unknown item {a}')
unl = set(START); have = set(NODES) | {'water', 'reedpulp', 'timber', 'carapace', 'glowsac', 'marrowfruit', 'spent_thorium'}
have.discard('stillwater'); have |= {'stillwater'}
ok_t, ms, rs, ph = {0, 1, 2}, list(tiers), list(research), list(phases)
def flood():
    ch = True
    while ch:
        ch = False
        for r, v in recipes.items():
            if v['alt']: continue
            if ('r:' + r in unl) and all(a in have for a, _ in v['inp']) and (v['machine'] == 'bench' or r in HAND or 'b:' + v['machine'] in unl):
                for a, _ in v['out']:
                    if a not in have: have.add(a); ch = True
order = []
unl.add('r:poultice')
while True:
    flood(); n = len(ms) + len(rs) + len(ph)
    for m in list(ms):
        if m['tier'] in ok_t and all(a in have for a, _ in m['cost']) and not any(o['tier'] < m['tier'] and o['tier'] == 0 for o in ms if o is not m):
            unl |= set(m['unlocks']); ms.remove(m); order.append(m['id'])
    for m in list(rs):
        if (m['pre'] is None or m['pre'] not in [x['id'] for x in rs]) and all(a in have for a, _ in m['cost']): unl |= set(m['unlocks']); rs.remove(m)
    if ph and all(a in have for a, _ in ph[0]['parts']): ok_t |= set(ph[0]['tiers']); ph.pop(0)
    if len(ms) + len(rs) + len(ph) == n: break
for m in ms: err.append(f"milestone unreachable: {m['id']} missing {[a for a, _ in m['cost'] if a not in have]}")
for m in rs: err.append(f"research unreachable: {m['id']} missing {[a for a, _ in m['cost'] if a not in have]}")
for m in ph: err.append(f"phase unreachable: {m['name']} missing {[a for a, _ in m['parts'] if a not in have]}")
for i in items:
    if i not in have and i != 'spent_thorium': err.append(f'item never obtainable: {i}')
for b in builds:
    if 'b:' + b not in unl: err.append(f'building never unlocked: {b}')
    for a, _ in builds[b]['cost']:
        if a not in have: err.append(f'building {b} needs unobtainable {a}')
for r, v in recipes.items():
    if not v['alt'] and 'r:' + r not in unl: err.append(f'recipe never unlocked: {r}')
for u in unl:
    k, x = u.split(':')
    if (k == 'r' and x not in recipes) or (k == 'b' and x not in builds) or (k == 'e' and x not in equip and x != 'locomotive'): err.append(f'unlock points nowhere: {u}')
# sink value: raw 1-3, products = inputs * 1.35 spread over outputs
val = {k: 1.0 for k in NODES}; val.update(cantite=8, iridine=4, hushstone=3, monazite=4, ilmenite=2, bauxite=1.5, mycel=2, stillwater=1, murmur=2, reedpulp=.2, timber=1, carapace=20, glowsac=20, marrowfruit=5, water=0, spent_thorium=0)
for _ in range(60):
    for r, v in recipes.items():
        if v['alt'] or r.startswith('uncan') or r in ('residual_fuel', 'resin_plastic', 'biomass_timber'): continue
        if all(a in val for a, _ in v['inp']):
            c = sum(val[a] * n for a, n in v['inp']) * 1.3 + v['time'] * .1; tot = sum(n for _, n in v['out'])
            for a, _ in v['out']:
                if a not in val: val[a] = c / tot
for i in items: items[i]['sink'] = max(1, round(val.get(i, 1)))
out = dict(items=items, recipes=recipes, buildings=builds, milestones=tiers, phases=phases, research=research, equipment=equip, start=START + ['r:poultice'], hand=HAND, nodes=NODES, fuel=FUEL, fluid_fuel=FLUID_FUEL)
if err: print('\n'.join(err)); sys.exit(1)
json.dump(out, open(os.path.join(os.path.dirname(__file__), '../../game/data/content.json'), 'w'), separators=(',', ':'))
print(f"OK items={len(items)} recipes={len(recipes)} (alts {sum(v['alt'] for v in recipes.values())}) buildings={len(builds)} milestones={len(tiers)} research={len(research)}")
print('order:', ' '.join(order))
