# tier|id|name|seconds|cost|unlocks (r:recipe b:building e:equipment i:inventory slots)|blurb
M = """
0|bench|Bench and Baton|0|iron_rod 10|b:bench b:workshop e:mallet|Tacit wants you armed before you're comfortable.
0|flame|First Flame|0|iron_rod 20,iron_plate 10|b:crucible b:pole1 r:copper_ingot r:wire r:cable|Let something else melt the iron.
0|hands|Small Hands|0|iron_plate 20,iron_rod 20,wire 20|b:fabricator r:screw r:reinforced_plate r:concrete i:4|A machine for making machines slightly less often by hand.
0|moving|Things That Move|0|iron_plate 40,cable 20,concrete 10|b:belt1 b:belt_pole b:crate|You carry the first one. After that, never again.
0|borer|The Bore|0|iron_plate 40,concrete 20,reinforced_plate 5|b:bore1 b:splitter b:merger|Bites the ground so you don't have to.
0|ember|Reed and Ember|0|iron_rod 80,iron_plate 60,cable 40,concrete 20|b:burner b:plumb r:biomass r:biomass_timber b:desk|Power, a mast to heaven, and somewhere to be curious.
1|floor|Level Ground|60|concrete 100,iron_plate 60,iron_rod 60|b:floor b:floor2 b:ramp2 b:wall b:doorway b:pillar i:4|Civilisation is mostly foundations.
1|field|Field Kit|90|wire 200,cable 60,iron_rod 100|b:lamp b:glowjar b:mast e:caster r:rivets b:sign|Light, sight, and something to point.
1|lift|Up and Over|90|iron_plate 150,cable 80,concrete 120|b:lift1 b:ramp4 b:stairs b:gate b:window r:cog|Factories get interesting in the third dimension.
2|duet|Duet|120|cable 200,iron_rod 200,concrete 200|b:duet r:rotor r:modular_frame r:keel_plate r:copper_sheet i:4|Two inputs. Twice the ways to be wrong.
2|cogs|Cogs and Bearings|120|reinforced_plate 50,rotor 25,cable 150|r:bearing r:biobrick b:switch b:railing b:catwalk b:jump|Friction is a choice.
2|belt2|Faster Hands|120|reinforced_plate 100,copper_sheet 50,rotor 25|b:belt2 b:roof b:floor4 b:ladder|A hundred and twenty a minute. Don't blink.
2|sink|Gratitude|180|reinforced_plate 100,rotor 50,wire 500|b:sink b:ward e:spring|The Compact would like you to know you are appreciated.
3|steam|Coal and Water|240|reinforced_plate 150,rotor 50,cable 300|b:steamer b:pump b:pipe1 b:pipe_pole b:junction b:tank|Real power. No more mowing.
3|steel|Steel|300|modular_frame 50,rotor 150,concrete 300,wire 1000|b:foundry r:steel_ingot r:steel_beam r:steel_pipe b:beam|Iron, improved by its enemies.
3|skim|Skimmer|240|reinforced_plate 50,rotor 40,copper_sheet 100|b:dock e:mask r:black_powder r:burst_clip b:tower|Eight kilometres is a long walk.
4|motor|Motors|360|steel_pipe 200,rotor 200,wire 1500,concrete 400|r:stator r:motor r:gearbox r:harness_loom r:lattice_truss r:spring|The day the factory starts turning itself.
4|stone|Stonecore|360|steel_beam 200,steel_pipe 100,concrete 500|r:encased_beam b:bore2 b:belt3 b:vault b:pole2 i:6|Heavier, faster, deeper.
4|conduct|The Conductor|300|motor 10,quartz_crystal 50,copper_sheet 200|b:conductor|You've been hearing it for a while, haven't you? The rhythm.
4|kestrel|Kestrel|480|motor 25,modular_frame 100,quartz_crystal 100,cable 500|e:kestrel|A survey drone. See the whole thing at once, from above, at last.
5|crude|Crude Songs|600|motor 50,encased_beam 100,steel_pipe 400,copper_sheet 400|b:derrick b:refinery r:plastic r:rubber r:fuel r:petroleum_coke r:residual_fuel|Drill. Nod. Distil. Regret.
5|logic|Logic|600|rubber 200,plastic 200,copper_sheet 400,cable 1000|r:circuit_board r:gasket b:smart_splitter b:decanter r:canister r:can_water r:can_crude r:can_fuel r:uncan_water r:uncan_crude r:uncan_fuel|Sand and copper, taught to decide.
5|updraft|Updraft|480|motor 50,plastic 200,rubber 200,steel_pipe 200|e:updraft b:tube b:slip|Down is now optional.
5|kiln|Kiln and Loom|720|modular_frame 200,encased_beam 100,plastic 300,rubber 300|b:kiln r:glass r:ceramic b:glassfloor b:loom r:carbon_cloth r:resin_plastic|Fire for hard things, thread for soft ones.
6|quartet|Quartet|900|motor 100,plastic 400,circuit_board 100,cable 1500|b:quartet r:computer r:heavy_frame r:governor_unit r:hydraulic_ram r:lubricant i:6|Four inputs. You'll want a bigger floor.
6|fuel|Controlled Tantrums|900|motor 100,encased_beam 150,rubber 400,computer 20|b:burnfuel b:lift3 b:flood b:pipe2|Two hundred and fifty megawatts of bad temper.
6|rail|Iron Road|1200|heavy_frame 25,steel_beam 1000,computer 50,steel_pipe 1000|b:rail b:station b:freight b:fluid_freight e:locomotive|A line across the world, with your name on the timetable.
6|osc|Good Time|900|quartz_crystal 500,computer 50,cable 2000,reinforced_plate 300|r:crystal_oscillator b:belt4 b:depot|Everything that matters keeps time.
7|bauxite|Light Metal|1200|computer 80,heavy_frame 50,motor 250,rubber 600|r:alumina_solution r:alu_scrap r:alu_ingot r:alu_casing r:alclad r:heat_sink|Kiln Barrens, then. Bring water.
7|acid|Acid and Charge|1200|alu_casing 200,rubber 600,encased_beam 300|b:confluence r:sulfuric_acid r:battery_cell b:battery r:brightfuel r:can_bright|Handle with tongs. Handle the tongs with other tongs.
7|titan|Black Sand|1500|alclad 200,heavy_frame 50,petroleum_coke 1000|r:titanium_sponge r:titanium_ingot r:titanium_plate b:cistern|Strong as steel, light as a grudge.
7|litho|Lithography|1800|computer 150,ceramic 500,glass 500,alu_casing 400|b:lithograph r:silicon_boule r:logic_wafer r:processor r:optic_fibre r:supercomputer r:transceiver|Print a mind. A small one.
7|port|Drones|1500|transceiver 20,heavy_frame 60,alu_casing 500,computer 100|b:droneport b:belt5|They're quite cheerful. Try not to name them all.
8|rare|Rare Earths|1800|processor 100,titanium_plate 500,sulfuric_acid 0,battery_cell 200|r:rare_earth_oxide r:magnet r:servo r:voice_coil r:cermet r:regulator_drive r:pendulum_bob|Pink dust and strong opinions.
8|cold|Cold Things|2100|supercomputer 20,servo 50,titanium_plate 500|b:siphon r:coolant r:nitric_acid r:aerogel r:cryotape r:photonic_die|Nitrogen, and what you can do with a proper chill.
8|pile|Slow Fire|2400|supercomputer 40,heavy_frame 200,cermet 400,concrete 3000|b:pile r:thorium_pellet r:thorium_rod r:waste_glass|Two and a half gigawatts. Bury it nicely.
8|deep|Third Bite|1800|servo 80,titanium_plate 800,supercomputer 30|b:bore3 b:vent|Deeper than the maps go.
8|attune|Attunement|2400|supercomputer 50,iridine_lens 100,hush_brick 1000,cantite 500|b:attune r:tuned_cantite r:songsteel_ingot r:songwire r:resonator r:isochron r:phase_coil r:cantor_projector|Cantite will hold any note you give it. It seems pleased to be asked.
9|cantilene|Cantilene|3000|resonator 50,supercomputer 80,titanium_plate 1000|r:cantilene r:memory_reed b:dynamo r:can_still r:uncan_still|Dissolve it and it still sings.
9|mass|Stillmass|3600|phase_coil 50,cryotape 1000,servo 200,supercomputer 100|b:collider r:stillmass r:ferrofluid r:gravitic_bearing|Matter at rest, and determined to stay there.
9|null|Null|3000|aerogel 500,hush_brick 2000,resonator 100|r:null_lattice r:standing_wave_cell r:living_weave|The opposite of a note is not nothing.
9|choir|Choir Engine|3600|resonator 200,phase_coil 100,standing_wave_cell 50,supercomputer 150|b:choir r:escapement r:choir_core r:deadbeat_damper|The last machine.
"""
# Plumb deliveries: phase|name|parts|unlocks tier
P = """
1|Anacrusis|keel_plate 50|3,4
2|Exposition|keel_plate 250,lattice_truss 250,harness_loom 100|5,6
3|Development|lattice_truss 1000,harness_loom 300,governor_unit 60|7,8
4|Recapitulation|pendulum_bob 60,regulator_drive 60,isochron 150,cantor_projector 60|9
5|Coda|escapement 20,choir_core 20,deadbeat_damper 20,memory_reed 80|-
"""
# research tree|id|name|prereq|seconds|cost|unlocks|blurb
S = """
Quartz|q1|First Listen|-|10|raw_quartz 10|r:quartz_crystal r:silica|It rings at 440. Exactly 440. Hm.
Quartz|q2|Better Glass|q1|30|quartz_crystal 20,copper_sheet 10|e:sounder2|Doubles the range of your Sounder.
Quartz|q3|Prismatics|q2|60|quartz_crystal 100,glass 50|i:6|More room, somehow.
Quartz|q4|Timekeeping|q2|120|quartz_crystal 200,silica 200|x:overtone|Conductors earn Overtones 25% faster.
Sulfur|s1|Bad Smell|-|10|sulfur 10|r:black_powder|It's going to be explosives, isn't it.
Sulfur|s2|Pointed Remarks|s1|60|black_powder 50,rivets 100|r:burst_clip e:caster2|The caster learns to repeat itself.
Sulfur|s3|Clearing the Air|s2|120|black_powder 200,steel_pipe 50|x:mine|Hand-mining is twice as fast.
Iridine|i1|Every Colour|-|20|iridine 10|r:iridine_bar|There's no pigment. It's all structure.
Iridine|i2|Shard Clip|i1|60|iridine_bar 20,black_powder 20|r:shard_clip|They sing on the way out.
Iridine|i3|Lensing|i1|180|iridine_bar 50,glass 50|r:iridine_lens|Focuses light, sound, and one other thing.
Iridine|i4|Elsewhere|i3|300|iridine_lens 20,computer 20|x:depot|Pocket Depots hold three times as much.
Hushstone|h1|Nothing At All|-|20|hushstone 10|r:hush_brick|I played it for an hour. It played back an hour of nothing.
Hushstone|h2|Soft Steps|h1|120|hush_brick 50,rubber 50|x:quiet|Creatures notice you from half as far.
Hushstone|h3|Deadened Walls|h1|180|hush_brick 200,quartz_crystal 100|x:ward|Ward Spires reach 50% further.
Mycel|m1|Root Felt|-|20|mycel 10|r:living_weave|It grew back in the sample tray.
Mycel|m2|Weave Mask|m1|60|living_weave 10,glass 5|e:mask|Breathes for you in the Fen and the Deep.
Mycel|m3|Second Skin|m2|240|living_weave 50,carapace 20|e:weave|Suit lining. You mend while you walk.
Fauna|f1|Carapace|-|15|carapace 3|e:plate|Bolted-on armour. It looks better than ours.
Fauna|f2|What They Hear|f1|60|carapace 10,glowsac 5|x:codex|They're not hunting you. They're hunting the noise.
Fauna|f3|Struck Bell|f2|180|carapace 30,steel_ingot 50|e:mallet2|A heavier mallet, tuned to unpleasantness.
Flora|l1|Marrowfruit|-|10|marrowfruit 5|r:poultice|Mends you. Don't ask what it thinks it's doing.
Flora|l2|Glow Sacs|l1|30|glowsac 10|b:glowjar x:light|Your lamp reaches further.
Flora|l3|Reedcraft|l1|60|reedpulp 200,timber 50|r:biobrick x:harvest|You gather twice as much.
Cantite|c1|A Held Note|-|60|cantite 5|x:codex2|It holds. It holds. It's still holding.
Cantite|c2|Sympathetic Motion|c1|300|cantite 50,copper_sheet 200|x:groove|Groove builds 50% faster everywhere.
Cantite|c3|Overdrive|c2|600|cantite 200,computer 50|x:tempo|Unlocks tempos above 180.
Cantite|c4|Chorus|c3|900|tuned_cantite 100,supercomputer 20|x:chorus|Cadence bonus rises from 25% to 40%.
"""
# equipment id|name|cost|slot|description
EQ = """
mallet|Tuning Mallet|iron_rod 6,iron_plate 2|weapon|Strike anything. It tells you what it is.
mallet2|Struck Bell|carapace 10,steel_ingot 20,cog 5|weapon|One note, delivered firmly.
caster|Rivet Caster|iron_plate 15,cable 10,reinforced_plate 4|weapon|A construction tool with a range of two hundred metres.
caster2|Caster, Repeating|rotor 6,steel_pipe 10,cable 20|weapon|The same tool, less patient.
mask|Weave Mask|copper_sheet 10,reinforced_plate 6,reedpulp 50|head|Filters spores and Fen air.
spring|Spring Gait|rotor 4,reinforced_plate 6,cable 20|legs|Run faster, jump higher, land softer.
updraft|Updraft Pack|motor 6,plastic 40,rubber 40,steel_pipe 20|back|Burns Canned Fuel. Points down.
plate|Carapace Plate|carapace 8,cable 10|body|Halves most unpleasantness.
weave|Second Skin|living_weave 20,carapace 10|body|Armour that mends itself, and you.
kestrel|Kestrel|motor 10,modular_frame 10,quartz_crystal 40,cable 50|tool|Your eye in the air. Press V to fly the overhead view.
sounder2|Long Sounder|quartz_crystal 10,copper_sheet 10|tool|Hears ore from 600 metres.
"""
EQ_FREE = ['sounder2']
