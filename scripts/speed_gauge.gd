extends Control

var speed_ratio: float = 0.0:
	set(value):
		speed_ratio = clampf(value, 0.0, 1.0)
		queue_redraw()

var delta_norm: float = 0.0:
	set(value):
		delta_norm = clampf(value, -1.0, 1.0)
		queue_redraw()

const START_DEG := 135.0
const END_DEG := 405.0
const DELTA_CENTER_DEG := 90.0
const DELTA_SPAN_DEG := 38.0

func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.52)
	var outer_r := minf(size.x, size.y) * 0.43

	# Clean dark circular dial backing
	draw_circle(center, outer_r + 10.0, Color(0.06, 0.075, 0.11, 0.78))
	draw_arc(center, outer_r + 10.0, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, 0.12), 1.5, true)

	# Dial tick marks
	var tick_count := 12
	for i in range(tick_count + 1):
		var t := float(i) / float(tick_count)
		var ang := deg_to_rad(lerpf(START_DEG, END_DEG, t))
		var dir := Vector2(cos(ang), sin(ang))
		var inner_tick := outer_r - (12.0 if i % 2 == 0 else 7.0)
		var tick_col := Color(1.0, 1.0, 1.0, 0.42 if i % 2 == 0 else 0.18)
		if t >= 0.8:
			tick_col = Color(1.0, 0.35, 0.22, 0.75)
		draw_line(center + dir * inner_tick, center + dir * (outer_r - 1.0), tick_col, 2.0 if i % 2 == 0 else 1.2, true)

	# Speed track background arc
	var start_rad := deg_to_rad(START_DEG)
	var end_rad := deg_to_rad(END_DEG)
	draw_arc(center, outer_r, start_rad, end_rad, 56, Color(1.0, 1.0, 1.0, 0.10), 9.0, true)

	# Active speed sweep arc
	if speed_ratio > 0.005:
		var active_end := deg_to_rad(lerpf(START_DEG, END_DEG, speed_ratio))
		var sweep_col: Color
		if speed_ratio < 0.55:
			sweep_col = Color(0.92, 0.96, 1.0).lerp(Color(1.0, 0.72, 0.08), speed_ratio / 0.55)
		else:
			sweep_col = Color(1.0, 0.72, 0.08).lerp(Color(1.0, 0.28, 0.18), (speed_ratio - 0.55) / 0.45)
		draw_arc(center, outer_r, start_rad, active_end, 48, sweep_col, 9.0, true)

	# Bottom acceleration / deceleration arc (90 deg is zero; left = braking, right = accel)
	var delta_r := outer_r
	var d_left := deg_to_rad(DELTA_CENTER_DEG - DELTA_SPAN_DEG)
	var d_right := deg_to_rad(DELTA_CENTER_DEG + DELTA_SPAN_DEG)
	draw_arc(center, delta_r, d_left, d_right, 24, Color(1.0, 1.0, 1.0, 0.09), 5.0, true)

	var d_mid := deg_to_rad(DELTA_CENTER_DEG)
	if absf(delta_norm) > 0.02:
		if delta_norm > 0.0:
			# Accelerating -> sweep toward bottom-right (smaller angle from 90 toward 52)
			var d_target := deg_to_rad(DELTA_CENTER_DEG - DELTA_SPAN_DEG * delta_norm)
			draw_arc(center, delta_r, d_target, d_mid, 20, Color(0.22, 0.92, 0.56), 5.5, true)
		else:
			# Slowing down -> sweep toward bottom-left (larger angle from 90 toward 128)
			var d_target := deg_to_rad(DELTA_CENTER_DEG + DELTA_SPAN_DEG * absf(delta_norm))
			draw_arc(center, delta_r, d_mid, d_target, 20, Color(1.0, 0.34, 0.22), 5.5, true)

	# Center zero tick on delta arc
	var mid_dir := Vector2(cos(d_mid), sin(d_mid))
	draw_line(center + mid_dir * (delta_r - 4.0), center + mid_dir * (delta_r + 4.0), Color(1.0, 1.0, 1.0, 0.65), 1.8, true)
