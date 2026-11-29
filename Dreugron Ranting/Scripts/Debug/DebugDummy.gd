class_name DebugDummy
extends Node2D

@export var max_health: float = 100.0
@export var move_speed: float = 40.0
@export var move_direction: Vector2 = Vector2.LEFT
@export var stop_at_x: float = -1.0
@export var auto_stop_in_melee: bool = true
@export var attack_damage: float = 10.0
@export var attack_interval: float = 1.0
@export var attack_range: float = 60.0
@export var health_bar_offset: Vector2 = Vector2(0, -40)

var current_health: float
var _health_bar: UnitHealthBar
var _attack_cooldown: float = 0.0

func _ready() -> void:
	add_to_group(&"enemies")
	current_health = max_health
	_health_bar = UnitHealthBar.new()
	_health_bar.position = health_bar_offset
	add_child(_health_bar)
	_update_health_bar()

func _process(delta: float) -> void:
	if move_speed > 0.0 and not _should_stop():
		global_position += move_direction.normalized() * move_speed * delta
	if attack_damage > 0.0:
		_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
		if _attack_cooldown == 0.0:
			var t := _find_target()
			if t != null:
				t.take_damage(attack_damage)
				_attack_cooldown = attack_interval

func _should_stop() -> bool:
	if stop_at_x >= 0.0 and global_position.x <= stop_at_x:
		return true
	if auto_stop_in_melee:
		for u in get_tree().get_nodes_in_group(&"player_units"):
			if u is Node2D and global_position.distance_to(u.global_position) <= attack_range:
				return true
	return false

func _find_target() -> Node:
	var best: Node = null
	var best_dist := attack_range
	for u in get_tree().get_nodes_in_group(&"player_units"):
		if not (u is Node2D):
			continue
		var d := global_position.distance_to(u.global_position)
		if d <= best_dist and u.has_method("take_damage"):
			best = u
			best_dist = d
	return best

func take_damage(amount: float) -> void:
	if current_health <= 0.0:
		return
	current_health = maxf(current_health - amount, 0.0)
	_update_health_bar()
	modulate = Color(1.6, 0.6, 0.6)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	if current_health <= 0.0:
		queue_free()

func _update_health_bar() -> void:
	if _health_bar != null:
		_health_bar.set_fraction(current_health / maxf(max_health, 0.001))
