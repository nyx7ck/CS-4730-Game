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
	root.get_node("StoryUI").quiet_mode = true
	var missions = root.get_node("RunMissions")
	for passage in ["CaveSeam", "LabChute"]:
		await load_level(4)
		var carnival = current_scene
		var door = carnival.get_node("Passages/" + passage)
		check(door.appearance == door.Appearance.DOOR and door._is_open(), "The %s return is a usable wordless door without the eye" % passage)
		carnival.player.position = door.position
		await press_e()
		check_arrival(3 if passage == "CaveSeam" else 2, passage)
		await press_e()
		check_arrival(4, passage)
	missions.reset_run()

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
		check(not missions.is_tunnel_discovered(missions.Tunnel.SERVICE_BREACH), "Side contact leaves both crates intact")
		check(prison.layer.get_cell_source_id(Vector2i(36,8)) >= 0 and prison.layer.get_cell_source_id(Vector2i(37,8)) >= 0, "Both crates remain solid after a side collision")
		prison.player.ai_jump = true
		await tick(10)
		prison.player.ai_dir = 0
		await tick(45)
		prison.player.ai_jump = false
		check(missions.is_tunnel_discovered(missions.Tunnel.SERVICE_BREACH), "Jumping onto either crate opens the breach")
		for cell in [Vector2i(36, 8), Vector2i(37, 8), Vector2i(49, 12), Vector2i(49, 13)]:
			check(prison.layer.get_cell_source_id(cell) == -1, "Landing on one crate clears both crates and the wall opening")
	prison.player.position = Vector2(768, 212)
	prison.player.ai_dir = 1.0
	await tick(28)
	check_arrival(2, "ServicePassage")
	await press_e()
	check_arrival(1, "ServicePassage")
	check(current_scene.layer.get_cell_source_id(Vector2i(49, 12)) == -1, "The wall stays open on the return trip")

	var cover: TileMapLayer = current_scene.get_node("LavaShaftCover")
	check(not cover.collision_enabled and cover.get_used_cells().size() == 9, "The shaft stays covered with pass-through blocks")
	check(not current_scene.has_node("Passages/LavaWarning"), "No text gives away the secret lava shaft")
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
	var lab_door = lab.get_node("Passages/LabChute")
	check(lab_door.appearance == lab_door.Appearance.DOOR and lab_door.position == Vector2(674,612), "The lower lab passage uses the same upright door as the rescue passage, moved right of the prisoner")
	lab.player.position = lab.get_node("Passages/LabChute").position
	await press_e()
	check(current_scene == lab, "The ground chute stays shut until the bottom rescue")
	lab.player.set_physics_process(false)
	var key := get_nodes_in_group("keys")[0] as Node2D
	lab.player.position = key.position
	await tick(5)
	check(missions.rescue_keys()==1,"Picked up the single rescue key")
	lab._rescue(1)
	await tick(2)
	check(lab.get_node("Cage2").opened and lab.freed == 1, "Rescued the bottom prisoner by choice")
	check(missions.is_tunnel_discovered(missions.Tunnel.LAB_CHUTE), "The bottom rescue reveals the hatch")
	check(missions.is_complete(missions.Mission.SECRET_TUNNELS), "The breach, lava shaft and lab chute complete all three route groups")
	var popup: Control = root.get_node("AchievementPopup/Overlay")
	check(paused and popup.visible, "Discovering the third required route pauses the game")
	var popup_content := popup.get_node("Center/Card/Content")
	check(popup_content.get_node("Title").text == "Secret Paths Connected", "The popup announces the tunnel achievement")
	popup_content.get_node("Continue").pressed.emit()
	check(not paused, "Continuing from the tunnel achievement unpauses the game")
	lab.player.position = lab.get_node("Passages/LabChute").position
	await press_e()
	check_arrival(4, "LabChute")
	check(current_scene.get_node("Passages/LabChute").position == Vector2(216, 436), "The chute arrives at the popcorn cart")
	await press_e()
	check_arrival(2, "LabChute")
	check(current_scene.player.is_on_floor(), "The moved lab door keeps return arrivals safely on the floor")
	await press_e()
	check_arrival(4, "LabChute")

	await load_level(3)
	var cave = current_scene
	var cave_door = cave.get_node("Passages/CaveSeam")
	check(cave_door.appearance == cave_door.Appearance.DOOR and cave_door._is_open(), "The cave return is a usable door without the flashlight or eye")
	cave.player.position = cave_door.position
	await press_e()
	check_arrival(4, "CaveSeam")
	check(missions.is_complete(missions.Mission.SECRET_TUNNELS) and not popup.visible and not paused, "The extra cave seam keeps the achievement without another popup")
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
