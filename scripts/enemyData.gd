class_name EnemyData
extends Resource

@export var enemyName: String = "Goblin Penyerang"
@export var enemyColor: Color = Color.CRIMSON
@export var visualSize: Vector2 = Vector2(48, 72)
@export var maxHp: float = 100.0
@export var moveSpeed: float = 85.0
@export var attackDamage: float = 15.0
@export var attackRange: float = 55.0
@export var attackCooldown: float = 1.1
@export var isRanged: bool = false
@export var projectileScene: PackedScene
