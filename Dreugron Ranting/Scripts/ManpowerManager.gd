extends Node

signal manpower_changed(current: float, maximum: float)
signal manpower_depleted

@export var max_manpower: float = 1000.0
var current_manpower: float = 1000.0

func _ready() -> void:
	current_manpower = max_manpower

func can_afford(amount: float) -> bool:
	return current_manpower >= amount

func spend(amount: float) -> bool:
	if not can_afford(amount):
		return false
	current_manpower -= amount
	manpower_changed.emit(current_manpower, max_manpower)
	
	if current_manpower <= 0.0:
		manpower_depleted.emit()
	return true
