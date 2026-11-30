@tool
extends Node2D

var _arch := PackedVector2Array([
	Vector2(-27, 0), Vector2(-27, -43), Vector2(-20, -55), Vector2(0, -67),
	Vector2(20, -55), Vector2(27, -43), Vector2(27, 0),
])
var _opening := PackedVector2Array([
	Vector2(-19, 0), Vector2(-19, -40), Vector2(-14, -50), Vector2(0, -60),
	Vector2(14, -50), Vector2(19, -40), Vector2(19, 0),
])

var _seal_progress: float = 0.0


func set_seal_progress(progress: float) -> void:
	if _seal_progress == progress:
		return
	_seal_progress = progress
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(_arch, Color("463443"))
	draw_polyline(_arch, Color("82614a"), 2.0)
	draw_colored_polygon(_opening, Color("100d1c"))
	draw_rect(Rect2(-16, -40, 32, 40), Color("191526"))
	for side in [-1, 1]:
		for y in [-38, -26, -14]:
			draw_line(Vector2(side * 20, y), Vector2(side * 26, y), Color("745555"), 1.0)
	draw_rect(Rect2(-28, -78, 56, 16), Color("2b2030"))
	draw_rect(Rect2(-28, -78, 56, 1), Color("ba8857"))
	draw_rect(Rect2(-26, -63, 52, 1), Color("71503f"))

	if _seal_progress > 0.0:
		var shutter_height := roundf(42.0 * _seal_progress)
		var crossbar_y := -42.0 + shutter_height
		for x in range(-16, 18, 7):
			draw_rect(Rect2(x, -42, 4, shutter_height), Color("584050"))
			draw_rect(Rect2(x, -42, 1, shutter_height), Color("ab7581"))
		draw_rect(Rect2(-19, crossbar_y - 3, 38, 3), Color("7a4b60"))
		draw_rect(Rect2(-2, crossbar_y - 6, 4, 3), Color("dd869c"))
	draw_rect(Rect2(-25, -2, 50, 2), Color("695060"))
