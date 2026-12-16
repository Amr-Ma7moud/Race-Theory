extends Control

const PRACTICE_SCENE := "res://scenes/main.tscn"

@onready var camera_pivot: Node3D = $Backdrop/SubViewport/Showcase/CameraPivot
@onready var start_ai_button: Button = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/StartAIButton
@onready var practice_button: Button = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/PracticeButton
@onready var records_button: Button = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/RecordsButton
@onready var settings_button: Button = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/SettingsButton
@onready var quit_button: Button = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/QuitButton
@onready var status_panel: PanelContainer = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/StatusPanel
@onready var status_label: Label = $Layout/MenuMargin/MenuCard/CardPadding/VBoxContainer/StatusPanel/StatusLabel

func _ready() -> void:
	start_ai_button.pressed.connect(_on_start_ai_pressed)
	practice_button.pressed.connect(_on_practice_pressed)
	records_button.pressed.connect(_on_records_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	status_panel.visible = false
	practice_button.grab_focus()

func _process(delta: float) -> void:
	if camera_pivot != null:
		camera_pivot.rotate_y(delta * 0.18)

func _show_stub_status(message: String) -> void:
	status_label.text = message
	status_panel.visible = true
	status_panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(status_panel, "modulate:a", 1.0, 0.18)

func _on_start_ai_pressed() -> void:
	_show_stub_status("AI Race mode is coming soon.")

func _on_practice_pressed() -> void:
	get_tree().change_scene_to_file(PRACTICE_SCENE)

func _on_records_pressed() -> void:
	_show_stub_status("Lap Records & Leaderboards are coming soon.")

func _on_settings_pressed() -> void:
	_show_stub_status("Audio & Graphics Settings are coming soon.")

func _on_quit_pressed() -> void:
	get_tree().quit()
