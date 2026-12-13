extends Node2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const Coin = preload("res://scripts/coin.gd")
const GOLD_LEVEL := 2

const TRAP_TRIGGER_CELLS: Array[Vector2i] = [Vector2i(25, 9), Vector2i(26, 9), Vector2i(27, 9)]
const TRAP_BREAK_CELLS: Array[Vector2i] = [Vector2i(23, 9), Vector2i(24, 9), Vector2i(25, 9), Vector2i(26, 9)]

@export var cam_zoom := 0.0  # 0 = auto-fit the whole level
@export var limit_rect := Rect2i(0, 0, 800, 480)
@export var coin_count := 24
@export var sword_bonus := 5

@onready var player: CharacterBody2D = $Player
@onready var message: Label = $UI/Message
@onready var stats: Label = $UI/Stats
@onready var layer: TileMapLayer = $TileMapLayer

var finished := false
var coins := 0
var keys_held := 0
var freed := 0
var has_sword := false
var trap_fired := false

func _ready() -> void:
	LevelTravel.enter_platformer_level(get_tree(), 2, self)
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
	var keys := get_tree().get_nodes_in_group("keys")
	keys.sort_custom(func(a: Node,b: Node): return a.name<b.name)
	for i in keys.size():
		if i != int(RunMissions.story.key_slot) or RunMissions.has_flag("lab_key"):
			keys[i].queue_free()
		else:
			keys[i].collected.connect(_on_key_collected.bind(keys[i]))
	for i in 2:
		var cage := get_node("Cage%d"%(i+1))
		cage.touched.connect(_on_cage_touched)
		if RunMissions.prisoner_freed(i):
			cage.open()
			freed += 1
	if RunMissions.has_flag("stone_sword"):
		has_sword = true
		$Sword.queue_free()
	$Sword.picked.connect(_on_sword_picked)
	$Door.entered.connect(_on_door_entered)
	StoryUI.enter_level(self,2)
	keys_held = RunMissions.rescue_keys()
	if RunMissions.has_flag("lab_trap"):
		trap_fired = true
		for cell in TRAP_BREAK_CELLS: layer.erase_cell(cell)
	StoryUI.once("lab_arrival","Bram",["Two prisoners... and only one key.","I should hear them out before I decide."])
	Coin.spawn_gold(self, GOLD_LEVEL, _coin_positions, _on_coin_collected)
	coins = RunMissions.gold_collected(GOLD_LEVEL)
	_update_stats()
	if not has_sword: StoryUI.target($Sword,Vector2(0,-68),Vector2(40,72))

func _coin_positions() -> Array[Vector2]:
	var cells: Array[Vector2i] = []
	var sword_floor := layer.local_to_map(layer.to_local($Sword.global_position))
	var door_column := layer.local_to_map(layer.to_local($Door.global_position)).x
	var no_coin_left := mini(sword_floor.x, door_column)
	var no_coin_right := maxi(sword_floor.x, door_column)
	for c in layer.get_used_cells():
		if c.y < 2 or c.x < 1 or c.x > 48:
			continue
		# Keep the whole top-platform stretch between the sword and door clear.
		if c.y == sword_floor.y and c.x >= no_coin_left and c.x <= no_coin_right:
			continue
		if c in TRAP_TRIGGER_CELLS or c in TRAP_BREAK_CELLS:
			continue
		if layer.get_cell_source_id(c + Vector2i(0, -1)) != -1 or layer.get_cell_source_id(c + Vector2i(0, -2)) != -1:
			continue
		cells.append(c)
	cells.shuffle()
	var avoid: Array[Vector2] = [player.spawn_position, $Door.position]
	for n in get_tree().get_nodes_in_group("no_coin"):
		avoid.append(n.position)
	var placed: Array[Vector2] = []
	for c in cells:
		if placed.size() >= coin_count:
			break
		var p := Vector2(c.x * 16 + 8, c.y * 16 - 8)
		var ok := true
		for h in get_tree().get_nodes_in_group("hazards"):
			var r := Rect2(h.position, Vector2(h.size_tiles) * 16.0)
			if h.kind == "blade":
				r.size.y = 96.0
			if r.grow(8.0).has_point(p):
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

func _on_key_collected(_is_chest_key: bool, _key: Node) -> void:
	if RunMissions.grant_rescue_key("lab_key"):
		GameAudio.play_effect(GameAudio.KEY)
	keys_held = RunMissions.rescue_keys()
	StoryUI.speak("Bram",["One rescue key. It will open either cage, but it will only turn once."])
	_update_stats()

func _on_cage_touched(cage: Area2D) -> void:
	var index := 0 if cage == $Cage1 else 1
	if RunMissions.prisoner_freed(index): return
	var good := index == int(RunMissions.story.good_cage)
	var words := ["Please. My hound is lost in the indoor park.","It knows my scent. Let me out, and you may find a way to calm it."] if good else ["You there! My hound is waiting in the park.","Free me. You will want someone strong on your side when you reach the sanctuary."]
	if RunMissions.rescue_keys() == 0:
		words.append("Another key may have been carried into the crimson cave. Look beneath what the dead have left behind.")
		StoryUI.speak("Prisoner",words)
	else:
		StoryUI.speak("Prisoner",words,[{"text":"Use a rescue key", "action": _rescue.bind(index)}, {"text":"Leave for now", "action":func():pass}])

func _rescue(index: int) -> void:
	if not RunMissions.free_prisoner(index): return
	var cage := get_node("Cage%d"%(index+1))
	cage.open()
	freed += 1
	keys_held = RunMissions.rescue_keys()
	if index==1: RunMissions.discover_tunnel(RunMissions.Tunnel.LAB_CHUTE)
	StoryUI.speak("Prisoner",["Thank you. Here, take my hand.","A familiar scent clings to your sleeve. The hound may trust you now."])
	_update_stats()

func _on_sword_picked() -> void:
	has_sword = true
	RunMissions.set_flag("stone_sword")
	RunMissions.complete_mission(RunMissions.Mission.STONE_SWORD)
	StoryUI.speak("Bram",["The stone blade is heavy... but its edge still holds.","Somewhere in the sanctuary, a sweeping light falls silent."])
	coins += sword_bonus
	message.text = "You picked up the giant sword!  +%d coins" % sword_bonus
	_update_stats()

func _update_stats() -> void:
	stats.text = "Coins: %d    Keys: %d    Gold: %d/%d" % [coins, keys_held, RunMissions.gold_collected(GOLD_LEVEL), RunMissions.gold_total(GOLD_LEVEL)]

func _on_door_entered(_unlocked: bool) -> void:
	if finished: return
	$Door.unlock()
	finished = true
	player.set_physics_process(false)
	LevelTravel.return_to_sanctuary_after_clear(self)

func _trigger_trap() -> void:
	if trap_fired:
		return
	trap_fired = true
	RunMissions.set_flag("lab_trap")
	message.text = "The floor cracks!"
	var debris := Node2D.new()
	debris.name = "BrokenTrapFloor"
	debris.z_index = 2
	add_child(debris)
	for cell in TRAP_BREAK_CELLS:
		var atlas := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		var d := Sprite2D.new()
		d.texture = atlas.texture
		d.region_enabled = true
		d.region_rect = atlas.get_tile_texture_region(layer.get_cell_atlas_coords(cell))
		d.position = to_local(layer.to_global(layer.map_to_local(cell)))
		debris.add_child(d)
		layer.erase_cell(cell)
	# Remove all colliders in this frame, then move the whole broken section together.
	var tw := debris.create_tween().set_parallel(true)
	tw.tween_property(debris, "position:y", 140.0, 0.7)
	tw.tween_property(debris, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(debris.queue_free)

func _is_on_trap_floor() -> bool:
	if not player.is_on_floor():
		return false
	for i in player.get_slide_collision_count():
		var collision := player.get_slide_collision(i)
		if collision.get_collider() != layer or collision.get_normal().dot(Vector2.UP) < 0.7:
			continue
		# Sample just below the contact so a tile's top edge maps to the floor cell.
		var cell := layer.local_to_map(layer.to_local(collision.get_position() + Vector2.DOWN))
		if cell in TRAP_TRIGGER_CELLS:
			return true
	return false

func _physics_process(_delta: float) -> void:
	if not trap_fired and _is_on_trap_floor():
		_trigger_trap()
	if Input.is_action_just_pressed("restart_playtest"):
		get_tree().reload_current_scene()
	elif not finished and player.position.y > limit_rect.end.y + 64:
		player.recover_from_fall()
