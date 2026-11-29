class_name ProjectileBase
extends Node2D

signal hit(target: Node, damage: float)

@export var speed: float = 500.0
@export var max_lifetime: float = 3.0
@export var hit_radius: float = 10.0
@export var target_group: StringName = &"enemies"
@export var rotate_to_direction: bool = true

var damage: float = 0.0
var _time_alive: float = 0.0
var _prev_position: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT

func launch(target: Node2D, dmg: float) -> void:
	damage = dmg
	_time_alive = 0.0
	_prev_position = global_position
	if target != null:
		var d := target.global_position - global_position
		if d.length_squared() > 0.001:
			_face_direction(d)
	_on_launch(target)

func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	_time_alive += delta
	if _time_alive >= max_lifetime:
		_on_miss()
		queue_free()
		return
	_prev_position = global_position
	_on_step(delta)
	_check_hits()

func _check_hits() -> void:
	for n in get_tree().get_nodes_in_group(target_group):
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		if _segment_distance(_prev_position, global_position, n.global_position) <= hit_radius:
			_apply_hit(n)
			return

func _apply_hit(target: Node) -> void:
	if target.has_method("take_damage"):
		target.take_damage(damage)
	hit.emit(target, damage)
	_on_hit(target)
	queue_free()

func _face_direction(dir: Vector2) -> void:
	_direction = dir.normalized()
	if rotate_to_direction:
		rotation = _direction.angle()

func _move(delta: float) -> void:
	global_position += _direction * speed * delta

func _segment_distance(a: Vector2, b: Vector2, point: Vector2) -> float:
	var seg := b - a
	var len_sq := seg.length_squared()
	if len_sq == 0.0:
		return a.distance_to(point)
	var t := clampf((point - a).dot(seg) / len_sq, 0.0, 1.0)
	return (a + seg * t).distance_to(point)

# Override hooks.
func _on_launch(_target: Node2D) -> void: pass
func _on_step(_delta: float) -> void: pass
func _on_hit(_target: Node) -> void: pass
func _on_miss() -> void: pass
