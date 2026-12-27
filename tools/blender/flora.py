import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from mk import *
reset(); out = sys.argv[sys.argv.index('--') + 1]
O = []
def rnd(seed): random.seed(seed); return random.random
U = random.uniform
def add(name, m, sharp=None): O.append(m.obj(name, sharp))
# ---- grasses
def grass(name, n, h, w, spread, droop, seed, mt='grass', glow=0.0, curl=False):
    random.seed(seed); m = M().use(mt)
    for i in range(n):
        a = U(0, TAU); r = spread * math.sqrt(random.random()); d = Vector((math.cos(a) * U(.05, .5), math.sin(a) * U(.05, .5), 1)); L = h * U(.55, 1.15); tm = random.random()
        s = Vector((-math.sin(a + U(-.7, .7)), math.cos(a + U(-.7, .7)), 0))
        m.blade((math.cos(a) * r, math.sin(a) * r, -0.05), d, s, L, w * U(.7, 1.2), 4 if not curl else 6, droop * U(.4, 1.6) * (2.2 if curl else 1), lambda t: (0.25 + 0.75 * t, t * t * h, glow * max(0, t - .7) * 3.3, tm))
    add(name, m)
grass('hushgrass_a', 26, 0.85, 0.022, 0.42, 0.9, 1); grass('hushgrass_b', 18, 1.25, 0.026, 0.35, 0.6, 2); grass('velvetgrass', 22, 0.55, 0.03, 0.4, 1.4, 3, curl=True)
grass('fengrass', 20, 1.6, 0.02, 0.3, 0.35, 4, glow=0.5); grass('sandgrass', 14, 0.6, 0.012, 0.25, 0.5, 5); grass('frostblade', 13, 0.7, 0.035, 0.3, 0.1, 6, mt='ice')
# ---- horn reeds: flowers shaped like gramophone horns, they turn to listen
def horn(m, base, top, r, L, mt='petal', gl=0.7, n=18, lobes=5):
    base, top = Vector(base), Vector(top); d = (top - base).normalized(); Q = d.to_track_quat('Z', 'Y').to_matrix(); m.use(mt)
    pr = [(0.035 * r * 3 + r * (t ** 2.6), t * L) for t in [i / 9 for i in range(10)]] + [(r * 1.08, L * 0.99), (r * 1.02, L * 0.95)]
    m.revolve(pr, n, base, Q, lambda t, j: (0.35 + 0.65 * t, 0.6, gl * max(0, 1 - t * 1.5), t), lambda t, a: 1 + 0.12 * t * math.cos(a * lobes))
    m.use('glow'); m.revolve([(0.0, L * .18), (0.05 * r * 2, L * .22), (0.06 * r * 2, L * .5), (0.09 * r * 2, L * .62), (0, L * .7)], 8, base, Q, lambda t, j: (1, 0.6, 1, 0))
def hornreed(name, stems, H, seed):
    random.seed(seed); m = M()
    for i in range(stems):
        a = TAU * i / stems + U(-.4, .4); h = H * U(.6, 1.1); lean = U(.1, .35) * h; e = Vector((math.cos(a) * lean, math.sin(a) * lean, h)); p = spline([(0, 0, -.2), (math.cos(a) * lean * .15, math.sin(a) * lean * .15, h * .5), e], 9)
        m.use('stem'); m.tube(p, lambda t: 0.05 * H * .35 * (1 - .55 * t) + .012, 7, lambda t, j: (0.3 + 0.7 * t, t * t * H * .35, 0, 0))
        dr = Vector((math.cos(a), math.sin(a), U(.1, .7))); horn(m, p[-1], p[-1] + dr, H * U(.13, .2), H * U(.22, .32))
        for k in range(3): b = U(0, TAU); m.use('grass'); m.blade(p[1 + k], (math.cos(b), math.sin(b), 1.3), (-math.sin(b), math.cos(b), 0), H * .3, H * .022, 5, 1.1, lambda t: (0.3 + .7 * t, t * H * .1, 0, .3))
    add(name, m)
hornreed('hornreed_a', 4, 1.7, 11); hornreed('hornreed_b', 6, 2.6, 12); hornreed('hornreed_tall', 3, 5.2, 13)
# ---- bell tree: pale trunk, tiered hanging bells
def belltree(name, H, seed, arms):
    random.seed(seed); m = M().use('bark'); sway = lambda t: t * t * H * .05
    tr = spline([(0, 0, -.6), (U(-.4, .4), U(-.4, .4), H * .3), (U(-1.2, 1.2), U(-1.2, 1.2), H * .65), (U(-1, 1), U(-1, 1), H)], 16)
    m.tube(tr, lambda t: H * .045 * (1 - .82 * t) * (1 + 1.3 * max(0, .12 - t) * 8) + .05, 12, lambda t, j: (0.35 + 0.65 * min(1, t * 3), sway(t), 0, .5 + .5 * math.sin(t * 60)))
    for k in range(6):
        a = TAU * k / 6 + U(-.3, .3); m.tube(spline([(0, 0, H * .06), (math.cos(a) * H * .06, math.sin(a) * H * .06, H * .025), (math.cos(a) * H * .16, math.sin(a) * H * .16, -.5)], 6), lambda t: H * .018 * (1 - t * .7), 7, lambda t, j: (.5, 0, 0, .5))
    for k in range(arms):
        t = .38 + .6 * k / arms; p = tr[int(t * 16)]; a = k * 2.4 + U(-.3, .3); L = H * .33 * (1.25 - t) * U(.8, 1.25); e = p + Vector((math.cos(a) * L, math.sin(a) * L, L * U(.05, .35)))
        q = spline([p, p + (e - p) * .5 + Vector((0, 0, L * .22)), e, e + Vector((math.cos(a), math.sin(a), 0)) * L * .12 - Vector((0, 0, L * .16))], 9)
        m.use('bark'); m.tube(q, lambda s: H * .011 * (1.2 - s) + .02, 6, lambda s, j: (.8, sway(t) + s * s * L * .06, 0, .4))
        for g in range(3):
            c = q[5 + g * 2]; r = H * .042 * U(.7, 1.35); cz = c - Vector((0, 0, r * U(1.2, 2.4))); m.use('bark'); m.tube([c, cz], [.012 * H * .1 + .008] * 2, 4, lambda s, j: (.8, sway(t) + L * .06, 0, .2), cap=False)
            m.use('petal'); m.revolve([(.02, 0), (r * .35, -r * .06), (r * .72, -r * .42), (r * .82, -r * .95), (r * 1.08, -r * 1.5), (r * 1.0, -r * 1.42), (r * .7, -r * .9), (r * .3, -r * .3)], 14, cz, None, lambda s, j: (.35 + .65 * min(1, s * 1.6) if s < .6 else .4, sway(t) + L * .07, .9 if s > .7 else .08, s), lambda s, a_: 1 + .05 * math.cos(a_ * 7) * s)
            m.use('glow'); m.revolve([(0, -r * .7), (r * .17, -r * .95), (r * .2, -r * 1.2), (0, -r * 1.42)], 8, cz, None, lambda s, j: (1, sway(t) + L * .07, 1, 0))
    add(name, m)
belltree('belltree_a', 9, 21, 11); belltree('belltree_b', 14, 22, 15); belltree('belltree_c', 6, 23, 8)
# ---- velvet deep parasols
def parasol(name, H, R, seed, n=26):
    random.seed(seed); m = M().use('fungus'); c = Vector((U(-1, 1) * H * .08, U(-1, 1) * H * .08, H)); tr = spline([(0, 0, -1), (U(-1, 1) * H * .05, U(-1, 1) * H * .05, H * .45), c], 14)
    m.tube(tr, lambda t: R * .13 * (1 - .5 * t) + R * .15 * max(0, .16 - t) * 4 + R * .16 * max(0, t - .86) * 3, 14, lambda t, j: (.3 + .7 * t, t * t * H * .015, .25 * max(0, t - .6), .5 + .5 * math.sin(j * TAU * 4)))
    lob = lambda t, a: 1 + t * (.07 * math.sin(a * 3 + seed) + .05 * math.sin(a * 7 + seed * 2) + .02 * math.sin(a * 17))
    m.use('cap'); dome = [(R * math.sin(t * 1.5), H * 1.0 + R * .42 * math.cos(t * 1.5) - R * .16 * t ** 4) for t in [i / 11 for i in range(12)]]; dome[0] = (.01, dome[0][1])
    top = m.revolve(dome, n * 2, (c.x, c.y, 0), None, lambda t, j: (.75 + .25 * t, H * .02 + t * .05, 0, t), lob)
    m.use('gill'); g = [(dome[-1][0], dome[-1][1])] + [(R * (1 - t) + R * .1 * t, H - R * .10 * math.sin(t * 2.2) - R * .02 + (dome[-1][1] - H + R * .1) * (1 - t)) for t in [i / 7 for i in range(1, 8)]]
    m.revolve(g[::-1], n * 2, (c.x, c.y, 0), None, lambda t, j: (.6, H * .02, (.35 + .65 * (int(j * n * 2) % 2)) * (.3 + .7 * t), j), lambda t, a: lob(t, a))
    m.use('glow')
    for k in range(n // 2):
        a = U(0, TAU); r = R * U(.45, .95); z = H - R * .06; L = R * U(.15, .6); p = Vector((c.x + math.cos(a) * r, c.y + math.sin(a) * r, z)); m.tube([p, p - Vector((0, 0, L * .5)), p - Vector((0, 0, L))], [.03, .02, .05 + R * .008], 5, lambda t, j: (1, H * .02 + t * L * .12, t * t, 0))
    add(name, m)
parasol('parasol_a', 13, 7, 31); parasol('parasol_b', 22, 12, 32); parasol('parasol_c', 5, 3.2, 33, 18); parasol('parasol_giant', 38, 21, 34, 34)
def coil(name, H, seed, n):
    random.seed(seed); m = M()
    for i in range(n):
        a = TAU * i / n + U(-.5, .5); h = H * U(.55, 1.1); pts = []; d = Vector((math.cos(a), math.sin(a), 0))
        for k in range(26):
            t = k / 25
            if t < .55: s = t / .55; pts.append(d * (.25 * h * s * s) + Vector((0, 0, h * s)))
            else: s = (t - .55) / .45; r = h * .2 * (1 - s * .85); th = s * TAU * 1.6; pts.append(d * (.25 * h + h * .2 - r * math.cos(th)) + Vector((0, 0, h + r * math.sin(th))))
        m.use('petal'); m.tube(pts, lambda t: h * .032 * (1.1 - t * .9) + .008, 7, lambda t, j: (.35 + .65 * t, t * t * h * .12, max(0, t - .6) * 2, t))
    add(name, m)
coil('coil_a', 1.4, 41, 5); coil('coil_b', 3.4, 42, 4)
# ---- fen lanterns and lily plates
def lantern(name, H, seed, n):
    random.seed(seed); m = M()
    for i in range(n):
        a = TAU * i / n + U(-.5, .5); h = H * U(.6, 1.1); d = Vector((math.cos(a), math.sin(a), 0)); p = spline([(0, 0, -.3), d * h * .12 + Vector((0, 0, h * .55)), d * h * .4 + Vector((0, 0, h)), d * h * .62 + Vector((0, 0, h * .86))], 12)
        m.use('stem'); m.tube(p, lambda t: h * .018 * (1.2 - t) + .01, 6, lambda t, j: (.3 + .7 * t, t * t * h * .1, 0, .6)); r = h * U(.08, .13); c = p[-1]
        m.use('sac'); m.revolve([(.01, 0), (r * .5, -r * .12), (r * .95, -r * .7), (r, -r * 1.2), (r * .72, -r * 1.85), (r * .2, -r * 2.25), (.01, -r * 2.3)], 14, c, None, lambda t, j: (.5 + .5 * t, h * .12, .55 + .45 * math.sin(t * 3.1), j), lambda t, a_: 1 + .045 * math.cos(a_ * 8))
    add(name, m)
lantern('lantern_a', 2.2, 51, 3); lantern('lantern_b', 4.6, 52, 5); lantern('lantern_c', 9.5, 53, 4)
random.seed(54); m = M().use('petal'); m.revolve([(.01, .12), (.5, .05), (1.2, .0), (1.9, .03), (2.15, .28), (2.2, .32)], 30, (0, 0, 0), None, lambda t, j: (.6 + .4 * t, 0, .5 * (t > .85), j), lambda t, a: 1 + .06 * math.sin(a * 5) * t); add('lilyplate', m)
# ---- glass orchard: fulgurite trees
def glasstree(name, H, seed, depth):
    random.seed(seed); m = M().use('glass')
    def br(p, d, L, r, k):
        q = [p]; 
        for i in range(4): d = (d + Vector((U(-.32, .32), U(-.32, .32), U(-.05, .22)))).normalized(); q.append(q[-1] + d * L / 4)
        m.tube(q, lambda t: r * (1 - .35 * t), 6 if k else 5, lambda t, j: (.6 + .4 * t, 0, .15 + .85 * (depth - k) / depth * t, random.random()), cap=(k == 0))
        if k == 0:
            m.crystal(q[-1], d, r * 2.2, r * 13, 5, lambda t: (1, 0, .4 + .6 * t, t)); return
        for i in range(2 if random.random() < .55 else 3): a = U(0, TAU); br(q[-1], (d * 1.0 + Vector((math.cos(a), math.sin(a), U(-.1, .5))) * .85).normalized(), L * U(.62, .82), r * .62, k - 1)
    br(Vector((0, 0, -.4)), Vector((0, 0, 1)), H * .34, H * .028, depth); add(name, m, 35)
glasstree('glasstree_a', 7, 61, 4); glasstree('glasstree_b', 11, 62, 5); glasstree('glasstree_c', 3.4, 63, 3)
def cluster(name, mt, n, r, L, seed, tilt=.7, sides=6, glow=1.0):
    random.seed(seed); m = M().use(mt, False)
    for i in range(n):
        a = U(0, TAU); q = math.sqrt(random.random()); d = Vector((math.cos(a) * tilt * q, math.sin(a) * tilt * q, 1)); s = (1.15 - q * .75) * U(.6, 1.1); m.crystal((math.cos(a) * r * q * 2.2, math.sin(a) * r * q * 2.2, -.15 * L), d, r * s * U(.5, 1), L * s, sides, lambda t: (.35 + .65 * t, 0, glow * (1 - t) * .8 + .2 * glow, i / n), U(.15, .4), U(0, 6))
    add(name, m)
cluster('glass_shards', 'glass', 9, .16, 1.5, 64); cluster('cantite_a', 'cantite', 14, .32, 3.2, 65); cluster('cantite_b', 'cantite', 22, .7, 8.5, 66, .55); cluster('cantite_small', 'cantite', 7, .1, .7, 67); cluster('quartz_a', 'quartz', 16, .22, 1.9, 68, .9)
cluster('ice_a', 'ice', 11, .5, 5.5, 69, .35, 5, .3); cluster('ice_b', 'ice', 16, .3, 2.4, 70, .8, 5, .3)
# ---- iridine hopper crystals: stepped spiral staircases
def hopper(name, seed, n, S):
    random.seed(seed); m = M().use('iridine', False)
    for k in range(n):
        a = U(0, TAU); q = (k > 0) * S * U(.5, 1.2); R = Matrix.Rotation(U(-.35, .35) * (k > 0), 3, 'X') @ Matrix.Rotation(U(-.35, .35) * (k > 0), 3, 'Y') @ Matrix.Rotation(U(0, TAU), 3, 'Z'); b = Vector((math.cos(a) * q, math.sin(a) * q, -.2 * S)); s = S * (1 if k == 0 else U(.3, .65)); steps = random.randint(6, 9); hh = s * U(.16, .24)
        for i in range(steps):
            w = s * (1 - i / steps * .86); t = w * .16
            for e, (x, y, dx, dy) in enumerate(((0, w - t, w, t), (w - t, 0, t, w), (0, -w + t, w, t), (-w + t, 0, t, w))):
                z0 = i * hh + e * hh * .25; m.box(b + R @ Vector((x, y, z0 + hh * .5 - s * .1)), (dx * 2, dy * 2, hh * 1.25), (.45 + .55 * i / steps, 0, .1, (i * .13 + e * .06 + k * .3) % 1), R)
        m.box(b + R @ Vector((0, 0, steps * hh * .32)), (s * 1.3, s * 1.3, steps * hh * .62), (.35, 0, 0, .5), R)
    o = m.obj(name); md = o.modifiers.new('b', 'BEVEL'); md.width = S * .008; md.segments = 1; O.append(o)
hopper('hopper_a', 71, 5, 1.0); hopper('hopper_b', 72, 7, 2.6); hopper('hopper_c', 73, 9, 7.0)
# ---- basalt organ pipes
def basalt(name, seed, rings, r, H, lean=0.0):
    random.seed(seed); m = M().use('basalt', False)
    for q in range(-rings, rings + 1):
        for p in range(-rings, rings + 1):
            d = max(abs(q), abs(p), abs(q + p))
            if d > rings or (d == rings and random.random() < .35): continue
            x, y = 1.5 * q * r, 1.732 * r * (p + q / 2); h = H * (1.12 - .75 * (d / (rings + .01)) ** 1.3) * U(.72, 1.12); m.prism((x, y, -H * .15), r * .985, h + H * .15, 6, 0, lambda t: (.25 + .75 * t, 0, 0, random.random()), bev=.1, tilt=(lean, 0)); z = h
            if random.random() < .35: m.prism((x, y, h - .02), r * .97, r * U(.2, .9), 6, 0, lambda t: (.9, 0, 0, random.random()), bev=.12, tilt=(lean, 0))
    add(name, m)
basalt('basalt_a', 81, 2, 1.3, 9); basalt('basalt_b', 82, 3, 2.0, 24); basalt('basalt_c', 83, 4, 2.6, 52); basalt('basalt_low', 84, 3, 1.1, 2.6)
# ---- kiln: chimneys and ember thistles
def chimney(name, H, seed, n):
    random.seed(seed); m = M().use('char')
    for i in range(n):
        a = U(0, TAU); q = (i > 0) * H * .22 * U(.6, 1.2); h = H * (1 if i == 0 else U(.3, .7)); R = h * .12; ph = U(0, 9); b = (math.cos(a) * q, math.sin(a) * q, -.4)
        w = lambda t, a_: 1 + .16 * math.sin(a_ * 3 + t * 7 + ph) + .09 * math.sin(a_ * 8 - t * 19) + .1 * math.sin(t * 31 + ph)
        m.revolve([(R * 2.1, 0), (R * 1.45, h * .1), (R * 1.1, h * .3), (R * .95, h * .6), (R * .8, h * .88), (R * .88, h), (R * .62, h * 1.02), (R * .5, h * .9), (R * .4, h * .7)], 16, b, None, lambda t, j: (.3 + .7 * min(1, t * 2), 0, max(0, t - .72) * 3.6, .5 + .5 * math.sin(t * 25)), w)
    add(name, m, 40)
chimney('chimney_a', 5, 91, 3); chimney('chimney_b', 13, 92, 5)
random.seed(93); m = M()
for i in range(60):
    a = U(0, TAU); e = U(.15, 1.45); d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))); m.use('stem'); m.tube([Vector((0, 0, .1)), d * U(.35, .7) + Vector((0, 0, .1))], [.02, .004], 4, lambda t, j: (.4 + .6 * t, t * .05, t ** 3, .8), cap=False)
add('emberthistle', m)
# ---- tuning monoliths of the Fermata
def fork(name, H, seed):
    random.seed(seed); m = M().use('monolith', False); w = H * .07
    m.prism((0, 0, -H * .1), w * 1.15, H * .42, 8, .39, lambda t: (.4 + .6 * t, 0, 0, 0), bev=.2)
    for s in (-1, 1):
        L = H * (1 if s > 0 else U(.55, .95)); m.box((s * w * 1.25, 0, H * .3 + L * .33), (w * .95, w * 1.5, L * .66), (1, 0, .0, 1))
        for k in range(5): m.box((s * w * .765, 0, H * .36 + L * .1 * k), (w * .03, w * 1.1, L * .02), (1, 0, 1, 1))
    m.box((0, 0, H * .3), (w * 3.45, w * 1.6, H * .07), (.8, 0, 0, .5)); o = m.obj(name); md = o.modifiers.new('b', 'BEVEL'); md.width = H * .004; md.segments = 2; O.append(o)
fork('fork_a', 26, 101); fork('fork_b', 60, 102)
# ---- organic boulders with strata, for floating stones and arches
def rock(name, S, seed, mt, sq=(1, 1, 1), flat=0.0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1); o = bpy.context.object; o.name = name; me = o.data; off = Vector((seed * 7.1, seed * 3.3, 0)); 
    for v in me.vertices:
        p = v.co.copy(); q = Vector((p.x * sq[0], p.y * sq[1], p.z * sq[2])); n = noise.multi_fractal(p * 1.1 + off, 1.0, 2.1, 5); c = noise.voronoi(p * 1.7 + off)[0]; r = 1 + (n - 1) * .22 - (c[1] - c[0] < .12) * .05 + (c[0] - .4) * .28
        v.co = q * r * S; z = v.co.z / S; v.co.z += math.sin(z * 22 + n * 2) * .012 * S
    me.materials.append(mat(mt)); a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for i, v in enumerate(me.vertices): d = v.co.length / S; a.data[i].color = (max(.2, min(1, d * 1.05 - .15)), 0, 0, .5 + .5 * noise.noise(v.co / S * 3))
    for p in me.polygons: p.use_smooth = True
    md = o.modifiers.new('d', 'DECIMATE'); md.ratio = .35; O.append(o)
rock('floatrock_a', 6, 1, 'rockmat', (1, .8, .7)); rock('floatrock_b', 14, 2, 'rockmat', (1.2, .9, .55)); rock('floatrock_c', 30, 3, 'rockmat', (1, .85, .6))
def arch(name, W, H, T, seed, mt):
    random.seed(seed); m = M().use(mt); off = Vector((seed * 3.7, 0, 0)); pts = [Vector((-W / 2 * math.cos(math.pi * i / 40) * (1 + .08 * math.sin(i * .5)), math.sin(i * .21 + seed) * T * .5, H * math.sin(math.pi * i / 40) ** .8 - T)) for i in range(41)]
    R = m.tube(pts, lambda t: T * (.62 + .55 * abs(t - .5) ** 1.2 * 2), 22, lambda t, j: (.55 + .45 * math.sin(math.pi * t), 0, 0, .5 + .5 * math.sin(j * TAU * 2 + t * 9)))
    for i, v in enumerate(m.v): p = Vector(v); n = noise.multi_fractal(p / T * .6 + off, 1.0, 2.1, 5) - 1; m.v[i] = tuple(p + Vector((noise.noise(p / T * .5), noise.noise(p / T * .5 + Vector((9, 0, 0))), noise.noise(p / T * .5 + Vector((0, 9, 0))) * .5)) * T * .55 + p.normalized() * n * T * .12)
    add(name, m)
arch('arch_a', 60, 38, 7, 5, 'rockmat'); arch('arch_b', 120, 80, 13, 6, 'rockmat')
export(out, O); print('flora meshes', len(O), 'tris', sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in O))
