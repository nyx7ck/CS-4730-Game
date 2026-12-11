extends Area2D

signal touched(cage: Area2D)

@export var closed_frame := 13
@export var open_frame := 14
var opened := false

func _ready() -> void:
	add_to_group("no_coin")
	add_to_group("cages")
	$Sprite2D.frame = closed_frame
	set_process_unhandled_input(true)

func _unhandled_input(event: InputEvent) -> void:
	var player := get_parent().get_node("Player") as Node2D
	if not opened and event.is_action_pressed("interact") and player.position.distance_to(position)<40:
		get_viewport().set_input_as_handled()
		touched.emit(self)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if opened: return
	var player := get_parent().get_node_or_null("Player") as Node2D
	if player and player.position.distance_to(position)<48:
		draw_string(ThemeDB.fallback_font,Vector2(-16,-30),("X  Talk" if not Input.get_connected_joypads().is_empty() else "E  Talk"),HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("f1d49b"))

func open() -> void:
	opened = true
	$Sprite2D.frame = open_frame
