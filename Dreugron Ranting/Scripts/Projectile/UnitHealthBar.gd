class_name UnitHealthBar
extends Node2D

@export var width: float = 28.0
@export var height: float = 4.0
@export var background_color: Color = Color(0.1, 0.1, 0.1, 0.85)
@export var border_color: Color = Color(0.0, 0.0, 0.0, 0.7)
@export var fill_color: Color = Color(0.3, 0.85, 0.3, 1.0)
@export var low_color: Color = Color(0.95, 0.35, 0.35, 1.0)
@export var low_threshold: float = 0.3
@export var hide_when_full: bool = true

var _fraction: float = 1.0

func _ready() -> void:
	z_index = 1

func set_fraction(value: float) -> void:
	_fraction = clampf(value, 0.0, 1.0)
	visible = not (hide_when_full and _fraction >= 1.0)
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(-width / 2.0, -height / 2.0, width, height)
	draw_rect(rect, background_color)
	if _fraction > 0.0:
		var fill_rect := Rect2(-width / 2.0, -height / 2.0, width * _fraction, height)
		var color := low_color if _fraction <= low_threshold else fill_color
		draw_rect(fill_rect, color)
	draw_rect(rect, border_color, false, 1.0)
