extends Node2D
## The ward never drops; stone-sword strikes ripple through it and hurt the king.

signal health_changed(current: int, maximum: int)
signal defeated

enum Attack { HORIZONTAL, VERTICAL, CROSS }
enum Phase { RECOVER, WARN, FIRE, DEFEATED }

@export var max_health := 600
@export var telegraph_duration := 1.15
@export var fire_duration := 0.9
var health := 600
var phase := Phase.RECOVER
var attack := Attack.HORIZONTAL
var phase_time := 1.6
var elapsed := 0.0
var target := Vector2(320, 404)
var beams: Array[Vector4] = []
var hit_cooldown := 0.0
var shield_impact := 0.0
var direction := -1.0
var total_attacks := 0
var _next_attack := 0
var rng := RandomNumberGenerator.new()
@onready var player: CharacterBody2D = get_parent().get_node("Player")
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	health = max_health
	rng.randomize()
	# Keep the generated sprite at a consistent game scale without baking changes
	# into the source artwork or touching the original cav-man scene.
	var used := sprite.texture.get_image().get_used_rect()
	sprite.region_enabled = true
	sprite.region_rect = Rect2(used)
	var factor := 119.0 / used.size.y
	sprite.scale = Vector2.ONE * factor
	sprite.centered = false
	sprite.position = Vector2(-used.size.x * factor / 2.0, -119.0)

func attack_name() -> String:
	match attack:
		Attack.HORIZONTAL: return "HORIZONTAL LASER"
		Attack.VERTICAL: return "VERTICAL LIGHT"
		_: return "DIAGONAL CROSS"

func begin_attack(type: int) -> void:
	if phase == Phase.DEFEATED:
		return
	attack = type as Attack
	phase = Phase.WARN
	phase_time = telegraph_duration
	target = Vector2(clampf(player.position.x, 24.0, 776.0), clampf(player.position.y, 100.0, 405.0))
	beams.clear()
	match attack:
		Attack.HORIZONTAL:
			beams.append(Vector4(16, target.y, 784, target.y))
		Attack.VERTICAL:
			beams.append(Vector4(target.x, 78, target.x, 416))
		Attack.CROSS:
			# Both diagonals lock onto the same point before firing, forming an X.
			beams.append(Vector4(target.x-800, target.y-800, target.x+800, target.y+800))
			beams.append(Vector4(target.x-800, target.y+800, target.x+800, target.y-800))
	total_attacks += 1
	queue_redraw()

func receive_sword_hit(damage: int) -> bool:
	if phase == Phase.DEFEATED or hit_cooldown > 0.0:
		return false
	hit_cooldown = 0.22
	shield_impact = 1.0
	health = maxi(0, health - damage)
	health_changed.emit(health, max_health)
	if health == 0:
		phase = Phase.DEFEATED
		beams.clear()
		defeated.emit()
	return true

func hurtbox() -> Rect2:
	return Rect2(global_position + Vector2(-42,-105), Vector2(84,105))

func _physics_process(delta: float) -> void:
	elapsed += delta
	hit_cooldown = maxf(0.0,hit_cooldown-delta)
	shield_impact = maxf(0.0,shield_impact-delta*3.0)
	if phase != Phase.DEFEATED:
		phase_time -= delta
		if phase == Phase.RECOVER:
			# Slow advancing steps leave time for the small cav man to strike.
			var dx := player.position.x-position.x
			if absf(dx) > 62.0:
				position.x = clampf(position.x + signf(dx)*22.0*delta,240.0,560.0)
			if phase_time <= 0.0:
				begin_attack(_next_attack)
				_next_attack = (_next_attack+1)%3
		elif phase_time <= 0.0:
			if phase == Phase.WARN:
				phase = Phase.FIRE
				phase_time = fire_duration
			else:
				phase = Phase.RECOVER
				phase_time = 1.15
				beams.clear()
		if phase == Phase.FIRE:
			var rect := Rect2(player.global_position+Vector2(-3,-10),Vector2(6,22))
			for beam in beams:
				if segment_hits_rect(Vector2(beam.x,beam.y),Vector2(beam.z,beam.w),rect.grow(5.0)):
					get_parent().take_damage()
		if hurtbox().intersects(Rect2(player.global_position+Vector2(-3,-10),Vector2(6,22))):
			get_parent().take_damage()
	# Source art faces left. A flip changes only the pose, never the hit box.
	direction = -1.0 if player.position.x < position.x else 1.0
	sprite.flip_h = direction > 0
	sprite.modulate = Color(1.0,0.93,0.75) if shield_impact > 0.0 else Color.WHITE
	if phase == Phase.DEFEATED:
		sprite.modulate = Color(0.65,0.61,0.63)
	else:
		sprite.position.y = -119.0 + sin(elapsed*2.4)*0.6
	queue_redraw()

static func segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var tl := rect.position
	var br := rect.end
	for edge in [Vector4(tl.x,tl.y,br.x,tl.y),Vector4(br.x,tl.y,br.x,br.y),Vector4(br.x,br.y,tl.x,br.y),Vector4(tl.x,br.y,tl.x,tl.y)]:
		if Geometry2D.segment_intersects_segment(a,b,Vector2(edge.x,edge.y),Vector2(edge.z,edge.w)) != null:
			return true
	return false

func _draw() -> void:
	var center := Vector2(0,-62)
	var pulse := 0.5 + 0.5*sin(elapsed*2.0)
	var radius := 72.0 + pulse*1.5
	# A continuous luminous shield, visible during every attack and recovery.
	draw_circle(center,radius,Color(1.0,0.76,0.32,0.035))
	draw_arc(center,radius,0,TAU,100,Color(0.95,0.65,0.22,0.30+0.2*pulse),5.0,true)
	draw_arc(center,radius-2,0,TAU,100,Color(1.0,0.91,0.61,0.8),1.2,true)
	draw_arc(center,radius+4,elapsed*0.15,elapsed*0.15+TAU*0.74,80,Color(1.0,0.88,0.49,0.35),1.0,true)
	for i in 12:
		var angle := i*TAU/12+elapsed*0.12
		var p := center+Vector2.from_angle(angle)*(radius+4)
		var r := Vector2.from_angle(angle)*3
		var t := r.rotated(PI/2)*0.5
		draw_colored_polygon(PackedVector2Array([p+r,p+t,p-r,p-t]),Color(1.0,0.88,0.54,0.8))
	if shield_impact > 0.0:
		draw_arc(center,radius+9*(1-shield_impact),0,TAU,100,Color(1,0.97,0.77,shield_impact),3.0,true)
	if phase != Phase.WARN and phase != Phase.FIRE:
		return
	for beam in beams:
		var a := Vector2(beam.x,beam.y)-global_position
		var b := Vector2(beam.z,beam.w)-global_position
		if phase == Phase.WARN:
			draw_line(a,b,Color(1.0,0.60,0.18,0.16),10.0)
			draw_dashed_line(a,b,Color(1.0,0.84,0.45,0.6+0.3*sin(elapsed*18)),1.0,8.0)
		else:
			var width := 9.0+sin(elapsed*45.0)*1.3
			draw_line(a,b,Color(1.0,0.53,0.12,0.13),width+16,true)
			draw_line(a,b,Color(1.0,0.77,0.24,0.35),width+7,true)
			draw_line(a,b,Color(1.0,0.85,0.40,0.95),width,true)
			draw_line(a,b,Color(1.0,0.99,0.87,1),width*0.35,true)
