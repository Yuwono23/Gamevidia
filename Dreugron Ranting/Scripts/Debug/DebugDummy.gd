class_name DebugDummy
extends Node2D

@export var max_health: float = 100.0
@export var move_speed: float = 40.0
@export var move_direction: Vector2 = Vector2.LEFT
@export var stop_at_x: float = -1.0
@export var auto_stop_at_frontline: bool = true
@export var stop_range: float = 45.0
@export var attack_damage: float = 10.0
@export var attack_interval: float = 1.0
@export var attack_range: float = 45.0
@export var health_bar_offset: Vector2 = Vector2(0, -40)

var current_health: float
var current_speed_multiplier: float = 1.0
var _health_bar: UnitHealthBar
var _attack_cooldown: float = 0.0
var _base_color: Color = Color(1, 1, 1)

func _ready() -> void:
	add_to_group(&"enemies")
	current_health = max_health
	_health_bar = UnitHealthBar.new()
	_health_bar.position = health_bar_offset
	add_child(_health_bar)
	_update_health_bar()

func _process(delta: float) -> void:
	if move_speed > 0.0 and not _should_stop():
		var actual_speed := move_speed * current_speed_multiplier
		global_position += move_direction.normalized() * actual_speed * delta
		
	if attack_damage > 0.0 and current_speed_multiplier >= 1.0: # Don't attack while frozen
		_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
		if _attack_cooldown == 0.0:
			var t := _find_target()
			if t != null:
				t.take_damage(attack_damage)
				_attack_cooldown = attack_interval
				_flash_attack()

func apply_slow(factor: float, duration: float) -> void:
	current_speed_multiplier = factor
	modulate = Color(0.5, 0.8, 1.0) # Tint blue
	
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self):
		current_speed_multiplier = 1.0
		modulate = _base_color

func _should_stop() -> bool:
	if stop_at_x >= 0.0 and global_position.x <= stop_at_x:
		return true
		
	if auto_stop_at_frontline:
		for n in get_tree().get_nodes_in_group(&"player_units"):
			# Explicitly cast to Node2D to satisfy the parser
			var u := n as Node2D
			if u == null:
				continue
				
			var dx := u.global_position.x - global_position.x
			if dx < 0.0 and absf(dx) <= stop_range:
				return true
	return false

func _find_target() -> Node:
	var best: Node = null
	var best_score := INF
	
	for n in get_tree().get_nodes_in_group(&"player_units"):
		# Explicitly cast to Node2D to satisfy the parser
		var u := n as Node2D
		if u == null or not u.has_method("take_damage"):
			continue
			
		var dx := absf(u.global_position.x - global_position.x)
		if dx > attack_range:
			continue
			
		var dy := absf(u.global_position.y - global_position.y)
		var score := dx + dy * 0.1
		
		if score < best_score:
			best_score = score
			best = u
	return best

func take_damage(amount: float) -> void:
	if current_health <= 0.0:
		return
	current_health = maxf(current_health - amount, 0.0)
	_update_health_bar()
	
	# Only flash red if not currently tinted blue
	if current_speed_multiplier >= 1.0:
		modulate = Color(1.6, 0.6, 0.6)
		var tween := create_tween()
		tween.tween_property(self, "modulate", Color.WHITE, 0.15)
		
	if current_health <= 0.0:
		queue_free()

func _flash_attack() -> void:
	modulate = Color(1.3, 1.3, 0.9)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.12)

func _update_health_bar() -> void:
	if _health_bar != null:
		_health_bar.set_fraction(current_health / maxf(max_health, 0.001))
