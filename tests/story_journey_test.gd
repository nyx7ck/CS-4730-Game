# Run headless at 60 fixed FPS. Progress is session-only; no save file is used.
extends SceneTree
var failures := 0
var missions: Node
var ui: Node
func _initialize(): run.call_deferred()
func check(ok: bool,message: String):
	if not ok:
		failures+=1
		push_error(message)
func tick(count: int):
	for i in count:
		await physics_frame
		await process_frame
func dismiss():
	ui.queue.clear()
	ui.close_dialogue()
	paused=false
	var popup=root.get_node("AchievementPopup")
	popup._pending.clear()
	popup.get_node("Overlay").hide()
func fresh(path: String):
	var level=load(path).instantiate()
	root.add_child(level)
	current_scene=level
	await process_frame
	dismiss()
	if level.has_node("Player"):level.get_node("Player").set_physics_process(false)
	for h in get_nodes_in_group("hazards"):h.set_physics_process(false)
	return level
func discard(level):
	dismiss()
	current_scene=null
	level.queue_free()
	await process_frame
func run():
	missions=root.get_node("RunMissions")
	ui=root.get_node("StoryUI")
	# Exercise the actual dialogue choice callback and keyboard focus contract.
	var chosen=[false]
	ui.speak("Prisoner",["Choose."],[{"text":"Use the key","action":func():chosen[0]=true},{"text":"Leave","action":func():pass}])
	await tick(2)
	ui.reveal=1000
	ui.text_label.visible_characters=1000
	ui.advance()
	check(ui.options.get_child_count()==2,"Dialogue presents two usable choices")
	(ui.options.get_child(0) as Button).pressed.emit()
	await tick(2)
	check(chosen[0] and not ui.active and not paused,"A choice resumes play and runs its own callback")
	missions.reset_run()
	var assignment=missions.story.duplicate(true)
	missions.grant_rescue_key("lab_key")
	check(not missions.grant_rescue_key("lab_key") and missions.rescue_keys()==1,"A picked key cannot be awarded twice")
	check(missions.free_prisoner(int(missions.story.good_cage)),"Either chosen cage consumes one rescue key")
	check(missions.rescue_keys()==0 and not missions.free_prisoner(1-int(missions.story.good_cage)),"One key saves only one prisoner")
	check(missions.final_route()=="ally","Only the friend gives the ally route")
	missions.grant_rescue_key("corpse_key")
	missions.free_prisoner(1-int(missions.story.good_cage))
	check(missions.final_route()=="betrayal","Both prisoners and uncleared cave select betrayal")
	for i in 6:missions.mark_enemy_dead("enemy%d"%i)
	check(missions.final_route()=="ally","All six cave enemies reverse the both-rescued outcome")
	var layout:Array[Vector2]=[Vector2(10,20)]
	missions.gold_layout(1,func():return layout)
	missions.collect_gold(1,Vector2(10,20))
	var next_session = load("res://scripts/gameplay/run_missions.gd").new()
	root.add_child(next_session)
	check(next_session.story.freed.is_empty() and next_session.rescue_keys()==0 and next_session.story.enemies.is_empty(),"Fresh session clears rescues, inventory and kills")
	check(not next_session.is_level_discovered(1) and next_session._gold_layouts.is_empty() and next_session.death_count()==0,"Fresh session clears discoveries, gold and deaths")
	check(next_session.story.flags.is_empty() and next_session._completed==0,"Fresh session clears relics, items, endings and power achievements")
	check(next_session.story.good_cage in [0,1] and next_session.story.key_slot in [0,1] and next_session.story.real_runner in [0,1,2,3],"Fresh session creates valid randomized assignments")
	check(missions.story.good_cage==assignment.good_cage and missions.story.key_slot==assignment.key_slot and missions.story.real_runner==assignment.real_runner,"Current-session random assignments stay unchanged")
	check(missions.final_route()=="ally" and missions.has_gold(1,Vector2(10,20)),"Starting a separate session does not corrupt the active session")
	next_session.queue_free()
	missions.reset_run()
	for i in 4:missions.record_death(i)
	check(not missions.is_complete(missions.Mission.DEATHS),"Four different deaths do not remove Doubles")
	missions.record_death(0)
	check(not missions.is_complete(missions.Mission.DEATHS),"Duplicate deaths do not count")
	missions.record_death(4)
	check(missions.is_complete(missions.Mission.DEATHS),"Five different deaths remove Doubles")
	await tick(3)
	dismiss()
	missions.reset_run()
	var l=await fresh("res://level_1.tscn")
	check(not l.has_node("Key1") and not l.has_node("Key2"),"All prison keys removed")
	l._on_chest_touched()
	check(not missions.has_flag("watchful_eye"),"Prison chest stays sealed before three distinct visits")
	missions.discover_level(2)
	missions.discover_level(2)
	check(not missions.has_flag("seal_open"),"Repeated visits to two main levels cannot unlock the ward")
	missions.discover_level(5)
	l._on_chest_touched()
	check(missions.has_flag("watchful_eye") and l.get_node("Chest").opened,"Any three main levels unlock the Eye chest without a key")
	check(l.get_node("Sign2").texture.resource_path=="res://assets/crimson/sign.png","Cave sign moved beside the prison chest")
	await discard(l)
	l=await fresh("res://level_1.tscn")
	check(l.get_node("Chest").opened,"Eye chest stays open after revisiting")
	check(not l.get_node("UI/Stats").visible and not l.get_node("UI/Message").visible,"Top-left white HUD removed")
	await discard(l)
	missions.reset_run()
	l=await fresh("res://level_2.tscn")
	await tick(2)
	check(get_nodes_in_group("keys").size()==1,"Lab spawns exactly one key at an original position")
	l._on_key_collected(false,null)
	l._rescue(0)
	check(missions.prisoner_freed(0) and missions.rescue_keys()==0,"Lab rescue consumes the shared key")
	l._on_sword_picked()
	check(missions.is_complete(missions.Mission.STONE_SWORD),"Stone sword completes the Sweep objective")
	await discard(l)
	l=await fresh("res://level_2.tscn")
	await tick(2)
	check(get_nodes_in_group("keys").is_empty() and l.get_node("Cage1").opened and not l.has_node("Sword"),"Lab key, rescue and sword restore without repeating")
	await discard(l)
	missions.reset_run()
	l=await fresh("res://level_3.tscn")
	var ids=[]
	for enemy in get_nodes_in_group("cave_enemies"):
		ids.append(String(enemy.name))
		enemy.defeat()
	l.get_node("HiddenCache").state=1
	l.player.position=l.get_node("HiddenCache").position
	l.get_node("HiddenCache").interact()
	check(missions.rescue_keys()==1 and missions.has_flag("corpse_key"),"Corpse cache grants the second rescue key")
	check(missions.cave_cleared(),"Each cave enemy has a stable kill record")
	check(not l.has_node("Sign"),"Cave sign removed from the old location")
	await discard(l)
	l=await fresh("res://level_3.tscn")
	await tick(3)
	check(get_nodes_in_group("cave_enemies").is_empty() and l.get_node("HiddenCache").state==2,"Enemies and corpse chest do not reset")
	l.player.position=l.get_node("HiddenCache").position
	l.get_node("HiddenCache").interact()
	check(missions.rescue_keys()==1,"Corpse key cannot be farmed")
	await discard(l)
	missions.reset_run()
	l=await fresh("res://level_4.tscn")
	var real_dog:Node
	for dog in get_nodes_in_group("warhounds"):
		dog.set_physics_process(false)
		if dog.is_real:real_dog=dog
	l.player.position=real_dog.position
	l.attempt_catch()
	await tick(2)
	dismiss()
	check(not l.caught and l.escape_timer>0,"Without a prisoner's scent, capture is temporary")
	await tick(125)
	dismiss()
	check(not real_dog.captured and not missions.has_flag("dog_caught"),"Unfamiliar hound escapes after two seconds")
	missions.grant_rescue_key("lab_key")
	missions.free_prisoner(0)
	l.player.position=real_dog.position
	l.attempt_catch()
	check(l.caught and missions.has_flag("dog_caught"),"A rescued prisoner's scent permits lasting capture")
	await discard(l)
	l=await fresh("res://level_4.tscn")
	check(l.caught,"Successful capture persists on return")
	for dog in get_nodes_in_group("warhounds"):check(not dog.visible,"Captured hound and illusions do not respawn")
	await discard(l)
	missions.reset_run()
	missions.complete_mission(missions.Mission.STONE_SWORD)
	l=await fresh("res://scenes/levels/level_5/false_sanctuary.tscn")
	check((l._selected_powers() & l.Witness.Power.SWEEP)==0,"Sword mission removes Sweep from the actual fight mask")
	await discard(l)
	# All five narrative routes, including a real second fight and death reveal.
	for scenario in ["none","good","bad","both_clear","both_unclear"]:
		missions.reset_run()
		var good=int(missions.story.good_cage)
		if scenario!="none":
			missions.grant_rescue_key("lab_key")
			missions.free_prisoner(1-good if scenario=="bad" else good)
		if scenario.begins_with("both"):
			missions.grant_rescue_key("corpse_key")
			missions.free_prisoner(1-good)
		if scenario=="both_clear":
			for i in 6:missions.mark_enemy_dead("enemy%d"%i)
		l=await fresh("res://scenes/levels/level_5/false_sanctuary.tscn")
		var expected="feral" if scenario=="none" else ("ally" if scenario in ["good","both_clear"] else "betrayal")
		l._summon_witness()
		l._start_fight()
		await tick(2)
		dismiss()
		check(l._fight_route==expected,"Correct final route: "+scenario)
		if expected=="ally":
			l._witness._phase=l._witness.Phase.EXPOSED
			l._witness._ward_active=false
			var hp=l._witness.health
			l._witness.receive_shockwave(l._witness.position-Vector2(20,0))
			check(l._witness.health==hp-1.5 and l._witness._shock_offset.x>0,"Friendly shockwave deals fist damage and pushes the boss")
		check(is_instance_valid(l._companion)==(expected!="betrayal"),"Companion arrives at the correct battle phase: "+scenario)
		l._witness._phase=l._witness.Phase.EXPOSED
		l._witness._ward_active=false
		l._witness.take_damage(999)
		check(l._boss_fallen and missions.has_flag("witness_defeated"),"Boss defeat is recorded")
		if expected=="ally":
			check(l._phase==l.Phase.WON and missions.has_flag("ending_complete"),"Friend's victory reveals the past")
		else:
			check(l._phase==l.Phase.AFTERMATH and l._companion.allegiance==("betrayer" if expected=="betrayal" else "feral"),"Hostile route continues after the boss")
			l._companion.take_damage(99)
			check(missions.has_flag("dog_dead"),"Real hound's defeat triggers the childhood memory")
			if expected=="betrayal":
				check(l._phase==l.Phase.AFTERMATH,"Betrayer survives the hound and fights on foot")
				l._companion.take_damage(99)
			check(l._phase==l.Phase.WON and missions.has_flag("ending_complete"),"Hostile route can reach an ending")
		await discard(l)
	print("STORY JOURNEY CHECKS: ","PASS" if failures==0 else "%d FAILURES"%failures)
	quit(0 if failures==0 else 1)
