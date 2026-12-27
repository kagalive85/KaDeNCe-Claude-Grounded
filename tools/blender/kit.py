"""Hard-surface kit. Every building is one mesh; moving parts are driven in the vertex shader.
Corner colour: R occlusion, G edge wear, B glow, A tint. UV: (motion id, amount). UV2: pivot in the two axes that matter (game space)."""
import sys, os, json, math, random; sys.path.insert(0, os.path.dirname(__file__))
import bpy, bmesh, numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
from mk import spline, export, reset, mat, TAU
SPX, SPY, SPZ, BOBY, SLX, SLZ, SWZ, SWX, PULSE, BREATH = 2, 1, 3, 4, 5, 6, 7, 8, 9, 10   # game axes
V = Vector
def rx(a): return Matrix.Rotation(math.radians(a), 3, 'X')
def ry(a): return Matrix.Rotation(math.radians(a), 3, 'Y')
def rz(a): return Matrix.Rotation(math.radians(a), 3, 'Z')
class K:
    def __init__(s, name): s.name = name; s.v = []; s.f = []; s.m = []; s.fc = []; s.fa = []; s.n = []; s.mats = []; s.an = (0, 0, 0, 0); s.X = Matrix.Identity(4); s.tint = 0.0; s.gl = 0.0
    # ---- state
    def anim(s, kind=0, amt=0.0, pv=(0, 0, 0)):
        """pv in blender space"""
        g = (pv[0], pv[2], -pv[1])
        q = {1: (g[0], g[2]), 2: (g[1], g[2]), 3: (g[0], g[1]), 7: (g[0], g[1]), 8: (g[1], g[2]), 9: (g[0], g[2]), 10: (g[0], g[2]), 11: (g[0], g[2]), 13: (g[0], g[2]), 14: (g[1], g[2]), 15: (g[1], g[2])}.get(kind, (pv[0], pv[1])); s.an = (kind, amt, q[0], q[1]); return s
    def still(s): s.an = (0, 0, 0, 0); return s
    def at(s, p=(0, 0, 0), r=None, sc=1.0): s.X = Matrix.Translation(V(p)) @ (r.to_4x4() if r else Matrix.Identity(4)) @ Matrix.Scale(sc, 4); return s
    def home(s): s.X = Matrix.Identity(4); return s
    def _mi(s, m):
        if m not in s.mats: s.mats.append(m)
        return s.mats.index(m)
    def _bm(s, bm, m, bev=0.0, T=None, sharp=30, gl=None):
        bm.normal_update()
        if bev > 0:
            ed = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(sharp)]
            r = bmesh.ops.bevel(bm, geom=ed, offset=bev, offset_type='OFFSET', segments=1, profile=0.5, affect='EDGES', clamp_overlap=True); bf = set(r['faces'])
        else: bf = set()
        T = s.X @ (T or Matrix.Identity(4)); R = T.to_3x3(); bm.normal_update(); bm.verts.index_update(); b = len(s.v)
        flat = {f for f in bm.faces if f in bf}
        for v in bm.verts:
            n = V((0, 0, 0))
            for f in v.link_faces:
                if f not in flat: n += f.normal * f.calc_area()
            if n.length < 1e-9: n = v.normal
            s.v.append(T @ v.co); s.n.append((R @ n).normalized())
        mi = s._mi(m)
        for f in bm.faces: s.f.append(tuple(b + v.index for v in f.verts)); s.m.append(mi); s.fc.append((1.0 if f in flat else 0.0, s.gl if gl is None else gl, s.tint)); s.fa.append(s.an)
        bm.free(); return s
    # ---- solids
    def box(s, c, d, m='paint', bev=0.05, R=None, gl=None, top=None, grid=1.6):
        """top: (sx, sy) scale of the upper face"""
        bm = bmesh.new(); n = [max(1, min(6, int(round(x / grid)))) for x in d]; P = {}
        def vt(i, j, k):
            q = (i, j, k)
            if q not in P:
                x, y, z = i / n[0] - .5, j / n[1] - .5, k / n[2] - .5
                if top: w = z + .5; x *= 1 + (top[0] - 1) * w; y *= 1 + (top[1] - 1) * w
                P[q] = bm.verts.new((x * d[0], y * d[1], z * d[2]))
            return P[q]
        for k, fl in ((0, 1), (n[2], 0)):
            for i in range(n[0]):
                for j in range(n[1]): q = [vt(i, j, k), vt(i + 1, j, k), vt(i + 1, j + 1, k), vt(i, j + 1, k)]; bm.faces.new(q[::-1] if fl else q)
        for j, fl in ((0, 0), (n[1], 1)):
            for i in range(n[0]):
                for k in range(n[2]): q = [vt(i, j, k), vt(i + 1, j, k), vt(i + 1, j, k + 1), vt(i, j, k + 1)]; bm.faces.new(q[::-1] if fl else q)
        for i, fl in ((0, 1), (n[0], 0)):
            for j in range(n[1]):
                for k in range(n[2]): q = [vt(i, j, k), vt(i, j + 1, k), vt(i, j + 1, k + 1), vt(i, j, k + 1)]; bm.faces.new(q[::-1] if fl else q)
        return s._bm(bm, m, min(bev, min(d) * 0.3), Matrix.Translation(V(c)) @ (R.to_4x4() if R else Matrix.Identity(4)), 40, gl)
    def cyl(s, c, r, h, m='steel', ax='z', n=24, bev=0.04, r2=None, gl=None, cap=True, R=None, hs=None):
        """c is the centre"""
        r2 = r if r2 is None else r2; hs = hs or max(1, min(5, int(h / 2.2))); bm = bmesh.new(); rings = []
        for k in range(hs + 1):
            t = k / hs; rr = r + (r2 - r) * t; rings.append([bm.verts.new((rr * math.cos(TAU * j / n), rr * math.sin(TAU * j / n), (t - .5) * h)) for j in range(n)])
        for a, b in zip(rings, rings[1:]):
            for j in range(n): bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        if cap: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        Q = R or {'z': Matrix.Identity(3), 'x': ry(90), 'y': rx(-90)}[ax]
        return s._bm(bm, m, min(bev, h * .3, max(min(r, r2), .02) * .35) if cap else 0, Matrix.Translation(V(c)) @ Q.to_4x4(), 46, gl)
    def rev(s, prof, m='steel', c=(0, 0, 0), n=28, R=None, gl=None, wob=None, sharp=True):
        """prof [(r,z)] outside, bottom to top"""
        bm = bmesh.new(); rings = []
        for r, z in prof: rings.append([bm.verts.new((max(r, .001) * (wob(TAU * j / n, z) if wob else 1) * math.cos(TAU * j / n), max(r, .001) * (wob(TAU * j / n, z) if wob else 1) * math.sin(TAU * j / n), z)) for j in range(n)])
        for a, b in zip(rings, rings[1:]):
            for j in range(n): bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        return s._bm(bm, m, 0, Matrix.Translation(V(c)) @ (R.to_4x4() if R else Matrix.Identity(4)), gl=gl)
    def tor(s, c, R0, r, m='steel', ax='z', n=36, k=10, gl=None, a0=0, a1=360, R=None):
        bm = bmesh.new(); full = abs(a1 - a0) >= 360; N = n if full else max(3, int(n * (a1 - a0) / 360)) + 1; rings = []
        for i in range(N):
            a = math.radians(a0) + math.radians(a1 - a0) * i / (n if full else N - 1); rings.append([bm.verts.new(((R0 + r * math.cos(TAU * j / k)) * math.cos(a), (R0 + r * math.cos(TAU * j / k)) * math.sin(a), r * math.sin(TAU * j / k))) for j in range(k)])
        for i in range(N if full else N - 1):
            a, b = rings[i], rings[(i + 1) % N]
            for j in range(k): bm.faces.new((a[j], b[j], b[(j + 1) % k], a[(j + 1) % k]))
        if not full: bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
        Q = R or {'z': Matrix.Identity(3), 'x': ry(90), 'y': rx(90)}[ax]; return s._bm(bm, m, 0, Matrix.Translation(V(c)) @ Q.to_4x4(), gl=gl)
    def sph(s, c, r, m='steel', n=24, sc=(1, 1, 1), gl=None, a0=-90, a1=90, R=None):
        k = max(6, n // 2); return s.rev([(r * math.cos(math.radians(a0 + (a1 - a0) * i / k)) * sc[0], r * math.sin(math.radians(a0 + (a1 - a0) * i / k)) * sc[2]) for i in range(k + 1)], m, c, n, R, gl)
    def tube(s, pts, r, m='steel', n=10, gl=None, cap=True, r1=None):
        pts = [V(p) for p in pts]; bm = bmesh.new(); up = V((.31, .17, .93)).normalized(); rings = []; k = len(pts)
        for i, p in enumerate(pts):
            f = (pts[min(i + 1, k - 1)] - pts[max(i - 1, 0)]).normalized(); q = f.cross(up); q = q.normalized() if q.length > 1e-4 else V((1, 0, 0)); u = q.cross(f).normalized(); up = u; rr = r if r1 is None else r + (r1 - r) * i / (k - 1)
            rings.append([bm.verts.new(p + q * math.cos(TAU * j / n) * rr + u * math.sin(TAU * j / n) * rr) for j in range(n)])
        for a, b in zip(rings, rings[1:]):
            for j in range(n): bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        if cap: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return s._bm(bm, m, 0, gl=gl)
    def elbow(s, pts, r, m='steel', n=12, br=None, fl=True):
        """polyline pipe with rounded corners and flanges at the ends"""
        pts = [V(p) for p in pts]; br = br or r * 2.2; out = [pts[0]]
        for a, b, c in zip(pts, pts[1:], pts[2:]):
            d0 = (a - b); d1 = (c - b); q = min(br, d0.length * .48, d1.length * .48); p0 = b + d0.normalized() * q; p1 = b + d1.normalized() * q
            for i in range(6): t = i / 5; out.append(p0 * (1 - t) ** 2 + b * 2 * t * (1 - t) + p1 * t * t)
        out.append(pts[-1]); s.tube(out, r, m, n)
        if fl:
            for a, b in ((pts[0], pts[1]), (pts[-1], pts[-2])):
                d = (b - a).normalized(); s.cyl(a + d * r * .25, r * 1.42, r * .4, 'dark', R=d.to_track_quat('Z', 'Y').to_matrix(), n=n + 4, bev=.02)
        return s
    def horn(s, base, d, r, L, m='brass', neck=.12, gl=0.0, n=28, k=3.0):
        Q = V(d).normalized().to_track_quat('Z', 'Y').to_matrix(); pr = [(r * (neck + (1 - neck) * (i / 14) ** k), L * i / 14) for i in range(15)]; ins = [(a * .94, z + .01) for a, z in pr]
        s.rev(pr + [(r * 1.04, L * 1.0), (r * 1.05, L * 1.02), (r * 1.0, L * 1.03)] + ins[::-1][:-2], m, base, n, Q); s.cyl(V(base) + Q @ V((0, 0, L * .1)), r * neck * 1.0, .06, 'glow', R=Q, n=12, gl=1.0) if gl else None; return s
    # ---- dressing
    def bolts(s, c, r, n, ax='z', sz=.06, m='steel', rot=0):
        Q = {'z': Matrix.Identity(3), 'x': ry(90), 'y': rx(-90)}[ax]
        for i in range(n): a = TAU * i / n + rot; s.cyl(V(c) + Q @ V((r * math.cos(a), r * math.sin(a), 0)), sz, sz * .9, m, R=Q, n=6, bev=0)
        return s
    def rows(s, c, d, nx, ny, sz=.05, ax='z'):
        """bolt heads on the corners / border of a d[0] x d[1] plate"""
        Q = {'z': Matrix.Identity(3), 'x': ry(90) @ rz(90), 'y': rx(90), '-y': rx(-90)}[ax]
        for i in range(nx):
            for j in range(ny):
                if 0 < i < nx - 1 and 0 < j < ny - 1: continue
                s.cyl(V(c) + Q @ V((d[0] * (i / (nx - 1) - .5), d[1] * (j / (ny - 1) - .5), 0)), sz, sz, 'steel', R=Q, n=6, bev=0)
        return s
    def slats(s, c, d, n, ax='x', m='dark', tilt=35):
        """louvre: d = (width, thickness, height)"""
        for i in range(n):
            z = (i + .5) / n - .5; s.box(V(c) + V((0, 0, z * d[2])), (d[0], d[1], d[2] / n * .62) if ax == 'x' else (d[1], d[0], d[2] / n * .62), m, .01, rx(tilt) if ax == 'x' else ry(tilt), grid=99)
        return s
    def panel(s, c, d, face='-y', m='paint2', bev=.03, bolts=True):
        """raised cover plate on a side. d = (w, h)"""
        q = {'-y': ((d[0], .07, d[1]), (0, -.05, 0), 'y'), 'y': ((d[0], .07, d[1]), (0, .05, 0), 'y'), 'x': ((.07, d[0], d[1]), (.05, 0, 0), 'x'), '-x': ((.07, d[0], d[1]), (-.05, 0, 0), 'x')}[face]
        s.box(c, q[0], m, bev, grid=99)
        if bolts: s.rows(V(c) + V(q[1]) * .9, (d[0] - .22, d[1] - .22), 2, 2, .045, q[2])
        return s
    def screen(s, c, w, h, R=None, m='screen'):
        R = R or Matrix.Identity(3); s.box(c, (w + .16, .14, h + .16), 'dark', .04, R, grid=99); return s.box(V(c) + R @ V((0, -.08, 0)), (w, .03, h), m, 0, R, gl=1.0, grid=99)
    def gauge(s, c, r, ax='-y'):
        Q = {'-y': rx(90), 'y': rx(-90), 'x': ry(90), '-x': ry(-90), 'z': Matrix.Identity(3)}[ax]; s.cyl(c, r, .12, 'brass', R=Q, n=20, bev=.03); s.cyl(V(c) + Q @ V((0, 0, .05)), r * .8, .05, 'dial', R=Q, n=20, bev=0, gl=.6); return s
    def light(s, c, r=.09, ax='z'): s.cyl(c, r * 1.35, .08, 'dark', ax, 14, .02); d = {'z': (0, 0, .07), 'y': (0, -.07, 0), 'x': (.07, 0, 0)}[ax]; return s.sph(V(c) + V(d) * .6, r, 'state', 12, gl=1.0)
    def strip(s, c, d, m='state', gl=1.0): s.box(c, [x + (.05 if i != 2 or x < .2 else 0.05) for i, x in enumerate(d)], 'dark', .015, grid=99) if False else None; return s.box(c, d, m, 0, gl=gl, grid=99)
    def ladder(s, c, h, w=.5, face='-y'):
        for x in (-w / 2, w / 2): s.box(V(c) + (V((x, 0, h / 2)) if face in '-y' else V((0, x, h / 2))), (.05, .07, h), 'dark', .01, grid=99)
        for i in range(int(h / .34)): s.cyl(V(c) + V((0, 0, .25 + i * .34)), .022, w, 'steel', 'x' if face in '-y' else 'y', 6, 0)
        return s
    def rail(s, pts, h=1.05, m='dark', closed=False):
        P = [V(p) for p in pts]; P = P + [P[0]] if closed else P
        for a, b in zip(P, P[1:]):
            L = (b - a).length; n = max(1, int(L / 1.6))
            for z in (h, h * .55): s.tube([a + V((0, 0, z)), b + V((0, 0, z))], .032, m, 6)
            for i in range(n + 1): p = a.lerp(b, i / n); s.cyl(p + V((0, 0, h / 2)), .03, h, m, n=6, bev=0)
        return s
    def truss(s, a, b, w, m='dark', bays=6, r=.05, w1=None):
        """square lattice mast between a and b, vertical"""
        a, b = V(a), V(b); w1 = w1 or w; L = [[V((sx * (w + (w1 - w) * i / bays) / 2, sy * (w + (w1 - w) * i / bays) / 2, 0)) + a.lerp(b, i / bays) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for i in range(bays + 1)]
        for k in range(4): s.tube([L[0][k], L[-1][k]], r * 1.5, m, 6)
        for i in range(bays):
            for k in range(4): s.tube([L[i][k], L[i + 1][(k + 1) % 4]] if i % 2 else [L[i][(k + 1) % 4], L[i + 1][k]], r * .8, m, 5); s.tube([L[i + 1][k], L[i + 1][(k + 1) % 4]], r * .8, m, 5)
        return s
    def base(s, w, d, h=.35, m='conc', hz=True):
        s.box((0, 0, h / 2 - .4), (w, d, h + .8), m, .08)
        if hz:
            for x in (-1, 1): s.box((x * (w / 2 - .12), 0, h + .012), (.18, d - .3, .03), 'hazard', .008, grid=99)
        return s
    def feet(s, w, d, h=.5, sz=.7):
        for x in (-1, 1):
            for y in (-1, 1): s.box((x * (w / 2 - sz / 2), y * (d / 2 - sz / 2), h / 2 - .3), (sz, sz, h + .6), 'dark', .05, top=(.7, .7)); s.bolts((x * (w / 2 - sz / 2), y * (d / 2 - sz / 2), .06), sz * .42, 4, rot=.78)
        return s
    def port(s, k, d, p, n):
        """standard mouths so belts and pipes always meet the same collar. p, n in blender space"""
        p, n = V(p), V(n); ang = math.degrees(math.atan2(n.y, n.x)) + 90; X = s.X.copy(); s.X = X @ Matrix.Translation(p) @ rz(ang).to_4x4()   # local -y points outwards
        if k == 'belt':
            c = 'portin' if d == 'in' else 'portout'
            s.box((0, .55, -.35), (1.9, 1.1, .5), 'dark', .06); s.box((0, .4, -.07), (1.36, .9, .05), 'rubber', .01, grid=99)
            for x in (-1, 1): s.box((x * .88, .42, .42), (.22, .84, 1.4), 'steel', .05, grid=99); s.strip((x * .88, -.012, .42), (.07, .02, 1.0), c)
            s.box((0, .42, 1.2), (2.1, .84, .26), 'steel', .06, grid=99); s.box((0, .1, 1.2), (1.2, .26, .14), c, .02, gl=1.0, grid=99)
            for i in range(7): s.box((-.6 + i * .2, .3, .6), (.18, .03, .95), 'rubber', .005, rx(4 * ((i * 7) % 3 - 1)), grid=99)
            s.cyl((0, .06, -.14), .09, 1.5, 'steel', 'x', 10, .01)
        else:
            c = 'portin' if d == 'in' else ('portout' if d == 'out' else 'state')
            s.cyl((0, .5, 0), .42, 1.0, 'steel', 'y', 20, .03); s.cyl((0, .09, 0), .60, .18, 'dark', 'y', 20, .03); s.tor((0, -.004, 0), .5, .035, c, 'y', 28, 6, gl=1.0); s.bolts((0, -.02, 0), .51, 8, 'y', .045); s.cyl((0, 0.03, 0), .34, .1, 'rubber', 'y', 16, 0)
        s.X = X; return s
    def ports(s, b):
        for q in b.get('ports', []): s.port(q['k'], q['d'], (q['p'][0], -q['p'][2], q['p'][1]), (q['n'][0], -q['n'][2], q['n'][1]))
        return s
    # ---- finish
    def done(s, ao=16, dist=3.0, ground=True, sm=None):
        me = bpy.data.meshes.new(s.name); me.from_pydata([tuple(v) for v in s.v], [], s.f)
        for m in s.mats: me.materials.append(mat(m))
        me.polygons.foreach_set('material_index', s.m); me.polygons.foreach_set('use_smooth', [True] * len(s.f))
        nl = len(me.loops); lv = np.zeros(nl, np.int32); me.loops.foreach_get('vertex_index', lv); lt = np.repeat(np.arange(len(s.f)), [len(f) for f in s.f])
        A = np.ones(len(s.v), np.float32)
        if ao:
            bv = BVHTree.FromPolygons(s.v, s.f); rnd = random.Random(5); D = []
            for i in range(ao): z = 1 - (i + .5) / ao; a = i * 2.39996; q = math.sqrt(1 - z * z); D.append(V((q * math.cos(a), q * math.sin(a), z)).normalized())
            for i, (p, n) in enumerate(zip(s.v, s.n)):
                Q = n.to_track_quat('Z', 'Y'); o = p + n * .03; h = 0.0; w = 0.0
                for d in D:
                    e = Q @ d; w += d.z; hit = bv.ray_cast(o, e, dist)
                    if hit[0] is not None: h += d.z * (1 - hit[3] / dist) ** .5
                    elif ground and e.z < 0 and o.z / -e.z < dist and o.z > 0: h += d.z * (1 - (o.z / -e.z) / dist) * .7
                A[i] = max(.12, 1 - h / w)
        C = np.zeros((nl, 4), np.float32); fc = np.array(s.fc, np.float32); C[:, 0] = A[lv]; C[:, 1:] = fc[lt]
        a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); a.data.foreach_set('color', C.ravel())
        fa = np.array(s.fa, np.float32)[lt]
        for nm, i in (('UVMap', 0), ('UV2', 2)): u = me.uv_layers.new(name=nm); q = fa[:, i:i + 2].copy(); q[:, 1] = 1 - q[:, 1]; u.data.foreach_set('uv', q.ravel())
        me.normals_split_custom_set_from_vertices([tuple(n) for n in s.n]); me.update()
        o = bpy.data.objects.new(s.name, me); bpy.context.scene.collection.objects.link(o); return o
