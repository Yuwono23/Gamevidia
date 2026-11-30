class_name AoeProjectile
extends StraightProjectile

@export var explosion_radius: float = 60.0
@export var explosion_color: Color = Color(1.0, 0.5, 0.0, 0.8)

func _apply_hit(target: Node) -> void:
	# We override the base hit completely to do splash damage.
	var impact_pos := global_position
	var targets_hit: Array[Node] = []
	
	# 1. Find all valid enemies in the radius
	for n in get_tree().get_nodes_in_group(target_group):
		if is_instance_valid(n) and n is Node2D:
			if impact_pos.distance_to(n.global_position) <= explosion_radius:
				targets_hit.append(n)
				
	# 2. Spawn the visual effect
	_spawn_explosion_visual(impact_pos)
	
	# 3. Deal damage to everyone caught in the blast
	for t in targets_hit:
		if t.has_method("take_damage"):
			t.take_damage(damage)
			
	hit.emit(target, damage)
	_on_hit(target)
	queue_free()

func _spawn_explosion_visual(pos: Vector2) -> void:
	var visual := Node2D.new()
	get_parent().add_child(visual)
	visual.global_position = pos
	visual.z_index = 10 # Draw above units
	
	var poly := Polygon2D.new()
	poly.color = explosion_color
	visual.add_child(poly)
	
	# Create a circle shape out of points
	var points := PackedVector2Array()
	for i in range(20):
		var angle := i * TAU / 20.0
		points.append(Vector2(cos(angle), sin(angle)) * explosion_radius)
	poly.polygon = points
	
	# Animate it expanding and fading out
	var tween := visual.create_tween()
	tween.tween_property(poly, "scale", Vector2(1.3, 1.3), 0.15)
	tween.parallel().tween_property(poly, "modulate:a", 0.0, 0.2)
	tween.tween_callback(visual.queue_free)
