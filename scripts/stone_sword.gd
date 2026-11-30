extends Node2D
## Added only to Level 5; the shared player and its movement stay unchanged.

@export var damage := 30
@export var swing_duration := 0.28
@export var cooldown_duration := 0.38
var swing_time := 0.0
var cooldown := 0.0
var swinging := false
var facing := 1.0
var hit_this_swing := false
var elapsed := 0.0
@onready var player: CharacterBody2D = get_parent()
@onready var blade: Sprite2D = $Blade

func start_swing() -> bool:
	if cooldown > 0.0:
		return false
	cooldown = cooldown_duration
	swing_time = 0.0
	swinging = true
	hit_this_swing = false
	facing = -1.0 if player.get_node("Sprite2D").flip_h else 1.0
	return true

func attack_rect() -> Rect2:
	return Rect2(player.global_position+Vector2(0 if facing > 0 else -39,-20),Vector2(39,32))

func _physics_process(delta: float) -> void:
	elapsed += delta
	cooldown = maxf(0.0,cooldown-delta)
	var down := Input.is_physical_key_pressed(KEY_X)
	# Hold X to keep swinging; cooldown prevents damage once per physics frame.
	if down:
		start_swing()
	if not swinging:
		facing = -1.0 if player.get_node("Sprite2D").flip_h else 1.0
		blade.position = Vector2(facing*5,1)
		blade.rotation = facing*0.45
		blade.flip_h = facing < 0
	else:
		swing_time += delta
		var t := clampf(swing_time/swing_duration,0,1)
		var angle := lerpf(-0.6,2.2,t)*facing
		blade.position = Vector2(facing*5,-2)
		blade.rotation = angle
		blade.flip_h = facing < 0
		if t >= 0.18 and t <= 0.8 and not hit_this_swing:
			var boss = player.get_parent().get_node("LionKing")
			if attack_rect().intersects(boss.hurtbox()):
				hit_this_swing = boss.receive_sword_hit(damage)
		if t >= 1:
			swinging = false
	queue_redraw()

func _draw() -> void:
	if not swinging:
		return
	var t := clampf(swing_time/swing_duration,0,1)
	var c := Vector2(facing*4,-2)
	var start := (-1.4 if facing > 0 else PI-0.3)
	var end := (0.3 if facing > 0 else PI+1.4)
	draw_arc(c,27,start,end,20,Color(0.92,0.95,0.84,0.35*sin(t*PI)),5.0,true)
	draw_arc(c,29,start,end,20,Color(1.0,0.94,0.65,0.75*sin(t*PI)),1.0,true)
