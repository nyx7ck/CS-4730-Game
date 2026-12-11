extends Node2D

signal opened(reward: int)

enum State { HIDDEN, REVEALED, OPEN }

var state := State.HIDDEN
var reward := 25
var corpse: Sprite2D
var chest: Sprite2D
var level: Node2D
var player: CharacterBody2D
var _interact_was_down := false
var t := 0.0

func _ready() -> void:
	level = get_parent()
	player = level.get_node("Player")
	chest = Sprite2D.new()
	chest.name = "Chest"
	chest.texture = preload("res://assets/crimson/objects.png")
	chest.hframes = 10
	chest.vframes = 5
	chest.frame = 7
	chest.position = Vector2(0, -8)
	chest.visible = false
	add_child(chest)
	corpse = Sprite2D.new()
	corpse.name = "Corpse"
	corpse.texture = preload("res://assets/crimson/corpse.png")
	corpse.position = Vector2(0, -10)
	add_child(corpse)
	StoryUI.target(self,Vector2(0,-10),Vector2(25,12))
	if RunMissions.has_flag("corpse_revealed"):
		state = State.REVEALED
		chest.visible = true
		corpse.position.x = 24
		corpse.modulate.a = 0.55
	if RunMissions.has_flag("corpse_key"):
		state = State.OPEN
		chest.visible = true
		chest.frame = 8
		set_meta("eye_done",true)

func interaction_hint() -> String:
	match state:
		State.HIDDEN:
			return "E = investigate the remains"
		State.REVEALED:
			return "E = open the hidden chest"
	return "An empty chest. The cave keeps its other secrets."

func interact() -> void:
	if level.finished or level.dying or player.position.distance_to(position) >= 38:
		return
	if state == State.HIDDEN:
		RunMissions.set_flag("corpse_revealed")
		state = State.REVEALED
		chest.visible = true
		var tween := create_tween().set_parallel(true)
		tween.tween_property(corpse, "position:x", 24.0, 0.4)
		tween.tween_property(corpse, "modulate:a", 0.55, 0.4)
		level.say("Something was hidden beneath the body. E = open the chest", 2.0)
	elif state == State.REVEALED:
		set_meta("eye_done",true)
		state = State.OPEN
		chest.frame = 8
		opened.emit(reward)

func _physics_process(delta: float) -> void:
	t += delta
	var down := Input.is_action_pressed("interact")
	if down and not _interact_was_down:
		interact()
	_interact_was_down = down
	queue_redraw()

func _draw() -> void:
	if state != State.HIDDEN or not level.has_flashlight or not level.flashlight_on:
		return
	var facing := -1.0 if player.is_facing_left() else 1.0
	var offset := position - player.position
	if offset.length() > 180 or offset.x * facing < 0 or absf(offset.y) > 45:
		return
	var alpha := 0.4 + 0.4 * sin(t * 5.0)
	draw_line(Vector2(-4, -7), Vector2(2, -7), Color(1, 0.86, 0.5, alpha), 1)
	draw_line(Vector2(-1, -10), Vector2(-1, -4), Color(1, 0.86, 0.5, alpha), 1)
