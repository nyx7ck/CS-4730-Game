extends Node2D

var light: PointLight2D
var lamp: Sprite2D
var level: Node2D

func _ready() -> void:
	level = get_parent().get_parent()
	light = PointLight2D.new()
	light.texture = preload("res://assets/crimson/beam.png")
	light.position = Vector2(124, 1)
	light.energy = 1.2
	light.color = Color(1.0, 0.91, 0.72)
	light.texture_scale = 1.0
	add_child(light)
	lamp = Sprite2D.new()
	lamp.texture = preload("res://assets/crimson/flashlight.png")
	lamp.scale = Vector2(0.45, 0.45)
	lamp.position = Vector2(9, 3)
	add_child(lamp)
	visible = false

func _process(_delta: float) -> void:
	visible = level.has_flashlight
	if not visible:
		return
	scale.x = -1.0 if get_parent().get_node("Sprite2D").flip_h else 1.0
	light.enabled = level.flashlight_on
	queue_redraw()

func _draw() -> void:
	if not level.has_flashlight or not level.flashlight_on:
		return
	# Translucent atmospheric cone makes the actual light easy to read in motion.
	draw_colored_polygon(PackedVector2Array([Vector2(14, 1), Vector2(202, -44), Vector2(202, 46)]), Color(1.0, 0.85, 0.56, 0.045))
	draw_colored_polygon(PackedVector2Array([Vector2(14, 1), Vector2(166, -23), Vector2(166, 25)]), Color(1.0, 0.9, 0.67, 0.04))
