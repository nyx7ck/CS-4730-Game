extends Node2D

const DESTINATIONS := ["res://level_1.tscn","res://level_2.tscn","res://level_3.tscn","res://level_4.tscn"]
@export var invincible := true
var health := 3
var blocked_hits := 0
var hit_cooldown := 0.0
var hit_flash := 0.0
var defeated := false
var message_time := 0.0
var transitioning := false
var _interact_down := false
var elapsed := 0.0
@onready var player: CharacterBody2D = $Player
@onready var boss: Node2D = $LionKing

func _ready() -> void:
	var cam: Camera2D = $Player/Camera2D
	cam.zoom = Vector2.ONE
	cam.offset = Vector2.ZERO
	cam.position_smoothing_enabled = false
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 800
	cam.limit_bottom = 480
	boss.health_changed.connect(_on_boss_health_changed)
	boss.defeated.connect(_on_boss_defeated)
	$UI/BossHealth.max_value = boss.max_health
	$UI/BossHealth.value = boss.health
	$UI/GodMode.text = "HP: INF  |  INVINCIBLE" if invincible else "HP: 3/3"

func nearby_portal() -> int:
	for i in 4:
		var portal := get_node("Portals/Gate%d" % (i+1))
		if absf(player.position.x-portal.position.x) <= 24 and absf(player.position.y-(portal.position.y-12)) <= 24:
			return i
	return -1

func destination_for_portal(index: int) -> String:
	return DESTINATIONS[index] if index >= 0 and index < 4 else ""

func use_portal() -> void:
	var index := nearby_portal()
	if index < 0 or transitioning:
		return
	transitioning = true
	get_tree().change_scene_to_file.call_deferred(destination_for_portal(index))

func take_damage() -> void:
	if hit_cooldown > 0.0 or defeated:
		return
	hit_cooldown = 0.3
	hit_flash = 0.20
	if invincible:
		blocked_hits += 1
		return
	health -= 1
	$UI/GodMode.text = "HP: %d/3" % health
	if health <= 0:
		get_tree().reload_current_scene.call_deferred()

func _on_boss_health_changed(current: int, _maximum: int) -> void:
	$UI/BossHealth.value = current

func _on_boss_defeated() -> void:
	defeated = true
	$UI/BossTitle.text = "THE LION KING  -  DEFEATED"
	$UI/Message.text = "The Lion King is defeated!  E = enter a corner portal  |  R = retry"
	message_time = 99999.0

func _physics_process(delta: float) -> void:
	if transitioning:
		return
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
		return
	elapsed += delta
	hit_cooldown = maxf(0.0,hit_cooldown-delta)
	hit_flash = maxf(0.0,hit_flash-delta)
	player.modulate = Color(1.8,1.6,0.8) if hit_flash > 0 else Color.WHITE
	if player.position.y > 490:
		player.position = Vector2(320,404)
		player.velocity = Vector2.ZERO
	var down := Input.is_physical_key_pressed(KEY_E)
	if down and not _interact_down:
		use_portal()
	_interact_down = down
	message_time = maxf(0.0,message_time-delta)
	if message_time <= 0.0:
		var index := nearby_portal()
		if index >= 0:
			$UI/Message.text = "E = enter Level %d  |  X = stone sword" % (index+1)
		else:
			$UI/Message.text = "X = stone sword  |  E = corner portals  |  R = restart"
	if not defeated:
		$UI/Attack.text = ("WARNING: " if boss.phase == boss.Phase.WARN else "") + boss.attack_name() if boss.phase == boss.Phase.WARN or boss.phase == boss.Phase.FIRE else "THE HALLOWED WARD"
	else:
		$UI/Attack.text = "VICTORY"
	queue_redraw()

func _draw() -> void:
	# Small torch flames animate independently from the painted architecture.
	for p in [Vector2(184,303),Vector2(616,303),Vector2(30,187),Vector2(770,187)]:
		var sway := sin(elapsed*9.0+p.x)*2.0
		draw_circle(p,15,Color(1.0,0.54,0.16,0.05))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-3,-8),p+Vector2(sway,-15),p+Vector2(4,-5),p+Vector2(3,1)]),Color("e9a247"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-2,0),p+Vector2(sway,-9),p+Vector2(2,0)]),Color("fff0b1"))
