# godot --headless --fixed-fps 60 --path . --script res://tests/death_achievement_test.gd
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

func load_room(path: String) -> void:
	change_scene_to_file(path)
	await scene_changed
	await tick(4)

func touch_hazard(path: String, hazard_name: String, cause: int) -> void:
	await load_room(path)
	var level = current_scene
	var hazard = level.get_node(hazard_name)
	hazard.time_on = 0.0
	hazard.move_x = 0.0
	hazard.move_y = 0.0
	level.player.set_physics_process(false)
	level.player.global_position = hazard.get_child(0).global_position
	await tick(8)
	check(current_scene != level and current_scene.scene_file_path == path, "%s kills and reloads the room" % hazard_name)
	check(root.get_node("RunMissions").has_died_to(cause), "%s records its death type" % hazard_name)

func tap_interact() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = pressed
		root.push_input(event, true)

func summon() -> void:
	var room := current_scene
	room.get_node("BramPlayer").position = room.get_node("Altar").position
	await tick(4)
	tap_interact()

func run() -> void:
	root.get_node("StoryUI").quiet_mode = true
	var missions = root.get_node("RunMissions")
	var mode: Button = root.get_node("ProgrammerMode/ModeToggle")
	var popup: Control = root.get_node("AchievementPopup/Overlay")
	await load_room("res://level_1.tscn")
	var level = current_scene
	mode.button_pressed = true
	level.player.position.y = 800
	await tick(6)
	check(current_scene == level and not missions.has_died_to(missions.Death.FALL), "A Programmer Mode fall is a recovery, not a death")
	mode.button_pressed = false
	level.player.position = Vector2(148, 420)
	level.player.ai_active = true
	level.player.ai_dir = 1.0
	await tick(40)
	check(current_scene.scene_file_path == "res://level_3.tscn" and not missions.has_died_to(missions.Death.LAVA), "The fake lava leads to the cave without recording a death")

	await touch_hazard("res://level_1.tscn", "Lava1", missions.Death.LAVA)
	await touch_hazard("res://level_1.tscn", "Lava1", missions.Death.LAVA)
	await touch_hazard("res://level_1.tscn", "Spike10", missions.Death.SPIKES)
	await touch_hazard("res://level_1.tscn", "Poison12", missions.Death.POISON)
	await touch_hazard("res://level_2.tscn", "Blade8", missions.Death.BLADE)

	level = current_scene
	level.player.set_physics_process(false)
	var arrow := Area2D.new()
	arrow.set_script(load("res://scripts/arrow.gd"))
	arrow.speed = 0.0
	arrow.position = level.player.position
	level.add_child(arrow)
	await tick(8)
	check(current_scene != level and missions.has_died_to(missions.Death.ARROW), "A lethal arrow collision records its own death type")

	check(missions.is_complete(missions.Mission.DEATHS) and paused and popup.visible, "The fifth distinct cause unlocks Death Collector")
	var content := popup.get_node("Center/Card/Content")
	check(content.get_node("Title").text == "Death Collector", "The popup announces five unique deaths")
	content.get_node("Continue").pressed.emit()
	level = current_scene
	level.player.position.y = 800
	await tick(8)
	check(current_scene != level and missions.has_died_to(missions.Death.FALL), "Falling normally records a death")

	await load_room("res://level_3.tscn")
	level = current_scene
	level.health = 1
	level.player.set_physics_process(false)
	level.player.position = level.get_node("WildBoar").position
	await tick(8)
	check(current_scene != level and missions.has_died_to(missions.Death.MONSTER), "A lethal monster hit records a death")
	check(not paused and not popup.visible and missions.is_complete(missions.Mission.DEATHS), "Additional causes keep the earned achievement without repeating the popup")

	await load_room(SANCTUARY)
	await summon()
	await tick(300)
	check(missions.has_died_to(missions.Death.WITNESS), "The Witness's own attack records the boss death")
	check(missions.is_complete(missions.Mission.DEATHS) and not paused, "The eighth cause does not award the same achievement again")

	await load_room(SANCTUARY)
	await summon()
	await tick(174)
	var witness = current_scene.get_node_or_null("Witness")
	check(witness != null and witness._tier == 3 and (witness._powers & witness.Power.DOUBLES) == 0, "Death Collector strips the Witness's doubles on the next fight")
	print("DEATH ACHIEVEMENT CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
