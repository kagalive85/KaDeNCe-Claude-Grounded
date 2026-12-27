class_name TrainRide extends Node3D
## Rides along on a locomotive's roof seat.
var title := "Train"
var train := 0
func _process(_d: float) -> void:
	var c: Array = G.fac.trains.get(train, [])
	if c.is_empty(): leave(); return
	global_transform = c[0].global_transform
func seat() -> Vector3: return global_transform * Vector3(0, 6.9, 5.4)
func leave() -> void: G.player.ride = null; G.player._cs.disabled = false; G.player.global_position = global_transform * Vector3(4.0, 1.5, 0); G.player.velocity = Vector3.ZERO; G.player.reset_physics_interpolation(); queue_free()
