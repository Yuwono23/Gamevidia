extends Node2D

var targetNode: Node2D = null
var targetPos: Vector2 = Vector2.ZERO
var damage: float = 12.0
var speed: float = 520.0

func setup(target: Node2D, hitOffset: Vector2, projectileDamage: float) -> void:
	targetNode = target
	damage = projectileDamage
	if is_instance_valid(targetNode):
		targetPos = targetNode.global_position + hitOffset

func _process(delta: float) -> void:
	if is_instance_valid(targetNode):
		var offset: Vector2 = Vector2(45.0, -90.0) if targetNode.name == "playerCastle" else Vector2(0.0, -32.0)
		targetPos = targetNode.global_position + offset

	var direction: Vector2 = (targetPos - global_position).normalized()
	rotation = direction.angle()
	global_position += direction * speed * delta

	if global_position.distance_to(targetPos) <= 18.0:
		if is_instance_valid(targetNode):
			if targetNode.has_method("take_damage"):
				targetNode.take_damage(damage)
			elif targetNode.has_method("takeDamage"):
				targetNode.takeDamage(damage)
		queue_free()
