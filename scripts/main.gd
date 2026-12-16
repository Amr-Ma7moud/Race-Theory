extends Node3D

@onready var view: Node3D = $View
@onready var speed_hud: CanvasLayer = $SpeedHUD
@onready var lap_tracker: Node3D = $LapTracker

func _ready() -> void:
	var old_vehicle := get_node_or_null("Vehicle")
	var spawn_transform := Transform3D.IDENTITY
	if old_vehicle != null:
		spawn_transform = old_vehicle.transform
		remove_child(old_vehicle)
		old_vehicle.queue_free()

	var player_vehicle: Vehicle = GameState.spawn_selected_vehicle()
	player_vehicle.name = "Vehicle"
	player_vehicle.transform = spawn_transform
	add_child(player_vehicle)

	if view != null:
		view.target = player_vehicle
		view.snap_to_target()
	if lap_tracker != null:
		lap_tracker.target_vehicle = player_vehicle
	if speed_hud != null:
		speed_hud.view = view
		speed_hud.set_vehicle(player_vehicle)
		speed_hud.set_lap_tracker(lap_tracker)
