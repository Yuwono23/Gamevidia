class_name HealerUnit
extends CombatUnit

func _ready() -> void:
	# Override the default enemy group so we scan our own team
	enemy_group = &"player_units"
	super._ready()

# Override the attack to heal instead of damage
func _attack(target: Node2D) -> void:
	_flash_heal()
	
	if projectile_scene == null:
		# Instant heal (Melee/Cleric style)
		if is_instance_valid(target) and target.has_method("heal"):
			target.heal(damage)
		return
		
	# Ranged heal (Priest shooting an orb)
	var p := projectile_scene.instantiate()
	get_parent().add_child(p)
	
	var fire_pos := global_position
	if muzzle_marker != null and is_instance_valid(muzzle_marker):
		fire_pos = muzzle_marker.global_position
		
	p.global_position = fire_pos
	if p.has_method("launch"):
		p.launch(target, damage)

# Override targeting to only pick INJURED allies
func _find_target(search_range: float = -1.0) -> Node2D:
	var range := search_range if search_range > 0.0 else attack_range
	var best: Node2D = null
	var lowest_hp_ratio := 1.0  # We want the most injured ally (lowest ratio)
	
	for n in get_tree().get_nodes_in_group(enemy_group):
		if not (n is Node2D) or not ("current_health" in n) or not ("max_health" in n):
			continue
			
		# Don't heal full-health allies
		if n.current_health >= n.max_health:
			continue
			
		var dx := absf(n.global_position.x - global_position.x)
		if dx > range:
			continue
			
		# Calculate percentage of health remaining
		var hp_ratio: float = n.current_health / n.max_health
		if hp_ratio < lowest_hp_ratio:
			lowest_hp_ratio = hp_ratio
			best = n
			
	return best

# Flash green instead of yellow
func _flash_heal() -> void:
	modulate = Color(0.5, 1.5, 0.5)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
