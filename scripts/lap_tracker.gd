extends Node3D

signal lap_completed(lap_number: int, lap_time: float, is_best: bool)
signal checkpoint_passed(checkpoint_number: int, total_checkpoints: int)

@export var target_vehicle: Vehicle

var current_lap: int = 1
var current_lap_time: float = 0.0
var best_lap_time: float = -1.0
var lap_times: Array[float] = []
var next_checkpoint: int = 0

@onready var finish_line: Area3D = $FinishLine
@onready var checkpoints: Array[Area3D] = [$Checkpoint1, $Checkpoint2, $Checkpoint3]

func _ready() -> void:
	finish_line.body_entered.connect(_on_finish_line_body_entered)
	for i in range(checkpoints.size()):
		var idx := i
		checkpoints[i].body_entered.connect(func(body: Node3D): _on_checkpoint_body_entered(body, idx))

func _process(delta: float) -> void:
	current_lap_time += delta

func _is_target_body(body: Node3D) -> bool:
	return target_vehicle != null and body == target_vehicle.sphere

func _on_checkpoint_body_entered(body: Node3D, index: int) -> void:
	if not _is_target_body(body):
		return
	if next_checkpoint == index:
		next_checkpoint += 1
		checkpoint_passed.emit(next_checkpoint, checkpoints.size())

func _on_finish_line_body_entered(body: Node3D) -> void:
	if not _is_target_body(body):
		return
	if next_checkpoint < checkpoints.size():
		return

	var finished_lap := current_lap
	var finished_time := current_lap_time
	lap_times.append(finished_time)

	var is_best := best_lap_time < 0.0 or finished_time < best_lap_time
	if is_best:
		best_lap_time = finished_time

	current_lap += 1
	current_lap_time = 0.0
	next_checkpoint = 0

	GameState.record_lap(target_vehicle.vehicle_display_name, finished_lap, finished_time)
	lap_completed.emit(finished_lap, finished_time, is_best)
