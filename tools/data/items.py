# id | name | shape | colour a | colour b | stack | tier | description
SOLIDS = """
iron_ore|Iron Ore|ore|7a4a3a|a5715a|100|0|Rust with ambitions.
copper_ore|Copper Ore|ore|b0643a|3f7a68|100|0|Green where the air has been at it.
limestone|Limestone|ore|b9b2a0|8d8778|100|0|Shell beds. Something used to swim here.
coal|Coal|ore|1b1b1f|34343c|100|3|Compressed forest. The assay will not say which forest.
raw_quartz|Raw Quartz|crystal|d7dfe8|a9b8cc|100|1|Rings when dropped. Everything here rings when dropped.
sulfur|Sulfur|ore|d8c33a|a8921f|100|3|Smells exactly how you think.
bauxite|Bauxite|ore|a4492e|cf7a52|100|7|Red clay, light metal. Kiln Barrens is mostly this.
ilmenite|Ilmenite|ore|2c2a33|5b5668|100|7|Black titanium sand, heavier than it looks.
monazite|Monazite|ore|9a5b1f|c98a3a|100|8|Rare earths and a little thorium. Mildly warm. Wash your hands.
cantite|Cantite|crystal|6fe7d8|e9b8ff|100|8|Holds a note for hours. Best ore on Sarabande, says the Compact, twice.
iridine|Iridine|crystal|c05ad0|38c6c0|100|4|Stepped metallic crystal. Every face a different colour, none of them pigment.
hushstone|Hushstone|ore|15161c|2b2d3a|100|5|Black glass that swallows sound. Tap it and nothing happens, very convincingly.
mycel|Velvet Mycel|ore|7a3a6e|d08ab8|100|5|Dense root-felt from the Velvet Deep. Grows back faster than you dig.
reedpulp|Reedpulp|fiber|6d8f6a|b7a35a|200|0|Chopped hushgrass and cap flesh. Burns if you are patient.
timber|Quill Timber|rod|8a6a4a|c09a6a|100|0|Honey-coloured wood with no rings in it at all.
carapace|Carapace|shell|3c4a52|8fb0b0|50|0|Creature plating. Light, layered, better engineered than ours.
glowsac|Glow Sac|cell|ffb35a|ff7a3a|50|1|Still lit. Tacit has asked you to stop shaking it.
marrowfruit|Marrowfruit|fruit|e2725b|ffd0a0|50|0|Tastes of apricot and iron. Mends you slightly.
iron_ingot|Iron Ingot|ingot|6f7178|a9adb5|100|0|The beginning of nearly everything.
copper_ingot|Copper Ingot|ingot|c4703f|e79a63|100|0|Soft, warm, agreeable.
iron_plate|Iron Plate|plate|7c8088|b5bac2|200|0|Flat, by design.
iron_rod|Iron Rod|rod|7c8088|b5bac2|200|0|A plate with focus.
screw|Screws|screw|8d9199|c5cad2|500|0|You will need more than you have. This is always true.
wire|Copper Wire|spool|c4703f|f0a870|500|0|Hums at 50 Hz, a little flat of G.
cable|Cable|coil|22262c|c4703f|200|0|Wire that has learned to work together.
concrete|Concrete|sack|a8a59c|6d6b66|500|0|Limestone's retirement plan.
cog|Cogwheel|gear|8a7a55|c9b27a|200|2|Bronze-washed iron teeth. Meshes with everything, argues with nothing.
bearing|Roller Bearing|bearing|9aa0a8|dfe4ea|200|2|The difference between a machine and a fire.
copper_sheet|Copper Sheet|sheet|c4703f|f2b27e|200|1|Rolled thin enough to sing.
reinforced_plate|Reinforced Plate|rplate|6a7078|c9a45a|100|1|Two plates and a grudge.
rotor|Rotor|rotor|80858d|c4703f|100|2|Wants to spin. Let it.
modular_frame|Modular Frame|frame|707780|c08a3a|50|2|A box of right angles.
keel_plate|Keel Plate|part_keel|4e5a63|e0a64a|50|2|METRONOME PART. Load-bearing spine for something very tall.
biomass|Biomass|fiber|5a6f3a|8f9f4a|200|0|Everything you mowed, but obedient.
biobrick|Reed Briquette|brick|5d4a2c|8a7040|200|2|Dense, slow, smells of autumn.
gearbox|Gearbox|box|5c6066|c9b27a|50|4|Turns fast-and-weak into slow-and-sure.
steel_ingot|Steel Ingot|ingot|3f454d|7e8791|100|3|Iron with a memory of coal.
steel_beam|Steel Beam|beam|4a525b|8c96a1|200|3|I for integrity.
steel_pipe|Steel Pipe|pipe|4a525b|8c96a1|200|3|A beam that listens.
spring|Steel Spring|spring|6a747f|b9c3ce|200|4|Stored impatience.
encased_beam|Stonecore Beam|beam|8e8a80|4a525b|100|4|Steel wearing stone. Holds up the sky, if asked.
stator|Stator|stator|4a525b|d0824a|100|4|Stays still so the rotor needn't.
motor|Motor|motor|3b5a5e|d9b25a|50|4|First thing you've made that wants to go somewhere.
lattice_truss|Lattice Truss|part_truss|56616b|e0a64a|50|4|METRONOME PART. Rated for loads nobody has explained.
harness_loom|Harness Loom|part_loom|2b2f36|e0a64a|50|4|METRONOME PART. Nine kilometres of cable, very neatly.
quartz_crystal|Quartz Crystal|crystal|eaf4ff|b8d4f0|100|2|Keeps better time than you do.
silica|Silica|powder|e8e4da|c9c2b2|200|2|Sand, promoted.
glass|Plate Glass|sheet|bfe6e2|8fc6c8|200|5|Poured flat. The dunes do it themselves when lightning helps.
ceramic|Technical Ceramic|brick|efe9dc|c8bda6|200|5|Doesn't conduct, doesn't melt, doesn't chat.
plastic|Plastic|brick|d8dde2|7fa8c0|200|5|A million years of plankton, now stackable.
rubber|Rubber|brick|1e2024|3b3f46|200|5|Shrugs professionally.
resin|Polymer Resin|powder|c08a2a|e0b860|200|5|By-product with prospects.
gasket|Gasket|ring|1e2024|c4703f|200|5|Keeps the inside in.
petroleum_coke|Petroleum Coke|ore|26262c|45454f|200|5|What oil leaves behind when it gets serious.
circuit_board|Circuit Board|board|1f5a48|d9b25a|200|5|A small city with excellent roads.
computer|Computer|computer|2d333b|58d0c0|50|5|Counts to one, extremely quickly.
crystal_oscillator|Crystal Oscillator|osc|cfd8e2|58d0c0|100|6|A metronome the size of a thumb. Someone at the Compact likes a theme.
hydraulic_ram|Hydraulic Ram|ram|c0a040|7e8791|50|6|Persuasion, bottled.
heavy_frame|Heavy Frame|hframe|3f454d|d06a3a|50|6|The serious version.
governor_unit|Governor Unit|part_gov|33404a|e0a64a|50|6|METRONOME PART. Stops the rest of it running away.
carbon_cloth|Carbon Cloth|cloth|17191d|3a3f48|100|6|Woven soot. Stronger than the beam it replaces.
living_weave|Living Weave|cloth|8a3a6e|e0a0c8|100|6|Mycel and rubber. Repairs its own pinholes overnight.
optic_fibre|Optical Fibre|spool|cfeff0|58d0c0|200|7|Glass, stretched until light can't get out.
canister|Canister|can|c8ccd2|e0a64a|100|5|Holds what won't hold itself.
can_water|Canned Water|can|4a90c0|c8ccd2|100|5|Hydration, stackable.
can_crude|Canned Crude|can|1c1c20|c8ccd2|100|5|Handle with regret.
can_fuel|Canned Fuel|can|e08a2a|c8ccd2|100|5|Feeds the Updraft Pack.
can_bright|Canned Brightfuel|can|ff5a3a|ffe08a|100|7|Feeds the Updraft Pack alarmingly well.
can_still|Canned Stillwater|can|0c0c18|8a7ad0|100|7|The surface inside is perfectly flat. Turn it over. Still flat.
alu_scrap|Aluminium Scrap|ore|c2c6cc|e6eaef|500|7|Confetti from the lightest metal you'll love.
alu_ingot|Aluminium Ingot|ingot|c6ccd4|f0f4f8|100|7|Feels like lifting a photograph of an ingot.
alu_casing|Aluminium Casing|box|c6ccd4|8a94a0|200|7|Somewhere for the clever bits to live.
alclad|Alclad Sheet|sheet|d6dce4|c4703f|200|7|Aluminium with a copper lining.
heat_sink|Heat Sink|sink|c6ccd4|c4703f|100|7|Fins. It is mostly fins.
black_powder|Black Powder|powder|22222a|50505a|200|3|Impatient dust.
battery_cell|Battery Cell|cell|2f6a5a|d9e04a|200|7|A small promise of motion.
titanium_sponge|Titanium Sponge|ore|8f949c|bcc2ca|200|7|Porous, grey, surprisingly eager.
titanium_ingot|Titanium Alloy|ingot|8f99a6|c6d2e0|100|7|Aeronautical-grade stubbornness.
titanium_plate|Titanium Plate|plate|97a2b0|d6e0ec|200|7|Shrugs at re-entry.
cermet|Cermet Tile|brick|b8b0a4|97a2b0|200|8|Half ceramic, half metal, wholly unbothered.
rare_earth_oxide|Rare Earth Oxide|powder|e8a0b0|f0d0a0|200|8|Pink and expensive.
magnet|Sintered Magnet|ring|50545c|c04a3a|200|8|Keep away from Tacit.
servo|Servo Drive|motor|2d4a52|c04a3a|50|8|A motor that knows where it is.
voice_coil|Voice Coil|coil|c04a3a|e79a63|100|8|Turns current into sound. Or, here, the other way round.
silicon_boule|Silicon Boule|boule|4a505c|8a92a2|50|7|A single perfect crystal, grown like a candle.
logic_wafer|Logic Wafer|wafer|6a5a9a|58d0c0|100|7|Four hundred tiny arguments, all settled.
processor|Processor|chip|1c2228|d9b25a|100|7|Runs hot. Has opinions.
photonic_die|Photonic Die|chip|3a1f5a|58f0d8|100|8|Thinks in colours.
supercomputer|Supercomputer|computer|1a1f28|c05ad0|50|7|Mostly used for scheduling thank-you messages.
transceiver|Field Transceiver|osc|33404a|58d0c0|50|7|Speaks to orbit. Orbit is brisk.
aerogel|Aerogel|cloth|cfe4f4|e8f4ff|200|8|Frozen smoke. Ninety-nine parts nothing.
thorium_pellet|Thorium Pellet|boule|5a6a4a|a0d060|200|8|Slow fire.
thorium_rod|Thorium Fuel Rod|rod|4a5a50|b0f070|50|8|Warm to the touch. Stop touching it.
spent_thorium|Spent Thorium|rod|3a3a30|80803a|50|8|Still warm. Be a grown-up about it.
waste_glass|Vitrified Waste|brick|3a5a3a|80c080|200|8|Trouble, set in glass. Safe to give away.
iridine_bar|Iridine Bar|ingot|b060d8|40d0c0|100|4|Colour with a melting point.
iridine_lens|Iridine Lens|lens|d080f0|60f0e0|100|7|Bends sound as well as light. The manual is silent on why.
hush_brick|Hush Brick|brick|14151b|3a3d50|200|5|Stack enough and you can hear your own pulse.
cryotape|Cryotape|spool|b060d8|d8e8ff|200|8|Carries current forever, provided you never let it get warm.
songsteel_ingot|Songsteel Ingot|ingot|4a6a78|7ff0e0|100|8|Steel that hums back.
songwire|Songwire|spool|5a8a98|8ffff0|500|8|Tuned by hand. Whose hand is unrecorded.
tuned_cantite|Tuned Cantite|crystal|8ffff0|ffd0ff|100|8|Holds one note, forever, in tune.
resonator|Resonator|lens|58f0d8|ffe0a0|100|8|Listens at one pitch and ignores everything else.
phase_coil|Phase Coil|coil|b060d8|8ffff0|100|8|Winds sideways.
standing_wave_cell|Standing Wave Cell|cell|58f0d8|ff9ae0|50|9|Energy that has agreed to stay put.
null_lattice|Null Lattice|frame|0e0f14|5a5f80|50|9|A shape of silence.
stillmass|Stillmass|ore|05050c|8a7ad0|50|9|Weighs what it weighs yesterday.
gravitic_bearing|Gravitic Bearing|bearing|2a2a48|a090ff|50|9|Turns without touching anything, including gravity.
memory_reed|Memory Reed|part_reed|8ffff0|ffffff|50|9|METRONOME PART. Vibrates before you touch it.
isochron|Isochron|part_iso|cfd8e2|e0a64a|50|8|METRONOME PART. Every one keeps the same time. Nobody set them.
pendulum_bob|Pendulum Bob|part_bob|7a5a2a|e0a64a|50|8|METRONOME PART. A tonne and a half, balanced on a fingertip.
regulator_drive|Regulator Drive|part_reg|33404a|e0a64a|50|8|METRONOME PART. Decides how fast the future arrives.
cantor_projector|Cantor Projector|part_cant|3a1f5a|58f0d8|50|8|METRONOME PART. Aims a note at the centre of a world.
escapement|Escapement|part_esc|e0a64a|8ffff0|50|9|METRONOME PART. Lets time out one tick at a time.
choir_core|Choir Core|part_choir|8ffff0|ff9ae0|50|9|METRONOME PART. You keep thinking it said your name.
deadbeat_damper|Deadbeat Damper|part_damp|0e0f14|e0a64a|50|9|METRONOME PART. For stopping, when the time comes.
rivets|Rivet Clip|screw|c9a45a|8d9199|200|1|Standard caster ammunition.
shard_clip|Shard Clip|crystal|c05ad0|38c6c0|200|4|Iridine flechettes. They sing on the way out.
burst_clip|Burst Clip|screw|d06a3a|22222a|200|3|Rivets, but with an argument prepared.
poultice|Marrow Poultice|fruit|ffd0a0|e2725b|20|0|Two fruit, some fibre, good intentions.
"""
# id | name | colour | gas? | tier | description
FLUIDS = """
water|Water|3a8ab0|0|3|Falls out of the sky. Free.
crude|Crude Oil|17151a|0|5|Old sunlight, thick.
residue|Heavy Residue|4a2a16|0|5|What's left when the plastic has gone.
fuel|Fuel|e08a2a|0|5|Refined impatience.
brightfuel|Brightfuel|ff5a3a|0|7|Fuel, sulfur and poor judgement.
lubricant|Lubricant|c9b24a|0|6|Everything's friend.
sulfuric_acid|Sulfuric Acid|d8e04a|0|7|No.
alumina_solution|Alumina Solution|d8d8e0|0|7|Aluminium, dissolved and sulking.
thorium_liquor|Thorium Liquor|a0d060|0|8|Drinks badly.
nitrogen|Nitrogen|c8d8f0|1|8|Four fifths of a decent atmosphere.
coolant|Coolant|58d0f0|0|8|Cold in a tube.
nitric_acid|Nitric Acid|f0f0a0|0|8|Also no.
ferrofluid|Ferrofluid|101018|0|9|Grows spikes when it hears a magnet.
stillwater|Stillwater|1a1830|0|7|No ripples. Not ever.
murmur|Murmur Gas|b8a0f0|1|9|Vents from the Velvet Deep. Sounds like the next room.
cantilene|Cantilene|7ff0e0|0|9|Cantite, dissolved. The tanks need no agitator. It moves.
"""
