# Actual E interaction, fade, looping credits and Space-to-quit.
extends SceneTree
var failures := 0
func _initialize():run.call_deferred()
func check(ok: bool,message: String):
	if not ok:
		failures+=1
		push_error(message)
func tick(count: int):
	for i in count:
		await physics_frame
		await process_frame
func tap(code: Key):
	for down in [true,false]:
		var key:=InputEventKey.new()
		key.physical_keycode=code
		key.pressed=down
		root.push_input(key,true)
func run():
	var state=root.get_node("RunMissions")
	var ui=root.get_node("StoryUI")
	ui.quiet_mode=true
	state.reset_run()
	for i in range(1,5):state.discover_level(i)
	var room=load("res://scenes/levels/level_5/false_sanctuary.tscn").instantiate()
	root.add_child(room)
	current_scene=room
	room._player.set_physics_process(false)
	room._player.position=room._gate.position
	await tick(4)
	tap(KEY_E)
	check(room._level_menu.visible,"Gate still selects levels before the final fight")
	room._close_level_menu()
	room._player.set_physics_process(false)
	room._phase=room.Phase.AFTERMATH
	room._open_level_menu()
	check(not room._can_use_gate() and not room._level_menu.visible,"An unfinished ambush does not unlock the final exit")
	room._finish_story()
	await tick(72)
	check(room._gate._exit_glow and room._gate_sign.text.is_empty() and not room._gate_sign.visible,"Completed battle opens a sparkling wordless final gate")
	check(room._gate_prompt.text.is_empty() and not room._gate_prompt.visible,"Final gate uses its glow without an interaction label")
	await tick(80)
	check(current_scene==room and room._phase==room.Phase.WON,"Walking into the exit never starts credits automatically")
	room._travel_to_level(0)
	check(current_scene==room and not room._level_menu.visible,"Old destination buttons cannot return to a level after victory")
	tap(KEY_E)
	check(room._phase==room.Phase.CREDITS and ui.cinematic_mode,"E at the final gate begins the ending")
	await tick(10)
	var veil=room.get_node("EndingFade/Black")
	check(veil.color.a>0 and veil.color.a<1,"Exit fades the scene smoothly to black")
	await tick(55)
	check(current_scene.scene_file_path=="res://scenes/ending/credits.tscn","Black transition opens the credits scene")
	var credits=current_scene
	check(credits.DEVELOPERS==["Haolin Chen","Eddie Xiao","ChatGPT 6.1 sol"],"Credits contain the requested developer names verbatim")
	check(not ui.visible and not root.get_node("ProgrammerMode").visible,"Only the credits remain on the black screen")
	var before:float=credits.scroll_y
	await tick(20)
	check(credits.scroll_y<before,"Credits roll upward")
	credits._process(90.0)
	check(credits.scroll_y>=-credits.BLOCK_HEIGHT and credits.scroll_y<credits.LOOP_SPACING,"Credits wrap indefinitely after multiple cycles")
	tap(KEY_ESCAPE)
	tap(KEY_E)
	check(current_scene==credits and not ui.active,"Escape and E cannot reopen menus during the credits")
	var exit_called=[false]
	credits.exit_requested.connect(func():exit_called[0]=true)
	tap(KEY_SPACE)
	check(exit_called[0],"Space requests the actual game shutdown")
	print("CREDITS CHECKS: ","PASS" if failures==0 else "%d FAILURES"%failures)
	quit(0 if failures==0 else 1)
