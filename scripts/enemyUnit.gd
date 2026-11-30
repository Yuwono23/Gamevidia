extends Node2D

signal enemyDied(enemyNode: Node2D)

@export var data: EnemyData
@export var showHitboxDebug: bool = true

var currentHp: float = 100.0
var current_health: float:
	get:
		return currentHp

var attackTimer: float = 0.0
var playerCastleNode: Node2D = null
var castleStopOffsetX: float = 85.0
var defaultColor: Color = Color.CRIMSON
var isOneHitMode: bool = false
var isDying: bool = false

@onready var visualRect: ColorRect = $visualRect
@onready var hitboxDebugOutline: ReferenceRect = $hitboxDebugOutline
@onready var hitShape: CollisionShape2D = $hitArea/hitShape
@onready var hpBar: ProgressBar = $hpBar

func _ready() -> void:
	add_to_group("enemies")
	castleStopOffsetX = randf_range(75.0, 115.0)
	hitboxDebugOutline.visible = showHitboxDebug

	if data:
		currentHp = data.maxHp
		defaultColor = data.enemyColor

		visualRect.visible = true
		visualRect.color = defaultColor
		visualRect.size = data.visualSize
		visualRect.position = Vector2(-data.visualSize.x * 0.5, -data.visualSize.y)

		hitboxDebugOutline.size = data.visualSize
		hitboxDebugOutline.position = Vector2(-data.visualSize.x * 0.5, -data.visualSize.y)

		if is_instance_valid(hitShape):
			var rectShape: RectangleShape2D = RectangleShape2D.new()
			rectShape.size = data.visualSize
			hitShape.shape = rectShape
			hitShape.position = Vector2(0.0, -data.visualSize.y * 0.5)

		hpBar.position = Vector2(-26.0, -data.visualSize.y - 12.0)
		hpBar.max_value = data.maxHp
		hpBar.value = currentHp

func _process(delta: float) -> void:
	if not data or isDying or currentHp <= 0.0:
		return

	attackTimer = max(0.0, attackTimer - delta)
	var targetUnit: Node2D = findBestPlayerUnit()

	if is_instance_valid(targetUnit):
		var dx: float = abs(targetUnit.global_position.x - global_position.x)
		var dy: float = abs(targetUnit.global_position.y - global_position.y)
		var yTolerance: float = 110.0 if data.isRanged else 32.0

		if dx <= data.attackRange and dy <= yTolerance:
			if attackTimer <= 0.0:
				performAttack(targetUnit)
				attackTimer = data.attackCooldown
		else:
			var desiredPos: Vector2 = Vector2(
				targetUnit.global_position.x + (data.attackRange * 0.8),
				targetUnit.global_position.y
			)
			var moveDir: Vector2 = (desiredPos - global_position).normalized()
			global_position += moveDir * data.moveSpeed * delta

	elif is_instance_valid(playerCastleNode):
		var effectiveStopOffset: float = max(castleStopOffsetX, data.attackRange * 0.9) if data.isRanged else castleStopOffsetX
		var stopX: float = playerCastleNode.global_position.x + effectiveStopOffset

		if global_position.x <= stopX:
			if attackTimer <= 0.0:
				performAttack(playerCastleNode)
				attackTimer = data.attackCooldown
		else:
			global_position.x -= data.moveSpeed * delta

func performAttack(target: Node2D) -> void:
	if not is_instance_valid(target):
		return

	if data.isRanged and data.projectileScene:
		var projectile: Node2D = data.projectileScene.instantiate()
		get_parent().add_child(projectile)
		projectile.global_position = global_position + Vector2(-15.0, -data.visualSize.y * 0.55)
		var hitOffset: Vector2 = Vector2(45.0, -90.0) if target == playerCastleNode else Vector2(0.0, -32.0)
		projectile.setup(target, hitOffset, data.attackDamage)
	else:
		if target.has_method("take_damage"):
			target.take_damage(data.attackDamage)
		elif target.has_method("takeDamage"):
			target.takeDamage(data.attackDamage)

func findBestPlayerUnit() -> Node2D:
	var units: Array[Node] = get_tree().get_nodes_in_group("player_units")
	if units.is_empty():
		units = get_tree().get_nodes_in_group("playerUnits")

	var bestUnit: Node2D = null
	var bestScore: float = INF
	var detectRangeX: float = max(240.0, data.attackRange + 120.0)

	for unit in units:
		if not is_instance_valid(unit):
			continue
		if unit.get("current_health") != null and unit.current_health <= 0.0:
			continue
		var dx: float = global_position.x - unit.global_position.x
		if dx < -35.0 or dx > detectRangeX:
			continue
		var dy: float = abs(unit.global_position.y - global_position.y)
		var score: float = (dy * 2.5) + abs(dx)
		if score < bestScore:
			bestScore = score
			bestUnit = unit

	return bestUnit

func getCenterPosition() -> Vector2:
	var halfHeight: float = (data.visualSize.y * 0.5) if data else 36.0
	return global_position + Vector2(0.0, -halfHeight)

func isPointInsideHitbox(worldPoint: Vector2) -> bool:
	if isDying or not data:
		return false
	var rectPos: Vector2 = global_position + Vector2(-data.visualSize.x * 0.5, -data.visualSize.y)
	var bodyRect: Rect2 = Rect2(rectPos, data.visualSize)
	return bodyRect.has_point(worldPoint)

func setOneHitMode() -> void:
	if isDying or currentHp <= 0.0:
		return
	isOneHitMode = true
	currentHp = 1.0
	hpBar.value = 1.0
	defaultColor = Color(0.85, 0.85, 0.45, 1.0)
	visualRect.color = defaultColor

func take_damage(amount: float) -> void:
	takeDamage(amount)

func takeDamage(amount: float) -> void:
	if isDying or currentHp <= 0.0:
		return

	if isOneHitMode:
		currentHp = 0.0
	else:
		currentHp -= amount

	hpBar.value = max(0.0, currentHp)
	playHitFlash()

	if currentHp <= 0.0:
		die()

func die() -> void:
	isDying = true
	remove_from_group("enemies")
	hpBar.visible = false
	hitboxDebugOutline.visible = false

	if is_instance_valid(hitShape):
		hitShape.set_deferred("disabled", true)

	enemyDied.emit(self)
	queue_free()

func playHitFlash() -> void:
	visualRect.color = Color.WHITE
	await get_tree().create_timer(0.07).timeout
	if is_instance_valid(visualRect) and not isDying:
		visualRect.color = defaultColor
