extends Node2D

signal castleDestroyed
signal castleDamaged(currentHp: float, maxHp: float)

@export var maxHp: float = 1000.0
var currentHp: float = 1000.0

@onready var hpBar: ProgressBar = $hpBar
@onready var hpLabel: Label = $hpLabel
@onready var castleVisual: ColorRect = $castleVisual

var defaultColor: Color = Color.SLATE_GRAY

func _ready() -> void:
	currentHp = maxHp
	defaultColor = castleVisual.color
	hpBar.max_value = maxHp
	hpBar.value = currentHp
	updateHpLabel()

func takeDamage(amount: float) -> void:
	if currentHp <= 0.0:
		return

	currentHp = max(0.0, currentHp - amount)
	hpBar.value = currentHp
	updateHpLabel()
	castleDamaged.emit(currentHp, maxHp)
	playHitFlash()

	if currentHp <= 0.0:
		castleDestroyed.emit()

func updateHpLabel() -> void:
	hpLabel.text = "%d / %d" % [int(currentHp), int(maxHp)]

func playHitFlash() -> void:
	castleVisual.color = Color.WHITE
	await get_tree().create_timer(0.08).timeout
	if is_instance_valid(castleVisual):
		castleVisual.color = defaultColor
