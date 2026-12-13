extends Node2D

const LevelTravel = preload("res://scripts/gameplay/level_travel.gd")

var caught := false
var finished := false
var message_time := 0.0
var sparkle_time := 0.0
var escape_timer := 0.0
@onready var player: CharacterBody2D = $Player

func _ready() -> void:
	LevelTravel.enter_platformer_level(get_tree(), 4, self)
	StoryUI.enter_level(self,4)
	var cam: Camera2D = $Player/Camera2D
	cam.zoom = Vector2.ONE
	cam.offset = Vector2.ZERO
	cam.position_smoothing_enabled = false
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 800
	cam.limit_bottom = 480
	var dogs := get_tree().get_nodes_in_group("warhounds")
	for i in dogs.size():
		dogs[i].is_real = i==int(RunMissions.story.real_runner)
		if dogs[i].is_real: StoryUI.target(dogs[i],Vector2(0,-5),Vector2(28,20))
		if RunMissions.has_flag("dog_caught") or RunMissions.has_flag("dog_dead"):
			dogs[i].visible = false
			dogs[i].set_physics_process(false)
	caught = RunMissions.has_flag("dog_caught")
	StoryUI.once("park_arrival","Bram",["Four shapes. One heartbeat.","Those eyes... it looks dizzy. It is searching for someone it knows."])
	$Exit.body_entered.connect(_on_exit_entered)

func say(value: String, duration := 2.5) -> void:
	$UI/Message.text = value
	message_time = duration

func reset_player(cause: RunMissions.Death) -> void:
	if finished:
		return
	player.position = Vector2(68,436)
	player.velocity = Vector2.ZERO
	if not ProgrammerMode.enabled:
		RunMissions.record_death(cause)
		GameAudio.play_effect(GameAudio.DEATH)
	say("Watch the stunt hazards! The warhounds are immune.")

func attempt_catch() -> void:
	if caught or finished or escape_timer>0:
		return
	var nearest: CharacterBody2D = null
	var distance := 34.0
	for dog in get_tree().get_nodes_in_group("warhounds"):
		if not dog.visible:
			continue
		var candidate: float = player.position.distance_to(dog.position)
		if candidate < distance:
			distance = candidate
			nearest = dog
	if nearest == null:
		say("Get close to a warhound, then press E.",1.4)
	elif nearest.is_real:
		nearest.capture()
		if RunMissions.story.freed.is_empty():
			escape_timer = 2.0
			StoryUI.once("dog_scent","Bram",["Easy... it's me. Isn't it?", "It cannot place my scent. Its eyes keep searching past me."])
			return
		caught = true
		RunMissions.set_flag("dog_caught")
		nearest.set_meta("eye_done",true)
		for dog in get_tree().get_nodes_in_group("warhounds"):
			if dog != nearest:
				dog.visible = false
				dog.set_physics_process(false)
		StoryUI.speak("Bram",["It presses its nose against the scent on my sleeve.","It trusts that scent... even if it cannot remember mine."])
		$Exit/Sprite2D.modulate = Color(1.1,1.1,1.0)
	else:
		nearest.dismiss_clone()
		say("A clone! Keep chasing.",1.8)

func _on_exit_entered(body: Node2D) -> void:
	if body != player or finished:
		return
	finished = true
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	say("Level 4 Complete!", 2.0)
	LevelTravel.return_to_sanctuary_after_clear(self)

func _physics_process(delta: float) -> void:
	if escape_timer>0:
		escape_timer -= delta
		if escape_timer<=0:
			for dog in get_tree().get_nodes_in_group("warhounds"):
				if dog.is_real: dog.captured = false
			StoryUI.once("dog_escape","Bram",["It slipped away. It does not recognize me.","Perhaps one of the prisoners could help."])
	if Input.is_action_just_pressed("restart_playtest"):
		get_tree().reload_current_scene()
		return
	if player.position.y > 510:
		reset_player(RunMissions.Death.FALL)
	message_time = maxf(0.0,message_time-delta)
	if message_time <= 0.0:
		$UI/Message.text = "Real warhound caught! Head to the exit." if caught else "Find the real warhound.  E = catch  |  R = restart"
	sparkle_time += delta
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		attempt_catch()

func _draw() -> void:
	# Animated bulbs on the actual catwalk fascia, below the walking surface.
	for deck in [Vector3(32,256,208),Vector3(288,448,208),Vector3(640,784,208),Vector3(160,288,352),Vector3(512,752,400)]:
		for x in range(int(deck.x)+6,int(deck.y),16):
			var pulse := 0.7 + 0.3 * sin(sparkle_time * 3.0 + x * 0.18)
			draw_rect(Rect2(x,deck.z+10,3,2),Color(1.0,0.89,0.63,pulse))
