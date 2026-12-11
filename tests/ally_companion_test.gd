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
func fresh(good: int, manual := true) -> Node:
	state.reset_run()
	state.story.good_cage = good
	state.story.freed = [good]
	var room := load(ARENA).instantiate() as Node
	root.add_child(room)
	current_scene = room
	room.set_process(false)
	room._player.set_physics_process(false)
	room._summon_witness()
	if not manual: room._fight_powers = 0
	room._start_fight()
	room._witness.set_physics_process(not manual)
	room._companion.set_physics_process(not manual)
	return room
func dispose(room: Node) -> void:
	room.queue_free()
	await process_frame
func finish_wave(ally: Node) -> void:
	for frame in 40: ally._advance_wave(1.0/60)
func attack_opening(room: Node) -> void:
	room._witness._phase = room._witness.Phase.EXPOSED
	room._witness._elapsed = 0
	room._companion.timer = 0
	room._companion._physics_process(1.0/60)
	finish_wave(room._companion)
func run() -> void:
	state = root.get_node("RunMissions")
	root.get_node("StoryUI").quiet_mode = true
	for good in [0,1]:
		var room = fresh(good)
		var ally = room._companion
		var boss = room._witness
		check(ally.prisoner_index == good,"The rescued friend retains the correct prisoner identity")
		var start: Vector2 = ally.position
		ally.timer = 0
		ally._physics_process(1.0/60)
		check(ally.waves_fired == 0 and ally.position == start,"Friend waits for an opening instead of teleporting randomly")
		boss._phase = boss.Phase.EXPOSED
		boss._elapsed = boss.OPEN_TIME[boss._tier]-0.1
		ally._physics_process(1.0/60)
		check(ally.waves_fired == 0,"Friend avoids starting a wave too late to connect")
		boss.position = Vector2(90,157)
		boss._elapsed = 0
		boss._ward_active = false
		ally._physics_process(1.0/60)
		check(ally.position == boss.position+Vector2(42,15),"Friend teleports next to the boss, even while it is airborne")
		check(ally.waves_fired == 1 and ally.warning == 0,"Teleport immediately launches the mounted shockwave")
		check(ally.timer >= 2.3 and ally.timer <= 3.1,"Friend uses the mounted enemy attack cadence")
		room._player.position = ally.position
		finish_wave(ally)
		check(boss.health == 28.5 and boss._shock_offset.x < 0,"Expanding wave deals 1.5 once and pushes the boss away")
		check(room._player.health == room._player.max_health,"Friendly ring never damages the player")
		boss.position = Vector2(550,267)
		ally.timer = 0
		ally._physics_process(1.0/60)
		check(ally.position == boss.position+Vector2(-42,15) and ally.facing == 1,"Next teleport follows the boss and faces it from the other side")
		finish_wave(ally)
		check(boss.health == 27,"The next directed attack connects reliably")
		boss.health = 30
		boss._ward_active = true
		attack_opening(room)
		check(boss.health == 30 and not boss._ward_active,"Friendly waves still break Ward without bypassing it")
		for wave in 20:
			attack_opening(room)
			check((boss.health == 0) == (wave == 19),"Twenty valid friendly waves defeat the Witness")
		check(room._phase == room.Phase.WON and state.has_flag("ending_complete"),"An allied finishing blow completes the normal story ending")
		await dispose(room)
	# Let the real boss and ally run: no forced openings or teleport triggers.
	var mode = root.get_node("ProgrammerMode")
	mode._toggle.button_pressed = true
	var room = fresh(0,false)
	await tick(900)
	check(room._companion.waves_fired >= 3 and room._witness.health <= 25.5,"Autonomous friend repeatedly hits actual boss openings")
	mode._toggle.button_pressed = false
	await dispose(room)
	# The hostile mounted sequence retains its warning and one-point player damage.
	state.reset_run()
	room = load(ARENA).instantiate()
	root.add_child(room)
	current_scene = room
	room._player.set_physics_process(false)
	room._player.position = Vector2(300,320)
	room._spawn_companion("betrayer")
	var enemy = room._companion
	enemy.set_physics_process(false)
	enemy.timer = 0
	enemy._physics_process(1.0/60)
	check(absf(enemy.position.x-300) <= 45 and enemy.position.y == 302 and enemy.warning == 0.85,"Hostile rider still teleports near the player with its warning")
	for frame in 100:
		enemy._physics_process(1.0/60)
	check(enemy.waves_fired == 1 and room._player.health == room._player.max_health-1,"Hostile mounted attack still deals one point")
	await dispose(room)
	print("ALLY COMPANION CHECKS: ","PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
