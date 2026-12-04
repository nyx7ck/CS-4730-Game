# Run: godot --headless --fixed-fps 60 --path . --script res://tests/level3_test.gd
# Behavioral checks for exit access, exploration, combat and restart.
extends SceneTree

var failures := 0
var packed: PackedScene

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func tick(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func fresh(combat := true):
	var level = packed.instantiate()
	root.add_child(level)
	current_scene = level
	level.player.ai_active = true
	if not combat:
		for enemy in get_nodes_in_group("cave_enemies"):
			enemy.set_physics_process(false)
	return level

func discard(level: Node) -> void:
	current_scene = null
	level.queue_free()
	await process_frame

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func run() -> void:
	packed = load("res://level_3.tscn")
	var easy = fresh()
	check(easy.player.get_node("AnimatedSprite2D").sprite_frames.resource_path == "res://assets/characters/bram/bram_frames.tres", "Cave uses Bram's animations")
	check(easy.get_node("CaveTint").color == Color.BLACK, "Uncollected flashlight leaves the rest of the cave black")
	check(easy.get_node("Player/PersonalLight").enabled, "Personal light starts enabled")
	check(is_equal_approx(easy.get_node("Player/PersonalLight").texture_scale, 0.42), "Personal visibility is limited to roughly 40 pixels")
	check(easy.get_node("Player/PersonalLight").get_parent() == easy.player, "Personal light follows the player")
	check(easy.get_node("Sign").position == Vector2(392, 396), "Sign is at the marked ground position")
	check(easy.get_node("Sign/Label").text == "", "Sign has no placeholder content")
	check(easy.get_node("Flashlight").position.x < easy.player.position.x and easy.player.position.x < easy.get_node("Door").position.x, "Flashlight is opposite the exit")
	check(easy.get_node("Door").position == Vector2(752, 200), "Door moved to the marked high right platform")
	easy.player.ai_dir = 1
	for i in 400:
		await tick(1)
		if not is_instance_valid(easy) or easy.player.position.x >= 730:
			break
	check(is_instance_valid(easy) and not easy.finished, "Ground route reaches the foot of the new exit ascent")
	if is_instance_valid(easy):
		var exit_heights := [356.0, 308.0, 260.0]
		for step in 4:
			easy.player.ai_dir = 1 if step % 2 == 0 else -1
			easy.player.ai_jump = true
			await tick(42)
			easy.player.ai_jump = false
			easy.player.ai_dir = 0
			await tick(3)
			if step < 3:
				check(absf(easy.player.position.y - exit_heights[step]) < 2, "Exit step %s is reachable with one normal jump" % step)
	check(is_instance_valid(easy) and easy.finished, "Four normal jumps reach the relocated door without combat")
	if is_instance_valid(easy):
		check(easy.health > 0 and not easy.has_flashlight and easy.get_node("HiddenCache").state == 0, "Exit requires neither flashlight nor secret treasure")
		print("PASS: easy exit route, HP remaining=", easy.health)
		await discard(easy)
	else:
		await discard(current_scene)

	for approach_x in [518.0, 526.0, 534.0]:
		var shelf = fresh(false)
		shelf.player.position = Vector2(approach_x, 228)
		await tick(3)
		shelf.player.ai_dir = 1
		shelf.player.ai_jump = true
		await tick(42)
		shelf.player.ai_jump = false
		shelf.player.ai_dir = 0
		await tick(3)
		check(absf(shelf.player.position.y - 180) < 2 and shelf.player.is_on_floor(), "Lowered shelf is reachable with a normal jump from x=%s" % approach_x)
		shelf.player.ai_dir = 1
		for i in 180:
			await tick(1)
			if shelf.finished:
				break
		check(shelf.finished, "Walking off the lowered shelf reaches the door without another jump")
		await discard(shelf)
	var clearance = fresh(false)
	clearance.player.position = Vector2(532, 228)
	clearance.player.ai_dir = 1
	for i in 120:
		await tick(1)
		if clearance.player.position.x >= 632:
			break
	check(clearance.player.position.x >= 632 and absf(clearance.player.position.y - 228) < 2, "Player can walk beneath the lowered shelf without getting stuck")
	await discard(clearance)
	print("PASS: lowered shelf jump, underside clearance and onward door route")

	var lamp = fresh(false)
	lamp.player.ai_dir = -1
	for i in 160:
		await tick(1)
		if lamp.has_flashlight:
			break
	lamp.player.ai_dir = 0
	check(lamp.has_flashlight and lamp.flashlight_on and not lamp.has_node("Flashlight"), "Walking left collects and equips flashlight")
	check(lamp.get_node("CaveTint").color == lamp.LIT_CAVE_COLOR, "Pickup immediately illuminates the entire map")
	check(not lamp.get_node("Player/PersonalLight").enabled, "Full-map lighting replaces the personal light")
	await tick(2)
	var beam: Node2D = lamp.get_node("Player/FlashlightBeam")
	var bram_sprite: AnimatedSprite2D = lamp.player.get_node("AnimatedSprite2D")
	check(bram_sprite.animation == &"idle", "Bram idles when movement stops")
	check(beam.visible and beam.scale.x < 0.0, "Equipped flashlight follows Bram facing left")
	lamp.player.ai_dir = 1
	await tick(2)
	lamp.player.ai_dir = 0
	check(bram_sprite.animation == &"run", "Bram runs while moving on the ground")
	check(beam.scale.x > 0.0, "Equipped flashlight turns right with Bram")
	key(KEY_F, true)
	await tick(2)
	check(not lamp.flashlight_on, "F switches light off")
	check(lamp.get_node("CaveTint").color == Color.BLACK and lamp.get_node("Player/PersonalLight").enabled, "Switching off returns to local visibility")
	await tick(3)
	check(not lamp.flashlight_on, "Holding F does not toggle repeatedly")
	key(KEY_F, false)
	await tick(2)
	key(KEY_F, true)
	await tick(2)
	check(lamp.flashlight_on, "Second F press switches light back on")
	check(lamp.get_node("CaveTint").color == lamp.LIT_CAVE_COLOR, "Switching back on illuminates the full map")
	key(KEY_F, false)
	print("PASS: flashlight detour, pickup and toggle")
	await discard(lamp)

	var climb = fresh(false)
	await tick(3)
	var heights := [356.0, 308.0, 260.0, 212.0, 164.0]
	for i in 5:
		climb.player.ai_dir = -1 if i % 2 == 0 else 1
		climb.player.ai_jump = true
		await tick(42)
		climb.player.ai_jump = false
		climb.player.ai_dir = 0
		await tick(3)
		check(absf(climb.player.position.y - heights[i]) < 2, "Optional ascent step %s reachable with normal jump" % i)
	climb.player.ai_dir = -1
	for i in 60:
		if climb.player.position.x <= 160:
			break
		await tick(1)
	climb.player.ai_jump = true
	await tick(42)
	climb.player.ai_jump = false
	climb.player.ai_dir = 0
	await tick(3)
	check(absf(climb.player.position.y - 116) < 2, "High corpse platform is reachable")
	var cache = climb.get_node("HiddenCache")
	check(climb.player.position.distance_to(cache.position) < 38, "Climb ends within interaction range")
	check(cache.state == 0 and not cache.get_node("Chest").visible, "Corpse initially conceals the chest")
	var coins_before: int = climb.coins
	key(KEY_E, true)
	await tick(2)
	check(cache.state == 1 and cache.get_node("Chest").visible, "E investigates corpse and reveals chest")
	await tick(5)
	check(cache.state == 1, "Holding E cannot skip reveal stage")
	key(KEY_E, false)
	await tick(2)
	key(KEY_E, true)
	await tick(2)
	check(cache.state == 2 and climb.coins == coins_before + 25, "Second E opens treasure and awards coins once")
	key(KEY_E, false)
	cache.interact()
	check(climb.coins == coins_before + 25, "Opened treasure cannot be farmed")
	print("PASS: reachable high corpse, concealed chest and two-stage interaction")
	await discard(climb)

	var patrol = fresh()
	var bounds := {}
	for e in get_nodes_in_group("cave_enemies"):
		bounds[e.name] = [e.position.x, e.position.x]
	for i in 180:
		await tick(1)
		for e in get_nodes_in_group("cave_enemies"):
			bounds[e.name][0] = minf(bounds[e.name][0], e.position.x)
			bounds[e.name][1] = maxf(bounds[e.name][1], e.position.x)
			check(e.position.y < 430, "Ground enemies do not walk off their platforms")
	for e in get_nodes_in_group("cave_enemies"):
		check(bounds[e.name][1] - bounds[e.name][0] > 8, "Enemy patrol moves: %s" % e.name)
	print("PASS: six enemy patrols, including goblins, boars and bats")
	await discard(patrol)

	for target in ["CaveRaider", "WildBoar", "Bat1"]:
		var stomp = fresh(false)
		var enemy = stomp.get_node(target)
		enemy.speed = 0
		enemy.patrol_distance = 0
		enemy.set_physics_process(true)
		stomp.player.position = enemy.position + Vector2(0, -42)
		stomp.player.velocity.y = 130
		for i in 30:
			await tick(1)
			if not is_instance_valid(enemy) or not enemy.alive:
				break
		check(not is_instance_valid(enemy) or not enemy.alive, "Stomp defeats %s" % target)
		check(stomp.health == 3 and stomp.coins >= 3, "Stomp rewards player without damage: %s" % target)
		await discard(stomp)
	print("PASS: stomp attacks for each enemy species")

	var retreat = fresh(false)
	var approaching = retreat.get_node("WildBoar")
	approaching.direction = -1
	approaching.set_physics_process(true)
	retreat.player.position = approaching.position + Vector2(-42, -6)
	retreat.player.ai_dir = 1
	await tick(12)  # A short reaction delay after the animal enters the light.
	retreat.player.ai_dir = -1
	await tick(45)
	check(retreat.health == 3, "Reduced visibility still allows reaction and escape from an approaching boar")
	print("PASS: short-range warning and retreat")
	await discard(retreat)

	var hurt = fresh(false)
	var boar = hurt.get_node("WildBoar")
	boar.speed = 0
	boar.set_physics_process(true)
	hurt.player.position = Vector2(boar.position.x, 404)
	hurt.player.set_physics_process(false)
	await tick(5)
	check(hurt.health == 2, "Hostile contact deals one damage")
	await tick(20)
	check(hurt.health == 2, "Invulnerability prevents per-frame damage")
	hurt.health = 1
	hurt.invulnerable = 0
	hurt.take_damage()
	await tick(3)
	check(not is_instance_valid(hurt), "Lethal damage reloads the level")
	check(current_scene.health == 3 and not current_scene.has_flashlight and current_scene.get_node("HiddenCache").state == 0, "Restart restores health, pickup and treasure")
	check(current_scene.get_node("CaveTint").color == Color.BLACK and current_scene.get_node("Player/PersonalLight").enabled, "Restart restores initial darkness")
	print("PASS: contact damage, immunity and full restart")
	print("CHECKS COMPLETE: ", failures, " failures")
	quit(1 if failures else 0)
