# godot --headless --fixed-fps 60 --path . --script res://tests/tutorial_test.gd
extends SceneTree

const SANCTUARY := "res://scenes/levels/level_5/false_sanctuary.tscn"
const TUTORIAL := "res://scenes/tutorial/tutorial.tscn"

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func tap_key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)

func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)

func in_room(room: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == "res://scenes/tutorial/%s.tscn" % room

func walk_right(until_x: float, frames: int) -> void:
	var room := current_scene
	var player = room.get_node("Player")
	player.ai_active = true
	player.ai_dir = 1.0
	for i in frames:
		await tick(1)
		if current_scene != room or player.position.x >= until_x:
			break
	if is_instance_valid(player):
		player.ai_dir = 0.0
	await tick(3)

func run() -> void:
	var start_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	check(start_scene == TUTORIAL, "A new game is configured to start in the tutorial")
	change_scene_to_file(start_scene)
	await scene_changed
	await tick(5)
	tap_key(KEY_ESCAPE)
	await tick(3)
	check(in_room("tutorial"), "First-time training leads into the campaign")
	var player = current_scene.get_node("Player")
	player.position = Vector2(531, 276)
	await tick(5)
	check(in_room("tutorial"), "The first exit stays locked without the key")
	player.position = Vector2(92, 276)
	await walk_right(222.0, 110)
	player.ai_dir = 1.0
	player.ai_jump = true
	await tick(48)
	player.ai_jump = false
	check(current_scene._has_key, "The raised key is reachable with the normal platforming jump")
	await walk_right(555.0, 175)
	check(in_room("hidden_floor"), "Walking into the keyed door starts lesson two")
	var before_retry := current_scene
	tap_key(KEY_R)
	await tick(5)
	check(in_room("hidden_floor") and current_scene != before_retry, "R retries the current lesson")
	check(current_scene.get_node("SpikeWarning").text == "This is dangerous", "The warning sign marks the fake spikes")
	await walk_right(565.0, 190)
	check(in_room("wall_switch"), "Falling through the fake spikes takes the player to lesson three")
	var missions = root.get_node("RunMissions")
	check(not missions.has_died_to(missions.Death.SPIKES), "The tutorial spikes do not register a death")
	await walk_right(252.0, 120)
	check(current_scene.get_node("Terrain").get_cell_source_id(Vector2i(30, 16)) >= 0, "The wall starts solid")
	tap_key(KEY_E)
	await tick(3)
	check(current_scene.get_node("Terrain").get_cell_source_id(Vector2i(30, 16)) == -1, "E at the switch removes the wall collision")
	await walk_right(556.0, 190)
	check(in_room("combat"), "Walking through the wall starts combat practice")
	Input.action_press(&"roll")
	await tick(2)
	Input.action_release(&"roll")
	await tick(32)
	check(current_scene._rolled, "The real Bram roll completes its practice task")
	var bram: CharacterBody2D = current_scene.get_node("Player")
	bram.position = Vector2(413, 288)
	await tick(3)
	for hit in range(1, 4):
		Input.action_press(&"strike")
		await tick(2)
		Input.action_release(&"strike")
		await tick(24)
		check(current_scene.get_node("TrainingDummy")._health == 3 - hit, "Each real strike damages the dummy")
		if hit < 3:
			check(not current_scene._completing, "The tutorial waits until the dummy is defeated")
	await tick(48)
	check(current_scene.scene_file_path == "res://level_1.tscn", "Defeating the dummy after rolling leads directly to Level 1")
	check(not missions.is_complete(missions.Mission.SECRET_TUNNELS), "Practice routes leave the real tunnel achievement available")
	var prison = current_scene
	prison.has_door_key = true
	prison.player.set_physics_process(false)
	prison.player.position = prison.get_node("Door").position
	await tick(75)
	check(current_scene.scene_file_path == SANCTUARY, "The Level 1 exit leads to the sanctuary")
	tap_key(KEY_E)
	await tick(3)
	var choices := current_scene.get_node("HUD/LevelMenu/Content/LevelButtons")
	check(not choices.get_parent().has_node("Tutorial"), "The sanctuary menu has no tutorial selection")
	for number in range(1, 5):
		check(choices.get_node("Level%d" % number).is_visible_in_tree() == (number == 1), "Only Level 1 is offered after its regular exit")
	click(choices.get_node("Level1"))
	await tick(6)
	prison = current_scene
	prison.player.position = Vector2(148, 420)
	await walk_right(250.0, 55)
	check(current_scene.scene_file_path == "res://level_3.tscn", "The lava passage discovers Level 3")
	var cave = current_scene
	cave.player.set_physics_process(false)
	cave.player.position = cave.get_node("Door").position
	await tick(75)
	check(current_scene.scene_file_path == SANCTUARY, "The cave exit leads back to the sanctuary")
	tap_key(KEY_E)
	await tick(3)
	choices = current_scene.get_node("HUD/LevelMenu/Content/LevelButtons")
	for number in range(1, 5):
		check(choices.get_node("Level%d" % number).is_visible_in_tree() == (number in [1, 3]), "The sanctuary offers both visited levels after the shortcut")
	print("TUTORIAL CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
