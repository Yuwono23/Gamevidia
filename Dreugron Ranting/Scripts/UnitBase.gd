class_name UnitBase
extends Node2D

signal reached_hold_position
signal health_changed(current: float, maximum: float)
signal died(unit: UnitBase)

@export var move_speed: float = 70.0
@export var arrival_epsilon: float = 2.0
@export var health_bar_offset: Vector2 = Vector2(0, -40)
@export var hide_health_bar: bool = false
@export var hide_health_bar_when_full: bool = true

var hold_position: Vector2 = Vector2.ZERO
var slot_index: int = -1
var defense_line: DefenseLine = null
var is_holding: bool = false
var data: UnitData = null
var max_health: float = 100.0
var current_health: float = 100.0

var _health_bar: UnitHealthBar = null

func _ready() -> void:
	add_to_group(&"player_units")
	_setup_health_bar()

func _setup_health_bar() -> void:
	if hide_health_bar:
		return
	_health_bar = UnitHealthBar.new()
	_health_bar.position = health_bar_offset
	_health_bar.hide_when_full = hide_health_bar_when_full
	add_child(_health_bar)
	_update_health_bar()

func _update_health_bar() -> void:
	if _health_bar != null:
		_health_bar.set_fraction(current_health / maxf(max_health, 0.001))

func setup(line: DefenseLine, slot: int, target: Vector2, unit_data: UnitData) -> void:
	defense_line = line
	slot_index = slot
	hold_position = target
	data = unit_data
	if data != null:
		max_health = data.max_health
		current_health = max_health
		_update_health_bar()
		health_changed.emit(current_health, max_health)

func _process(delta: float) -> void:
	if is_holding:
		return
	var to_target := hold_position - global_position
	if to_target.length() <= arrival_epsilon:
		global_position = hold_position
		_start_holding()
		return
	global_position += to_target.normalized() * move_speed * delta

func _start_holding() -> void:
	is_holding = true
	_on_hold()
	reached_hold_position.emit()

func _on_hold() -> void:
	pass

func take_damage(amount: float) -> void:
	if current_health <= 0.0:
		return
	current_health = maxf(current_health - amount, 0.0)
	health_changed.emit(current_health, max_health)
	_update_health_bar()
	if current_health <= 0.0:
		die()
		return
	_flash_damage()

func heal(amount: float) -> void:
	if current_health <= 0.0:
		return
	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)
	_update_health_bar()

func _flash_damage() -> void:
	modulate = Color(1.6, 0.6, 0.6)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)

func die() -> void:
	if defense_line != null and slot_index >= 0:
		defense_line.release_slot(slot_index)
		slot_index = -1
	died.emit(self)
	queue_free()
