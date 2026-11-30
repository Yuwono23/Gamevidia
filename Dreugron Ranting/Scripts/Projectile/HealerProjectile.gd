class_name HealingProjectile
extends HomingProjectile

func _apply_hit(target: Node) -> void:
	if target.has_method("heal"):
		target.heal(damage)
	hit.emit(target, damage)
	_on_hit(target)
	queue_free()
