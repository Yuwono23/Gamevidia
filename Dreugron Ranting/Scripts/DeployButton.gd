extends Button

@export var unit_data: UnitData
@export var deployment_manager: DeploymentManager

@onready var radial_cooldown: RadialCooldown = $RadialCooldown
@onready var queue_label: Label = $QueueLabel

func _ready() -> void:
	if unit_data == null:
		push_error("DeployButton: no unit_data assigned")
		return
	if unit_data.icon != null:
		icon = unit_data.icon
		
	pressed.connect(_on_pressed)
	EnergyManager.energy_changed.connect(_on_energy_changed)
	ManpowerManager.manpower_changed.connect(_on_manpower_changed)
	
	if deployment_manager != null:
		var line := deployment_manager.line_for_unit(unit_data)
		if line != null:
			line.occupancy_changed.connect(_on_occupancy_changed)
		deployment_manager.queue_changed.connect(_on_queue_changed)
		
	_refresh()

func _process(_delta: float) -> void:
	if unit_data == null or deployment_manager == null:
		return
		
	# 1. Update Radial Cooldown
	var cooldown_frac := deployment_manager.cooldown_fraction(unit_data)
	if radial_cooldown != null:
		radial_cooldown.set_fraction(cooldown_frac)
		
	# 2. Update Button Text
	var is_locked := ManpowerManager.current_manpower < unit_data.required_manpower_threshold
	if is_locked:
		text = "%s\nLOCKED" % unit_data.display_name
	else:
		text = "%s\n%d" % [unit_data.display_name, int(unit_data.cost)]
		
	# 3. Update Queue Label
	var queued := deployment_manager.count_queued(unit_data)
	if queue_label != null:
		if queued > 0:
			queue_label.text = "x%d" % queued
			queue_label.show()
		else:
			queue_label.hide()
			
	_refresh()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if deployment_manager != null and deployment_manager.count_queued(unit_data) > 0:
			deployment_manager.cancel_last_queued(unit_data)
			accept_event()

func _on_energy_changed(_current: float, _maximum: float) -> void:
	_refresh()

func _on_manpower_changed(_current: float, _maximum: float) -> void:
	_refresh()

func _on_occupancy_changed(_occupied: int, _capacity: int) -> void:
	_refresh()

func _on_queue_changed(_queue: Array) -> void:
	_refresh()

func _refresh() -> void:
	if unit_data == null:
		return
	var affordable := EnergyManager.can_afford(unit_data.cost)
	var cooling := deployment_manager != null and deployment_manager.is_on_cooldown(unit_data)
	
	# NEW: Check if we have enough manpower to even afford one spawn
	var is_locked := ManpowerManager.current_manpower < unit_data.required_manpower_threshold
	var not_enough_manpower := ManpowerManager.current_manpower < unit_data.manpower_cost
	
	disabled = cooling or not affordable or is_locked or not_enough_manpower
	
	if is_locked:
		modulate = Color(0.5, 0.5, 0.5, 1.0) 
	elif not_enough_manpower:
		modulate = Color(0.5, 0.2, 0.2, 1.0) # Dark red if we are out of lives
	elif not affordable:
		modulate = Color(1.0, 0.55, 0.55, 1.0)
	else:
		modulate = Color.WHITE

func _on_pressed() -> void:
	deployment_manager.try_deploy(unit_data)
