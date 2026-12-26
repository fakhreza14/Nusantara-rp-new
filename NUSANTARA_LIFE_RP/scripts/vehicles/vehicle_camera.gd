class_name NusantaraVehicleCamera
extends Node3D

## Kamera kendaraan Chase Cam sinematik (SpringArm3D) dan Interior/Kabin Cam
## dengan tampilan setir, dashboard instrumen, dan spion.

enum CamMode {
	CHASE = 0,
	INTERIOR = 1,
}

@export var sensitivity: float = 0.0045
@export var chase_distance: float = 5.6
@export var chase_height: float = 1.95

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var mode: int = CamMode.CHASE
var _orbit_yaw_offset: float = 0.0
var _orbit_pitch: float = -0.18
var _manual_orbit_timer: float = 0.0
var _interior_offset: Vector3 = Vector3(-0.38, 1.25, 0.02)
var _target_vehicle: VehicleBody3D = null
var _visual_ref: Node3D = null

func _ready() -> void:
	_apply_far_clip()
	if not SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.connect(_on_graphics_applied)

func _exit_tree() -> void:
	if SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.disconnect(_on_graphics_applied)

func _on_graphics_applied(_q: int) -> void:
	_apply_far_clip()

func _apply_far_clip() -> void:
	if camera != null:
		camera.far = SettingsManager.get_far_clip()
		camera.near = 0.035 if mode == CamMode.INTERIOR else 0.08

func setup(vehicle: VehicleBody3D, spec: Dictionary) -> void:
	_target_vehicle = vehicle
	_visual_ref = vehicle.find_child("VisualBody", false, false) as Node3D
	top_level = true
	var vid: String = str(spec.get("id", "sedan"))
	var body_len := float(spec["body_length"])
	var is_moto := bool(spec["is_motorcycle"])
	chase_distance = 3.5 if is_moto else maxf(5.3, body_len * 1.26)
	chase_height = 1.38 if is_moto else (float(spec["ground_clearance"]) + float(spec["hood_height"]) + float(spec["cabin_height"]) * 0.96)
	var w := float(spec["body_width"])
	var clearance := float(spec["ground_clearance"])
	var hood_h := float(spec["hood_height"])
	var cab_h := float(spec["cabin_height"])
	var cab_z := float(spec["cabin_z_offset"])
	var belt_y := clearance + hood_h
	var roof_y := belt_y + cab_h

	if is_moto:
		_interior_offset = Vector3(0.0, 1.18, -0.08)
	elif vid == "bus":
		var floor_y := clearance + 0.24
		_interior_offset = Vector3(-w * 0.26, floor_y + 1.05, body_len * 0.5 - 1.34)
	elif vid == "sports":
		_interior_offset = Vector3(-w * 0.22, minf(belt_y + 0.27, roof_y - 0.19), cab_z - 0.06)
	elif vid == "suv" or vid == "pickup":
		_interior_offset = Vector3(-w * 0.22, minf(belt_y + 0.28, roof_y - 0.22), cab_z - 0.02)
	else:
		_interior_offset = Vector3(-w * 0.22, minf(belt_y + 0.25, roof_y - 0.20), cab_z - 0.02)

	if spring_arm != null:
		spring_arm.margin = 0.25
		spring_arm.add_excluded_object(vehicle.get_rid())
	_apply_far_clip()

func snap_to_vehicle() -> void:
	if _target_vehicle == null or not is_instance_valid(_target_vehicle):
		return
	if mode == CamMode.INTERIOR:
		var cab_node: Node3D = _visual_ref if (_visual_ref != null and is_instance_valid(_visual_ref)) else _target_vehicle
		var cab_pos := cab_node.to_global(_interior_offset)
		var look_basis := Basis.from_euler(Vector3(_orbit_pitch, _orbit_yaw_offset, 0.0))
		var cam_basis := cab_node.global_transform.basis.orthonormalized() * Basis(Vector3.UP, PI) * look_basis
		global_transform = Transform3D(cam_basis, cab_pos)
	else:
		global_position = _target_vehicle.global_position + Vector3(0.0, chase_height, 0.0)
		rotation = Vector3(_orbit_pitch, _target_vehicle.global_rotation.y + PI + _orbit_yaw_offset, 0.0)
		if spring_arm != null:
			spring_arm.spring_length = chase_distance

func set_active(active: bool) -> void:
	camera.current = active
	if active:
		_orbit_yaw_offset = 0.0
		_orbit_pitch = -0.06 if mode == CamMode.INTERIOR else -0.17
		_sync_rider_visibility()
		_apply_far_clip()
		snap_to_vehicle()

func toggle_mode() -> int:
	mode = CamMode.INTERIOR if mode == CamMode.CHASE else CamMode.CHASE
	if mode == CamMode.INTERIOR:
		spring_arm.spring_length = 0.0
		_orbit_yaw_offset = 0.0
		_orbit_pitch = -0.06
	else:
		spring_arm.spring_length = chase_distance
		_orbit_pitch = -0.17
	_sync_rider_visibility()
	_apply_far_clip()
	return mode

func _sync_rider_visibility() -> void:
	if _target_vehicle != null:
		var rider := _target_vehicle.find_child("SeatedRider", true, false) as Node3D
		if rider != null:
			rider.visible = (mode != CamMode.INTERIOR)

func add_look_input(delta_xy: Vector2) -> void:
	_orbit_yaw_offset -= delta_xy.x * sensitivity
	if mode == CamMode.INTERIOR:
		_orbit_yaw_offset = clampf(_orbit_yaw_offset, deg_to_rad(-125.0), deg_to_rad(125.0))
		_orbit_pitch = clampf(_orbit_pitch - delta_xy.y * sensitivity, deg_to_rad(-32.0), deg_to_rad(26.0))
	else:
		_orbit_pitch = clampf(_orbit_pitch - delta_xy.y * sensitivity, deg_to_rad(-40.0), deg_to_rad(25.0))
	_manual_orbit_timer = 1.6

func _process(delta: float) -> void:
	if _target_vehicle == null or not camera.current:
		return

	if mode == CamMode.INTERIOR:
		spring_arm.spring_length = 0.0
		var cab_node: Node3D = _visual_ref if (_visual_ref != null and is_instance_valid(_visual_ref)) else _target_vehicle
		var cab_pos := cab_node.to_global(_interior_offset)
		var look_basis := Basis.from_euler(Vector3(_orbit_pitch, _orbit_yaw_offset, 0.0))
		var cam_basis := cab_node.global_transform.basis.orthonormalized() * Basis(Vector3.UP, PI) * look_basis
		global_transform = Transform3D(cam_basis, cab_pos)
		camera.fov = 78.0
		return

	rotation.z = lerpf(rotation.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))

	var veh_yaw := _target_vehicle.global_rotation.y + PI
	var speed := _target_vehicle.linear_velocity.length()
	if _manual_orbit_timer > 0.0:
		_manual_orbit_timer -= delta
	elif speed > 2.0:
		_orbit_yaw_offset = lerp_angle(_orbit_yaw_offset, 0.0, clampf(delta * 2.5, 0.0, 1.0))

	var steer_lag := clampf(-_target_vehicle.steering * 0.24 * clampf(speed / 14.0, 0.0, 1.0), -0.20, 0.20)
	var speed_pullback := clampf(speed * 0.04, 0.0, 0.95)
	spring_arm.spring_length = chase_distance + speed_pullback
	var anchor := _target_vehicle.global_position + Vector3(0, chase_height, 0)
	global_position = global_position.lerp(anchor, clampf(delta * 15.0, 0.0, 1.0))
	global_position.y = maxf(global_position.y, _target_vehicle.global_position.y + 0.65)
	rotation.y = lerp_angle(rotation.y, veh_yaw + _orbit_yaw_offset + steer_lag, clampf(delta * 8.8, 0.0, 1.0))
	rotation.x = lerpf(rotation.x, _orbit_pitch - clampf(speed * 0.0016, 0.0, 0.06), clampf(delta * 10.0, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, clampf(68.0 + speed * 0.42, 68.0, 86.0), clampf(delta * 6.0, 0.0, 1.0))
