# Identity reuse, stronger grounded phase and obsolete power-popup suppression.
extends SceneTree
var failures := 0
var room: Node
var state: Node
func _initialize():run.call_deferred()
func check(ok: bool,message: String):
	if not ok:
		failures+=1
		push_error(message)
func tick(count: int):
	for i in count:
		await physics_frame
		await process_frame
func dispose(unit: Node):
	unit.queue_free()
	await process_frame
func spawn(side: String):
	room._spawn_companion(side)
	var unit=room._companion
	unit.set_physics_process(false)
	return unit
func run():
	state=root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode=true
	state.reset_run()
	room=load("res://scenes/levels/level_5/false_sanctuary.tscn").instantiate()
	root.add_child(room)
	current_scene=room
	room.set_physics_process(false)
	room.set_process(false)
	var player=room._player
	player.set_physics_process(false)
	var atlas=load("res://assets/lab/objects.png").get_image()
	for good in [0,1]:
		state.story.good_cage=good
		for side in ["ally","betrayer"]:
			var unit=spawn(side)
			var index=good if side=="ally" else 1-good
			check(unit.prisoner_index==index,"Actor follows the randomized cage identity")
			var image=unit.prisoner.texture.get_image()
			var frame=14 if index==0 else 16
			check(image.get_size()==Vector2i(6,12),"NPC uses a cutout of the existing prisoner")
			check(image.get_pixel(1,0)==atlas.get_pixel(frame%10*16+6,18),"Hair pixels match the original cage prisoner")
			check(image.get_pixel(0,5)==atlas.get_pixel(frame%10*16+5,23),"Clothing pixels match the original cage prisoner")
			await dispose(unit)
	var unit=spawn("betrayer")
	unit.position=Vector2(300,302)
	player.position=Vector2(520,320)
	unit.take_damage(6)
	check(unit.on_foot() and not unit.sprite.visible,"Defeating the dog starts the dismounted phase")
	check(unit.wave_radius()>unit.MOUNTED_RADIUS and unit.wave_duration()<unit.MOUNTED_WAVE_TIME,"Ground wave is larger and faster")
	for i in 240:
		var before:Vector2=unit.position
		unit._physics_process(1.0/60)
		check(absf(unit.position.x-before.x)<=unit.FOOT_WALK_SPEED/60+0.01,"Dismounted actor never teleports")
	check(unit.position.x>300 and unit.position.y==320,"Dismounted actor slowly approaches on the floor")
	check(unit.waves_fired>=3,"On-foot attacks repeat more often than mounted attacks")
	check(unit.prisoner.position.y==-18,"Enlarged original prisoner sprite stands with feet on the floor")
	# A moving wavefront really hits beyond the old mounted range.
	unit.position=Vector2(300,320)
	player.position=Vector2(410,320)
	player.health=player.max_health
	player._damage_grace=0
	player._action=player.Action.MOVE
	unit._release_wave()
	for i in 20:unit._advance_wave(1.0/60)
	check(player.health==player.max_health-1,"Expanded wave damages at 110 pixels, beyond the old radius")
	for i in 20:unit._advance_wave(1.0/60)
	check(player.health==player.max_health-1,"One wave hits at most once")
	player.health=player.max_health
	player._damage_grace=0
	player._action=player.Action.MOVE
	player.position=Vector2(300,160)
	unit._release_wave()
	for i in 20:unit._advance_wave(1.0/60)
	check(player.health==player.max_health,"Jumping above the ring avoids the wave without a roll")
	await dispose(unit)
	unit=spawn("betrayer")
	check(unit.on_foot() and unit.position.y==320,"Retrying after the hound died spawns its owner on the floor")
	await dispose(unit)
	var popup=root.get_node("AchievementPopup")
	state.reset_run()
	state.complete_mission(state.Mission.GOLD_COINS)
	state.set_flag("witness_defeated")
	await tick(3)
	check(not popup._overlay.visible and popup._pending.is_empty() and not paused,"Witness death cancels an already queued power popup")
	for cause in 5:state.record_death(cause)
	await tick(3)
	check(state.is_complete(state.Mission.DEATHS),"Death records continue after Witness defeat")
	check(not popup._overlay.visible and not paused,"Power unlocked during the ambush cannot pause it with a popup")
	state.reset_run()
	state.complete_mission(state.Mission.SECRET_TUNNELS)
	await tick(3)
	check(popup._overlay.visible and paused,"Rewards still appear before the Witness dies")
	state.set_flag("witness_defeated")
	check(not popup._overlay.visible and not paused,"An obsolete visible reward is dismissed cleanly")
	print("BETRAYER CHECKS: ","PASS" if failures==0 else "%d FAILURES"%failures)
	quit(0 if failures==0 else 1)
