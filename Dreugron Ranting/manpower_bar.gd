extends ProgressBar

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	ManpowerManager.manpower_changed.connect(_on_energy_changed)
	_on_energy_changed(ManpowerManager.current_manpower, ManpowerManager.max_manpower)


func _on_energy_changed(current: float, maximum: float) -> void:
	max_value = maximum
	value = current
