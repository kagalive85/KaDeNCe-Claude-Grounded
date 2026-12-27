"""Decimates CC0 Poly Haven scans to game budgets and repacks them into one library."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from mk import *
reset(); out = sys.argv[sys.argv.index('--') + 1]; S = '/opt/kt/assets/ph/mod/'
want = dict(namaqualand_boulder_02=2600, namaqualand_boulder_03=2200, namaqualand_boulder_05=2400, namaqualand_boulder_06=2600, moon_rock_01=2200, moon_rock_03=1400, moon_rock_07=1500, coast_rocks_05=7000, namaqualand_cliff_02=9000, rock_09=1500,
 cheiridopsis_succulent=3200, crystalline_iceplant=3600, fern_02=3000, dead_quiver_trunk=3000, root_cluster_01=9000, quiver_tree_02=14000, othonna_cerarioides=5000)
O = []
for n, tri in want.items():
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{S}{n}/{n}.gltf'); new = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
    if len(new) > 1:
        new.sort(key=lambda o: -len(o.data.polygons)); new = new[:1] if n not in ('root_cluster_01',) else new
    o = new[0]; bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    t = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if t > tri: md = o.modifiers.new('d', 'DECIMATE'); md.ratio = tri / t; bpy.ops.object.modifier_apply(modifier='d')
    v = [q.co for q in o.data.vertices]; cx = (min(q.x for q in v) + max(q.x for q in v)) / 2; cy = (min(q.y for q in v) + max(q.y for q in v)) / 2; z = min(q.z for q in v)
    for q in o.data.vertices: q.co -= Vector((cx, cy, z))
    o.name = 'scan_' + n; o.data.name = o.name
    for q in [x for x in bpy.data.objects if x not in before and x is not o]: bpy.data.objects.remove(q)
    O.append(o)
export(out, O); print('scans', len(O))
