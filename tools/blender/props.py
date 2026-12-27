"""Ruins, wrecks, deposits, landmarks and things worth picking up."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
out = sys.argv[sys.argv.index('--') + 1]; reset(); O = []; D = {}
def r(n, ao=12, d=2.0):
    def w(f): D[n] = (f, ao, d); return f
    return w
def rough(k, a=.05, seed=1, m0='ruin'):
    """nudge stone vertices so nothing is quite straight any more"""
    from mathutils import noise
    for i, p in enumerate(k.v): q = p * .35 + V((seed, 0, 0)); k.v[i] = p + V((noise.noise(q), noise.noise(q + V((9, 0, 0))), noise.noise(q + V((0, 9, 0))) * .6)) * a
def morse(k, c, s, R=None, h=.5, code='-.-/-../-./-.-.'):
    """K D N C. Cut into nearly everything."""
    R = R or Matrix.Identity(3); tot = sum(.5 if ch == '/' else (.93 if ch == '-' else .43) for ch in code); W = s; s = s / tot; x = 0; h = h * 1.6
    for ch in code:
        if ch == '/': x += .5 * s; continue
        L = (.75 if ch == '-' else .25) * s; k.box(V(c) + R @ V((x + L / 2, 0, 0)), (L, .06, h * s * .3), 'inlay', .01, R, gl=1, grid=99); x += L + .18 * s
# ---- the old stone
@r('ruin_arch', d=4)
def _(k):
    P = [(4.6 * math.cos(math.pi * t / 13), 0, 3.4 + 5.2 * math.sin(math.pi * t / 13)) for t in range(14)]
    for i, (a, b) in enumerate(zip(P, P[1:])): m = (V(a) + V(b)) / 2; q = math.degrees(math.atan2(b[2] - a[2], b[0] - a[0])); k.box(m, ((V(b) - V(a)).length * 1.12, 2.0, 1.5), 'ruin', .12, ry(-q)); k.box(m + V((0, -1.02, 0)), ((V(b) - V(a)).length * .8, .06, .12), 'inlay', .01, ry(-q), gl=1, grid=99) if i % 3 else None
    for x in (-1, 1): k.box((x * 4.6, 0, 1.6), (1.7, 2.2, 4.4), 'ruin', .16, top=(.9, .94)); k.box((x * 4.6, 0, -.3), (2.6, 3.0, 1.2), 'ruin', .16)
    rough(k, .22, 3)
@r('ruin_pillar', d=3)
def _(k):
    k.cyl((0, 0, .2), 1.4, 1.2, 'ruin', n=9, bev=.12)
    for i in range(6): k.cyl((0, 0, 1.5 + i * 1.45), 1.0 - i * .03, 1.38, 'ruin', n=9, bev=.09, R=rz(i * 11)); k.tor((0, 0, 2.2 + i * 1.45), .98 - i * .03, .03, 'inlay', n=18, k=5, gl=1) if i % 2 else None
    k.cyl((0, 0, 9.8), 1.5, .7, 'ruin', n=9, bev=.12); rough(k, .16, 5)
@r('ruin_stump', d=2)
def _(k): k.cyl((0, 0, .2), 1.4, 1.2, 'ruin', n=9, bev=.12); [k.cyl((.1 * i, 0, 1.5 + i * 1.45), 1.0, 1.38, 'ruin', n=9, bev=.09, R=rz(i * 17) @ rx(i * 5)) for i in range(2)]; k.cyl((2.6, 1.0, .55), .95, 2.6, 'ruin', 'y', 9, .1, R=rx(88) @ ry(12)); k.cyl((-1.8, -2.2, .4), .9, 1.3, 'ruin', n=9, bev=.1, R=rx(70) @ ry(30)); rough(k, .2, 7)
@r('ruin_wall', d=3)
def _(k):
    rr = random.Random(2)
    for z in range(5):
        for x in range(6):
            if z > 5 - abs(x - 1.6) * 1.1 + rr.random(): continue
            k.box((-6.2 + x * 2.5 + (z % 2) * .9, rr.uniform(-.07, .07), .75 + z * 1.5), (2.42, 1.3, 1.42), 'ruin', .09)
    morse(k, (-5.2, -.72, 2.4), 7.5); rough(k, .14, 8)
@r('ruin_stele', d=2.5)
def _(k): k.box((0, 0, 3.6), (2.4, .9, 7.6), 'ruin', .14, top=(.72, .7)); k.box((0, 0, .1), (4, 2.6, .9), 'ruin', .16); k.tor((0, -.46, 5.2), .62, .05, 'inlay', 'y', 32, 6, gl=1, a0=0, a1=180); k.sph((0, -.42, 4.98), .1, 'inlay', 10, gl=1); [morse(k, (-.8, -.46 + .012 * i, 4.0 - i * .5), 1.6, code=c, h=.9) for i, c in enumerate(('-.-/-../-./-.-.', '-.-/./../.--.', '-../../.../-', '-././...-/./.-.', '-.-./---/--/.'))]; rough(k, .06, 12)
@r('ruin_disc', d=3)
def _(k): k.cyl((0, 0, .1), 8, .9, 'ruin', n=36, bev=.14); [k.tor((0, 0, .56), q, .05, 'inlay', n=64, k=5, gl=1, a0=g, a1=g + 290) for q, g in ((7, 20), (5.2, 140), (3.1, 260))]; k.cyl((0, 0, .8), 1.6, .6, 'ruin', n=9, bev=.1); [k.box((6 * math.cos(a), 6 * math.sin(a), 1.2), (1.4, .8, 1.6 + .5 * (i % 3)), 'ruin', .12, rz(math.degrees(a))) for i, a in enumerate([TAU * j / 9 for j in range(9)]) if i not in (2, 6)]; rough(k, .12, 14)
@r('ruin_dome', d=5)
def _(k):
    for i in range(10):
        if i in (3, 7): continue
        a = TAU * i / 10; P = spline([(9 * math.cos(a), 9 * math.sin(a), -.5), (9.4 * math.cos(a), 9.4 * math.sin(a), 5), (6 * math.cos(a), 6 * math.sin(a), 9.4), (2.4 * math.cos(a), 2.4 * math.sin(a), 11)], 10 if i not in (1, 5) else 10); P = P if i not in (1, 5) else P[:6]; k.tube(P, .8, 'ruin', 7, r1=.5 if len(P) > 6 else .7); k.tube([p * .945 for p in P[1:]], .07, 'inlay', 5, gl=1)
    k.tor((0, 0, 11), 2.6, .5, 'ruin', n=20, k=7); k.tor((0, 0, 5), 9.3, .35, 'ruin', n=40, k=6, a0=60, a1=300); k.cyl((0, 0, -.1), 10.5, .8, 'ruin', n=40, bev=.14); k.cyl((0, 0, .8), 2.2, 1.2, 'ruin', n=9, bev=.12); rough(k, .2, 17)
@r('ruin_stairs', d=3)
def _(k): [k.box((0, i * .8, .2 + i * .42), (6.4 - (i % 3) * .3, .95, .9 + i * .02), 'ruin', .07) for i in range(12)]; [k.box((x * 3.8, 4.4, 2.6), (1.1, 10, 1.6), 'ruin', .12, rx(27.6)) for x in (-1, 1)]; rough(k, .12, 19)
@r('ruin_bell', d=3)
def _(k): k.rev([(2.6, 0), (2.4, .5), (1.8, 2), (1.6, 3.6), (1.2, 4.6), (.02, 5)], 'brass', (0, 0, .2), 30, rx(38)); k.tor((0, 0, .2), 2.55, .16, 'brass', R=rx(38), n=36); k.tor((0, -.9, 1.5), 2.02, .05, 'inlay', R=rx(38), n=36, k=5, gl=1); k.box((3.4, 1, .4), (1.4, 1.8, 1.2), 'ruin', .14, rz(20)); rough(k, .08, 23)
# ---- the Fermata: an arc and a dot, three hundred metres across
@r('fermata', ao=8, d=20)
def _(k):
    n = 34; R = 150
    for i in range(n): a = math.pi * (i + .5) / n; c = V((R * math.cos(a), 0, R * math.sin(a) * .82 - 6)); w = 9 + 13 * math.sin(a) ** 1.5; k.box(c, (15.2, w * .8, w), 'ruin', .8, ry(-math.degrees(math.atan2(math.cos(a) * .82, -math.sin(a)))), grid=6); (k.box(V((c.x * (1 - w * .52 / R), 0, c.z * (1 - w * .52 / R))), (12, 1.0, .5), 'inlay', .05, ry(-math.degrees(math.atan2(math.cos(a) * .82, -math.sin(a)))), gl=1, grid=99))
    k.sph((0, 0, 40), 13, 'fermdot', 40, gl=1); [k.anim(SPY, .04 * (1 if i % 2 else -1), (0, 0, 0)).tor((0, 0, 40), 18 + i * 5, .5, 'ruin' if i != 1 else 'brass', R=rx(12 * i - 10), n=72, k=8).still() for i in range(3)]; rough(k, .9, 31)
@r('gate_rim', d=5)
def _(k): [k.box((x * 9, 0, 11), (5, 6, 24), 'ruin', .4, top=(.7, .8)) for x in (-1, 1)]; k.box((0, 0, 24.5), (26, 6.4, 4.6), 'ruin', .4, top=(.9, .9)); [k.strip((x * 6.45, -3.0, 9), (.16, .1, 16), 'inlay') for x in (-1, 1)]; k.tor((0, -3.24, 24.6), 1.5, .16, 'inlay', 'y', 36, 6, gl=1, a0=0, a1=180); k.sph((0, -3.2, 24.0), .24, 'inlay', 10, gl=1); rough(k, .3, 37)
@r('gate_door', d=5)
def _(k): [k.box((x * 3.35, 0, 10.8), (6.6, 1.6, 22), 'ruin', .2) for x in (-1, 1)]; [k.tor((0, -.86, 10.5), q, .12, 'inlay', 'y', 60, 6, gl=1) for q in (2.2, 3.6, 5.2)]; morse(k, (-4.2, -.86, 3.4), 8.4)
# ---- ours
@r('wreck_pod', d=1.6)
def _(k): R = rx(24) @ ry(14); k.rev([(.4, -1.6), (1.4, -1.3), (1.75, -.3), (1.7, 1.0), (1.1, 2.1), (.6, 2.5)], 'paint', (0, 0, 1.0), 18, R, wob=lambda a, z: 1 - .16 * max(0, math.sin(a * 2 + z)) ** 3); [k.tor(R @ V((0, 0, z)) + V((0, 0, 1)), q, .07, 'steel', R=R, n=28, k=6) for z, q in ((-.3, 1.78), (1.0, 1.73))]; k.box((.3, -1.6, 1.4), (1.2, .24, 1.6), 'dark', .06, R); k.box((1.8, -2.6, .12), (1.3, 1.6, .12), 'paint', .04, rz(24) @ rx(4)); k.elbow([(-1.2, -.8, .6), (-2.0, -1.4, .3), (-2.8, -1.2, .1)], .08, 'copper', fl=False); k.sph((.3, -1.8, 2.2), .1, 'state', 10, gl=1); k.box((-2.2, .6, .25), (1.0, .7, .6), 'paint2', .06, rz(30)); [k.sph((2.0 * math.cos(q), 2.0 * math.sin(q), -.1), .7, 'ruin', 8, (1, 1, .5)) for q in (0, 1.3, 2.6, 4.4)]
@r('wreck_ship', d=5)
def _(k):
    k.cyl((0, 0, 3.0), 5, 20, 'paint', 'y', 28, .3, hs=6); [k.tor((0, y, 3), 5.1, .28, 'steel', 'y', 40, 8) for y in (-9, -4, 1, 6)]; [k.tor((0, 10.5 + i * 2.2, 3), 4.9 - i * .1, .22, 'dark', 'y', 40, 6, a0=30 * i, a1=300 - 24 * i) for i in range(4)]; [k.tube([(4.8 * math.cos(q), 10, 3 + 4.8 * math.sin(q)), (4.7 * math.cos(q), 10 + 3 + 4 * ((i * 7) % 3), 3 + 4.6 * math.sin(q))], .14, 'dark', 6) for i, q in enumerate([TAU * j / 9 for j in range(9)])]
    k.horn((0, -10, 3), (0, -1, .06), 3.6, 5, 'dark', .6, k=2, n=30); [k.box((x * 5.0, -2, 4), (.2, 3, 1.6), 'glass', .05, grid=99) for x in (-1, 1)]; k.box((7.6, 4, .5), (6, 3.4, .24), 'paint', .06, rz(28) @ ry(9)); k.box((-6.4, -7, 1.0), (2.6, 2.6, 2.4), 'paint2', .14, rz(18) @ rx(8)); k.elbow([(4.4, 7, 5), (6.4, 9, 3), (7, 12, .4)], .3, 'copper', fl=False); k.sph((0, -4, 8.1), .2, 'state', 10, gl=1); rough(k, .12, 41)
@r('grave', d=1)
def _(k): k.box((0, 0, .75), (.12, .1, 1.6), 'steel', .02, ry(4)); k.box((0, 0, 1.2), (.7, .09, .12), 'steel', .02, ry(4)); k.sph((0, .1, 0), .5, 'ruin', 10, (1, 1.6, .4)); [k.box((-.24 + i * .06, -.06, 1.2), (.014, .01, .09), 'inlay', 0, gl=.6, grid=99) for i in range(4)]; k.sph((0, 0, 1.72), .17, 'paint', 14, (1, 1, .8)); k.sph((0, -.07, 1.72), .14, 'glass', 12)
@r('note', d=.5)
def _(k): k.anim(BOBY, .0, (0, 0, 0)); k.rev([(.02, -.5), (.2, -.12), (.17, .2), (.02, .6)], 'cantite', (0, 0, .9), 6, gl=1); k.anim(SPY, .5, (0, 0, 0)); k.tor((0, 0, .9), .42, .018, 'brass', R=rx(20), n=32, k=6); k.tor((0, 0, .9), .52, .012, 'inlay', R=rx(-34), n=32, k=5, gl=1); k.still(); [k.sph((.5 * math.cos(q), .5 * math.sin(q), .02), .2, 'ruin', 8, (1, 1, .6)) for q in (0, 1.4, 2.7, 4.0, 5.2)]
@r('reedlog', d=.4)
def _(k): k.box((0, 0, .26), (.34, .5, .4), 'dark', .04); k.box((0, 0, .5), (.28, .44, .1), 'paint', .03); [k.box((-.09 + i * .045, -.03 + i * .01, .57), (.028, .3 - i * .03, .02), 'brass', .004, grid=99) for i in range(5)]; k.strip((0, -.255, .3), (.2, .02, .06), 'state'); k.tube([(.12, .2, .5), (.12, .2, 1.1)], .008, 'steel', 5); k.sph((.12, .2, 1.12), .03, 'state', 8, gl=1)
@r('lootcrate', d=.8)
def _(k): k.box((0, 0, .5), (1.6, 1.0, .9), 'paint2', .08); k.box((0, 0, 1.0), (1.66, 1.06, .2), 'paint', .06); [k.box((x * .6, 0, .55), (.12, 1.06, 1.0), 'steel', .03) for x in (-1, 1)]; k.strip((0, -.52, .7), (.5, .04, .08), 'state')
# ---- deposits: 'orea' / 'oreb' take the resource's colours
def dep(k, seed, big):
    rr = random.Random(seed); k.rev([(5.4, -1.0), (4.6, .1), (3.4, .62), (2.2, .86), (.02, .95)], 'orerock', n=22, wob=lambda a, z: 1 + .13 * math.sin(a * 3 + seed) + .08 * math.sin(a * 7 + 1.3 * seed))
    for i in range(big):
        a = rr.uniform(0, TAU); q = 4.4 * math.sqrt(rr.random()); s = rr.uniform(.35, 1.0) * (1.25 - q / 6); z = .9 - q * .16; al = [rr.uniform(.7, 1.2) for _ in range(12)]
        k.rev([(s * .7, -s * .4), (s, s * .1), (s * .82, s * .7), (s * .3, s * 1.05), (.02, s * 1.1)], 'orea' if i % 3 else 'oreb', (q * math.cos(a), q * math.sin(a), z), 7, rx(rr.uniform(-24, 24)) @ ry(rr.uniform(-24, 24)), gl=.6, wob=lambda t, zz: al[int(t * 7 / TAU) % 7])
D['dep_ore'] = (lambda k: dep(k, 3, 30), 10, 1.4)
@r('dep_crystal', d=1.6)
def _(k):
    rr = random.Random(8); k.rev([(5.2, -1.0), (4.4, .1), (3.2, .5), (.02, .8)], 'orerock', n=20, wob=lambda a, z: 1 + .13 * math.sin(a * 3) + .08 * math.sin(a * 7))
    for i in range(30): a = rr.uniform(0, TAU); q = 3.9 * rr.random() ** .7; h = rr.uniform(1.0, 4.4) * (1.15 - q / 5); w = h * rr.uniform(.11, .17) + .1; k.rev([(w * .8, -.4), (w, h * .3), (w * .86, h * .76), (.02, h)], 'orea' if i % 4 else 'oreb', (q * math.cos(a), q * math.sin(a), .4), 6, rz(math.degrees(a)) @ ry(q * 11 + rr.uniform(-8, 8)), gl=1)
@r('dep_seep', d=1.6)
def _(k): k.rev([(5.4, -1.0), (4.8, .2), (3.9, .7), (3.1, .75), (2.6, .5)], 'orerock', n=26, wob=lambda a, z: 1 + .1 * math.sin(a * 3) + .06 * math.sin(a * 7)); k.cyl((0, 0, .46), 3.1, .1, 'orea', n=28, bev=0, gl=.5); rr = random.Random(5); [k.sph((rr.uniform(-1.8, 1.8), rr.uniform(-1.8, 1.8), .5), rr.uniform(.15, .5), 'orea', 12, (1, 1, .6), gl=.5) for _ in range(9)]
@r('dep_vent', d=2)
def _(k): [k.rev([(3.4 * s, -1), (2.4 * s, .6), (1.3 * s, 2.0), (.9 * s, 2.7), (.62 * s, 2.7), (.5 * s, 1.6)], 'orerock', p, 14, wob=lambda a, z: 1 + .1 * math.sin(a * 4) + .06 * math.sin(a * 9 + z * 3)) for p, s in (((0, 0, 0), 1), ((3.2, 1.2, 0), .5), ((-2.6, 2.0, 0), .42))]; [k.cyl((p[0], p[1], 2.2 * s), .6 * s, .1, 'orea', n=12, bev=0, gl=1) for p, s in (((0, 0, 0), 1), ((3.2, 1.2, 0), .5), ((-2.6, 2, 0), .42))]
@r('dep_mat', d=1)
def _(k): rr = random.Random(6); k.rev([(5.2, -.8), (4.6, .05), (3, .3), (.02, .45)], 'orea', n=24, wob=lambda a, z: 1 + .16 * math.sin(a * 5) + .08 * math.sin(a * 9)); [k.sph((q * math.cos(a), q * math.sin(a), .3), rr.uniform(.3, .8), 'oreb', 12, (1, 1, .7), gl=.6) for a, q in [(rr.uniform(0, TAU), 4 * rr.random() ** .6) for _ in range(20)]]
@r('nest', d=2)
def _(k): rr = random.Random(3); [k.rev([(.3, 0), (.22, rr.uniform(1, 2)), (.02, rr.uniform(2.6, 5))], 'shard', (2.8 * math.cos(a), 2.8 * math.sin(a), -.2), 5, rz(math.degrees(a)) @ ry(rr.uniform(14, 40)), gl=.3) for a in [TAU * i / 14 for i in range(14)]]; [k.sph((rr.uniform(-1.2, 1.2), rr.uniform(-1.2, 1.2), .3), .34, 'bio', 12, (1, 1, 1.3), gl=1) for _ in range(6)]
@r('metronome', ao=10, d=10)
def _(k):
    [k.tube([(x * 16, y * 16, 0), (x * 4, y * 4, 92)], 1.6, 'paint', 14, r1=.8) for x in (-1, 1) for y in (-1, 1)]; [k.tor((0, 0, z), 1.42 * (16 - 12 * z / 92), .5, 'brass', n=4, k=8, R=rz(45)) for z in (12, 34, 56, 78)]; k.cyl((0, 0, 94), 7, 4, 'brass', n=36, bev=.6); k.rev([(5, 96), (2, 102), (.2, 110)], 'brass', n=24); k.cyl((0, 0, 4), 13, 8, 'paint2', n=8, bev=.6)
    k.anim(SWZ, .34, (0, 0, 10)).cyl((0, -4, 50), .7, 84, 'steel', n=16); k.box((0, -4, 62), (8, 3, 9), 'brass', .8, top=(.6, 1)); k.sph((0, -4, 93), 1.6, 'state', 18, gl=1); k.cyl((0, -4, 10), 2.4, 2, 'brass', 'y'); k.still()
for n, (f, ao, d) in D.items(): k = K(n); f(k); k.home().still(); O.append(k.done(ao=ao, dist=d))
print('PROPS', {o.name: len(o.data.vertices) for o in O}); export(out, O)
