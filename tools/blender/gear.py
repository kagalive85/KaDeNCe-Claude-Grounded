"""Wearables, for icons and the Workshop."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
out = sys.argv[sys.argv.index('--') + 1]; reset(); O = []
def go(n, f): k = K(n); f(k); O.append(k.done(ao=10, dist=.3, ground=False))
def mask(k):
    k.sph((0, 0, 0), .5, 'rubber', 24, (1, .86, 1.12)); k.tor((0, -.38, .13), .30, .05, 'brass', 'y', 28, 8); k.sph((0, -.34, .13), .29, 'glowb', 20, (1, .35, 1), gl=.4)
    for s in (-1, 1): k.cyl((s * .30, -.40, -.26), .17, .24, 'steel', 'y', 20, .02, R=rz(s * 24) @ rx(90)); k.cyl((s * .36, -.54, -.27), .13, .05, 'brass', 'y', 20, .01, R=rz(s * 24) @ rx(90))
    k.box((0, -.42, -.22), (.22, .2, .2), 'dark', .03); k.tor((0, .05, .1), .56, .035, 'suit', 'z', 28, 6)
def spring(k):
    for s in (-1, 1):
        x = s * .34; k.box((x, -.08, .12), (.26, .74, .12), 'dark', .03); k.box((x, -.12, .27), (.24, .58, .2), 'suit', .07, top=(.9, .8)); k.cyl((x, .1, .55), .15, .5, 'suit', n=18, r2=.18); k.tor((x, .1, .78), .18, .035, 'brass', n=22, k=8)
        for j in range(5): k.tor((x, .34, .16 + j * .11), .085, .022, 'brass', n=16, k=6)
        k.cyl((x, .34, .42), .03, .7, 'steel', n=10)
def updraft(k):
    k.box((0, 0, .1), (.62, .24, .92), 'paint', .06); k.box((0, -.14, .2), (.36, .1, .5), 'dark', .03); k.cyl((0, -.2, .28), .09, .05, 'glowb', 'y', 18, .01, gl=1)
    for s in (-1, 1): k.cyl((s * .46, .02, .16), .2, .84, 'steel', n=22, bev=.03); k.sph((s * .46, .02, .58), .2, 'brass', 18, (1, 1, .7)); k.cyl((s * .46, .02, -.42), .12, .3, 'dark', n=20, r2=.19, R=rx(180)); k.tor((s * .46, .02, -.56), .13, .025, 'hot', n=20, k=6, ); k.tor((s * .46, .02, .1), .21, .02, 'copper', n=22, k=6)
def plate(k):
    for j, (w, z) in enumerate(((.92, .42), (.86, .12), (.74, -.18), (.62, -.44))): k.sph((0, .12, z), w * .5, 'shell' if j % 2 else 'shell', 24, (1, .72, .46), a0=0); k.tor((0, .10, z - .12), w * .47, .022, 'brass', 'z', 26, 6)
    for s in (-1, 1): k.sph((s * .52, .1, .5), .24, 'shell', 18, (1, .9, .7)); k.box((s * .3, -.1, .62), (.1, .4, .06), 'suit', .02)
    k.cyl((0, -.28, .3), .1, .06, 'glowb', 'y', 20, .01, gl=.8)
def weave(k):
    k.sph((0, 0, .12), .46, 'suit', 26, (1, .62, 1.2)); [k.sph((s * .48, 0, .42), .2, 'suit', 18, (1, .9, .9)) for s in (-1, 1)]; [k.cyl((s * .62, 0, .1), .12, .56, 'suit', n=16, r2=.14, R=ry(s * -14)) for s in (-1, 1)]
    for s in (-1, 1): k.tube(spline([(s * .05, -.28, .62), (s * .2, -.31, .3), (s * .1, -.3, .0), (s * .22, -.24, -.3)], 8), .022, 'glowb', 8, gl=.8); k.tube(spline([(s * .3, -.2, .5), (s * .4, -.18, .15), (s * .3, -.18, -.2)], 8), .016, 'glowb', 8, gl=.6)
    k.tor((0, 0, .68), .17, .05, 'brass', n=22, k=8)
for n, f in (('g_mask', mask), ('g_spring', spring), ('g_updraft', updraft), ('g_plate', plate), ('g_weave', weave)): go(n, f)
export(out, O)
