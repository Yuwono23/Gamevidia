class_name DeploymentManager
extends Node2D

signal unit_deployed(unit: Node2D, data: UnitData)
signal deployment_failed(data: UnitData, reason: String)
signal deployment_queued(data: UnitData)
signal queue_changed(queue: Array[UnitData])

@export var spawn_point: Node2D
@export var unit_container: Node2D
@export var defense_lines: Array[DefenseLine] = []

var _cooldowns: Dictionary = {}
var _queue: Array[UnitData] = []

func _ready() -> void:
	for line in defense_lines:
		if line != null:
			line.occupancy_changed.connect(_on_line_occupancy_changed)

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

# --- queue API ---

func get_queue() -> Array[UnitData]:
	return _queue.duplicate()

func queue_size() -> int:
	return _queue.size()

func count_queued(data: UnitData) -> int:
	var n := 0
	for d in _queue:
		if d == data:
			n += 1
	return n

func clear_queue() -> void:
	if _queue.is_empty():
		return
	var refund := 0.0
	for data in _queue:
		refund += data.cost
	EnergyManager.add_energy(refund)
	_queue.clear()
	queue_changed.emit(_queue.duplicate())

func cancel_queued_at(index: int) -> void:
	if index < 0 or index >= _queue.size():
		return
	var data := _queue[index]
	EnergyManager.add_energy(data.cost)
	_queue.remove_at(index)
	queue_changed.emit(_queue.duplicate())

# --- deployment ---

func try_deploy(data: UnitData) -> bool:
	if data == null or data.unit_scene == null:
		push_error("try_deploy: UnitData or unit_scene missing")
		return false
	if is_on_cooldown(data):
		deployment_failed.emit(data, "on_cooldown")
		return false

	# --- NEW: Manpower Threshold Check ---
	if ManpowerManager.current_manpower < data.required_manpower_threshold:
		deployment_failed.emit(data, "locked_out")
		return false

	var line := line_for_unit(data)
	if line == null:
		push_error("No defense line configured for role: %s" % data.role)
		deployment_failed.emit(data, "no_line")
		return false
	if not line.has_free_slot():
		_queue.append(data)
		queue_changed.emit(_queue.duplicate())
		deployment_queued.emit(data)
		return true
		
	if not EnergyManager.spend(data.cost):
		deployment_failed.emit(data, "not_enough_energy")
		return false
		
	# --- NEW: Spend Manpower ---
	if not ManpowerManager.spend(data.manpower_cost):
		# Refund energy if manpower fails (shouldn't happen if threshold is set right, but safe)
		EnergyManager.add_energy(data.cost)
		deployment_failed.emit(data, "not_enough_manpower")
		return false

	_cooldowns[data] = data.cooldown
	_spawn_unit(data, line)
	return true

func _spawn_unit(data: UnitData, line: DefenseLine) -> void:
	_cooldowns[data] = data.cooldown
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

	unit_deployed.emit(unit, data)

# --- queue processing ---

func _on_line_occupancy_changed(_occupied: int, _capacity: int) -> void:
	# Deferred so we don't recurse when _spawn_unit reserves a slot.
	_process_queue.call_deferred()

func _process_queue() -> void:
	if _queue.is_empty():
		return
	var remaining: Array[UnitData] = []
	var deployed := 0
	for data in _queue:
		var line := line_for_unit(data)
		if line != null and line.has_free_slot():
			_spawn_unit(data, line)
			deployed += 1
		else:
			remaining.append(data)
	if deployed > 0:
		_queue = remaining
		queue_changed.emit(_queue.duplicate())
