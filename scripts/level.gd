extends Node2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const Coin = preload("res://scripts/coin.gd")
const GOLD_LEVEL := 1
const SERVICE_BREAK_CELLS: Array[Vector2i] = [Vector2i(36, 8), Vector2i(37, 8), Vector2i(49, 12), Vector2i(49, 13)]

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
	LevelTravel.enter_platformer_level(get_tree(), 1)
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
	if RunMissions.is_tunnel_discovered(RunMissions.Tunnel.SERVICE_BREACH):
		_clear_service_breach(false)
	else:
		$BlastCrates.body_entered.connect(_on_blast_crates_touched)
	message.text = "R = restart"
	Coin.spawn_gold(self, GOLD_LEVEL, _coin_positions, _on_coin_collected, preload("res://assets/coin.png"))
	coins = RunMissions.gold_collected(GOLD_LEVEL)
	_update_stats()

func _coin_positions() -> Array[Vector2]:
	var cells: Array[Vector2i] = []
	for c in layer.get_used_cells():
		if c.y < 2 or c.x < 1 or c.x > 48 or c in SERVICE_BREAK_CELLS:
			continue
		if layer.get_cell_source_id(c + Vector2i(0, -1)) != -1 or layer.get_cell_source_id(c + Vector2i(0, -2)) != -1:
			continue
		cells.append(c)
	cells.shuffle()
	var avoid: Array[Vector2] = [player.spawn_position]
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
	return placed

func _on_coin_collected() -> void:
	coins += 1
	_update_stats()

func _on_blast_crates_touched(body: Node2D) -> void:
	if body == player and not finished:
		_open_service_breach.call_deferred()

func _open_service_breach() -> void:
	if not is_inside_tree() or RunMissions.is_tunnel_discovered(RunMissions.Tunnel.SERVICE_BREACH):
		return
	RunMissions.discover_tunnel(RunMissions.Tunnel.SERVICE_BREACH)
	_clear_service_breach(true)
	message.text = "The crates blew open the east wall."

func _clear_service_breach(animate: bool) -> void:
	for cell in SERVICE_BREAK_CELLS:
		if animate:
			_burst_tile(cell)
		layer.erase_cell(cell)
	$BlastCrates.queue_free()

func _burst_tile(cell: Vector2i) -> void:
	var source := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
	var region := source.get_tile_texture_region(layer.get_cell_atlas_coords(cell))
	var center := to_local(layer.to_global(layer.map_to_local(cell)))
	var flash := Polygon2D.new()
	flash.polygon = PackedVector2Array([Vector2(-10, 1), Vector2(-4, -4), Vector2(1, -11), Vector2(5, -4), Vector2(11, 0), Vector2(4, 5), Vector2(-1, 10), Vector2(-5, 4)])
	flash.position = center
	flash.color = Color("ffd071")
	flash.z_index = 4
	add_child(flash)
	var pulse := flash.create_tween().set_parallel(true)
	pulse.tween_property(flash, "scale", Vector2.ONE * 2.3, 0.2)
	pulse.tween_property(flash, "modulate:a", 0.0, 0.2)
	pulse.chain().tween_callback(flash.queue_free)
	for quadrant in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var fragment := Sprite2D.new()
		var offset := Vector2(quadrant * 8) - Vector2(4, 4)
		fragment.texture = source.texture
		fragment.region_enabled = true
		fragment.region_rect = Rect2i(region.position + quadrant * 8, Vector2i(8, 8))
		fragment.position = center + offset
		fragment.z_index = 3
		add_child(fragment)
		var flight := fragment.create_tween().set_parallel(true)
		flight.tween_property(fragment, "position", center + offset * 6.0 + Vector2(-10, 12), 0.4)
		flight.tween_property(fragment, "rotation", signf(offset.x) * 2.0, 0.4)
		flight.tween_property(fragment, "modulate:a", 0.0, 0.4)
		flight.chain().tween_callback(fragment.queue_free)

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
	stats.text = "Coins: %d    Keys: %d    Gold: %d/%d" % [coins, keys_held, RunMissions.gold_collected(GOLD_LEVEL), RunMissions.gold_total(GOLD_LEVEL)]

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
