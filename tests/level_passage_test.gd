# godot --headless --fixed-fps 60 --path . --script res://tests/level_passage_test.gd
extends SceneTree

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

func press_e() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = pressed
		root.push_input(event, true)
	await tick(5)

func load_level(number: int) -> void:
	change_scene_to_file("res://level_%d.tscn" % number)
	await scene_changed
	await tick(4)

func check_arrival(number: int, passage: String) -> void:
	check(current_scene.scene_file_path == "res://level_%d.tscn" % number, "Reached Level %d through %s" % [number, passage])
	var entrance := current_scene.get_node_or_null("Passages/" + passage) as Node2D
	var player: CharacterBody2D = current_scene.get_node("Player")
	check(entrance != null and player.global_position.distance_to(entrance.global_position) <= 2.0,
		"Arrived beside the matching %s entrance" % passage)

func run() -> void:
	var missions = root.get_node("RunMissions")
	await load_level(4)
	var carnival = current_scene
	for passage in ["CaveSeam", "LabChute"]:
		carnival.player.position = carnival.get_node("Passages/" + passage).position
		await press_e()
		check(current_scene == carnival, "The %s return stays hidden before discovery" % passage)

	await load_level(2)
	var lab_before_blast = current_scene
	lab_before_blast.player.position = lab_before_blast.get_node("Passages/ServicePassage").position
	await press_e()
	check(current_scene == lab_before_blast, "The Level 2 return stays sealed before the crates blow")

	await load_level(1)
	var prison = current_scene
	prison.player.position = prison.get_node("Passages/ServicePassage").position
	await press_e()
	check(current_scene == prison and prison.layer.get_cell_source_id(Vector2i(49, 12)) >= 0, "The Level 1 wall starts solid")
	for approach: Vector2 in [Vector2(568, 132), Vector2(616, 132)]:
		missions.reset_run()
		await load_level(1)
		prison = current_scene
		prison.player.position = approach
		prison.player.ai_active = true
		prison.player.ai_dir = -1.0 if approach.x > 592.0 else 1.0
		await tick(15)
		check(missions.is_tunnel_discovered(missions.Tunnel.SERVICE_BREACH), "Touching either crate opens the breach")
		for cell in [Vector2i(36, 8), Vector2i(37, 8), Vector2i(49, 12), Vector2i(49, 13)]:
			check(prison.layer.get_cell_source_id(cell) == -1, "The blast clears both crates and the wall opening")
	prison.player.position = Vector2(768, 212)
	prison.player.ai_dir = 1.0
	await tick(28)
	check_arrival(2, "ServicePassage")
	await press_e()
	check_arrival(1, "ServicePassage")
	check(current_scene.layer.get_cell_source_id(Vector2i(49, 12)) == -1, "The wall stays open on the return trip")

	var cover: TileMapLayer = current_scene.get_node("LavaShaftCover")
	check(not cover.collision_enabled and cover.get_used_cells().size() == 9, "The shaft stays covered with pass-through blocks")
	check(current_scene.get_node("Passages/LavaWarning").text == "Avoid the lava", "The lava sign gives a single warning")
	var player = current_scene.get_node("Player")
	player.position = Vector2(148, 420)
	player.ai_active = true
	player.ai_dir = 1.0
	await tick(40)
	check_arrival(3, "LavaShaft")
	check(missions.is_tunnel_discovered(missions.Tunnel.LAVA_SHAFT), "The lava shaft is remembered")
	await press_e()
	check_arrival(1, "LavaShaft")
	prison = current_scene
	check(not prison.get_node("Passages/LavaShaft").visible, "The Level 1 shaft stays hidden after discovery")
	await press_e()
	check(current_scene == prison, "E at the lava rim cannot descend after discovery")
	prison.player.position = Vector2(148, 420)
	prison.player.ai_active = true
	prison.player.ai_dir = 1.0
	await tick(40)
	check_arrival(3, "LavaShaft")

	await load_level(2)
	var lab = current_scene
	lab.player.position = lab.get_node("Passages/LabChute").position
	await press_e()
	check(current_scene == lab, "The ground chute stays shut until the bottom rescue")
	lab.player.set_physics_process(false)
	var cage_key := NodePath(lab.key_cage.find_key(&"Cage2"))
	lab.player.position = lab.get_node(cage_key).position
	await tick(5)
	check(lab.held.has("Cage2"), "Picked up the key assigned to the bottom cage")
	lab.player.position = lab.get_node("Cage2").position
	await tick(5)
	check(lab.get_node("Cage2").opened and lab.freed == 1, "Rescued the bottom prisoner")
	check(missions.is_tunnel_discovered(missions.Tunnel.LAB_CHUTE), "The bottom rescue reveals the hatch")
	lab.player.position = lab.get_node("Passages/LabChute").position
	await press_e()
	check_arrival(4, "LabChute")
	check(current_scene.get_node("Passages/LabChute").position == Vector2(216, 436), "The chute arrives at the popcorn cart")
	await press_e()
	check_arrival(2, "LabChute")
	await press_e()
	check_arrival(4, "LabChute")

	await load_level(3)
	var cave = current_scene
	cave.player.position = cave.get_node("Passages/CaveSeam").position
	await press_e()
	check(current_scene == cave, "The cave seam is hidden without the flashlight")
	cave.player.position = Vector2(56, 404)
	await tick(5)
	check(cave.has_flashlight and cave.flashlight_on, "The cave flashlight was picked up")
	cave.player.position = cave.get_node("Passages/CaveSeam").position
	cave.player.ai_active = true
	cave.player.ai_dir = -1.0
	await tick(2)
	cave.player.ai_dir = 0.0
	await press_e()
	check(current_scene == cave, "The flashlight has to face the cave seam")
	cave.player.ai_dir = 1.0
	await tick(2)
	cave.player.ai_dir = 0.0
	await press_e()
	check_arrival(4, "CaveSeam")
	check(missions.is_complete(missions.Mission.SECRET_TUNNELS), "All four discoveries complete the tunnels achievement")
	var popup: Control = root.get_node("AchievementPopup/Overlay")
	check(paused and popup.visible, "Discovering the fourth tunnel pauses the game")
	var popup_content := popup.get_node("Center/Card/Content")
	check(popup_content.get_node("Title").text == "All Four Secret Tunnels", "The popup announces the tunnel achievement")
	popup_content.get_node("Continue").pressed.emit()
	check(not paused, "Continuing from the tunnel achievement unpauses the game")
	await press_e()
	check_arrival(3, "CaveSeam")
	await press_e()
	check_arrival(4, "CaveSeam")
	check(not popup.visible, "Reusing a tunnel does not unlock the achievement again")

	await load_level(1)
	prison = current_scene
	prison.get_node("Player").position = Vector2(504, 434)
	await tick(10)
	check(current_scene != prison and current_scene.scene_file_path == "res://level_1.tscn", "Real lava still resets Level 1")
	print("LEVEL PASSAGE CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
