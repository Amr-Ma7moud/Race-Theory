extends Node3D

@onready var view: Node3D = $View
@onready var speed_hud: CanvasLayer = $SpeedHUD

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
	if speed_hud != null:
		speed_hud.view = view
		speed_hud.set_vehicle(player_vehicle)
