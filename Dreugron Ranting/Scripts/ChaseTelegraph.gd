class_name ChaseTelegraph
extends Node2D

@export var show_leash_circle: bool = false
@export var show_path_line: bool = true
@export var indicator_y: float = -55.0
@export var indicator_color: Color = Color(1.0, 0.7, 0.2)
@export var leash_circle_color: Color = Color(1.0, 0.7, 0.2, 0.25)
@export var path_line_color: Color = Color(1.0, 0.7, 0.2, 0.5)

var _unit: CombatUnit = null

func _ready() -> void:
	z_index = 2
	_unit = get_parent() as CombatUnit
	if _unit == null:
		push_warning("ChaseTelegraph: parent is not CombatUnit")
		set_process(false)
		return

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if _unit == null or not _unit.can_chase:
		return

	var local_hold := _unit.hold_position - _unit.global_position

	# Leash circle — shown whenever the toggle is on, useful for tuning
	if show_leash_circle and _unit.chase_range > 0.0:
		draw_arc(local_hold, _unit.chase_range, 0.0, TAU, 48, leash_circle_color, 1.5)

	# Nothing else to show when at the slot
	if _unit.is_holding:
		return

	var target := _unit.current_chase_target
	if target == null or not is_instance_valid(target):
		return

	# Only telegraph actual chase — target out of attack range
	var dx := absf(target.global_position.x - _unit.global_position.x)
	if dx <= _unit.attack_range:
		return

	# Path line back to hold_position — visualizes the leash in action
	if show_path_line and local_hold.length() > 1.0:
		draw_line(Vector2.ZERO, local_hold, path_line_color, 1.0)

	# Pulsing indicator
	var t := Time.get_ticks_msec() * 0.001
	var alpha := 0.6 + 0.4 * sin(t * 8.0)
	var col := Color(indicator_color.r, indicator_color.g, indicator_color.b, alpha)

	# Downward triangle above the unit
	draw_colored_polygon([
		Vector2(0.0, indicator_y),
		Vector2(-8.0, indicator_y - 12.0),
		Vector2(8.0, indicator_y - 12.0),
	], col)

	# Direction arrow below the triangle
	var dir := signf(target.global_position.x - _unit.global_position.x)
	var arrow_y := indicator_y - 22.0
	var start := Vector2(0.0, arrow_y)
	var end := start + Vector2(dir * 12.0, 0.0)
	draw_line(start, end, col, 2.0)
	draw_line(end, end + Vector2(-dir * 4.0, -4.0), col, 2.0)
	draw_line(end, end + Vector2(-dir * 4.0, 4.0), col, 2.0)
