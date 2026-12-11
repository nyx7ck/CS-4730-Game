# godot --headless --fixed-fps 60 --path . --script res://tests/achievements_test.gd
extends SceneTree

const SANCTUARY := "res://scenes/levels/level_5/false_sanctuary.tscn"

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

func load_scene(path: String) -> void:
	change_scene_to_file(path)
	await scene_changed
	await tick(4)

func ground_coins() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for child in current_scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/coin.gd":
			positions.append(child.position)
	return positions

func pick_up(at: Vector2) -> void:
	current_scene.player.position = at
	await tick(4)

func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)

func summon() -> Node:
	var room := current_scene
	room.get_node("BramPlayer").position = room.get_node("Altar").position
	await tick(4)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event, true)
	await tick(175)
	return room.get_node_or_null("Witness")

func run() -> void:
	root.get_node("StoryUI").quiet_mode = true
	var missions = root.get_node("RunMissions")
	var mode: Button = root.get_node("ProgrammerMode/ModeToggle")
	mode.button_pressed = true
	var popup: Control = root.get_node("AchievementPopup/Overlay")
	var content := popup.get_node("Center/Card/Content")
	var continue_button: Button = content.get_node("Continue")
	for number in range(1, 4):
		var path := "res://level_%d.tscn" % number
		await load_scene(path)
		current_scene.player.set_physics_process(false)
		var available := ground_coins()
		check(available.size() == missions.gold_total(number) and not available.is_empty(), "Level %d registers its pickup layout" % number)
		if number == 1 and not available.is_empty():
			await pick_up(available.pop_front())
			await load_scene(path)
			current_scene.player.set_physics_process(false)
			check(ground_coins() == available and missions.gold_collected(number) == 1, "Re-entering keeps the layout and previously collected gold")
		for at in available:
			await pick_up(at)
		check(missions.gold_collected(number) == missions.gold_total(number), "Collected every pickup in Level %d" % number)
		if number < 3:
			check(not popup.visible and not missions.is_complete(missions.Mission.GOLD_COINS), "Remaining levels prevent an early gold unlock")
	check(missions.is_complete(missions.Mission.GOLD_COINS) and paused and popup.visible, "The final gold coin pauses the game")
	check(content.get_node("Title").text == "All Gold Coins", "The popup announces the gold achievement")
	click(continue_button)
	check(not paused and not popup.visible, "The continue button resumes the current level")

	await load_scene(SANCTUARY)
	var witness = await summon()
	check(witness != null and witness._tier == 3 and (witness._powers & witness.Power.WARD) == 0, "The gold achievement removes the Ward and lowers boss difficulty")
	for tunnel in [missions.Tunnel.RESCUE_DOOR, missions.Tunnel.CAVE_SEAM]:
		missions.discover_tunnel(tunnel)
	check(not missions.is_complete(missions.Mission.SECRET_TUNNELS), "The two alternative groups still require the 1↔2 breach")
	missions.discover_tunnel(missions.Tunnel.SERVICE_BREACH)
	await tick(4)
	check(paused and popup.visible, "Completing the third required route shows a second popup")
	click(continue_button)
	await load_scene(SANCTUARY)
	witness = await summon()
	check(witness != null and witness._tier == 2 and witness._powers == (witness.Power.SWEEP | witness.Power.DOUBLES), "Both achievements stack on the next summon")
	print("ACHIEVEMENT CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
