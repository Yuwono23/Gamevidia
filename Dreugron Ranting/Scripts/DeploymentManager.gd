class_name DeploymentManager
extends Node2D

signal unit_deployed(unit: Node2D, data: UnitData)
signal deployment_failed(data: UnitData, reason: String)

@export var spawn_point: Node2D
@export var unit_container: Node2D
@export var defense_lines: Array[DefenseLine] = []

var _cooldowns: Dictionary = {}

func _process(delta: float) -> void:
	for key in _cooldowns.keys():
		_cooldowns[key] = maxf(_cooldowns[key] - delta, 0.0)

func is_on_cooldown(data: UnitData) -> bool:
	return cooldown_remaining(data) > 0.0

func cooldown_remaining(data: UnitData) -> float:
	return _cooldowns.get(data, 0.0)

func cooldown_fraction(data: UnitData) -> float:
	if data == null or data.cooldown <= 0.0:
		return 0.0
	return cooldown_remaining(data) / data.cooldown

func line_for_unit(data: UnitData) -> DefenseLine:
	if data == null:
		return null
	for line in defense_lines:
		if line != null and line.role == data.role:
			return line
	return null

func try_deploy(data: UnitData) -> bool:
	if data == null or data.unit_scene == null:
		push_error("try_deploy: UnitData or unit_scene missing")
		return false
	if is_on_cooldown(data):
		deployment_failed.emit(data, "on_cooldown")
		return false

	var line := line_for_unit(data)
	if line == null:
		push_error("No defense line configured for role: %s" % data.role)
		deployment_failed.emit(data, "no_line")
		return false
	if not line.has_free_slot():
		deployment_failed.emit(data, "line_full")
		return false
	if not EnergyManager.spend(data.cost):
		deployment_failed.emit(data, "not_enough_energy")
		return false

	var unit := data.unit_scene.instantiate()
	var target_parent: Node = unit_container if unit_container != null else get_parent()
	target_parent.add_child(unit)

	if spawn_point != null and unit is Node2D:
		unit.global_position = spawn_point.global_position

	if unit is UnitBase:
		var slot := line.reserve_slot(unit)
		unit.setup(line, slot, line.slot_position(slot, data.hold_offset), data)
	else:
		push_warning("Deployed unit is not a UnitBase: %s" % unit)

	_cooldowns[data] = data.cooldown
	unit_deployed.emit(unit, data)
	return true
