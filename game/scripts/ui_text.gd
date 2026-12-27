class_name UIText extends RefCounted
## Words for machine states and numbers.
static func state(i: Dictionary) -> Array:
	if i.get("off", false): return ["Switched off", UI.DIM]
	match int(i.get("st", 0)):
		1: return ["In cadence, +%d%%" % int((i.get("speed", 1.0) / maxf(i.get("tempo", 120.0) / 120.0, 0.01) - 1.0) * 100.0) if i.get("groove", 0.0) * i.get("cons", 0.0) > 0.12 else "Working", UI.TEAL if i.get("groove", 0.0) * i.get("cons", 0.0) > 0.12 else UI.BONE]
		2: return ["Starved, waiting for ingredients", UI.AMBER]
		3: return ["Blocked, output is full", UI.AMBER]
		4: return ["No power", UI.RED]
		5: return ["No recipe chosen", UI.MUTE]
	return ["Idle", UI.MUTE]
static func ratio(a: float, b: float) -> Array:
	## Name of the interval between two tempos, and whether it holds.
	var r := maxf(a, b) / maxf(minf(a, b), 1.0)
	for q in [[1.0, "unison"], [2.0, "octave"], [1.5, "fifth, 3:2"], [1.3333, "fourth, 4:3"], [3.0, "3:1"], [4.0, "two octaves"]]: if absf(r - q[0]) / q[0] < 0.035: return [q[1], true]
	return ["clashing", false]
static func cats() -> Array: return [["special", "Home"], ["extraction", "Extraction"], ["production", "Making"], ["power", "Power"], ["logistics", "Moving"], ["transport", "Travel"], ["structure", "Structure"], ["decor", "Light and signs"]]
