class_name RadialCooldown
extends Control

var fraction: float = 0.0
var color: Color = Color(0.0, 0.0, 0.0, 0.6) # Dark transparent overlay

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE # Let clicks pass through to the button
	queue_redraw()

func set_fraction(value: float) -> void:
	fraction = clampf(value, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	if fraction <= 0.0:
		return
		
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	# Start at top (-PI/2), sweep clockwise
	var start_angle := -PI / 2.0
	var end_angle := start_angle + (TAU * fraction)
	
	# Draw a "pie slice" shape
	var points := PackedVector2Array()
	points.append(center)
	
	var steps := 32
	for i in range(steps + 1):
		var angle := lerpf(start_angle, end_angle, float(i) / steps)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		
	draw_colored_polygon(points, color)
