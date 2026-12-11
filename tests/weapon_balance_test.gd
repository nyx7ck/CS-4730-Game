extends SceneTree
const ARENA := "res://scenes/levels/level_5/false_sanctuary.tscn"
var failures := 0
var state: Node
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func fresh() -> Node:
	state.reset_run()
	state.set_flag("stone_sword")
	state.set_flag("flashlight")
	var room := load(ARENA).instantiate() as Node
	root.add_child(room)
	current_scene = room
	return room
func dispose(room: Node) -> void:
	room.queue_free()
	await process_frame
func spawn_target(room: Node, kind: String) -> Area2D:
	if kind == "witness":
		var witness = load("res://scenes/levels/level_5/witness.tscn").instantiate()
		room.add_child(witness)
		witness.set_physics_process(false)
		witness._phase = witness.Phase.EXPOSED
		witness.health = 20
		witness.position = Vector2(400,267)
		return witness
	state.set_flag("dog_dead",kind == "prisoner")
	room._spawn_companion("betrayer" if kind == "prisoner" else "feral")
	var target: Area2D = room._companion
	target.set_physics_process(false)
	target.position = Vector2(400,320)
	return target
func hp(target: Area2D, kind: String) -> float:
	if kind == "witness": return target.health
	return target.rider_health if kind == "prisoner" else target.dog_health
func run() -> void:
	state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	# Real player attacks, both directions, each arena target and near/far melee.
	for kind in ["prisoner","feral","witness"]:
		for weapon in [0,1]:
			for direction in [-1.0,1.0]:
				for distance in [8.0,40.0 if weapon == 0 else 76.0]:
					var room = fresh()
					var target = spawn_target(room,kind)
					var player = room._player
					player.position = Vector2(400-direction*distance,320)
					player._facing = direction
					player.get_node("AnimatedSprite2D").flip_h = direction < 0
					player.weapons.selected = weapon
					await tick(4)
					var before := hp(target,kind)
					Input.action_press("strike")
					await tick(2)
					Input.action_release("strike")
					await tick(70)
					check(hp(target,kind) == before-(1.5 if weapon == 0 else 3.0), "Melee connects exactly once: %s weapon %s distance %s facing %s" % [kind,weapon,distance,direction])
					await dispose(room)
	# The three ranges are genuinely different against the same grounded enemy.
	for sample in [[0,70,false],[1,70,true],[1,150,false],[2,150,true]]:
		var room = fresh()
		var target = spawn_target(room,"prisoner")
		var player = room._player
		player.position = Vector2(400-sample[1],320)
		player.weapons.selected = sample[0]
		await tick(4)
		var before := hp(target,"prisoner")
		Input.action_press("strike")
		await tick(2)
		Input.action_release("strike")
		await tick(70)
		check((hp(target,"prisoner") < before) == sample[2], "Effective weapon range: %s" % str(sample))
		await dispose(room)
	# Exercise the cooldowns over equal real physics time, including recovery.
	var room = fresh()
	var rig = room._player.weapons
	var counts: Array[int] = []
	for weapon in [0,1,2]:
		rig.selected = weapon
		rig.cooldown = 0
		rig.attacking = false
		var attacks := 0
		for frame in 120:
			if rig.begin_attack(): attacks += 1
			await tick(1)
		counts.append(attacks)
	check(counts[0] > counts[2] and counts[2] > counts[1], "Fists attack fastest, flashlight intermediate, sword slowest: %s" % str(counts))
	await dispose(room)
	print("WEAPON BALANCE CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
