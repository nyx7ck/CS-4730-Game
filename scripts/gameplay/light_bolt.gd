extends Node2D
## Shared flashlight projectile. Swept rays prevent tunnelling through targets.
const SPEED := 310.0
const LIFETIME := 1.2
var direction := 1.0
var damage := 1.0
var weapon_id := 2
var pistol_round := false
var shooter: CharacterBody2D
var age := 0.0
var spent := false

func _ready() -> void:
	add_to_group("player_projectiles")
	add_to_group("pistol_rounds" if pistol_round else "light_bolts")
	if pistol_round: return
	z_index = 4
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("fff0ab"), Color(1, 0.71, 0.2, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 48
	texture.height = 48
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var light := PointLight2D.new()
	light.texture = texture
	light.color = Color("ffdc83")
	light.energy = 1.4
	add_child(light)

func _physics_process(delta: float) -> void:
	if spent: return
	age += delta
	var end := global_position + Vector2(direction * SPEED * delta, 0)
	var nearest: Dictionary = {}
	# World/cave bodies and arena hurtboxes use different physics layers.
	for areas in [false, true]:
		var query := PhysicsRayQueryParameters2D.create(global_position, end, 4 if areas else 3)
		query.collide_with_areas = areas
		query.collide_with_bodies = not areas
		# At close range the muzzle can already be inside a hostile hurtbox.
		query.hit_from_inside = true
		if is_instance_valid(shooter): query.exclude = [shooter.get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and (nearest.is_empty() or global_position.distance_squared_to(hit.position) < global_position.distance_squared_to(nearest.position)):
			nearest = hit
	if not nearest.is_empty():
		global_position = nearest.position
		spent = true
		if nearest.collider.has_method("take_damage"):
			if nearest.collider.has_method("receive_weapon_hit"):
				nearest.collider.receive_weapon_hit(damage, weapon_id)
			else:
				nearest.collider.take_damage(damage)
		queue_free()
	else:
		global_position = end
	if age >= LIFETIME: queue_free()
	queue_redraw()

func _draw() -> void:
	if pistol_round:
		draw_line(Vector2(-direction*7,0),Vector2(direction*2,0),Color("fff0bd"),2,true)
		return
	draw_line(Vector2(-direction * 11, 0), Vector2.ZERO, Color(1, 0.71, 0.24, 0.45), 4, true)
	draw_circle(Vector2.ZERO, 6, Color(1, 0.72, 0.22, 0.22))
	draw_circle(Vector2.ZERO, 3, Color("ffe39b"))
	draw_circle(Vector2(direction, -0.5), 1.5, Color("fffceb"))
