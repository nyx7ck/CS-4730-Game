extends Area2D
var clock := 0.0
func _ready() -> void:
	monitoring = false
	monitorable = false
	RunMissions.world_changed.connect(_sync_visibility)
	_sync_visibility()
func _sync_visibility() -> void:
	visible = not RunMissions.has_flag("seal_open")
func _process(delta: float) -> void:
	clock += delta
	visible = not RunMissions.has_flag("seal_open")
	queue_redraw()
func _draw() -> void:
	var c := Vector2(0,-3)
	draw_circle(c,28,Color(0.43,0.8,1.0,0.10))
	for i in 3:
		var r := 26.0+i*2+sin(clock*2+i)*1.0
		draw_arc(c,r,0,TAU,64,Color(0.65,0.9,1,0.45-i*0.10),1,true)
	for i in 8:
		var p := c+Vector2.from_angle(clock*0.4+i*TAU/8)*28
		draw_circle(p,1,Color("dcf6ff"))
