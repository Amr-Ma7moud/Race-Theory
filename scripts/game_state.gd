extends Node

const VEHICLES: Array[Dictionary] = [
	{
		"id": "yellow_truck",
		"name": "Yellow Truck",
		"category": "Car",
		"scene_path": "res://scenes/vehicle.tscn",
		"model_path": "res://models/vehicle-truck-yellow.glb",
		"drive_power": 100.0,
		"speed_rating": "Standard",
	},
	{
		"id": "red_truck",
		"name": "Red Truck",
		"category": "Car",
		"scene_path": "res://scenes/vehicle.tscn",
		"model_path": "res://models/vehicle-truck-red.glb",
		"drive_power": 108.0,
		"speed_rating": "Fast",
	},
	{
		"id": "green_truck",
		"name": "Green Truck",
		"category": "Car",
		"scene_path": "res://scenes/vehicle.tscn",
		"model_path": "res://models/vehicle-truck-green.glb",
		"drive_power": 100.0,
		"speed_rating": "Balanced",
	},
	{
		"id": "purple_truck",
		"name": "Purple Truck",
		"category": "Car",
		"scene_path": "res://scenes/vehicle.tscn",
		"model_path": "res://models/vehicle-truck-purple.glb",
		"drive_power": 114.0,
		"speed_rating": "Turbo",
	},
	{
		"id": "motorcycle",
		"name": "Sport Motorcycle",
		"category": "Motorcycle",
		"scene_path": "res://scenes/vehicle-motorcycle.tscn",
		"model_path": "res://models/vehicle-motorcycle.glb",
		"drive_power": 122.0,
		"speed_rating": "Max",
	},
]

var selected_vehicle_index: int = 0

func get_selected_vehicle() -> Dictionary:
	return VEHICLES[selected_vehicle_index]

func select_vehicle(index: int) -> void:
	selected_vehicle_index = posmod(index, VEHICLES.size())

func select_next_vehicle() -> void:
	select_vehicle(selected_vehicle_index + 1)

func select_previous_vehicle() -> void:
	select_vehicle(selected_vehicle_index - 1)

func spawn_selected_vehicle() -> Vehicle:
	var entry := get_selected_vehicle()
	var vehicle_scene: PackedScene = load(entry["scene_path"])
	var vehicle: Vehicle = vehicle_scene.instantiate()
	vehicle.drive_power = float(entry["drive_power"])
	vehicle.vehicle_display_name = String(entry["name"])
	if entry["category"] == "Car":
		var model_scene: PackedScene = load(entry["model_path"])
		vehicle.custom_model_scene = model_scene
	return vehicle
