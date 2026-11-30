class_name HomingProjectile
extends ProjectileBase

## How fast the projectile can turn toward its target. Higher = tighter tracking.
## 4.0 ~= lazy arrow, 12.0 ~= magic missile. Radians per second.
@export var turn_speed: float = 8.0

## If the target dies before impact, miss (queue_free) or keep flying straight?
@export var lose_target_on_death: bool = true

var _target: Node2D = null

func _on_launch(target: Node2D) -> void:
	_target = target

func _on_step(delta: float) -> void:
	if not is_instance_valid(_target):
		if lose_target_on_death:
			_on_miss()
			queue_free()
			return
		_move(delta)
		return

	var to_target := _target.global_position - global_position
	if to_target.length_squared() > 1.0:
		var desired := to_target.normalized()
		var t := clampf(turn_speed * delta, 0.0, 1.0)
		_direction = _direction.lerp(desired, t).normalized()
		if rotate_to_direction:
			rotation = _direction.angle()
	_move(delta)
