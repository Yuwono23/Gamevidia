class_name LobbingProjectile
extends ProjectileBase

@export var travel_time: float = 0.8
@export var arc_height: float = 150.0
@export var explosion_radius: float = 60.0
@export var explosion_color: Color = Color(1.0, 0.5, 0.0, 0.8)

var _start_pos: Vector2
var _target_pos: Vector2
var _elapsed: float = 0.0
var _has_landed: bool = false

func launch(target: Node2D, dmg: float) -> void:
	damage = dmg
	_start_pos = global_position
	_elapsed = 0.0
	_has_landed = false
	
	if target != null and is_instance_valid(target):
		_target_pos = target.global_position
	else:
		_target_pos = global_position + Vector2(100, 0) # fallback if target died

	_face_direction(_target_pos - _start_pos)

func _process(delta: float) -> void:
	# We override base _process completely so we don't use linear movement.
	if _has_landed or is_queued_for_deletion():
		return
		
	_elapsed += delta
	var t = clampf(_elapsed / travel_time, 0.0, 1.0)
	
	if t >= 1.0:
		global_position = _target_pos
		_land()
		return
		
	# Linear interpolation for the ground position (X/Y)
	var ground_pos = _start_pos.lerp(_target_pos, t)
	
	# Sine wave for the height arc. Subtracting Y moves it UP on screen.
	var height_offset = sin(t * PI) * arc_height
	global_position = ground_pos - Vector2(0, height_offset)

func _land() -> void:
	_has_landed = true
	var targets_hit: Array[Node] = []
	
	# Find targets at the landing spot
	for n in get_tree().get_nodes_in_group(target_group):
		if is_instance_valid(n) and n is Node2D:
			if _target_pos.distance_to(n.global_position) <= explosion_radius:
				targets_hit.append(n)
				
	_spawn_explosion_visual(_target_pos)
	
	for t in targets_hit:
		if t.has_method("take_damage"):
			t.take_damage(damage)
			
	hit.emit(null, damage)
	_on_hit(null)
	queue_free()

func _spawn_explosion_visual(pos: Vector2) -> void:
	var visual := Node2D.new()
	get_parent().add_child(visual)
	visual.global_position = pos
	visual.z_index = 10
	
	var poly := Polygon2D.new()
	poly.color = explosion_color
	visual.add_child(poly)
	
	var points := PackedVector2Array()
	for i in range(20):
		var angle := i * TAU / 20.0
		points.append(Vector2(cos(angle), sin(angle)) * explosion_radius)
	poly.polygon = points
	
	var tween := visual.create_tween()
	tween.tween_property(poly, "scale", Vector2(1.3, 1.3), 0.15)
	tween.parallel().tween_property(poly, "modulate:a", 0.0, 0.2)
	tween.tween_callback(visual.queue_free)
