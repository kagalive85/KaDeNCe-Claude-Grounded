"""Hand-placed landmarks, notes, nests and graves. Writes game/data/marks.json and checks every spot against the terrain."""
import json, math, sys, os
import numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'data')
N = 4096
def heights():
    b = np.frombuffer(open(f'{R}/height.bin', 'rb').read(), np.uint8); lo, hi = b[:N * N].astype(np.uint16), b[N * N:].astype(np.uint16)
    z = hi << 8 | lo; d = ((z >> 1) ^ (np.uint16(0) - (z & 1))).astype(np.uint16).reshape(N, N).copy(); d[:, 0] = np.cumsum(d[:, 0], dtype=np.uint16); q = np.cumsum(d, axis=1, dtype=np.uint16); return q
S = []
def site(id, name, b, x, z, props, log=None, crates=(), note=None, desc=''): S.append(dict(id=id, name=name, b=b, x=x, z=z, props=props, log=log, crates=list(crates), note=note, desc=desc))
P = lambda m, dx=0, dz=0, yaw=0, s=1.0, dy=0.0: [m, dx, dz, yaw, s, dy]
def ring(m, n, r, off=0, s=1.0, face=0, dy=0.0): return [P(m, round(r * math.sin(math.radians(off + 360 * i / n)), 1), round(r * math.cos(math.radians(off + 360 * i / n)), 1), off + 360 * i / n + face, s, dy) for i in range(n)]
# ---- The Lull
site('pod', 'Your Pod', 0, -655, 1682, [P('wreck_pod', 0, 0, 205)], log=None, desc='You arrived in this. It will not be leaving.')
site('stele1', 'The First Stele', 0, -455, 1545, [P('ruin_stele', 0, 0, 40), P('ruin_stump', -9, 5, 80), P('ruin_pillar', 8, -6, 10, .8)], log='L01')
site('bells', 'Bell Terrace', 0, -845, 1478, [P('ruin_bell', 0, 0, 120), P('ruin_wall', -10, -7, 30), P('ruin_pillar', 9, 5), P('ruin_pillar', 9, -5, 40, .9), P('ruin_stump', 2, 12, 200)], crates=[('reinforced_plate', 12), ('cable', 40)])
site('arches', 'The Quiet Arches', 0, -60, 1620, [P('ruin_arch', i * 3, -i * 17, 8 + i * 2, 1.0 - i * .04) for i in range(5)] + [P('ruin_disc', 14, -88, 20)], log='L02', crates=[('rotor', 8)])
site('hauler', 'The Fallen Hauler', 0, -190, 1985, [P('wreck_ship', 0, 0, 70), P('ruin_stump', 20, -12, 30)], log='L03', crates=[('modular_frame', 6), ('iron_rod', 100), ('reinforced_plate', 20)])
site('south', 'South Reach', 0, -640, 3240, [P('ruin_dome', 0, 0, 0), P('ruin_pillar', 15, 4), P('ruin_pillar', 15, -4), P('ruin_stele', -14, 9, 300)], log='L04', crates=[('motor', 4), ('steel_pipe', 60)])
site('stairold', 'The Old Stair', 0, -1430, 1085, [P('ruin_stairs', 0, 0, 180), P('ruin_wall', 9, -6, 90), P('ruin_arch', 0, -15, 0)], crates=[('copper_sheet', 60)])
site('reedring', 'Listening Ring', 0, 520, 1500, ring('ruin_pillar', 7, 13, 12) + [P('ruin_disc', 0, 0, 0, .9)], crates=[('quartz_crystal', 40)])
# ---- The Stopped Pipes
site('organ', 'Organ Court', 1, -2690, 1300, [P('ruin_dome', 0, 0, 40, 1.2), P('ruin_stele', 18, 0, 270), P('ruin_stele', -18, 3, 90)] + ring('ruin_pillar', 6, 26, 30, 1.15), log='L05', crates=[('steel_beam', 60), ('motor', 6)])
site('graves1', 'Twelve Markers', 1, -2100, 1640, [P('ruin_wall', 0, -10, 0), P('ruin_stump', 14, 2, 50)], log='L06')
site('pipeisle', 'Far Pipe', 1, -3640, 1420, [P('ruin_stele', 0, 0, 90, 1.3), P('ruin_arch', 10, 6, 45)], log='L07', crates=[('computer', 6), ('circuit_board', 30)])
site('pipesouth', 'Drone Hollow', 1, -2480, 2300, [P('ruin_bell', 0, 0, 0, 1.2), P('ruin_wall', 10, 4, 100), P('ruin_stump', -10, 0)], crates=[('encased_beam', 30)])
# ---- The Iridine Stairs
site('landing', 'The Landing', 2, -2330, -320, [P('ruin_disc', 0, 0, 0, 1.4)] + ring('ruin_stele', 4, 16, 45, 1.0, 180), log='L08', crates=[('iridine', 40), ('heavy_frame', 4)])
site('step9', 'Ninth Step', 2, -2980, -830, [P('ruin_stairs', 0, 0, 90, 1.4), P('ruin_pillar', -8, 8), P('ruin_pillar', -8, -8), P('wreck_pod', 14, 10, 40)], log='L09')
site('mirror', 'Mirror Walk', 2, -1690, -250, [P('ruin_arch', 0, i * 14, 0, 1.1) for i in range(4)], crates=[('glass', 60), ('quartz_crystal', 60)])
# ---- Lantern Fen
site('choir', 'The Drowned Choir', 3, 1690, 2060, [P('ruin_wall', -12, 0, 90, 1.1), P('ruin_wall', 12, 0, 90, 1.1), P('ruin_arch', 0, 13, 0, 1.2), P('ruin_dome', 0, -20, 0), P('ruin_stele', 0, 0, 180)], log='L10', crates=[('plastic', 80), ('rubber', 80)])
site('lantern', 'Lantern Row', 3, 1040, 2560, [P('ruin_pillar', (-1) ** i * 6, i * 9, 0, 1.0) for i in range(8)] + [P('ruin_bell', 0, -10, 90)], crates=[('glowsac', 20), ('burst_clip', 6)])
site('graves2', 'Number Nineteen', 3, 2080, 2390, [P('ruin_stump', 0, 0, 20, 1.2), P('wreck_pod', 12, -9, 130)], log='L11')
# ---- The Glass Orchard
site('glasshouse', 'The Glasshouse', 4, 2160, 690, [P('ruin_dome', 0, 0, 0, 1.4), P('ruin_stele', 0, 20, 180), P('ruin_pillar', 12, 14), P('ruin_pillar', -12, 14)], log='L12', crates=[('alu_casing', 60), ('supercomputer', 1)])
site('shard', 'Shard Court', 4, 3140, 420, [P('ruin_disc', 0, 0, 0, 1.2)] + ring('ruin_arch', 3, 18, 0, 1.0), crates=[('alclad', 60)])
site('orchisle', 'Orchard Isle', 4, 3240, 2370, [P('ruin_stele', 0, 0, 220, 1.2), P('wreck_ship', -24, 10, 160)], log='L13', crates=[('processor', 6), ('battery_cell', 40)])
# ---- Kiln Barrens
site('forge', 'The Cold Forge', 5, 2380, -1520, [P('ruin_dome', 0, 0, 90, 1.2), P('ruin_wall', 16, 6, 20), P('ruin_wall', -16, 6, -20), P('ruin_bell', 0, 17, 0)], log='L14', crates=[('titanium_ingot', 40), ('cermet', 20)])
site('ember', 'Ember Steps', 5, 1760, -1610, [P('ruin_stairs', 0, 0, 0, 1.3), P('ruin_arch', 0, -14, 0, 1.2), P('ruin_pillar', 10, 0), P('ruin_pillar', -10, 0)], crates=[('black_powder', 60), ('shard_clip', 6)])
site('kilnisle', 'The Last Ember', 5, 3690, -1540, [P('ruin_disc', 0, 0, 0, 1.3), P('ruin_stele', 0, -13, 0, 1.3)], log='L15', crates=[('servo', 6), ('magnet', 20)])
# ---- The Velvet Deep
site('under', 'Under-Bells', 6, -1180, -1340, [P('ruin_bell', 0, 0, 0, 1.4), P('ruin_bell', 16, 6, 140, 1.0), P('ruin_arch', -12, 8, 60), P('ruin_stele', 6, -14, 0)], log='L16', crates=[('hush_brick', 60), ('living_weave', 20)])
site('still', 'The Still Shore', 6, -1830, -1870, [P('ruin_disc', 0, 0, 0, 1.2), P('ruin_pillar', 12, 0, 0, 1.2), P('ruin_pillar', -12, 0, 0, 1.2), P('ruin_stele', 0, 14, 180, 1.2)], log='L17', crates=[('can_still', 20), ('iridine_lens', 6)])
site('velvisle', 'Isle of Hush', 6, -2950, -2990, [P('ruin_dome', 0, 0, 0, 1.2), P('ruin_stele', 14, 4, 270)], log='L18', crates=[('aerogel', 20), ('cryotape', 40)])
# ---- Rime Cantle
site('score', 'The Frozen Score', 7, 140, -2240, [P('ruin_wall', i * 15 - 30, (i % 2) * 4, 0, 1.2) for i in range(5)] + [P('ruin_stele', 0, 16, 180, 1.2)], log='L19', crates=[('coolant', 1), ('photonic_die', 6)][1:])
site('highbell', 'The High Bell', 7, -610, -3190, [P('ruin_bell', 0, 0, 40, 1.8), P('ruin_arch', 0, 17, 0, 1.3), P('ruin_stairs', 0, 28, 180, 1.3)], log='L20', crates=[('resonator', 6)])
site('rimepod', 'Cast Forty', 7, 1160, -2930, [P('wreck_pod', 0, 0, 80), P('ruin_stump', -12, 6)], log='L21', crates=[('servo', 8), ('supercomputer', 2)])
# ---- The Fermata
site('fermata', 'The Fermata', 8, 350, -450, [P('fermata', 0, -170, 0)] + ring('ruin_stele', 8, 62, 22.5, 1.5, 180) + [P('ruin_disc', 0, 0, 0, 2.6)], log='L22')
site('arch_s', 'South Gate', 8, 215, 395, [P('gate_rim', 0, 0, 0, 1.6), P('gate_door', 0, 0, 0, 1.6)])
site('arch_e', 'East Gate', 8, 1150, -795, [P('gate_rim', 0, 0, 66, 1.6), P('gate_door', 0, 0, 66, 1.6)])
site('arch_w', 'West Gate', 8, -560, -925, [P('gate_rim', 0, 0, 120, 1.6), P('gate_door', 0, 0, 120, 1.6)])
site('innerw', 'The Archive Stair', 8, -260, -560, [P('ruin_stairs', 0, 0, 90, 2.0), P('ruin_dome', -24, 0, 90, 1.8), P('ruin_stele', 8, 12, 45, 1.4)], log='L23', crates=[('tuned_cantite', 20)])
site('innere', 'Forty-One Chairs', 8, 960, -300, ring('ruin_stump', 10, 20, 0, .8) + [P('ruin_disc', 0, 0, 0, 1.8)], log='L24')
# ---- Markers of the forty who came before: site id -> numbers
G = {'graves1': (3, 7, 8, 11, 12, 14, 17, 21, 22, 26, 29, 31), 'graves2': (19, 23, 33), 'south': (4, 9), 'choir': (5, 16), 'landing': (13, 24), 'glasshouse': (18, 27), 'forge': (10, 20, 28), 'under': (15, 25), 'still': (30, 34), 'score': (32, 35), 'highbell': (36, 37), 'ember': (6,), 'kilnisle': (38,), 'velvisle': (39,), 'rimepod': (40,), 'innere': (1, 2)}
# ---- Held Notes: sixty small lights, each somewhere worth walking to
NOTES = [(-560, 1720), (-700, 1500), (-905, 1705), (-1240, 1470), (-980, 1040), (-330, 1450), (120, 1700), (420, 1300), (-420, 2360), (-760, 2560), (-330, 2820), (-900, 3080), (90, 2560), (-60, 1100), (700, 1050), (-1550, 1650),
         (-2230, 1330), (-2560, 1720), (-2950, 1480), (-3060, 1000), (-2420, 960), (-2700, 2120), (-2380, 2650), (-3700, 1230), (-2560, -60), (-2050, -640), (-2720, -980), (-3050, -420), (-2160, 420), (-1560, -20),
         (1250, 1700), (1460, 2320), (1980, 2160), (1720, 2820), (820, 2860), (2350, 1950), (1990, 60), (2680, 640), (2360, 1130), (3020, 1000), (3400, 760), (2850, 1500), (1800, -960), (2080, -1520), (2560, -1840), (2950, -1050), (2280, -2380), (3640, -1420),
         (-820, -1180), (-1480, -1520), (-2060, -1980), (-1300, -2320), (-1900, -1150), (30, -1950), (520, -2350), (-420, -2620), (900, -2580), (260, -3300), (60, -60), (690, -780)]
# ---- Nests: species, count, x, z, territory
NEST = [('mumbler', 5, -760, 1760, 60), ('mumbler', 4, -320, 1560, 70), ('mumbler', 5, -1000, 1330, 70), ('mumbler', 6, 60, 1350, 80), ('mumbler', 5, -520, 2620, 80), ('mumbler', 5, -1240, 1000, 70), ('mumbler', 4, 1500, 1850, 60), ('mumbler', 5, 2300, 860, 70),
        ('skein', 9, -640, 1580, 120), ('skein', 8, -100, 2350, 140), ('skein', 9, -1150, 1180, 120), ('skein', 8, 1900, 550, 130), ('skein', 8, -1300, -1250, 120), ('skein', 7, 350, -250, 160),
        ('thimblewick', 7, -500, 1480, 30), ('thimblewick', 6, -900, 1560, 30), ('thimblewick', 6, 500, 1520, 30), ('thimblewick', 6, -1400, 1120, 30), ('thimblewick', 6, 2100, 720, 30), ('thimblewick', 5, -2300, -300, 30),
        ('lanternback', 2, 1350, 2250, 90), ('lanternback', 2, 1800, 2350, 90), ('lanternback', 2, 950, 2700, 90), ('lanternback', 2, 2050, 1900, 90), ('lanternback', 1, -1450, 2000, 80),
        ('glasshound', 2, -1130, 1200, 45), ('glasshound', 3, -180, 2240, 50), ('glasshound', 3, -2360, 1490, 50), ('glasshound', 3, -2520, 2010, 50), ('glasshound', 3, -2800, 1140, 50), ('glasshound', 3, 2600, 900, 55), ('glasshound', 4, 2960, 300, 55), ('glasshound', 3, 2330, 560, 50), ('glasshound', 3, -2350, -160, 50), ('glasshound', 4, -2750, -650, 55), ('glasshound', 3, 3120, 1080, 50), ('glasshound', 2, 330, 1660, 45), ('glasshound', 3, -640, 2960, 50),
        ('spitter', 3, 2220, -1380, 55), ('spitter', 3, 2620, -2060, 55), ('spitter', 3, 1980, -2360, 50), ('spitter', 2, 2820, -1160, 50), ('spitter', 3, 1880, -1300, 50), ('spitter', 2, 3700, -1500, 60), ('spitter', 2, 2480, -1500, 50),
        ('warden', 2, 1260, 2150, 55), ('warden', 2, 1830, 2560, 55), ('warden', 2, 1010, 2620, 50), ('warden', 2, -1400, -1680, 55), ('warden', 2, -1860, -2160, 55), ('warden', 2, -2050, -2450, 50), ('warden', 2, -1000, -2050, 50), ('warden', 1, 1700, 2050, 45),
        ('rimewalker', 2, 300, -2540, 70), ('rimewalker', 2, -450, -2900, 70), ('rimewalker', 1, 980, -2350, 60), ('rimewalker', 2, 1280, -2660, 60), ('rimewalker', 1, 140, -2230, 50),
        ('unstrung', 1, 350, -450, 130), ('leviathan', 1, -2900, 2900, 700), ('leviathan', 1, 2700, 3000, 700), ('leviathan', 1, 350, -450, 900)]
H = heights()
HM, HR = -150.0, 1000.0   # must match rust/core/src/world.rs
def h(x, z): return H[int((z + 4096) / 8192 * N) % N, int((x + 4096) / 8192 * N) % N] / 65535 * HR + HM
def slope(x, z, r=4): v = [h(x + a, z + b) for a in (-r, 0, r) for b in (-r, 0, r)]; return (max(v) - min(v)) / (2 * r)
lakes = json.load(open(f'{R}/layout.json'))['lakes']
def wet(x, z): return h(x, z) < 1.5 or any(math.hypot(x - l['x'], z - l['z']) < l['r'] * 1.3 and h(x, z) < l['level'] + 1 for l in lakes)
def settle(x, z, what, need=.45):
    """Keep the chosen spot unless it is under water or on a cliff, then slide to the nearest good ground."""
    if not wet(x, z) and slope(x, z) < need: return x, z
    for r in range(6, 260, 6):
        for a in range(0, 360, 20):
            u, v = x + r * math.cos(math.radians(a)), z + r * math.sin(math.radians(a))
            if not wet(u, v) and slope(u, v) < need: print(f'moved {what} {r} m'); return round(u), round(v)
    raise SystemExit(f'no ground for {what}')
for s in S:
    if not s['id'].startswith('arch_') and s['id'] != 'fermata': s['x'], s['z'] = settle(s['x'], s['z'], s['id'], .35)
notes = [settle(x, z, f'note {i}') for i, (x, z) in enumerate(NOTES)]
nests = [dict(sp=a, n=b, x=x, z=z, r=r) for a, b, x, z, r in NEST]
for n in nests:
    if n['sp'] not in ('leviathan', 'skein'): n['x'], n['z'] = settle(n['x'], n['z'], 'nest ' + n['sp'])
json.dump(dict(sites=S, graves=G, notes=notes, nests=nests), open(f'{R}/marks.json', 'w'), separators=(',', ':'))
print(len(S), 'sites', sum(len(s['props']) for s in S), 'props', len(notes), 'notes', len(nests), 'nests', sum(len(v) for v in G.values()), 'graves; peak', H.max() / 65535 * HR + HM)
