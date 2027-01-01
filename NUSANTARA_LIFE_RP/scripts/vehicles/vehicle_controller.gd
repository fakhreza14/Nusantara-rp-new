class_name NusantaraVehicle
extends VehicleBody3D

## Kendaraan 3D lengkap dengan fisika VehicleBody3D, downforce & anti-roll stabil,
## pintu & bagasi interaktif, lampu sein/hazard/rem/mundur, kerusakan mesin & asap,
## serta partikel debu jalan dan percikan air.

signal telemetry_updated(speed_kmh: int, gear_label: String, rpm_norm: float)
signal vehicle_status_updated(veh_hp: float, signal_mode: int, signal_blink_on: bool, doors_open: bool, trunk_open: bool)
signal driver_exited(player: Node3D)
signal vehicle_destroyed(vehicle: NusantaraVehicle, reason: String)

enum TurnSignal {
	OFF = 0,
	LEFT = 1,
	RIGHT = 2,
	HAZARD = 3,
}

@export var vehicle_type: NusantaraVehicleSpecs.VehicleType = NusantaraVehicleSpecs.VehicleType.SEDAN
@export var custom_color: Color = Color(0, 0, 0, 0)
@export var is_locked: bool = true
@export var owner_id: String = ""
@export var plate_number: String = ""
@export var is_terminal_bus: bool = false
@export var bus_route_id: String = ""
@export var bus_bay_num: int = 0
@export var is_depot_sweeper: bool = false
@export var sweeper_route_id: String = ""
@export var sweeper_bay_num: int = 0
var _home_pos: Vector3 = Vector3.ZERO
var _home_yaw_deg: float = 0.0

@onready var vehicle_camera: NusantaraVehicleCamera = $VehicleCamera

var _spec: Dictionary = {}
var _visual_root: Node3D = null
var _steering_wheel: Node3D = null
var _door_driver_pivot: Node3D = null
var _door_pass_pivot: Node3D = null
var _trunk_pivot: Node3D = null
var _front_bumper: Node3D = null
var _pedal_gas_pivot: Node3D = null
var _pedal_brake_pivot: Node3D = null
var _shifter_pivot: Node3D = null
var _speed_needle_pivot: Node3D = null
var _rpm_needle_pivot: Node3D = null
var _cabin_light: OmniLight3D = null
var _wiper_l: Node3D = null
var _wiper_r: Node3D = null

var _headlight_mat: StandardMaterial3D = null
var _taillight_mat: StandardMaterial3D = null
var _reverse_light_mat: StandardMaterial3D = null
var _turn_left_mat: StandardMaterial3D = null
var _turn_right_mat: StandardMaterial3D = null
var _dash_glow_mat: StandardMaterial3D = null
var _ac_panel_mat: StandardMaterial3D = null
var _headlights_spot: Array[SpotLight3D] = []
var _custom_wheel_brakes: Array = []
var _interact_trigger: InteractableObject = null
var _env_ctrl_ref: NusantaraEnvironmentController = null

var _dust_particles: GPUParticles3D = null
var _splash_particles: GPUParticles3D = null
var _smoke_particles: GPUParticles3D = null
var _vehicle_audio: NusantaraVehicleAudio = null

var _driver: Node3D = null
var _rider_visual: CharacterAnimator = null
var _driver_seat_pos: Vector3 = Vector3(0, 0.6, -0.2)
var _prev_speed: float = 0.0
var _prev_fwd_speed: float = 0.0
var _throttle_input: float = 0.0
var _brake_input: float = 0.0
var _steer_input: float = 0.0
var _current_steer: float = 0.0
var _body_pitch_anim: float = 0.0
var _body_roll_anim: float = 0.0
var _wiper_phase: float = 0.0
var _headlights_on: bool = true

var _doors_open: bool = false
var _trunk_open: bool = false
var _auto_door_timer: float = 0.0
var _sequence_door_open: bool = false

var _turn_signal: int = TurnSignal.OFF
var _signal_timer: float = 0.0
var _signal_blink_on: bool = false
var _signal_steer_armed: bool = false

var vehicle_health: float = 100.0
var fuel: float = 100.0
const FUEL_BURN_PER_SEC: float = 0.24
var _current_gear: int = 1
var _gear_label: String = "N"
var _rpm_norm: float = 0.15
var _status_emit_timer: float = 0.0
var _lod_timer: float = 0.0
var _is_distant_lod: bool = false
var _upside_down_timer: float = 0.0
var _water_submerge_timer: float = 0.0
var _is_destroyed: bool = false
var _parked_freeze_timer: float = 0.0
var _telemetry_timer: float = 0.0
var _last_tel_speed: int = -1
var _last_tel_gear: String = ""
var _last_tel_rpm: float = -1.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	can_sleep = true

	_spec = NusantaraVehicleSpecs.get_spec(vehicle_type)
	mass = float(_spec["mass"])
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.20 if bool(_spec["is_motorcycle"]) else -0.14, 0)

	var paint: Color = custom_color if custom_color.a > 0.1 else _spec["default_color"]
	var built := NusantaraVehicleBuilder.build_vehicle(self, vehicle_type, paint)
	_visual_root = built.get("visual_root") as Node3D
	_steering_wheel = built.get("steering_wheel") as Node3D
	_driver_seat_pos = built["driver_seat_pos"]
	_headlight_mat = built["headlight_mat"]
	_taillight_mat = built["taillight_mat"]
	_reverse_light_mat = built.get("reverse_light_mat") as StandardMaterial3D
	_turn_left_mat = built.get("turn_left_mat") as StandardMaterial3D
	_turn_right_mat = built.get("turn_right_mat") as StandardMaterial3D
	_dash_glow_mat = built.get("dash_glow_mat") as StandardMaterial3D
	_ac_panel_mat = built.get("ac_panel_mat") as StandardMaterial3D
	_headlights_spot = built["headlights_spot"]
	_custom_wheel_brakes = built.get("custom_wheel_brakes", [])
	_door_driver_pivot = built.get("door_driver_pivot") as Node3D
	_door_pass_pivot = built.get("door_pass_pivot") as Node3D
	_trunk_pivot = built.get("trunk_pivot") as Node3D
	_front_bumper = built.get("front_bumper") as Node3D
	_pedal_gas_pivot = built.get("pedal_gas_pivot") as Node3D
	_pedal_brake_pivot = built.get("pedal_brake_pivot") as Node3D
	_shifter_pivot = built.get("shifter_pivot") as Node3D
	_speed_needle_pivot = built.get("speed_needle_pivot") as Node3D
	_rpm_needle_pivot = built.get("rpm_needle_pivot") as Node3D
	_cabin_light = built.get("cabin_light") as OmniLight3D
	_wiper_l = built.get("wiper_l") as Node3D
	_wiper_r = built.get("wiper_r") as Node3D

	if get_tree() != null and get_tree().current_scene != null:
		_env_ctrl_ref = get_tree().current_scene.find_child("EnvironmentController", true, false) as NusantaraEnvironmentController

	if vehicle_camera != null:
		vehicle_camera.setup(self, _spec)
		vehicle_camera.set_active(false)

	_setup_enter_trigger()
	_setup_fx_particles()
	_setup_vehicle_audio()
	_apply_headlights(false)
	_update_turn_signal_visuals()
	# Rem parkir awal saat belum ada pengemudi
	brake = float(_spec["max_brake_force"]) * 0.45

func _setup_vehicle_audio() -> void:
	_vehicle_audio = NusantaraVehicleAudio.new()
	_vehicle_audio.name = "VehicleAudio3D"
	_vehicle_audio.position = Vector3(0.0, 0.85, 0.45)
	add_child(_vehicle_audio)
	_vehicle_audio.setup(vehicle_type)

func play_horn() -> void:
	if _vehicle_audio != null:
		_vehicle_audio.play_horn()

func _setup_enter_trigger() -> void:
	_interact_trigger = InteractableObject.new()
	_interact_trigger.name = "VehicleEnterTrigger"
	_interact_trigger.interact_type = InteractableObject.InteractType.ENTER_VEHICLE
	_interact_trigger.prompt_label = "Naik " + str(_spec["display_name"])
	_interact_trigger.target_vehicle = self

	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = maxf(2.5, float(_spec["body_width"]) * 1.45)
	cs.shape = sph
	_interact_trigger.add_child(cs)
	_interact_trigger.position = Vector3(0, 0.9, 0)
	add_child(_interact_trigger)
	_refresh_enter_prompt()

func _refresh_enter_prompt() -> void:
	if _interact_trigger == null or not is_instance_valid(_interact_trigger):
		return
	if is_terminal_bus:
		var r_data := NusantaraMapData.find_bus_route(bus_route_id)
		var r_lbl := str(r_data.get("short_name", "Rute %d" % bus_bay_num))
		_interact_trigger.prompt_label = "Ambil Bus — %s" % r_lbl
		return
	if is_depot_sweeper:
		var sw_data := NusantaraMapData.find_sweeper_route(sweeper_route_id)
		var sw_lbl := str(sw_data.get("short_name", "Jalur %d" % sweeper_bay_num))
		_interact_trigger.prompt_label = "Ambil Sweeper — %s" % sw_lbl
		return
	var vname := str(_spec.get("display_name", "Kendaraan"))
	if not plate_number.is_empty():
		vname = "%s [%s]" % [vname, plate_number]
	if is_locked:
		if bool(get_meta("is_dealer_display", false)):
			_interact_trigger.prompt_label = "Lihat Dealer — " + vname
		else:
			_interact_trigger.prompt_label = "[TERKUNCI] " + vname
	else:
		_interact_trigger.prompt_label = "Naik " + vname

func register_terminal_home(pos: Vector3, yaw_deg: float, route_id: String, bay_num: int) -> void:
	is_terminal_bus = true
	bus_route_id = route_id
	bus_bay_num = bay_num
	_home_pos = pos
	_home_yaw_deg = yaw_deg
	is_locked = false
	_refresh_enter_prompt()

func register_sweeper_home(pos: Vector3, yaw_deg: float, route_id: String, bay_num: int) -> void:
	is_depot_sweeper = true
	sweeper_route_id = route_id
	sweeper_bay_num = bay_num
	_home_pos = pos
	_home_yaw_deg = yaw_deg
	is_locked = false
	_refresh_enter_prompt()

func reset_to_home() -> void:
	if _home_pos == Vector3.ZERO:
		return
	_throttle_input = 0.0
	_brake_input = 0.0
	_steer_input = 0.0
	_current_steer = 0.0
	steering = 0.0
	engine_force = 0.0
	brake = float(_spec.get("max_brake_force", 200.0)) * 0.65
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = _home_pos
	global_rotation_degrees = Vector3(0.0, _home_yaw_deg, 0.0)
	force_update_transform()
	fuel = 100.0
	repair_vehicle()
	_doors_open = false
	_sequence_door_open = false
	_auto_door_timer = 0.0
	_parked_freeze_timer = 0.0
	freeze = false
	sleeping = false
	_refresh_enter_prompt()

func set_locked(locked: bool) -> void:
	is_locked = locked
	_refresh_enter_prompt()
	_emit_status()

func is_vehicle_locked() -> bool:
	return is_locked

func is_owned_by(acc_id: String) -> bool:
	return not owner_id.is_empty() and owner_id == acc_id

func can_enter(acc_id: String, admin_flag: bool) -> bool:
	if admin_flag:
		return true
	if is_terminal_bus or is_depot_sweeper:
		return true
	if is_locked:
		return false
	if owner_id.is_empty():
		return false
	return owner_id == acc_id

func _setup_fx_particles() -> void:
	var rear_z := float(_spec["wheelbase_rear"])
	var clearance := float(_spec["ground_clearance"])
	var front_z := float(_spec["body_length"]) * 0.44
	var hood_y := clearance + float(_spec["hood_height"]) * 0.92

	# Partikel debu jalan/ban belakang (ringan untuk Android)
	_dust_particles = _make_particle_node("TireDustFX", 24, 0.55, Color(0.68, 0.60, 0.48, 0.42), 0.32, Vector3(0, 1.4, -1.5))
	_dust_particles.position = Vector3(0, 0.16, rear_z)
	add_child(_dust_particles)

	# Partikel percikan air saat menerjang genangan / tepi pantai
	_splash_particles = _make_particle_node("WaterSplashFX", 26, 0.45, Color(0.84, 0.94, 1.0, 0.62), 0.24, Vector3(0, 3.8, -1.2))
	_splash_particles.position = Vector3(0, 0.20, rear_z * 0.5)
	add_child(_splash_particles)

	# Partikel asap radiator saat kendaraan rusak (< 45% HP)
	_smoke_particles = _make_particle_node("EngineSmokeFX", 20, 1.15, Color(0.18, 0.18, 0.20, 0.55), 0.36, Vector3(0, 2.2, -0.4))
	_smoke_particles.position = Vector3(0, hood_y, front_z * 0.72)
	add_child(_smoke_particles)

func _make_particle_node(p_name: String, amt: int, life: float, col: Color, size_v: float, dir_vel: Vector3) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = p_name
	gp.amount = amt
	gp.lifetime = life
	gp.emitting = false
	gp.visible = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.55, 0.08, 0.25)
	pm.direction = dir_vel.normalized()
	pm.spread = 28.0
	pm.initial_velocity_min = dir_vel.length() * 0.7
	pm.initial_velocity_max = dir_vel.length() * 1.3
	pm.gravity = Vector3(0, 0.6, 0) if col.r < 0.25 else Vector3(0, -4.5, 0)
	gp.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = size_v * 0.5
	sm.height = size_v
	sm.radial_segments = 6
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	gp.draw_pass_1 = sm
	return gp

func get_display_name() -> String:
	return str(_spec.get("display_name", "Kendaraan"))

func has_doors() -> bool:
	return _door_driver_pivot != null

func has_trunk() -> bool:
	return _trunk_pivot != null

func is_doors_open() -> bool:
	return _doors_open

func is_trunk_open() -> bool:
	return _trunk_open

func get_turn_signal() -> int:
	return _turn_signal

func get_health() -> float:
	return vehicle_health

func get_driver() -> Node3D:
	return _driver

func get_visual_root() -> Node3D:
	return _visual_root

func is_motorcycle() -> bool:
	return bool(_spec.get("is_motorcycle", false))

func is_bus() -> bool:
	return vehicle_type == NusantaraVehicleSpecs.VehicleType.BUS

func set_sequence_door(open: bool) -> void:
	_sequence_door_open = open
	if open:
		_auto_door_timer = 0.0

func get_entry_anchors() -> Dictionary:
	var is_moto := is_motorcycle()
	var bus := is_bus()
	var side_sign: float = 1.0 if bus else -1.0
	var body_w := float(_spec.get("body_width", 1.84))
	var cab_z := float(_spec.get("cabin_z_offset", -0.20))
	var cab_l := float(_spec.get("cabin_length", 2.18))
	var cab_front := cab_z + cab_l * 0.50
	var door_len := clampf(cab_l * 0.52, 0.92, 1.18)
	var door_hinge_z := cab_front - 0.06
	var handle_z := door_hinge_z - door_len * 0.72
	if bus:
		var front_z := float(_spec.get("body_length", 8.4)) * 0.5
		handle_z = front_z - 1.48

	var stand_local := Vector3(-0.74, 0.0, -0.22) if is_moto else Vector3(side_sign * (body_w * 0.5 + 0.56), 0.0, handle_z)
	var sill_local := Vector3(-0.34, 0.05, -0.22) if is_moto else Vector3(side_sign * (body_w * 0.42), float(_spec.get("ground_clearance", 0.23)), handle_z + 0.10)

	var stand_world: Vector3 = to_global(stand_local)
	stand_world.y = _sample_ground_y(stand_world, global_position.y)
	var sill_world: Vector3 = to_global(sill_local)
	sill_world.y = stand_world.y + 0.06

	var seat_parent: Node3D = _visual_root if (_visual_root != null and is_instance_valid(_visual_root)) else self
	var seat_p := _driver_seat_pos
	if not is_moto:
		var roof_y: float = float(_spec.get("ground_clearance", 0.23)) + float(_spec.get("hood_height", 0.6)) + float(_spec.get("cabin_height", 0.72)) - 0.10
		seat_p.y = minf(seat_p.y, roof_y - 0.85)
	var seat_world: Vector3 = seat_parent.to_global(seat_p)

	var exit_world: Vector3 = _find_safe_exit_position()
	exit_world.y = _sample_ground_y(exit_world, stand_world.y)

	var to_door: Vector3 = (global_transform.basis * Vector3(-side_sign, 0.0, 0.0))
	to_door.y = 0.0
	if to_door.length_squared() < 0.001:
		to_door = Vector3.RIGHT
	to_door = to_door.normalized()
	var door_face_yaw := atan2(-to_door.x, -to_door.z)

	var veh_fwd: Vector3 = global_transform.basis.z
	veh_fwd.y = 0.0
	if veh_fwd.length_squared() < 0.001:
		veh_fwd = Vector3.BACK
	veh_fwd = veh_fwd.normalized()
	var seat_yaw := atan2(-veh_fwd.x, -veh_fwd.z)

	return {
		"is_moto": is_moto,
		"side_sign": side_sign,
		"stand_pos": stand_world,
		"sill_pos": sill_world,
		"seat_pos": seat_world,
		"exit_pos": exit_world,
		"door_face_yaw": door_face_yaw,
		"seat_yaw": seat_yaw,
	}

func get_walk_around_waypoints(from_world: Vector3) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var anchors: Dictionary = get_entry_anchors()
	var stand_world: Vector3 = anchors["stand_pos"] as Vector3
	var is_moto: bool = bool(anchors["is_moto"])
	var side_sign: float = float(anchors["side_sign"])
	if is_moto:
		pts.append(stand_world)
		return pts

	var bw: float = float(_spec.get("body_width", 1.9))
	var bl: float = float(_spec.get("body_length", 4.6))
	var local_from: Vector3 = to_local(from_world)
	var lat_clear: float = bw * 0.5 + 0.78
	var end_z_clear: float = bl * 0.5 + 0.85

	# Jika pemain berada di sisi seberang pintu pengemudi, memutari bemper depan atau belakang yang terdekat
	if local_from.x * side_sign < -0.10 and absf(local_from.z) < bl * 0.5 + 0.45:
		var use_front: bool = (local_from.z >= 0.0)
		var bz: float = end_z_clear if use_front else -end_z_clear
		var other_sign: float = -side_sign
		if absf(local_from.x) < lat_clear:
			var wp1: Vector3 = to_global(Vector3(other_sign * lat_clear, 0.0, bz))
			wp1.y = _sample_ground_y(wp1, stand_world.y)
			pts.append(wp1)
		var wp2: Vector3 = to_global(Vector3(side_sign * lat_clear, 0.0, bz))
		wp2.y = _sample_ground_y(wp2, stand_world.y)
		pts.append(wp2)
	pts.append(stand_world)
	return pts

func get_fuel() -> float:
	return fuel

func refuel_full() -> void:
	fuel = 100.0
	_emit_status()

func refuel_amount(delta_fuel: float) -> float:
	var prev := fuel
	fuel = clampf(fuel + maxf(0.0, delta_fuel), 0.0, 100.0)
	_emit_status()
	return fuel - prev

func set_health_and_fuel(hp: float, f: float) -> void:
	vehicle_health = clampf(hp, 5.0, 100.0)
	fuel = clampf(f, 0.0, 100.0)
	_is_destroyed = false
	_water_submerge_timer = 0.0
	if _front_bumper != null:
		_front_bumper.rotation_degrees.z = clampf((55.0 - vehicle_health) * 0.12, 0.0, 6.5) if vehicle_health < 55.0 else 0.0
	if _smoke_particles != null:
		var smoke_on := (vehicle_health < 45.0)
		_smoke_particles.emitting = smoke_on
		_smoke_particles.visible = smoke_on
	_emit_status()

func _sample_ground_y(world_pt: Vector3, fallback_y: float) -> float:
	var w3d := get_world_3d()
	if w3d == null:
		return fallback_y
	var space := w3d.direct_space_state
	if space == null:
		return fallback_y
	var from := Vector3(world_pt.x, world_pt.y + 1.35, world_pt.z)
	var to := Vector3(world_pt.x, world_pt.y - 2.2, world_pt.z)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return fallback_y
	var hit_p: Vector3 = hit["position"]
	return hit_p.y

func repair_vehicle() -> void:
	vehicle_health = 100.0
	_is_destroyed = false
	_water_submerge_timer = 0.0
	if _front_bumper != null:
		_front_bumper.rotation = Vector3.ZERO
	if _smoke_particles != null:
		_smoke_particles.emitting = false
		_smoke_particles.visible = false
	_emit_status()

func take_damage(dmg: float) -> void:
	if _is_destroyed or dmg <= 0.0:
		return
	vehicle_health = maxf(0.0, vehicle_health - dmg)
	if _front_bumper != null and vehicle_health < 55.0:
		_front_bumper.rotation_degrees.z = clampf((55.0 - vehicle_health) * 0.12, 0.0, 6.5)
	if _smoke_particles != null:
		var smoke_on := (vehicle_health < 45.0)
		_smoke_particles.emitting = smoke_on
		_smoke_particles.visible = smoke_on
	if vehicle_health <= 0.0:
		_trigger_destroyed("meledak")
	else:
		_emit_status()

func _is_in_deep_water() -> bool:
	var p := global_position
	# Laut selatan
	if p.z > 159.66 and absf(p.x) < 420.0 and p.y < -0.05:
		return true
	# Danau Rimba (Kota Hutan)
	if Vector2(p.x + 2945.0, p.z + 265.0).length() < 67.0 and p.y < 0.45:
		return true
	# Oasis Lagoon (Kota Gurun)
	if Vector2(p.x - 2945.0, p.z + 255.0).length() < 63.0 and p.y < 0.45:
		return true
	# Oasis Mini Pool (Kota Gurun)
	if Vector2(p.x - 2750.0, p.z - 46.0).length() < 11.2 and p.y < 0.45:
		return true
	# Alpine Pool (Pegunungan)
	if Vector2(p.x + 148.0, p.z + 1840.0).length() < 37.0 and p.y < 0.45:
		return true
	return false

func _spawn_explosion_vfx(world_pos: Vector3) -> void:
	var host := get_parent()
	if host == null:
		return
	var fx := Node3D.new()
	fx.name = "VehicleExplosionFX"
	fx.position = world_pos + Vector3(0.0, 0.85, 0.0)
	host.add_child(fx)

	var ball := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.6
	sph.height = 3.2
	sph.radial_segments = 14
	sph.rings = 8
	ball.mesh = sph
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.48, 0.10, 0.92)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.36, 0.05)
	fmat.emission_energy_multiplier = 4.2
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material_override = fmat
	fx.add_child(ball)

	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.55, 0.18)
	flash.light_energy = 8.0
	flash.omni_range = 24.0
	fx.add_child(flash)

	var tw := host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ball, "scale", Vector3(3.1, 2.7, 3.1), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fmat, "albedo_color:a", 0.0, 0.65)
	tw.tween_property(flash, "light_energy", 0.0, 0.65)
	tw.chain().tween_callback(fx.queue_free)

func _trigger_destroyed(reason: String) -> void:
	if _is_destroyed:
		return
	_is_destroyed = true
	vehicle_health = 0.0
	engine_force = 0.0
	_throttle_input = 0.0
	_brake_input = 0.0
	if _vehicle_audio != null:
		_vehicle_audio.stop_engine(true)
		if reason == "meledak":
			_vehicle_audio.play_crash(30.0)
	if reason == "meledak":
		_spawn_explosion_vfx(global_position)
		if _driver != null and is_instance_valid(_driver) and _driver.has_method("apply_damage"):
			_driver.call("apply_damage", 18.0, false)
	emit_signal("vehicle_destroyed", self, reason)

func repair_damage_fraction(fraction: float) -> Dictionary:
	var old_hp := vehicle_health
	var damage := maxf(0.0, 100.0 - vehicle_health)
	var restored := damage * clampf(fraction, 0.0, 1.0)
	vehicle_health = minf(100.0, vehicle_health + restored)
	if vehicle_health >= 55.0 and _smoke_particles != null:
		_smoke_particles.emitting = false
		_smoke_particles.visible = false
	if vehicle_health >= 85.0 and _front_bumper != null:
		_front_bumper.rotation = Vector3.ZERO
	_emit_status()
	return {"old_hp": old_hp, "new_hp": vehicle_health, "restored": restored}

func set_drive_inputs(throttle: float, brake_val: float, steer: float) -> void:
	_throttle_input = clampf(throttle, 0.0, 1.0)
	_brake_input = clampf(brake_val, 0.0, 1.0)
	_steer_input = clampf(steer, -1.0, 1.0)

func toggle_headlights() -> bool:
	_headlights_on = not _headlights_on
	_apply_headlights(_headlights_on)
	return _headlights_on

func toggle_doors() -> bool:
	if not has_doors():
		return false
	_doors_open = not _doors_open
	if not _doors_open and _vehicle_audio != null:
		_vehicle_audio.play_door_close(is_bus() or vehicle_type == NusantaraVehicleSpecs.VehicleType.SUV)
	_emit_status()
	return _doors_open

func toggle_trunk() -> bool:
	if not has_trunk():
		return false
	_trunk_open = not _trunk_open
	_emit_status()
	return _trunk_open

func toggle_turn_left() -> int:
	_turn_signal = TurnSignal.OFF if _turn_signal == TurnSignal.LEFT else TurnSignal.LEFT
	_signal_timer = 0.0
	_signal_blink_on = (_turn_signal != TurnSignal.OFF)
	_signal_steer_armed = false
	_update_turn_signal_visuals()
	_emit_status()
	return _turn_signal

func toggle_turn_right() -> int:
	_turn_signal = TurnSignal.OFF if _turn_signal == TurnSignal.RIGHT else TurnSignal.RIGHT
	_signal_timer = 0.0
	_signal_blink_on = (_turn_signal != TurnSignal.OFF)
	_signal_steer_armed = false
	_update_turn_signal_visuals()
	_emit_status()
	return _turn_signal

func toggle_hazard() -> int:
	_turn_signal = TurnSignal.OFF if _turn_signal == TurnSignal.HAZARD else TurnSignal.HAZARD
	_signal_timer = 0.0
	_signal_blink_on = (_turn_signal != TurnSignal.OFF)
	_signal_steer_armed = false
	_update_turn_signal_visuals()
	_emit_status()
	return _turn_signal

func toggle_camera_mode() -> int:
	if vehicle_camera != null:
		return vehicle_camera.toggle_mode()
	return 0

func add_camera_look(delta_xy: Vector2) -> void:
	if vehicle_camera != null:
		vehicle_camera.add_look_input(delta_xy)

func enter_vehicle(player: Node3D, skip_door_bounce: bool = false) -> bool:
	if _driver != null or player == null:
		return false
	_driver = player
	_interact_trigger.monitoring = false
	_interact_trigger.monitorable = false
	_parked_freeze_timer = 0.0
	freeze = false
	sleeping = false
	_doors_open = false
	_sequence_door_open = false
	_auto_door_timer = 0.0 if skip_door_bounce else 0.65
	_is_distant_lod = false
	_apply_headlights(_headlights_on)

	if vehicle_camera != null:
		vehicle_camera.set_active(true)
	_spawn_rider_visual()
	_prev_speed = 0.0
	_prev_fwd_speed = 0.0
	if _vehicle_audio != null:
		_vehicle_audio.start_engine(true)
	_emit_status()
	return true

func _spawn_rider_visual() -> void:
	_clear_rider_visual()
	_rider_visual = CharacterAnimator.new()
	_rider_visual.name = "SeatedRider"
	var is_moto := bool(_spec.get("is_motorcycle", false))
	var seat_p: Vector3 = _driver_seat_pos
	if not is_moto:
		var gc: float = float(_spec["ground_clearance"])
		var roof_y: float = gc + float(_spec["hood_height"]) + float(_spec["cabin_height"]) - 0.10
		var driver_head_h: float = 1.12
		var target_scale: float = clampf((roof_y - gc - 0.06) / driver_head_h, 0.70, 0.88)
		_rider_visual.scale = Vector3(target_scale, target_scale, target_scale)
		var min_floor_seat_y: float = gc + 0.14
		seat_p.y = clampf(seat_p.y, min_floor_seat_y, maxf(min_floor_seat_y, roof_y - driver_head_h * target_scale))
	_rider_visual.position = seat_p
	_rider_visual.rotation_degrees = Vector3(0, 180, 0) # CharacterAnimator menghadap -Z, kendaraan +Z
	var rider_parent: Node3D = _visual_root if _visual_root != null else self
	rider_parent.add_child(_rider_visual)
	if GameManager.current_profile != null:
		_rider_visual.apply_profile(GameManager.current_profile)
	_rider_visual.play_animation("ride_moto" if is_moto else "drive_car")

func _clear_rider_visual() -> void:
	if _rider_visual != null and is_instance_valid(_rider_visual):
		_rider_visual.queue_free()
	_rider_visual = null

func prepare_animated_exit() -> void:
	_clear_rider_visual()
	_throttle_input = 0.0
	_brake_input = 0.0
	_steer_input = 0.0
	engine_force = 0.0
	brake = float(_spec["max_brake_force"]) * 0.72
	_doors_open = false
	_auto_door_timer = 0.0
	_sequence_door_open = true
	if vehicle_camera != null:
		vehicle_camera.set_active(false)

func finish_animated_exit(expected_driver: Node3D = null) -> void:
	var p: Node3D = _driver if _driver != null else expected_driver
	_driver = null
	_sequence_door_open = false
	_auto_door_timer = 0.0
	_interact_trigger.monitoring = true
	_interact_trigger.monitorable = true
	_apply_headlights(false)
	if _vehicle_audio != null:
		_vehicle_audio.stop_engine(false)
		if has_doors():
			_vehicle_audio.play_door_close(is_bus() or vehicle_type == NusantaraVehicleSpecs.VehicleType.SUV)
	_emit_status()
	if p != null:
		emit_signal("driver_exited", p)

func force_release_driver() -> void:
	var p: Node3D = _driver
	_driver = null
	_clear_rider_visual()
	_throttle_input = 0.0
	_brake_input = 0.0
	_steer_input = 0.0
	engine_force = 0.0
	_doors_open = false
	_sequence_door_open = false
	_auto_door_timer = 0.0
	if vehicle_camera != null:
		vehicle_camera.set_active(false)
	if _interact_trigger != null:
		_interact_trigger.monitoring = true
		_interact_trigger.monitorable = true
	_apply_headlights(false)
	if _vehicle_audio != null:
		_vehicle_audio.stop_engine(true)
	_emit_status()
	if p != null:
		emit_signal("driver_exited", p)

func exit_vehicle() -> Node3D:
	if _driver == null:
		return null
	var p := _driver
	_driver = null
	_clear_rider_visual()
	_throttle_input = 0.0
	_brake_input = 0.0
	_steer_input = 0.0
	engine_force = 0.0
	brake = float(_spec["max_brake_force"]) * 0.55
	_doors_open = false
	_sequence_door_open = false
	_auto_door_timer = 0.75

	if vehicle_camera != null:
		vehicle_camera.set_active(false)

	var exit_pos := _find_safe_exit_position()
	exit_pos.y = _sample_ground_y(exit_pos, global_position.y)
	p.global_position = exit_pos
	_interact_trigger.monitoring = true
	_interact_trigger.monitorable = true
	_apply_headlights(false)
	if _vehicle_audio != null:
		_vehicle_audio.stop_engine(false)
		if has_doors():
			_vehicle_audio.play_door_close(is_bus() or vehicle_type == NusantaraVehicleSpecs.VehicleType.SUV)
	_emit_status()
	emit_signal("driver_exited", p)
	return p

func _find_safe_exit_position() -> Vector3:
	var half_w := float(_spec["body_width"]) * 0.5 + 0.88
	var cab_z := float(_spec.get("cabin_z_offset", -0.20))
	if is_bus():
		cab_z = float(_spec.get("body_length", 8.4)) * 0.5 - 1.35
	var side_sign: float = 1.0 if is_bus() else -1.0
	var w3d := get_world_3d()
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state if w3d != null else null
	var offsets := [
		Vector3(side_sign * half_w, 0.35, cab_z - 0.15),
		Vector3(-side_sign * half_w, 0.35, cab_z - 0.15),
		Vector3(0.0, 0.35, -float(_spec["body_length"]) * 0.65),
	]
	if space == null:
		return to_global(offsets[0])
	for off: Vector3 in offsets:
		var candidate: Vector3 = to_global(off)
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), candidate, 1)
		q.exclude = [get_rid()]
		if space.intersect_ray(q).is_empty():
			return candidate
	return global_position + Vector3(0, 2.2, 0)

func _apply_headlights(enabled: bool) -> void:
	var active_spot := enabled and (_driver != null)
	for s in _headlights_spot:
		s.visible = active_spot
	if _headlight_mat != null:
		_headlight_mat.emission_energy_multiplier = 2.4 if enabled else 0.15
	if _dash_glow_mat != null:
		_dash_glow_mat.emission_energy_multiplier = 1.4 if (_driver != null) else 0.08
	if _ac_panel_mat != null:
		_ac_panel_mat.emission_energy_multiplier = 1.15 if (_driver != null) else 0.04
	if _cabin_light != null:
		var has_drv := (_driver != null)
		_cabin_light.visible = has_drv
		_cabin_light.light_energy = (0.55 if enabled else 0.22) if has_drv else 0.0

func _update_turn_signal_visuals() -> void:
	var left_on := _signal_blink_on and (_turn_signal == TurnSignal.LEFT or _turn_signal == TurnSignal.HAZARD)
	var right_on := _signal_blink_on and (_turn_signal == TurnSignal.RIGHT or _turn_signal == TurnSignal.HAZARD)
	if _turn_left_mat != null:
		_turn_left_mat.emission_energy_multiplier = 3.2 if left_on else 0.0
	if _turn_right_mat != null:
		_turn_right_mat.emission_energy_multiplier = 3.2 if right_on else 0.0

func _emit_status() -> void:
	emit_signal("vehicle_status_updated", vehicle_health, _turn_signal, _signal_blink_on, _doors_open, _trunk_open)

func _animate_closures(delta: float) -> void:
	if _auto_door_timer > 0.0:
		_auto_door_timer = maxf(0.0, _auto_door_timer - delta)

	var drv_open := _doors_open or _auto_door_timer > 0.0 or _sequence_door_open
	if _door_driver_pivot != null:
		var is_bus := (vehicle_type == NusantaraVehicleSpecs.VehicleType.BUS)
		var target_drv := (-deg_to_rad(56.0) if is_bus else deg_to_rad(56.0)) if drv_open else 0.0
		_door_driver_pivot.rotation.y = lerpf(_door_driver_pivot.rotation.y, target_drv, clampf(delta * 9.5, 0.0, 1.0))

	if _door_pass_pivot != null:
		var target_pass := -deg_to_rad(56.0) if _doors_open else 0.0
		_door_pass_pivot.rotation.y = lerpf(_door_pass_pivot.rotation.y, target_pass, clampf(delta * 8.5, 0.0, 1.0))

	if _trunk_pivot != null:
		var is_tailgate := bool(_spec.get("trunk_is_tailgate", false))
		var target_trunk := (-deg_to_rad(86.0) if is_tailgate else deg_to_rad(52.0)) if _trunk_open else 0.0
		_trunk_pivot.rotation.x = lerpf(_trunk_pivot.rotation.x, target_trunk, clampf(delta * 7.0, 0.0, 1.0))

func _process(delta: float) -> void:
	if _driver == null:
		_lod_timer += delta
		if _lod_timer >= 0.75:
			_lod_timer = 0.0
			var vp := get_viewport()
			var cam := vp.get_camera_3d() if vp != null else null
			if cam != null:
				var far_cut := 48.0 if SettingsManager.quality_preset == GraphicsPresets.Quality.LOW else 78.0
				_is_distant_lod = global_position.distance_squared_to(cam.global_position) > (far_cut * far_cut)
				if _is_distant_lod:
					for p: GPUParticles3D in [_dust_particles, _splash_particles, _smoke_particles]:
						if p != null and (p.emitting or p.visible):
							p.emitting = false
							p.visible = false
	else:
		_is_distant_lod = false

	var closures_active := _doors_open or _trunk_open or _auto_door_timer > 0.0 or _sequence_door_open
	if not closures_active:
		if _door_driver_pivot != null and absf(_door_driver_pivot.rotation.y) > 0.003:
			closures_active = true
		elif _door_pass_pivot != null and absf(_door_pass_pivot.rotation.y) > 0.003:
			closures_active = true
		elif _trunk_pivot != null and absf(_trunk_pivot.rotation.x) > 0.003:
			closures_active = true
	if closures_active and not _is_distant_lod:
		_animate_closures(delta)

	if _turn_signal != TurnSignal.OFF:
		_signal_timer += delta
		if _signal_timer >= 0.36:
			_signal_timer = 0.0
			_signal_blink_on = not _signal_blink_on
			_update_turn_signal_visuals()
			_emit_status()

func _physics_process(delta: float) -> void:
	if _is_destroyed:
		return
	if _driver == null and freeze:
		return
	var is_moto := bool(_spec.get("is_motorcycle", false))
	var cur_speed_sq := linear_velocity.length_squared()
	var is_idle_parked := (_driver == null and cur_speed_sq < 0.09)

	if is_idle_parked and angular_velocity.length_squared() < 0.025:
		_parked_freeze_timer += delta
		if _parked_freeze_timer >= 1.25:
			engine_force = 0.0
			freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			freeze = true
			sleeping = true
			if _dust_particles != null and (_dust_particles.emitting or _dust_particles.visible):
				_dust_particles.emitting = false
				_dust_particles.visible = false
			if _splash_particles != null and (_splash_particles.emitting or _splash_particles.visible):
				_splash_particles.emitting = false
				_splash_particles.visible = false
			if _vehicle_audio != null:
				_vehicle_audio.stop_engine(false)
			return
	else:
		_parked_freeze_timer = 0.0

	var cur_speed := sqrt(cur_speed_sq)
	var local_roll := atan2(global_transform.basis.x.y, global_transform.basis.y.y)

	if not is_idle_parked or absf(local_roll) >= 0.05:
		if is_moto:
			_stabilize_motorcycle(delta, local_roll)
		else:
			# Anti-roll bar aktif berbasis local roll (bebas gimbal lock di semua arah hadap)
			var anti_roll := float(_spec.get("anti_roll", 2000.0))
			if anti_roll > 0.0:
				var roll_vel := angular_velocity.dot(global_transform.basis.z)
				apply_torque(global_transform.basis.z * (-local_roll * anti_roll - roll_vel * anti_roll * 0.16))
			if cur_speed > 8.0:
				apply_central_force(Vector3.DOWN * cur_speed * 36.0)

	if not _custom_wheel_brakes.is_empty():
		for wb_raw in _custom_wheel_brakes:
			var wb: Dictionary = wb_raw
			var wh := wb["wheel"] as VehicleWheel3D
			var piv := wb["pivot"] as Node3D
			if wh != null and piv != null:
				var wp := wh.position
				var hub_y := wp.y - wh.wheel_rest_length
				if wh.is_in_contact():
					var cp_local := to_local(wh.get_contact_point())
					hub_y = clampf(cp_local.y + wh.wheel_radius, wp.y - wh.wheel_rest_length - wh.suspension_travel, wp.y + wh.suspension_travel * 0.35)
				piv.position = Vector3(wp.x, hub_y, wp.z)
				piv.rotation = Vector3(0.0, wh.steering if bool(wb["is_front"]) else 0.0, 0.0)

	if _driver == null:
		engine_force = 0.0
		_prev_fwd_speed = linear_velocity.dot(global_transform.basis.z)
		if _is_in_deep_water():
			_water_submerge_timer += delta
			if _splash_particles != null:
				_splash_particles.emitting = true
				_splash_particles.visible = true
			if _water_submerge_timer >= 1.2:
				_trigger_destroyed("masuk air")
				return
		else:
			_water_submerge_timer = move_toward(_water_submerge_timer, 0.0, delta * 1.5)
		if not _is_distant_lod and (not is_idle_parked or absf(_body_pitch_anim) > 0.002 or absf(_body_roll_anim) > 0.002):
			_animate_chassis_and_cabin(delta, is_moto, 0.0, 0.0, false)
		if _dust_particles != null and (_dust_particles.emitting or _dust_particles.visible):
			_dust_particles.emitting = false
			_dust_particles.visible = false
		if not _is_in_deep_water() and _splash_particles != null and (_splash_particles.emitting or _splash_particles.visible):
			_splash_particles.emitting = false
			_splash_particles.visible = false
		return

	# Deteksi benturan keras -> kerusakan bodi kendaraan & proteksi sebagian penumpang
	var impact_dv := _prev_speed - cur_speed
	if impact_dv > 11.5:
		var dmg := clampf((impact_dv - 10.0) * 3.1, 5.0, 32.0)
		vehicle_health = maxf(0.0, vehicle_health - dmg)
		if _vehicle_audio != null:
			_vehicle_audio.play_crash(impact_dv)
		if _driver.has_method("apply_damage"):
			_driver.call("apply_damage", dmg * (0.85 if is_moto else 0.45), false)
		if _front_bumper != null and vehicle_health < 55.0:
			_front_bumper.rotation_degrees.z = clampf((55.0 - vehicle_health) * 0.12, 0.0, 6.5)
		if vehicle_health <= 0.0:
			_trigger_destroyed("meledak")
			return
	_prev_speed = cur_speed

	if _is_in_deep_water():
		_water_submerge_timer += delta
		if _splash_particles != null:
			_splash_particles.emitting = true
			_splash_particles.visible = true
		if _water_submerge_timer >= 1.2:
			_trigger_destroyed("masuk air")
			return
	else:
		_water_submerge_timer = move_toward(_water_submerge_timer, 0.0, delta * 1.5)

	if _smoke_particles != null:
		var smoke_on := (vehicle_health < 45.0)
		_smoke_particles.emitting = smoke_on
		_smoke_particles.visible = smoke_on

	var fwd_speed := linear_velocity.dot(global_transform.basis.z)
	var lat_speed := linear_velocity.dot(global_transform.basis.x)
	var speed_kmh := roundi(cur_speed * 3.6)
	var max_kmh := float(_spec["max_speed_kmh"])
	var max_force := float(_spec["max_engine_force"]) * (0.55 if vehicle_health < 25.0 else 1.0)
	var max_brake := float(_spec["max_brake_force"])

	# Kemudi responsif kecepatan + auto-cancel lampu sein setelah belokan selesai
	var speed_factor := clampf(1.0 - (float(speed_kmh) / (max_kmh * 1.25)), 0.35, 1.0)
	var target_steer := _steer_input * deg_to_rad(float(_spec["max_steer_deg"])) * speed_factor
	_current_steer = move_toward(_current_steer, target_steer, delta * 3.4)
	steering = _current_steer

	if _turn_signal == TurnSignal.LEFT or _turn_signal == TurnSignal.RIGHT:
		if absf(_current_steer) > 0.22:
			_signal_steer_armed = true
		elif _signal_steer_armed and absf(_current_steer) < 0.06:
			_turn_signal = TurnSignal.OFF
			_signal_blink_on = false
			_signal_steer_armed = false
			_update_turn_signal_visuals()
			_emit_status()

	if _steering_wheel != null:
		_steering_wheel.rotation.z = -_current_steer * 2.2 if not is_moto else 0.0
		if is_moto:
			_steering_wheel.rotation.y = _current_steer

	# Akselerasi, Rem, Gigi Mundur (Reverse), & Konsumsi BBM
	var braking_lights := false
	var reversing := false
	var has_fuel := (fuel > 0.01)
	if _throttle_input > 0.05:
		if fwd_speed < -0.5:
			engine_force = 0.0
			brake = max_brake * _throttle_input
			braking_lights = true
		elif has_fuel and float(speed_kmh) < max_kmh:
			var torque_falloff := clampf(1.18 - (float(speed_kmh) / max_kmh), 0.28, 1.0)
			engine_force = _throttle_input * max_force * torque_falloff
			fuel = maxf(0.0, fuel - FUEL_BURN_PER_SEC * _throttle_input * delta)
			brake = 0.0
		else:
			engine_force = 0.0
			brake = 0.0 if has_fuel else 2.5
	elif _brake_input > 0.05:
		if fwd_speed > 0.8:
			engine_force = 0.0
			brake = max_brake * _brake_input
			braking_lights = true
		else:
			reversing = true
			if has_fuel and absf(fwd_speed) * 3.6 < 38.0:
				engine_force = -_brake_input * max_force * 0.55
				fuel = maxf(0.0, fuel - FUEL_BURN_PER_SEC * 0.5 * _brake_input * delta)
			else:
				engine_force = 0.0
			brake = 0.0
			braking_lights = true
	else:
		engine_force = 0.0
		brake = 1.8

	if global_position.y < -12.0:
		var safe_x := clampf(global_position.x, -4800.0, 4800.0)
		var safe_z := clampf(global_position.z, -4800.0, 4800.0)
		global_position = Vector3(safe_x, 1.5, safe_z)
		global_rotation = Vector3(0.0, global_rotation.y, 0.0)
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_upside_down_timer = 0.0
	elif not is_moto and global_transform.basis.y.y < 0.15 and cur_speed < 4.5:
		_upside_down_timer += delta
		if _upside_down_timer >= 2.0:
			global_position.y += 1.2
			global_rotation = Vector3(0.0, global_rotation.y, 0.0)
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			_upside_down_timer = 0.0
	else:
		_upside_down_timer = 0.0

	if absf(global_position.x) > 4880.0 or absf(global_position.z) > 4880.0:
		global_position.x = clampf(global_position.x, -4880.0, 4880.0)
		global_position.z = clampf(global_position.z, -4880.0, 4880.0)
		linear_velocity = Vector3(0.0, linear_velocity.y, 0.0)

	if _taillight_mat != null:
		_taillight_mat.emission_energy_multiplier = 3.4 if braking_lights else (0.95 if _headlights_on else 0.18)
	if _reverse_light_mat != null:
		_reverse_light_mat.emission_energy_multiplier = 2.6 if (reversing or fwd_speed < -0.35) else 0.0

	# Efek Partikel Debu & Percikan Air (laut selatan & danau/kolam oasis/rimba/alpine)
	var in_shallow_water := _is_in_deep_water() or (global_position.y < 0.25 and global_position.z > 154.0 and absf(global_position.x) < 420.0)
	if _splash_particles != null:
		var splash_on := in_shallow_water and (cur_speed > 3.5 or _is_in_deep_water())
		_splash_particles.emitting = splash_on
		_splash_particles.visible = splash_on
	if _dust_particles != null:
		var drifting := (absf(lat_speed) > 2.2 and cur_speed > 5.5)
		var dust_on := (not in_shallow_water) and (drifting or speed_kmh > 48)
		_dust_particles.emitting = dust_on
		_dust_particles.visible = dust_on

	_update_gearbox(fwd_speed, speed_kmh, max_kmh)
	if _vehicle_audio != null:
		var in_cabin := (vehicle_camera != null and vehicle_camera.mode == NusantaraVehicleCamera.CamMode.INTERIOR)
		_vehicle_audio.update_engine(delta, _rpm_norm, _throttle_input, _brake_input, speed_kmh, max_kmh, _gear_label, fuel, vehicle_health, in_cabin)
	_animate_chassis_and_cabin(delta, is_moto, fwd_speed, lat_speed, braking_lights)
	if _rider_visual != null and is_instance_valid(_rider_visual):
		_rider_visual.set_driving_context(_steer_input, _throttle_input, _brake_input)
	_telemetry_timer += delta
	if speed_kmh != _last_tel_speed or _gear_label != _last_tel_gear or (_telemetry_timer >= 0.065 and absf(_rpm_norm - _last_tel_rpm) > 0.015):
		_telemetry_timer = 0.0
		_last_tel_speed = speed_kmh
		_last_tel_gear = _gear_label
		_last_tel_rpm = _rpm_norm
		emit_signal("telemetry_updated", speed_kmh, _gear_label, _rpm_norm)

	_status_emit_timer += delta
	if _status_emit_timer >= 0.20:
		_status_emit_timer = 0.0
		_emit_status()

func _animate_chassis_and_cabin(delta: float, is_moto: bool, fwd_speed: float, lat_speed: float, braking_lights: bool) -> void:
	var accel_dv: float = (fwd_speed - _prev_fwd_speed) / maxf(delta, 0.008)
	_prev_fwd_speed = fwd_speed

	if _visual_root != null and not is_moto:
		var target_pitch: float = clampf(-accel_dv * 0.0022 + (_brake_input * 0.022 if braking_lights and fwd_speed > 0.5 else 0.0) - _throttle_input * 0.015, -0.036, 0.036)
		var target_roll: float = clampf((lat_speed * 0.0045) + (_current_steer * clampf(absf(fwd_speed) / 14.0, 0.0, 1.0) * 0.032), -0.042, 0.042)
		_body_pitch_anim = lerpf(_body_pitch_anim, target_pitch, clampf(delta * 7.5, 0.0, 1.0))
		_body_roll_anim = lerpf(_body_roll_anim, target_roll, clampf(delta * 7.5, 0.0, 1.0))
		_visual_root.rotation.x = _body_pitch_anim
		_visual_root.rotation.z = _body_roll_anim

	if _pedal_gas_pivot != null:
		var gas_angle := -0.34 * (_throttle_input if _driver != null else 0.0)
		_pedal_gas_pivot.rotation.x = lerpf(_pedal_gas_pivot.rotation.x, gas_angle, clampf(delta * 14.0, 0.0, 1.0))

	if _pedal_brake_pivot != null:
		var brk_angle := -0.32 * (_brake_input if _driver != null else 0.0)
		_pedal_brake_pivot.rotation.x = lerpf(_pedal_brake_pivot.rotation.x, brk_angle, clampf(delta * 14.0, 0.0, 1.0))

	if _shifter_pivot != null:
		var target_shift := 0.0
		if _driver != null:
			if _gear_label == "R":
				target_shift = -0.20
			elif _gear_label != "N":
				target_shift = 0.20
		_shifter_pivot.rotation.x = lerpf(_shifter_pivot.rotation.x, target_shift, clampf(delta * 10.0, 0.0, 1.0))

	if _speed_needle_pivot != null:
		var max_kmh := maxf(float(_spec.get("max_speed_kmh", 180.0)), 60.0)
		var speed_frac := clampf((absf(fwd_speed) * 3.6) / max_kmh, 0.0, 1.0) if _driver != null else 0.0
		var target_spd_rot := lerpf(deg_to_rad(130.0), deg_to_rad(-130.0), speed_frac)
		_speed_needle_pivot.rotation.z = lerpf(_speed_needle_pivot.rotation.z, target_spd_rot, clampf(delta * 10.0, 0.0, 1.0))

	if _rpm_needle_pivot != null:
		var rpm_frac := clampf(_rpm_norm, 0.0, 1.0) if _driver != null else 0.0
		var target_rpm_rot := lerpf(deg_to_rad(130.0), deg_to_rad(-130.0), rpm_frac)
		_rpm_needle_pivot.rotation.z = lerpf(_rpm_needle_pivot.rotation.z, target_rpm_rot, clampf(delta * 12.0, 0.0, 1.0))

	if _wiper_l != null and _wiper_r != null:
		var raining := false
		if _driver != null and _env_ctrl_ref != null:
			raining = (_env_ctrl_ref.current_weather == NusantaraEnvironmentController.WeatherType.RAIN or _env_ctrl_ref.current_weather == NusantaraEnvironmentController.WeatherType.STORM)
		if raining:
			var speed_mult := 4.8 if _env_ctrl_ref.current_weather == NusantaraEnvironmentController.WeatherType.STORM else 3.2
			_wiper_phase += delta * speed_mult
			var sweep := 0.05 + ((sin(_wiper_phase) + 1.0) * 0.5) * 1.15
			_wiper_l.rotation.z = sweep
			_wiper_r.rotation.z = sweep
		else:
			_wiper_l.rotation.z = lerpf(_wiper_l.rotation.z, 0.05, clampf(delta * 6.0, 0.0, 1.0))
			_wiper_r.rotation.z = lerpf(_wiper_r.rotation.z, 0.05, clampf(delta * 6.0, 0.0, 1.0))

func _update_gearbox(fwd_speed: float, speed_kmh: int, max_kmh: float) -> void:
	if fwd_speed < -0.5:
		_gear_label = "R"
		_rpm_norm = clampf(absf(fwd_speed) / 10.0, 0.25, 0.9)
		return
	if speed_kmh < 2 and _throttle_input < 0.05:
		_gear_label = "N"
		_rpm_norm = 0.16
		return

	var ratio := clampf(float(speed_kmh) / maxf(max_kmh, 60.0), 0.0, 1.0)
	_current_gear = clampi(int(floor(ratio * 5.99)) + 1, 1, 6)
	_gear_label = str(_current_gear)

	var gear_min := float(_current_gear - 1) / 6.0
	var gear_max := float(_current_gear) / 6.0
	var in_gear := clampf((ratio - gear_min) / maxf(gear_max - gear_min, 0.01), 0.0, 1.0)
	_rpm_norm = clampf(0.26 + in_gear * 0.68, 0.20, 0.96)

func _stabilize_motorcycle(delta: float, local_roll: float) -> void:
	var speed := linear_velocity.length()
	var desired_lean := -_steer_input * clampf(speed * 0.045, 0.0, 0.42) if _driver != null else 0.0
	var roll_err := desired_lean - local_roll
	apply_torque(global_transform.basis.z * (roll_err * 950.0 - angular_velocity.dot(global_transform.basis.z) * 140.0))
