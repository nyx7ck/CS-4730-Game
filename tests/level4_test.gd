# godot --headless --fixed-fps 60 --path . --script res://tests/level4_test.gd
extends SceneTree

var failures := 0
func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func run() -> void:
	root.get_node("StoryUI").quiet_mode = true
	var level = load("res://level_4.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	var player = level.player
	player.ai_active = true
	var dogs = get_nodes_in_group("warhounds")
	check(dogs.size() == 4,"One warhound and three clones")
	var real_count := 0
	for dog in dogs:
		real_count += int(dog.is_real)
		check(dog.get_node("Sprite2D").texture == dogs[0].get_node("Sprite2D").texture,"Identical dog appearance")
		check(dog.collision_layer == 2,"Dogs excluded from player-only damage areas")
	check(real_count == 1,"Exactly one hidden real identity")
	var bram_sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	check(bram_sprite.sprite_frames.resource_path == "res://assets/characters/bram/bram_frames.tres","Carnival uses Bram's animations")
	var max_rise := 0.0
	var speed_seen := 0.0
	var starts := []
	for dog in dogs:
		starts.append(dog.position.y)
	for i in 600:
		await tick(1)
		for j in dogs.size():
			max_rise = maxf(max_rise,starts[j]-dogs[j].position.y)
			speed_seen = maxf(speed_seen,absf(dogs[j].velocity.x))
			check(dogs[j].position.x > 0 and dogs[j].position.x < 800,"Dogs stay inside the indoor park")
	check(max_rise > 95.0,"Dog jumps far higher than the cav man")
	check(speed_seen >= 185.0,"Fast dog chase movement")
	for dog in dogs:
		dog.set_physics_process(false)
	# Unmodified player physics can climb the route with ordinary held jumps.
	player.position = Vector2(68,436)
	player.velocity = Vector2.ZERO
	await tick(3)
	player.ai_jump = true
	await tick(4)
	check(bram_sprite.animation == &"airborne", "Bram takes his airborne pose on a jump")
	await tick(38)
	check(absf(player.position.y-388.0) < 1.0,"First catwalk can be reached from below")
	player.ai_jump = false
	await tick(2)
	for step in [Vector3(118,388,340),Vector3(276,340,292),Vector3(436,292,244),Vector3(596,244,196)]:
		player.position = Vector2(step.x,step.y)
		player.velocity = Vector2.ZERO
		player.ai_dir = 0
		await tick(3)
		player.ai_dir = 1
		player.ai_jump = true
		await tick(42)
		check(absf(player.position.y-step.z) < 1.0,"Normal jump connects successive catwalks at y=%s" % step.z)
		player.ai_dir = 0
		player.ai_jump = false
		await tick(2)
	check(not level.caught,"No catch is required to approach the exit")
	# Hazards affect only the cav man, never a dog, including direct overlap.
	player.position = Vector2(300,441)
	await tick(4)
	check(player.position.x == 68,"Spike contact returns player to start")
	for hazard_x in [300.0,466.0]:
		dogs[0].position = Vector2(hazard_x,441)
		await tick(4)
		check(dogs[0].visible and not dogs[0].captured,"Dog ignores spike and lava contact")
		check(is_instance_valid(level) and current_scene == level,"Dog hazard contact never reloads the level")
	var real_dog = dogs.filter(func(dog):return dog.is_real)[0]
	var clone = dogs.filter(func(dog):return not dog.is_real)[0]
	for i in dogs.size():
		dogs[i].position = Vector2(100+i*120,160)
	player.set_physics_process(false)
	player.position = clone.position
	level.attempt_catch()
	check(not level.caught and not clone.visible,"Catching a clone does not win")
	clone.set_physics_process(true)
	await tick(115)
	check(clone.visible,"Clone returns to the chase")
	clone.set_physics_process(false)
	root.get_node("RunMissions").grant_rescue_key("lab_key")
	root.get_node("RunMissions").free_prisoner(0)
	player.position = real_dog.position
	level.attempt_catch()
	check(level.caught and real_dog.captured,"Catching the real dog succeeds")
	player.position = level.get_node("Exit").position
	await tick(4)
	check(level.finished,"Exit completes level after a real capture")
	print("LEVEL 4 CHECKS: ","PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
