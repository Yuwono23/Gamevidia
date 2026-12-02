class_name SaintessUnit
extends CombatUnit

@export var heal_radius: float = 150.0
@export var holy_color: Color = Color(0.4, 1.0, 0.4, 0.6)
## If true, the healing ring spawns on the injured ally. If false, it spawns on the Saintess.
@export var center_on_target: bool = true 

func _find_target(search_range: float = -1.0) -> Node2D:
	# The Saintess doesn't need a specific target, she just needs an anchor.
	# We still look for the most injured ally to serve as the center point.
	var range := search_range if search_range > 0.0 else heal_radius
	var best: Node2D = null
	var lowest_hp_ratio := 1.0
	
	for n in get_tree().get_nodes_in_group(&"player_units"):
		if not (n is Node2D) or not ("current_health" in n) or not ("max_health" in n):
			continue
			
		if n.current_health >= n.max_health:
			continue
			
		var dx := absf(n.global_position.x - global_position.x)
		if dx <= range:
			var hp_ratio: float = n.current_health / n.max_health
			if hp_ratio < lowest_hp_ratio:
				lowest_hp_ratio = hp_ratio
				best = n
				
	return best

func _attack(target: Node2D) -> void:
	_flash_heal()
	
	# Determine the center of the healing explosion
	var center_pos := global_position
	if center_on_target and is_instance_valid(target):
		center_pos = target.global_position
	
	_spawn_holy_visual(center_pos)
	
	# Heal everyone inside the radius of the center_pos
	for n in get_tree().get_nodes_in_group(&"player_units"):
		if not (n is Node2D) or not n.has_method("heal"):
			continue
			
		# Check distance from the CENTER, not the Saintess
		if center_pos.distance_to(n.global_position) <= heal_radius:
			if "current_health" in n and "max_health" in n and n.current_health < n.max_health:
				n.heal(damage)

func _flash_heal() -> void:
	modulate = Color(0.5, 1.5, 0.5)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.3)

func _spawn_holy_visual(pos: Vector2) -> void:
	var visual := Node2D.new()
	get_parent().add_child(visual)
	visual.global_position = pos
	visual.z_index = 5
	
	var poly := Polygon2D.new()
	poly.color = holy_color
	visual.add_child(poly)
	
	# Create a circle shape
	var points := PackedVector2Array()
	for i in range(32):
		var angle := i * TAU / 32.0
		points.append(Vector2(cos(angle), sin(angle)) * heal_radius)
	poly.polygon = points
	
	# Start small and expand outward while fading
	poly.scale = Vector2(0.1, 0.1)
	var tween := visual.create_tween()
	tween.tween_property(poly, "scale", Vector2(1.0, 1.0), 0.3)
	tween.parallel().tween_property(poly, "modulate:a", 0.0, 0.3)
	tween.tween_callback(visual.queue_free)
