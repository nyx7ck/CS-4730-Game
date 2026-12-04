extends Node2D

const Coin = preload("res://scripts/coin.gd")
const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")
const GOLD_LEVEL := 3
const START_HINT := "R = restart  |  E = interact"
const LIT_CAVE_COLOR := Color(0.87, 0.76, 0.79, 1.0)

@onready var player: CharacterBody2D = $Player
@onready var message: Label = $UI/Message
@onready var stats: Label = $UI/Stats
@onready var health_label: Label = $UI/Health

var coins := 0
var health := 3
var finished := false
var dying := false
var has_flashlight := false
var flashlight_on := false
var invulnerable := 0.0
var message_time := 0.0
var _flash_was_down := false

func _ready() -> void:
	LevelTravel.enter_platformer_level(get_tree(), 3)
	var cam: Camera2D = $Player/Camera2D
	cam.zoom = Vector2.ONE
	cam.offset = Vector2.ZERO
	cam.position_smoothing_enabled = false
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 800
	cam.limit_bottom = 480
	$Door.entered.connect(_on_door_entered)
	$Flashlight.picked.connect(_on_flashlight_picked)
	$HiddenCache.opened.connect(_on_cache_opened)
	for enemy in get_tree().get_nodes_in_group("cave_enemies"):
		enemy.defeated.connect(_on_enemy_defeated)
	Coin.spawn_gold(self, GOLD_LEVEL, _coin_positions, _on_coin_collected)
	coins = RunMissions.gold_collected(GOLD_LEVEL)
	_update_stats()
	_update_lighting()
	say("Explore left for a flashlight. Climb the right ledges to the door.", 5.0)

func _coin_positions() -> Array[Vector2]:
	# Optional ledges reward exploration; the main floor remains forgiving.
	return [Vector2(328, 402), Vector2(550, 402), Vector2(694, 402), Vector2(174, 354), Vector2(306, 306), Vector2(174, 258), Vector2(310, 210), Vector2(170, 162), Vector2(110, 114), Vector2(620, 354), Vector2(710, 306), Vector2(420, 258), Vector2(610, 226), Vector2(700, 210), Vector2(600, 178)]

func say(text: String, duration := 3.0) -> void:
	message.text = text
	message_time = duration

func _update_stats() -> void:
	stats.text = "Coins: %d    Keys: 0    Gold: %d/%d" % [coins, RunMissions.gold_collected(GOLD_LEVEL), RunMissions.gold_total(GOLD_LEVEL)]
	health_label.text = "HP: %d/3" % health

func _on_coin_collected() -> void:
	coins += 1
	_update_stats()

func _on_enemy_defeated() -> void:
	coins += 3
	_update_stats()
	say("Enemy defeated!  +3 coins", 1.5)

func _on_flashlight_picked() -> void:
	has_flashlight = true
	flashlight_on = true
	_update_lighting()
	say("Flashlight found! The whole cave is lit. F = toggle light.", 4.0)

func _update_lighting() -> void:
	var whole_map_lit := has_flashlight and flashlight_on
	$CaveTint.color = LIT_CAVE_COLOR if whole_map_lit else Color.BLACK
	$Player/PersonalLight.enabled = not whole_map_lit

func _on_cache_opened(reward: int) -> void:
	coins += reward
	_update_stats()
	say("Hidden treasure found!  +%d coins" % reward, 4.0)

func take_damage() -> void:
	if ProgrammerMode.enabled or finished or dying or invulnerable > 0.0:
		return
	health -= 1
	_update_stats()
	if health <= 0:
		dying = true
		player.set_physics_process(false)
		LevelTravel.reload_after_death.call_deferred(self, RunMissions.Death.MONSTER)
		return
	invulnerable = 1.6
	say("Careful! Jump over enemies, or land on their heads. HP: %d/3" % health, 2.0)

func _on_door_entered(_unlocked: bool) -> void:
	if finished or dying:
		return
	# Treasure, combat and the flashlight are optional. No key gate on the exit.
	finished = true
	$Door.unlock()
	player.velocity = Vector2.ZERO
	player.modulate = Color.WHITE
	player.set_physics_process(false)
	for enemy in get_tree().get_nodes_in_group("cave_enemies"):
		enemy.set_physics_process(false)
	message.text = "Level 3 Complete!  Coins: %d" % coins
	LevelTravel.return_to_sanctuary_after_clear(self)

func _physics_process(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
		return
	if player.position.y > 560:
		player.recover_from_fall()
		return
	if finished or dying:
		return
	invulnerable = maxf(0.0, invulnerable - delta)
	player.modulate.a = 0.4 if invulnerable > 0 and int(invulnerable * 12) % 2 == 0 else 1.0
	var flash_down := Input.is_physical_key_pressed(KEY_F)
	if has_flashlight and flash_down and not _flash_was_down:
		flashlight_on = not flashlight_on
		_update_lighting()
	_flash_was_down = flash_down
	message_time = maxf(0.0, message_time - delta)
	if message_time <= 0:
		if player.position.distance_to($HiddenCache.position) < 38.0:
			message.text = $HiddenCache.interaction_hint()
		else:
			message.text = START_HINT + ("  |  F = flashlight" if has_flashlight else "")
