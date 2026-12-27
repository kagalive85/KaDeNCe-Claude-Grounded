class_name UIWord extends RefCounted
## The wordmark. K, D, N and C carry the signal; the vowels only hold them apart.
static func width(z: int) -> float:
	var f := UI.font("head"); var w := 0.0
	for ch in "KaDeNCe": w += f.get_string_size(ch, 0, -1, z).x + z * 0.035
	return w
static func word(ci: CanvasItem, c: Vector2, z: int, a: float) -> void:
	var f := UI.font("head"); var x := c.x - width(z) * 0.5; var b := exp(-fposmod(Time.get_ticks_msec() * 0.0016, 1.0) * 2.2)
	for ch in "KaDeNCe":
		var loud := ch in "KDNC"; ci.draw_string(f, Vector2(x, c.y + z * 0.35), ch, 0, -1, z, Color(UI.BONE, a) if loud else Color(UI.BONE, a * 0.42)); if loud: ci.draw_string(f, Vector2(x, c.y + z * 0.35), ch, 0, -1, z, Color(UI.AMBER, a * 0.25 * b))
		x += f.get_string_size(ch, 0, -1, z).x + z * 0.035
