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
			
	# NEW: Listen to manpower changes to purge the queue if we cross a threshold
	ManpowerManager.manpower_changed.connect(_on_manpower_changed)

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

# --- Queue API ---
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
	for data in _queue:
		EnergyManager.add_energy(data.cost)
	_queue.clear()
	queue_changed.emit(_queue.duplicate())

func cancel_queued_at(index: int) -> void:
	if index < 0 or index >= _queue.size():
		return
	var data := _queue[index]
	EnergyManager.add_energy(data.cost)
	_queue.remove_at(index)
	queue_changed.emit(_queue.duplicate())

func cancel_last_queued(data: UnitData) -> bool:
	for i in range(_queue.size() - 1, -1, -1):
		if _queue[i] == data:
			cancel_queued_at(i)
			return true
	return false

# --- Deployment ---
func try_deploy(data: UnitData) -> bool:
	if data == null or data.unit_scene == null:
		push_error("try_deploy: UnitData or unit_scene missing")
		return false
		
	if is_on_cooldown(data):
		deployment_failed.emit(data, "on_cooldown")
		return false
		
	if ManpowerManager.current_manpower < data.required_manpower_threshold:
		deployment_failed.emit(data, "locked_out")
		return false

	var line := line_for_unit(data)
	if line == null:
		push_error("No defense line configured for role: %s" % data.role)
		deployment_failed.emit(data, "no_line")
		return false

	if not EnergyManager.spend(data.cost):
		deployment_failed.emit(data, "not_enough_energy")
		return false
		
	_cooldowns[data] = data.cooldown

	if not line.has_free_slot():
		_queue.append(data)
		queue_changed.emit(_queue.duplicate())
		deployment_queued.emit(data)
		return true

	_spawn_unit(data, line)
	return true

func _spawn_unit(data: UnitData, line: DefenseLine) -> void:
	# Spend manpower on spawn. This will emit manpower_changed!
	ManpowerManager.spend(data.manpower_cost)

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

# --- Queue processing ---
func _on_line_occupancy_changed(_occupied: int, _capacity: int) -> void:
	_process_queue.call_deferred()

func _process_queue() -> void:
	if _queue.is_empty():
		return
	var remaining: Array[UnitData] = []
	var deployed := 0
	for data in _queue:
		var line := line_for_unit(data)
		# Check if manpower crossed the threshold before spawning from queue
		if ManpowerManager.current_manpower < data.required_manpower_threshold:
			# Refund energy, drop from queue
			EnergyManager.add_energy(data.cost)
			deployment_failed.emit(data, "locked_out")
		elif line != null and line.has_free_slot():
			_spawn_unit(data, line)
			deployed += 1
		else:
			remaining.append(data)
			
	if deployed > 0 or remaining.size() != _queue.size():
		_queue = remaining
		queue_changed.emit(_queue.duplicate())

# --- NEW: Purge Queue on Manpower Drop ---
func _on_manpower_changed(_current: float, _maximum: float) -> void:
	# Defer so we don't modify the queue while _process_queue or _spawn_unit is running
	_purge_locked_queue.call_deferred()

func _purge_locked_queue() -> void:
	if _queue.is_empty():
		return
		
	var remaining: Array[UnitData] = []
	var purged := false
	
	for data in _queue:
		if ManpowerManager.current_manpower < data.required_manpower_threshold:
			# The threshold was crossed! Cancel the order and refund Energy.
			EnergyManager.add_energy(data.cost)
			deployment_failed.emit(data, "locked_out")
			purged = true
		else:
			remaining.append(data)
			
	if purged:
		_queue = remaining
		queue_changed.emit(_queue.duplicate())
