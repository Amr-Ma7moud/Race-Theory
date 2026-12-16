extends CanvasLayer

const MAIN_MENU_SCENE := "res://scenes/main_menu.tscn"

@onready var resume_button: Button = $Root/CenterContainer/Column/ResumeButton
@onready var restart_button: Button = $Root/CenterContainer/Column/RestartButton
@onready var settings_button: Button = $Root/CenterContainer/Column/SettingsButton
@onready var main_menu_button: Button = $Root/CenterContainer/Column/MainMenuButton
@onready var quit_button: Button = $Root/CenterContainer/Column/QuitButton
@onready var status_panel: PanelContainer = $Root/CenterContainer/Column/StatusPanel
@onready var status_label: Label = $Root/CenterContainer/Column/StatusPanel/StatusLabel
@onready var center_container: CenterContainer = $Root/CenterContainer
@onready var settings_overlay: Control = $Root/SettingsOverlay

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	status_panel.visible = false

	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_overlay.closed.connect(_on_settings_closed)

func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if settings_overlay.visible:
			settings_overlay.close_overlay()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	set_paused(not get_tree().paused)

func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	if paused:
		status_panel.visible = false
		settings_overlay.visible = false
		center_container.visible = true
		resume_button.grab_focus()
	else:
		settings_overlay.visible = false
		center_container.visible = true

func _on_resume_pressed() -> void:
	set_paused(false)

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_settings_pressed() -> void:
	status_panel.visible = false
	center_container.visible = false
	settings_overlay.open_overlay()

func _on_settings_closed() -> void:
	center_container.visible = true
	settings_button.grab_focus()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)

func _on_quit_pressed() -> void:
	get_tree().quit()
