extends Control
## A black, endlessly rolling curtain call. Space or controller Y exits.
signal exit_requested
const DEVELOPERS := ["Haolin Chen", "Eddie Xiao", "ChatGPT 6.1 sol"]
const SCROLL_SPEED := 28.0
const LOOP_SPACING := 420.0
const BLOCK_HEIGHT := 260.0
var scroll_y := 380.0

func _ready() -> void:
	get_tree().root.content_scale_size = Vector2i(640,360)
	StoryUI.cinematic_mode = true
	StoryUI.hide()
	ProgrammerMode.hide()
	get_node("/root/AchievementPopup").hide()
	scroll_y = get_viewport_rect().size.y+20.0

func _process(delta: float) -> void:
	scroll_y -= SCROLL_SPEED*delta
	while scroll_y+BLOCK_HEIGHT < 0:
		scroll_y += LOOP_SPACING
	queue_redraw()

func _draw() -> void:
	var viewport := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,viewport),Color.BLACK)
	for copy in 2:
		var y := scroll_y+copy*LOOP_SPACING
		_centered("Developers",y,14,Color("d8c59c"))
		for i in DEVELOPERS.size():
			_centered(DEVELOPERS[i],y+49+i*34,20,Color("f5f1e8"))
		_centered("Music · CC BY 4.0", y+179, 14, Color("d8c59c"))
		_centered("Laboratory X11 — Tsorthan Grove", y+211, 16, Color("f5f1e8"))
		_centered("One-eyed Maestro — Kevin MacLeod", y+238, 16, Color("f5f1e8"))
	draw_rect(Rect2(0,viewport.y-34,viewport.x,34),Color.BLACK)
	_centered("Y  Exit game" if not Input.get_connected_joypads().is_empty() else "SPACE  Exit game",viewport.y-15,10,Color("a9a4a0"))

func _centered(text: String,y: float,font_size: int,color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(font,Vector2((get_viewport_rect().size.x-width)/2,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var space: bool = event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_SPACE or event.keycode==KEY_SPACE)
	var controller_y: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y
	if space or controller_y:
		exit_requested.emit()
		get_tree().quit()
