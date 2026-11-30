class_name GeneratorUnit
extends UnitBase

@export var energy_bonus_per_second: float = 5.0
@export var show_floating_text: bool = true

func _ready() -> void:
	super._ready()
	# Add to the global energy manager
	EnergyManager.regen_bonus += energy_bonus_per_second
	
	if show_floating_text:
		_spawn_floating_text()

func _exit_tree() -> void:
	# We use _exit_tree instead of die() so that if the unit is removed
	# or freed for ANY reason, it correctly removes its energy bonus.
	EnergyManager.regen_bonus -= energy_bonus_per_second

func _spawn_floating_text() -> void:
	# A simple visual indicator that it's working
	var label := Label.new()
	label.text = "+%d Energy" % int(energy_bonus_per_second)
	label.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-40, -70)
	add_child(label)
	
	var tween := create_tween()
	tween.tween_property(label, "position:y", -100.0, 2.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 2.0)
	tween.tween_callback(label.queue_free)
