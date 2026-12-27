"""Tiny mesh toolkit shared by every generator. Vertex colour: R occlusion, G sway / wear, B glow, A tint mix."""
import bpy, bmesh, math, random, numpy as np
from mathutils import Vector, Matrix, Quaternion, noise
TAU = math.tau
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
_m = {}
def mat(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    return m
class M:
    def __init__(s): s.v = []; s.f = []; s.c = []; s.m = []; s.mats = []; s.cur = 0; s.sm = []; s.smooth = True; s.uv = {}
    def use(s, name, smooth=True):
        if name not in s.mats: s.mats.append(name)
        s.cur = s.mats.index(name); s.smooth = smooth; return s
    def vert(s, p, c=(1, 0, 0, 0)):
        s.v.append(tuple(p)); s.c.append(tuple(c) if len(c) == 4 else tuple(c) + (0,)); return len(s.v) - 1
    def face(s, ids): s.f.append(tuple(ids)); s.m.append(s.cur); s.sm.append(s.smooth)
    def tube(s, pts, rad, n=8, col=None, cap=True, twist=0.0, squash=1.0):
        """pts: list of Vector, rad: list or fn(t)"""
        pts = [Vector(p) for p in pts]; k = len(pts); rings = []
        up = Vector((0.31, 0.95, 0.05)).normalized()
        for i, p in enumerate(pts):
            t = i / (k - 1); f = (pts[min(i + 1, k - 1)] - pts[max(i - 1, 0)]).normalized()
            r = f.cross(up); r = r.normalized() if r.length > 1e-4 else Vector((1, 0, 0)); u = r.cross(f).normalized(); up = u
            R = rad(t) if callable(rad) else rad[i]; ring = []
            for j in range(n):
                a = TAU * j / n + twist * t
                ring.append(s.vert(p + r * math.cos(a) * R + u * math.sin(a) * R * squash, col(t, j / n) if col else (1, 0, 0, 0)))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for j in range(n): s.face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        if cap: s.face(rings[0][::-1]); s.face(rings[-1])
        return rings
    def revolve(s, prof, n=16, at=(0, 0, 0), rot=None, col=None, wob=None):
        """prof: [(r, z)], open surface"""
        rings = []; at = Vector(at)
        for i, (r, z) in enumerate(prof):
            t = i / (len(prof) - 1); ring = []
            for j in range(n):
                a = TAU * j / n; rr = r * (wob(t, a) if wob else 1)
                p = Vector((rr * math.cos(a), rr * math.sin(a), z));
                if rot: p = rot @ p
                ring.append(s.vert(p + at, col(t, j / n) if col else (1, 0, 0, 0)))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for j in range(n): s.face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        return rings
    def blade(s, base, d, side, L, w, seg=4, droop=0.5, col=None, fold=0.15, tipw=0.05):
        base, d, side = Vector(base), Vector(d).normalized(), Vector(side).normalized(); prev = None; p = base.copy(); q = d.copy()
        for i in range(seg + 1):
            t = i / seg; ww = w * (1 - t) ** 0.7 * (0.55 + 0.9 * math.sin(math.pi * min(t * 1.2 + 0.15, 1))) + w * tipw; c = col(t) if col else (0.4 + 0.6 * t, t, 0, 0)
            n = side.cross(q).normalized()
            row = (s.vert(p - side * ww + n * ww * fold, c), s.vert(p, c), s.vert(p + side * ww + n * ww * fold, c))
            if prev: s.face((prev[0], prev[1], row[1], row[0])); s.face((prev[1], prev[2], row[2], row[1]))
            prev = row; q = (q + Vector((0, 0, -droop / seg)) * (1 + t)).normalized(); p = p + q * (L / seg)
        return p
    def prism(s, at, r, h, n=6, rot=0, col=None, top=None, taper=1.0, tilt=(0, 0), bev=0.12):
        at = Vector(at); R = Matrix.Rotation(tilt[0], 3, 'X') @ Matrix.Rotation(tilt[1], 3, 'Y')
        lv = [(r, 0), (r * taper, h - r * bev), (r * taper * (1 - bev), h)]; rings = []
        for q, (rr, z) in enumerate(lv):
            c = (col(z / h) if col else (0.4 + 0.6 * z / h, 0, 0, 0)); rings.append([s.vert(at + R @ Vector((rr * math.cos(rot + TAU * j / n), rr * math.sin(rot + TAU * j / n), z)), c) for j in range(n)])
        for a, b in zip(rings, rings[1:]):
            for j in range(n): s.face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        s.face(rings[-1]); return rings
    def box(s, c, d, col=(1, 0, 0, 0), R=None):
        c = Vector(c); x, y, z = d[0] / 2, d[1] / 2, d[2] / 2; q = []
        for a in (-x, x):
            for b in (-y, y):
                for e in (-z, z): p = Vector((a, b, e)); q.append(s.vert(c + (R @ p if R else p), col))
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): s.face([q[i] for i in f])
        return q
    def crystal(s, at, d, r, L, n=6, col=None, tip=0.28, rot=0):
        at, d = Vector(at), Vector(d).normalized(); Q = d.to_track_quat('Z', 'Y'); rings = []
        for rr, z in ((r * 0.82, 0), (r, L * 0.35), (r * 0.86, L * (1 - tip))):
            rings.append([s.vert(at + Q @ Vector((rr * math.cos(rot + TAU * j / n) * (1 + 0.18 * ((j * 7) % 3 - 1)), rr * math.sin(rot + TAU * j / n), z + (0.12 * r * ((j * 5) % 3) if z else 0))), col(z / L) if col else (0.5 + 0.5 * z / L, 0, z / L, 0)) for j in range(n)])
        for a, b in zip(rings, rings[1:]):
            for j in range(n): s.face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        t = s.vert(at + Q @ Vector((r * 0.2, 0, L)), col(1) if col else (1, 0, 1, 0))
        for j in range(n): s.face((rings[-1][j], rings[-1][(j + 1) % n], t))
    def obj(s, name, sharp=None):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f)
        for n in s.mats: me.materials.append(mat(n))
        me.polygons.foreach_set('material_index', s.m); me.polygons.foreach_set('use_smooth', s.sm)
        a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.array(s.c, dtype=np.float32).ravel())
        me.validate(); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces]) if s.__dict__.get('fix', False) else None; bm.to_mesh(me); bm.free()
        if sharp is not None: me.set_sharp_from_angle(angle=math.radians(sharp))
        return o
def spline(pts, n):
    pts = [Vector(p) for p in pts]; out = []
    P = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    for i in range(n + 1):
        t = i / n * (len(pts) - 1); k = min(int(t), len(pts) - 2); f = t - k; a, b, c, d = P[k:k + 4]
        out.append(0.5 * ((2 * b) + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return out
def export(path, objs=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in (objs or bpy.data.objects): o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_tangents=False, export_animations=False, export_image_format='AUTO')
