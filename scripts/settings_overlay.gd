extends Control

signal closed

@onready var master_slider: HSlider = $Center/Content/Rows/MasterPill/HBox/MasterSlider
@onready var master_value: Label = $Center/Content/Rows/MasterPill/HBox/MasterValue
@onready var engine_slider: HSlider = $Center/Content/Rows/EnginePill/HBox/EngineSlider
@onready var engine_value: Label = $Center/Content/Rows/EnginePill/HBox/EngineValue
@onready var sfx_slider: HSlider = $Center/Content/Rows/SfxPill/HBox/SfxSlider
@onready var sfx_value: Label = $Center/Content/Rows/SfxPill/HBox/SfxValue
@onready var track_cam_button: Button = $Center/Content/Rows/CameraRow/Segment/TrackCamButton
@onready var third_cam_button: Button = $Center/Content/Rows/CameraRow/Segment/ThirdCamButton
@onready var fullscreen_button: Button = $Center/Content/Rows/FullscreenRow/FullscreenButton
@onready var back_button: Button = $Center/Content/Actions/BackButton

var _syncing: bool = false
var _seg_unselected: StyleBoxFlat
var _seg_unselected_hover: StyleBoxFlat
var _seg_selected: StyleBoxFlat

func _ready() -> void:
	visible = false
	_style_sliders()
	_setup_segment_styles()

	master_slider.value_changed.connect(_on_master_changed)
	engine_slider.value_changed.connect(_on_engine_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	track_cam_button.pressed.connect(func() -> void: _select_camera(0))
	third_cam_button.pressed.connect(func() -> void: _select_camera(1))
	fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	back_button.pressed.connect(close_overlay)
	if not GameState.settings_changed.is_connected(_on_game_settings_changed):
		GameState.settings_changed.connect(_on_game_settings_changed)
	_sync_from_state()

func _on_game_settings_changed() -> void:
	if not _syncing:
		_sync_from_state()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close_overlay()
		get_viewport().set_input_as_handled()

func open_overlay() -> void:
	if DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor() and is_inside_tree():
		var win := get_window()
		if win != null:
			var is_fs := win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
			if is_fs != GameState.fullscreen:
				GameState.fullscreen = is_fs
	_sync_from_state()
	visible = true
	master_slider.grab_focus()

func close_overlay() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _style_sliders() -> void:
	var grab_normal := _make_circle_texture(16, 6.0, Color(1.0, 1.0, 1.0, 0.94))
	var grab_active := _make_circle_texture(18, 7.5, Color(1.0, 1.0, 1.0, 1.0))
	for slider in [master_slider, engine_slider, sfx_slider]:
		slider.add_theme_icon_override("grabber", grab_normal)
		slider.add_theme_icon_override("grabber_highlight", grab_active)

func _make_circle_texture(tex_size: int, radius: float, col: Color) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var center := Vector2(tex_size - 1, tex_size - 1) * 0.5
	for y in range(tex_size):
		for x in range(tex_size):
			var d := Vector2(x, y).distance_to(center)
			var alpha := clampf(radius + 0.75 - d, 0.0, 1.0) * col.a
			img.set_pixel(x, y, Color(col.r, col.g, col.b, alpha))
	return ImageTexture.create_from_image(img)

func _setup_segment_styles() -> void:
	_seg_unselected = StyleBoxFlat.new()
	_seg_unselected.bg_color = Color(0.08, 0.09, 0.12, 0.72)
	_seg_unselected.set_corner_radius_all(8)
	_seg_unselected.content_margin_left = 14.0
	_seg_unselected.content_margin_right = 14.0
	_seg_unselected.content_margin_top = 9.0
	_seg_unselected.content_margin_bottom = 9.0

	_seg_unselected_hover = StyleBoxFlat.new()
	_seg_unselected_hover.bg_color = Color(1.0, 1.0, 1.0, 0.22)
	_seg_unselected_hover.set_corner_radius_all(8)
	_seg_unselected_hover.content_margin_left = 14.0
	_seg_unselected_hover.content_margin_right = 14.0
	_seg_unselected_hover.content_margin_top = 9.0
	_seg_unselected_hover.content_margin_bottom = 9.0

	_seg_selected = StyleBoxFlat.new()
	_seg_selected.bg_color = Color(1.0, 1.0, 1.0, 0.96)
	_seg_selected.set_corner_radius_all(8)
	_seg_selected.content_margin_left = 14.0
	_seg_selected.content_margin_right = 14.0
	_seg_selected.content_margin_top = 9.0
	_seg_selected.content_margin_bottom = 9.0

func _apply_segment_button(btn: Button, selected: bool) -> void:
	if selected:
		btn.add_theme_stylebox_override("normal", _seg_selected)
		btn.add_theme_stylebox_override("hover", _seg_selected)
		btn.add_theme_stylebox_override("focus", _seg_selected)
		btn.add_theme_stylebox_override("pressed", _seg_selected)
		var dark := Color(0.08, 0.09, 0.12, 1.0)
		btn.add_theme_color_override("font_color", dark)
		btn.add_theme_color_override("font_hover_color", dark)
		btn.add_theme_color_override("font_focus_color", dark)
		btn.add_theme_color_override("font_pressed_color", dark)
	else:
		btn.add_theme_stylebox_override("normal", _seg_unselected)
		btn.add_theme_stylebox_override("hover", _seg_unselected_hover)
		btn.add_theme_stylebox_override("focus", _seg_unselected_hover)
		btn.add_theme_stylebox_override("pressed", _seg_selected)
		var light := Color(1.0, 1.0, 1.0, 0.9)
		btn.add_theme_color_override("font_color", light)
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		btn.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.08, 0.09, 0.12, 1.0))

func _sync_from_state() -> void:
	_syncing = true
	master_slider.value = GameState.master_volume * 100.0
	engine_slider.value = GameState.engine_volume * 100.0
	sfx_slider.value = GameState.sfx_volume * 100.0
	_update_volume_labels()
	_apply_segment_button(track_cam_button, GameState.default_camera_pov == 0)
	_apply_segment_button(third_cam_button, GameState.default_camera_pov == 1)
	fullscreen_button.text = "On" if GameState.fullscreen else "Off"
	_syncing = false

func _update_volume_labels() -> void:
	master_value.text = "%d%%" % int(round(master_slider.value))
	engine_value.text = "%d%%" % int(round(engine_slider.value))
	sfx_value.text = "%d%%" % int(round(sfx_slider.value))

func _on_master_changed(val: float) -> void:
	if _syncing:
		return
	_update_volume_labels()
	GameState.set_master_volume(val / 100.0)

func _on_engine_changed(val: float) -> void:
	if _syncing:
		return
	_update_volume_labels()
	GameState.set_engine_volume(val / 100.0)

func _on_sfx_changed(val: float) -> void:
	if _syncing:
		return
	_update_volume_labels()
	GameState.set_sfx_volume(val / 100.0)

func _select_camera(mode_id: int) -> void:
	GameState.set_default_camera_pov(mode_id)
	_apply_segment_button(track_cam_button, GameState.default_camera_pov == 0)
	_apply_segment_button(third_cam_button, GameState.default_camera_pov == 1)

func _on_fullscreen_pressed() -> void:
	GameState.set_fullscreen(not GameState.fullscreen)
	_sync_from_state()
