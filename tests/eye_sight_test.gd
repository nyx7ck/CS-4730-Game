extends SceneTree
var sight_script: Script
var failures := 0
var state: Node
var room: Node
func _initialize():run.call_deferred()
func check(ok: bool,message: String):
	if not ok:
		failures+=1
		push_error(message)
func tick(n: int):
	for i in n:
		await physics_frame
		await process_frame
func load_room(number: int):
	if is_instance_valid(room):
		current_scene=null
		room.queue_free()
		await process_frame
	state.reset_run()
	room=load("res://level_%d.tscn"%number).instantiate()
	root.add_child(room)
	current_scene=room
	room.set_physics_process(false)
	room.player.set_physics_process(false)
	for hazard in get_nodes_in_group("hazards"):hazard.set_physics_process(false)
	for enemy in get_nodes_in_group("cave_enemies"):enemy.set_physics_process(false)
	for dog in get_nodes_in_group("warhounds"):dog.set_physics_process(false)
	await tick(3)
	for child in room.get_children():
		if child.get_script()==sight_script:return child
	return null
func run():
	sight_script=load("res://scripts/gameplay/eye_sight.gd")
	state=root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode=true
	root.get_node("ProgrammerMode")._toggle.button_pressed=true
	var sight=await load_room(1)
	var shaft=room.get_node("Passages/LavaShaft")
	check(sight.highlighted.is_empty(),"No relic means no secret light")
	state.set_flag("watchful_eye")
	room.player.position=Vector2(360,420)
	await tick(3)
	check(not shaft.visible and shaft in sight.highlighted,"Invisible fake-lava entrance is revealed at a distance")
	var at:Vector2=shaft.position+shaft.get_meta("eye_offset")
	check(absf(at.x-184)<1 and absf(at.y-433)<1,"Beacon marks the actual lava opening, not its arrival rim")
	state.discover_tunnel(state.Tunnel.LAVA_SHAFT)
	await tick(3)
	check(shaft in sight.highlighted,"A discovered tunnel keeps its return-visit beacon")
	room.player.position=at+Vector2(419,0)
	await tick(3)
	check(shaft in sight.highlighted,"Relic reaches 419 world pixels")
	room.player.position=at+Vector2(421,0)
	await tick(3)
	check(not shaft in sight.highlighted,"Relic has a bounded long-range radius")
	sight=await load_room(2)
	state.set_flag("watchful_eye")
	room.player.position=room.get_node("Door").position+Vector2(22,0)
	await tick(3)
	var sword=room.get_node("Sword")
	check(sword in sight.highlighted,"Stone sword glows while standing beyond the lab door")
	var beacon=sight._beacons[sword.get_instance_id()]
	check(beacon.halo.z_as_relative==false and beacon.halo.z_index<sword.z_index,"Soft sword halo stays behind its stone artwork")
	check(beacon.light.enabled and beacon.light.color.r>beacon.light.color.b,"Beacon uses actual warm golden light")
	sight=await load_room(3)
	state.set_flag("watchful_eye")
	state.discover_tunnel(state.Tunnel.LAVA_SHAFT)
	await tick(3)
	var lamp=room.get_node("Flashlight")
	check(lamp in sight.highlighted,"Flashlight beckons from the cave's starting position")
	check(room.get_node("Passages/LavaShaft") in sight.highlighted,"Known cave return shaft remains a visible landmark")
	check(room.get_node("HiddenCache") in sight.highlighted,"High corpse receives the same long-range gold treatment")
	check(sight._beacons[lamp.get_instance_id()].light.energy>0.8,"Gold beacon illuminates the flashlight through cave darkness")
	check(room.get_node("CaveTint").color==Color.BLACK,"Relic does not turn on the whole cave")
	var lamp_id=lamp.get_instance_id()
	lamp._on_body_entered(room.player)
	await tick(3)
	check(not sight._beacons.has(lamp_id),"Collected item removes its light and halo")
	sight=await load_room(4)
	state.set_flag("watchful_eye")
	var real_dog:Node2D
	for dog in get_nodes_in_group("warhounds"):
		if dog.is_real:real_dog=dog
	room.player.position=real_dog.position+Vector2(280,0)
	await tick(3)
	check(real_dog in sight.highlighted,"True hound shines from 280 pixels away")
	for dog in get_nodes_in_group("warhounds"):
		if not dog.is_real:check(not dog in sight.highlighted,"Clones do not copy the relic's earned clue")
	state.grant_rescue_key("lab_key")
	state.free_prisoner(0)
	room.player.position=real_dog.position
	room.attempt_catch()
	await tick(3)
	check(not real_dog in sight.highlighted,"Successful capture removes the hound beacon")
	print("EYE SIGHT CHECKS: ","PASS" if failures==0 else "%d FAILURES"%failures)
	quit(0 if failures==0 else 1)
