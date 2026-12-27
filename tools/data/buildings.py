# id|name|category|kind|w,d,h|power MW (neg = generates)|speed/param|belts in,out|pipes in,out|cost|description
B = """
hub|Landing Core|special|hub|14,14,11|-30|0|0,0|0,0|iron_plate 0|The pod you fell in, unfolded. Milestones ship from here.
bench|Craft Bench|special|bench|3,2,2|0|0|0,0|0,0|iron_rod 3|Hands, patience, a vice.
workshop|Equipment Workshop|special|workshop|6,4,4|0|0|0,0|0,0|iron_plate 6,iron_rod 4|Boots, blades, lungs.
desk|Sounding Desk|special|desk|6,4,4|0|0|0,0|0,0|iron_rod 10,wire 20,cable 5|Play a sample to it. It plays back what the sample could be.
plumb|The Plumb|special|plumb|34,34,90|0|0|0,0|0,0|concrete 50,iron_plate 60,iron_rod 60,wire 120|A tether to orbit. Metronome parts go up. Nothing has ever come down.
sink|Gratitude Sink|special|sink|12,12,18|30|0|1,0|0,0|reinforced_plate 15,cable 30,concrete 45|Accepts surplus. Issues Gratitudes. The Almoner Compact thanks you.
mast|Listening Mast|special|mast|10,10,56|20|400|0,0|0,0|reinforced_plate 10,cable 30,copper_sheet 20,concrete 10|Hears ore through half a kilometre of rock and draws you a map.
conductor|Conductor|special|conductor|8,8,22|25|90|0,0|0,0|motor 4,quartz_crystal 20,copper_sheet 30,steel_beam 12|Spreads groove to every machine in earshot and turns harmony into Overtones.
crucible|Crucible|production|machine|6,9,8|4|1|1,1|0,0|iron_rod 5,wire 8|Ore in, ingot out. The oldest trick there is.
fabricator|Fabricator|production|machine|8,10,7|4|1|1,1|0,0|reinforced_plate 2,cable 8|One thing becomes another thing.
duet|Duet Assembler|production|machine|10,15,9|15|1|2,1|0,0|reinforced_plate 8,rotor 4,cable 10|Two parts, one product. The first machine that has to listen.
foundry|Alloy Foundry|production|machine|10,9,10|16|1|2,1|0,0|modular_frame 10,rotor 10,concrete 20|Melts two things and won't let them part.
kiln|Sinter Kiln|production|machine|10,14,11|20|1|2,1|0,0|modular_frame 8,steel_beam 20,concrete 60|Bakes powder until it forgets being powder.
refinery|Refinery|production|machine|10,20,24|30|1|1,1|2,1|motor 10,encased_beam 10,steel_pipe 30,copper_sheet 20|Takes fluids seriously.
decanter|Decanter|production|machine|8,8,10|10|1|2,1|1,1|steel_beam 20,rubber 10,plastic 10|Puts liquids in cans. Takes liquids out of cans.
loom|Loom|production|machine|12,12,10|25|1|2,1|0,0|modular_frame 10,motor 8,rubber 40|Weaves things that shouldn't have a weave.
quartet|Quartet Manufacturer|production|machine|18,20,12|55|1|4,1|0,0|motor 8,modular_frame 10,cable 50,plastic 50|Four voices. Rarely in agreement.
lithograph|Lithograph|production|machine|14,16,9|60|1|3,1|1,0|computer 6,motor 10,ceramic 60,glass 40|Prints thought onto sand.
confluence|Confluence|production|machine|18,16,14|75|1|2,1|2,1|motor 16,heavy_frame 8,computer 6,rubber 50|Blends what ought not to be blended.
attune|Attunement Chamber|production|machine|16,16,17|120|1|2,1|1,0|heavy_frame 10,iridine_lens 8,supercomputer 2,hush_brick 80|A silent room where crystals are taught one note.
collider|Spindle Collider|production|machine|30,24,22|400|1|2,1|1,0|supercomputer 10,titanium_plate 200,servo 20,cryotape 100|Spins matter until it loses the argument.
choir|Choir Engine|production|machine|24,24,28|600|1|4,1|1,0|supercomputer 12,resonator 20,phase_coil 10,titanium_plate 200|Assembles by agreement. Bring four parts and stand back.
bore1|Bore Mk.1|extraction|miner|6,12,14|5|60|0,1|0,0|iron_plate 10,concrete 10,cog 0,wire 20|Bites the ground in 4/4.
bore2|Bore Mk.2|extraction|miner|6,12,16|12|120|0,1|0,0|encased_beam 10,steel_pipe 20,modular_frame 10|Bites harder.
bore3|Bore Mk.3|extraction|miner|6,12,18|30|240|0,1|0,0|titanium_plate 40,servo 4,supercomputer 2,cermet 30|The ground has stopped arguing.
pump|Water Intake|extraction|pump|10,10,10|20|120|0,0|0,1|copper_sheet 20,reinforced_plate 10,rotor 10|Drinks the sea, politely.
derrick|Oil Derrick|extraction|well|10,14,15|40|120|0,0|0,1|motor 15,encased_beam 20,cable 60|Nods all day. Agrees with everything.
siphon|Gas Siphon|extraction|well|8,8,13|60|120|0,0|0,1|motor 12,rubber 40,titanium_plate 20|Bottles the planet's breath.
burner|Reed Burner|power|gen|8,8,8|-30|0|1,0|0,0|iron_plate 15,iron_rod 15,wire 25|Burns meadow. Makes light. Keep it fed.
steamer|Coal Steamer|power|gen|10,22,24|-75|0|1,0|1,0|reinforced_plate 20,rotor 10,cable 30|Water, fire, patience.
burnfuel|Fuel Dynamo|power|gen|16,16,22|-250|0|0,0|1,0|motor 12,encased_beam 15,copper_sheet 50,rubber 40|A controlled tantrum.
vent|Vent Turbine|power|geo|16,16,20|-200|0|0,0|0,0|motor 8,modular_frame 16,copper_sheet 80,rubber 60|Sits on a geyser and makes the most of it.
pile|Thorium Pile|power|gen|28,30,30|-2500|0|1,1|1,0|concrete 250,heavy_frame 25,supercomputer 5,cermet 100|Slow fire, long memory.
dynamo|Choral Dynamo|power|gen|18,18,26|-1500|0|0,0|1,0|resonator 20,phase_coil 8,songsteel_ingot 100,cryotape 60|Burns nothing. The Cantilene comes out the other side unchanged, and tired.
battery|Accumulator|power|battery|6,6,10|0|100|0,0|0,0|battery_cell 20,alu_casing 40,wire 100|Holds a hundred megawatt-hours and a grudge.
pole1|Power Pole Mk.1|power|pole|1,1,7|0|4|0,0|0,0|wire 3,iron_rod 1,concrete 1|Four connections.
pole2|Power Pole Mk.2|power|pole|1,1,9|0|8|0,0|0,0|copper_sheet 4,steel_pipe 2,quartz_crystal 2|Eight connections.
tower|Power Tower|power|pole|6,6,32|0|6|0,0|0,0|steel_beam 12,cable 10,concrete 10|Long spans, longer shadows. 300 m reach.
switch|Power Switch|power|switch|2,2,3|0|2|0,0|0,0|cable 4,steel_beam 2,circuit_board 0|On. Off. Very satisfying.
belt1|Conveyor Mk.1|logistics|belt|0,0,0|0|60|0,0|0,0|iron_plate 1|60 items a minute.
belt2|Conveyor Mk.2|logistics|belt|0,0,0|0|120|0,0|0,0|reinforced_plate 1|120 items a minute.
belt3|Conveyor Mk.3|logistics|belt|0,0,0|0|270|0,0|0,0|steel_beam 1|270 items a minute.
belt4|Conveyor Mk.4|logistics|belt|0,0,0|0|480|0,0|0,0|encased_beam 1|480 items a minute.
belt5|Conveyor Mk.5|logistics|belt|0,0,0|0|780|0,0|0,0|alclad 1|780 items a minute. Mind your sleeves.
lift1|Conveyor Lift|logistics|lift|2,2,0|0|120|0,0|0,0|iron_plate 6,cog 2|Up, or down. 120 items a minute.
lift3|Fast Lift|logistics|lift|2,2,0|0|480|0,0|0,0|encased_beam 2,cog 6|Up, or down, with conviction.
belt_pole|Conveyor Pole|logistics|relay|1,1,2|0|0|0,0|0,0|iron_rod 1,concrete 1|Holds a belt up and says nothing.
splitter|Splitter|logistics|splitter|4,4,2|0|0|1,3|0,0|iron_plate 2,cable 2|One in, three out, fair shares.
smart_splitter|Discerning Splitter|logistics|smart|4,4,2|0|0|1,3|0,0|reinforced_plate 2,rotor 2,circuit_board 1|Each side can ask for something in particular.
merger|Merger|logistics|merger|4,4,2|0|0|3,1|0,0|iron_plate 2,iron_rod 2|Three in, one out, no arguments.
crate|Storage Crate|logistics|container|5,8,5|0|24|1,1|0,0|iron_plate 10,iron_rod 10|24 stacks of anything.
vault|Storage Vault|logistics|container|10,10,10|0|64|2,2|0,0|steel_beam 20,steel_pipe 20,concrete 20|64 stacks. Two belts each way.
depot|Pocket Depot|logistics|depot|6,6,5|10|200|1,0|0,0|iridine_lens 2,computer 2,steel_beam 10|Feed it items and spend them from anywhere. Nobody has explained where they go.
pipe1|Pipe Mk.1|logistics|pipe|0,0,0|0|300|0,0|0,0|copper_sheet 1|300 m3 a minute.
pipe2|Pipe Mk.2|logistics|pipe|0,0,0|0|600|0,0|0,0|copper_sheet 2,plastic 1,rubber 1|600 m3 a minute.
pipe_pole|Pipe Support|logistics|pjunction|1,1,2|0|0|0,0|0,0|iron_rod 1,concrete 1|A pipe's best friend.
junction|Pipe Junction|logistics|pjunction|2,2,2|0|0|0,0|0,0|copper_sheet 4|Four ways to go.
tank|Fluid Tank|logistics|tank|6,6,8|0|400|0,0|1,1|copper_sheet 10,modular_frame 4|400 m3.
cistern|Cistern|logistics|tank|14,14,14|0|2400|0,0|2,2|alclad 40,plastic 30,encased_beam 10|2400 m3 and a pleasant echo.
droneport|Drone Port|logistics|drone|16,16,10|80|0|1,1|0,0|heavy_frame 10,alu_casing 60,transceiver 4,servo 0|Pairs with another port. The drone does the rest, and seems to enjoy it.
rail|Railway|transport|rail|0,0,0|0|0|0,0|0,0|steel_pipe 1,steel_beam 1,concrete 1|Standard gauge, for a planet with no standards.
station|Train Station|transport|station|16,20,14|50|0|0,0|0,0|heavy_frame 4,computer 6,concrete 50,cable 50|Give it a name. Give the train a list of names.
freight|Freight Platform|transport|platform|16,20,10|50|48|2,2|0,0|heavy_frame 4,computer 2,motor 5,concrete 50|Loads or unloads one wagon.
fluid_freight|Fluid Platform|transport|fplatform|16,20,10|50|2400|0,0|2,2|heavy_frame 4,computer 2,copper_sheet 50,rubber 40|The same, but wet.
jump|Spring Pad|transport|jump|6,6,2|2|0|0,0|0,0|rotor 5,iron_plate 15,cable 10|Ill-advised. Delightful.
tube|Slipstream Intake|transport|tube|4,6,5|10|0|0,0|0,0|encased_beam 4,rotor 6,copper_sheet 10|You go in. You go fast.
slip|Slipstream Tube|transport|slip|0,0,0|0|0|0,0|0,0|copper_sheet 1,glass 0|A transparent lack of dignity.
dock|Skimmer Dock|transport|dock|8,10,3|5|0|0,0|0,0|modular_frame 5,rotor 10,copper_sheet 20|Prints one skimmer, and prints it again when you lose it.
floor|Foundation 1 m|structure|floor|8,8,1|0|0|0,0|0,0|concrete 3|Flat ground, the most valuable thing on Sarabande.
floor2|Foundation 2 m|structure|floor|8,8,2|0|0|0,0|0,0|concrete 4|Thicker flat ground.
floor4|Foundation 4 m|structure|floor|8,8,4|0|0|0,0|0,0|concrete 6|Flat ground with gravitas.
glassfloor|Glass Foundation|structure|floor|8,8,1|0|0|0,0|0,0|glass 4,steel_beam 1|Look down. Go on.
ramp2|Ramp 2 m|structure|ramp|8,8,2|0|0|0,0|0,0|concrete 4|A gentle opinion about height.
ramp4|Ramp 4 m|structure|ramp|8,8,4|0|0|0,0|0,0|concrete 5|A firmer one.
stairs|Stairs 4 m|structure|stairs|8,8,4|0|0|0,0|0,0|concrete 5,iron_rod 2|For legs.
wall|Wall|structure|wall|8,1,4|0|0|0,0|0,0|concrete 2,iron_plate 1|Keeps the wind's opinions outside.
window|Window Wall|structure|wall|8,1,4|0|0|0,0|0,0|glass 2,iron_rod 2|Keeps the view inside.
gate|Belt Gate Wall|structure|wall|8,1,4|0|0|0,0|0,0|concrete 2,iron_plate 1|A wall with a hole for a belt.
doorway|Doorway|structure|wall|8,1,4|0|0|0,0|0,0|concrete 2,iron_plate 1|A wall with a hole for you.
roof|Roof Panel|structure|roof|8,8,1|0|0|0,0|0,0|iron_plate 3,iron_rod 2|Rain is louder underneath. That's a feature.
pillar|Pillar|structure|pillar|4,4,4|0|0|0,0|0,0|concrete 2|Holds up whatever you're about to regret.
beam|Girder|structure|beam|1,8,1|0|0|0,0|0,0|steel_beam 1|Looks structural. Isn't. Nobody checks.
catwalk|Catwalk|structure|catwalk|4,8,2|0|0|0,0|0,0|iron_rod 3,iron_plate 2|See the factory from where the factory sees you.
railing|Railing|structure|railing|8,1,1|0|0|0,0|0,0|iron_rod 2|Advisory.
ladder|Ladder|structure|ladder|1,1,4|0|0|0,0|0,0|iron_rod 2|Up.
lamp|Lamp Post|decor|light|1,1,5|1|18|0,0|0,0|iron_rod 2,wire 4,quartz_crystal 0|Warm light, small comfort.
flood|Floodlight|decor|light|2,2,9|3|45|0,0|0,0|steel_pipe 4,glass 0,cable 6|Night is a suggestion.
glowjar|Glow Jar|decor|light|1,1,1|0|9|0,0|0,0|glowsac 1,iron_rod 1|No wires. Slightly alive.
sign|Sign|decor|sign|4,1,3|0|0|0,0|0,0|iron_plate 2,quartz_crystal 0|Say what it does, for future you.
ward|Ward Spire|special|ward|4,4,14|15|70|0,0|0,0|hush_brick 0,quartz_crystal 15,rotor 5,copper_sheet 15|Sings a note the wildlife finds embarrassing. Keeps 70 m clear.
"""
# kinds of terrain-node resources and what extracts them
NODES = dict(iron_ore='miner', copper_ore='miner', limestone='miner', coal='miner', raw_quartz='miner', sulfur='miner', bauxite='miner',
 ilmenite='miner', monazite='miner', cantite='miner', iridine='miner', hushstone='miner', mycel='miner', crude='derrick', nitrogen='siphon',
 murmur='siphon', stillwater='pump', geyser='vent')
FUEL = dict(reedpulp=30, timber=120, mycel=40, biomass=240, biobrick=700, coal=300, petroleum_coke=180, thorium_rod=600000)
FLUID_FUEL = dict(fuel=750, brightfuel=2000, cantilene=9000)
