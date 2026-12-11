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
var _exit_glow := false
var _clock := 0.0
var _exit_light: PointLight2D

func set_exit_glow(enabled: bool) -> void:
	_exit_glow = enabled
	if enabled and not is_instance_valid(_exit_light):
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		var radial := GradientTexture2D.new()
		radial.width = 128
		radial.height = 128
		radial.gradient = gradient
		radial.fill = GradientTexture2D.FILL_RADIAL
		radial.fill_from = Vector2(0.5,0.5)
		radial.fill_to = Vector2(1,0.5)
		_exit_light = PointLight2D.new()
		_exit_light.texture = radial
		_exit_light.texture_scale = 1.2
		_exit_light.color = Color("ffdb85")
		_exit_light.position = Vector2(0,-30)
		add_child(_exit_light)
	if is_instance_valid(_exit_light): _exit_light.enabled = enabled
	queue_redraw()

func _process(delta: float) -> void:
	if not _exit_glow: return
	_clock += delta
	_exit_light.energy = 0.8+0.25*sin(_clock*3.5)
	queue_redraw()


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
	if _exit_glow:
		var pulse := 0.65+0.35*sin(_clock*3.5)
		draw_colored_polygon(_opening,Color(1,0.73,0.25,0.16+0.12*pulse))
		draw_polyline(_arch,Color(1,0.85,0.44,0.6+0.4*pulse),2,true)
		for i in 10:
			var angle := i*TAU/10+_clock*0.3
			var p := Vector2(0,-30)+Vector2(cos(angle)*34,sin(angle)*42)
			var size := 2.0+sin(_clock*4+i)
			draw_line(p-Vector2(size,0),p+Vector2(size,0),Color("ffdf82"))
			draw_line(p-Vector2(0,size),p+Vector2(0,size),Color("ffdf82"))
	for side in [-1, 1]:
		for y in [-38, -26, -14]:
			draw_line(Vector2(side * 20, y), Vector2(side * 26, y), Color("745555"), 1.0)

	if _seal_progress > 0.0:
		var shutter_height := roundf(42.0 * _seal_progress)
		var crossbar_y := -42.0 + shutter_height
		for x in range(-16, 18, 7):
			draw_rect(Rect2(x, -42, 4, shutter_height), Color("584050"))
			draw_rect(Rect2(x, -42, 1, shutter_height), Color("ab7581"))
		draw_rect(Rect2(-19, crossbar_y - 3, 38, 3), Color("7a4b60"))
		draw_rect(Rect2(-2, crossbar_y - 6, 4, 3), Color("dd869c"))
	draw_rect(Rect2(-25, -2, 50, 2), Color("695060"))
