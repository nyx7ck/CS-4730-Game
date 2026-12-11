extends SceneTree
## Shoot at naturally grounded targets rather than manually raising them to the muzzle.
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
func open_room(path: String) -> Node:
	var room := load(path).instantiate() as Node
	root.add_child(room)
	current_scene = room
	return room
func dispose(room: Node) -> void:
	room.queue_free()
	await process_frame
func run() -> void:
	state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	for name in ["WildBoar", "UpperBoar"]:
		for direction in [-1.0,1.0]:
			state.reset_run()
			state.set_flag("flashlight")
			var room = open_room("res://level_3.tscn")
			room.player.ai_active = true
			for enemy in get_nodes_in_group("cave_enemies"):
				enemy.speed = 0
				enemy.patrol_distance = 0
			var target = room.get_node(name)
			await tick(12)
			check(target.is_on_floor(), name + " settles on its actual platform")
			var floor_y: float = target.position.y + target.half_height
			room.player.position = Vector2(target.position.x - direction * 65, floor_y - 12)
			room.player.velocity = Vector2.ZERO
			room.player.get_node("AnimatedSprite2D").flip_h = direction < 0
			await tick(5)
			check(room.player.is_on_floor(), "Shooter stands on the same platform as " + name)
			check(room.weapons.begin_attack(), "Flashlight fires without jumping")
			await tick(25)
			check(not is_instance_valid(target) or not target.alive, "Ground-level light bolt hits %s facing %s" % [name,direction])
			check(state.story.enemies.has(name), "Ground-level ranged kill remains recorded")
			await dispose(room)
	for good in [0,1]:
		for direction in [-1.0,1.0]:
			for distance in [80.0,8.0]:
				state.reset_run()
				state.story.good_cage = good
				state.set_flag("flashlight")
				state.set_flag("dog_dead")
				var room = open_room(ARENA)
				room._spawn_companion("betrayer")
				var target = room._companion
				target.set_physics_process(false)
				target.position = Vector2(400,320)
				var player = room._player
				player.position = Vector2(400 - direction * distance,320)
				player.velocity = Vector2.ZERO
				player._facing = direction
				player.get_node("AnimatedSprite2D").flip_h = direction < 0
				player.weapons.selected = player.weapons.Weapon.FLASHLIGHT
				await tick(5)
				check(player.is_on_floor(), "Arena shooter stands on the floor")
				var before: int = target.rider_health
				player.weapons.begin_attack()
				await tick(25)
				check(target.rider_health == before - 1, "Grounded prisoner %s takes one light-bolt hit at distance %s facing %s" % [1-good,distance,direction])
				await dispose(room)
	print("SAME FLOOR SHOOTING CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
