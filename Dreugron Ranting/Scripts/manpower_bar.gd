extends ProgressBar

@export var normal_color: Color = Color(0.85, 0.85, 0.9, 1.0) # Stark white/grey
@export var low_color: Color = Color(0.9, 0.2, 0.2, 1.0)    # Blood red
@export var low_threshold: float = 0.25                     # 25% or less turns red
@export var pulse_speed: float = 5.0

var _is_pulsing: bool = false
var _pulse_time: float = 0.0

func _ready() -> void:
	ManpowerManager.manpower_changed.connect(_on_manpower_changed)
	ManpowerManager.manpower_depleted.connect(_on_manpower_depleted)
	
	# Initial sync (Autoloads ready before UI)
	_on_manpower_changed(ManpowerManager.current_manpower, ManpowerManager.max_manpower)

func _process(delta: float) -> void:
	if _is_pulsing:
		_pulse_time += delta * pulse_speed
		# Make the bar flash brighter/darker using a sine wave
		var alpha := 0.5 + 0.5 * sin(_pulse_time)
		modulate = Color(1.0, 1.0, 1.0, alpha)

func _on_manpower_changed(current: float, maximum: float) -> void:
	max_value = maximum
	value = current
	
	# Change color based on threshold
	if current / maximum <= low_threshold:
		modulate = low_color
		_is_pulsing = true
	else:
		modulate = normal_color
		_is_pulsing = false
		_pulse_time = 0.0 # Reset pulse

func _on_manpower_depleted() -> void:
	_is_pulsing = false
	modulate = Color(0.2, 0.2, 0.2, 1.0) # Dead grey
