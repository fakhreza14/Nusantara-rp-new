class_name NusantaraRemotePlayer
extends Node3D

## Avatar 3D untuk pemain multiplayer lain dengan nama karakter di atas kepala,
## isolasi profil agar tidak tertimpa profil lokal, & sinkronisasi visual saat berkendara.

var peer_id: int = 0
var _animator: CharacterAnimator = null
var _name_label: Label3D = null
var _target_pos: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _target_anim: String = "idle"
var _in_vehicle: bool = false
var _veh_type: int = -1
var _has_synced_pos: bool = false

var _veh_proxy: StaticBody3D = null
var _proxy_veh_type: int = -1
var _proxy_wheel_pivots: Array = []
var _proxy_wheel_radius: float = 0.34
var _proxy_color: Color = Color(0.18, 0.45, 0.78)
var _last_net_pos: Vector3 = Vector3.ZERO
var _net_elapsed: float = 0.05
var _est_vel: Vector3 = Vector3.ZERO
var _est_impact_norm: float = 0.35

func setup(pid: int, profile_dict: Dictionary) -> void:
	peer_id = pid
	name = "RemotePlayer_%d" % pid

	_animator = CharacterAnimator.new()
	# Wajib nonaktifkan sebelum add_child agar _ready() tidak mengikuti profil pemain lokal!
	_animator.follow_global_profile = false
	add_child(_animator)

	var p := PlayerProfile.new()
	p.character_name = str(profile_dict.get("name", "Pemain"))
	p.gender = str(profile_dict.get("gender", "Pria"))
	p.skin_tone_index = int(profile_dict.get("skin", 1))
	p.shirt_color_index = int(profile_dict.get("shirt", 0))
	p.pants_color_index = int(profile_dict.get("pants", 0))
	p.hair_style_index = int(profile_dict.get("hair", 0))
	_animator.apply_profile(p)

	var rng := RandomNumberGenerator.new()
	rng.seed = pid * 1931 + 77
	_proxy_color = Color.from_hsv(rng.randf(), 0.58, 0.72)

	_name_label = Label3D.new()
	_name_label.text = p.character_name
	_name_label.position = Vector3(0, 2.08, 0)
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.font_size = 36
	_name_label.modulate = Color(0.96, 0.78, 0.25)
	_name_label.outline_size = 8
	add_child(_name_label)

func apply_network_state(pos: Vector3, rot_y: float, anim_name: String, in_veh: bool, veh_type: int = -1) -> void:
	if not _has_synced_pos:
		_has_synced_pos = true
		global_position = pos
		_last_net_pos = pos
	else:
		var dt_net := clampf(_net_elapsed, 0.016, 0.25)
		var inst_vel := (pos - _last_net_pos) / dt_net
		_est_vel = _est_vel.lerp(inst_vel, 0.65)
		_last_net_pos = pos
	_net_elapsed = 0.0

	if anim_name == "falling" or anim_name.begins_with("jump_air") or anim_name == "jump_run_air":
		if _est_vel.y < -0.5:
			_est_impact_norm = clampf((-_est_vel.y - 2.0) / 10.5, 0.25, 1.0)

	_target_pos = pos
	_target_yaw = rot_y
	_target_anim = anim_name if not anim_name.is_empty() else "idle"
	_in_vehicle = in_veh
	_veh_type = veh_type

	var show_car_proxy := _in_vehicle and _veh_type >= 0 and _veh_type != NusantaraVehicleSpecs.VehicleType.MOTORCYCLE
	if show_car_proxy:
		_ensure_vehicle_proxy(_veh_type)
		if _veh_proxy != null:
			_veh_proxy.visible = true
		if _animator != null:
			_animator.visible = false
		if _name_label != null:
			_name_label.position.y = 2.35
	else:
		if _veh_proxy != null:
			_veh_proxy.visible = false
		if _animator != null:
			_animator.visible = (not _in_vehicle) or (_veh_type == NusantaraVehicleSpecs.VehicleType.MOTORCYCLE)
		if _name_label != null:
			_name_label.position.y = 2.08

func _ensure_vehicle_proxy(v_type: int) -> void:
	if _veh_proxy != null and _proxy_veh_type == v_type:
		return
	if _veh_proxy != null and is_instance_valid(_veh_proxy):
		_veh_proxy.queue_free()
	_proxy_wheel_pivots.clear()
	_proxy_veh_type = v_type

	_veh_proxy = StaticBody3D.new()
	_veh_proxy.name = "RemoteVehicleProxy"
	_veh_proxy.collision_layer = 0
	_veh_proxy.collision_mask = 0
	add_child(_veh_proxy)

	var built := NusantaraVehicleBuilder.build_traffic_vehicle(_veh_proxy, v_type, _proxy_color)
	_proxy_wheel_pivots = built.get("wheel_pivots", [])
	_proxy_wheel_radius = maxf(0.25, float(built["spec"].get("wheel_radius", 0.34)))

func _measure_remote_ground_dist() -> float:
	var world_3d := get_world_3d()
	if world_3d == null:
		return 1.2
	var space := world_3d.direct_space_state
	if space == null:
		return 1.2
	var origin := global_position + Vector3(0.0, 0.12, 0.0)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -4.5, 0.0), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return 4.5
	var hit_pos: Vector3 = hit["position"]
	return maxf(0.0, global_position.y - hit_pos.y)

func _process(delta: float) -> void:
	_net_elapsed += delta
	var prev_pos := global_position
	if global_position.distance_squared_to(_target_pos) > 64.0:
		global_position = _target_pos
		_est_vel = Vector3.ZERO
	else:
		var xz_t := 1.0 - exp(-13.0 * delta)
		var y_t := 1.0 - exp(-17.0 * delta)
		global_position = Vector3(
			lerpf(global_position.x, _target_pos.x, xz_t),
			lerpf(global_position.y, _target_pos.y, y_t),
			lerpf(global_position.z, _target_pos.z, xz_t)
		)
	var step_dist := Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()

	if _in_vehicle and _veh_proxy != null and _veh_proxy.visible:
		_veh_proxy.rotation.y = lerp_angle(_veh_proxy.rotation.y, _target_yaw, 1.0 - exp(-12.0 * delta))
		var spin := step_dist / _proxy_wheel_radius
		for piv in _proxy_wheel_pivots:
			if is_instance_valid(piv):
				(piv as Node3D).rotate_x(spin)
	elif _animator != null and _animator.visible:
		var target_anim_yaw := (_target_yaw + PI) if (_in_vehicle and _veh_type == NusantaraVehicleSpecs.VehicleType.MOTORCYCLE) else _target_yaw
		_animator.rotation.y = lerp_angle(_animator.rotation.y, target_anim_yaw, 1.0 - exp(-12.0 * delta))

		var horiz_spd := Vector2(_est_vel.x, _est_vel.z).length()
		var horiz_norm := clampf(horiz_spd / 5.6, 0.0, 1.35)
		if _target_anim.begins_with("jump") or _target_anim == "falling":
			var right_dir := _animator.global_transform.basis.x
			var side_bias := clampf(Vector3(_est_vel.x, 0.0, _est_vel.z).normalized().dot(right_dir), -1.0, 1.0) if horiz_spd > 0.35 else 0.0
			var g_dist := 0.0 if (_target_anim == "jump_prep" or _target_anim == "jump_land" or _target_anim == "jump_recover") else _measure_remote_ground_dist()
			_animator.set_jump_context(_target_anim, _est_vel.y, horiz_norm, side_bias, _est_impact_norm, g_dist, _target_anim == "jump_vault")
		else:
			_animator.clear_jump_context()

		var spd_scale := 1.0
		match _target_anim:
			"walk":
				spd_scale = clampf(horiz_spd / 2.6, 0.70, 1.15)
			"run":
				spd_scale = clampf(horiz_spd / 5.6, 0.78, 1.18)
			"sprint":
				spd_scale = clampf(horiz_spd / 8.6, 0.85, 1.20)
			"climb":
				spd_scale = 1.0 if absf(_est_vel.y) > 0.15 else 0.0
		_animator.play_animation(_target_anim, spd_scale)
