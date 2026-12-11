extends SceneTree
const ARENA := "res://scenes/levels/level_5/false_sanctuary.tscn"
const WITNESS_HITS := [20,10,30]
const MOUNTED_HITS := [4,2,6]
const FOOT_HITS := [6,3,8]
var failures := 0
var state: Node
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func tick() -> void:
	await physics_frame
	await process_frame
func fresh() -> Node:
	state.reset_run()
	state.set_flag("flashlight")
	state.set_flag("stone_sword")
	var room := load(ARENA).instantiate() as Node
	root.add_child(room)
	current_scene = room
	room.set_process(false)
	room._player.set_physics_process(false)
	room._player.weapons.set_physics_process(false)
	return room
func dispose(room: Node) -> void:
	room.queue_free()
	await process_frame
func hit(room: Node, weapon: int) -> void:
	var rig = room._player.weapons
	rig.selected = weapon
	rig.attacking = false
	rig.cooldown = 0
	check(rig.begin_attack(),"Weapon attack starts")
	if weapon == 2:
		var bolt = get_nodes_in_group("light_bolts").back()
		bolt.set_physics_process(false)
		bolt._physics_process(0.6)
	else:
		rig._hit_targets()
	await tick()
func run() -> void:
	state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	# Every power tier has the promised count of health-damaging weapon hits.
	for tier in 5:
		for weapon in [0,1,2]:
			var room = fresh()
			var boss = load("res://scenes/levels/level_5/witness.tscn").instantiate()
			room.add_child(boss)
			boss.health_changed.connect(room._update_witness_health)
			boss.position = Vector2(400,267)
			boss.begin_fight(room._player,room._field,boss.PREVIEW_POWERS[tier],boss.position)
			boss.set_physics_process(false)
			boss._phase = boss.Phase.EXPOSED
			boss._ward_active = false
			room._player.position = Vector2(365 if weapon == 0 else (330 if weapon == 1 else 250),320)
			await tick()
			check(boss.max_health == 30,"Witness health is stable across power tiers")
			for count in WITNESS_HITS[weapon]:
				await hit(room,weapon)
				if weapon == 0 and count == 0:
					check(room._witness_health.value == 28.5,"Health bar preserves fractional fist damage")
				check((boss.health == 0) == (count+1 == WITNESS_HITS[weapon]),"Exact Witness hit count, tier %s weapon %s hit %s" % [tier,weapon,count+1])
			await dispose(room)
	# Run the complete mounted encounter so a dog kill isn't mistaken for a rider kill.
	for weapon in [0,1,2]:
		var room = fresh()
		room._spawn_companion("betrayer")
		var target = room._companion
		target.position = Vector2(400,320)
		target.set_physics_process(false)
		room._player.position = Vector2(365 if weapon == 0 else (330 if weapon == 1 else 250),320)
		await tick()
		var mounted := 0
		while target.dog_alive and mounted < 40:
			await hit(room,weapon)
			mounted += 1
		check(mounted == MOUNTED_HITS[weapon] and not target.dead,"Mounted phase has its own hit count")
		var foot := 0
		while not target.dead and foot < 40:
			await hit(room,weapon)
			foot += 1
		check(foot == FOOT_HITS[weapon],"On-foot phase has its own hit count")
		print("HIT REPORT ",room._player.weapons.NAMES[weapon],": Witness=",WITNESS_HITS[weapon],", mounted=",mounted,", foot=",foot,", total=",mounted+foot)
		await dispose(room)
	# Ward still absorbs a hit; blocked hits aren't part of the damage count.
	var room = fresh()
	var boss = load("res://scenes/levels/level_5/witness.tscn").instantiate()
	room.add_child(boss)
	boss.position = Vector2(400,267)
	boss.begin_fight(room._player,room._field,boss.ALL_POWERS,boss.position)
	boss.set_physics_process(false)
	boss._phase = boss.Phase.EXPOSED
	boss._ward_active = true
	room._player.position = Vector2(365,320)
	await tick()
	await hit(room,0)
	check(boss.health == 30 and not boss._ward_active,"Ward absorption is preserved")
	await dispose(room)
	print("WEAPON HIT COUNT CHECKS: ","PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
