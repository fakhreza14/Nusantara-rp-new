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
var _normal_spring_len: float = 4.1

var _shop_mode: bool = false
var _shop_blend: float = 0.0
var _shop_base_yaw: float = 0.0
var _shop_rotate_deg: float = 0.0
var _shop_zoom_norm: float = 0.35
var _shop_height_norm: float = 0.62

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
	if _shop_mode:
		return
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

func set_clothing_shop_mode(enabled: bool, char_world_yaw: float = 0.0) -> void:
	_shop_mode = enabled
	if enabled:
		_shop_base_yaw = wrapf(char_world_yaw + PI, -PI, PI)
		_shop_rotate_deg = 0.0
	else:
		_shop_rotate_deg = 0.0

func set_shop_camera_params(zoom_norm: float, height_norm: float, rotate_deg: float) -> void:
	_shop_zoom_norm = clampf(zoom_norm, 0.0, 1.0)
	_shop_height_norm = clampf(height_norm, 0.0, 1.0)
	_shop_rotate_deg = rotate_deg

func is_clothing_shop_mode() -> bool:
	return _shop_mode

func get_flat_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)

func update_follow(target_pos: Vector3, delta: float) -> void:
	var blend_goal := 1.0 if _shop_mode else 0.0
	_shop_blend = lerpf(_shop_blend, blend_goal, clampf(delta * 5.2, 0.0, 1.0))
	if absf(_shop_blend - blend_goal) < 0.002:
		_shop_blend = blend_goal

	var normal_right := Vector3(cos(_yaw), 0.0, -sin(_yaw)) * 0.24
	var normal_pos := target_pos + Vector3(0.0, _target_height + _jump_vert_offset, 0.0) + normal_right

	if _shop_blend <= 0.001:
		global_position = global_position.lerp(normal_pos, clampf(delta * follow_speed, 0.0, 1.0))
		rotation.y = lerp_angle(rotation.y, _yaw, clampf(delta * 20.0, 0.0, 1.0))
		rotation.x = lerpf(rotation.x, _pitch, clampf(delta * 20.0, 0.0, 1.0))
		spring_arm.spring_length = lerpf(spring_arm.spring_length, _normal_spring_len, clampf(delta * 8.0, 0.0, 1.0))
		camera.fov = lerpf(camera.fov, _target_fov, clampf(delta * 8.0, 0.0, 1.0))
		return

	# Transisi halus ke framing Toko Pakaian (karakter di kanan layar, panel library di kiri)
	var ease_t := _shop_blend * _shop_blend * (3.0 - 2.0 * _shop_blend)
	var shop_yaw := _shop_base_yaw + deg_to_rad(_shop_rotate_deg)
	var shop_pitch := lerpf(-0.04, -0.09, 1.0 - _shop_height_norm)
	var shop_dist := lerpf(3.15, 1.08, _shop_zoom_norm)
	var shop_look_y := lerpf(0.36, 1.62, _shop_height_norm)
	var shop_fov := lerpf(54.0, 44.0, _shop_zoom_norm)

	# Geser titik pandang kamera ke KIRI sehingga karakter berdiri jelas di sisi KANAN layar
	var cam_right := Vector3(cos(shop_yaw), 0.0, -sin(shop_yaw))
	var side_shift := cam_right * (-0.32 * (shop_dist / 2.2) - 0.14)
	var shop_pos := target_pos + Vector3(0.0, shop_look_y, 0.0) + side_shift

	var blended_pos := normal_pos.lerp(shop_pos, ease_t)
	var blended_yaw := lerp_angle(_yaw, shop_yaw, ease_t)
	var blended_pitch := lerpf(_pitch, shop_pitch, ease_t)
	var blended_dist := lerpf(_normal_spring_len, shop_dist, ease_t)
	var blended_fov := lerpf(_target_fov, shop_fov, ease_t)

	global_position = global_position.lerp(blended_pos, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, blended_yaw, clampf(delta * 14.0, 0.0, 1.0))
	rotation.x = lerpf(rotation.x, blended_pitch, clampf(delta * 14.0, 0.0, 1.0))
	spring_arm.spring_length = lerpf(spring_arm.spring_length, blended_dist, clampf(delta * 10.0, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, blended_fov, clampf(delta * 8.0, 0.0, 1.0))
