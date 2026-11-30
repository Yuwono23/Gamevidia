class_name CombatUnit
extends UnitBase

enum TargetPriority {
	CLOSEST,
	LOWEST_HP,
	HIGHEST_HP,
	MOST_ADVANCED,
}

@export var attack_range: float = 45.0
@export var attack_interval: float = 1.0
@export var damage: float = 10.0
@export var projectile_scene: PackedScene
@export var enemy_group: StringName = &"enemies"
@export var y_tiebreak_weight: float = 0.1
@export var engage_while_walking: bool = true

# --- NEW: Muzzle Marker ---
@export_group("Projectile")
## Assign a Marker2D here to spawn projectiles from a specific point (e.g. a bow).
## If left empty, projectiles spawn from the unit's center.
@export var muzzle_marker: Node2D = null

@export_group("Targeting")
@export var target_priority: TargetPriority = TargetPriority.CLOSEST
@export var priority_base_x: float = 0.0

@export_group("Chase")
@export var can_chase: bool = false
@export var chase_range: float = 150.0
@export var show_chase_telegraph: bool = true

var current_chase_target: Node2D = null
var _cooldown: float = 0.0

const ChaseTelegraphScript := preload("res://Dreugron Ranting/Scripts/ChaseTelegraph.gd")

func _ready() -> void:
	super._ready()
	if can_chase and show_chase_telegraph:
		add_child(ChaseTelegraphScript.new())

func _on_hold() -> void:
	_cooldown = randf() * attack_interval

func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

	var search_range := maxf(attack_range, chase_range) if can_chase else attack_range
	var target := _find_target(search_range)

	if target != null:
		var dx := absf(target.global_position.x - global_position.x)
		var can_attack_now := dx <= attack_range and (is_holding or engage_while_walking)

		if can_attack_now:
			current_chase_target = target
			_try_attack(target)
			return

		if can_chase and dx > attack_range:
			var target_dist_from_hold := target.global_position.distance_to(hold_position)
			if target_dist_from_hold <= chase_range:
				if is_holding:
					is_holding = false
				current_chase_target = target
				_chase_step(target, delta)
				return

	current_chase_target = null
	if not is_holding:
		super._process(delta)

func _try_attack(target: Node2D) -> void:
	if _cooldown > 0.0:
		return
	_attack(target)
	_cooldown = attack_interval

func _chase_step(target: Node2D, delta: float) -> void:
	var dx := target.global_position.x - global_position.x
	if absf(dx) < 0.1:
		return

	var new_x := global_position.x + signf(dx) * move_speed * delta
	if signf(target.global_position.x - new_x) != signf(dx):
		new_x = target.global_position.x

	var new_pos := Vector2(new_x, global_position.y)

	var from_hold := new_pos - hold_position
	if from_hold.length() > chase_range:
		new_pos = hold_position + from_hold.normalized() * chase_range

	global_position = new_pos

func _find_target(search_range: float = -1.0) -> Node2D:
	var range := search_range if search_range > 0.0 else attack_range
	var best: Node2D = null
	var best_score := INF
	for n in get_tree().get_nodes_in_group(enemy_group):
		if not (n is Node2D) or not n.has_method("take_damage"):
			continue
		var dx := absf(n.global_position.x - global_position.x)
		if dx > range:
			continue
		var score := _target_score(n)
		if score < best_score:
			best_score = score
			best = n
	return best

func _closest_score(n: Node2D) -> float:
	var dx := absf(n.global_position.x - global_position.x)
	var dy := absf(n.global_position.y - global_position.y)
	return dx + dy * y_tiebreak_weight

func _target_score(n: Node2D) -> float:
	match target_priority:
		TargetPriority.CLOSEST:
			return _closest_score(n)
		TargetPriority.LOWEST_HP:
			if "current_health" in n:
				return n.current_health
			return 1e6 + _closest_score(n)
		TargetPriority.HIGHEST_HP:
			if "current_health" in n:
				return -n.current_health
			return 1e6 + _closest_score(n)
		TargetPriority.MOST_ADVANCED:
			return absf(n.global_position.x - priority_base_x)
	return _closest_score(n)

func _attack(target: Node2D) -> void:
	_flash_attack()
	if projectile_scene == null:
		if is_instance_valid(target) and target.has_method("take_damage"):
			target.take_damage(damage)
		return
		
	var p := projectile_scene.instantiate()
	get_parent().add_child(p)
	
	# --- NEW: Use the muzzle marker if assigned ---
	var fire_pos := global_position
	if muzzle_marker != null and is_instance_valid(muzzle_marker):
		fire_pos = muzzle_marker.global_position
		
	p.global_position = fire_pos
	# ----------------------------------------------
	
	if p.has_method("launch"):
		p.launch(target, damage)

func _flash_attack() -> void:
	modulate = Color(1.3, 1.3, 0.9)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.12)
