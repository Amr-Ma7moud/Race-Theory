extends Node

signal settings_changed

const RECORDS_PATH := "user://records.json"
const SETTINGS_PATH := "user://settings.cfg"
const MAX_RECORDED_LAPS := 200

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
var recorded_laps: Array[Dictionary] = []
var overall_best_lap: float = -1.0
var best_by_vehicle: Dictionary = {}
var best_splits_by_vehicle: Dictionary = {}

var master_volume: float = 1.0
var engine_volume: float = 1.0
var sfx_volume: float = 1.0
var default_camera_pov: int = 0 # 0 = Track, 1 = Third Person
var fullscreen: bool = false

func _ready() -> void:
	load_records()
	load_settings()
	_apply_audio_settings()
	call_deferred("_apply_window_mode")

func format_time(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--.--"
	var total_cs := int(round(seconds * 100.0))
	var cs := total_cs % 100
	var total_sec := total_cs / 100
	var sec := total_sec % 60
	var mins := total_sec / 60
	return "%02d:%02d.%02d" % [mins, sec, cs]

func format_delta(seconds: float) -> String:
	var sign_str := "+" if seconds >= 0.0 else "-"
	return "%s%.2f" % [sign_str, absf(seconds)]

func record_lap(
	vehicle_name: String,
	lap_number: int,
	lap_time: float,
	sector_splits: Array = []
) -> bool:
	var is_overall_best := overall_best_lap < 0.0 or lap_time < overall_best_lap
	if is_overall_best:
		overall_best_lap = lap_time

	var prev_vehicle_best: float = float(best_by_vehicle.get(vehicle_name, -1.0))
	if prev_vehicle_best < 0.0 or lap_time < prev_vehicle_best:
		best_by_vehicle[vehicle_name] = lap_time
		if sector_splits.size() == 3:
			var splits: Array[float] = [
				float(sector_splits[0]),
				float(sector_splits[1]),
				float(sector_splits[2]),
				lap_time,
			]
			best_splits_by_vehicle[vehicle_name] = splits

	recorded_laps.append({
		"vehicle": vehicle_name,
		"lap": lap_number,
		"time": lap_time,
	})
	if recorded_laps.size() > MAX_RECORDED_LAPS:
		recorded_laps = recorded_laps.slice(recorded_laps.size() - MAX_RECORDED_LAPS)

	save_records()
	return is_overall_best

func get_best_lap_for_vehicle(vehicle_name: String) -> float:
	if best_by_vehicle.has(vehicle_name):
		return float(best_by_vehicle[vehicle_name])
	return -1.0

func get_best_splits_for_vehicle(vehicle_name: String) -> Array[float]:
	var result: Array[float] = []
	if best_splits_by_vehicle.has(vehicle_name):
		var raw: Array = best_splits_by_vehicle[vehicle_name]
		if raw.size() == 4:
			for v in raw:
				result.append(float(v))
			return result
	var best := get_best_lap_for_vehicle(vehicle_name)
	if best > 0.0:
		# Fallback proportional split curve matching the 16-tile circuit sectors (3, 6, 4, 3)
		result = [best * 0.1875, best * 0.5625, best * 0.8125, best]
	return result

func get_laps_for_vehicle(vehicle_name: String) -> Array[Dictionary]:
	if vehicle_name.is_empty() or vehicle_name == "All":
		return recorded_laps.duplicate()
	var filtered: Array[Dictionary] = []
	for entry in recorded_laps:
		if String(entry.get("vehicle", "")) == vehicle_name:
			filtered.append(entry)
	return filtered

func clear_records(path: String = RECORDS_PATH) -> void:
	recorded_laps.clear()
	overall_best_lap = -1.0
	best_by_vehicle.clear()
	best_splits_by_vehicle.clear()
	save_records(path)

func save_records(path: String = RECORDS_PATH) -> void:
	var payload := {
		"overall_best_lap": overall_best_lap,
		"best_by_vehicle": best_by_vehicle,
		"best_splits_by_vehicle": best_splits_by_vehicle,
		"recorded_laps": recorded_laps,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "\t"))

func load_records(path: String = RECORDS_PATH) -> void:
	recorded_laps.clear()
	overall_best_lap = -1.0
	best_by_vehicle.clear()
	best_splits_by_vehicle.clear()

	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed

	if data.has("overall_best_lap"):
		overall_best_lap = float(data["overall_best_lap"])

	if data.get("best_by_vehicle") is Dictionary:
		for k in data["best_by_vehicle"]:
			best_by_vehicle[String(k)] = float(data["best_by_vehicle"][k])

	if data.get("best_splits_by_vehicle") is Dictionary:
		for k in data["best_splits_by_vehicle"]:
			var arr: Variant = data["best_splits_by_vehicle"][k]
			if arr is Array and arr.size() == 4:
				var splits: Array[float] = []
				for v in arr:
					splits.append(float(v))
				best_splits_by_vehicle[String(k)] = splits

	if data.get("recorded_laps") is Array:
		for item in data["recorded_laps"]:
			if item is Dictionary and item.has("vehicle") and item.has("lap") and item.has("time"):
				var vname := String(item["vehicle"])
				var lap_num := int(item["lap"])
				var t := float(item["time"])
				recorded_laps.append({
					"vehicle": vname,
					"lap": lap_num,
					"time": t,
				})
				if overall_best_lap < 0.0 or t < overall_best_lap:
					overall_best_lap = t
				var prev: float = float(best_by_vehicle.get(vname, -1.0))
				if prev < 0.0 or t < prev:
					best_by_vehicle[vname] = t

func save_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "engine_volume", engine_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("gameplay", "default_camera_pov", default_camera_pov)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.save(path)

func load_settings(path: String = SETTINGS_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	master_volume = clampf(float(cfg.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	engine_volume = clampf(float(cfg.get_value("audio", "engine_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 1.0)), 0.0, 1.0)
	default_camera_pov = clampi(int(cfg.get_value("gameplay", "default_camera_pov", 0)), 0, 1)
	fullscreen = bool(cfg.get_value("display", "fullscreen", false))

func apply_settings() -> void:
	_apply_audio_settings()
	_apply_window_mode()

func _apply_audio_settings() -> void:
	_apply_bus_volume(&"Master", master_volume)
	_apply_bus_volume(&"Engine", engine_volume)
	_apply_bus_volume(&"SFX", sfx_volume)

func _apply_window_mode() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if Engine.is_embedded_in_editor():
		return
	var win := get_window()
	if win == null:
		return
	var desired_mode := Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	if win.mode != desired_mode:
		win.mode = desired_mode
	var desired_ds_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var win_id := win.get_window_id()
	if win_id >= 0 and DisplayServer.window_get_mode(win_id) != desired_ds_mode:
		DisplayServer.window_set_mode(desired_ds_mode, win_id)

func _apply_bus_volume(bus_name: StringName, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.0001)))

func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volume(&"Master", master_volume)
	save_settings()
	settings_changed.emit()

func set_engine_volume(val: float) -> void:
	engine_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volume(&"Engine", engine_volume)
	save_settings()
	settings_changed.emit()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	_apply_bus_volume(&"SFX", sfx_volume)
	save_settings()
	settings_changed.emit()

func set_default_camera_pov(mode: int) -> void:
	var clamped := clampi(mode, 0, 1)
	if default_camera_pov == clamped:
		return
	default_camera_pov = clamped
	save_settings()
	settings_changed.emit()

func set_fullscreen(enabled: bool) -> void:
	if fullscreen == enabled:
		return
	fullscreen = enabled
	apply_settings()
	save_settings()
	settings_changed.emit()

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
