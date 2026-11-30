class_name FrostBolt
extends StraightProjectile

@export var slow_factor: float = 0.4  # 0.4 means 40% of normal speed
@export var slow_duration: float = 3.0
@export var frost_color: Color = Color(0.5, 0.8, 1.0)

func _apply_hit(target: Node) -> void:
	# 1. Deal damage
	if target.has_method("take_damage"):
		target.take_damage(damage)
	
	# 2. Apply Slow
	if target.has_method("apply_slow"):
		target.apply_slow(slow_factor, slow_duration)
	else:
		# Only warn once per session to avoid console spam
		if not Engine.has_meta("frost_warning_shown"):
			Engine.set_meta("frost_warning_shown", true)
			push_warning("FrostBolt: Target lacks apply_slow() method!")
			
	# 3. Spawn a quick visual effect
	_spawn_impact_visual(global_position)
	
	hit.emit(target, damage)
	_on_hit(target)
	queue_free()

func _spawn_impact_visual(pos: Vector2) -> void:
	var visual := Node2D.new()
	get_parent().add_child(visual)
	visual.global_position = pos
	visual.z_index = 10
	
	var poly := Polygon2D.new()
	poly.color = frost_color
	visual.add_child(poly)
	
	# A small diamond shape
	poly.polygon = PackedVector2Array([
		Vector2(0, -15), Vector2(15, 0), Vector2(0, 15), Vector2(-15, 0)
	])
	
	var tween := visual.create_tween()
	tween.tween_property(poly, "scale", Vector2(1.5, 1.5), 0.15)
	tween.parallel().tween_property(poly, "modulate:a", 0.0, 0.2)
	tween.tween_callback(visual.queue_free)
