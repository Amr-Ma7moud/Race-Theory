extends Control

const PRACTICE_SCENE := "res://scenes/main.tscn"

@onready var camera_pivot: Node3D = $Backdrop/SubViewport/Showcase/CameraPivot
@onready var hero_mount: Node3D = $Backdrop/SubViewport/Showcase/HeroMount

@onready var category_label: Label = $SafeArea/Columns/RightColumn/GaragePlate/VBox/CategoryLabel
@onready var prev_vehicle_button: Button = $SafeArea/Columns/RightColumn/GaragePlate/VBox/PickerRow/PrevVehicleButton
@onready var vehicle_name_label: Label = $SafeArea/Columns/RightColumn/GaragePlate/VBox/PickerRow/VehicleNameLabel
@onready var next_vehicle_button: Button = $SafeArea/Columns/RightColumn/GaragePlate/VBox/PickerRow/NextVehicleButton

@onready var start_ai_button: Button = $SafeArea/Columns/LeftRail/NavButtons/StartAIButton
@onready var practice_button: Button = $SafeArea/Columns/LeftRail/NavButtons/PracticeButton
@onready var records_button: Button = $SafeArea/Columns/LeftRail/NavButtons/RecordsButton
@onready var settings_button: Button = $SafeArea/Columns/LeftRail/NavButtons/SettingsButton
@onready var quit_button: Button = $SafeArea/Columns/LeftRail/NavButtons/QuitButton
@onready var status_panel: PanelContainer = $SafeArea/Columns/LeftRail/NavButtons/StatusPanel
@onready var status_label: Label = $SafeArea/Columns/LeftRail/NavButtons/StatusPanel/StatusLabel

func _ready() -> void:
	prev_vehicle_button.pressed.connect(_on_prev_vehicle_pressed)
	next_vehicle_button.pressed.connect(_on_next_vehicle_pressed)
	start_ai_button.pressed.connect(_on_start_ai_pressed)
	practice_button.pressed.connect(_on_practice_pressed)
	records_button.pressed.connect(_on_records_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	status_panel.visible = false

	_refresh_vehicle_selector()
	practice_button.grab_focus()

func _process(delta: float) -> void:
	if camera_pivot != null:
		camera_pivot.rotate_y(delta * 0.18)

func _refresh_vehicle_selector() -> void:
	var entry := GameState.get_selected_vehicle()
	var index := GameState.selected_vehicle_index + 1
	var total := GameState.VEHICLES.size()

	category_label.text = "%s (%d/%d)" % [String(entry["category"]), index, total]
	vehicle_name_label.text = String(entry["name"])

	if hero_mount != null:
		for child in hero_mount.get_children():
			hero_mount.remove_child(child)
			child.queue_free()
		var model_scene: PackedScene = load(entry["model_path"])
		if model_scene != null:
			var preview_model := model_scene.instantiate()
			hero_mount.add_child(preview_model)

func _on_prev_vehicle_pressed() -> void:
	GameState.select_previous_vehicle()
	_refresh_vehicle_selector()

func _on_next_vehicle_pressed() -> void:
	GameState.select_next_vehicle()
	_refresh_vehicle_selector()

func _show_status(message: String) -> void:
	status_label.text = message
	status_panel.visible = true
	status_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(status_panel, "modulate:a", 1.0, 0.15)

func _on_start_ai_pressed() -> void:
	_show_status("AI Race mode is coming soon.")

func _on_practice_pressed() -> void:
	get_tree().change_scene_to_file(PRACTICE_SCENE)

func _on_records_pressed() -> void:
	if GameState.recorded_laps.is_empty():
		_show_status("No laps recorded yet.")
		return
	var lines: Array[String] = ["Best: %s" % GameState.format_time(GameState.overall_best_lap)]
	var start_idx := maxi(0, GameState.recorded_laps.size() - 4)
	for i in range(GameState.recorded_laps.size() - 1, start_idx - 1, -1):
		var rec: Dictionary = GameState.recorded_laps[i]
		lines.append("Lap %d  %s  (%s)" % [rec["lap"], GameState.format_time(rec["time"]), rec["vehicle"]])
	_show_status("\n".join(lines))

func _on_settings_pressed() -> void:
	_show_status("Settings are coming soon.")

func _on_quit_pressed() -> void:
	get_tree().quit()
