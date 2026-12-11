extends SceneTree
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func run() -> void:
	var state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	# Every three-of-five combination works; repetition and non-main rooms don't.
	for first in range(1,4):
		for second in range(first+1,5):
			for third in range(second+1,6):
				state.reset_run()
				for non_main in [-1,0,6,20]: state.discover_level(non_main)
				check(state.visited_level_count() == 0,"Tutorial/non-main IDs don't count")
				state.discover_level(first)
				state.discover_level(second)
				state.discover_level(first)
				state.discover_level(second)
				check(state.visited_level_count() == 2 and not state.has_flag("seal_open"),"Two distinct levels remain insufficient")
				state.discover_level(third)
				check(state.visited_level_count() == 3 and state.has_flag("seal_open"),"Any distinct triple opens the seal: %s" % str([first,second,third]))
	state.reset_run()
	change_scene_to_file("res://level_1.tscn")
	await scene_changed
	await tick(3)
	var room = current_scene
	room.player.set_physics_process(false)
	check(state.visited_level_count() == 1 and room.get_node("Fog").visible,"Initial prison visit keeps the chest shield")
	room._on_chest_touched()
	check(not room.get_node("Chest").opened and not state.has_flag("watchful_eye"),"Shield still prevents early chest rewards")
	state.discover_level(5)
	check(room.get_node("Fog").visible,"Two main levels keep the shield visible")
	state.discover_level(2)
	check(not room.get_node("Fog").visible,"The third distinct level immediately hides the shield")
	room._on_chest_touched()
	check(room.get_node("Chest").opened and state.has_flag("watchful_eye"),"Chest awards the Eye after three visits without needing a key")
	reload_current_scene()
	await scene_changed
	await tick(3)
	check(not current_scene.get_node("Fog").visible and current_scene.get_node("Chest").opened,"Unlock and opened chest persist across room reloads")
	state.reset_run()
	check(not state.has_flag("seal_open") and state.visited_level_count() == 0,"A new run clears the three-level unlock")
	print("CHEST WARD CHECKS: ","PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
