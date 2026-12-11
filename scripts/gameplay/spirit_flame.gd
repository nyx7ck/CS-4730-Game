extends Node2D
## A wordless invitation to investigate the altar.
var clock := 0.0
var _light: PointLight2D

func _ready() -> void:
	z_index = 3
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var radial := GradientTexture2D.new()
	radial.width = 96
	radial.height = 96
	radial.gradient = gradient
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5,0.5)
	radial.fill_to = Vector2(1,0.5)
	_light = PointLight2D.new()
	_light.texture = radial
	_light.color = Color("59bbff")
	_light.texture_scale = 0.75
	_light.position.y = -6
	add_child(_light)

func set_active(enabled: bool) -> void:
	visible = enabled
	if is_instance_valid(_light): _light.enabled = enabled

func _process(delta: float) -> void:
	if not visible: return
	clock += delta
	_light.energy = 0.65+0.15*sin(clock*3.2)
	queue_redraw()

func _draw() -> void:
	var bob := sin(clock*2.4)*2
	var sway := sin(clock*4)*2
	draw_set_transform(Vector2(0,bob))
	draw_circle(Vector2(0,-7),15,Color(0.20,0.61,1,0.08))
	var outer := PackedVector2Array([Vector2(0,6),Vector2(-7,3),Vector2(-10,-4),Vector2(-5,-14),Vector2(sway,-25),Vector2(3,-15),Vector2(8,-10),Vector2(9,-3),Vector2(5,4)])
	draw_colored_polygon(outer,Color("57b8f6b8"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,4),Vector2(-5,0),Vector2(-3,-8),Vector2(sway,-16),Vector2(3,-8),Vector2(5,0)]),Color("c8f4fff0"))
	draw_circle(Vector2(0,-2),2,Color("f3fdff"))
	for i in 3:
		var rise := fposmod(clock*10+i*11,32)
		var p := Vector2(sin(clock*2+i*2)*10,-8-rise)
		draw_rect(Rect2(p,Vector2(1.5,1.5)),Color(0.49,0.83,1,1-rise/32))
	draw_set_transform(Vector2.ZERO)
