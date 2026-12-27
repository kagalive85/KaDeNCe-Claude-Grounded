# id : machine : seconds : in : out : tier-note ;  'alt' prefix marks Etching alternates
R = """
iron_ingot:crucible:2:iron_ore 1:iron_ingot 1
copper_ingot:crucible:2:copper_ore 1:copper_ingot 1
iridine_bar:crucible:4:iridine 2:iridine_bar 1
iron_plate:fabricator:6:iron_ingot 3:iron_plate 2
iron_rod:fabricator:4:iron_ingot 1:iron_rod 1
screw:fabricator:6:iron_rod 1:screw 4
wire:fabricator:4:copper_ingot 1:wire 2
cable:fabricator:2:wire 2:cable 1
copper_sheet:fabricator:6:copper_ingot 2:copper_sheet 1
concrete:fabricator:4:limestone 3:concrete 1
cog:fabricator:4:iron_ingot 2:cog 1
biomass:fabricator:4:reedpulp 5:biomass 5
biomass_timber:fabricator:4:timber 2:biomass 8
biobrick:fabricator:4:biomass 8:biobrick 4
quartz_crystal:fabricator:8:raw_quartz 5:quartz_crystal 3
silica:fabricator:8:raw_quartz 3:silica 5
steel_beam:fabricator:4:steel_ingot 4:steel_beam 1
steel_pipe:fabricator:6:steel_ingot 3:steel_pipe 2
spring:fabricator:5:steel_ingot 2:spring 3
canister:fabricator:4:plastic 2:canister 4
alu_casing:fabricator:2:alu_ingot 3:alu_casing 2
titanium_plate:fabricator:4:titanium_ingot 3:titanium_plate 2
hush_brick:fabricator:5:hushstone 3:hush_brick 1
songwire:fabricator:4:songsteel_ingot 1:songwire 3
iridine_lens:fabricator:10:iridine_bar 3:iridine_lens 1
rivets:fabricator:4:iron_rod 2:rivets 10
steel_ingot:foundry:4:iron_ore 3,coal 3:steel_ingot 3
alu_ingot:foundry:4:alu_scrap 6,silica 5:alu_ingot 4
titanium_ingot:foundry:6:titanium_sponge 4,alu_ingot 1:titanium_ingot 4
songsteel_ingot:foundry:8:steel_ingot 6,cantite 2:songsteel_ingot 6
reinforced_plate:duet:12:iron_plate 6,screw 12:reinforced_plate 1
bearing:duet:10:iron_plate 2,iron_rod 4:bearing 2
rotor:duet:15:iron_rod 5,screw 25:rotor 1
modular_frame:duet:40:reinforced_plate 3,iron_rod 12:modular_frame 2
keel_plate:duet:30:reinforced_plate 1,rotor 1:keel_plate 1
gearbox:duet:12:cog 4,bearing 2:gearbox 1
encased_beam:duet:10:steel_beam 3,concrete 6:encased_beam 1
stator:duet:12:steel_pipe 3,wire 8:stator 1
motor:duet:12:rotor 2,stator 2:motor 1
lattice_truss:duet:24:modular_frame 1,steel_beam 12:lattice_truss 2
harness_loom:duet:24:stator 1,cable 20:harness_loom 1
black_powder:duet:4:coal 1,sulfur 1:black_powder 2
burst_clip:duet:6:rivets 10,black_powder 4:burst_clip 10
shard_clip:duet:6:iridine_bar 1,black_powder 2:shard_clip 12
gasket:duet:8:rubber 2,copper_sheet 1:gasket 4
circuit_board:duet:8:copper_sheet 2,plastic 4:circuit_board 1
alclad:duet:6:alu_ingot 3,copper_ingot 1:alclad 2
heat_sink:duet:8:alclad 5,copper_sheet 3:heat_sink 1
servo:quartet:12:motor 1,gearbox 1,magnet 2:servo 1
voice_coil:duet:10:magnet 1,wire 12:voice_coil 1
glass:kiln:6:raw_quartz 3,limestone 1:glass 3
ceramic:kiln:8:silica 3,limestone 3:ceramic 2
titanium_sponge:kiln:8:ilmenite 4,petroleum_coke 2:titanium_sponge 3
silicon_boule:kiln:12:silica 6,quartz_crystal 1:silicon_boule 1
magnet:kiln:8:rare_earth_oxide 2,iron_ingot 2:magnet 2
cermet:kiln:10:ceramic 2,titanium_plate 1:cermet 2
waste_glass:kiln:12:spent_thorium 1,glass 6:waste_glass 3
plastic:refinery:6:crude 3:plastic 2,residue 1
rubber:refinery:6:crude 3:rubber 2,residue 2
fuel:refinery:6:crude 6:fuel 4,resin 3
petroleum_coke:refinery:6:residue 4:petroleum_coke 12
residual_fuel:refinery:6:residue 6:fuel 4
lubricant:refinery:6:residue 3:lubricant 2
resin_plastic:refinery:6:resin 6,water 2:plastic 2
alumina_solution:refinery:6:bauxite 12,water 18:alumina_solution 12,silica 5
alu_scrap:refinery:2:alumina_solution 8,coal 4:alu_scrap 12,water 4
sulfuric_acid:refinery:6:sulfur 5,water 5:sulfuric_acid 5
rare_earth_oxide:refinery:6:monazite 4,sulfuric_acid 3:rare_earth_oxide 3,thorium_liquor 1
cantilene:refinery:6:cantite 3,stillwater 4:cantilene 3
can_water:decanter:2:water 2,canister 2:can_water 2
can_crude:decanter:4:crude 2,canister 2:can_crude 2
can_fuel:decanter:3:fuel 2,canister 2:can_fuel 2
can_bright:decanter:6:brightfuel 2,canister 2:can_bright 2
can_still:decanter:4:stillwater 2,canister 2:can_still 2
uncan_water:decanter:1:can_water 2:water 2,canister 2
uncan_crude:decanter:2:can_crude 2:crude 2,canister 2
uncan_fuel:decanter:2:can_fuel 2:fuel 2,canister 2
uncan_still:decanter:2:can_still 2:stillwater 2,canister 2
carbon_cloth:loom:8:petroleum_coke 6,resin 4:carbon_cloth 2
living_weave:loom:8:mycel 5,rubber 2:living_weave 2
optic_fibre:loom:8:glass 4,plastic 2:optic_fibre 4
cryotape:loom:10:iridine_bar 1,copper_sheet 4:cryotape 3
heavy_frame:quartet:30:modular_frame 5,steel_pipe 20,encased_beam 5,screw 100:heavy_frame 1
computer:quartet:24:circuit_board 4,cable 8,plastic 12:computer 1
crystal_oscillator:quartet:60:quartz_crystal 18,cable 14,reinforced_plate 3:crystal_oscillator 1
hydraulic_ram:quartet:20:steel_pipe 6,gasket 4,spring 4,bearing 2:hydraulic_ram 1
governor_unit:quartet:60:harness_loom 2,circuit_board 5,heavy_frame 1,computer 1:governor_unit 1
transceiver:quartet:48:alu_casing 8,crystal_oscillator 1,computer 1:transceiver 2
supercomputer:quartet:32:processor 4,heat_sink 2,optic_fibre 8,computer 2:supercomputer 1
thorium_rod:quartet:60:thorium_pellet 20,titanium_plate 4,ceramic 8:thorium_rod 1
pendulum_bob:quartet:60:heavy_frame 2,titanium_plate 12,cermet 8,bearing 10:pendulum_bob 1
regulator_drive:quartet:60:servo 3,hydraulic_ram 3,supercomputer 1,gearbox 6:regulator_drive 1
cantor_projector:quartet:60:transceiver 3,phase_coil 2,heat_sink 4,voice_coil 6:cantor_projector 1
isochron:quartet:40:crystal_oscillator 1,tuned_cantite 2,cog 12,magnet 4:isochron 1
logic_wafer:lithograph:12:silicon_boule 1,copper_sheet 2,sulfuric_acid 2:logic_wafer 4
processor:lithograph:15:logic_wafer 2,circuit_board 1,ceramic 2:processor 1
photonic_die:lithograph:20:logic_wafer 2,optic_fibre 4,iridine_lens 1,coolant 3:photonic_die 1
memory_reed:lithograph:24:logic_wafer 2,tuned_cantite 2,glass 4,cantilene 3:memory_reed 1
battery_cell:confluence:3:alu_casing 1,sulfuric_acid 2,alumina_solution 2:battery_cell 1,water 1
brightfuel:confluence:6:sulfur 3,petroleum_coke 3,fuel 6:brightfuel 5
coolant:confluence:6:silica 1,nitrogen 5,water 3:coolant 4
nitric_acid:confluence:6:iron_plate 1,nitrogen 12,water 3:nitric_acid 3
aerogel:confluence:8:silica 6,nitrogen 8,alumina_solution 2:aerogel 2
thorium_pellet:confluence:10:petroleum_coke 2,thorium_liquor 4,nitric_acid 2:thorium_pellet 4
ferrofluid:confluence:6:magnet 1,lubricant 3,nitric_acid 1:ferrofluid 3
tuned_cantite:attune:12:cantite 6,quartz_crystal 2,water 3:tuned_cantite 2
resonator:attune:10:tuned_cantite 1,songwire 8:resonator 1
phase_coil:attune:15:cryotape 4,tuned_cantite 1,coolant 3:phase_coil 1
standing_wave_cell:attune:20:resonator 2,battery_cell 2,cantilene 3:standing_wave_cell 1
null_lattice:attune:16:aerogel 3,hush_brick 4,murmur 4:null_lattice 1
stillmass:collider:30:iridine_bar 10,hush_brick 5,stillwater 10:stillmass 1
gravitic_bearing:collider:30:bearing 10,stillmass 1,ferrofluid 5:gravitic_bearing 1
escapement:choir:60:gravitic_bearing 1,regulator_drive 1,standing_wave_cell 2,songsteel_ingot 10:escapement 1
choir_core:choir:60:resonator 4,photonic_die 2,null_lattice 1,living_weave 4,cantilene 6:choir_core 1
deadbeat_damper:choir:60:null_lattice 2,gravitic_bearing 1,hydraulic_ram 2,carbon_cloth 12:deadbeat_damper 1
"""
ALT = """
wet_iron|Washed Iron|refinery:6:iron_ore 4,water 2:iron_ingot 7
wet_copper|Washed Copper|refinery:6:copper_ore 4,water 2:copper_ingot 9
cast_screw|Cast Screws|fabricator:12:iron_ingot 3:screw 14
steel_screw|Steel Screws|fabricator:6:steel_beam 1:screw 26
stitched_plate|Stitched Plate|duet:16:iron_plate 8,wire 16:reinforced_plate 2
bolted_frame|Bolted Frame|duet:20:reinforced_plate 3,screw 40:modular_frame 2
steel_rod|Steel Rods|fabricator:4:steel_ingot 1:iron_rod 4
steel_rotor|Steel Rotor|duet:12:steel_pipe 2,wire 6:rotor 1
iron_wire|Iron Wire|fabricator:12:iron_ingot 5:wire 9
insulated_cable|Insulated Cable|duet:12:wire 9,rubber 6:cable 20
solid_steel|Ingot Steel|foundry:3:iron_ingot 2,coal 2:steel_ingot 3
coke_steel|Coke Steel|foundry:12:iron_ore 15,petroleum_coke 15:steel_ingot 20
damp_concrete|Damp Concrete|refinery:3:limestone 6,water 5:concrete 4
fine_concrete|Fine Concrete|duet:12:silica 3,limestone 12:concrete 10
silica_board|Silica Board|duet:12:copper_sheet 11,silica 11:circuit_board 5
fibre_board|Fibre Board|duet:12:optic_fibre 4,plastic 4:circuit_board 3
crystal_computer|Crystal Computer|duet:18:circuit_board 3,crystal_oscillator 1:computer 2
quick_motor|Songbird Motor|quartet:24:rotor 3,stator 3,crystal_oscillator 1:motor 5
stonecore_pipe|Stonecore Pipe|duet:15:steel_pipe 6,concrete 5:encased_beam 1
light_frame|Featherframe|quartet:24:modular_frame 4,encased_beam 3,alu_casing 10,steel_pipe 8:heavy_frame 1
weave_gasket|Weave Gasket|duet:8:living_weave 1,copper_sheet 1:gasket 6
pure_quartz|Leached Quartz|refinery:8:raw_quartz 9,water 5:quartz_crystal 7
pure_alu|Bright Scrap|refinery:2:alumina_solution 6,petroleum_coke 2:alu_scrap 10,water 3
silica_alu|Slag-free Aluminium|crucible:2:alu_scrap 2:alu_ingot 1
polymer_push|Polymer Push|refinery:6:crude 6:resin 13,residue 2
recycled_rubber|Recycled Rubber|refinery:12:plastic 6,fuel 6:rubber 12
recycled_plastic|Recycled Plastic|refinery:12:rubber 6,fuel 6:plastic 12
diluted_fuel|Diluted Fuel|refinery:6:residue 5,water 10:fuel 10
carbon_ram|Carbon Ram|quartet:20:carbon_cloth 4,gasket 4,spring 4,steel_pipe 3:hydraulic_ram 2
felt_logic|Feltwork Logic|lithograph:15:silicon_boule 1,living_weave 2,sulfuric_acid 2:logic_wafer 7
grown_cantite|Coaxed Cantite|attune:12:cantite 4,silica 6,stillwater 3:tuned_cantite 2
cold_magnet|Cold-Pressed Magnet|duet:8:rare_earth_oxide 3,iron_plate 3:magnet 4
glass_cell|Glass Cell|confluence:6:glass 4,sulfuric_acid 4,alumina_solution 3:battery_cell 3
thrifty_thorium|Thrifty Rod|quartet:60:thorium_pellet 12,cermet 4,crystal_oscillator 1:thorium_rod 1
iridine_tape|Rainbow Cryotape|loom:10:iridine 4,copper_ingot 6:cryotape 4
"""
