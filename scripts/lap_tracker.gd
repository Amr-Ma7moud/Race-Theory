extends Node3D

signal lap_completed(lap_number: int, lap_time: float, is_best: bool)
signal checkpoint_passed(checkpoint_number: int, total_checkpoints: int, split_delta: float, has_delta: bool)
signal vehicle_respawned

@export var target_vehicle: Vehicle:
	set(value):
		target_vehicle = value
		_sync_saved_best()
@export var grid_map: GridMap

const RESPAWN_POINTS: Array[Dictionary] = [
	{"pos": Vector3(3.75, 0.0, 4.75), "yaw": 0.0},
	{"pos": Vector3(-3.75, 0.0, 18.73), "yaw": -PI * 0.5},
	{"pos": Vector3(-18.73, 0.0, -11.24), "yaw": PI},
	{"pos": Vector3(3.75, 0.0, -11.24), "yaw": 0.0},
]

const SECTOR_POLYLINES: Array[Array] = [
	[Vector2(3.75, 3.75), Vector2(3.75, 18.73), Vector2(-3.75, 18.73)],
	[Vector2(-3.75, 18.73), Vector2(-11.24, 18.73), Vector2(-11.24, -3.75), Vector2(-18.73, -3.75), Vector2(-18.73, -11.24)],
	[Vector2(-18.73, -11.24), Vector2(-18.73, -18.73), Vector2(3.75, -18.73), Vector2(3.75, -11.24)],
	[Vector2(3.75, -11.24), Vector2(3.75, 3.75)],
]

var current_lap: int = 1
var current_lap_time: float = 0.0
var best_lap_time: float = -1.0
var lap_times: Array[float] = []
var next_checkpoint: int = 0
var current_sector_times: Array[float] = []

var _off_track_timer: float = 0.0
var _air_timer: float = 0.0
var _stuck_timer: float = 0.0
var _respawn_cooldown: float = 0.0

@onready var finish_line: Area3D = $FinishLine
@onready var checkpoints: Array[Area3D] = [$Checkpoint1, $Checkpoint2, $Checkpoint3]

func _ready() -> void:
	if grid_map == null and get_parent() != null:
		grid_map = get_parent().get_node_or_null("GridMap")
	finish_line.body_entered.connect(_on_finish_line_body_entered)
	for i in range(checkpoints.size()):
		var idx := i
		checkpoints[i].body_entered.connect(func(body: Node3D) -> void: _on_checkpoint_body_entered(body, idx))
	_sync_saved_best()

func _sync_saved_best() -> void:
	if target_vehicle == null:
		return
	var saved_best := GameState.get_best_lap_for_vehicle(target_vehicle.vehicle_display_name)
	if saved_best >= 0.0 and (best_lap_time < 0.0 or saved_best < best_lap_time):
		best_lap_time = saved_best

func _process(delta: float) -> void:
	current_lap_time += delta
	if _respawn_cooldown > 0.0:
		_respawn_cooldown = maxf(0.0, _respawn_cooldown - delta)
	else:
		_update_recovery_checks(delta)

func _update_recovery_checks(delta: float) -> void:
	if target_vehicle == null:
		return
	var pos := target_vehicle.get_vehicle_position()

	# Hard out-of-bounds (fell below floor or outside 60x60 perimeter)
	if pos.y < -2.0 or absf(pos.x) > 29.5 or absf(pos.z) > 29.5:
		respawn_at_last_checkpoint()
		return

	# Track tile check via GridMap (items >= 3 are drivable track tiles)
	if grid_map != null:
		var cell := grid_map.local_to_map(grid_map.to_local(pos))
		var item := grid_map.get_cell_item(Vector3i(cell.x, 0, cell.z))
		if item < 3:
			_off_track_timer += delta
			if _off_track_timer >= 1.5:
				respawn_at_last_checkpoint()
				return
		else:
			_off_track_timer = 0.0

	# Airborne / flipped check
	if not target_vehicle.is_grounded():
		_air_timer += delta
		if _air_timer >= 2.2:
			respawn_at_last_checkpoint()
			return
	else:
		_air_timer = 0.0

	# Stuck against barrier while pressing throttle/reverse
	if absf(target_vehicle.get_throttle_input()) > 0.2 and target_vehicle.get_speed_kmh() < 1.5:
		_stuck_timer += delta
		if _stuck_timer >= 2.6:
			respawn_at_last_checkpoint()
			return
	else:
		_stuck_timer = 0.0

func respawn_at_last_checkpoint() -> void:
	if target_vehicle == null:
		return
	_off_track_timer = 0.0
	_air_timer = 0.0
	_stuck_timer = 0.0
	_respawn_cooldown = 1.25

	var cp_idx := clampi(next_checkpoint, 0, RESPAWN_POINTS.size() - 1)
	var spot: Dictionary = RESPAWN_POINTS[cp_idx]
	target_vehicle.respawn_at(spot["pos"], float(spot["yaw"]))
	vehicle_respawned.emit()

func _is_target_body(body: Node3D) -> bool:
	return target_vehicle != null and body == target_vehicle.sphere

func _on_checkpoint_body_entered(body: Node3D, index: int) -> void:
	if not _is_target_body(body):
		return
	if next_checkpoint == index:
		var split_time := current_lap_time
		current_sector_times.append(split_time)

		var has_delta := false
		var split_delta := 0.0
		var best_splits := GameState.get_best_splits_for_vehicle(target_vehicle.vehicle_display_name)
		if best_splits.size() == 4:
			has_delta = true
			split_delta = split_time - best_splits[index]

		next_checkpoint += 1
		checkpoint_passed.emit(next_checkpoint, checkpoints.size(), split_delta, has_delta)

func _on_finish_line_body_entered(body: Node3D) -> void:
	if not _is_target_body(body):
		return
	if next_checkpoint < checkpoints.size():
		return

	var finished_lap := current_lap
	var finished_time := current_lap_time
	var completed_splits := current_sector_times.duplicate()
	lap_times.append(finished_time)

	var is_best := best_lap_time < 0.0 or finished_time < best_lap_time
	if is_best:
		best_lap_time = finished_time

	current_lap += 1
	current_lap_time = 0.0
	next_checkpoint = 0
	current_sector_times.clear()

	GameState.record_lap(target_vehicle.vehicle_display_name, finished_lap, finished_time, completed_splits)
	lap_completed.emit(finished_lap, finished_time, is_best)

func get_live_split_delta() -> Dictionary:
	if target_vehicle == null:
		return {"valid": false, "delta": 0.0}
	var best_splits := GameState.get_best_splits_for_vehicle(target_vehicle.vehicle_display_name)
	if best_splits.size() != 4:
		return {"valid": false, "delta": 0.0}

	var sector_idx := clampi(next_checkpoint, 0, SECTOR_POLYLINES.size() - 1)
	var poly: Array = SECTOR_POLYLINES[sector_idx]
	var pos_3d := target_vehicle.get_vehicle_position()
	var pos_2d := Vector2(pos_3d.x, pos_3d.z)
	var sector_t := _polyline_progress(poly, pos_2d)

	var start_split := 0.0 if sector_idx == 0 else best_splits[sector_idx - 1]
	var end_split := best_splits[sector_idx]
	var expected_time := lerpf(start_split, end_split, sector_t)
	return {
		"valid": true,
		"delta": current_lap_time - expected_time,
	}

func _polyline_progress(poly: Array, p: Vector2) -> float:
	if poly.size() < 2:
		return 0.0
	var total_len := 0.0
	var seg_lens: Array[float] = []
	for i in range(poly.size() - 1):
		var seg_l := (poly[i] as Vector2).distance_to(poly[i + 1] as Vector2)
		seg_lens.append(seg_l)
		total_len += seg_l
	if total_len <= 0.001:
		return 0.0

	var best_dist_sq := INF
	var best_arc := 0.0
	var acc_arc := 0.0
	for i in range(poly.size() - 1):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[i + 1]
		var ab := b - a
		var len_sq := ab.length_squared()
		var u := clampf((p - a).dot(ab) / maxf(len_sq, 0.0001), 0.0, 1.0)
		var proj := a + ab * u
		var d_sq := p.distance_squared_to(proj)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_arc = acc_arc + seg_lens[i] * u
		acc_arc += seg_lens[i]
	return clampf(best_arc / total_len, 0.0, 1.0)
