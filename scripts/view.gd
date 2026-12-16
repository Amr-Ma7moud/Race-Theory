extends Node3D

enum CameraMode { TRACK, THIRD_PERSON }

signal camera_mode_changed(mode: CameraMode)

@export_group("Properties")
@export var target: Vehicle
@export var camera_mode: CameraMode = CameraMode.TRACK

@export_group("Third Person")
@export var third_person_height: float = 1.2
@export var third_person_pitch_deg: float = -12.0
@export var third_person_distance_min: float = 5.5
@export var third_person_distance_max: float = 7.5
@export var third_person_fov_min: float = 55.0
@export var third_person_fov_max: float = 65.0
@export var third_person_far: float = 150.0

@onready var camera: Camera3D = $Camera

var track_basis: Basis
var track_fov: float
var track_far: float

func _ready():
	track_basis = global_basis.orthonormalized()
	track_fov = camera.fov
	track_far = camera.far

func _unhandled_input(event):
	if event.is_action_pressed("camera_toggle"):
		toggle_camera_mode()

func set_camera_mode(mode: CameraMode) -> void:
	if camera_mode == mode:
		return
	camera_mode = mode
	camera_mode_changed.emit(camera_mode)

func toggle_camera_mode() -> void:
	var next_mode = CameraMode.THIRD_PERSON if camera_mode == CameraMode.TRACK else CameraMode.TRACK
	set_camera_mode(next_mode)

# Functions

func _physics_process(delta):
	if target == null:
		return

	var speed_factor = clamp(abs(target.linear_speed), 0.0, 1.0)

	if camera_mode == CameraMode.TRACK:
		# Ease position towards target vehicle position
		position = position.lerp(target.get_vehicle_position(), clamp(delta * 4.0, 0.0, 1.0))
		global_basis = global_basis.orthonormalized().slerp(track_basis, clamp(delta * 6.0, 0.0, 1.0))

		# Zoom camera based on the speed of the vehicle
		var target_z = remap(speed_factor, 0.0, 1.0, 10.0, 20.0)
		camera.position.z = lerp(camera.position.z, target_z, clamp(delta * 2.0, 0.0, 1.0))
		camera.fov = lerp(camera.fov, track_fov, clamp(delta * 4.0, 0.0, 1.0))
		camera.far = lerp(camera.far, track_far, clamp(delta * 4.0, 0.0, 1.0))
	else:
		# Follow behind and slightly above the vehicle
		var target_pos = target.get_vehicle_position() + Vector3(0.0, third_person_height, 0.0)
		position = position.lerp(target_pos, clamp(delta * 10.0, 0.0, 1.0))

		var forward = target.get_vehicle_forward()
		forward.y = 0.0
		if forward.length_squared() > 0.0001:
			forward = forward.normalized()
			var desired_basis = Basis.looking_at(forward, Vector3.UP)
			desired_basis = desired_basis * Basis(Vector3.RIGHT, deg_to_rad(third_person_pitch_deg))
			global_basis = global_basis.orthonormalized().slerp(desired_basis.orthonormalized(), clamp(delta * 8.0, 0.0, 1.0))

		var target_z = remap(speed_factor, 0.0, 1.0, third_person_distance_min, third_person_distance_max)
		camera.position.z = lerp(camera.position.z, target_z, clamp(delta * 4.0, 0.0, 1.0))

		var target_fov = remap(speed_factor, 0.0, 1.0, third_person_fov_min, third_person_fov_max)
		camera.fov = lerp(camera.fov, target_fov, clamp(delta * 4.0, 0.0, 1.0))
		camera.far = lerp(camera.far, third_person_far, clamp(delta * 4.0, 0.0, 1.0))
