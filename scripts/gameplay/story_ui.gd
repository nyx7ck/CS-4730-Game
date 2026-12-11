extends CanvasLayer
## English dialogue, choices, journey menu and the single relic slot.
signal dialogue_closed
var panel: PanelContainer
var name_label: Label
var text_label: RichTextLabel
var next_label: Label
var options: VBoxContainer
var queue: Array[Dictionary] = []
var current: Dictionary = {}
var line_index := 0
var active := false
var was_paused := false
var reveal := 0.0
var icon: Control
var quiet_mode := "--no-story-dialogue" in OS.get_cmdline_user_args()
var cinematic_mode := false
var _stick_vertical_held: Dictionary = {}

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(func(device: int, _connected: bool): _stick_vertical_held.erase(device))
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	panel = PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 18
	panel.offset_right = -18
	panel.offset_top = -120
	panel.offset_bottom = -12
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color("111c39f5")
	style.border_color = Color("bcab7f")
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel",style)
	var box := VBoxContainer.new()
	panel.add_child(box)
	name_label = Label.new()
	name_label.add_theme_color_override("font_color",Color("f6d993"))
	name_label.add_theme_font_size_override("font_size",13)
	box.add_child(name_label)
	text_label = RichTextLabel.new()
	text_label.fit_content = true
	text_label.custom_minimum_size.y = 36
	text_label.add_theme_font_size_override("normal_font_size",12)
	box.add_child(text_label)
	options = VBoxContainer.new()
	box.add_child(options)
	next_label = Label.new()
	next_label.text = "E / Space  Continue"
	next_label.add_theme_font_size_override("font_size",9)
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(next_label)
	panel.hide()
	icon = Control.new()
	icon.set_script(preload("res://scripts/gameplay/relic_icon.gd"))
	root.add_child(icon)
	icon.position = Vector2(16,12)
	icon.size = Vector2(34,26)
	icon.tooltip_text = "Watchful Eye\nNearby secrets shimmer in its gaze."

func speak(speaker: String, lines: Array, choices: Array = []) -> void:
	if quiet_mode: return
	queue.append({"speaker": speaker,"lines": lines,"choices": choices})
	if not active:
		_open_next.call_deferred()

func once(id: String,speaker: String,lines: Array) -> void:
	if RunMissions.has_flag(id):
		return
	RunMissions.set_flag(id)
	speak(speaker,lines)

func _open_next() -> void:
	if active or queue.is_empty():
		return
	was_paused = get_tree().paused
	get_tree().paused = true
	active = true
	current = queue.pop_front()
	line_index = 0
	_position_dialogue()
	panel.show()
	_show_line()

func _position_dialogue() -> void:
	var scene := get_tree().current_scene
	var player: Node2D
	if scene:
		player = scene.get_node_or_null("Player") as Node2D
		if player==null: player=scene.get_node_or_null("BramPlayer") as Node2D
	var near_bottom := player!=null and player.get_global_transform_with_canvas().origin.y>get_viewport().get_visible_rect().size.y*0.68
	if near_bottom:
		panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		panel.offset_top=12
		panel.offset_bottom=120
		panel.grow_vertical=Control.GROW_DIRECTION_END
	else:
		panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		panel.offset_top=-120
		panel.offset_bottom=-12
		panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	panel.offset_left=18
	panel.offset_right=-18

func _show_line() -> void:
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	name_label.text = current.speaker
	text_label.text = str(current.lines[line_index])
	reveal = 0
	text_label.visible_characters = 0
	next_label.show()
	_position_dialogue.call_deferred()

func advance() -> void:
	if not active:
		return
	if text_label.visible_characters < text_label.get_total_character_count():
		text_label.visible_characters = text_label.get_total_character_count()
		reveal = text_label.visible_characters
		return
	if line_index+1 < current.lines.size():
		line_index += 1
		_show_line()
	elif not current.choices.is_empty():
		if options.get_child_count() > 0:
			return
		next_label.hide()
		for choice in current.choices:
			var button := Button.new()
			button.text = choice.text
			button.add_theme_font_size_override("font_size",11)
			options.add_child(button)
			button.pressed.connect(func():
				close_dialogue()
				choice.action.call_deferred())
		(options.get_child(0) as Button).grab_focus()
	else:
		close_dialogue()

func close_dialogue() -> void:
	if not active:
		return
	active = false
	panel.hide()
	get_tree().paused = was_paused
	dialogue_closed.emit()
	if not queue.is_empty():
		_open_next.call_deferred()

func _process(delta: float) -> void:
	icon.visible = RunMissions.has_flag("watchful_eye") and not active
	if active:
		next_label.text = "X / Y  Continue" if not Input.get_connected_joypads().is_empty() else "E / Space  Continue"
		reveal += delta*42
		text_label.visible_characters = int(reveal)

func _input(event: InputEvent) -> void:
	# Held sticks send many motion events. Filter repeated vertical gestures so
	# neither upward jump/advance nor downward interaction can skip dialogue.
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_RIGHT_Y:
		var direction := 0
		if event.axis_value > InputMap.action_get_deadzone("interact"): direction = 1
		elif event.axis_value < -InputMap.action_get_deadzone("jump"): direction = -1
		var held := int(_stick_vertical_held.get(event.device, 0))
		_stick_vertical_held[event.device] = direction
		if direction != 0 and direction == held:
			get_viewport().set_input_as_handled()
			return
	if cinematic_mode: return
	if active and (event.is_action_pressed("interact") or event.is_action_pressed("jump")):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner()
		if options.get_child_count()>0 and focused is Button and focused.get_parent()==options:
			focused.pressed.emit()
		else:
			advance()
	elif not active and event.is_action_pressed("ui_cancel"):
		var scene := get_tree().current_scene
		var level_menu := scene.get_node_or_null("HUD/LevelMenu") if scene else null
		if level_menu is Control and level_menu.visible:
			return # Let the sanctuary close its own destination menu first.
		get_viewport().set_input_as_handled()
		journey_menu()

func _unhandled_input(event: InputEvent) -> void:
	# Native buttons accept digital pad buttons, but not stick motion. Give the
	# downward interaction gesture the same confirmation behavior when focused.
	if cinematic_mode or active or not event is InputEventJoypadMotion: return
	if event.is_action_pressed("interact"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and focused.is_visible_in_tree() and not focused.disabled:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()

func journey_menu() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	speak("Journey",["Your progress is kept until you close the game."],[
		{"text": "Return to the game", "action": func(): pass},
		{"text": "New game", "action": confirm_new_game},
	])

func confirm_new_game() -> void:
	speak("New journey",["Start over? This clears your current journey and reshuffles the prisoners."],[
		{"text": "Keep my journey", "action": func(): pass},
		{"text": "Start a new game", "action": func():
			queue.clear()
			var popup := get_node_or_null("/root/AchievementPopup")
			if popup:
				popup._pending.clear()
				popup.get_node("Overlay").hide()
			get_tree().paused = false
			var travel = preload("res://scripts/gameplay/level_travel.gd")
			travel._arrival_scene = ""
			travel._arrival_passage = &""
			RunMissions.reset_run()
			get_tree().change_scene_to_file("res://scenes/tutorial/tutorial.tscn")},
	])

func enter_level(level: Node,number: int) -> void:
	RunMissions.discover_level(number)
	var ui := level.get_node_or_null("UI")
	if ui:
		for name in ["Stats","Message","Health"]:
			var label := ui.get_node_or_null(name)
			if label: label.hide()
	var sight := Node2D.new()
	sight.set_script(preload("res://scripts/gameplay/eye_sight.gd"))
	level.add_child(sight)

func target(node: Node2D,offset := Vector2.ZERO,half_size := Vector2(18,16)) -> void:
	node.add_to_group("eye_targets")
	node.set_meta("eye_offset",offset)
	node.set_meta("eye_half_size",half_size)
