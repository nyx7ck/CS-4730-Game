extends Area2D
## Rider art is reused from the randomized Level 2 prisoner. On-foot betrayal is
## a slower chase with larger, faster, more frequent shockwaves and no teleport.
signal encounter_finished
const MOUNTED_RADIUS := 75.0
const ALLY_WAVE_DAMAGE := 1.5
const FOOT_RADIUS := 128.0
const MOUNTED_WAVE_TIME := 0.65
const FOOT_WAVE_TIME := 0.32
const FOOT_ATTACK_INTERVAL := 1.2
const FOOT_WARNING := 0.4
const FOOT_WALK_SPEED := 28.0
const FLOOR_Y := 320.0
@export_enum("ally", "feral", "betrayer") var allegiance := "ally"
var dog_alive := true
var dog_health := 6.0
var rider_health := 8.0
var timer := 1.6
var warning := 0.0
var pulse := 0.0
var clock := 0.0
var dead := false
var rng := RandomNumberGenerator.new()
var sprite: Sprite2D
var prisoner: Sprite2D
var prisoner_index := -1
var player: BramPlayer
var boss: Area2D
var facing := 1.0
var waves_fired := 0
var _hitbox: CollisionShape2D
var _fall_speed := 0.0
var _wave_radius := MOUNTED_RADIUS
var _wave_duration := MOUNTED_WAVE_TIME
var _wave_hit := false
var _wave_origin := Vector2.ZERO

func on_foot() -> bool:
	return allegiance=="betrayer" and not dog_alive

func wave_radius() -> float:
	return FOOT_RADIUS if on_foot() else MOUNTED_RADIUS

func wave_duration() -> float:
	return FOOT_WAVE_TIME if on_foot() else MOUNTED_WAVE_TIME

func _ready() -> void:
	rng.randomize()
	z_index = 1
	player = get_parent().get_node("BramPlayer")
	boss = get_parent().get_node_or_null("Witness")
	dog_alive = not RunMissions.has_flag("dog_dead")
	monitoring = false
	collision_layer = 0 if allegiance=="ally" else 4
	collision_mask = 0
	_hitbox = CollisionShape2D.new()
	_hitbox.shape = RectangleShape2D.new()
	add_child(_hitbox)
	_update_hurtbox()
	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/carnival/warhound.png")
	sprite.hframes = 8
	sprite.position = Vector2(0,-17)
	add_child(sprite)
	if allegiance!="feral":
		prisoner_index = int(RunMissions.story.good_cage) if allegiance=="ally" else 1-int(RunMissions.story.good_cage)
		prisoner = Sprite2D.new()
		prisoner.set_script(preload("res://scripts/gameplay/prisoner_sprite.gd"))
		prisoner.cage_index = prisoner_index
		prisoner.name = "Prisoner"
		add_child(prisoner)
	_update_visuals()
	if on_foot():
		timer = 0.65
		position.y = FLOOR_Y
	if allegiance=="feral" and not dog_alive:
		dead = true
		visible = false
		collision_layer = 0

func _update_hurtbox() -> void:
	(_hitbox.shape as RectangleShape2D).size = Vector2(24,36) if on_foot() else Vector2(42,58 if allegiance!="feral" else 26)
	_hitbox.position = Vector2(0,-18 if on_foot() else (-27 if allegiance!="feral" else -22))

func _update_visuals() -> void:
	sprite.visible = dog_alive
	sprite.frame = int(clock*10)%8
	sprite.flip_h = facing<0
	if is_instance_valid(prisoner):
		prisoner.position = Vector2(0,-36 if dog_alive else -18)
		prisoner.flip_h = facing<0

func take_damage(amount: float) -> void:
	if allegiance=="ally" or dead or amount<=0: return
	if dog_alive:
		dog_health = maxf(0.0,dog_health-amount)
		if dog_health==0:
			dog_alive = false
			warning = 0.0
			pulse = 0.0
			timer = 0.65
			_fall_speed = 0.0
			_update_hurtbox()
			_update_visuals()
			RunMissions.set_flag("dog_dead")
			StoryUI.once("dog_memory","Bram",["That scar beneath its eye...", "I remember now. We ran through the fields together when I was a child.", "You were mine. You were trying so hard to remember me..."])
			if allegiance=="feral": _fall()
	else:
		rider_health = maxf(0.0,rider_health-amount)
		if rider_health==0: _fall()
	queue_redraw()

func _fall() -> void:
	dead = true
	visible = false
	collision_layer = 0
	if allegiance=="betrayer": RunMissions.set_flag("betrayer_defeated")
	encounter_finished.emit()

func _walk(delta: float) -> void:
	var dx := player.position.x-position.x
	if absf(dx)>22 and warning<=0:
		position.x = clampf(position.x+signf(dx)*FOOT_WALK_SPEED*delta,24,616)
	if position.y<FLOOR_Y:
		_fall_speed += 800.0*delta
		position.y = minf(FLOOR_Y,position.y+_fall_speed*delta)
	else:
		position.y = FLOOR_Y
		_fall_speed = 0

func _release_wave() -> void:
	_wave_radius = wave_radius()
	_wave_duration = wave_duration()
	pulse = _wave_duration
	_wave_origin = global_position+Vector2(0,-15)
	_wave_hit = false
	waves_fired += 1

func _advance_wave(delta: float) -> void:
	if pulse<=0: return
	var previous_radius := (1.0-pulse/_wave_duration)*_wave_radius
	pulse = maxf(0,pulse-delta)
	var radius := (1.0-pulse/_wave_duration)*_wave_radius
	if allegiance=="ally" and not _wave_hit:
		if is_instance_valid(boss) and boss.has_method("receive_shockwave"):
			var distance := boss.global_position.distance_to(_wave_origin)
			# The same expanding ring hits the boss once as it crosses its hurtbox.
			if distance-25<=radius and distance+25>=previous_radius:
				_wave_hit = true
				boss.receive_shockwave(_wave_origin, ALLY_WAVE_DAMAGE)
	elif allegiance!="ally" and not _wave_hit:
		var distance: float = player.get_node("CollisionShape2D").global_position.distance_to(_wave_origin)
		# One contact per expanding ring; jump clear or move outside its reach.
		if distance-14<=radius and distance+14>=previous_radius:
			_wave_hit = true
			player.take_damage(1)

func _mounted_attack() -> void:
	if allegiance=="ally":
		# Wait for a usable opening instead of wasting attacks during invulnerability.
		if not is_instance_valid(boss) or not boss.can_receive_shockwave(): return
		var side := 1.0 if waves_fired%2==0 else -1.0
		position = Vector2(clampf(boss.position.x+side*42,40,600),boss.position.y+15)
		_release_wave()
	else:
		position = Vector2(clampf(player.position.x+rng.randf_range(-45,45),115,525),302)
		warning = 0.85
	# Keep the mounted enemy's attack cadence, range and wave expansion speed.
	timer = rng.randf_range(2.3,3.1)

func _physics_process(delta: float) -> void:
	if dead: return
	clock += delta
	if on_foot(): _walk(delta)
	_advance_wave(delta)
	if warning>0:
		warning -= delta
		if warning<=0: _release_wave()
	timer -= delta
	if timer<=0:
		if on_foot():
			timer = FOOT_ATTACK_INTERVAL
			warning = FOOT_WARNING
		else:
			_mounted_attack()
	var target: Node2D = boss if allegiance=="ally" else player
	if is_instance_valid(target) and target.position.x!=position.x:
		facing = signf(target.position.x-position.x)
	_update_visuals()
	queue_redraw()

func _draw() -> void:
	if dead: return
	var ally := allegiance=="ally"
	var color := Color("b5ecdc") if ally else Color("ee9a91")
	if not on_foot():
		draw_arc(Vector2(0,-18),32,clock,clock+PI*1.4,32,Color(color,0.35),1,true)
	if not ally:
		var hp := dog_health if dog_alive else rider_health
		var maximum := 6.0 if dog_alive else 8.0
		var y := -45.0 if on_foot() else -66.0
		draw_rect(Rect2(-23,y,46,4),Color("241c2c"))
		draw_rect(Rect2(-22,y+1,44*hp/maximum,2),color)
	if warning>0:
		draw_arc(Vector2(0,-15),wave_radius(),0,TAU,80,Color(color,0.5+sin(clock*18)*0.25),1,true)
	if pulse>0:
		var radius := (1.0-pulse/_wave_duration)*_wave_radius
		var origin := to_local(_wave_origin)
		draw_arc(origin,radius,0,TAU,80,Color(color,pulse/_wave_duration),4,true)
