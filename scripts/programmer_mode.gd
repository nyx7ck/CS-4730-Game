extends CanvasLayer

@onready var _toggle := Button.new()

var enabled: bool:
	get:
		return _toggle.button_pressed

func _ready() -> void:
	layer = 10
	_toggle.name = "ModeToggle"
	_toggle.toggle_mode = true
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.tooltip_text = "Become invincible in every level. Falls return you to safety."
	_toggle.add_theme_font_size_override("font_size", 11)
	add_child(_toggle)
	_toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_toggle.offset_left = -172
	_toggle.offset_top = 63
	_toggle.offset_right = -18
	_toggle.offset_bottom = 85
	_toggle.toggled.connect(_update_text)
	_update_text(enabled)

func _update_text(is_enabled: bool) -> void:
	_toggle.text = "Programmer Mode [%s]" % ("On" if is_enabled else "Off")
