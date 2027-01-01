class_name PlayerController
extends CharacterBody3D

## Controller Karakter 3D Utama:
## - Gerak halus & dinamis (Walk, Run, Sprint + body banking, Jump, Crouch, Climb, Sit, Swim, Dive)
## - Sistem Darah Utama (HP), Darah Putih (Armor), dan Oksigen saat masuk air
## - Fall damage, drowning damage jika oksigen habis, serta respawn aman di RS Nusantara.

signal state_changed(state_name: String)
signal interact_prompt_changed(show_prompt: bool, label: String)
signal info_interact_triggered(title: String, message: String)
signal vehicle_entered(vehicle: NusantaraVehicle)
signal vehicle_exited
signal water_state_changed(in_water: bool, is_diving: bool, oxygen_pct: float)
signal vitals_changed(hp: float, armor: float, oxygen: float, in_water: bool)
signal needs_changed(hunger: float, thirst: float)
signal player_fainted
signal fainted_started(reason: String, wait_seconds: float, has_nurse: bool)
signal fainted_updated(remaining_sec: float, has_nurse: bool, signal_sent: bool)
signal revived(at_hospital: bool, healer_name: String)
signal sickness_changed(is_sick: bool, reason: String)
signal underwater_camera_changed(is_underwater: bool)
signal attack_feedback(msg: String)
signal weapon_state_changed(equipped_id: String, mag_ammo: int, reserve_ammo: int)

enum MoveState {
	IDLE,
	WALKING,
	RUNNING,
	SPRINT,
	JUMP_PREPARATION,
	JUMP_TAKEOFF,
	JUMP_AIRBORNE,
	FALLING,
	JUMP_LANDING,
	RECOVERING,
	CROUCH,
	CLIMB,
	SIT,
	SWIM,
	DIVE,
	ENTERING_VEHICLE,
	EXITING_VEHICLE,
	FAINTED,
}

const WALK_SPEED := 2.6
const RUN_SPEED := 5.6
const SPRINT_SPEED := 8.6
const CROUCH_SPEED := 2.3
const CLIMB_SPEED := 3.2
const SWIM_SPEED := 3.8
const DIVE_SPEED := 3.2
const JUMP_VELOCITY := 6.4
const GRAVITY := 18.5
const HOSPITAL_RESPAWN_POS := Vector3(18.0, 0.45, 10.0)
const FAINTED_WAIT_REALTIME_SEC := 300.0

@onready var standing_col: CollisionShape3D = $StandingCollider
@onready var crouch_col: CollisionShape3D = $CrouchCollider
@onready var stand_check_ray: RayCast3D = $StandCheckRay
@onready var visual_root: CharacterAnimator = $VisualRoot
@onready var camera_rig: ThirdPersonCamera = $CameraPivot
@onready var detector_area: Area3D = $InteractDetector
@onready var water_detector: Area3D = $WaterDetector

var current_state: MoveState = MoveState.IDLE
var health: float = 100.0
var armor: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0
var is_fainted: bool = false
var _faint_reason: String = ""
var _faint_deadline_unix: float = 0.0
var _faint_emit_timer: float = 0.0
var _faint_signal_sent: bool = false
var _faint_signal_cooldown: float = 0.0
var _is_sick: bool = false
var _sickness_reason: String = ""
var _needs_emit_timer: float = 0.0
var _starve_dmg_timer: float = 0.0

var _move_input: Vector2 = Vector2.ZERO
var _sprint_active: bool = false
var _crouch_active: bool = false
var _jump_requested: bool = false
var _jump_buffer_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_prep_timer: float = 0.0
var _jump_takeoff_timer: float = 0.0
var _jump_land_timer: float = 0.0
var _jump_recover_timer: float = 0.0
var _jump_is_running: bool = false
var _jump_is_vault: bool = false
var _jump_side_bias: float = 0.0
var _landing_impact_norm: float = 0.0
var _ground_dist: float = 0.0
var _ground_surface: String = "concrete"
var _last_raw_input_y: float = 0.0
var _swim_up_held: bool = false
var _dive_down_held: bool = false

var _in_water_volume: bool = false
var _water_areas: Array[Area3D] = []
var _water_level: float = -0.35
var _oxygen: float = 100.0
var _cam_underwater: bool = false
var _last_air_y_vel: float = 0.0
var _was_in_air: bool = false
var _prev_yaw: float = 0.0
var _water_ui_timer: float = 0.0

var _nearby_interactables: Array[InteractableObject] = []
var _nearby_ladders: Array[InteractableObject] = []
var _active_interactable: InteractableObject = null
var _sitting_bench: InteractableObject = null
var _active_ladder: InteractableObject = null
var _climb_reenter_cooldown: float = 0.0
var _current_vehicle: NusantaraVehicle = null
var _seq_vehicle: NusantaraVehicle = null
var _seq_timer: float = 0.0
var _seq_start_pos: Vector3 = Vector3.ZERO
var _seq_start_yaw: float = 0.0
var _seq_door_opened: bool = false
var _seq_door_closed: bool = false
var _seq_is_moto: bool = false
var _seq_waypoints: Array[Vector3] = []
var _seq_wp_index: int = 0
var _seq_phase: int = 0

var _city_life: NusantaraCityLifeManager = null
var _attack_timer: float = 0.0
var _attack_anim_name: String = ""
var _combo_step: int = 0
var _combo_window: float = 0.0
var _equipped_weapon: String = "unarmed"
var pistol_mag_ammo: int = 0
const PISTOL_MAG_SIZE := 15
var _shoot_sfx_player: AudioStreamPlayer = null

func get_current_vehicle() -> NusantaraVehicle:
	return _current_vehicle

func _ready() -> void:
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.35
	wall_min_slide_angle = deg_to_rad(15.0)
	safe_margin = 0.02

	crouch_col.disabled = true
	standing_col.disabled = false

	if GameManager.current_profile != null:
		health = clampf(GameManager.current_profile.health, 15.0, 100.0)
		armor = clampf(GameManager.current_profile.armor, 0.0, 100.0)
		hunger = clampf(GameManager.current_profile.hunger, 0.0, 100.0)
		thirst = clampf(GameManager.current_profile.thirst, 0.0, 100.0)

	detector_area.area_entered.connect(_on_detector_area_entered)
	detector_area.area_exited.connect(_on_detector_area_exited)
	if water_detector != null:
		water_detector.area_entered.connect(_on_water_entered)
		water_detector.area_exited.connect(_on_water_exited)

	if camera_rig != null:
		camera_rig.global_position = global_position + Vector3(0, 1.48, 0)
		camera_rig.add_excluded_rid(get_rid())

	_prev_yaw = visual_root.rotation.y
	if not InventoryManager.equipped_changed.is_connected(_on_inventory_equipped_changed):
		InventoryManager.equipped_changed.connect(_on_inventory_equipped_changed)
	if not InventoryManager.inventory_changed.is_connected(_on_inventory_changed_weapon):
		InventoryManager.inventory_changed.connect(_on_inventory_changed_weapon)
	if not NetworkManager.medical_revive_received.is_connected(_on_medical_revive_received):
		NetworkManager.medical_revive_received.connect(_on_medical_revive_received)
	_on_inventory_equipped_changed(InventoryManager.equipped_item_id)
	_emit_vitals()
	if visual_root != null:
		visual_root.call_deferred("trigger_spawn_fade", 1.35)

func _exit_tree() -> void:
	if InventoryManager.equipped_changed.is_connected(_on_inventory_equipped_changed):
		InventoryManager.equipped_changed.disconnect(_on_inventory_equipped_changed)
	if InventoryManager.inventory_changed.is_connected(_on_inventory_changed_weapon):
		InventoryManager.inventory_changed.disconnect(_on_inventory_changed_weapon)
	if NetworkManager.medical_revive_received.is_connected(_on_medical_revive_received):
		NetworkManager.medical_revive_received.disconnect(_on_medical_revive_received)

func _on_medical_revive_received(healer_name: String) -> void:
	revive_by_nurse(healer_name)

func _on_inventory_equipped_changed(item_id: String) -> void:
	_equipped_weapon = item_id
	if visual_root != null:
		visual_root.set_weapon_visible(item_id)
	if item_id == "pistol_9mm" and pistol_mag_ammo <= 0:
		_load_mag_from_reserve(false)
	_emit_weapon_state()

func _on_inventory_changed_weapon() -> void:
	if _equipped_weapon == "pistol_9mm" and pistol_mag_ammo <= 0:
		_load_mag_from_reserve(false)
	_emit_weapon_state()

func _emit_weapon_state() -> void:
	emit_signal("weapon_state_changed", _equipped_weapon, pistol_mag_ammo, InventoryManager.get_item_qty("ammo_9mm"))

func _get_city_life() -> NusantaraCityLifeManager:
	if _city_life == null or not is_instance_valid(_city_life):
		var sc := get_tree().current_scene
		if sc != null:
			_city_life = sc.find_child("CityLifeManager", true, false) as NusantaraCityLifeManager
	return _city_life

func _load_mag_from_reserve(announce: bool = true) -> bool:
	var reserve := InventoryManager.get_item_qty("ammo_9mm")
	if reserve <= 0:
		if announce:
			emit_signal("attack_feedback", "Peluru 9mm habis! Beli di Toko Senjata Gurun.")
		return false
	var need := PISTOL_MAG_SIZE - pistol_mag_ammo
	if need <= 0:
		return false
	var take := mini(need, reserve)
	for _i in range(take):
		InventoryManager.consume_item("ammo_9mm")
	pistol_mag_ammo += take
	if announce:
		emit_signal("attack_feedback", "Reload Pistol 9mm (+%d peluru)" % take)
	_emit_weapon_state()
	return true

func reload_pistol() -> void:
	if is_fainted or _equipped_weapon != "pistol_9mm":
		return
	_load_mag_from_reserve(true)

func trigger_punch() -> void:
	if is_fainted:
		return
	if current_state in [MoveState.SIT, MoveState.CLIMB, MoveState.SWIM, MoveState.DIVE, MoveState.ENTERING_VEHICLE, MoveState.EXITING_VEHICLE, MoveState.FAINTED]:
		return
	if _attack_timer > 0.08:
		return
	var cl := _get_city_life()
	var fwd := -visual_root.global_transform.basis.z
	var target: Dictionary = cl.find_melee_target(global_position, fwd, 2.75) if cl != null else {}
	var target_down := (not target.is_empty()) and (str(target.get("state", "alive")) == "down")

	if target_down:
		_attack_anim_name = "stomp"
		_attack_timer = 0.44
		_combo_step = 0
		_combo_window = 0.0
		visual_root.play_animation("stomp", 1.05, true)
		var out_stomp := cl.apply_npc_hit(target, 36.0, false)
		emit_signal("attack_feedback", "INJAKAN TELAK!" if out_stomp == "ko" else "INJAK LAWAN! (-36 HP)")
		return

	var dmg := 22.0
	var knock := false
	match _combo_step:
		0:
			_attack_anim_name = "punch_jab"
			_attack_timer = 0.30
			dmg = 22.0
			_combo_step = 1
		1:
			_attack_anim_name = "punch_cross"
			_attack_timer = 0.34
			dmg = 26.0
			_combo_step = 2
		_:
			_attack_anim_name = "punch_hook"
			_attack_timer = 0.40
			dmg = 34.0
			knock = true
			_combo_step = 0
	_combo_window = 0.95
	visual_root.play_animation(_attack_anim_name, 1.08, true)

	if cl != null and not target.is_empty():
		var outcome := cl.apply_npc_hit(target, dmg, knock)
		if outcome == "knockdown":
			emit_signal("attack_feedback", "KNOCKDOWN! Lawan jatuh — pukul lagi untuk menginjak!")
		elif outcome == "ko":
			emit_signal("attack_feedback", "K.O.! Lawan tumbang!")
		else:
			emit_signal("attack_feedback", "Pukulan kena! (-%d HP)" % roundi(dmg))

func trigger_shoot() -> void:
	if is_fainted:
		return
	if _equipped_weapon != "pistol_9mm":
		trigger_punch()
		return
	if current_state in [MoveState.SIT, MoveState.CLIMB, MoveState.SWIM, MoveState.DIVE, MoveState.ENTERING_VEHICLE, MoveState.EXITING_VEHICLE, MoveState.FAINTED]:
		return
	if _attack_timer > 0.06:
		return
	if pistol_mag_ammo <= 0:
		if not _load_mag_from_reserve(true):
			return
		return
	pistol_mag_ammo -= 1
	_attack_anim_name = "pistol_shoot"
	_attack_timer = 0.22
	visual_root.play_animation("pistol_shoot", 1.15, true)
	visual_root.flash_muzzle()
	_play_gunshot_sfx()

	var fwd := -visual_root.global_transform.basis.z
	if camera_rig != null and camera_rig.camera != null:
		var cam_fwd := -camera_rig.camera.global_transform.basis.z
		cam_fwd.y = clampf(cam_fwd.y, -0.35, 0.35)
		if cam_fwd.length_squared() > 0.01:
			fwd = cam_fwd.normalized()
			visual_root.rotation.y = atan2(-fwd.x, -fwd.z)
			_prev_yaw = visual_root.rotation.y

	var muzzle := visual_root.get_muzzle_world_pos()
	var end_pos := muzzle + fwd * 45.0
	var cl := _get_city_life()
	if cl != null:
		var hit_info := cl.hit_npc_ray(muzzle, fwd, 45.0, 48.0)
		if not hit_info.is_empty():
			end_pos = hit_info["pos"]
			var oc := str(hit_info["outcome"])
			emit_signal("attack_feedback", "TERTEMBAK! K.O." if oc == "ko" else "TEMBAKAN KENA! Lawan jatuh.")
	_spawn_tracer(muzzle, end_pos)
	_emit_weapon_state()

func _spawn_tracer(from_pos: Vector3, to_pos: Vector3) -> void:
	var sc := get_tree().current_scene
	if sc == null:
		return
	var seg := to_pos - from_pos
	var dist := seg.length()
	if dist < 0.15:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.025, 0.025, dist)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.42)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.25)
	mat.emission_energy_multiplier = 3.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	sc.add_child(mi)
	mi.global_position = from_pos + seg * 0.5
	mi.look_at(to_pos, Vector3.UP)
	get_tree().create_timer(0.065).timeout.connect(func() -> void:
		if is_instance_valid(mi):
			mi.queue_free()
	)

func _play_gunshot_sfx() -> void:
	if _shoot_sfx_player == null:
		_shoot_sfx_player = AudioStreamPlayer.new()
		_shoot_sfx_player.bus = "Master"
		_shoot_sfx_player.volume_db = -3.0
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_8_BITS
		wav.mix_rate = 16000
		var count := 2200
		var data := PackedByteArray()
		data.resize(count)
		var rng := RandomNumberGenerator.new()
		rng.seed = 9001
		for i in range(count):
			var t := float(i) / float(count)
			var env := exp(-t * 14.0)
			var boom := sin(float(i) * 0.065) * 0.55
			var noise := rng.randf_range(-1.0, 1.0) * 0.75
			var sample := clampf((boom + noise) * env, -1.0, 1.0)
			data[i] = int(sample * 127.0) & 255
		wav.data = data
		_shoot_sfx_player.stream = wav
		add_child(_shoot_sfx_player)
	_shoot_sfx_player.play()

func _emit_vitals() -> void:
	var in_w := (current_state == MoveState.SWIM or current_state == MoveState.DIVE or _in_water_volume)
	if GameManager.current_profile != null:
		GameManager.current_profile.health = health
		GameManager.current_profile.armor = armor
		GameManager.current_profile.hunger = hunger
		GameManager.current_profile.thirst = thirst
	emit_signal("vitals_changed", health, armor, _oxygen, in_w)
	emit_signal("needs_changed", hunger, thirst)

func apply_damage(amount: float, bypass_armor: bool = false) -> void:
	if is_fainted or amount <= 0.0:
		return
	var rem := amount
	if not bypass_armor and armor > 0.0:
		var absorbed := minf(armor, rem * 0.78)
		armor = maxf(0.0, armor - absorbed)
		rem -= absorbed
	health = maxf(0.0, health - rem)
	_emit_vitals()
	if health <= 0.0:
		_handle_fainted()

func heal_health(amount: float, allow_while_fainted: bool = false) -> void:
	if is_fainted and not allow_while_fainted:
		return
	health = clampf(health + amount, 0.0, 100.0)
	_emit_vitals()

func add_armor(amount: float, allow_while_fainted: bool = false) -> void:
	if is_fainted and not allow_while_fainted:
		return
	armor = clampf(armor + amount, 0.0, 100.0)
	_emit_vitals()

func add_hunger(amount: float, allow_while_fainted: bool = false) -> void:
	if is_fainted and not allow_while_fainted:
		return
	hunger = clampf(hunger + amount, 0.0, 100.0)
	_emit_vitals()

func add_thirst(amount: float, allow_while_fainted: bool = false) -> void:
	if is_fainted and not allow_while_fainted:
		return
	thirst = clampf(thirst + amount, 0.0, 100.0)
	_emit_vitals()

func refill_oxygen_full() -> void:
	_oxygen = 100.0
	_emit_vitals()
	emit_signal("water_state_changed", current_state == MoveState.SWIM or current_state == MoveState.DIVE, current_state == MoveState.DIVE, _oxygen)

func _clear_transient_states() -> void:
	_sitting_bench = null
	_active_ladder = null
	_seq_vehicle = null
	_seq_waypoints.clear()
	_seq_wp_index = 0
	_seq_phase = 0
	_move_input = Vector2.ZERO
	_last_raw_input_y = 0.0
	_sprint_active = false
	_crouch_active = false
	_attack_timer = 0.0
	_attack_anim_name = ""
	_combo_step = 0
	_combo_window = 0.0
	_clear_jump_timers()
	_water_areas.clear()
	_in_water_volume = false
	_swim_up_held = false
	_dive_down_held = false
	if _cam_underwater:
		_cam_underwater = false
		emit_signal("underwater_camera_changed", false)
	crouch_col.disabled = true
	standing_col.disabled = false
	visual_root.rotation.z = 0.0
	visual_root.set_motion_context(0.0, 0.0)
	if camera_rig != null:
		camera_rig.set_crouch(false)
		camera_rig.set_vertical_offset(0.0)

func teleport_to(dest: Vector3, yaw_rad: float) -> void:
	_clear_transient_states()
	velocity = Vector3.ZERO
	global_position = dest
	visual_root.rotation.y = yaw_rad
	_prev_yaw = yaw_rad
	current_state = MoveState.IDLE
	if camera_rig != null:
		camera_rig.snap_to_yaw(yaw_rad)
		camera_rig.global_position = dest + Vector3(0.0, 1.48, 0.0)
	emit_signal("state_changed", "IDLE")
	emit_signal("water_state_changed", false, false, _oxygen)
	_emit_vitals()
	_refresh_interact_prompt()

func _handle_fainted() -> void:
	if is_fainted:
		return
	if _current_vehicle != null and is_instance_valid(_current_vehicle):
		_current_vehicle.exit_vehicle()
		exit_from_vehicle()
	_clear_transient_states()
	is_fainted = true
	health = 0.0
	velocity = Vector3.ZERO
	_attack_timer = 0.0
	_attack_anim_name = ""
	if hunger <= 0.0 and thirst <= 0.0:
		_faint_reason = "Kelaparan & Dehidrasi Berat"
	elif hunger <= 0.0:
		_faint_reason = "Sakit akibat Kelaparan"
	elif thirst <= 0.0:
		_faint_reason = "Sakit akibat Dehidrasi"
	else:
		_faint_reason = "Kehabisan Darah (HP 0)"
	if _is_sick:
		_is_sick = false
		_sickness_reason = ""
		emit_signal("sickness_changed", false, "")
	_faint_deadline_unix = Time.get_unix_time_from_system() + FAINTED_WAIT_REALTIME_SEC
	_faint_signal_sent = false
	_faint_signal_cooldown = 0.0
	_faint_emit_timer = 0.0
	current_state = MoveState.FAINTED
	if visual_root != null:
		visual_root.clear_jump_context()
		visual_root.play_animation("fainted")
	emit_signal("state_changed", "FAINTED")
	emit_signal("interact_prompt_changed", false, "")
	emit_signal("player_fainted")
	emit_signal("fainted_started", _faint_reason, FAINTED_WAIT_REALTIME_SEC, NetworkManager.has_online_medical_on_duty())
	_emit_vitals()

func get_faint_signal_cooldown() -> float:
	return _faint_signal_cooldown

func send_nurse_distress_signal() -> int:
	if not is_fainted:
		return 0
	var nurse_count := NetworkManager.count_online_medical_on_duty()
	NetworkManager.send_medical_distress(global_position, _faint_reason)
	_faint_signal_sent = true
	_faint_signal_cooldown = 15.0
	return nurse_count

func revive_by_nurse(healer_name: String) -> void:
	if not is_fainted:
		return
	is_fainted = false
	_faint_signal_sent = false
	_faint_signal_cooldown = 0.0
	_faint_deadline_unix = 0.0
	_faint_reason = ""
	health = 65.0
	hunger = maxf(hunger, 25.0)
	thirst = maxf(thirst, 25.0)
	_oxygen = 100.0
	_is_sick = false
	_sickness_reason = ""
	current_state = MoveState.IDLE
	velocity = Vector3.ZERO
	if camera_rig != null:
		camera_rig.set_vertical_offset(0.0)
	if visual_root != null:
		visual_root.clear_jump_context()
		visual_root.play_animation("idle")
		visual_root.trigger_spawn_fade(0.75)
	emit_signal("sickness_changed", false, "")
	emit_signal("state_changed", "IDLE")
	emit_signal("revived", false, healer_name)
	_emit_vitals()
	_refresh_interact_prompt()

func respawn_at_hospital() -> void:
	is_fainted = false
	_faint_signal_sent = false
	_faint_signal_cooldown = 0.0
	_faint_deadline_unix = 0.0
	_faint_reason = ""
	_is_sick = false
	_sickness_reason = ""
	health = 100.0
	hunger = 100.0
	thirst = 100.0
	_oxygen = 100.0
	teleport_to(HOSPITAL_RESPAWN_POS, visual_root.rotation.y)
	if visual_root != null:
		visual_root.play_animation("idle")
		visual_root.trigger_spawn_fade(1.45)
	emit_signal("sickness_changed", false, "")
	emit_signal("revived", true, "")

func set_move_input(vec: Vector2) -> void:
	if is_fainted:
		_move_input = Vector2.ZERO
		return
	_move_input = vec

func add_camera_look(delta_xy: Vector2) -> void:
	if is_fainted:
		return
	if camera_rig != null:
		camera_rig.add_look_input(delta_xy)

func set_water_vertical_inputs(swim_up: bool, dive_down: bool) -> void:
	if is_fainted:
		_swim_up_held = false
		_dive_down_held = false
		return
	_swim_up_held = swim_up
	_dive_down_held = dive_down

func request_jump() -> void:
	if is_fainted:
		return
	if current_state == MoveState.ENTERING_VEHICLE or current_state == MoveState.EXITING_VEHICLE:
		return
	if current_state == MoveState.SIT:
		_stand_up_from_bench()
		return
	if current_state == MoveState.CLIMB:
		_exit_climb(true)
		return
	if current_state == MoveState.SWIM or current_state == MoveState.DIVE:
		_swim_up_held = true
		return
	_jump_requested = true
	_jump_buffer_timer = 0.14

func toggle_sprint(enabled: bool) -> void:
	if is_fainted:
		_sprint_active = false
		return
	if current_state == MoveState.ENTERING_VEHICLE or current_state == MoveState.EXITING_VEHICLE:
		return
	_sprint_active = enabled
	if _sprint_active and _crouch_active:
		_try_uncrouch()

func toggle_crouch() -> void:
	if is_fainted:
		return
	if current_state in [MoveState.SIT, MoveState.CLIMB, MoveState.SWIM, MoveState.DIVE, MoveState.ENTERING_VEHICLE, MoveState.EXITING_VEHICLE, MoveState.FAINTED]:
		return
	if _crouch_active:
		_try_uncrouch()
	else:
		_crouch_active = true
		_sprint_active = false
		_jump_land_timer = 0.0
		_jump_recover_timer = 0.0
		standing_col.disabled = true
		crouch_col.disabled = false
		if camera_rig != null:
			camera_rig.set_crouch(true)

func trigger_interact() -> void:
	if is_fainted:
		return
	if current_state == MoveState.ENTERING_VEHICLE or current_state == MoveState.EXITING_VEHICLE:
		return
	if current_state == MoveState.SIT:
		_stand_up_from_bench()
		return

	if current_state == MoveState.CLIMB:
		_exit_climb(false)
		return

	if _active_interactable == null:
		return

	match _active_interactable.interact_type:
		InteractableObject.InteractType.SIT_BENCH:
			_sit_on_bench(_active_interactable)
		InteractableObject.InteractType.INFO:
			var rp_act := str(_active_interactable.get_meta("rp_action", ""))
			emit_signal("info_interact_triggered", _active_interactable.info_title, _active_interactable.info_message + ("|" + rp_act if not rp_act.is_empty() else ""))
		InteractableObject.InteractType.CLIMB_LADDER:
			_enter_climb(_active_interactable)
		InteractableObject.InteractType.ENTER_VEHICLE:
			var veh := _active_interactable.target_vehicle as NusantaraVehicle
			if veh != null and veh.get_driver() == null:
				if veh.is_terminal_bus:
					var chk: Dictionary = RoleplayManager.can_take_job("bus")
					if not bool(chk.get("ok", false)):
						emit_signal("info_interact_triggered", "BUS DINAS TERKUNCI", str(chk.get("error", "Wajib memiliki KTP dan tidak sedang cooldown side job bus.")))
						return
					_begin_enter_vehicle(veh)
					return
				if veh.is_depot_sweeper:
					var chk_sw: Dictionary = RoleplayManager.can_take_job("sweeper")
					if not bool(chk_sw.get("ok", false)):
						emit_signal("info_interact_triggered", "SWEEPER DINAS TERKUNCI", str(chk_sw.get("error", "Wajib memiliki KTP dan tidak sedang cooldown side job sweeper.")))
						return
					_begin_enter_vehicle(veh)
					return
				var acc_id: String = GameManager.current_profile.account_id if GameManager.current_profile != null else ""
				var is_adm: bool = GameManager.is_admin_session()
				if veh.can_enter(acc_id, is_adm):
					_begin_enter_vehicle(veh)
				elif veh.is_owned_by(acc_id):
					emit_signal("info_interact_triggered", "KENDARAAN TERKUNCI", "Mobil pribadi Anda sedang terkunci! Buka kunci lewat Smartphone → Kunci Mobil atau Panel Roleplay → Tab Garasi.")
				elif bool(veh.get_meta("is_dealer_display", false)):
					emit_signal("info_interact_triggered", "DEALER KENDARAAN NUSANTARA", "Buka katalog Dealer untuk membeli kendaraan ini.|OPEN_RP_PROPERTY")
				else:
					emit_signal("info_interact_triggered", "KENDARAAN TERKUNCI", "Kendaraan ini terkunci dan bukan milik Anda. Beli kendaraan pribadi di Dealer Nusantara untuk mengendarai.")

func _begin_enter_vehicle(veh: NusantaraVehicle) -> void:
	_seq_vehicle = veh
	_seq_timer = 0.0
	_seq_phase = 0
	_seq_wp_index = 0
	_seq_waypoints = veh.get_walk_around_waypoints(global_position)
	_seq_start_pos = global_position
	_seq_start_yaw = visual_root.rotation.y
	_seq_door_opened = false
	_seq_door_closed = false
	_seq_is_moto = veh.is_motorcycle()
	_move_input = Vector2.ZERO
	_sprint_active = false
	_crouch_active = false
	if camera_rig != null:
		camera_rig.set_crouch(false)
	_clear_jump_timers()
	velocity = Vector3.ZERO
	standing_col.disabled = true
	crouch_col.disabled = true
	visual_root.rotation.z = 0.0
	current_state = MoveState.ENTERING_VEHICLE
	emit_signal("interact_prompt_changed", false, "")
	emit_signal("state_changed", "ENTERING_VEHICLE")

func begin_exit_vehicle(veh: NusantaraVehicle) -> void:
	if veh == null or current_state == MoveState.EXITING_VEHICLE:
		return
	var cam_yaw_snap := veh.global_rotation.y + PI
	var anchors := veh.get_entry_anchors()
	veh.prepare_animated_exit()
	_current_vehicle = null
	_seq_vehicle = veh
	_seq_timer = 0.0
	_seq_door_opened = true
	_seq_door_closed = false
	_seq_is_moto = bool(anchors["is_moto"])
	_seq_start_pos = anchors["seat_pos"]
	_seq_start_yaw = float(anchors["seat_yaw"])

	visible = true
	standing_col.disabled = true
	crouch_col.disabled = true
	velocity = Vector3.ZERO
	global_position = _seq_start_pos
	visual_root.rotation.y = _seq_start_yaw
	visual_root.rotation.z = 0.0
	_prev_yaw = _seq_start_yaw
	visual_root.set_motion_context(0.0, 0.0)
	current_state = MoveState.EXITING_VEHICLE
	set_physics_process(true)

	if camera_rig != null:
		camera_rig.snap_to_yaw(cam_yaw_snap)
		camera_rig.global_position = global_position + Vector3(0, 1.48, 0)
		camera_rig.camera.current = true
	visual_root.play_animation("dismount_moto" if _seq_is_moto else "exit_car_step", 1.0, true)
	emit_signal("state_changed", "EXITING_VEHICLE")
	emit_signal("vehicle_exited")

func _enter_driving_mode(veh: NusantaraVehicle) -> void:
	_seq_vehicle = null
	_current_vehicle = veh
	_move_input = Vector2.ZERO
	_sprint_active = false
	_crouch_active = false
	_clear_jump_timers()
	standing_col.disabled = true
	crouch_col.disabled = true
	visible = false
	set_physics_process(false)
	if camera_rig != null:
		camera_rig.set_crouch(false)
		camera_rig.set_vertical_offset(0.0)
		camera_rig.camera.current = false
	emit_signal("interact_prompt_changed", false, "")
	emit_signal("vehicle_entered", veh)

func _clear_vehicle_seq() -> void:
	_seq_vehicle = null
	_seq_timer = 0.0
	_seq_door_opened = false
	_seq_door_closed = false
	_seq_waypoints.clear()

func abort_exit_and_teleport(dest: Vector3, yaw_rad: float) -> void:
	_current_vehicle = null
	_clear_vehicle_seq()
	_crouch_active = false
	visible = true
	crouch_col.disabled = true
	standing_col.disabled = false
	set_physics_process(true)
	if camera_rig != null:
		camera_rig.set_crouch(false)
		camera_rig.set_vertical_offset(0.0)
		camera_rig.camera.current = true
	teleport_to(dest, yaw_rad)

func exit_from_vehicle() -> void:
	_current_vehicle = null
	_clear_vehicle_seq()
	_crouch_active = false
	visible = true
	crouch_col.disabled = true
	standing_col.disabled = false
	_prev_yaw = visual_root.rotation.y
	set_physics_process(true)
	current_state = MoveState.IDLE
	if camera_rig != null:
		camera_rig.set_crouch(false)
		camera_rig.global_position = global_position + Vector3(0, 1.48, 0)
		camera_rig.camera.current = true
	emit_signal("state_changed", "IDLE")
	emit_signal("vehicle_exited")
	_emit_vitals()
	_refresh_interact_prompt()

func _physics_process(delta: float) -> void:
	if is_fainted:
		velocity.x = 0.0
		velocity.z = 0.0
		crouch_col.disabled = true
		standing_col.disabled = false
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		if visual_root != null:
			visual_root.rotation.z = lerpf(visual_root.rotation.z, 0.0, 1.0 - exp(-12.0 * delta))
			visual_root.set_motion_context(0.0, 0.0)
			visual_root.clear_jump_context()
			visual_root.play_animation("fainted")
		if camera_rig != null:
			camera_rig.set_sprint(false)
			camera_rig.set_vertical_offset(-0.82)
			camera_rig.update_follow(global_position, delta)
		if _faint_signal_cooldown > 0.0:
			_faint_signal_cooldown = maxf(0.0, _faint_signal_cooldown - delta)
		var remaining_sec := maxf(0.0, _faint_deadline_unix - Time.get_unix_time_from_system())
		_faint_emit_timer += delta
		if _faint_emit_timer >= 0.25 or remaining_sec <= 0.0:
			_faint_emit_timer = 0.0
			emit_signal("fainted_updated", remaining_sec, NetworkManager.has_online_medical_on_duty(), _faint_signal_sent)
		if remaining_sec <= 0.0 and not NetworkManager.is_blocking_reconnect():
			respawn_at_hospital()
		return

	if current_state == MoveState.ENTERING_VEHICLE:
		_process_enter_vehicle_sequence(delta)
		return

	if current_state == MoveState.EXITING_VEHICLE:
		_process_exit_vehicle_sequence(delta)
		return

	# Penurunan alami lapar & haus saat bermain (berhenti saat sedang reconnect atau pingsan)
	if health > 0.0 and not NetworkManager.is_blocking_reconnect():
		var h_rate := 0.08
		var t_rate := 0.12
		if current_state == MoveState.SPRINT:
			h_rate = 0.26
			t_rate = 0.36
		elif current_state == MoveState.WALKING or current_state == MoveState.RUNNING or current_state == MoveState.SWIM or current_state == MoveState.DIVE:
			h_rate = 0.15
			t_rate = 0.22
		hunger = maxf(0.0, hunger - h_rate * delta)
		thirst = maxf(0.0, thirst - t_rate * delta)
		_needs_emit_timer += delta
		if _needs_emit_timer >= 0.4:
			_needs_emit_timer = 0.0
			if GameManager.current_profile != null:
				GameManager.current_profile.hunger = hunger
				GameManager.current_profile.thirst = thirst
			emit_signal("needs_changed", hunger, thirst)
		if hunger <= 0.0 or thirst <= 0.0:
			var sick_reason := "SAKIT: Kelaparan & Dehidrasi"
			if hunger <= 0.0 and thirst > 0.0:
				sick_reason = "SAKIT: Kelaparan"
			elif thirst <= 0.0 and hunger > 0.0:
				sick_reason = "SAKIT: Dehidrasi"
			if not _is_sick or _sickness_reason != sick_reason:
				_is_sick = true
				_sickness_reason = sick_reason
				emit_signal("sickness_changed", true, sick_reason)
			_starve_dmg_timer += delta
			if _starve_dmg_timer >= 3.5:
				_starve_dmg_timer = 0.0
				emit_signal("attack_feedback", "%s! Darah berkurang perlahan." % sick_reason)
				apply_damage(2.5, true)
		else:
			_starve_dmg_timer = 0.0
			if _is_sick:
				_is_sick = false
				_sickness_reason = ""
				emit_signal("sickness_changed", false, "")

	if _attack_timer > 0.0:
		_attack_timer = maxf(0.0, _attack_timer - delta)
	if _climb_reenter_cooldown > 0.0:
		_climb_reenter_cooldown = maxf(0.0, _climb_reenter_cooldown - delta)
	if _combo_window > 0.0:
		_combo_window = maxf(0.0, _combo_window - delta)
		if _combo_window <= 0.0:
			_combo_step = 0

	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var raw_input := _move_input if _move_input.length() > 0.05 else kb
	_last_raw_input_y = raw_input.y

	if current_state == MoveState.SIT:
		velocity = Vector3.ZERO
		if raw_input.length() > 0.35:
			_stand_up_from_bench()
		_update_camera_and_anim(delta, 0.0)
		return

	if current_state == MoveState.CLIMB:
		_process_climb(raw_input, delta)
		_update_camera_and_anim(delta, raw_input.length())
		return

	var water_depth := _water_level - global_position.y
	if _in_water_volume and water_depth >= 1.02:
		_was_in_air = false
		_process_water_movement(raw_input, water_depth, delta)
		_update_camera_and_anim(delta, clampf(raw_input.length(), 0.0, 1.0))
		_check_underwater_camera()
		return
	elif current_state == MoveState.SWIM or current_state == MoveState.DIVE:
		_exit_water_to_land()

	# Gerak daratan + Siklus Lompatan Realistis (Preparation -> Takeoff -> Airborne -> Falling -> Landing -> Recovering)
	var cam_basis := camera_rig.get_flat_basis() if camera_rig != null else Basis.IDENTITY
	var move_dir := (cam_basis * Vector3(raw_input.x, 0.0, raw_input.y))
	move_dir.y = 0.0
	var input_mag := clampf(raw_input.length(), 0.0, 1.0)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var target_speed := 0.0
	if input_mag > 0.05:
		if _crouch_active:
			target_speed = CROUCH_SPEED
		elif _sprint_active and input_mag >= 0.45:
			target_speed = SPRINT_SPEED
		elif input_mag < 0.55:
			target_speed = WALK_SPEED
		else:
			target_speed = RUN_SPEED

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if _jump_takeoff_timer > 0.0:
		_jump_takeoff_timer = maxf(0.0, _jump_takeoff_timer - delta)
	if _jump_land_timer > 0.0:
		_jump_land_timer = maxf(0.0, _jump_land_timer - delta)
		if _jump_land_timer <= 0.0 and current_state == MoveState.JUMP_LANDING:
			_jump_recover_timer = 0.18 if input_mag <= 0.15 else 0.10
	if _jump_recover_timer > 0.0:
		_jump_recover_timer = maxf(0.0, _jump_recover_timer - delta)

	var horiz_speed_pre := Vector2(velocity.x, velocity.z).length()

	if is_on_floor():
		_coyote_timer = 0.10
		if _was_in_air:
			_was_in_air = false
			var impact_spd := -_last_air_y_vel
			if impact_spd > 13.5:
				apply_damage((impact_spd - 12.0) * 4.2, false)
			_ground_surface = _detect_ground_surface()
			var surf_cushion := 1.15 if (_ground_surface == "sand" or _ground_surface == "grass") else 1.0
			_landing_impact_norm = clampf((impact_spd - 2.0) / 10.5, 0.22, 1.0)
			var base_land_t := lerpf(0.11, 0.22, _landing_impact_norm) * surf_cushion
			if input_mag > 0.55:
				base_land_t *= 0.78
			_jump_land_timer = base_land_t
			_jump_recover_timer = 0.0
			_jump_prep_timer = 0.0
			_last_air_y_vel = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta
		_was_in_air = true
		_last_air_y_vel = minf(_last_air_y_vel, velocity.y)
		_ground_dist = _measure_ground_distance()

	# Mulai fase Persiapan Lompat jika input lompat aktif di lantai / coyote window
	var can_start_jump := (_coyote_timer > 0.0 or is_on_floor()) and current_state != MoveState.JUMP_PREPARATION and current_state != MoveState.JUMP_TAKEOFF
	if (_jump_requested or _jump_buffer_timer > 0.0) and can_start_jump:
		if _crouch_active:
			_try_uncrouch()
		if not _crouch_active:
			_jump_requested = false
			_jump_buffer_timer = 0.0
			_jump_land_timer = 0.0
			_jump_recover_timer = 0.0
			_jump_is_running = (horiz_speed_pre >= 3.2 or (input_mag >= 0.55 and not _crouch_active))
			_jump_is_vault = _detect_low_obstacle(move_dir if move_dir.length_squared() > 0.01 else (-visual_root.global_transform.basis.z))
			var local_right := visual_root.global_transform.basis.x
			_jump_side_bias = clampf(move_dir.dot(local_right), -1.0, 1.0) if move_dir.length_squared() > 0.01 else 0.0
			_jump_prep_timer = 0.065 if _jump_is_running else 0.105
	_jump_requested = false

	# Eksekusi Take-Off setelah durasi antisipasi singkat selesai
	if _jump_prep_timer > 0.0:
		_jump_prep_timer = maxf(0.0, _jump_prep_timer - delta)
		if _jump_prep_timer <= 0.0:
			var launch_vy := JUMP_VELOCITY + (0.55 if _jump_is_vault else 0.0)
			velocity.y = launch_vy
			_jump_takeoff_timer = 0.16
			_was_in_air = true
			_coyote_timer = 0.0
			_last_air_y_vel = 0.0
			if _jump_is_running and move_dir.length_squared() > 0.01:
				# Pertahankan momentum lari saat meloncat ke depan
				var boost_spd := maxf(horiz_speed_pre, target_speed) * 1.06
				velocity.x = move_dir.x * boost_spd
				velocity.z = move_dir.z * boost_spd

	# Saat sedang mempersiapkan lompatan berdiri atau baru mendarat berat, sedikit redam kecepatan awal agar perpindahan berat terasa nyata
	var ground_move_mult := 1.0
	if _jump_prep_timer > 0.0 and not _jump_is_running:
		ground_move_mult = 0.72
	elif _jump_land_timer > 0.0 and _landing_impact_norm > 0.65:
		ground_move_mult = lerpf(0.65, 0.92, clampf(input_mag, 0.0, 1.0))

	var accel := 12.0 if is_on_floor() else 4.8
	velocity.x = lerpf(velocity.x, move_dir.x * target_speed * ground_move_mult, clampf(delta * accel, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, move_dir.z * target_speed * ground_move_mult, clampf(delta * accel, 0.0, 1.0))

	if move_dir.length_squared() > 0.01:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		var turn_rate := 11.0 if is_on_floor() else 4.2
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, 1.0 - exp(-turn_rate * delta))
		# Miring tubuh halus & putaran pinggang/bahu saat berbelok cepat (frame-rate independent)
		var yaw_diff := wrapf(visual_root.rotation.y - _prev_yaw, -PI, PI)
		_prev_yaw = visual_root.rotation.y
		var yaw_vel := yaw_diff / maxf(delta, 0.001)
		var turn_bias := clampf(yaw_vel / 5.0, -1.0, 1.0)
		var spd_norm := clampf(Vector2(velocity.x, velocity.z).length() / RUN_SPEED, 0.0, 1.5)
		visual_root.set_motion_context(spd_norm, turn_bias if is_on_floor() else 0.0)
		var bank := clampf(yaw_vel * 0.026, -0.16, 0.16) if input_mag > 0.55 and is_on_floor() else 0.0
		visual_root.rotation.z = lerpf(visual_root.rotation.z, bank, 1.0 - exp(-10.0 * delta))
	else:
		_prev_yaw = visual_root.rotation.y
		visual_root.set_motion_context(0.0, 0.0)
		visual_root.rotation.z = lerpf(visual_root.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))

	move_and_slide()
	if global_position.y < -15.0:
		teleport_to(HOSPITAL_RESPAWN_POS, visual_root.rotation.y)
		return
	if absf(global_position.x) > 4880.0 or absf(global_position.z) > 4880.0:
		global_position.x = clampf(global_position.x, -4880.0, 4880.0)
		global_position.z = clampf(global_position.z, -4880.0, 4880.0)

	if _nearby_ladders.size() > 0 and input_mag > 0.25 and _climb_reenter_cooldown <= 0.0:
		var cand_ladder: InteractableObject = _nearby_ladders[0]
		if cand_ladder != null and is_instance_valid(cand_ladder):
			var face_vec := cand_ladder.global_transform.basis * cand_ladder.climb_facing_dir
			face_vec.y = 0.0
			if face_vec.length_squared() < 0.001 or move_dir.dot(face_vec.normalized()) > 0.22:
				_enter_climb(cand_ladder)

	_resolve_state(input_mag)
	_update_camera_and_anim(delta, input_mag)
	_check_underwater_camera()

func _process_water_movement(raw_input: Vector2, water_depth: float, delta: float) -> void:
	_crouch_active = false
	_clear_jump_timers()
	crouch_col.disabled = true
	standing_col.disabled = false
	visual_root.set_motion_context(0.0, 0.0)
	visual_root.rotation.z = lerpf(visual_root.rotation.z, 0.0, 1.0 - exp(-8.0 * delta))

	var cam_basis := camera_rig.get_flat_basis() if camera_rig != null else Basis.IDENTITY
	var move_dir := (cam_basis * Vector3(raw_input.x, 0.0, raw_input.y))
	move_dir.y = 0.0
	var input_mag := clampf(raw_input.length(), 0.0, 1.0)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var is_diving := _dive_down_held or (water_depth > 1.50 and not _swim_up_held and current_state == MoveState.DIVE)
	if _dive_down_held:
		velocity.y = lerpf(velocity.y, -DIVE_SPEED, delta * 6.0)
		is_diving = true
	elif _swim_up_held:
		velocity.y = lerpf(velocity.y, DIVE_SPEED * 1.15, delta * 7.0)
		if water_depth <= 1.25:
			is_diving = false
	else:
		var surface_target_y := _water_level - 1.10
		if not is_diving:
			var diff := surface_target_y - global_position.y
			velocity.y = lerpf(velocity.y, clampf(diff * 4.5, -2.5, 3.0), delta * 6.0)
		else:
			velocity.y = lerpf(velocity.y, 0.0, delta * 5.0)

	var spd := DIVE_SPEED if is_diving else SWIM_SPEED
	velocity.x = lerpf(velocity.x, move_dir.x * spd * input_mag, delta * 5.0)
	velocity.z = lerpf(velocity.z, move_dir.z * spd * input_mag, delta * 5.0)

	if move_dir.length_squared() > 0.01:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, 1.0 - exp(-8.0 * delta))
	_prev_yaw = visual_root.rotation.y

	move_and_slide()

	if is_diving:
		_oxygen = maxf(0.0, _oxygen - 7.5 * delta)
		if _oxygen <= 0.0:
			# Kehabisan oksigen mengurangi Darah Utama secara langsung!
			apply_damage(8.5 * delta, true)
	else:
		_oxygen = minf(100.0, _oxygen + 24.0 * delta)

	var next_state := MoveState.DIVE if is_diving else MoveState.SWIM
	if next_state != current_state:
		current_state = next_state
		emit_signal("state_changed", MoveState.keys()[current_state])
	_water_ui_timer += delta
	if _water_ui_timer >= 0.12:
		_water_ui_timer = 0.0
		emit_signal("water_state_changed", true, is_diving, _oxygen)
		_emit_vitals()

func _exit_water_to_land() -> void:
	_swim_up_held = false
	_dive_down_held = false
	_oxygen = 100.0
	_prev_yaw = visual_root.rotation.y
	if visual_root != null:
		visual_root.set_motion_context(0.0, 0.0)
	current_state = MoveState.IDLE
	emit_signal("water_state_changed", false, false, 100.0)
	emit_signal("state_changed", "IDLE")
	_emit_vitals()

func _check_underwater_camera() -> void:
	if camera_rig == null or camera_rig.camera == null:
		return
	var is_uw := _in_water_volume and camera_rig.camera.global_position.y < (_water_level - 0.05)
	if is_uw != _cam_underwater:
		_cam_underwater = is_uw
		emit_signal("underwater_camera_changed", _cam_underwater)

func _detect_low_obstacle(fwd_dir: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null or fwd_dir.length_squared() < 0.01:
		return false
	var dir_n := Vector3(fwd_dir.x, 0.0, fwd_dir.z).normalized()
	var low_from := global_position + Vector3(0.0, 0.36, 0.0)
	var low_q := PhysicsRayQueryParameters3D.create(low_from, low_from + dir_n * 1.15, 1)
	low_q.exclude = [get_rid()]
	if space.intersect_ray(low_q).is_empty():
		return false
	var high_from := global_position + Vector3(0.0, 1.22, 0.0)
	var high_q := PhysicsRayQueryParameters3D.create(high_from, high_from + dir_n * 1.25, 1)
	high_q.exclude = [get_rid()]
	return space.intersect_ray(high_q).is_empty()

func _measure_ground_distance() -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return 2.0
	var origin := global_position + Vector3(0.0, 0.12, 0.0)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -4.5, 0.0), 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return 4.5
	var hit_pos: Vector3 = hit["position"]
	return maxf(0.0, global_position.y - hit_pos.y)

func _detect_ground_surface() -> String:
	var space := get_world_3d().direct_space_state
	if space == null:
		return "concrete"
	var origin := global_position + Vector3(0.0, 0.15, 0.0)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3(0.0, -0.65, 0.0), 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return "concrete"
	var col_obj: Variant = hit.get("collider")
	if col_obj is Node:
		var n_name := String((col_obj as Node).name).to_lower()
		if n_name.contains("sand") or n_name.contains("beach"):
			return "sand"
		if n_name.contains("pier") or n_name.contains("wood") or n_name.contains("bench"):
			return "wood"
		if n_name.contains("grass") or n_name.contains("land") or n_name.contains("hill"):
			return "grass"
	return "concrete"

func _clear_jump_timers() -> void:
	_jump_requested = false
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_jump_prep_timer = 0.0
	_jump_takeoff_timer = 0.0
	_jump_land_timer = 0.0
	_jump_recover_timer = 0.0
	_jump_is_vault = false
	_jump_is_running = false

func _resolve_state(input_mag: float) -> void:
	var next_state := MoveState.IDLE
	if _jump_prep_timer > 0.0 and (is_on_floor() or _coyote_timer > 0.0):
		next_state = MoveState.JUMP_PREPARATION
	elif not is_on_floor():
		if _jump_takeoff_timer > 0.0 and velocity.y > 1.2:
			next_state = MoveState.JUMP_TAKEOFF
		elif velocity.y < -2.4 and _ground_dist > 0.45:
			next_state = MoveState.FALLING
		else:
			next_state = MoveState.JUMP_AIRBORNE
	elif _jump_land_timer > 0.0:
		next_state = MoveState.JUMP_LANDING
	elif _jump_recover_timer > 0.0 and input_mag <= 0.25:
		next_state = MoveState.RECOVERING
	elif _crouch_active:
		next_state = MoveState.CROUCH
	elif input_mag <= 0.05:
		next_state = MoveState.IDLE
	elif _sprint_active and input_mag >= 0.45:
		next_state = MoveState.SPRINT
	elif input_mag < 0.55:
		next_state = MoveState.WALKING
	else:
		next_state = MoveState.RUNNING

	if next_state != current_state:
		current_state = next_state
		emit_signal("state_changed", MoveState.keys()[current_state])

func _update_camera_and_anim(delta: float, input_mag: float) -> void:
	var cam_y_off := 0.0
	if current_state == MoveState.JUMP_PREPARATION:
		cam_y_off = -0.10
	elif current_state == MoveState.JUMP_LANDING:
		cam_y_off = -0.14 * _landing_impact_norm
	elif current_state == MoveState.RECOVERING:
		cam_y_off = -0.04

	if camera_rig != null:
		camera_rig.set_sprint(current_state == MoveState.SPRINT)
		camera_rig.set_vertical_offset(cam_y_off)
		camera_rig.update_follow(global_position, delta)
		visual_root.set_look_pitch(camera_rig.get_pitch())

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var horiz_norm := horiz_speed / RUN_SPEED

	if _attack_timer > 0.0 and not _attack_anim_name.is_empty():
		visual_root.clear_jump_context()
		if input_mag <= 0.05:
			visual_root.set_motion_context(0.0, 0.0)
		visual_root.play_animation(_attack_anim_name, 1.08)
		return

	match current_state:
		MoveState.SIT:
			visual_root.clear_jump_context()
			visual_root.play_animation("sit")
		MoveState.CLIMB:
			visual_root.clear_jump_context()
			var climb_spd := 1.0 if absf(_last_raw_input_y) > 0.1 else 0.0
			visual_root.play_animation("climb", climb_spd)
		MoveState.SWIM, MoveState.DIVE:
			visual_root.clear_jump_context()
			if input_mag > 0.1 or _dive_down_held or _swim_up_held:
				visual_root.play_animation("swim", 1.1 if current_state == MoveState.DIVE else 1.0)
			else:
				visual_root.play_animation("tread_water")
		MoveState.JUMP_PREPARATION:
			visual_root.set_jump_context("jump_prep", velocity.y, horiz_norm, _jump_side_bias, 0.0, 0.0, _jump_is_vault)
			visual_root.play_animation("jump_prep", 1.25 if _jump_is_running else 1.0)
		MoveState.JUMP_TAKEOFF:
			visual_root.set_jump_context("jump_takeoff", velocity.y, horiz_norm, _jump_side_bias, 0.0, _ground_dist, _jump_is_vault)
			visual_root.play_animation("jump_takeoff", 1.12 if _jump_is_running else 1.0)
		MoveState.JUMP_AIRBORNE:
			var air_anim := "jump_vault" if _jump_is_vault else ("jump_run_air" if (_jump_is_running or horiz_speed > 3.2) else "jump_airborne")
			visual_root.set_jump_context(air_anim, velocity.y, horiz_norm, _jump_side_bias, 0.0, _ground_dist, _jump_is_vault)
			visual_root.play_animation(air_anim, 1.0)
		MoveState.FALLING:
			visual_root.set_jump_context("falling", velocity.y, horiz_norm, _jump_side_bias, 0.0, _ground_dist, false)
			visual_root.play_animation("falling", 1.0)
		MoveState.JUMP_LANDING:
			visual_root.set_jump_context("jump_land", 0.0, horiz_norm, _jump_side_bias, _landing_impact_norm, 0.0, false)
			visual_root.play_animation("jump_land", 1.15 if input_mag > 0.45 else 1.0)
		MoveState.RECOVERING:
			visual_root.set_jump_context("jump_recover", 0.0, horiz_norm, 0.0, _landing_impact_norm, 0.0, false)
			visual_root.play_animation("jump_recover", 1.0)
		MoveState.CROUCH:
			visual_root.clear_jump_context()
			if input_mag > 0.08:
				visual_root.play_animation("crouch_walk", clampf(horiz_speed / CROUCH_SPEED, 0.65, 1.2))
			else:
				visual_root.play_animation("crouch_idle")
		MoveState.SPRINT:
			visual_root.clear_jump_context()
			visual_root.play_animation("sprint", clampf(horiz_speed / SPRINT_SPEED, 0.80, 1.18))
		MoveState.RUNNING:
			visual_root.clear_jump_context()
			visual_root.play_animation("run", clampf(horiz_speed / RUN_SPEED, 0.72, 1.15))
		MoveState.WALKING:
			visual_root.clear_jump_context()
			visual_root.play_animation("walk", clampf(horiz_speed / WALK_SPEED, 0.65, 1.15))
		_:
			visual_root.clear_jump_context()
			if _equipped_weapon == "pistol_9mm":
				visual_root.play_animation("pistol_idle")
			else:
				visual_root.play_animation("idle")

func _try_uncrouch() -> void:
	stand_check_ray.force_raycast_update()
	if not stand_check_ray.is_colliding():
		_crouch_active = false
		crouch_col.disabled = true
		standing_col.disabled = false
		if camera_rig != null:
			camera_rig.set_crouch(false)

func _sit_on_bench(bench: InteractableObject) -> void:
	_sitting_bench = bench
	_crouch_active = false
	_sprint_active = false
	_clear_jump_timers()
	standing_col.disabled = true
	crouch_col.disabled = true
	var seat_t := bench.get_seat_global_transform()
	global_position = seat_t.origin
	visual_root.global_rotation.y = seat_t.basis.get_euler().y
	visual_root.rotation.z = 0.0
	_prev_yaw = visual_root.rotation.y
	visual_root.set_motion_context(0.0, 0.0)
	current_state = MoveState.SIT
	emit_signal("state_changed", "SIT")
	emit_signal("interact_prompt_changed", true, "Berdiri")

func _stand_up_from_bench() -> void:
	if _sitting_bench != null:
		global_position = _sitting_bench.get_seat_exit_position()
	_sitting_bench = null
	velocity = Vector3.ZERO
	_prev_yaw = visual_root.rotation.y
	crouch_col.disabled = true
	standing_col.disabled = false
	current_state = MoveState.IDLE
	emit_signal("state_changed", "IDLE")
	_refresh_interact_prompt()

func _enter_climb(ladder: InteractableObject) -> void:
	_active_ladder = ladder
	_crouch_active = false
	_sprint_active = false
	_clear_jump_timers()
	crouch_col.disabled = true
	standing_col.disabled = false
	current_state = MoveState.CLIMB
	velocity = Vector3.ZERO
	var face := ladder.global_transform.basis * ladder.climb_facing_dir
	visual_root.rotation.y = atan2(-face.x, -face.z)
	visual_root.rotation.z = 0.0
	_prev_yaw = visual_root.rotation.y
	visual_root.set_motion_context(0.0, 0.0)
	emit_signal("state_changed", "CLIMB")
	emit_signal("interact_prompt_changed", false, "")

func _process_climb(raw_input: Vector2, _delta: float) -> void:
	var vertical := -raw_input.y * CLIMB_SPEED
	velocity = Vector3(0.0, vertical, 0.0)
	move_and_slide()

	if is_on_floor() and raw_input.y > 0.3:
		_exit_climb(false)
	elif _nearby_ladders.is_empty():
		if _active_ladder != null:
			var forward := _active_ladder.global_transform.basis * _active_ladder.climb_facing_dir
			global_position += forward.normalized() * 0.65 + Vector3(0, 0.2, 0)
		_exit_climb(false)

func _exit_climb(jump_off: bool) -> void:
	if jump_off and _active_ladder != null:
		var back := -(_active_ladder.global_transform.basis * _active_ladder.climb_facing_dir)
		velocity = back.normalized() * 3.5 + Vector3(0, 4.5, 0)
		_jump_takeoff_timer = 0.12
		_was_in_air = true
	_active_ladder = null
	_climb_reenter_cooldown = 0.35
	current_state = MoveState.IDLE if is_on_floor() else MoveState.JUMP_AIRBORNE
	emit_signal("state_changed", MoveState.keys()[current_state])
	_refresh_interact_prompt()

func _on_water_entered(area: Area3D) -> void:
	if area.is_in_group("water_volume"):
		if not _water_areas.has(area):
			_water_areas.append(area)
		_in_water_volume = true
		_water_level = float(area.get_meta("water_level", -0.35))
		_emit_vitals()

func _on_water_exited(area: Area3D) -> void:
	if area.is_in_group("water_volume"):
		_water_areas.erase(area)
		var valid_areas: Array[Area3D] = []
		for a: Area3D in _water_areas:
			if is_instance_valid(a):
				valid_areas.append(a)
		_water_areas = valid_areas
		if _water_areas.is_empty():
			_in_water_volume = false
			if _cam_underwater:
				_cam_underwater = false
				emit_signal("underwater_camera_changed", false)
			_exit_water_to_land()
		else:
			_water_level = float(_water_areas[_water_areas.size() - 1].get_meta("water_level", -0.35))
			_emit_vitals()

func _on_detector_area_entered(area: Area3D) -> void:
	if area is InteractableObject:
		var obj := area as InteractableObject
		if obj.interact_type == InteractableObject.InteractType.CLIMB_LADDER:
			if not _nearby_ladders.has(obj):
				_nearby_ladders.append(obj)
		else:
			if not _nearby_interactables.has(obj):
				_nearby_interactables.append(obj)
		_refresh_interact_prompt()

func _on_detector_area_exited(area: Area3D) -> void:
	if area is InteractableObject:
		var obj := area as InteractableObject
		_nearby_ladders.erase(obj)
		_nearby_interactables.erase(obj)
		_refresh_interact_prompt()

func _process_enter_vehicle_sequence(delta: float) -> void:
	if _seq_vehicle == null or not is_instance_valid(_seq_vehicle) or _seq_vehicle.get_driver() != null:
		if _seq_vehicle != null and is_instance_valid(_seq_vehicle):
			_seq_vehicle.set_sequence_door(false)
		_seq_vehicle = null
		crouch_col.disabled = true
		standing_col.disabled = false
		current_state = MoveState.IDLE
		emit_signal("state_changed", "IDLE")
		_refresh_interact_prompt()
		return

	_seq_timer += delta
	var anchors := _seq_vehicle.get_entry_anchors()
	var stand_pos: Vector3 = anchors["stand_pos"]
	var sill_pos: Vector3 = anchors["sill_pos"]
	var seat_pos: Vector3 = anchors["seat_pos"]
	var door_yaw := float(anchors["door_face_yaw"])
	var seat_yaw := float(anchors["seat_yaw"])

	# Fase 0: Berjalan alami mendekati pintu pengemudi (memutari bodi mobil jika berada di sisi seberang)
	if _seq_phase == 0:
		var target_wp: Vector3 = stand_pos
		if _seq_wp_index < _seq_waypoints.size():
			target_wp = _seq_waypoints[_seq_wp_index]
		var to_wp := target_wp - global_position
		to_wp.y = 0.0
		var dist_wp := to_wp.length()
		var walk_spd := 4.2
		if dist_wp > 0.12 and _seq_timer < 6.0:
			var step_dir := to_wp / dist_wp
			var move_d := minf(dist_wp, walk_spd * delta)
			global_position.x += step_dir.x * move_d
			global_position.z += step_dir.z * move_d
			global_position.y = lerpf(global_position.y, target_wp.y, clampf(delta * 10.0, 0.0, 1.0))
			var face_yaw := atan2(-step_dir.x, -step_dir.z)
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, face_yaw, clampf(delta * 12.0, 0.0, 1.0))
			visual_root.play_animation("walk", 1.18)
		else:
			if _seq_wp_index < _seq_waypoints.size() - 1 and _seq_timer < 6.0:
				_seq_wp_index += 1
			else:
				global_position = stand_pos
				_seq_phase = 1
				_seq_timer = 0.0
		if camera_rig != null:
			camera_rig.update_follow(global_position, delta)
		return

	if _seq_is_moto:
		var mount_end := 0.56
		if _seq_timer < mount_end:
			var u := smoothstep(0.0, 1.0, _seq_timer / mount_end)
			var arc_pos := stand_pos.lerp(seat_pos, u)
			arc_pos.y += sin(u * PI) * 0.16
			global_position = arc_pos
			visual_root.rotation.y = lerp_angle(door_yaw, seat_yaw, smoothstep(0.15, 0.90, u))
			visual_root.play_animation("mount_moto", 1.0)
		else:
			if _seq_vehicle.enter_vehicle(self, true):
				_enter_driving_mode(_seq_vehicle)
			else:
				_seq_vehicle = null
				standing_col.disabled = false
				current_state = MoveState.IDLE
				emit_signal("state_changed", "IDLE")
	else:
		var t_reach_end := 0.54
		var t_step_end := 1.18
		if _seq_timer < t_reach_end:
			# Fase 1: Memegang gagang pintu dan menarik pintu mobil terbuka
			global_position = global_position.lerp(stand_pos, clampf(delta * 14.0, 0.0, 1.0))
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, door_yaw, clampf(delta * 12.0, 0.0, 1.0))
			visual_root.play_animation("enter_car_reach", 1.0)
			if not _seq_door_opened and _seq_timer >= 0.20:
				_seq_door_opened = true
				_seq_vehicle.set_sequence_door(true)
		elif _seq_timer < t_step_end:
			# Fase 2: Menunduk & melangkah masuk ke kursi pengemudi sambil menutup pintu
			var u := (_seq_timer - t_reach_end) / (t_step_end - t_reach_end)
			if u < 0.42:
				var p1 := smoothstep(0.0, 1.0, u / 0.42)
				global_position = stand_pos.lerp(sill_pos, p1)
			else:
				var p2 := smoothstep(0.0, 1.0, (u - 0.42) / 0.58)
				global_position = sill_pos.lerp(seat_pos, p2)
			visual_root.rotation.y = lerp_angle(door_yaw, seat_yaw, smoothstep(0.18, 0.88, u))
			visual_root.play_animation("enter_car_step", 1.0)
			if not _seq_door_closed and _seq_timer >= 0.96:
				_seq_door_closed = true
				_seq_vehicle.set_sequence_door(false)
		else:
			_seq_vehicle.set_sequence_door(false)
			if _seq_vehicle.enter_vehicle(self, true):
				_enter_driving_mode(_seq_vehicle)
			else:
				_seq_vehicle = null
				standing_col.disabled = false
				current_state = MoveState.IDLE
				emit_signal("state_changed", "IDLE")
			return

	if camera_rig != null:
		camera_rig.update_follow(global_position, delta)

func _process_exit_vehicle_sequence(delta: float) -> void:
	if _seq_vehicle == null or not is_instance_valid(_seq_vehicle):
		_seq_vehicle = null
		crouch_col.disabled = true
		standing_col.disabled = false
		current_state = MoveState.IDLE
		emit_signal("state_changed", "IDLE")
		_emit_vitals()
		_refresh_interact_prompt()
		return

	_seq_timer += delta
	var anchors := _seq_vehicle.get_entry_anchors()
	var seat_pos: Vector3 = anchors["seat_pos"]
	var sill_pos: Vector3 = anchors["sill_pos"]
	var exit_pos: Vector3 = anchors["exit_pos"]
	var door_yaw := float(anchors["door_face_yaw"])
	var seat_yaw := float(anchors["seat_yaw"])
	var out_yaw := door_yaw + PI

	if _seq_is_moto:
		var dur := 0.54
		var u := clampf(_seq_timer / dur, 0.0, 1.0)
		var arc_pos := seat_pos.lerp(exit_pos, smoothstep(0.0, 1.0, u))
		arc_pos.y += sin(u * PI) * 0.14
		global_position = arc_pos
		visual_root.rotation.y = lerp_angle(seat_yaw, out_yaw, smoothstep(0.25, 0.90, u))
		visual_root.play_animation("dismount_moto", 1.0)
		if _seq_timer >= dur:
			global_position = exit_pos
			_prev_yaw = visual_root.rotation.y
			_seq_vehicle.finish_animated_exit(self)
			_seq_vehicle = null
			crouch_col.disabled = true
			standing_col.disabled = false
			current_state = MoveState.IDLE
			emit_signal("state_changed", "IDLE")
			_emit_vitals()
			_refresh_interact_prompt()
			return
	else:
		var t_open := 0.24
		var t_step_out := 0.66
		var t_close_end := 0.90
		visual_root.play_animation("exit_car_step", 1.0)
		if _seq_timer < t_open:
			# Membuka pintu dari dalam kabin & bersiap memutar badan
			global_position = seat_pos
			visual_root.rotation.y = lerp_angle(seat_yaw, out_yaw, smoothstep(0.0, 1.0, _seq_timer / t_open) * 0.45)
		elif _seq_timer < t_step_out:
			var u := (_seq_timer - t_open) / (t_step_out - t_open)
			if u < 0.40:
				global_position = seat_pos.lerp(sill_pos, smoothstep(0.0, 1.0, u / 0.40))
			else:
				global_position = sill_pos.lerp(exit_pos, smoothstep(0.0, 1.0, (u - 0.40) / 0.60))
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, out_yaw, 1.0 - exp(-9.0 * delta))
		elif _seq_timer < t_close_end:
			global_position = global_position.lerp(exit_pos, 1.0 - exp(-14.0 * delta))
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, out_yaw, 1.0 - exp(-10.0 * delta))
			if not _seq_door_closed:
				_seq_door_closed = true
				_seq_vehicle.set_sequence_door(false)
		else:
			global_position = exit_pos
			_prev_yaw = visual_root.rotation.y
			_seq_vehicle.finish_animated_exit(self)
			_seq_vehicle = null
			crouch_col.disabled = true
			standing_col.disabled = false
			current_state = MoveState.IDLE
			emit_signal("state_changed", "IDLE")
			_emit_vitals()
			_refresh_interact_prompt()
			return

	if camera_rig != null:
		camera_rig.update_follow(global_position, delta)

func _refresh_interact_prompt() -> void:
	if is_fainted or current_state in [MoveState.SIT, MoveState.CLIMB, MoveState.SWIM, MoveState.DIVE, MoveState.ENTERING_VEHICLE, MoveState.EXITING_VEHICLE, MoveState.FAINTED]:
		return
	if _nearby_interactables.size() > 0:
		_active_interactable = _nearby_interactables[0]
		emit_signal("interact_prompt_changed", true, _active_interactable.prompt_label)
		return
	_active_interactable = null
	emit_signal("interact_prompt_changed", false, "")
