extends SceneTree
const ARENA := "res://scenes/levels/level_5/false_sanctuary.tscn"
var failures := 0
var state: Node
func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame
func load_level(number: int) -> Node:
	change_scene_to_file("res://level_%d.tscn" % number)
	await scene_changed
	await tick(4)
	return current_scene
func interact() -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.pressed = down
		root.push_input(key,true)
	await tick(6)
func sight(room: Node) -> Node:
	for child in room.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/gameplay/eye_sight.gd": return child
	return null
func run() -> void:
	state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	for good in [0,1]:
		for rescued in [0,1]:
			state.reset_run()
			state.story.good_cage = good
			state.set_flag("watchful_eye")
			var room = await load_level(2)
			room.player.set_physics_process(false)
			var portal = room.get_node("Passages/RescuePassage")
			check(not portal.visible and not portal._is_open(),"New rescue door is absent before a rescue")
			check(not portal in sight(room).highlighted,"Eye cannot reveal an unavailable rescue door")
			state.grant_rescue_key("lab_key")
			room._rescue(rescued)
			await tick(3)
			check(portal.visible == (rescued == 0),"Only freeing the left prisoner reveals the new door, regardless of good/bad identity")
			if rescued == 0:
				room.player.position = portal.position
				await interact()
				check(current_scene.scene_file_path == "res://level_3.tscn","New left-cage door travels from Level 2 to Level 3")
				var cave_portal = current_scene.get_node("Passages/RescuePassage")
				check(cave_portal.position == Vector2(280,212) and cave_portal.visible,"Return door occupies the marked cave platform")
				check(current_scene.player.position.distance_to(cave_portal.position) < 2 and current_scene.player.is_on_floor(),"Arriving at the new door lands safely on its platform")
				await interact()
				check(current_scene.scene_file_path == "res://level_2.tscn","Cave return door goes back to Level 2")
				check(current_scene.player.position.distance_to(Vector2(68,420)) < 2 and current_scene.player.is_on_floor(),"Returning arrives at the rescued left cage")
				check(state.is_tunnel_discovered(state.Tunnel.RESCUE_DOOR),"New story doorway records the 2↔3 alternative")
				check(not state.is_complete(state.Mission.SECRET_TUNNELS),"The rescue doorway alone still needs the other two route groups")
				var previous = current_scene
				reload_current_scene()
				await scene_changed
				await tick(4)
				check(current_scene != previous and current_scene.get_node("Passages/RescuePassage").visible,"Rescue door survives a room reload")
			else:
				room.player.position = portal.position
				await interact()
				check(current_scene == room,"Unrevealed rescue door cannot be used")
				room = await load_level(3)
				check(not room.get_node("Passages/RescuePassage").visible,"Cave side is also absent when only the right prisoner was freed")
	state.reset_run()
	for number in [3,4]:
		var room = await load_level(number)
		for name in (["LavaShaft","CaveSeam"] if number == 3 else ["LabChute","CaveSeam"]):
			var portal = room.get_node("Passages/"+name)
			check(portal.appearance == portal.Appearance.DOOR and portal._is_open(),"Specified entrances are usable doors without the eye")
	change_scene_to_file(ARENA)
	await scene_changed
	await tick(4)
	var room = current_scene
	room._player.position = room._altar.position
	await tick(4)
	check(room._can_activate_altar(),"Altar interaction still works")
	check(room._spirit_flame.visible and room._spirit_flame._light.enabled,"Blue spirit flame invites altar interaction")
	check(room._spirit_flame._light.color.b > room._spirit_flame._light.color.r,"Spirit flame glows blue")
	check(not room._gate_sign.visible and room._gate_sign.text.is_empty(),"No level sign remains over the gate")
	check(not room._prompt.visible and room._prompt.text.is_empty(),"No summon text remains over the altar")
	check(not room._player.weapons._hud.visible,"Weapon controls are hidden in the arena")
	await interact()
	check(room._phase == room.Phase.SUMMONING and not room._spirit_flame.visible,"E still summons Witness and extinguishes the invitation")
	print("WORDLESS PASSAGE CHECKS: ","PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
