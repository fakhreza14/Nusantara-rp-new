class_name NusantaraWorldRuntime
extends Node

## Menghubungkan Multiplayer RemotePlayer spawning, sinkronisasi transform 20Hz,
## Waypoint Misi Roleplay 3D, dan pemanggilan kendaraan milik pemain di NusantaraWorld.

const VEHICLE_SCENE := preload("res://scenes/vehicles/base_vehicle.tscn")

@export var player_path: NodePath

var _player: PlayerController = null
var _remote_nodes: Dictionary = {} # peer_id -> NusantaraRemotePlayer
var _sync_timer: float = 0.0
var _mission_beacon: MeshInstance3D = null
var _mission_target: Vector3 = Vector3.ZERO
var _mission_active: bool = false
var _active_veh_ref: NusantaraVehicle = null
var _spawned_personal_vehicle: NusantaraVehicle = null
var _last_synced_anim: String = ""
var _police_target_node: Node3D = null
var _police_task_kind: String = ""
var _police_suspect_anim: CharacterAnimator = null
var _police_suspect_origin: Vector3 = Vector3.ZERO
var _police_chase_angle: float = 0.0
var _job_bus_ref: NusantaraVehicle = null
var _bus_countdown: float = 30.0
var _bus_wait_started: bool = false
var _bus_ui_emit_accum: float = 0.0
var _job_sweeper_ref: NusantaraVehicle = null
var _completing_job_vehicle: bool = false
var _checkpoint_timer: float = 0.0
var _checkpoint_restored: bool = false
var _last_saved_pos: Vector3 = Vector3(1e9, 0.0, 1e9)

func _ready() -> void:
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController
	if _player != null:
		if not _player.vehicle_entered.is_connected(_on_player_vehicle_entered):
			_player.vehicle_entered.connect(_on_player_vehicle_entered)
		if not _player.vehicle_exited.is_connected(_on_player_vehicle_exited):
			_player.vehicle_exited.connect(_on_player_vehicle_exited)

	NetworkManager.peer_spawned.connect(_on_peer_spawned)
	NetworkManager.peer_removed.connect(_on_peer_removed)
	NetworkManager.peer_transform_received.connect(_on_peer_transform)
	VoiceChatManager.register_world_context(_player, self)

	for pid in NetworkManager.remote_players.keys():
		_on_peer_spawned(int(pid), NetworkManager.remote_players[pid])

	RoleplayManager.mission_updated.connect(_on_mission_updated)
	RoleplayManager.police_task_spawned.connect(_on_police_task_spawned)
	RoleplayManager.vehicle_purchase_spawn_requested.connect(_on_spawn_owned_vehicle)
	if RoleplayManager.has_signal("vehicle_insurance_claim_spawn_requested"):
		RoleplayManager.vehicle_insurance_claim_spawn_requested.connect(_on_claim_insurance_spawn)
	if RoleplayManager.has_signal("garkot_vehicle_spawn_requested"):
		RoleplayManager.garkot_vehicle_spawn_requested.connect(_on_garkot_vehicle_spawn)
	if RoleplayManager.has_signal("vehicle_lock_changed"):
		RoleplayManager.vehicle_lock_changed.connect(_on_vehicle_lock_changed)
	if RoleplayManager.has_signal("admin_all_vehicles_lock_requested"):
		RoleplayManager.admin_all_vehicles_lock_requested.connect(set_all_vehicles_locked)
	RoleplayManager.duty_changed.connect(_on_duty_changed)
	GameManager.session_changed.connect(_on_session_changed)
	_bind_all_existing_vehicles()
	_create_mission_beacon()
	if not RoleplayManager.active_mission.is_empty():
		var m_title := str(RoleplayManager.active_mission.get("title", "Misi"))
		var m_pos_v: Variant = RoleplayManager.active_mission.get("target_pos", Vector3.ZERO)
		var m_pos: Vector3 = (m_pos_v as Vector3) if m_pos_v is Vector3 else Vector3.ZERO
		var m_rew := int(RoleplayManager.active_mission.get("reward", 0))
		_on_mission_updated(true, m_title, m_pos, m_rew)
		var m_kind := str(RoleplayManager.active_mission.get("task_kind", "standard"))
		if m_kind == "ticket" or m_kind == "arrest":
			_on_police_task_spawned(m_kind, m_pos, m_rew, m_title)
	call_deferred("_restore_player_checkpoint")

func is_checkpoint_restored() -> bool:
	return _checkpoint_restored

func _find_sec_ci(cfg: ConfigFile, want: String) -> String:
	var low := want.to_lower()
	for sec: String in cfg.get_sections():
		if sec.to_lower() == low:
			return sec
	return ""

func _read_checkpoint_disk_fallback() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load("user://player_profile.cfg") != OK:
		return {"valid": false}
	var candidates: Array[String] = []
	if GameManager != null and GameManager.current_profile != null:
		var u0 := GameManager.current_profile.username.strip_edges()
		if not u0.is_empty():
			candidates.append(u0)
	var u_upd := str(cfg.get_value("session", "last_update_username", "")).strip_edges()
	if not u_upd.is_empty() and not candidates.has(u_upd):
		candidates.append(u_upd)
	var u_last := str(cfg.get_value("session", "last_username", "")).strip_edges()
	if not u_last.is_empty() and not candidates.has(u_last):
		candidates.append(u_last)
	for uname: String in candidates:
		var csec := _find_sec_ci(cfg, "checkpoint_" + uname)
		if not csec.is_empty() and bool(cfg.get_value(csec, "valid", false)):
			var px := float(cfg.get_value(csec, "x", 0.0))
			var py := float(cfg.get_value(csec, "y", 0.0))
			var pz := float(cfg.get_value(csec, "z", 0.0))
			var yaw := float(cfg.get_value(csec, "yaw", 0.0))
			if is_finite(px) and is_finite(py) and is_finite(pz) and absf(px) < 4850.0 and absf(pz) < 4850.0 and py > -5.0:
				return {"valid": true, "pos": Vector3(px, py, pz), "yaw": yaw}
		var psec := _find_sec_ci(cfg, "profile_" + uname)
		if not psec.is_empty() and bool(cfg.get_value(psec, "has_checkpoint", false)):
			var ppx := float(cfg.get_value(psec, "checkpoint_pos_x", 0.0))
			var ppy := float(cfg.get_value(psec, "checkpoint_pos_y", 0.0))
			var ppz := float(cfg.get_value(psec, "checkpoint_pos_z", 0.0))
			var pyaw := float(cfg.get_value(psec, "checkpoint_yaw", 0.0))
			if is_finite(ppx) and is_finite(ppy) and is_finite(ppz) and absf(ppx) < 4850.0 and absf(ppz) < 4850.0 and ppy > -5.0:
				return {"valid": true, "pos": Vector3(ppx, ppy, ppz), "yaw": pyaw}
	var scfg := ConfigFile.new()
	if scfg.load("user://character_slots.cfg") == OK:
		for uname: String in candidates:
			var ssec := _find_sec_ci(scfg, "slots_" + uname)
			if not ssec.is_empty():
				var parsed: Variant = JSON.parse_string(str(scfg.get_value(ssec, "items_json", "[]")))
				if parsed is Array and (parsed as Array).size() > 0:
					var arr := parsed as Array
					var a_idx := clampi(int(scfg.get_value(ssec, "active_index", 0)), 0, arr.size() - 1)
					if arr[a_idx] is Dictionary:
						var d := arr[a_idx] as Dictionary
						if bool(d.get("has_checkpoint", false)):
							var spx := float(d.get("checkpoint_pos_x", 0.0))
							var spy := float(d.get("checkpoint_pos_y", 0.0))
							var spz := float(d.get("checkpoint_pos_z", 0.0))
							var syaw := float(d.get("checkpoint_yaw", 0.0))
							if is_finite(spx) and is_finite(spy) and is_finite(spz) and absf(spx) < 4850.0 and absf(spz) < 4850.0 and spy > -5.0:
								return {"valid": true, "pos": Vector3(spx, spy, spz), "yaw": syaw}
	return {"valid": false}

func _restore_player_checkpoint() -> void:
	if _checkpoint_restored or _player == null or not is_instance_valid(_player):
		return
	var cp: Dictionary = {"valid": false}
	if GameManager != null and GameManager.has_method("get_saved_checkpoint"):
		cp = GameManager.call("get_saved_checkpoint") as Dictionary
	if not bool(cp.get("valid", false)):
		cp = _read_checkpoint_disk_fallback()
	if bool(cp.get("valid", false)):
		var dest: Vector3 = cp["pos"]
		var yaw: float = float(cp.get("yaw", 0.0))
		if is_finite(dest.x) and is_finite(dest.y) and is_finite(dest.z):
			var safe_pos := dest + Vector3(0.0, 0.25, 0.0)
			var w3d := _player.get_world_3d()
			if w3d != null and w3d.direct_space_state != null:
				var q := PhysicsRayQueryParameters3D.create(dest + Vector3(0.0, 4.0, 0.0), dest - Vector3(0.0, 12.0, 0.0))
				q.collision_mask = 1
				q.exclude = [_player.get_rid()]
				var hit := w3d.direct_space_state.intersect_ray(q)
				if not hit.is_empty():
					var hit_y: float = (hit["position"] as Vector3).y
					safe_pos = Vector3(dest.x, maxf(hit_y + 0.15, dest.y + 0.1), dest.z)
			_player.teleport_to(safe_pos, yaw)
			var world_root := get_parent()
			if world_root != null:
				var streamer_node := world_root.get_node_or_null("WorldStreamer")
				if streamer_node != null and streamer_node.has_method("set_follow_target"):
					streamer_node.call("set_follow_target", _player)
				var env_node := world_root.get_node_or_null("EnvironmentController")
				if env_node != null and env_node.has_method("set_follow_target"):
					env_node.call("set_follow_target", _player)
			if _player.visual_root != null:
				_player.visual_root.trigger_spawn_fade(1.25)
			if GameManager != null and GameManager.has_method("consume_post_update_flag") and bool(GameManager.call("consume_post_update_flag")):
				_player.emit_signal("attack_feedback", "Update selesai! Posisi karakter dipulihkan di koordinat terakhir.")
	else:
		# Tidak ada checkpoint valid -> pastikan karakter tidak pernah berada di tengah jalan lama (0, 0.35, 2)
		var road_dist := Vector2(_player.global_position.x, _player.global_position.z - 2.0).length()
		if road_dist < 1.5:
			var taman_spawn := Vector3(-80.0, 0.25, -97.6)
			_player.teleport_to(taman_spawn, 0.0)
	_checkpoint_restored = true

func _save_current_checkpoint(from_update: bool = false, force: bool = true) -> void:
	# Jangan pernah menimpa checkpoint valid sebelum pemain selesai dipulihkan atau saat sesi belum termuat.
	if not _checkpoint_restored:
		return
	if GameManager == null or GameManager.current_profile == null:
		return
	if _player == null or not is_instance_valid(_player):
		return
	var in_veh := (_active_veh_ref != null and is_instance_valid(_active_veh_ref))
	var save_pos: Vector3 = _active_veh_ref.global_position if in_veh else _player.global_position
	if not force and not from_update and save_pos.distance_squared_to(_last_saved_pos) < 4.0:
		return
	_last_saved_pos = save_pos
	var save_yaw: float = _active_veh_ref.global_rotation.y if in_veh else (_player.visual_root.rotation.y if _player.visual_root != null else _player.rotation.y)
	if GameManager.has_method("save_checkpoint"):
		GameManager.call("save_checkpoint", save_pos, save_yaw, from_update)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save_current_checkpoint()

func _on_player_vehicle_entered(v: NusantaraVehicle) -> void:
	_active_veh_ref = v
	if v != null and v.is_terminal_bus and not RoleplayManager.is_bus_job_active():
		var res := RoleplayManager.start_bus_route_with_bus(v.bus_route_id)
		if bool(res.get("ok", false)):
			_job_bus_ref = v
			_bus_countdown = NusantaraMapData.BUS_STOP_DURATION_SEC
			_bus_wait_started = false
			_bus_ui_emit_accum = 0.0
	elif v != null and v.is_depot_sweeper and not RoleplayManager.is_sweeper_job_active():
		var res_sw := RoleplayManager.start_sweeper_route_with_vehicle(v.sweeper_route_id)
		if bool(res_sw.get("ok", false)):
			_job_sweeper_ref = v

func _on_player_vehicle_exited() -> void:
	_active_veh_ref = null
	if _completing_job_vehicle:
		return
	if _job_bus_ref != null and is_instance_valid(_job_bus_ref):
		var bus_to_reset := _job_bus_ref
		_job_bus_ref = null
		_bus_wait_started = false
		_bus_countdown = NusantaraMapData.BUS_STOP_DURATION_SEC
		var bus_anchors := bus_to_reset.get_entry_anchors()
		var bus_exit_pos: Vector3 = bus_anchors["exit_pos"]
		var bus_exit_yaw: float = float(bus_anchors["door_face_yaw"]) + PI
		if RoleplayManager.is_bus_job_active():
			RoleplayManager.fail_bus_job("Anda keluar dari bus saat side job berlangsung! Misi gagal & bus dikembalikan ke terminal (jeda 30 detik).")
		bus_to_reset.force_release_driver()
		bus_to_reset.reset_to_home()
		if _player != null and is_instance_valid(_player) and _player.has_method("abort_exit_and_teleport"):
			_player.abort_exit_and_teleport(bus_exit_pos, bus_exit_yaw)
	if _job_sweeper_ref != null and is_instance_valid(_job_sweeper_ref):
		var sw_to_reset := _job_sweeper_ref
		_job_sweeper_ref = null
		var sw_anchors := sw_to_reset.get_entry_anchors()
		var sw_exit_pos: Vector3 = sw_anchors["exit_pos"]
		var sw_exit_yaw: float = float(sw_anchors["door_face_yaw"]) + PI
		if RoleplayManager.is_sweeper_job_active():
			RoleplayManager.fail_sweeper_job("Anda keluar dari kendaraan Sweeper saat side job berlangsung! Misi gagal & kendaraan dikembalikan ke depo (jeda 30 detik).")
		sw_to_reset.force_release_driver()
		sw_to_reset.reset_to_home()
		if _player != null and is_instance_valid(_player) and _player.has_method("abort_exit_and_teleport"):
			_player.abort_exit_and_teleport(sw_exit_pos, sw_exit_yaw)

func _exit_tree() -> void:
	_save_current_checkpoint()
	if _player != null and is_instance_valid(_player):
		if _player.vehicle_entered.is_connected(_on_player_vehicle_entered):
			_player.vehicle_entered.disconnect(_on_player_vehicle_entered)
		if _player.vehicle_exited.is_connected(_on_player_vehicle_exited):
			_player.vehicle_exited.disconnect(_on_player_vehicle_exited)
	if NetworkManager.peer_spawned.is_connected(_on_peer_spawned):
		NetworkManager.peer_spawned.disconnect(_on_peer_spawned)
	if NetworkManager.peer_removed.is_connected(_on_peer_removed):
		NetworkManager.peer_removed.disconnect(_on_peer_removed)
	if NetworkManager.peer_transform_received.is_connected(_on_peer_transform):
		NetworkManager.peer_transform_received.disconnect(_on_peer_transform)
	VoiceChatManager.clear_world_context()
	if RoleplayManager.mission_updated.is_connected(_on_mission_updated):
		RoleplayManager.mission_updated.disconnect(_on_mission_updated)
	if RoleplayManager.police_task_spawned.is_connected(_on_police_task_spawned):
		RoleplayManager.police_task_spawned.disconnect(_on_police_task_spawned)
	if RoleplayManager.vehicle_purchase_spawn_requested.is_connected(_on_spawn_owned_vehicle):
		RoleplayManager.vehicle_purchase_spawn_requested.disconnect(_on_spawn_owned_vehicle)
	if RoleplayManager.has_signal("vehicle_insurance_claim_spawn_requested") and RoleplayManager.vehicle_insurance_claim_spawn_requested.is_connected(_on_claim_insurance_spawn):
		RoleplayManager.vehicle_insurance_claim_spawn_requested.disconnect(_on_claim_insurance_spawn)
	if RoleplayManager.has_signal("garkot_vehicle_spawn_requested") and RoleplayManager.garkot_vehicle_spawn_requested.is_connected(_on_garkot_vehicle_spawn):
		RoleplayManager.garkot_vehicle_spawn_requested.disconnect(_on_garkot_vehicle_spawn)
	if RoleplayManager.has_signal("vehicle_lock_changed") and RoleplayManager.vehicle_lock_changed.is_connected(_on_vehicle_lock_changed):
		RoleplayManager.vehicle_lock_changed.disconnect(_on_vehicle_lock_changed)
	if RoleplayManager.has_signal("admin_all_vehicles_lock_requested") and RoleplayManager.admin_all_vehicles_lock_requested.is_connected(set_all_vehicles_locked):
		RoleplayManager.admin_all_vehicles_lock_requested.disconnect(set_all_vehicles_locked)
	if RoleplayManager.duty_changed.is_connected(_on_duty_changed):
		RoleplayManager.duty_changed.disconnect(_on_duty_changed)
	if GameManager.session_changed.is_connected(_on_session_changed):
		GameManager.session_changed.disconnect(_on_session_changed)
	_clear_police_target()

func _create_mission_beacon() -> void:
	_mission_beacon = MeshInstance3D.new()
	_mission_beacon.name = "MissionWaypointBeacon"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 1.6
	cyl.height = 18.0
	_mission_beacon.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.85, 0.55, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.06, 0.90, 0.55)
	mat.emission_energy_multiplier = 2.0
	_mission_beacon.material_override = mat
	_mission_beacon.visible = false
	get_parent().add_child.call_deferred(_mission_beacon)

func _set_beacon_color(col: Color) -> void:
	if _mission_beacon == null:
		return
	var mat := _mission_beacon.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = Color(col.r, col.g, col.b, 0.42)
		mat.emission = col

func _clear_police_target() -> void:
	if _police_target_node != null and is_instance_valid(_police_target_node):
		_police_target_node.queue_free()
	_police_target_node = null
	_police_suspect_anim = null
	_police_task_kind = ""

func _on_mission_updated(active: bool, _title: String, target_pos: Vector3, _reward: int) -> void:
	_mission_active = active
	_mission_target = target_pos
	if not active:
		_clear_police_target()
		_set_beacon_color(Color(0.06, 0.90, 0.55))
	else:
		var kind := str(RoleplayManager.active_mission.get("task_kind", "standard"))
		match kind:
			"patrol":
				_set_beacon_color(Color(0.16, 0.68, 0.98))
			"ticket":
				_set_beacon_color(Color(0.98, 0.68, 0.14))
			"arrest":
				_set_beacon_color(Color(0.96, 0.22, 0.26))
			"bus_route", "bus_pickup":
				var r_col_v: Variant = RoleplayManager.bus_job_state.get("color", Color(0.98, 0.78, 0.16))
				_set_beacon_color(r_col_v as Color if r_col_v is Color else Color(0.98, 0.78, 0.16))
			"sweeper_route", "sweeper_pickup":
				var sw_col_v: Variant = RoleplayManager.sweeper_job_state.get("color", Color(0.14, 0.88, 0.56))
				_set_beacon_color(sw_col_v as Color if sw_col_v is Color else Color(0.14, 0.88, 0.56))
			_:
				_set_beacon_color(Color(0.06, 0.90, 0.55))
	if _mission_beacon != null:
		_mission_beacon.visible = active
		_mission_beacon.global_position = target_pos + Vector3(0, 9.0, 0)

func _on_police_task_spawned(task_kind: String, target_pos: Vector3, _reward: int, _title: String) -> void:
	_clear_police_target()
	_police_task_kind = task_kind
	var world_node := get_parent()
	if world_node == null:
		return

	if task_kind == "ticket":
		var sb := StaticBody3D.new()
		sb.name = "PoliceTicketViolator"
		sb.collision_layer = 1
		sb.collision_mask = 0
		sb.position = target_pos
		sb.rotation.y = float(RoleplayManager.active_mission.get("yaw", 0.0))
		world_node.add_child(sb)
		NusantaraVehicleBuilder.build_traffic_vehicle(sb, NusantaraVehicleSpecs.VehicleType.SPORTS, Color(0.86, 0.16, 0.18))

		var marker_mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.26
		marker_mi.mesh = sph
		var m_mat := StandardMaterial3D.new()
		m_mat.albedo_color = Color(1.0, 0.70, 0.12)
		m_mat.emission_enabled = true
		m_mat.emission = Color(1.0, 0.72, 0.14)
		m_mat.emission_energy_multiplier = 2.0
		marker_mi.material_override = m_mat
		marker_mi.position = Vector3(0, 1.85, 0)
		sb.add_child(marker_mi)

		var area := InteractableObject.new()
		area.name = "TicketInteractArea"
		area.interact_type = InteractableObject.InteractType.INFO
		area.prompt_label = "Terbitkan Tilang"
		area.info_title = "TILANG LALU LINTAS"
		area.info_message = "Surat tilang diterbitkan! Pelanggar lalu lintas telah ditindak sesuai aturan."
		area.set_meta("rp_action", "POLICE_COMPLETE_TICKET")
		area.position = Vector3(0, 1.0, 0)
		var cs := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 3.5
		cs.shape = shape
		area.add_child(cs)
		sb.add_child(area)
		_police_target_node = sb

	elif task_kind == "arrest":
		var root := Node3D.new()
		root.name = "PoliceFleeingSuspect"
		root.position = target_pos
		world_node.add_child(root)

		_police_suspect_origin = target_pos
		_police_chase_angle = 0.0

		var anim := CharacterAnimator.new()
		anim.follow_global_profile = false
		root.add_child(anim)
		anim.set_npc_appearance(1, Color(0.10, 0.10, 0.12), Color(0.14, 0.14, 0.18), 0, Color(0.06, 0.05, 0.05), false)
		anim.play_animation("run")

		var beacon_mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.24
		beacon_mi.mesh = sph
		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = Color(0.96, 0.18, 0.22)
		r_mat.emission_enabled = true
		r_mat.emission = Color(1.0, 0.22, 0.24)
		r_mat.emission_energy_multiplier = 2.2
		beacon_mi.material_override = r_mat
		beacon_mi.position = Vector3(0, 2.25, 0)
		root.add_child(beacon_mi)

		var area := InteractableObject.new()
		area.name = "ArrestInteractArea"
		area.interact_type = InteractableObject.InteractType.INFO
		area.prompt_label = "Tangkap Kriminal"
		area.info_title = "PENANGKAPAN BERHASIL"
		area.info_message = "Tersangka buronan berhasil diborgol dan diamankan ke Polres Nusantara!"
		area.set_meta("rp_action", "POLICE_COMPLETE_ARREST")
		area.position = Vector3(0, 1.0, 0)
		var cs := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 3.2
		cs.shape = shape
		area.add_child(cs)
		root.add_child(area)

		_police_target_node = root
		_police_suspect_anim = anim

func _find_clear_vehicle_spawn(origin: Vector3) -> Vector3:
	var fwd := Vector3(0, 0, -1)
	if _player != null and _player.visual_root != null:
		fwd = (-_player.visual_root.global_transform.basis.z).normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x).normalized()
	var world_node: Node3D = get_parent() as Node3D
	var w3d: World3D = world_node.get_world_3d() if world_node != null else null
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state if w3d != null else null
	for offset: Vector3 in [right * 3.8, -right * 3.8, fwd * 4.5, Vector3(3.5, 0, 3.5)]:
		var cand: Vector3 = origin + offset + Vector3(0, 0.45, 0)
		if space == null:
			return cand
		var q := PhysicsRayQueryParameters3D.create(origin + Vector3(0, 0.8, 0), cand + Vector3(0, 0.5, 0), 1)
		if space.intersect_ray(q).is_empty():
			var gq := PhysicsRayQueryParameters3D.create(cand + Vector3(0, 2.0, 0), cand + Vector3(0, -4.0, 0), 1)
			var ghit := space.intersect_ray(gq)
			if not ghit.is_empty():
				var gpos: Vector3 = ghit["position"]
				cand.y = gpos.y + 0.55
			return cand
	return origin + Vector3(0.0, 0.55, 3.8)

func _on_spawn_owned_vehicle(v_type: int) -> void:
	var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	var in_veh := (_active_veh_ref != null and is_instance_valid(_active_veh_ref))
	if in_veh and int(_active_veh_ref.vehicle_type) == v_type and _active_veh_ref.is_owned_by(acc_id):
		return
	var origin := _active_veh_ref.global_position if in_veh else (_player.global_position if _player != null else Vector3.ZERO)
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		if _spawned_personal_vehicle.get_driver() == null:
			_spawned_personal_vehicle.queue_free()
			_spawned_personal_vehicle = null
	var spawn_pos := _find_clear_vehicle_spawn(origin)
	var spawn_yaw := 0.0
	if _player != null and _player.visual_root != null:
		var fwd := -_player.visual_root.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.001:
			spawn_yaw = atan2(fwd.x, fwd.z)
	# Jika pemain membeli / memanggil kendaraan dari dalam area Dealer Nusantara, munculkan rapi di jalur keluar depan showroom
	var dealer_center := Vector3(204.0, 0.0, -80.5)
	if Vector2(origin.x - dealer_center.x, origin.z - dealer_center.z).length() <= 24.0:
		spawn_pos = Vector3(204.0, 0.45, -67.5)
		spawn_yaw = 0.0
	var veh := VEHICLE_SCENE.instantiate() as NusantaraVehicle
	veh.vehicle_type = v_type as NusantaraVehicleSpecs.VehicleType
	veh.owner_id = acc_id
	veh.plate_number = RoleplayManager.get_owned_vehicle_plate(v_type)
	veh.is_locked = RoleplayManager.is_owned_vehicle_locked(v_type)
	veh.position = spawn_pos
	veh.rotation = Vector3(0.0, spawn_yaw, 0.0)
	var parent_node: Node = get_parent().get_node_or_null("WorldVehicles")
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(veh)
	veh.set_locked(veh.is_locked)
	_connect_vehicle_signals(veh)
	_spawned_personal_vehicle = veh

func _bind_all_existing_vehicles() -> void:
	var parent_node: Node = get_parent().get_node_or_null("WorldVehicles")
	if parent_node == null:
		return
	for child: Node in parent_node.get_children():
		var v := child as NusantaraVehicle
		if v != null:
			_connect_vehicle_signals(v)

func _connect_vehicle_signals(veh: NusantaraVehicle) -> void:
	if veh == null or not is_instance_valid(veh):
		return
	if not veh.vehicle_destroyed.is_connected(_on_vehicle_destroyed):
		veh.vehicle_destroyed.connect(_on_vehicle_destroyed)

func _on_claim_insurance_spawn(v_type: int, depot_key: String) -> void:
	var depot_info: Dictionary = NusantaraWorldRegions.INSURANCE_DEPOTS.get(depot_key, NusantaraWorldRegions.INSURANCE_DEPOTS["hutan"])
	var spawn_pos: Vector3 = depot_info["spawn_pos"] as Vector3
	var spawn_yaw: float = float(depot_info["spawn_yaw_deg"])
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		if _spawned_personal_vehicle.get_driver() == null:
			_spawned_personal_vehicle.queue_free()
			_spawned_personal_vehicle = null
	var veh := VEHICLE_SCENE.instantiate() as NusantaraVehicle
	veh.vehicle_type = v_type as NusantaraVehicleSpecs.VehicleType
	veh.owner_id = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	veh.plate_number = RoleplayManager.get_owned_vehicle_plate(v_type)
	veh.is_locked = false
	veh.position = spawn_pos
	veh.rotation_degrees = Vector3(0.0, spawn_yaw, 0.0)
	var parent_node: Node = get_parent().get_node_or_null("WorldVehicles")
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(veh)
	veh.repair_vehicle()
	veh.refuel_full()
	veh.set_locked(false)
	_connect_vehicle_signals(veh)
	_spawned_personal_vehicle = veh

func try_store_vehicle_in_garkot(veh: NusantaraVehicle, garkot_key: String) -> Dictionary:
	if veh == null or not is_instance_valid(veh):
		return {"ok": false, "error": "Kendaraan tidak ditemukan."}
	if veh.is_terminal_bus or veh.is_depot_sweeper:
		return {"ok": false, "error": "Kendaraan kerja (Bus/Sweeper) tidak dapat disimpan di Garkot."}
	var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	if not veh.is_owned_by(acc_id) and not GameManager.is_admin_session():
		return {"ok": false, "error": "Hanya kendaraan pribadi milik Anda yang dapat disimpan di Garkot."}
	if not RoleplayManager.has_method("store_vehicle_in_garkot"):
		return {"ok": false, "error": "Tutup penuh & buka ulang aplikasi agar fitur simpan Garkot aktif."}
	var res: Dictionary = RoleplayManager.call("store_vehicle_in_garkot", int(veh.vehicle_type), garkot_key, veh.get_health(), veh.get_fuel()) as Dictionary
	if not bool(res.get("ok", false)):
		return res
	var exit_pos: Vector3 = veh.global_position + Vector3(2.2, 0.25, 0.0)
	var exit_yaw: float = veh.global_rotation.y
	var anchors: Dictionary = veh.get_entry_anchors()
	if anchors.has("exit_pos"):
		exit_pos = anchors["exit_pos"] as Vector3
	if anchors.has("door_face_yaw"):
		exit_yaw = float(anchors["door_face_yaw"]) + PI
	var driver: Node3D = veh.get_driver()
	if driver != null:
		veh.force_release_driver()
		if _player != null and is_instance_valid(_player) and (_player == driver or _player.get_current_vehicle() == veh):
			if _player.has_method("exit_from_vehicle"):
				_player.exit_from_vehicle()
			if _player.has_method("abort_exit_and_teleport"):
				_player.abort_exit_and_teleport(exit_pos, exit_yaw)
	if _spawned_personal_vehicle == veh:
		_spawned_personal_vehicle = null
	if _active_veh_ref == veh:
		_active_veh_ref = null
	veh.queue_free()
	return res

func try_store_nearest_owned_vehicle(garkot_key: String) -> Dictionary:
	if _active_veh_ref != null and is_instance_valid(_active_veh_ref):
		return try_store_vehicle_in_garkot(_active_veh_ref, garkot_key)
	var ref_pos := _player.global_position if (_player != null and is_instance_valid(_player)) else Vector3.ZERO
	var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	var best_veh: NusantaraVehicle = null
	var best_dist_sq: float = 28.0 * 28.0
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		var d_sq := ref_pos.distance_squared_to(_spawned_personal_vehicle.global_position)
		if d_sq <= best_dist_sq:
			best_dist_sq = d_sq
			best_veh = _spawned_personal_vehicle
	var tree := get_tree()
	if tree != null:
		for node_v: Variant in tree.get_nodes_in_group("vehicles"):
			var v := node_v as NusantaraVehicle
			if v == null or not is_instance_valid(v):
				continue
			if v.is_terminal_bus or v.is_depot_sweeper:
				continue
			if not v.is_owned_by(acc_id) and not GameManager.is_admin_session():
				continue
			var d2 := ref_pos.distance_squared_to(v.global_position)
			if d2 < best_dist_sq:
				best_dist_sq = d2
				best_veh = v
	if best_veh == null:
		return {"ok": false, "error": "Tidak ada kendaraan pribadi Anda di dekat garasi ini (maks 28m)."}
	return try_store_vehicle_in_garkot(best_veh, garkot_key)

func _on_garkot_vehicle_spawn(v_type: int, saved_hp: float, saved_fuel: float) -> void:
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		if _spawned_personal_vehicle.get_driver() == null:
			_spawned_personal_vehicle.queue_free()
			_spawned_personal_vehicle = null
	var spawn_pos := Vector3(0.0, 0.55, 0.0)
	var spawn_yaw := 0.0
	if _player != null and is_instance_valid(_player):
		var fwd := -_player.visual_root.global_transform.basis.z if _player.visual_root != null else -_player.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			fwd = Vector3(0.0, 0.0, -1.0)
		else:
			fwd = fwd.normalized()
		var base_y := _player.global_position.y
		spawn_pos = _player.global_position + fwd * 4.8 + Vector3(0.0, 0.55, 0.0)
		spawn_yaw = atan2(fwd.x, fwd.z)
		var w3d := _player.get_world_3d()
		if w3d != null and w3d.direct_space_state != null:
			var q := PhysicsRayQueryParameters3D.create(Vector3(spawn_pos.x, base_y + 2.2, spawn_pos.z), Vector3(spawn_pos.x, base_y - 4.0, spawn_pos.z), 1)
			q.exclude = [_player.get_rid()]
			var hit := w3d.direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				spawn_pos.y = (hit["position"] as Vector3).y + 0.55
	var veh := VEHICLE_SCENE.instantiate() as NusantaraVehicle
	veh.vehicle_type = v_type as NusantaraVehicleSpecs.VehicleType
	veh.owner_id = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	veh.plate_number = RoleplayManager.get_owned_vehicle_plate(v_type)
	veh.is_locked = false
	veh.position = spawn_pos
	veh.rotation = Vector3(0.0, spawn_yaw, 0.0)
	var parent_node: Node = get_parent().get_node_or_null("WorldVehicles")
	if parent_node == null:
		parent_node = get_parent()
	parent_node.add_child(veh)
	veh.set_health_and_fuel(saved_hp, saved_fuel)
	veh.set_locked(false)
	_connect_vehicle_signals(veh)
	_spawned_personal_vehicle = veh

func _on_vehicle_destroyed(veh: NusantaraVehicle, reason: String) -> void:
	if veh == null or not is_instance_valid(veh):
		return
	var destroy_pos := veh.global_position
	var was_driver := (veh.get_driver() != null)
	if was_driver:
		veh.force_release_driver()
		if _player != null and is_instance_valid(_player) and _player.get_current_vehicle() == veh and _player.has_method("exit_from_vehicle"):
			_player.exit_from_vehicle()
		if reason == "masuk air" and _player != null and is_instance_valid(_player):
			_player.global_position += Vector3(0.0, 1.35, 0.0)

	if veh.is_terminal_bus:
		if _job_bus_ref == veh:
			_job_bus_ref = null
			_bus_wait_started = false
			_bus_countdown = NusantaraMapData.BUS_STOP_DURATION_SEC
		if RoleplayManager.is_bus_job_active():
			RoleplayManager.fail_bus_job("Bus %s! Misi dibatalkan & bus dikembalikan ke terminal." % reason)
		veh.reset_to_home()
		return

	if veh.is_depot_sweeper:
		if _job_sweeper_ref == veh:
			_job_sweeper_ref = null
		if RoleplayManager.is_sweeper_job_active():
			RoleplayManager.fail_sweeper_job("Kendaraan Sweeper %s! Misi dibatalkan & unit dikembalikan ke depo." % reason)
		veh.reset_to_home()
		return

	var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	if veh.is_owned_by(acc_id):
		var res := RoleplayManager.send_vehicle_to_insurance(int(veh.vehicle_type), reason, destroy_pos)
		var v_name := str(res.get("name", "Kendaraan"))
		var v_plate := str(res.get("plate", ""))
		var depot_name := str(res.get("depot_name", "Asuransi Kota Hutan"))
		if _player != null and is_instance_valid(_player):
			if bool(res.get("expired", false)):
				_player.emit_signal(
					"info_interact_triggered",
					"ASURANSI HABIS (3/3)",
					"%s [%s] %s!\n\nBatas klaim asuransi (3/3) kendaraan ini telah habis sehingga unit HANGUS PERMANEN.\nBeli ulang kendaraan baru di Dealer untuk mendapatkan 3 kuota klaim baru." % [v_name, v_plate, reason.to_upper()]
				)
			else:
				var fee_txt := GameManager.format_rupiah(int(res.get("fee", 0)))
				var used := int(res.get("used", 0))
				_player.emit_signal(
					"info_interact_triggered",
					"KENDARAAN DI ASURANSI",
					"%s [%s] %s!\n\nUnit telah diamankan di %s.\nBiaya Klaim: %s\nStatus Klaim: %d / %d (maks. 3 kali per kendaraan)\n\nDatangi kantor Asuransi Kota Hutan atau Kota Gurun untuk klaim & mengambil kendaraan." % [v_name, v_plate, reason.to_upper(), depot_name, fee_txt, used, RoleplayManager.MAX_INSURANCE_CLAIMS]
				)
		if _spawned_personal_vehicle == veh:
			_spawned_personal_vehicle = null
		veh.queue_free()
		return

	if veh._home_pos != Vector3.ZERO:
		veh.reset_to_home()
	else:
		veh.queue_free()

func _release_job_vehicle(veh_ref: NusantaraVehicle) -> void:
	if veh_ref == null or not is_instance_valid(veh_ref):
		return
	if veh_ref.get_driver() != null:
		veh_ref.force_release_driver()
		if _player != null and _player.get_current_vehicle() == veh_ref and _player.has_method("exit_from_vehicle"):
			_player.exit_from_vehicle()
	veh_ref.reset_to_home()

func _on_duty_changed(_job_id: String, on_duty: bool, _uniform_id: String) -> void:
	if on_duty or _completing_job_vehicle:
		return
	if _job_bus_ref != null:
		var old_bus := _job_bus_ref
		_job_bus_ref = null
		_bus_wait_started = false
		_bus_countdown = NusantaraMapData.BUS_STOP_DURATION_SEC
		_release_job_vehicle(old_bus)
	if _job_sweeper_ref != null:
		var old_sw := _job_sweeper_ref
		_job_sweeper_ref = null
		_release_job_vehicle(old_sw)

func _on_session_changed(_logged_in: bool) -> void:
	if _job_bus_ref != null:
		var old_bus := _job_bus_ref
		_job_bus_ref = null
		_bus_wait_started = false
		_bus_countdown = NusantaraMapData.BUS_STOP_DURATION_SEC
		_release_job_vehicle(old_bus)
	if _job_sweeper_ref != null:
		var old_sw := _job_sweeper_ref
		_job_sweeper_ref = null
		_release_job_vehicle(old_sw)
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
		if not _spawned_personal_vehicle.is_owned_by(acc_id):
			_spawned_personal_vehicle = null

func _on_vehicle_lock_changed(v_type: int, locked: bool) -> void:
	var parent_node: Node = get_parent().get_node_or_null("WorldVehicles")
	if parent_node == null:
		parent_node = get_parent()
	var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
	for child: Node in parent_node.get_children():
		var v := child as NusantaraVehicle
		if v != null and int(v.vehicle_type) == v_type and v.is_owned_by(acc_id):
			v.set_locked(locked)
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		if int(_spawned_personal_vehicle.vehicle_type) == v_type and _spawned_personal_vehicle.is_owned_by(acc_id):
			_spawned_personal_vehicle.set_locked(locked)

func set_all_vehicles_locked(locked: bool) -> void:
	var parent_node: Node = get_parent().get_node_or_null("WorldVehicles")
	if parent_node == null:
		return
	for child: Node in parent_node.get_children():
		var v := child as NusantaraVehicle
		if v != null:
			v.set_locked(locked)

func get_spawned_personal_vehicle() -> NusantaraVehicle:
	if _spawned_personal_vehicle != null and is_instance_valid(_spawned_personal_vehicle):
		return _spawned_personal_vehicle
	return null

func _on_peer_spawned(pid: int, profile_dict: Dictionary) -> void:
	if _remote_nodes.has(pid):
		return
	var rp := NusantaraRemotePlayer.new()
	rp.setup(pid, profile_dict)
	get_parent().add_child(rp)
	_remote_nodes[pid] = rp

func _on_peer_removed(pid: int) -> void:
	if _remote_nodes.has(pid):
		var node: Node = _remote_nodes[pid]
		_remote_nodes.erase(pid)
		if is_instance_valid(node):
			node.queue_free()

func _on_peer_transform(pid: int, pos: Vector3, rot_y: float, anim_name: String, in_veh: bool, veh_type: int = -1) -> void:
	if _remote_nodes.has(pid):
		var rp := _remote_nodes[pid] as NusantaraRemotePlayer
		if rp != null and is_instance_valid(rp):
			rp.apply_network_state(pos, rot_y, anim_name, in_veh, veh_type)

func get_remote_positions() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for rp_val in _remote_nodes.values():
		var rp := rp_val as Node3D
		if rp != null and is_instance_valid(rp):
			pts.append(rp.global_position)
	return pts

func get_remote_player_node(pid: int) -> Node3D:
	if _remote_nodes.has(pid):
		var rp := _remote_nodes[pid] as Node3D
		if rp != null and is_instance_valid(rp):
			return rp
	return null

func _process(delta: float) -> void:
	if _player == null:
		return

	var in_veh := (_active_veh_ref != null and is_instance_valid(_active_veh_ref))
	var current_pos := _active_veh_ref.global_position if in_veh else _player.global_position
	var current_yaw := _active_veh_ref.global_rotation.y if in_veh else (_player.visual_root.global_rotation.y if _player.visual_root != null else _player.global_rotation.y)

	# Gerakkan target kriminal yang melarikan diri agar terus dikejar polisi
	if _mission_active and _police_task_kind == "arrest" and _police_target_node != null and is_instance_valid(_police_target_node):
		_police_chase_angle += delta * 0.52
		var orbit_r := 8.5
		var next_x := _police_suspect_origin.x + cos(_police_chase_angle) * orbit_r
		var next_z := _police_suspect_origin.z + sin(_police_chase_angle) * orbit_r
		var prev_pos := _police_target_node.global_position
		var next_pos := Vector3(next_x, _police_suspect_origin.y, next_z)
		var move_dir := Vector3(next_pos.x - prev_pos.x, 0.0, next_pos.z - prev_pos.z)
		_police_target_node.global_position = next_pos
		if move_dir.length_squared() > 0.0001:
			_police_target_node.rotation.y = atan2(-move_dir.x, -move_dir.z)
		if _police_suspect_anim != null:
			_police_suspect_anim.play_animation("run")
		_mission_target = next_pos
		RoleplayManager.active_mission["target_pos"] = next_pos
		if _mission_beacon != null:
			_mission_beacon.global_position = next_pos + Vector3(0, 9.0, 0)

	# Cek penyelesaian misi otomatis & logika halte bus 30 detik
	if _mission_active:
		var kind := str(RoleplayManager.active_mission.get("task_kind", "standard"))
		if kind == "standard" or kind == "patrol":
			var dist := Vector2(current_pos.x - _mission_target.x, current_pos.z - _mission_target.z).length()
			if dist <= 7.0:
				RoleplayManager.complete_active_mission()
		elif kind == "bus_route" and _job_bus_ref != null and is_instance_valid(_job_bus_ref) and _active_veh_ref == _job_bus_ref:
			var dist_b := Vector2(_job_bus_ref.global_position.x - _mission_target.x, _job_bus_ref.global_position.z - _mission_target.z).length()
			var kmh_b := _job_bus_ref.linear_velocity.length() * 3.6
			var inside_stop := dist_b <= NusantaraMapData.BUS_STOP_RADIUS_M
			var is_stopped := kmh_b <= 14.0
			var warned := false
			var waiting := false
			if inside_stop and is_stopped:
				waiting = true
				_bus_wait_started = true
				_bus_countdown = maxf(0.0, _bus_countdown - delta)
				if _bus_countdown <= 0.0:
					_bus_countdown = NusantaraMapData.BUS_STOP_DURATION_SEC
					_bus_wait_started = false
					_completing_job_vehicle = true
					var finished := RoleplayManager.advance_bus_stop()
					_completing_job_vehicle = false
					if finished:
						var completed_bus := _job_bus_ref
						_job_bus_ref = null
						if completed_bus.get_driver() != null:
							completed_bus.force_release_driver()
						if _player != null:
							if _player.has_method("exit_from_vehicle"):
								_player.exit_from_vehicle()
							if _player.has_method("teleport_to"):
								_player.teleport_to(NusantaraMapData.BUS_TERMINAL_KIOSK_POS + Vector3(0.0, 0.4, 2.0), 0.0)
						completed_bus.reset_to_home()
						return
					else:
						RoleplayManager.update_bus_countdown(_bus_countdown, false, false)
						_bus_ui_emit_accum = 0.0
			elif _bus_wait_started and not inside_stop:
				warned = true
			_bus_ui_emit_accum += delta
			if _bus_ui_emit_accum >= 0.15:
				_bus_ui_emit_accum = 0.0
				RoleplayManager.update_bus_countdown(_bus_countdown, waiting, warned)
		elif kind == "sweeper_route" and _job_sweeper_ref != null and is_instance_valid(_job_sweeper_ref) and _active_veh_ref == _job_sweeper_ref:
			var dist_sw := Vector2(_job_sweeper_ref.global_position.x - _mission_target.x, _job_sweeper_ref.global_position.z - _mission_target.z).length()
			if dist_sw <= NusantaraMapData.SWEEPER_CHECKPOINT_RADIUS_M:
				_completing_job_vehicle = true
				var sw_finished := RoleplayManager.advance_sweeper_checkpoint()
				_completing_job_vehicle = false
				if sw_finished:
					var completed_sw := _job_sweeper_ref
					_job_sweeper_ref = null
					if completed_sw.get_driver() != null:
						completed_sw.force_release_driver()
					if _player != null:
						if _player.has_method("exit_from_vehicle"):
							_player.exit_from_vehicle()
						if _player.has_method("teleport_to"):
							_player.teleport_to(NusantaraMapData.SWEEPER_DEPOT_KIOSK_POS + Vector3(0.0, 0.4, 2.0), 0.0)
					completed_sw.reset_to_home()
					return

	# Sinkronisasi Multiplayer 20Hz + kirim instan saat transisi animasi lompat penting berubah
	if NetworkManager.is_online():
		_sync_timer += delta
		var anim_name := "idle"
		var veh_type := -1
		if in_veh:
			veh_type = int(_active_veh_ref.vehicle_type)
			anim_name = "ride_moto" if veh_type == NusantaraVehicleSpecs.VehicleType.MOTORCYCLE else "drive_car"
		elif _player.visual_root != null:
			anim_name = _player.visual_root.get_sync_anim_name()

		var critical_anim_changed := (anim_name != _last_synced_anim) and (anim_name.begins_with("jump") or anim_name == "falling")
		if _sync_timer >= 0.05 or (critical_anim_changed and _sync_timer >= 0.016):
			_sync_timer = 0.0
			_last_synced_anim = anim_name
			NetworkManager.send_local_transform(current_pos, current_yaw, anim_name, in_veh, veh_type)

	_checkpoint_timer += delta
	if _checkpoint_timer >= 15.0:
		_checkpoint_timer = 0.0
		_save_current_checkpoint(false, false)
