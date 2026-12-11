extends SceneTree
var WEAPONS: GDScript
var failures := 0
var state: Node

func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func tick(frames: int) -> void:
	for i in frames:
		await physics_frame
		await process_frame
func button(index: int, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 7 # All controller IDs, not only the first plugged-in pad.
	event.button_index = index
	event.pressed = down
	Input.parse_input_event(event)
func stick(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 7
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	Input.parse_input_event(event)
func tap(index: int) -> void:
	button(index, true)
	await tick(2)
	button(index, false)
	await tick(2)
func dispose(room: Node) -> void:
	room.queue_free()
	await process_frame
func open_room(path: String) -> Node:
	var room := load(path).instantiate() as Node
	root.add_child(room)
	current_scene = room
	return room

func run() -> void:
	WEAPONS = load("res://scripts/gameplay/player_weapons.gd")
	state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	state.reset_run()
	check(not InputMap.has_action("roll"), "Shift roll has been removed")
	for mapping in [[JOY_BUTTON_Y,"jump"],[JOY_BUTTON_X,"interact"],[JOY_BUTTON_A,"strike"],[JOY_BUTTON_B,"switch_weapon"]]:
		var event := InputEventJoypadButton.new()
		event.device = 7
		event.button_index = mapping[0]
		check(InputMap.event_is_action(event, mapping[1]), "Controller maps to " + str(mapping[1]))
		if mapping[0] == JOY_BUTTON_B:
			check(not InputMap.event_is_action(event,"ui_cancel"), "B switches weapons without opening the journey menu")
	var navigation := InputEventJoypadMotion.new()
	navigation.device = 7
	navigation.axis = JOY_AXIS_LEFT_Y
	navigation.axis_value = 1
	check(InputMap.event_is_action(navigation, "ui_down"), "Left stick also navigates menus")
	var room = open_room("res://level_3.tscn")
	for enemy in get_nodes_in_group("cave_enemies"): enemy.set_physics_process(false)
	var player = room.player
	var rig = room.weapons
	player.position = Vector2(250,404)
	await tick(5)
	var start: float = player.position.x
	stick(0.8)
	await tick(12)
	check(player.position.x > start + 8, "Left stick moves the real platformer")
	stick(0.05)
	await tick(2)
	check(is_zero_approx(player.velocity.x), "Stick dead zone prevents drift")
	stick(0)
	button(JOY_BUTTON_Y, true)
	await tick(3)
	check(player.velocity.y < -100, "Y jumps in the cave")
	button(JOY_BUTTON_Y, false)
	await tick(65)
	check(rig.available_weapons().is_empty(), "Cave cannot punch or use the sword before collecting the light")
	await tap(JOY_BUTTON_A)
	check(get_nodes_in_group("light_bolts").is_empty(), "No light bolts before finding the flashlight")
	# The remains previously read keyboard E directly; test controller X there.
	player.position = room.get_node("HiddenCache").position
	player.velocity = Vector2.ZERO
	await tap(JOY_BUTTON_X)
	check(room.get_node("HiddenCache").state == 1, "X investigates the corpse")
	await tap(JOY_BUTTON_X)
	check(state.has_flag("corpse_key"), "X opens the corpse's hidden chest")
	player.position = Vector2(250,404)
	player.velocity = Vector2.ZERO
	room._on_flashlight_picked()
	check(room.has_flashlight and room.flashlight_on, "Obtaining the weapon preserves whole-cave lighting")
	check(rig.available_weapons() == [WEAPONS.Weapon.FLASHLIGHT], "Cave permits only flashlight attacks, even with a stone sword")
	state.set_flag("stone_sword")
	await tap(JOY_BUTTON_B)
	check(rig.selected == WEAPONS.Weapon.FLASHLIGHT, "Cave ignores weapon switching")
	# Each species receives a real moving projectile and keeps the death record.
	for name in ["CaveRaider", "WildBoar", "Bat1"]:
		var enemy = room.get_node(name)
		enemy.position = Vector2(325,398)
		player.position = Vector2(250,404)
		player.velocity = Vector2.ZERO
		await tick(25)
		await tap(JOY_BUTTON_A)
		await tick(20)
		check(not is_instance_valid(enemy) or not enemy.alive, "A light bolt defeats " + name)
		check(state.story.enemies.has(name), "Ranged defeat persists for " + name)
	await dispose(room)
	room = open_room("res://scenes/levels/level_5/false_sanctuary.tscn")
	player = room._player
	rig = player.weapons
	await tick(5)
	check(rig.available_weapons() == [0,1,2], "All acquired weapons are usable in Level 5")
	# Interact/select on X; Start backs out without opening a second menu.
	player.position = room._gate.position
	await tick(3)
	await tap(JOY_BUTTON_X)
	check(room._level_menu.visible, "Controller X opens the sanctuary destinations")
	await tap(JOY_BUTTON_START)
	check(not room._level_menu.visible and not root.get_node("StoryUI").active, "Start closes the destination menu before opening a journey menu")
	await tap(JOY_BUTTON_B)
	check(rig.selected == WEAPONS.Weapon.STONE_SWORD, "B switches fists to stone greatsword")
	check(rig.SWORD_LENGTH > 34, "Stone blade alone is taller than Bram")
	await tap(JOY_BUTTON_B)
	check(rig.selected == WEAPONS.Weapon.FLASHLIGHT, "B selects the flashlight")
	await tap(JOY_BUTTON_B)
	check(rig.selected == WEAPONS.Weapon.FISTS and not root.get_node("StoryUI").active, "B wraps back to fists without opening a menu")
	player.position = Vector2(200,320)
	await tick(3)
	button(JOY_BUTTON_Y, true)
	button(JOY_BUTTON_A, true)
	await tick(2)
	check(player.velocity.y < 0 and player._action == player.Action.STRIKE, "Y and A can jump and attack together")
	button(JOY_BUTTON_Y, false)
	button(JOY_BUTTON_A, false)
	await tick(55)
	# Attack a real hostile rider with all three weapons, at their actual ranges.
	room._spawn_companion("betrayer")
	var target = room._companion
	target.set_physics_process(false)
	target.position = Vector2(400,320)
	for weapon in [WEAPONS.Weapon.FISTS, WEAPONS.Weapon.STONE_SWORD, WEAPONS.Weapon.FLASHLIGHT]:
		rig.selected = weapon
		rig.cooldown = 0
		player._action = player.Action.MOVE
		player.position = Vector2(365 if weapon == WEAPONS.Weapon.FISTS else 340,320)
		player.velocity = Vector2.ZERO
		target.dog_health = 6
		var before: float = target.dog_health
		await tap(JOY_BUTTON_A)
		await tick(60)
		check(target.dog_health == before - rig.attack_damage(), "Weapon applies its own damage exactly once: " + WEAPONS.NAMES[weapon])
	# Crossing its head while falling does not damage an arena enemy.
	var hp: float = target.dog_health
	player.position = Vector2(400,245)
	player.velocity = Vector2(0,80)
	await tick(30)
	check(target.dog_health == hp, "Arena enemies cannot be stomped")
	await dispose(target)
	var witness = load("res://scenes/levels/level_5/witness.tscn").instantiate()
	room.add_child(witness)
	witness.set_physics_process(false)
	witness.position = Vector2(500,267)
	witness.health = 10
	witness._phase = witness.Phase.EXPOSED
	await tick(3)
	for weapon in [WEAPONS.Weapon.FISTS, WEAPONS.Weapon.STONE_SWORD, WEAPONS.Weapon.FLASHLIGHT]:
		rig.selected = weapon
		rig.cooldown = 0
		player._action = player.Action.MOVE
		player.position = Vector2(465 if weapon == WEAPONS.Weapon.FISTS else 440,320)
		player.velocity = Vector2.ZERO
		var before: float = witness.health
		await tap(JOY_BUTTON_A)
		await tick(60)
		check(witness.health == before - rig.attack_damage(), "Weapon damages the exposed Witness: " + WEAPONS.NAMES[weapon])
	var boss_hp: float = witness.health
	player.position = Vector2(500,200)
	player.velocity = Vector2(0,80)
	await tick(30)
	check(witness.health == boss_hp, "The Witness takes no head-stomp damage")
	check(rig._label.get_global_rect().end.y <= 360, "Weapon selection remains visible inside the viewport")
	await dispose(room)
	# Projectiles respect world collision even in a frame with a long sweep.
	var stage := Node2D.new()
	root.add_child(stage)
	var wall := StaticBody2D.new()
	wall.position = Vector2(25,0)
	var col := CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = Vector2(2,40)
	wall.add_child(col)
	stage.add_child(wall)
	var bolt := Node2D.new()
	bolt.set_script(preload("res://scripts/gameplay/light_bolt.gd"))
	stage.add_child(bolt)
	bolt.set_physics_process(false)
	await tick(2)
	bolt._physics_process(0.2)
	check(bolt.spent and bolt.position.x < 26, "Fast light bolts stop at solid walls without tunnelling")
	await dispose(stage)
	print("CONTROLLER / WEAPON CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
