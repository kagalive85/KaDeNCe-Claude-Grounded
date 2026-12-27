"""Belt items, one mesh per shape. Slots a / b take the item's own colours at load."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
out = sys.argv[sys.argv.index('--') + 1]; reset(); O = []; D = {}
def i(n):
    def w(f): D[n] = f; return f
    return w
def lump(k, c, r, seed, m, n=9):
    rnd = random.Random(seed); a = [rnd.uniform(.72, 1.18) for _ in range(40)]; k.rev([(r * math.sin(math.pi * t / 5) * a[t + 5], -r * .8 * math.cos(math.pi * t / 5)) for t in range(6)], m, c, n, rx(rnd.uniform(-60, 60)) @ rz(rnd.uniform(0, 360)), wob=lambda q, z: .82 + .3 * a[int(q * 9 / TAU) % 9 + 12])
@i('ore')
def _(k): lump(k, (0, 0, 1.7), 2.1, 1, 'a'); lump(k, (1.7, .8, 1.1), 1.4, 2, 'b'); lump(k, (-1.5, 1.1, 1.1), 1.4, 3, 'a'); lump(k, (-.6, -1.7, 1.0), 1.25, 4, 'b')
@i('crystal')
def _(k):
    for q, (x, y, r, h, t) in enumerate(((0, 0, .9, 5.2, 4), (1.2, .4, .62, 3.6, 24), (-1.1, .6, .7, 3.9, -22), (.3, -1.2, .55, 3.0, 14))): k.rev([(r * .7, 0), (r, h * .3), (r * .9, h * .72), (.02, h)], 'a' if q % 2 == 0 else 'b', (x, y, 0), 6, ry(t) @ rx(t * .4 * (-1) ** q), gl=1)
@i('fiber')
def _(k): [k.cyl(((j % 3 - 1) * 1.0, 0, .55 + (j // 3) * .95), .5, 5.4, 'a' if j % 2 else 'b', 'y', 8, .06) for j in range(8)]; [k.tor((0, y, 1.4), 1.75, .16, 'dark', 'y', 16, 6) for y in (-1.3, 1.3)]
@i('rod')
def _(k): [k.cyl((x, 0, z), .52, 6.2, 'a', 'y', 14, .1) for x, z in ((-1.1, .55), (0, .55), (1.1, .55), (-.55, 1.5), (.55, 1.5))]; [k.box((0, y, 1.0), (3.6, .35, 2.3), 'b', .1) for y in (-1.8, 1.8)]
@i('shell')
def _(k): [k.sph((0, -1.6 + j * 1.2, .3), 2.6 - j * .4, 'a' if j % 2 else 'b', 14, (1, 1, .75), a0=0) for j in range(4)]
@i('cell')
def _(k): k.cyl((0, 0, 2.6), 1.5, 4.2, 'a', n=20, bev=.2); k.cyl((0, 0, 2.6), 1.56, 1.8, 'glowb', n=20, bev=.05, gl=1); [k.cyl((0, 0, z), 1.7, .5, 'dark', n=20, bev=.1) for z in (.4, 4.8)]; k.cyl((0, 0, 5.3), .6, .6, 'brass', n=12)
@i('fruit')
def _(k): k.sph((0, 0, 1.9), 1.9, 'a', 18, (1, 1, 1.05)); k.sph((0, 0, 3.4), 1.2, 'b', 12, (1, 1, .5), a0=0); k.tube(spline([(0, 0, 3.6), (.2, 0, 4.6), (.9, 0, 5)], 6), .16, 'dark', 6)
@i('ingot')
def _(k): k.box((0, 0, .95), (2.7, 5.8, 1.9), 'a', .22, top=(.72, .86)); k.box((0, 0, 1.95), (1.2, 2.6, .16), 'b', .05)
@i('plate')
def _(k): [k.box((0, 0, .4 + j * .75), (4.8, 5.6, .5), 'a' if j != 1 else 'b', .12, rz(j * 5 - 5)) for j in range(3)]
@i('sheet')
def _(k): [k.box((0, 0, .2 + j * .42), (5.2, 5.8, .22), 'a' if j % 2 else 'b', .05, rz(j * 3 - 5)) for j in range(4)]
@i('rplate')
def _(k): k.box((0, 0, .7), (5.4, 5.4, .8), 'a', .2); k.box((0, 0, 1.3), (3.8, 3.8, .6), 'b', .16); [k.cyl((x * 2.1, y * 2.1, 1.3), .42, .6, 'steel', n=6, bev=.08) for x in (-1, 1) for y in (-1, 1)]
@i('screw')
def _(k):
    for x, y, a in ((-1.4, -1, 10), (.3, 1.2, 70), (1.6, -1.1, -40), (-.2, -.2, 130)): R = rz(a) @ rx(82); k.cyl(V((x, y, .8)), .42, 3.4, 'a', R=R, n=8, bev=.05); k.cyl(V((x, y, .9)) + R @ V((0, 0, 1.7)), .95, .6, 'b', R=R, n=6, bev=.1); [k.tor(V((x, y, .8)) + R @ V((0, 0, -1.4 + j * .5)), .42, .1, 'a', R=R, n=8, k=4) for j in range(5)]
@i('spool')
def _(k): [k.cyl((0, y, 2.3), 2.3, .45, 'dark', 'y', 24, .1) for y in (-2, 2)]; k.cyl((0, 0, 2.3), 1.7, 3.6, 'a', 'y', 24, .05); [k.tor((0, -1.5 + j * .5, 2.3), 1.7, .24, 'a' if j % 2 else 'b', 'y', 20, 6) for j in range(7)]
@i('coil')
def _(k): [k.tor((0, 0, .5 + j * .62), 2.1, .42, 'a' if j % 2 else 'b', n=24, k=8) for j in range(5)]; k.box((2.1, 0, 1.8), (.7, .9, 3.6), 'dark', .12)
@i('sack')
def _(k): k.rev([(1.6, 0), (2.5, .5), (2.6, 1.8), (2.2, 3.4), (1.0, 4.4), (.7, 4.8), (1.3, 5.5)], 'a', n=16, wob=lambda a, z: 1 + .06 * math.sin(a * 5 + z)); k.tor((0, 0, 4.7), .8, .2, 'b', n=12, k=6)
@i('gear')
def _(k): k.cyl((0, 0, .9), 2.0, 1.2, 'a', n=28, bev=.12); [k.box((2.3 * math.cos(a), 2.3 * math.sin(a), .9), (.9, .72, 1.2), 'a', .12, rz(math.degrees(a))) for a in [TAU * j / 12 for j in range(12)]]; k.cyl((0, 0, .95), 1.0, 1.7, 'b', n=16, bev=.12); k.cyl((0, 0, 1.0), .45, 1.9, 'dark', n=12, bev=0)
@i('bearing')
def _(k): k.tor((0, 0, .9), 2.3, .55, 'a', n=28, k=8); k.tor((0, 0, .9), 1.1, .4, 'a', n=22, k=8); [k.sph((1.65 * math.cos(a), 1.65 * math.sin(a), 1.0), .5, 'b', 10) for a in [TAU * j / 9 for j in range(9)]]
@i('rotor')
def _(k): k.cyl((0, 0, 2.5), .5, 5, 'steel', n=12); k.cyl((0, 0, 2.5), 1.0, 2.4, 'b', n=16, bev=.1); [k.box((1.6 * math.cos(a), 1.6 * math.sin(a), 2.5), (1.6, 1.1, 2.4), 'a', .2, rz(math.degrees(a))) for a in [TAU * j / 4 for j in range(4)]]
@i('stator')
def _(k): k.tor((0, 0, 1.8), 2.2, .5, 'a', n=28, k=6); k.rev([(2.6, .4), (2.6, 3.2), (2.2, 3.2), (2.2, .4)], 'a', n=28); [k.box((1.7 * math.cos(a), 1.7 * math.sin(a), 1.8), (.9, .7, 2.6), 'b', .15, rz(math.degrees(a))) for a in [TAU * j / 8 for j in range(8)]]
@i('motor')
def _(k): k.cyl((0, 0, 2.0), 1.8, 4.2, 'a', 'y', 24, .25); [k.box((1.85 * math.cos(a), 0, 2.0 + 1.85 * math.sin(a)), (.4, 3.4, .16), 'dark', .04, ry(-math.degrees(a))) for a in [TAU * j / 12 for j in range(12)]]; k.cyl((0, -2.7, 2.0), .5, 1.6, 'steel', 'y', 12); k.box((0, .2, .35), (3.4, 2.8, .6), 'b', .1); k.box((0, .4, 3.9), (1.4, 1.6, .8), 'b', .12)
@i('frame')
def _(k): [k.box((x * 2.3, y * 2.3, 2.5), (.6, .6, 5), 'a', .1) for x in (-1, 1) for y in (-1, 1)]; [k.box((0, y * 2.3, z), (4.6, .6, .6), 'a', .1) for y in (-1, 1) for z in (.3, 4.7)]; [k.box((x * 2.3, 0, z), (.6, 4.6, .6), 'a', .1) for x in (-1, 1) for z in (.3, 4.7)]; k.box((0, 0, 2.5), (2.2, 2.2, 2.2), 'b', .3, gl=.5)
@i('hframe')
def _(k): [k.box((x * 2.3, y * 2.3, 2.5), (.9, .9, 5), 'a', .14) for x in (-1, 1) for y in (-1, 1)]; [k.box((0, y * 2.3, z), (4.6, .9, .9), 'a', .14) for y in (-1, 1) for z in (.45, 4.55)]; [k.box((x * 2.3, 0, z), (.9, 4.6, .9), 'a', .14) for x in (-1, 1) for z in (.45, 4.55)]; [k.box((0, 0, 2.5), (.5, 5.6, .5), 'b', .08, rx(a)) for a in (45, -45)]; k.cyl((0, 0, 2.5), 1.4, 3.6, 'b', n=16, bev=.2)
@i('brick')
def _(k): [k.box((x * 1.35, 0, z), (2.5, 5.0, 1.3), 'a' if (x > 0) ^ (z > 1) else 'b', .16) for x in (-1, 1) for z in (.65, 2.05)]
@i('box')
def _(k): k.box((0, 0, 1.9), (4.4, 5.2, 3.8), 'a', .3); k.box((0, 0, 1.9), (4.55, 3.2, 2.4), 'b', .15); k.cyl((0, -2.9, 1.9), .7, .8, 'steel', 'y', 14); k.cyl((0, 2.9, 1.9), .7, .8, 'steel', 'y', 14); [k.cyl((x * 1.7, y * 2.1, 3.9), .24, .3, 'steel', n=6) for x in (-1, 1) for y in (-1, 1)]
@i('beam')
def _(k): [k.box((x, 0, 1.2), (.4, 6.6, 1.9), 'a', .06) for x in (-1, 1)]; [k.box((x, 0, z), (1.6, 6.6, .36), 'a' if z < 1 else 'b', .06) for x in (-1, 1) for z in (.2, 2.3)]
@i('pipe')
def _(k): [(k.rev([(.72, -3), (.72, 3), (.5, 3), (.5, -3)], 'a', (x, 0, z), 14, rx(90)), k.tor((x, 2.9, z), .66, .14, 'b', 'y', 14, 6)) for x, z in ((-.8, .75), (.8, .75), (0, 2.1))]
@i('spring')
def _(k): k.tube([(1.5 * math.cos(t * .5), 1.5 * math.sin(t * .5), .4 + t * .068) for t in range(64)], .27, 'a', 7); [k.cyl((0, 0, z), 1.8, .3, 'b', n=20, bev=.06) for z in (.15, 4.9)]
@i('powder')
def _(k): k.rev([(1.9, 0), (2.2, .4), (2.2, 2.2), (2.35, 2.3), (2.35, 2.6), (2.1, 2.6)], 'dark', n=20); k.rev([(2.1, 2.5), (1.4, 3.1), (.5, 3.7), (.02, 3.8)], 'a', n=16, wob=lambda a, z: 1 + .08 * math.sin(a * 4)); k.tor((0, 0, 1.3), 2.22, .1, 'b', n=20, k=5)
@i('ring')
def _(k): [k.tor((0, 0, .5 + j * .85), 2.0 - j * .12, .46, 'a' if j != 1 else 'b', n=26, k=8) for j in range(3)]
@i('board')
def _(k): k.box((0, 0, .5), (4.8, 5.8, .3), 'a', .06); [k.box((x, y, .85), (w, d, .45), 'dark', .06) for x, y, w, d in ((-1, 1.2, 1.7, 1.7), (1.2, -1, 1.2, 1.8), (1.3, 1.6, 1, .8), (-1.4, -1.6, 1, 1.4))]; [k.cyl((.2, -2 + j * .7, .85), .24, .6, 'b', n=8) for j in range(6)]; [k.box((-2 + j * .5, 2.8, .7), (.3, .4, .12), 'brass', .02, grid=99) for j in range(9)]
@i('computer')
def _(k): k.box((0, 0, 2.0), (4.6, 5.0, 4.0), 'a', .3); k.box((0, -2.54, 2.3), (3.4, .14, 2.2), 'glowb', .04, gl=1); [k.box((2.34, -1.6 + j * .64, 2.0), (.12, .34, 2.8), 'dark', .02, grid=99) for j in range(6)]; [k.box((-2.34, -1.6 + j * .64, 2.0), (.12, .34, 2.8), 'dark', .02, grid=99) for j in range(6)]; k.tor((0, .6, 4.1), .9, .18, 'brass', n=18, k=6)
@i('osc')
def _(k): k.cyl((0, 0, .5), 2.2, .9, 'a', n=20, bev=.14); k.rev([(.4, 1), (.9, 2.2), (.7, 3.8), (.02, 5)], 'glowb', n=6, gl=1); [k.tube(spline([(1.8 * math.cos(a), 1.8 * math.sin(a), .8), (1.9 * math.cos(a), 1.9 * math.sin(a), 3), (.5 * math.cos(a), .5 * math.sin(a), 5.2)], 7), .16, 'brass', 6) for a in (0, 2.09, 4.19)]
@i('ram')
def _(k): k.cyl((0, 1.0, 1.4), 1.2, 4, 'a', 'y', 20, .15); k.cyl((0, -2.0, 1.4), .6, 3, 'steel', 'y', 14); [k.cyl((0, y, 1.4), 1.36, .4, 'b', 'y', 20, .08) for y in (-.9, 2.9)]; k.cyl((0, -3.4, 1.4), .8, .8, 'b', 'x', 14); k.tube(spline([(0, 2.6, 2.5), (.9, 1, 3.2), (0, -.7, 2.6)], 7), .16, 'dark', 6)
@i('cloth')
def _(k): k.cyl((0, 0, 1.5), 1.5, 5.6, 'a', 'y', 20, .1); k.cyl((0, 0, 1.5), .4, 6.2, 'dark', 'y', 10); k.box((1.5, 0, .2), (2.4, 5.4, .14), 'b', .03, ry(4)); [k.tor((0, y, 1.5), 1.54, .1, 'b', 'y', 18, 5) for y in (-1.8, 1.8)]
@i('can')
def _(k): k.cyl((0, 0, 2.3), 1.7, 4.2, 'a', n=22, bev=.4); [k.tor((0, 0, z), 1.74, .13, 'dark', n=22, k=6) for z in (1.0, 3.6)]; k.cyl((0, 0, 2.3), 1.74, 1.2, 'glowb', n=22, bev=.04, gl=.7); k.cyl((0, 0, 4.7), .6, .7, 'steel', n=12); k.tor((0, 0, 5.2), .7, .14, 'dark', 'y', 14, 6)
@i('sink')
def _(k): k.box((0, 0, .4), (5, 5, .8), 'a', .12); [k.box((-2.1 + j * .6, 0, 2.1), (.22, 4.8, 2.8), 'b' if j % 2 else 'a', .04, grid=99) for j in range(8)]
@i('boule')
def _(k): k.rev([(.02, 0), (1.6, .5), (1.7, 1.2), (1.7, 4), (.9, 5.2), (.3, 5.8), (.02, 5.9)], 'a', n=22); k.tor((0, 0, 1.2), 1.72, .1, 'b', n=22, k=5)
@i('wafer')
def _(k): [k.cyl((0, 0, .25 + j * .5), 2.7, .18, 'a' if j % 2 == 0 else 'b', n=32, bev=.03) for j in range(4)]; [k.box((x * 1.0, y * 1.0, 1.88), (.8, .8, .04), 'glowb', 0, gl=.8, grid=99) for x in (-1.5, -.5, .5, 1.5) for y in (-1.5, -.5, .5, 1.5)]
@i('chip')
def _(k): k.box((0, 0, .8), (4.0, 4.0, .9), 'a', .12); k.box((0, 0, 1.35), (2.4, 2.4, .3), 'glowb', .05, gl=1); [[k.box((x, y, .4), (.3, .5, .3) if ax else (.5, .3, .3), 'brass', .03, grid=99) for x, y, ax in ((q, -2.2, 1), (q, 2.2, 1), (-2.2, q, 0), (2.2, q, 0))] for q in (-1.5, -.9, -.3, .3, .9, 1.5)]
@i('lens')
def _(k): k.sph((0, 0, 2.3), 2.0, 'glowb', 24, (1, 1, .32), gl=1, R=rx(70)); k.tor((0, 0, 2.3), 2.05, .3, 'a', R=rx(70), n=28, k=8); k.box((0, 0, .3), (2.2, 1.6, .5), 'dark', .1)
@i('part_keel')
def _(k): k.rev([(3, 0), (3.1, .5), (2.4, 1.2), (1.2, 1.7), (.02, 1.8)], 'a', n=6); k.tube(spline([(0, -3, 1), (0, 0, 2.6), (0, 3, 1)], 8), .5, 'b', 8); [k.cyl((2.4 * math.cos(a), 2.4 * math.sin(a), 1), .34, .8, 'steel', n=6) for a in [TAU * j / 6 + .5 for j in range(6)]]
@i('part_truss')
def _(k): k.truss((0, 0, 0), (0, 0, 6), 2.6, 'a', 4, .16, 1.8); k.cyl((0, 0, .3), 2.0, .6, 'b', n=8, bev=.1); k.cyl((0, 0, 6), 1.5, .5, 'b', n=8, bev=.1)
@i('part_loom')
def _(k): k.box((0, 0, .4), (5, 4, .7), 'a', .12); [k.tube(spline([(-2 + j * .66, -1.5, .7), (-1.6 + j * .5, 0, 3.4 + .2 * (j % 3)), (-2 + j * .66, 1.5, .7)], 8), .2, 'b' if j % 2 else 'a', 6) for j in range(7)]; k.box((0, 0, 3.4), (3.8, .5, .6), 'dark', .1)
@i('part_gov')
def _(k): k.cyl((0, 0, .5), 2.0, 1, 'a', n=20, bev=.14); k.cyl((0, 0, 3), .3, 5, 'steel', n=10); [(k.sph((s * 2.0, 0, 3.0), .8, 'brass', 14), k.tube([(0, 0, 5.2), (s * 2.0, 0, 3.0), (0, 0, 1.4)], .16, 'b', 6)) for s in (-1, 1)]; k.cyl((0, 0, 5.4), .6, .6, 'b', n=12)
@i('part_reed')
def _(k): k.box((0, 0, 1), (2.6, 5.6, 1.8), 'a', .3); [k.box((-1 + j * .5, -.4 + j * .1, 2.05), (.32, 4.2 - j * .5, .16), 'brass', .04, grid=99) for j in range(5)]; k.box((0, 2.4, 2.1), (2.4, .5, .4), 'b', .08); k.strip((0, -2.82, 1), (1.8, .06, .4), 'glowb')
@i('part_iso')
def _(k): k.tor((0, 0, 2.8), 2.3, .3, 'a', 'y', 30, 8); k.tor((0, 0, 2.8), 1.7, .2, 'brass', 'x', 26, 8); k.sph((0, 0, 2.8), .8, 'glowb', 14, gl=1); [k.box((2.3 * math.cos(a), 0, 2.8 + 2.3 * math.sin(a)), (.3, .9, .3), 'b', .05, ry(-math.degrees(a)), grid=99) for a in [TAU * j / 12 for j in range(12)]]; k.box((0, 0, .3), (2.4, 1.6, .6), 'dark', .1)
@i('part_bob')
def _(k): k.rev([(.02, 0), (.5, .8), (2.0, 2.2), (2.2, 3.0), (1.6, 3.8), (.6, 4.3), (.5, 5)], 'a', n=26); k.tor((0, 0, 3.0), 2.24, .12, 'b', n=28, k=6); k.tor((0, 0, 5.3), .5, .14, 'steel', 'y', 14, 6)
@i('part_reg')
def _(k): k.cyl((0, 0, 2.4), 2.2, 2.4, 'a', 'y', 28, .2); [k.cyl((0, y, 2.4), 2.4, .3, 'brass', 'y', 28, .08) for y in (-1.3, 1.3)]; k.cyl((0, -1.5, 2.4), 1.2, .3, 'glowb', 'y', 20, .04, gl=1); [k.box((0, -1.72, 2.4), (3.6, .14, .3), 'b', .04, ry(a), grid=99) for a in (0, 60, 120)]; k.box((0, 0, .3), (3.4, 3, .6), 'dark', .1)
@i('part_cant')
def _(k): k.cyl((0, 0, .6), 2.0, 1.1, 'a', n=6, bev=.16); k.horn((0, 0, 1), (0, -.5, 1), 1.9, 3.8, 'brass', .2, k=2.2, n=22); k.sph((0, -.3, 1.8), .6, 'glowb', 12, gl=1); [k.tor((0, -.9, 2.9), 1.0 + j * .3, .08, 'b', R=rx(26), n=22, k=5) for j in range(2)]
@i('part_esc')
def _(k): k.cyl((0, 0, 2.6), 1.7, .5, 'a', 'y', 28, .1); [k.box((2.1 * math.cos(a), 0, 2.6 + 2.1 * math.sin(a)), (.9, .4, .24), 'a', .05, ry(-math.degrees(a) + 28), grid=99) for a in [TAU * j / 14 for j in range(14)]]; k.tube(spline([(-2, 0, 4.8), (0, 0, 5.6), (2, 0, 4.8)], 8), .26, 'brass', 8); k.box((0, 0, .3), (3.8, 1.8, .6), 'dark', .1); k.box((0, .5, 3), (.5, .4, 5.4), 'b', .08); k.sph((0, -.3, 2.6), .5, 'glowb', 12, gl=1)
@i('part_choir')
def _(k): k.cyl((0, 0, .5), 2.4, .9, 'a', n=24, bev=.14); [k.cyl((1.7 * math.cos(a), 1.7 * math.sin(a), 1 + (2 + .6 * (j % 4)) / 2), .36, 2 + .6 * (j % 4), 'brass' if j % 2 else 'b', n=10, bev=.06) for j, a in enumerate([TAU * j / 10 for j in range(10)])]; k.rev([(.3, 1), (.8, 2.4), (.5, 4), (.02, 5.6)], 'glowb', n=8, gl=1)
@i('part_damp')
def _(k): k.sph((0, 0, 2.6), 2.2, 'dark', 26, (1, 1, .9)); k.tor((0, 0, 2.6), 2.4, .24, 'a', n=30, k=8); k.tor((0, 0, 2.6), 2.4, .16, 'b', 'x', 30, 6); k.cyl((0, 0, 4.7), .7, .4, 'glowb', n=16, gl=1)
for n, f in D.items(): k = K(n); k.at(sc=.1); f(k); k.home(); O.append(k.done(ao=10, dist=.5, ground=True))
need = {q.get('shape') for q in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/data/content.json')))['items'].values()}
print('MISSING', need - set(D)); print('VERTS', {o.name: len(o.data.vertices) for o in O}); export(out, O)
