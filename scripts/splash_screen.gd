extends Control

const NEXT_SCENE_PATH := "res://scenes/main_menu.tscn"

@export var background_mode: bool = false
@export var logo_margin_factor: float = 0.90
@export var fade_in_duration: float = 0.22
@export var fade_out_duration: float = 0.32
@export var skip_unlock_time: float = 0.35

@onready var background_rect: ColorRect = $Background
@onready var stage: Node2D = $LogoStage2D
@onready var fade_rect: ColorRect = $FadeOverlay

var _elapsed: float = 0.0
var _loaded_scene: PackedScene = null
var _load_failed: bool = false
var _waiting_for_load: bool = false
var _transitioning: bool = false

func _ready() -> void:
	_on_resized()
	resized.connect(_on_resized)

	if background_mode:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		background_rect.visible = false
		fade_rect.visible = false
		stage.enable_audio = false
		stage.showcase_idle_only = true
		stage.set_idle_showcase()
		return

	fade_rect.visible = true
	fade_rect.color = Color(0.098, 0.106, 0.129, 1.0)
	var fade_in := create_tween()
	fade_in.tween_property(fade_rect, "color:a", 0.0, fade_in_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	stage.intro_completed.connect(_on_intro_completed)

	var err := ResourceLoader.load_threaded_request(NEXT_SCENE_PATH)
	if err != OK:
		_load_failed = true

func _on_resized() -> void:
	if stage != null:
		stage.fit_to_viewport(size, logo_margin_factor)

func _process(delta: float) -> void:
	if background_mode:
		return

	_elapsed += delta
	_poll_threaded_load()

	if _waiting_for_load and (_loaded_scene != null or _load_failed):
		_waiting_for_load = false
		_perform_scene_switch()

func _poll_threaded_load() -> void:
	if _loaded_scene != null or _load_failed:
		return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(NEXT_SCENE_PATH, progress)
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			var res := ResourceLoader.load_threaded_get(NEXT_SCENE_PATH)
			if res is PackedScene:
				_loaded_scene = res
			else:
				_load_failed = true
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_load_failed = true

func _unhandled_input(event: InputEvent) -> void:
	if background_mode or _transitioning or _elapsed < skip_unlock_time:
		return

	var should_skip := false
	if event is InputEventKey and event.pressed and not event.echo:
		should_skip = true
	elif event is InputEventMouseButton and event.pressed:
		should_skip = true
	elif event is InputEventJoypadButton and event.pressed:
		should_skip = true

	if should_skip:
		get_viewport().set_input_as_handled()
		_begin_exit_transition(true)

func _on_intro_completed() -> void:
	if background_mode or _transitioning:
		return
	_begin_exit_transition(false)

func _begin_exit_transition(skipped: bool) -> void:
	if _transitioning:
		return
	_transitioning = true

	if skipped and stage != null:
		stage.play_skip_transition_sound()

	var dur := 0.20 if skipped else fade_out_duration
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_finish_transition)

func _finish_transition() -> void:
	_poll_threaded_load()
	if _loaded_scene != null or _load_failed:
		_perform_scene_switch()
	else:
		_waiting_for_load = true

func _perform_scene_switch() -> void:
	if _loaded_scene != null:
		get_tree().change_scene_to_packed(_loaded_scene)
	else:
		get_tree().change_scene_to_file(NEXT_SCENE_PATH)
