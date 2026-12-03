# godot --headless --fixed-fps 60 --path . --script res://tests/level5_test.gd
extends SceneTree

var failures := 0
var packed: PackedScene

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool,label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func key(code: Key,down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func fresh():
	var level=packed.instantiate()
	root.add_child(level)
	current_scene=level
	return level

func discard(level):
	current_scene=null
	level.queue_free()
	await process_frame

func run() -> void:
	packed = load("res://level_5.tscn")
	var mode_toggle: Button = root.get_node("ProgrammerMode/ModeToggle")
	check(not mode_toggle.button_pressed,"Programmer Mode starts off")
	mode_toggle.button_pressed = true
	var level=fresh()
	var player=level.player
	var boss=level.boss
	var sword=player.get_node("StoneSword")
	check(player.get_node("Sprite2D").texture.resource_path=="res://assets/cavman_spritesheet.png","Original cav man retained")
	check(sword.blade.texture.resource_path=="res://assets/sanctum/stone_sword.png","Stone sword equipped")
	player.set_physics_process(false)
	for type in 3:
		player.position=Vector2(320,404)
		level.hit_cooldown=0
		var before:int=level.blocked_hits
		boss.begin_attack(type)
		check(boss.phase==boss.Phase.WARN,"Attack %d warns before firing"%type)
		check(boss.beams.size()==(2 if type==2 else 1),"Correct beam count for attack %d"%type)
		var locked_target:Vector2=boss.target
		player.position.x+=70
		await tick(8)
		check(boss.target==locked_target,"Telegraph does not keep tracking the player")
		player.position=locked_target
		await tick(67)
		check(boss.phase==boss.Phase.FIRE,"Attack %d actually fires"%type)
		check(level.blocked_hits>before,"Attack %d registers an actual beam hit"%type)
		check(level.health==3 and current_scene==level,"Invincible cav man survives attack %d"%type)
	# Sustained contact and repeated laser cycles cannot end the test session.
	player.position=boss.position-Vector2(0,12)
	await tick(900)
	check(level.health==3 and current_scene==level,"Sustained boss contact is harmless in god mode")
	check(boss.total_attacks>=6,"Three attacks continue cycling")
	boss.set_physics_process(false)
	boss.phase=boss.Phase.RECOVER
	boss.beams.clear()
	player.position=boss.position+Vector2(-62,-12)
	player.get_node("Sprite2D").flip_h=false
	boss.hit_cooldown=0
	var before_hp:int=boss.health
	key(KEY_X,true)
	await tick(15)
	check(boss.health==before_hp-30,"Pressing X damages the boss with the stone sword")
	await tick(4)
	check(boss.health==before_hp-30,"A single swing cannot damage repeatedly")
	key(KEY_X,false)
	await tick(30)
	check(level.get_node("UI/BossHealth").value==boss.health,"Boss bar follows actual sword damage")
	check(boss.shield_impact>=0 and boss.visible,"Holy ward remains present after a hit")
	# Facing away, or swinging out of reach, cannot damage the boss.
	player.get_node("Sprite2D").flip_h=true
	before_hp=boss.health
	key(KEY_X,true)
	await tick(17)
	key(KEY_X,false)
	check(boss.health==before_hp,"Sword must face the boss to hit")
	await tick(28)
	player.position=Vector2(220,404)
	player.get_node("Sprite2D").flip_h=false
	key(KEY_X,true)
	await tick(17)
	key(KEY_X,false)
	check(boss.health==before_hp,"Stone sword has melee range")
	# The corner destinations are available before victory.
	for i in 4:
		var gate=level.get_node("Portals/Gate%d"%(i+1))
		player.position=gate.position-Vector2(0,12)
		check(level.nearby_portal()==i,"Corner gate %d can be selected"%(i+1))
		check(level.destination_for_portal(i)=="res://level_%d.tscn"%(i+1),"Gate has the requested destination")
	# Physically climb both sides with the original jump height.
	player.set_physics_process(true)
	player.ai_active=true
	for side in [0,1]:
		player.ai_dir=0
		player.ai_jump=false
		player.position=Vector2(112 if side==0 else 688,404)
		player.velocity=Vector2.ZERO
		await tick(3)
		player.ai_jump=true
		await tick(42)
		check(absf(player.position.y-356)<1,"Lower terrace step reachable on side %d"%side)
		player.ai_jump=false
		await tick(3)
		for i in 4:
			player.ai_dir=(-1.0 if i%2==0 else 1.0)*(1 if side==0 else -1)
			player.ai_jump=true
			await tick(42)
			check(absf(player.position.y-(308-i*48))<1,"Climb side %d step %d"%[side,i])
			player.ai_dir=0
			player.ai_jump=false
			await tick(3)
		player.ai_jump=true
		await tick(48)
		check(absf(player.position.y-148)<1,"Top terrace reachable on side %d"%side)
		player.ai_jump=false
	player.set_physics_process(false)
	mode_toggle.button_pressed = false
	level.hit_cooldown = 0.0
	level.take_damage()
	check(level.health == 2,"Turning Programmer Mode off restores damage")
	mode_toggle.button_pressed = true
	boss.hit_cooldown=0
	boss.receive_sword_hit(9999)
	check(level.defeated and boss.phase==boss.Phase.DEFEATED and boss.beams.is_empty(),"Defeating the boss stops all beams")
	await discard(level)
	# Exercise actual E-key scene transitions, one fresh arena per gate.
	for i in 4:
		level=fresh()
		level.boss.set_physics_process(false)
		level.player.set_physics_process(false)
		level.player.position=level.get_node("Portals/Gate%d"%(i+1)).position-Vector2(0,12)
		key(KEY_E,true)
		await tick(8)
		key(KEY_E,false)
		check(current_scene.scene_file_path=="res://level_%d.tscn"%(i+1),"E-key portal %d loads the actual level"%(i+1))
		check(mode_toggle.button_pressed,"Programmer Mode stays on through portals")
		await discard(current_scene)
	print("LEVEL 5 CHECKS: ","PASS" if failures==0 else "%d FAILURES"%failures)
	quit(0 if failures==0 else 1)
