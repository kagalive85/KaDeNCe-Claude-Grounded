# KaDeNCe - build plan (spoiler-free)

> Story twists live in `docs/SPOILERS_story.md`. Don't open it if you want to be surprised.

**Pitch.** Earth is failing. You are a *Tuner*, dropped alone on **Sarabande**, a world that hums, to turn it into
the parts of a machine that will save home. Your only company is **Tacit**, the dry, warm intelligence in your suit.
Build, optimise, listen. Not everything adds up.

**Direction (chosen by the player).** Grounded alien realism · slow-burn mystery · one voiced companion · first person,
with an overhead survey-drone mode that is *earned* · creatures guard the good places, with a passive mode ·
cadence is core but forgiving · 40+ hours at the default pace · Resonant Glass UI · adaptive hybrid score.
Tie-breakers: visual spectacle, factory depth, world and exploration.

## Technology
| Layer | Choice | Why |
|---|---|---|
| Engine | Godot 4.7.2, Forward+ / Vulkan | SDFGI, SSR, SSIL, volumetric fog, FSR2, Windows export |
| Core | Rust GDExtension (`rust/`) | world generation, terrain meshing, scattering, factory simulation |
| Models | Blender 4.5 headless scripts (`tools/blender`) | one consistent machine kit, baked AO and edge wear |
| Materials | Poly Haven / ambientCG (CC0) | scanned rock, ground and metal |
| Audio | scripted synthesis + open samples, Kokoro TTS (Apache-2.0) | score, stems, machine voices, Tacit |

## World - Sarabande, 8.2 x 8.2 km, hand-composed
The Lull (start) · The Stopped Pipes · The Iridine Stairs · Lantern Fen · The Glass Orchard · Kiln Barrens ·
The Velvet Deep · Rime Cantle · The Fermata. Every resource node, ruin and landmark is hand-placed.

## The cadence mechanic
- Each machine has a **tempo** dial (overclock/underclock).
- Uninterrupted work builds **groove**. Starved or blocked machines lose it.
- Neighbours linked by belts whose tempos form simple ratios (1:1, 1:2, 2:3, 3:4) are **in cadence**:
  faster work, less power, a visible glow and an audible part in the music.
- No penalty for ignoring it. Groove earns **Overtones**, spent on alternate recipes.

## Content targets
100+ items, 130+ recipes with alternates, 70+ buildables, 9 tiers, a research desk with several trees,
5 orbital deliveries, belts Mk1-5, lifts, smart splitters, fluids, trains, drones, skimmer, jetpack,
8+ creature species, 9 biomes, voiced story, cutscenes, several endings, endless play afterwards.

## Build order
1. Rust world generation and terrain  2. Look: sky, light, water, materials, flora, post  3. Blender kit
4. Factory simulation and content data  5. Player, building, logistics  6. UI  7. Story, voice, music
8. Creatures, trains, drones, overhead mode  9. Polish, Windows export, delivery
