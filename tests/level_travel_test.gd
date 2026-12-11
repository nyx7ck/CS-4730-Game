# godot --headless --fixed-fps 60 --path . --script res://tests/level_travel_test.gd
extends SceneTree

const SANCTUARY := "res://scenes/levels/level_5/false_sanctuary.tscn"

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func tap_key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)

func click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)

func run() -> void:
	root.get_node("StoryUI").quiet_mode = true
	if change_scene_to_file(SANCTUARY) != OK:
		quit(1)
		return
	await scene_changed
	await tick(4)
	check(current_scene.get_node_or_null("Witness") == null, "The Witness has not spawned on arrival")
	var bram_frames: SpriteFrames = current_scene.get_node("BramPlayer/AnimatedSprite2D").sprite_frames
	tap_key(KEY_E)
	await tick(2)
	var menu: PanelContainer = current_scene.get_node("HUD/LevelMenu")
	check(menu.visible, "E at the left door opens the level picker")
	check(not menu.get_node("Content/LevelButtons").is_visible_in_tree(), "Without discoveries the menu offers no levels")
	check(menu.get_node("Content/Title").text == "No levels discovered", "The empty menu explains why there are no destinations")
	click(menu.get_node("Content/Cancel"))
	check(not menu.visible, "Cancel closes the picker")

	var mode: Button = root.get_node("ProgrammerMode/ModeToggle")
	click(mode)
	check(mode.button_pressed, "Programmer Mode can be selected in the sanctuary")
	var missions = root.get_node("RunMissions")
	for level_number in range(1, 5):
		missions.discover_level(level_number)
		await tick(2)
		tap_key(KEY_E)
		await tick(2)
		var destination: Button = current_scene.get_node("HUD/LevelMenu/Content/LevelButtons/Level%d" % level_number)
		click(destination)
		await tick(5)
		var level = current_scene
		if not check(level.scene_file_path == "res://level_%d.tscn" % level_number, "Left door opens Level %d" % level_number):
			break
		check(root.get_visible_rect().size == Vector2(800, 480), "Platformer levels use their original viewport")
		var arrival: Marker2D = level.get_node("SanctuaryArrival")
		check(level.player.global_position.distance_to(arrival.global_position) < 2.0,
			"Level %d returns beside its sanctuary exit rather than the original start" % level_number)
		check(level.player.spawn_position == arrival.position,
			"Fall recovery uses the return landing point")
		await tick(90)
		check(current_scene == level and not level.finished and level.player.is_on_floor(),
			"Level %d return is supported by a platform and never triggers a door bounce" % level_number)
		var player_sprite: AnimatedSprite2D = level.player.get_node_or_null("AnimatedSprite2D")
		check(player_sprite != null and player_sprite.visible and player_sprite.sprite_frames == bram_frames,
			"Level %d uses the same Bram art as the sanctuary" % level_number)

		# Exits now allow the no-rescue, no-capture story route.
		level.player.set_physics_process(false)
		var exit: Area2D = level.get_node("Exit" if level_number == 4 else "Door")
		level.player.position = exit.position
		await tick(8)
		check(level.finished, "Level %d detects exit completion" % level_number)
		await tick(65)
		if not check(current_scene.scene_file_path == SANCTUARY, "Level %d exit returns to the sanctuary" % level_number):
			break
		check(root.get_visible_rect().size == Vector2(640, 360), "Returning restores the sanctuary viewport")
		check(current_scene.get_node_or_null("Witness") == null, "The return trip leaves the altar unsummoned")
		check(mode.button_pressed, "Programmer Mode persists on the return trip")

	if current_scene.scene_file_path == SANCTUARY:
		var sanctuary = current_scene
		var bram: CharacterBody2D = sanctuary.get_node("BramPlayer")
		bram.position = Vector2(180, 320)
		await tick(4)
		tap_key(KEY_E)
		check(sanctuary.get_node_or_null("Witness") == null, "E away from the altar leaves the boss unsummoned")
		bram.position = sanctuary.get_node("Altar").position
		await tick(4)
		check(sanctuary.get_node_or_null("Witness") == null, "Walking to the altar alone does not summon the boss")
		tap_key(KEY_E)
		await tick(180)
		var witness = sanctuary.get_node_or_null("Witness")
		if check(witness != null and witness.visible and witness._tier == 4, "E at the altar starts a power level 4 fight"):
			bram.position = sanctuary.get_node("Gate").position
			await tick(4)
			tap_key(KEY_E)
			check(not sanctuary.get_node("HUD/LevelMenu").visible, "The entrance seals during the fight")
			witness._phase = witness.Phase.EXPOSED
			witness._ward_active = false
			witness.take_damage(witness.health)
			# No rescues means the hound also needs to be defeated.
			if sanctuary._companion != null:
				sanctuary._companion.take_damage(999)
			await tick(72)
			tap_key(KEY_E)
			check(not sanctuary.get_node("HUD/LevelMenu").visible and sanctuary._phase==sanctuary.Phase.CREDITS, "Victory changes the gate into the final credits exit")
		check(not bram.take_damage(5) and bram.health == bram.max_health, "Programmer Mode protects Bram from Witness damage")
	print("LEVEL TRAVEL CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
