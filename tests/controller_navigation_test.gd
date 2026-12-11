extends SceneTree
const ARENA := "res://scenes/levels/level_5/false_sanctuary.tscn"
var failures := 0
var state: Node
var ui: Node

func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func motion(axis: int, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 7
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
func button(index: int, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 7
	event.button_index = index
	event.pressed = down
	Input.parse_input_event(event)
func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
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
	ui = root.get_node("StoryUI")
	ui.quiet_mode = true
	state.reset_run()
	var room = open_room("res://level_3.tscn")
	for enemy in get_nodes_in_group("cave_enemies"): enemy.set_physics_process(false)
	var player = room.player
	player.position = Vector2(250,404)
	await tick(5)
	var start: float = player.position.x
	button(JOY_BUTTON_DPAD_LEFT, true)
	await tick(6)
	button(JOY_BUTTON_DPAD_LEFT, false)
	check(player.position.x < start - 5, "D-pad left moves left")
	start = player.position.x
	button(JOY_BUTTON_DPAD_RIGHT, true)
	await tick(6)
	button(JOY_BUTTON_DPAD_RIGHT, false)
	check(player.position.x > start + 5, "D-pad right moves right")
	await tick(3)
	button(JOY_BUTTON_DPAD_UP, true)
	await tick(3)
	check(player.velocity.y < -100, "D-pad up jumps")
	button(JOY_BUTTON_DPAD_UP, false)
	await tick(65)
	motion(JOY_AXIS_RIGHT_Y, -0.85)
	await tick(3)
	check(player.velocity.y < -100, "Right stick up jumps")
	motion(JOY_AXIS_RIGHT_Y, 0)
	await tick(65)
	# Downward interaction reaches the old keyboard-E corpse workflow.
	player.set_physics_process(false)
	player.position = room.get_node("HiddenCache").position
	motion(JOY_AXIS_RIGHT_Y, 0.4)
	await tick(2)
	check(room.get_node("HiddenCache").state == 0, "Small right-stick movement stays inside the dead zone")
	motion(JOY_AXIS_RIGHT_Y, 0.85)
	await tick(2)
	check(room.get_node("HiddenCache").state == 1, "Right stick down investigates the corpse")
	for value in [0.8,0.9,0.75]:
		motion(JOY_AXIS_RIGHT_Y, value)
		await tick(2)
	check(not state.has_flag("corpse_key"), "Holding the right stick down does not repeat the interaction")
	motion(JOY_AXIS_RIGHT_Y, 0)
	await tick(2)
	motion(JOY_AXIS_RIGHT_Y, 0.9)
	await tick(2)
	check(state.has_flag("corpse_key"), "A fresh downward push opens the chest")
	motion(JOY_AXIS_RIGHT_Y, 0)
	await dispose(room)
	room = open_room(ARENA)
	player = room._player
	player.position = Vector2(200,320)
	await tick(5)
	motion(JOY_AXIS_RIGHT_X, 0.4)
	await tick(2)
	check(player._action == player.Action.MOVE, "Right-stick dead zone prevents accidental attacks")
	for direction in [0.9, -0.9]:
		motion(JOY_AXIS_RIGHT_X, direction)
		await tick(2)
		check(player._action == player.Action.STRIKE and player.weapons.attacking, "Either horizontal right-stick direction attacks: %s" % direction)
		check(not player.is_facing_left(), "Right-stick attack uses the player's facing in both directions")
		motion(JOY_AXIS_RIGHT_X, 0)
		await tick(25)
	player.position = room._gate.position
	await tick(3)
	motion(JOY_AXIS_RIGHT_Y, 0.9)
	await tick(3)
	check(room._level_menu.visible, "Right stick down opens the destination menu")
	for value in [0.85,0.95,0.8]:
		motion(JOY_AXIS_RIGHT_Y,value)
		await tick(2)
	check(current_scene == room and room._level_menu.visible, "Held-stick motion cannot accidentally confirm a destination")
	motion(JOY_AXIS_RIGHT_Y,0)
	await tick(2)
	motion(JOY_AXIS_RIGHT_Y,0.9)
	await tick(8)
	check(current_scene.scene_file_path == "res://level_3.tscn", "A fresh downward push confirms the selected destination")
	motion(JOY_AXIS_RIGHT_Y,0)
	await dispose(current_scene)
	room = open_room(ARENA)
	state.set_flag("retry_progress_probe")
	for retry in ["keyboard", "button", "stick"]:
		player = room._player
		room._phase = room.Phase.FIGHT
		player._damage_grace = 0
		player.take_damage(player.max_health)
		await tick(2)
		check(room._phase == room.Phase.LOST, "Witness damage reaches defeat state")
		check("E" in room._cue.text and not "Press R" in room._cue.text, "Defeat advertises interaction instead of R")
		key(KEY_R,true)
		await tick(2)
		key(KEY_R,false)
		check(current_scene == room and room._phase == room.Phase.LOST, "R is unused after Witness defeat")
		if retry == "keyboard": key(KEY_E,true)
		elif retry == "button": button(JOY_BUTTON_X,true)
		else: motion(JOY_AXIS_RIGHT_Y,0.9)
		await tick(6)
		check(current_scene != room and current_scene.scene_file_path == ARENA, "Interaction retries the battle: " + retry)
		room = current_scene
		check(room._player.health == room._player.max_health and room._phase == room.Phase.ARRIVAL, "Retry restores a living player at the sanctuary")
		check(state.has_flag("retry_progress_probe"), "Retry preserves this run's progress")
		if retry == "keyboard": key(KEY_E,false)
		elif retry == "button": button(JOY_BUTTON_X,false)
		else:
			motion(JOY_AXIS_RIGHT_Y,0.85)
			await tick(3)
			check(not room._level_menu.visible, "Holding down after retry cannot reopen the gate menu")
			motion(JOY_AXIS_RIGHT_Y,0)
		await tick(2)
	# A held stick must not skip dialogue lines, either.
	ui.quiet_mode = false
	ui.speak("Test", ["A long first line to reveal before advancing.", "A long second line that must not be skipped."])
	await tick(2)
	ui.text_label.visible_characters = 0
	motion(JOY_AXIS_RIGHT_Y,0.9)
	await tick(2)
	motion(JOY_AXIS_RIGHT_Y,0.8)
	await tick(2)
	check(ui.line_index == 0, "Held right stick reveals text without skipping a line")
	motion(JOY_AXIS_RIGHT_Y,0)
	await tick(2)
	motion(JOY_AXIS_RIGHT_Y,0.9)
	await tick(2)
	check(ui.line_index == 1, "A fresh downward push advances dialogue")
	motion(JOY_AXIS_RIGHT_Y,0)
	await tick(2)
	motion(JOY_AXIS_RIGHT_Y,-0.9)
	await tick(2)
	motion(JOY_AXIS_RIGHT_Y,-0.8)
	await tick(2)
	check(ui.active and ui.line_index == 1, "Held upward jump input cannot skip dialogue either")
	ui.close_dialogue()
	ui.quiet_mode = true
	motion(JOY_AXIS_RIGHT_Y,0)
	await dispose(room)
	print("CONTROLLER NAVIGATION CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
