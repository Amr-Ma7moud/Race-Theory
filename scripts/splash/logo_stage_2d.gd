extends Node2D

signal intro_completed

const CANVAS_SIZE := Vector2(1536.0, 1024.0)

@export_group("Timing")
@export var intro_duration: float = 4.0
@export var showcase_idle_only: bool = false
@export var loop_idle_motion: bool = true

@export_group("Audio")
@export var enable_audio: bool = true

@export_group("Feel")
@export var camera_shake_strength: float = 11.0
@export var tree_bounce_overshoot: float = 1.13
@export var title_fly_offset: float = 960.0

@onready var logo_root: Node2D = $LogoRoot
@onready var logo: Node2D = $LogoRoot/RaceTheoryLogo
@onready var car_path: Path2D = $LogoRoot/CarPath
@onready var car_follower: PathFollow2D = $LogoRoot/CarPath/CarFollower
@onready var dust_particles: GPUParticles2D = $LogoRoot/DustParticles
@onready var impact_ring: Sprite2D = $LogoRoot/ImpactRing
@onready var splash_animator: AnimationPlayer = $SplashAnimator

@onready var engine_audio: AudioStreamPlayer = $Audio/EngineAudio
@onready var skid_audio: AudioStreamPlayer = $Audio/SkidAudio
@onready var impact_audio: AudioStreamPlayer = $Audio/ImpactAudio
@onready var flag_audio: AudioStreamPlayer = $Audio/FlagAudio
@onready var transition_audio: AudioStreamPlayer = $Audio/TransitionAudio

@onready var _track: Sprite2D = logo.get_node("Track")
@onready var _flag_pole: Sprite2D = logo.get_node("Flag/Pole")
@onready var _flag_cloth: Sprite2D = logo.get_node("Flag/Cloth")
@onready var _env_bush: Sprite2D = logo.get_node("Environment/Bush")
@onready var _env_ground: Sprite2D = logo.get_node("Environment/Ground")
@onready var _env_tall_tree: Sprite2D = logo.get_node("Environment/TallTree")
@onready var _env_right_tree: Sprite2D = logo.get_node("Environment/RightTree")
@onready var _env_left_tree: Sprite2D = logo.get_node("Environment/LeftTree")
@onready var _race_text: Sprite2D = logo.get_node("RaceText")
@onready var _theory_text: Sprite2D = logo.get_node("TheoryText")
@onready var _car: Node2D = logo.get_node("Car")
@onready var _car_body: Sprite2D = logo.get_node("Car/Body")
@onready var _car_front_wheel: Sprite2D = logo.get_node("Car/FrontWheel")
@onready var _car_rear_wheel: Sprite2D = logo.get_node("Car/RearWheel")
@onready var _dust: Sprite2D = logo.get_node("Dust")

var _track_mat: ShaderMaterial
var _flag_mat: ShaderMaterial
var _wheel_front_mat: ShaderMaterial
var _wheel_rear_mat: ShaderMaterial

var _rest: Dictionary = {}
var _base_root_pos: Vector2 = Vector2.ZERO
var _punch_offset: Vector2 = Vector2.ZERO
var _idle_time: float = 0.0
var _in_final_idle: bool = false
var _prev_car_pos: Vector2 = Vector2.ZERO
var _wheel_phase: float = 0.0
var _active_tweens: Array[Tween] = []

var track_reveal: float = 1.0:
	set(value):
		track_reveal = clampf(value, 0.0, 1.0)
		if _track_mat != null:
			_track_mat.set_shader_parameter("track_reveal", track_reveal)

var markings_reveal: float = 1.0:
	set(value):
		markings_reveal = clampf(value, 0.0, 1.0)
		if _track_mat != null:
			_track_mat.set_shader_parameter("markings_reveal", markings_reveal)

var car_path_progress: float = 1.0:
	set(value):
		car_path_progress = clampf(value, 0.0, 1.0)
		if car_follower != null and _car != null:
			car_follower.progress_ratio = car_path_progress
			_car.position = car_follower.position

var car_drift_tilt: float = 0.0:
	set(value):
		car_drift_tilt = value
		if _car != null:
			_car.rotation_degrees = car_drift_tilt

var wheel_spin_intensity: float = 0.0:
	set(value):
		wheel_spin_intensity = clampf(value, 0.0, 1.0)
		if _wheel_front_mat != null:
			_wheel_front_mat.set_shader_parameter("spin_intensity", wheel_spin_intensity)
		if _wheel_rear_mat != null:
			_wheel_rear_mat.set_shader_parameter("spin_intensity", wheel_spin_intensity)

var flag_unfold: float = 1.0:
	set(value):
		flag_unfold = clampf(value, 0.0, 1.0)
		if _flag_mat != null:
			_flag_mat.set_shader_parameter("unfold_progress", flag_unfold)

var flag_wave_amp: float = 0.022:
	set(value):
		flag_wave_amp = value
		if _flag_mat != null:
			_flag_mat.set_shader_parameter("wave_amplitude", flag_wave_amp)

var camera_shake_amount: float = 0.0

func _ready() -> void:
	_capture_rest_transforms()
	_attach_shaders()
	_build_intro_animation()

	if showcase_idle_only:
		set_idle_showcase()
	else:
		play_intro()

func _exit_tree() -> void:
	_clear_active_tweens()
	_stop_all_audio()

func fit_to_viewport(viewport_size: Vector2, margin_factor: float = 0.90) -> void:
	if logo_root == null or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var s := minf(viewport_size.x / CANVAS_SIZE.x, viewport_size.y / CANVAS_SIZE.y) * margin_factor
	logo_root.scale = Vector2(s, s)
	_base_root_pos = (viewport_size - CANVAS_SIZE * s) * 0.5
	logo_root.position = _base_root_pos

func _capture_rest_transforms() -> void:
	var nodes: Array[Node2D] = [
		_track, _flag_pole, _flag_cloth,
		_env_bush, _env_ground, _env_tall_tree, _env_right_tree, _env_left_tree,
		_race_text, _theory_text, _car, _car_body, _car_front_wheel, _car_rear_wheel, _dust,
	]
	for n in nodes:
		_rest[n.get_instance_id()] = {
			"pos": n.position,
			"scale": n.scale,
			"rot": n.rotation,
		}

func _restore_node(n: Node2D) -> void:
	var data: Dictionary = _rest[n.get_instance_id()]
	n.position = data["pos"]
	n.scale = data["scale"]
	n.rotation = data["rot"]
	n.modulate = Color.WHITE
	n.visible = true

func _rest_pos(n: Node2D) -> Vector2:
	return _rest[n.get_instance_id()]["pos"]

func _rest_scale(n: Node2D) -> Vector2:
	return _rest[n.get_instance_id()]["scale"]

func _attach_shaders() -> void:
	var track_shader: Shader = load("res://assets/splash/track_reveal_2d.gdshader")
	_track_mat = ShaderMaterial.new()
	_track_mat.shader = track_shader
	_track.material = _track_mat

	var flag_shader: Shader = load("res://assets/splash/flag_wave_2d.gdshader")
	_flag_mat = ShaderMaterial.new()
	_flag_mat.shader = flag_shader
	_flag_cloth.material = _flag_mat

	var wheel_shader: Shader = load("res://assets/splash/wheel_spin_2d.gdshader")
	_wheel_front_mat = ShaderMaterial.new()
	_wheel_front_mat.shader = wheel_shader
	_car_front_wheel.material = _wheel_front_mat

	_wheel_rear_mat = ShaderMaterial.new()
	_wheel_rear_mat.shader = wheel_shader
	_car_rear_wheel.material = _wheel_rear_mat

func _build_intro_animation() -> void:
	var anim := Animation.new()
	var st := maxf(0.5, intro_duration / 4.0)
	anim.length = intro_duration

	# Phase 1: Track & markings reveal (0.0 - 0.6s)
	var tr_track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr_track, NodePath(".:track_reveal"))
	anim.track_set_interpolation_type(tr_track, Animation.INTERPOLATION_CUBIC)
	anim.track_insert_key(tr_track, 0.0, 0.0)
	anim.track_insert_key(tr_track, 0.45 * st, 1.0)

	var tr_mark := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr_mark, NodePath(".:markings_reveal"))
	anim.track_set_interpolation_type(tr_mark, Animation.INTERPOLATION_CUBIC)
	anim.track_insert_key(tr_mark, 0.0, 0.0)
	anim.track_insert_key(tr_mark, 0.20 * st, 0.0)
	anim.track_insert_key(tr_mark, 0.58 * st, 1.0)

	# Phase 2: Car curved path movement, wheel spin intensity, drift tilt & camera shake (0.6 - 1.8s)
	var tr_car := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr_car, NodePath(".:car_path_progress"))
	anim.track_set_interpolation_type(tr_car, Animation.INTERPOLATION_CUBIC)
	anim.track_insert_key(tr_car, 0.0, 0.0)
	anim.track_insert_key(tr_car, 0.58 * st, 0.0)
	anim.track_insert_key(tr_car, 1.12 * st, 0.58)
	anim.track_insert_key(tr_car, 1.52 * st, 0.90)
	anim.track_insert_key(tr_car, 1.78 * st, 1.0)

	var tr_tilt := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr_tilt, NodePath(".:car_drift_tilt"))
	anim.track_set_interpolation_type(tr_tilt, Animation.INTERPOLATION_CUBIC)
	anim.track_insert_key(tr_tilt, 0.0, 0.0)
	anim.track_insert_key(tr_tilt, 0.95 * st, -3.5)
	anim.track_insert_key(tr_tilt, 1.32 * st, -10.5)
	anim.track_insert_key(tr_tilt, 1.60 * st, 3.2)
	anim.track_insert_key(tr_tilt, 1.78 * st, 0.0)

	var tr_wheel := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr_wheel, NodePath(".:wheel_spin_intensity"))
	anim.track_insert_key(tr_wheel, 0.0, 0.0)
	anim.track_insert_key(tr_wheel, 0.58 * st, 1.0)
	anim.track_insert_key(tr_wheel, 1.48 * st, 0.9)
	anim.track_insert_key(tr_wheel, 1.78 * st, 0.0)

	var tr_shake := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr_shake, NodePath(".:camera_shake_amount"))
	anim.track_insert_key(tr_shake, 0.0, 0.0)
	anim.track_insert_key(tr_shake, 1.12 * st, 0.0)
	anim.track_insert_key(tr_shake, 1.38 * st, 1.0)
	anim.track_insert_key(tr_shake, 1.74 * st, 0.0)

	# Keyframed event cues across Phases 1-5
	var tr_events := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(tr_events, NodePath("."))
	_insert_method(anim, tr_events, 0.14 * st, "_animate_ground_in")
	_insert_method(anim, tr_events, 0.18 * st, "_bounce_env_node", [_env_bush])
	_insert_method(anim, tr_events, 0.25 * st, "_bounce_env_node", [_env_left_tree])
	_insert_method(anim, tr_events, 0.32 * st, "_bounce_env_node", [_env_tall_tree])
	_insert_method(anim, tr_events, 0.39 * st, "_bounce_env_node", [_env_right_tree])
	_insert_method(anim, tr_events, 0.58 * st, "_begin_car_entrance")
	_insert_method(anim, tr_events, 1.12 * st, "_begin_car_drift")
	_insert_method(anim, tr_events, 1.56 * st, "_trigger_stop_suspension")
	_insert_method(anim, tr_events, 1.72 * st, "_end_car_drift")
	_insert_method(anim, tr_events, 1.80 * st, "_animate_titles_in")
	_insert_method(anim, tr_events, 2.22 * st, "_trigger_title_impact")
	_insert_method(anim, tr_events, 2.50 * st, "_reveal_flagpole")
	_insert_method(anim, tr_events, 2.62 * st, "_unfold_flag")
	_insert_method(anim, tr_events, 3.00 * st, "_enter_final_idle")
	_insert_method(anim, tr_events, 3.68 * st, "_trigger_menu_transition")

	var lib := AnimationLibrary.new()
	lib.add_animation("intro", anim)
	if splash_animator.has_animation_library(""):
		splash_animator.remove_animation_library("")
	splash_animator.add_animation_library("", lib)

func _insert_method(anim: Animation, track_idx: int, time_sec: float, method_name: String, args: Array = []) -> void:
	anim.track_insert_key(track_idx, time_sec, {
		"method": method_name,
		"args": args,
	})

func play_intro() -> void:
	_clear_active_tweens()
	_stop_all_audio()
	_in_final_idle = false
	_idle_time = 0.0
	_wheel_phase = 0.0
	_punch_offset = Vector2.ZERO
	logo_root.position = _base_root_pos

	for n in [_track, _flag_pole, _flag_cloth, _env_bush, _env_ground, _env_tall_tree, _env_right_tree, _env_left_tree, _race_text, _theory_text, _car, _car_body, _car_front_wheel, _car_rear_wheel, _dust]:
		_restore_node(n)

	track_reveal = 0.0
	markings_reveal = 0.0
	car_path_progress = 0.0
	_prev_car_pos = _car.position
	car_drift_tilt = 0.0
	wheel_spin_intensity = 0.0
	flag_unfold = 0.0
	flag_wave_amp = 0.022
	camera_shake_amount = 0.0

	_env_ground.visible = false
	_env_ground.scale = Vector2(1.0, 0.02)
	for tree in [_env_bush, _env_left_tree, _env_tall_tree, _env_right_tree]:
		tree.visible = false
		tree.scale = Vector2.ZERO

	_car.visible = false
	_dust.visible = false
	_dust.modulate.a = 0.0
	_dust.scale = Vector2(0.3, 0.3)

	dust_particles.emitting = false
	dust_particles.restart()

	_race_text.visible = false
	_race_text.modulate.a = 0.0
	_race_text.position = _rest_pos(_race_text) + Vector2(-title_fly_offset, 24.0)

	_theory_text.visible = false
	_theory_text.modulate.a = 0.0
	_theory_text.position = _rest_pos(_theory_text) + Vector2(title_fly_offset, -24.0)

	impact_ring.visible = false
	impact_ring.scale = Vector2(0.25, 0.25)

	_flag_pole.visible = false
	_flag_pole.scale = Vector2(1.0, 0.02)
	_flag_cloth.visible = false

	splash_animator.play("intro")

func set_idle_showcase() -> void:
	_clear_active_tweens()
	_stop_all_audio()
	splash_animator.stop()

	for n in [_track, _flag_pole, _flag_cloth, _env_bush, _env_ground, _env_tall_tree, _env_right_tree, _env_left_tree, _race_text, _theory_text, _car, _car_body, _car_front_wheel, _car_rear_wheel, _dust]:
		_restore_node(n)

	track_reveal = 1.0
	markings_reveal = 1.0
	car_path_progress = 1.0
	car_drift_tilt = 0.0
	wheel_spin_intensity = 0.0
	flag_unfold = 1.0
	flag_wave_amp = 0.020
	camera_shake_amount = 0.0
	dust_particles.emitting = false
	impact_ring.visible = false
	_in_final_idle = true

func _process(delta: float) -> void:
	# Drive wheel face spin shader proportionally to Car movement
	if _car != null and _car.visible and wheel_spin_intensity > 0.001:
		var dist := _car.position.distance_to(_prev_car_pos)
		_prev_car_pos = _car.position
		_wheel_phase += dist * 0.065 + delta * 12.0 * wheel_spin_intensity
		_wheel_front_mat.set_shader_parameter("spin_phase", _wheel_phase)
		_wheel_rear_mat.set_shader_parameter("spin_phase", _wheel_phase)
		if dust_particles.emitting:
			dust_particles.position = _car.position + Vector2(155.0, 12.0)

	# Camera shake & impact punch decay
	_punch_offset = _punch_offset.lerp(Vector2.ZERO, clampf(delta * 15.0, 0.0, 1.0))
	var shake := Vector2.ZERO
	if camera_shake_amount > 0.005:
		var t := Time.get_ticks_msec() * 0.05
		shake = Vector2(
			sin(t * 1.9) * 0.65 + cos(t * 3.3) * 0.35,
			cos(t * 2.5) * 0.55
		) * (camera_shake_amount * camera_shake_strength)
	logo_root.position = _base_root_pos + shake + _punch_offset

	# Gentle vehicle idle movement in Phase 5 / main menu background
	if _in_final_idle and loop_idle_motion:
		_idle_time += delta
		var rest_body_pos := _rest_pos(_car_body)
		_car_body.position = rest_body_pos + Vector2(0.0, sin(_idle_time * 6.0) * 1.3)
		_car_body.rotation_degrees = sin(_idle_time * 2.6) * 0.35

func _animate_ground_in() -> void:
	_env_ground.visible = true
	var tw := _make_tween()
	tw.tween_property(_env_ground, "scale", _rest_scale(_env_ground), 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _bounce_env_node(node: Node2D) -> void:
	if node == null:
		return
	var target := _rest_scale(node)
	node.visible = true
	node.scale = Vector2(0.1, 0.05)
	var tw := _make_tween()
	tw.tween_property(node, "scale", target * tree_bounce_overshoot, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", target, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _begin_car_entrance() -> void:
	_car.visible = true
	_prev_car_pos = _car.position
	if not enable_audio or engine_audio == null:
		return
	engine_audio.volume_db = -14.0
	engine_audio.pitch_scale = 0.88
	engine_audio.play()
	var tw := _make_tween()
	tw.set_parallel(true)
	tw.tween_property(engine_audio, "volume_db", -5.5, 0.24)
	tw.tween_property(engine_audio, "pitch_scale", 1.75, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _begin_car_drift() -> void:
	dust_particles.position = _car.position + Vector2(155.0, 12.0)
	dust_particles.emitting = true

	# Reveal the stylized logo dust burst in sync with the drift
	_dust.visible = true
	_dust.modulate.a = 0.0
	_dust.scale = Vector2(0.28, 0.28)
	var tw_dust := _make_tween()
	tw_dust.set_parallel(true)
	tw_dust.tween_property(_dust, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_dust.tween_property(_dust, "scale", _rest_scale(_dust) * 1.08, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_dust.chain().tween_property(_dust, "scale", _rest_scale(_dust), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if not enable_audio:
		return
	if skid_audio != null:
		skid_audio.volume_db = -18.0
		skid_audio.pitch_scale = 1.16
		skid_audio.play()
		var tw_skid := _make_tween()
		tw_skid.set_parallel(true)
		tw_skid.tween_property(skid_audio, "volume_db", -5.0, 0.14)
		tw_skid.tween_property(skid_audio, "pitch_scale", 0.92, 0.48)
	if engine_audio != null and engine_audio.playing:
		var tw_eng := _make_tween()
		tw_eng.tween_property(engine_audio, "pitch_scale", 0.84, 0.45).set_trans(Tween.TRANS_SINE)

func _trigger_stop_suspension() -> void:
	var rest_pos := _rest_pos(_car_body)
	var tw := _make_tween()
	tw.set_parallel(true)
	tw.tween_property(_car_body, "position", rest_pos + Vector2(-4.0, 10.0), 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_car_body, "rotation_degrees", -4.2, 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(_car_body, "position", rest_pos + Vector2(2.0, -5.0), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_car_body, "rotation_degrees", 1.8, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(_car_body, "position", rest_pos, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_car_body, "rotation_degrees", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _end_car_drift() -> void:
	dust_particles.emitting = false
	if skid_audio != null and skid_audio.playing:
		var tw := _make_tween()
		tw.tween_property(skid_audio, "volume_db", -42.0, 0.22)
		tw.chain().tween_callback(skid_audio.stop)
	if engine_audio != null and engine_audio.playing:
		var tw_eng := _make_tween()
		tw_eng.set_parallel(true)
		tw_eng.tween_property(engine_audio, "volume_db", -20.0, 0.45)
		tw_eng.tween_property(engine_audio, "pitch_scale", 0.68, 0.45)

func _animate_titles_in() -> void:
	var race_end := _rest_pos(_race_text)
	var theory_end := _rest_pos(_theory_text)
	_race_text.visible = true
	_theory_text.visible = true

	var tw := _make_tween()
	tw.set_parallel(true)
	tw.tween_property(_race_text, "modulate:a", 1.0, 0.20)
	tw.tween_property(_theory_text, "modulate:a", 1.0, 0.20)
	tw.tween_property(_race_text, "position", race_end + Vector2(34.0, -3.0), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_theory_text, "position", theory_end + Vector2(-34.0, 3.0), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(_race_text, "position", race_end, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_theory_text, "position", theory_end, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _trigger_title_impact() -> void:
	if enable_audio and impact_audio != null:
		impact_audio.volume_db = -4.0
		impact_audio.pitch_scale = 1.02
		impact_audio.play()

	_punch_offset = Vector2(0.0, 9.0)

	var race_rest := _rest_scale(_race_text)
	var theory_rest := _rest_scale(_theory_text)
	var tw := _make_tween()
	tw.set_parallel(true)
	tw.tween_property(_race_text, "scale", race_rest * 1.045, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_theory_text, "scale", theory_rest * 1.045, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_race_text, "modulate", Color(1.22, 1.18, 1.08, 1.0), 0.08)
	tw.tween_property(_theory_text, "modulate", Color(1.22, 1.18, 1.08, 1.0), 0.08)
	tw.chain().set_parallel(true)
	tw.tween_property(_race_text, "scale", race_rest, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_theory_text, "scale", theory_rest, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_race_text, "modulate", Color.WHITE, 0.20)
	tw.tween_property(_theory_text, "modulate", Color.WHITE, 0.20)

	impact_ring.visible = true
	impact_ring.scale = Vector2(0.45, 0.45)
	impact_ring.modulate = Color(1.0, 0.92, 0.72, 0.72)
	var tw_ring := _make_tween()
	tw_ring.set_parallel(true)
	tw_ring.tween_property(impact_ring, "scale", Vector2(3.6, 2.8), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_ring.tween_property(impact_ring, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_ring.chain().tween_callback(func() -> void: impact_ring.visible = false)

func _reveal_flagpole() -> void:
	_flag_pole.visible = true
	_flag_pole.scale = Vector2(1.0, 0.02)
	var tw := _make_tween()
	tw.tween_property(_flag_pole, "scale", _rest_scale(_flag_pole), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _unfold_flag() -> void:
	_flag_cloth.visible = true
	flag_unfold = 0.0
	if enable_audio and flag_audio != null:
		flag_audio.volume_db = -3.0
		flag_audio.play()
	var tw := _make_tween()
	tw.tween_property(self, "flag_unfold", 1.0, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _enter_final_idle() -> void:
	_in_final_idle = true

func _trigger_menu_transition() -> void:
	if enable_audio and transition_audio != null:
		transition_audio.volume_db = -5.0
		transition_audio.play()
	if engine_audio != null and engine_audio.playing:
		var tw := _make_tween()
		tw.tween_property(engine_audio, "volume_db", -48.0, 0.28)
		tw.chain().tween_callback(engine_audio.stop)
	intro_completed.emit()

func play_skip_transition_sound() -> void:
	_stop_all_audio()
	if enable_audio and transition_audio != null:
		transition_audio.volume_db = -6.0
		transition_audio.play()

func _make_tween() -> Tween:
	var tw := create_tween()
	_active_tweens.append(tw)
	return tw

func _clear_active_tweens() -> void:
	for tw in _active_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_tweens.clear()

func _stop_all_audio() -> void:
	for player in [engine_audio, skid_audio, impact_audio, flag_audio, transition_audio]:
		if player != null and player.playing:
			player.stop()
