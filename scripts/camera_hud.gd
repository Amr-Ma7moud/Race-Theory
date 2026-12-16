extends CanvasLayer

@export var view: Node3D

@onready var track_button: Button = $MarginContainer/PanelContainer/HBoxContainer/TrackButton
@onready var third_person_button: Button = $MarginContainer/PanelContainer/HBoxContainer/ThirdPersonButton

func _ready():
	if view == null:
		return

	track_button.pressed.connect(func(): view.set_camera_mode(view.CameraMode.TRACK))
	third_person_button.pressed.connect(func(): view.set_camera_mode(view.CameraMode.THIRD_PERSON))
	view.camera_mode_changed.connect(_on_camera_mode_changed)

	_on_camera_mode_changed(view.camera_mode)

func _on_camera_mode_changed(mode: int) -> void:
	track_button.button_pressed = (mode == view.CameraMode.TRACK)
	third_person_button.button_pressed = (mode == view.CameraMode.THIRD_PERSON)
