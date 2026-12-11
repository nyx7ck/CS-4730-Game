extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var state = root.get_node("RunMissions")
	var room = load("res://scenes/levels/level_5/false_sanctuary.tscn").instantiate()
	var valid_triples := [
		[state.Tunnel.SERVICE_BREACH, state.Tunnel.RESCUE_DOOR, state.Tunnel.CAVE_SEAM],
		[state.Tunnel.SERVICE_BREACH, state.Tunnel.RESCUE_DOOR, state.Tunnel.LAVA_SHAFT],
		[state.Tunnel.SERVICE_BREACH, state.Tunnel.LAB_CHUTE, state.Tunnel.CAVE_SEAM],
		[state.Tunnel.SERVICE_BREACH, state.Tunnel.LAB_CHUTE, state.Tunnel.LAVA_SHAFT],
	]
	var completions := [0]
	state.mission_completed.connect(func(mission: int):
		if mission == state.Mission.SECRET_TUNNELS: completions[0] += 1)
	# Exhaust all 32 discovery subsets in both orders, checking each prefix too.
	for subset in 32:
		for backwards in [false, true]:
			state.reset_run()
			state.set_flag("witness_defeated") # Suppress modal popups in this logic test.
			completions[0] = 0
			var discovered: Array[int] = []
			var order := range(5)
			if backwards: order.reverse()
			for tunnel in order:
				if (subset & (1 << tunnel)) == 0: continue
				discovered.append(tunnel)
				state.discover_tunnel(tunnel)
				state.discover_tunnel(tunnel) # Return trips cannot add progress or rewards.
				var expected := false
				for triple in valid_triples:
					if discovered.has(triple[0]) and discovered.has(triple[1]) and discovered.has(triple[2]):
						expected = true
				check(state.is_complete(state.Mission.SECRET_TUNNELS) == expected,
					"Only a valid three-route combination completes Diagonals: %s" % str(discovered))
				check(completions[0] == int(expected), "Each run awards the tunnel mission once")
				check(((room._selected_powers() & room.Witness.Power.REFRACTION) == 0) == expected,
					"The next Witness summon removes Diagonals exactly when route groups are complete")
	state.reset_run()
	check(not state.is_complete(state.Mission.SECRET_TUNNELS), "A new run restores the route objective")
	room.free()
	print("DIAGONALS ROUTE CHECKS: ", "PASS" if failures == 0 else "%d FAILURES" % failures)
	quit(0 if failures == 0 else 1)
