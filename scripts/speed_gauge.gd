extends Control

var speed_ratio: float = 0.0:
	set(value):
		speed_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

var delta_norm: float = 0.0:
	set(value):
		delta_norm = clampf(value, -1.0, 1.0)
		queue_redraw()

const START_DEG := 138.0
const END_DEG := 402.0
const DELTA_CENTER_DEG := 90.0
const DELTA_SPAN_DEG := 34.0

func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	var radius := minf(size.x, size.y) * 0.42

	# Soft translucent disc behind dial
	draw_circle(center, radius + 8.0, Color(0.05, 0.06, 0.08, 0.45))

	# Speed track arc
	var start_rad := deg_to_rad(START_DEG)
	var end_rad := deg_to_rad(END_DEG)
	draw_arc(center, radius, start_rad, end_rad, 56, Color(1.0, 1.0, 1.0, 0.15), 6.0, true)

	# Active speed arc
	if speed_ratio > 0.005:
		var active_end := deg_to_rad(lerpf(START_DEG, END_DEG, speed_ratio))
		var col := Color(1.0, 1.0, 1.0, 0.95)
		if speed_ratio > 0.78:
			col = col.lerp(Color(1.0, 0.32, 0.24, 0.98), (speed_ratio - 0.78) / 0.22)
		draw_arc(center, radius, start_rad, active_end, 48, col, 6.0, true)

	# Subtle speed-change arc at bottom gap (left = slowing, right = speeding up)
	var d_left := deg_to_rad(DELTA_CENTER_DEG - DELTA_SPAN_DEG)
	var d_right := deg_to_rad(DELTA_CENTER_DEG + DELTA_SPAN_DEG)
	draw_arc(center, radius, d_left, d_right, 20, Color(1.0, 1.0, 1.0, 0.10), 4.0, true)

	var d_mid := deg_to_rad(DELTA_CENTER_DEG)
	if absf(delta_norm) > 0.03:
		if delta_norm > 0.0:
			var d_target := deg_to_rad(DELTA_CENTER_DEG - DELTA_SPAN_DEG * delta_norm)
			draw_arc(center, radius, d_target, d_mid, 16, Color(0.32, 0.90, 0.58, 0.95), 4.5, true)
		else:
			var d_target := deg_to_rad(DELTA_CENTER_DEG + DELTA_SPAN_DEG * absf(delta_norm))
			draw_arc(center, radius, d_mid, d_target, 16, Color(1.0, 0.36, 0.26, 0.95), 4.5, true)
