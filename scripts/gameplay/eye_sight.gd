extends Node2D
## Warm landmark light. Halos sit behind items; only small stars cross them.
const DETECTION_RADIUS := 420.0
const FADE_DISTANCE := 70.0
const GOLD := Color(1.0, 0.73, 0.16)
const PALE_GOLD := Color(1.0, 0.95, 0.65)
var clock := 0.0
var highlighted: Array[Node2D] = []
var _beacons: Dictionary = {}
var _radial: GradientTexture2D
var _unshaded: CanvasItemMaterial

func _ready() -> void:
	z_index = 20
	_unshaded = CanvasItemMaterial.new()
	_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = _unshaded
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.22,0.55,0.8,1.0])
	gradient.colors = PackedColorArray([Color(1,1,1,1),Color(1,1,1,0.78),Color(1,1,1,0.3),Color(1,1,1,0.07),Color(1,1,1,0)])
	_radial = GradientTexture2D.new()
	_radial.width = 256
	_radial.height = 256
	_radial.gradient = gradient
	_radial.fill = GradientTexture2D.FILL_RADIAL
	_radial.fill_from = Vector2(0.5,0.5)
	_radial.fill_to = Vector2(1,0.5)

func _make_beacon() -> Dictionary:
	var halo := Sprite2D.new()
	halo.texture = _radial
	halo.material = _unshaded
	halo.z_as_relative = false
	halo.z_index = -4
	add_child(halo)
	var light := PointLight2D.new()
	light.texture = _radial
	light.color = Color(1.0,0.84,0.43)
	light.shadow_enabled = false
	add_child(light)
	return {"halo": halo,"light": light}

func _process(delta: float) -> void:
	clock += delta
	highlighted.clear()
	var player := get_parent().get_node_or_null("Player") as Node2D
	var enabled := RunMissions.has_flag("watchful_eye") and player!=null
	var live_ids: Array[int] = []
	for target in get_tree().get_nodes_in_group("eye_targets"):
		if not target is Node2D or target.is_queued_for_deletion(): continue
		var id := target.get_instance_id()
		live_ids.append(id)
		if not _beacons.has(id): _beacons[id] = _make_beacon()
		var beacon: Dictionary = _beacons[id]
		var world: Vector2 = target.global_position+target.get_meta("eye_offset",Vector2.ZERO)
		var distance := player.global_position.distance_to(world) if player!=null else INF
		var active: bool = enabled and not target.get_meta("eye_done",false) and distance<DETECTION_RADIUS
		active = active and (target.is_visible_in_tree() or target.get_meta("eye_hidden_ok",false))
		beacon.halo.visible = active
		beacon.light.enabled = active
		if not active: continue
		highlighted.append(target)
		var strength := lerpf(0.45,1.0,clampf((DETECTION_RADIUS-distance)/FADE_DISTANCE,0,1))
		var pulse := 0.88+0.12*sin(clock*3.0+float(id%31))
		var half: Vector2 = target.get_meta("eye_half_size",Vector2(18,16))
		var radius := half+Vector2(38,38)
		var p := to_local(world)
		beacon.halo.position = p
		beacon.halo.scale = radius*2.0/256.0
		beacon.halo.self_modulate = Color(GOLD,0.27*pulse*strength)
		beacon.light.position = p
		beacon.light.texture_scale = maxf(radius.x,radius.y)*2.0/256.0
		# Actual lighting makes the hidden item legible in the black cave.
		var tint := get_parent().get_node_or_null("CaveTint") as CanvasModulate
		var dark := tint!=null and tint.color.get_luminance()<0.1
		beacon.light.energy = (1.15 if dark else 0.40)*pulse*strength
	for id in _beacons.keys():
		if id not in live_ids:
			_beacons[id].halo.queue_free()
			_beacons[id].light.queue_free()
			_beacons.erase(id)
	queue_redraw()

func _draw() -> void:
	for target in highlighted:
		if not is_instance_valid(target): continue
		var p := to_local(target.global_position+target.get_meta("eye_offset",Vector2.ZERO))
		var half: Vector2 = target.get_meta("eye_half_size",Vector2(18,16))
		for i in 7:
			var phase := clock*0.55+i*TAU/7+float(target.get_instance_id()%23)
			var q := p+Vector2(cos(phase),sin(phase))*(half+Vector2(9,9))
			var alpha := 0.45+0.55*pow(0.5+0.5*sin(clock*4.2+i*2.3),3)
			var size := 2.5+alpha*2.0
			draw_line(q-Vector2(size,0),q+Vector2(size,0),Color(GOLD,alpha),1.0)
			draw_line(q-Vector2(0,size),q+Vector2(0,size),Color(GOLD,alpha),1.0)
			draw_circle(q,0.8,Color(PALE_GOLD,alpha))
