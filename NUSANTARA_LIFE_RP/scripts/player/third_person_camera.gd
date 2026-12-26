class_name ThirdPersonCamera
extends Node3D

## Kamera Third-Person dengan SpringArm3D anti-tembus dinding,
## kontrol sentuh geser halus, dan penyesuaian ketinggian saat jongkok/sprint.

@export var sensitivity: float = 0.0045
@export var min_pitch_deg: float = -52.0
@export var max_pitch_deg: float = 62.0
@export var follow_speed: float = 14.0
@export var standing_height: float = 1.48
@export var crouch_height: float = 0.86

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _yaw: float = 0.0
var _pitch: float = -0.22
var _target_height: float = 1.48
var _target_fov: float = 64.0
var _jump_vert_offset: float = 0.0

func _ready() -> void:
	top_level = true
	spring_arm.spring_length = 4.1
	spring_arm.margin = 0.25
	rotation = Vector3(_pitch, _yaw, 0.0)
	_apply_far_clip()
	if not SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.connect(_on_graphics_applied)

func _exit_tree() -> void:
	if SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.disconnect(_on_graphics_applied)

func add_excluded_rid(rid: RID) -> void:
	if spring_arm != null:
		spring_arm.add_excluded_object(rid)

func _on_graphics_applied(_q: int) -> void:
	_apply_far_clip()

func _apply_far_clip() -> void:
	if camera != null:
		camera.far = SettingsManager.get_far_clip()

func get_pitch() -> float:
	return _pitch

func snap_to_yaw(yaw_rad: float) -> void:
	_yaw = yaw_rad
	rotation.y = yaw_rad

func add_look_input(delta_xy: Vector2) -> void:
	_yaw -= delta_xy.x * sensitivity
	_pitch = clampf(
		_pitch - delta_xy.y * sensitivity,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)

func set_crouch(crouching: bool) -> void:
	_target_height = crouch_height if crouching else standing_height

func set_sprint(sprinting: bool) -> void:
	_target_fov = 70.0 if sprinting else 62.0

func set_vertical_offset(y_off: float) -> void:
	_jump_vert_offset = clampf(y_off, -0.25, 0.20)

func get_flat_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)

func update_follow(target_pos: Vector3, delta: float) -> void:
	var shoulder_right := Vector3(cos(_yaw), 0.0, -sin(_yaw)) * 0.24
	var desired := target_pos + Vector3(0.0, _target_height + _jump_vert_offset, 0.0) + shoulder_right
	global_position = global_position.lerp(desired, clampf(delta * follow_speed, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _yaw, clampf(delta * 20.0, 0.0, 1.0))
	rotation.x = lerpf(rotation.x, _pitch, clampf(delta * 20.0, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, _target_fov, clampf(delta * 8.0, 0.0, 1.0))
