"""Hand-placed resource nodes. purity 0 lean, 1 fair, 2 rich."""
import json, os, math
N = """
# --- The Lull: the starting country
iron_ore 1 -545,1580 ; iron_ore 1 -500,1625 ; iron_ore 0 -705,1555 ; copper_ore 1 -735,1700 ; copper_ore 0 -770,1650 ; limestone 1 -590,1795 ; limestone 0 -480,1760
iron_ore 2 -1130,1190 ; iron_ore 1 -1190,1240 ; iron_ore 1 -1090,1290 ; copper_ore 1 -1220,1330 ; limestone 1 -1050,1150
coal 1 30,1800 ; coal 1 38,1890 ; coal 0 90,2050 ; coal 2 330,1660 ; raw_quartz 1 -330,1290 ; raw_quartz 0 -380,1240
iron_ore 1 -180,2200 ; iron_ore 2 -80,2310 ; copper_ore 2 -60,2190 ; copper_ore 1 -200,2300 ; limestone 2 -250,2130 ; coal 1 -330,2420
iron_ore 1 160,1330 ; copper_ore 1 230,1420 ; limestone 1 120,1430 ; raw_quartz 1 330,1300 ; sulfur 0 480,1520
iron_ore 1 -560,2900 ; copper_ore 1 -640,2980 ; coal 1 -480,3060 ; limestone 1 -720,2820 ; geyser 1 -300,2980
iron_ore 1 -1290,280 ; limestone 1 -1230,190 ; copper_ore 1 -1370,330 ; raw_quartz 2 -1200,330 ; coal 1 -1480,480
# --- The Stopped Pipes: basalt and deep water
iron_ore 2 -2340,1440 ; iron_ore 2 -2290,1500 ; iron_ore 1 -2420,1560 ; copper_ore 2 -2250,1590 ; limestone 2 -2430,1470
coal 2 -2470,1980 ; coal 2 -2530,2060 ; coal 1 -2420,2040 ; sulfur 1 -2560,1950 ; sulfur 1 -2820,1420 ; hushstone 1 -2950,1150 ; hushstone 1 -3010,1200 ; hushstone 2 -2830,900
iron_ore 1 -2720,1700 ; crude 1 -3100,1500 ; crude 1 -3080,1580 ; raw_quartz 1 -2230,1200 ; hushstone 0 -2130,1700 ; geyser 1 -2650,2400 ; copper_ore 1 -2300,2350 ; crude 2 -3640,1350 ; geyser 2 -3600,1260
# --- The Iridine Stairs
iridine 1 -2330,-120 ; iridine 1 -2390,-200 ; iridine 2 -2760,-690 ; iridine 1 -2700,-610 ; iridine 0 -2060,120 ; iridine 2 -2980,-1080 ; iridine 1 -2920,-1150
copper_ore 2 -2300,-220 ; copper_ore 1 -2820,-600 ; raw_quartz 2 -2420,-90 ; raw_quartz 1 -2720,-760 ; iron_ore 1 -1980,-420 ; limestone 1 -2540,-260
sulfur 1 -2860,60 ; coal 1 -2100,250 ; stillwater 1 -2450,215 ; crude 1 -2930,-560 ; cantite 0 -2560,-1280 ; bauxite 0 -2200,-700
# --- Lantern Fen: oil and rot
crude 1 1210,2130 ; crude 2 1290,2200 ; crude 1 1300,2090 ; crude 1 1760,2500 ; crude 2 1840,2590 ; crude 1 1880,2510 ; crude 0 1010,2620
limestone 1 1180,2220 ; coal 1 1420,2030 ; sulfur 1 1830,2660 ; sulfur 2 2050,2320 ; iron_ore 1 1710,2610 ; copper_ore 1 1600,1760 ; raw_quartz 1 2110,2040 ; geyser 1 1530,2750 ; geyser 1 2000,2630 ; iron_ore 1 960,2950 ; monazite 0 1330,2940
# --- The Glass Orchard: quartz and silence
raw_quartz 2 2560,850 ; raw_quartz 2 2660,930 ; raw_quartz 1 2570,960 ; raw_quartz 2 2990,250 ; raw_quartz 1 3060,340 ; limestone 2 2690,840 ; limestone 1 2950,350
copper_ore 2 2480,930 ; iron_ore 1 2920,240 ; ilmenite 1 3080,1050 ; ilmenite 2 3150,1130 ; ilmenite 1 2330,560 ; crude 1 2050,730 ; crude 1 3290,560 ; sulfur 1 2160,150 ; bauxite 1 2420,-60 ; nitrogen 1 2830,1320 ; hushstone 1 2080,1080 ; ilmenite 2 3250,2350 ; geyser 2 3180,2290
# --- Kiln Barrens: bauxite, fire
bauxite 2 2190,-1300 ; bauxite 1 2290,-1390 ; bauxite 1 2200,-1420 ; bauxite 2 2550,-2020 ; bauxite 2 2650,-2090 ; bauxite 1 3080,-1000 ; bauxite 1 3140,-900
iron_ore 2 2310,-1300 ; iron_ore 2 2630,-1980 ; coal 2 2170,-1540 ; coal 1 2540,-2150 ; copper_ore 2 1900,-1300 ; sulfur 2 2060,-1700 ; sulfur 1 2640,-1100 ; sulfur 1 2830,-1500
ilmenite 2 1960,-2350 ; ilmenite 1 2030,-2420 ; monazite 1 2330,-2330 ; monazite 2 2390,-2265 ; geyser 2 2010,-2060 ; geyser 2 2820,-1160 ; geyser 1 1870,-1960 ; limestone 1 1650,-560 ; iron_ore 1 1760,-470 ; copper_ore 1 1640,-450 ; crude 1 2950,-700 ; monazite 2 3700,-1500
# --- The Velvet Deep: soft ground, breathing
mycel 2 -1290,-1620 ; mycel 1 -1400,-1700 ; mycel 2 -1830,-2210 ; mycel 1 -1790,-2110 ; mycel 1 -900,-1050 ; hushstone 2 -1420,-1600 ; hushstone 2 -1900,-2100 ; hushstone 1 -1150,-2250
iron_ore 2 -1320,-1720 ; copper_ore 2 -1900,-2200 ; coal 1 -1650,-1350 ; coal 2 -1000,-2050 ; limestone 1 -1235,-1745 ; murmur 1 -1330,-2150 ; murmur 2 -1470,-2300 ; murmur 1 -2010,-1650 ; murmur 1 -730,-1420
stillwater 2 -1560,-2010 ; stillwater 1 -950,-1500 ; raw_quartz 1 -1780,-1500 ; monazite 1 -2050,-2450 ; crude 1 -1560,-2620 ; cantite 0 -1120,-1290 ; sulfur 1 -760,-1880 ; cantite 1 -2950,-2950
# --- Rime Cantle: high, cold, thin
nitrogen 2 260,-2490 ; nitrogen 1 360,-2590 ; nitrogen 2 -480,-2860 ; nitrogen 1 -420,-2940 ; nitrogen 1 1080,-2750 ; iron_ore 2 250,-2600 ; iron_ore 2 330,-2480 ; copper_ore 2 -500,-2950
raw_quartz 2 -390,-2850 ; raw_quartz 2 390,-2510 ; coal 2 210,-2520 ; monazite 1 -80,-2480 ; monazite 1 980,-2330 ; ilmenite 1 -760,-2990 ; limestone 2 430,-2765 ; crude 1 60,-3050 ; hushstone 1 1300,-2650 ; geyser 1 900,-3010 ; cantite 0 90,-1960
# --- The Fermata: what everyone came for
cantite 2 60,-480 ; cantite 2 640,-400 ; cantite 2 350,-760 ; cantite 2 330,-130 ; cantite 1 -110,-720 ; cantite 1 820,-700 ; cantite 1 790,-90 ; cantite 1 -120,-120 ; iridine 2 580,-820 ; hushstone 2 100,-880 ; iron_ore 2 610,0 ; copper_ore 2 90,30
"""
out = []
for line in N.strip().splitlines():
    if line.startswith('#'): continue
    for e in line.split(';'):
        r, p, c = e.split(); x, z = map(float, c.split(','))
        out.append(dict(res=r, p=int(p), x=x, z=z))
path = os.path.join(os.path.dirname(__file__), '../../game/data/layout.json')
L = json.load(open(path)); L['nodes'] = [n for n in out]
for n in out:
    if n['res'] == 'stillwater': continue
    for k in L['lakes']:
        if math.hypot(n['x'] - k['x'], n['z'] - k['z']) < k['r'] * 1.25: print('IN LAKE', n)
    for c in L['cuts']:
        if c['raise']: continue
        for a, b in zip(c['pts'], c['pts'][1:]):
            vx, vz = b[0]-a[0], b[1]-a[1]; t = max(0, min(1, ((n['x']-a[0])*vx+(n['z']-a[1])*vz)/(vx*vx+vz*vz)))
            if math.hypot(n['x']-a[0]-vx*t, n['z']-a[1]-vz*t) < c['w'] + 45: print('IN GORGE', n)
for i, a in enumerate(out):
    for b in out[:i]:
        if math.hypot(a['x']-b['x'], a['z']-b['z']) < 45: print('TOO CLOSE', a, b)
json.dump(L, open(path, 'w'), indent=0)
from collections import Counter
print(len(out), dict(Counter(n['res'] for n in out)))
