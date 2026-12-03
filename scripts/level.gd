extends Node2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")

@export var cam_zoom := 0.0  # 0 = auto-fit the whole level
@export var limit_rect := Rect2i(0, 0, 800, 480)
@export var coin_count := 28
@export var chest_reward := 10

@onready var player: CharacterBody2D = $Player
@onready var message: Label = $UI/Message
@onready var stats: Label = $UI/Stats
@onready var layer: TileMapLayer = $TileMapLayer

var finished := false
var coins := 0
var keys_held := 0
var has_chest_key := false
var has_door_key := false

func _ready() -> void:
	LevelTravel.use_platformer_view(get_tree())
	var cam: Camera2D = $Player/Camera2D
	var z := cam_zoom
	if z <= 0.0:
		var vp := get_viewport_rect().size
		z = minf(vp.x / limit_rect.size.x, vp.y / limit_rect.size.y)
	cam.zoom = Vector2(z, z)
	cam.offset = Vector2.ZERO
	cam.position_smoothing_enabled = false
	cam.limit_left = limit_rect.position.x
	cam.limit_top = limit_rect.position.y
	cam.limit_right = limit_rect.end.x
	cam.limit_bottom = limit_rect.end.y
	randomize()
	var ks := get_tree().get_nodes_in_group("keys")
	ks[randi() % ks.size()].is_chest_key = true
	for k in ks:
		k.collected.connect(_on_key_collected)
	$Door.entered.connect(_on_door_entered)
	$Chest.touched.connect(_on_chest_touched)
	message.text = "R = restart"
	_spawn_coins()
	_update_stats()

func _spawn_coins() -> void:
	var cells: Array[Vector2i] = []
	for c in layer.get_used_cells():
		if c.y < 2 or c.x < 1 or c.x > 48:
			continue
		if layer.get_cell_source_id(c + Vector2i(0, -1)) != -1 or layer.get_cell_source_id(c + Vector2i(0, -2)) != -1:
			continue
		cells.append(c)
	cells.shuffle()
	var avoid: Array[Vector2] = [player.position]
	for n in get_tree().get_nodes_in_group("no_coin"):
		avoid.append(n.position)
	avoid.append($Door.position)
	var placed: Array[Vector2] = []
	for c in cells:
		if placed.size() >= coin_count:
			break
		var p := Vector2(c.x * 16 + 8, c.y * 16 - 8)
		var ok := true
		for h in get_tree().get_nodes_in_group("hazards"):
			if Rect2(h.position, Vector2(h.size_tiles) * 16.0).grow(8.0).has_point(p):
				ok = false
				break
		if ok:
			for q in placed + avoid:
				if p.distance_to(q) < 36.0:
					ok = false
					break
		if not ok:
			continue
		placed.append(p)
		var coin := Area2D.new()
		coin.set_script(preload("res://scripts/coin.gd"))
		coin.texture = preload("res://assets/coin.png")
		coin.position = p
		coin.collected.connect(_on_coin_collected)
		add_child(coin)

func _on_coin_collected() -> void:
	coins += 1
	_update_stats()

func _on_key_collected(is_chest_key: bool) -> void:
	keys_held += 1
	if is_chest_key:
		has_chest_key = true
	else:
		has_door_key = true
	message.text = "Picked up a key."
	_update_stats()

func _on_chest_touched() -> void:
	if has_chest_key:
		has_chest_key = false
		keys_held -= 1
		$Chest.open()
		coins += chest_reward
		message.text = "Chest unlocked!  +%d coins" % chest_reward
		_update_stats()
	else:
		message.text = "The chest is locked. Maybe one of the keys fits..."

func _update_stats() -> void:
	stats.text = "Coins: %d    Keys: %d" % [coins, keys_held]

func _on_door_entered(_unlocked: bool) -> void:
	if finished:
		return
	if has_door_key:
		$Door.unlock()
		finished = true
		player.set_physics_process(false)
		message.text = "Level Complete!  Coins: %d" % coins
		LevelTravel.return_to_sanctuary_after_clear(self)
	elif keys_held > 0:
		message.text = "This key doesn't fit the door. Try another one."
	else:
		message.text = "The door is locked. Find a key!"

func _physics_process(_delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
	elif not finished and player.position.y > limit_rect.end.y + 64:
		player.recover_from_fall()
