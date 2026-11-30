extends Node2D

@export var damagePerVolley: float = 40.0
@export var hitRadiusX: float = 135.0
@export var hitRadiusY: float = 70.0
@export var totalVolleys: int = 4
@export var volleyInterval: float = 0.35
@export var arrowsPerVolleyVisual: int = 8

var volleyCount: int = 0
var timer: float = 0.0

func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		triggerVolley()
		volleyCount += 1
		timer = volleyInterval
		if volleyCount >= totalVolleys:
			queue_free()

func triggerVolley() -> void:
	spawnFallingArrowsVisual()

	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy):
			var dx: float = abs(enemy.global_position.x - global_position.x)
			var dy: float = abs(enemy.global_position.y - global_position.y)
			if dx <= hitRadiusX and dy <= hitRadiusY:
				enemy.takeDamage(damagePerVolley)

func spawnFallingArrowsVisual() -> void:
	for i in range(arrowsPerVolleyVisual):
		var arrowRect: ColorRect = ColorRect.new()
		arrowRect.size = Vector2(6, 36)
		arrowRect.color = Color(1.0, 0.9, 0.3, 0.95)
		arrowRect.rotation = deg_to_rad(15.0)
		add_child(arrowRect)

		var targetOffset: Vector2 = Vector2(
			randf_range(-hitRadiusX * 0.85, hitRadiusX * 0.85),
			randf_range(-hitRadiusY * 0.85, hitRadiusY * 0.85)
		)
		var startOffset: Vector2 = targetOffset + Vector2(-120.0, -520.0)
		arrowRect.position = startOffset

		var tween: Tween = create_tween()
		tween.tween_property(arrowRect, "position", targetOffset, 0.22)
		tween.tween_callback(arrowRect.queue_free)
