class_name NusantaraOpenWorld
extends Node3D

## Pembangun Dunia Terbuka 5 Distrik NUSANTARA LIFE RP (Grafik Realistis PBR + Detail Kota Lengkap):
## 1. DOWNTOWN (Gedung Pencakar Langit Kaca, Mall, Bank, Polres, RS, Trotoar, Zebra Cross, Lampu Lalin)
## 2. RESIDENTIAL (Komplek Rumah Indonesia dengan Beranda, Apartemen, Villa, Agen Properti)
## 3. INDUSTRIAL (Pabrik, Gudang Logistik, Pelabuhan Kontainer, Bengkel Mekanik)
## 4. COASTAL (Pantai Pasir Landai, Laut Animasi Ombak, Dermaga Kayu + Kapal, Hotel Resort, Restoran)
## 5. COUNTRYSIDE (Pegunungan Berbatu, Hutan Tropis Rindang, Desa Pedesaan)

const VEHICLE_SCENE := preload("res://scenes/vehicles/base_vehicle.tscn")
const OCEAN_SHADER := preload("res://resources/graphics/ocean_water.gdshader")
const WATER_LEVEL := -0.35

@onready var streamer: NusantaraWorldStreamer = $WorldStreamer
@onready var env_ctrl: NusantaraEnvironmentController = $EnvironmentController
@onready var player_char: PlayerController = $PlayerCharacter

var materials := NusantaraPBRMaterials.new()
var _active_water_volume: Area3D = null
var _ocean_shader_mat: ShaderMaterial = null
var _grass_batches: Array[MultiMeshInstance3D] = []
var _city_life: NusantaraCityLifeManager = null
var _spbu_spots: Array[Vector3] = []

func _ready() -> void:
	env_ctrl.setup(materials, player_char)

	_build_base_terrain_and_highways()
	_build_downtown_district()
	_build_residential_district()
	_build_industrial_district()
	_build_coastal_district()
	_build_countryside_district()
	_spbu_spots = NusantaraWorldRegions.build_all(self, streamer, materials)
	NusantaraExpansionRoads.build_all(self, streamer, materials)
	_build_world_vehicles()

	_city_life = NusantaraCityLifeManager.new()
	_city_life.name = "CityLifeManager"
	add_child(_city_life)
	_city_life.setup(self, player_char, env_ctrl)

	_apply_nature_quality(SettingsManager.quality_preset)
	if not SettingsManager.graphics_applied.is_connected(_apply_nature_quality):
		SettingsManager.graphics_applied.connect(_apply_nature_quality)

	env_ctrl.set_ocean_material(_ocean_shader_mat)

	streamer.set_follow_target(player_char)
	if player_char != null:
		player_char.vehicle_entered.connect(func(v: NusantaraVehicle) -> void:
			streamer.set_follow_target(v)
			env_ctrl.set_follow_target(v)
		)
		player_char.vehicle_exited.connect(func() -> void:
			streamer.set_follow_target(player_char)
			env_ctrl.set_follow_target(player_char)
		)

	_spawn_new_citizen_if_needed()
	_refresh_reflection_probes_after_boot()

func _has_disk_checkpoint_fallback() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://player_profile.cfg") != OK:
		return false
	var target_user := ""
	if GameManager != null and GameManager.current_profile != null:
		target_user = GameManager.current_profile.username.strip_edges()
	if target_user.is_empty():
		target_user = str(cfg.get_value("session", "last_update_username", "")).strip_edges()
	if target_user.is_empty():
		target_user = str(cfg.get_value("session", "last_username", "")).strip_edges()
	if target_user.is_empty():
		return false
	var low := target_user.to_lower()
	for sec: String in cfg.get_sections():
		if sec.to_lower() == ("checkpoint_" + low) and bool(cfg.get_value(sec, "valid", false)):
			return true
		if sec.to_lower() == ("profile_" + low) and bool(cfg.get_value(sec, "has_checkpoint", false)):
			return true
	return false

func _spawn_new_citizen_if_needed() -> void:
	if player_char == null:
		return
	# Pemain yang sudah punya checkpoint tersimpan wajib kembali ke lokasi terakhir keluar,
	# termasuk setelah update aplikasi — Taman Kota hanya fallback aman jika benar-benar belum ada checkpoint.
	if GameManager != null and GameManager.has_method("get_saved_checkpoint"):
		var cp: Dictionary = GameManager.call("get_saved_checkpoint") as Dictionary
		if bool(cp.get("valid", false)):
			return
	if _has_disk_checkpoint_fallback():
		return
	var taman_spawn := Vector3(-80.0, 0.25, -97.6)
	if player_char.has_method("teleport_to"):
		player_char.teleport_to(taman_spawn, 0.0)
	else:
		player_char.global_position = taman_spawn
	if streamer != null:
		streamer.set_follow_target(player_char)
	if env_ctrl != null:
		env_ctrl.set_follow_target(player_char)

func _refresh_reflection_probes_after_boot() -> void:
	var ref_q: int = int(GraphicsPresets.get_preset_data(SettingsManager.quality_preset).get("reflection_quality", 0))
	if ref_q <= 0:
		return
	for probe_name: String in ["ReflectionProbe", "ReflectionProbeCoastal"]:
		var probe: ReflectionProbe = get_node_or_null(probe_name) as ReflectionProbe
		if probe != null:
			var want_active := (probe_name == "ReflectionProbe") or (ref_q >= 2)
			probe.visible = want_active
			probe.enable_shadows = (ref_q >= 3 and probe_name == "ReflectionProbe")
			probe.update_mode = ReflectionProbe.UPDATE_ALWAYS if want_active else ReflectionProbe.UPDATE_ONCE
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for probe_name: String in ["ReflectionProbe", "ReflectionProbeCoastal"]:
		var probe: ReflectionProbe = get_node_or_null(probe_name) as ReflectionProbe
		if probe != null:
			probe.update_mode = ReflectionProbe.UPDATE_ONCE

func _exit_tree() -> void:
	if SettingsManager.graphics_applied.is_connected(_apply_nature_quality):
		SettingsManager.graphics_applied.disconnect(_apply_nature_quality)

func _apply_nature_quality(preset_q: int) -> void:
	materials.apply_quality_tier(preset_q)
	if _ocean_shader_mat != null:
		_ocean_shader_mat.set_shader_parameter("water_quality", SettingsManager.get_water_quality())
	var ref_q: int = int(GraphicsPresets.get_preset_data(preset_q).get("reflection_quality", 1))
	for probe_name: String in ["ReflectionProbe", "ReflectionProbeCoastal"]:
		var probe: ReflectionProbe = get_node_or_null(probe_name) as ReflectionProbe
		if probe != null:
			var want_vis := (ref_q > 0) and ((probe_name == "ReflectionProbe") or (ref_q >= 2))
			probe.visible = want_vis
			probe.intensity = 0.0 if not want_vis else (0.95 if ref_q == 1 else 1.12)
			probe.enable_shadows = (ref_q >= 3 and probe_name == "ReflectionProbe")
	var grass_dist: float = SettingsManager.get_grass_distance()
	for gm: MultiMeshInstance3D in _grass_batches:
		if is_instance_valid(gm):
			gm.visibility_range_end = grass_dist

func get_water_level() -> float:
	return WATER_LEVEL

func get_spbu_spots() -> Array[Vector3]:
	return _spbu_spots

func get_active_biome_id(pos: Vector3) -> String:
	if pos.z < -1350.0:
		return "mountain"
	if pos.x < -1600.0:
		return "forest"
	if pos.x > 1600.0:
		return "desert"
	return "city"

func get_active_biome_label(pos: Vector3) -> String:
	var bid: String = get_active_biome_id(pos)
	match bid:
		"forest":
			if Vector2(pos.x + 2800.0, pos.z).length() < 260.0:
				return "DESA RIMBA • HUTAN"
			return "HUTAN RIMBA"
		"desert":
			if Vector2(pos.x - 2800.0, pos.z).length() < 260.0:
				return "KOTA OASIS • GURUN"
			return "GURUN OASIS"
		"mountain":
			return "PEGUNUNGAN NUSANTARA"
		_:
			return streamer.get_current_district() if streamer != null else "DOWNTOWN"

func teleport_to_region(region_id: String) -> String:
	var dest := Vector3(0.0, 0.5, 4.0)
	var yaw_deg := 0.0
	var label := "Kota Besar"
	match region_id:
		"city":
			dest = Vector3(12.0, 0.5, -104.0)
			yaw_deg = 0.0
			label = "Kota Besar"
		"forest":
			dest = Vector3(-2786.0, 0.5, 0.0)
			yaw_deg = 90.0
			label = "Desa Rimba (Hutan)"
		"desert":
			dest = Vector3(2786.0, 0.5, 0.0)
			yaw_deg = -90.0
			label = "Kota Oasis (Gurun)"
		"mountain":
			dest = Vector3(-16.0, 0.5, -1556.0)
			yaw_deg = 0.0
			label = "Gardu Pandang Pegunungan"

	if player_char != null:
		var veh: NusantaraVehicle = player_char.get_current_vehicle() if player_char.has_method("get_current_vehicle") else null
		if veh != null and is_instance_valid(veh):
			veh.global_position = dest + Vector3(0.0, 0.55, 0.0)
			veh.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
			veh.linear_velocity = Vector3.ZERO
			veh.angular_velocity = Vector3.ZERO
			veh.set_drive_inputs(0.0, 0.0, 0.0)
			veh.steering = 0.0
			veh.engine_force = 0.0
			veh.sleeping = false
			if veh.vehicle_camera != null:
				veh.vehicle_camera.snap_to_vehicle()
			if env_ctrl != null:
				env_ctrl.set_follow_target(veh)
			if streamer != null:
				streamer.set_follow_target(veh)
		else:
			if player_char.has_method("teleport_to"):
				player_char.teleport_to(dest, deg_to_rad(yaw_deg))
			else:
				player_char.global_position = dest
				player_char.velocity = Vector3.ZERO
			if env_ctrl != null:
				env_ctrl.set_follow_target(player_char)
			if streamer != null:
				streamer.set_follow_target(player_char)
	if env_ctrl != null:
		env_ctrl.set_biome_fog_tint(get_active_biome_id(dest))
	return label

func _build_base_terrain_and_highways() -> void:
	var infra := Node3D.new()
	infra.name = "WorldHighwaysAndTerrain"
	add_child(infra)

	var grass_mat := materials.get_grass_terrain()
	var asphalt_mat := materials.get_asphalt_road()
	var sidewalk_mat := materials.get_sidewalk()

	# Tanah daratan utama Utara-Tengah (tanpa cast shadow untuk hemat GPU Android)
	NusantaraDistrictHelper.add_solid_box(infra, "MainLandMass", Vector3(0, -0.5, -132.5), Vector3(840, 1.0, 575), grass_mat, 0.0, Vector3.ZERO, false)

	# Jalan Raya Utama Utara-Selatan & Timur-Barat + Boulevard Pesisir (bertingkat rapi >=12mm bebas Z-fighting)
	NusantaraDistrictHelper.add_solid_box(infra, "HighwayNS", Vector3(0, 0.026, -45), Vector3(16, 0.06, 405), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "HighwayEW", Vector3(0, 0.038, -20), Vector3(540, 0.06, 16), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "CoastalBoulevard", Vector3(0, 0.050, 146), Vector3(440, 0.06, 14), asphalt_mat, 0.0, Vector3.ZERO, false)

	# Trotoar beton + lis trotoar (curb) dipecah rapi di tiap persimpangan jalan, jembatan kanal, & jalan desa
	var curb_mat := materials.get_curb_concrete()
	var ns_segs := [
		{"tag": "N", "z": -232.55, "len": 29.9},
		{"tag": "Mid", "z": -119.2, "len": 182.4},
		{"tag": "S", "z": 63.5, "len": 151.0},
	]
	for seg: Dictionary in ns_segs:
		var st := str(seg["tag"])
		var sz := float(seg["z"])
		var sl := float(seg["len"])
		NusantaraDistrictHelper.add_solid_box(infra, "SidewalkNS_L_" + st, Vector3(-9.6, 0.09, sz), Vector3(3.2, 0.18, sl), sidewalk_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_solid_box(infra, "SidewalkNS_R_" + st, Vector3(9.6, 0.09, sz), Vector3(3.2, 0.18, sl), sidewalk_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(infra, "CurbNS_L_" + st, Vector3(-8.08, 0.11, sz), Vector3(0.24, 0.22, sl), curb_mat, 180.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(infra, "CurbNS_R_" + st, Vector3(8.08, 0.11, sz), Vector3(0.24, 0.22, sl), curb_mat, 180.0, Vector3.ZERO, false)

	# Trotoar EW berakhir tepat di x=±11.2 agar tidak Z-fighting dengan sudut trotoar NS
	var ew_segs := [
		{"tag": "W1", "x": -209.5, "len": 121.0},
		{"tag": "W2", "x": -50.9, "len": 79.4},
		{"tag": "E1", "x": 50.9, "len": 79.4},
		{"tag": "E2", "x": 201.7, "len": 136.6},
	]
	for eseg: Dictionary in ew_segs:
		var et := str(eseg["tag"])
		var ex := float(eseg["x"])
		var el := float(eseg["len"])
		NusantaraDistrictHelper.add_solid_box(infra, "SidewalkEW_N_" + et, Vector3(ex, 0.09, -29.6), Vector3(el, 0.18, 3.2), sidewalk_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_solid_box(infra, "SidewalkEW_S_" + et, Vector3(ex, 0.09, -10.4), Vector3(el, 0.18, 3.2), sidewalk_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(infra, "CurbEW_N_" + et, Vector3(ex, 0.11, -28.08), Vector3(el, 0.22, 0.24), curb_mat, 180.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(infra, "CurbEW_S_" + et, Vector3(ex, 0.11, -11.92), Vector3(el, 0.22, 0.24), curb_mat, 180.0, Vector3.ZERO, false)

	# Batching MultiMesh untuk seluruh marka jalan lengkap (garis tengah ganda, garis tepi putih, pembagi lajur, stop bar)
	var mark_batch := NusantaraDistrictHelper.PropBatcher.new()
	NusantaraDistrictHelper.add_straight_road_markings(
		mark_batch, Vector3(0, 0, -45), 405.0, 16.0, false, materials,
		0.065, true, true, true, true, 4.5, 10.0,
		[Vector2(-218.0, -210.0), Vector2(-31.5, -8.5), Vector2(138.0, 155.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		mark_batch, Vector3(0, 0, -20), 540.0, 16.0, true, materials,
		0.077, false, true, true, true, 4.5, 10.0,
		[Vector2(-276.0, -269.0), Vector2(-150.0, -138.0), Vector2(-10.5, 10.5)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		mark_batch, Vector3(0, 0, 146), 440.0, 14.0, true, materials,
		0.089, true, true, true, false, 4.5, 10.0,
		[Vector2(-10.5, 10.5)], 0.0
	)
	# Stop bar putih tebal di depan zebra cross & persimpangan utama
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(-4.0, 0.0, -32.8), 6.4, true, materials, 0.068, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(4.0, 0.0, -7.2), 6.4, true, materials, 0.068, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(-13.8, 0.0, -16.0), 6.4, false, materials, 0.080, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(13.8, 0.0, -24.0), 6.4, false, materials, 0.080, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(4.0, 0.0, 27.4), 6.4, true, materials, 0.068, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(-4.0, 0.0, 132.6), 6.4, true, materials, 0.068, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(-13.8, 0.0, 149.2), 5.6, false, materials, 0.092, 0.0)
	NusantaraDistrictHelper.add_stop_bar(mark_batch, "MarkWhite", Vector3(13.8, 0.0, 142.8), 5.6, false, materials, 0.092, 0.0)
	mark_batch.flush(infra, "BatchedRoadMarkings")

	for z_d: int in [-40, -4, 34, 72, 112]:
		NusantaraDistrictHelper.add_storm_drain(infra, "DrainL_%d" % z_d, Vector3(-7.62, 0.0, float(z_d)), materials)
		NusantaraDistrictHelper.add_storm_drain(infra, "DrainR_%d" % z_d, Vector3(7.62, 0.0, float(z_d)), materials)

	# Kanal Sungai & Jembatan Pelengkung Penghubung Distrik Barat (Residential) & Timur (Industrial)
	NusantaraDistrictHelper.add_canal_and_arch_bridge(infra, "WestCanalBridge", -112.0, -20.0, materials)
	NusantaraDistrictHelper.add_canal_and_arch_bridge(infra, "EastCanalBridge", 112.0, -20.0, materials)

	# Zebra cross lengkap (Downtown, Boulevard Pantai, & Kawasan Industri), gantry tol, & lampu lalu lintas
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkN", Vector3(0, 0, -29.5), true, materials, 15.0, 0.068)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkS", Vector3(0, 0, -10.5), true, materials, 15.0, 0.068)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkEW_W", Vector3(-10.5, 0, -20.0), false, materials, 15.0, 0.080)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkEW_E", Vector3(10.5, 0, -20.0), false, materials, 15.0, 0.080)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkPlaza", Vector3(0, 0, 24.0), true, materials, 15.0, 0.068)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkCoast", Vector3(0, 0, 136.0), true, materials, 15.0, 0.068)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkCoast_W", Vector3(-10.5, 0, 146.0), false, materials, 13.0, 0.092)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkCoast_E", Vector3(10.5, 0, 146.0), false, materials, 13.0, 0.092)
	NusantaraDistrictHelper.add_crosswalk(infra, "CrosswalkInd", Vector3(185.0, 0, -20.0), false, materials, 15.0, 0.080)
	NusantaraDistrictHelper.add_highway_gantry(infra, "HighwayGantryN", Vector3(0, 0, -35.0), 17.5, materials)
	NusantaraDistrictHelper.add_traffic_light(infra, "TrafficLight_SE", Vector3(10.2, 0, -10.2), materials, 180.0)
	NusantaraDistrictHelper.add_traffic_light(infra, "TrafficLight_NW", Vector3(-10.2, 0, -29.8), materials, 0.0)
	NusantaraDistrictHelper.add_traffic_light(infra, "TrafficLight_SW", Vector3(-10.2, 0, -10.2), materials, 90.0)
	NusantaraDistrictHelper.add_traffic_light(infra, "TrafficLight_NE", Vector3(10.2, 0, -29.8), materials, -90.0)

	# Batching MultiMesh untuk Properti Kota Berulang (Lampu Jalan, Bollard, Hydrant, Tong Sampah, Rambu)
	_build_batched_street_props(infra)

func _build_batched_street_props(infra: Node3D) -> void:
	var batcher := NusantaraDistrictHelper.PropBatcher.new()
	var pole_mat := materials.get_simple(Color(0.14, 0.15, 0.18), 0.42, 0.72)
	var bulb_mat := materials.get_street_lamp_bulb()
	var bollard_mat := materials.get_simple(Color(0.24, 0.26, 0.30), 0.45, 0.75)
	var hydrant_mat := materials.get_simple(Color(0.84, 0.14, 0.14), 0.36, 0.30)
	var bin_mat := materials.get_simple(Color(0.14, 0.42, 0.28), 0.62, 0.18)
	var sign_mat := materials.get_simple(Color(0.90, 0.18, 0.18), 0.35, 0.10)

	var lamp_pole := CylinderMesh.new()
	lamp_pole.top_radius = 0.08
	lamp_pole.bottom_radius = 0.12
	lamp_pole.height = 5.8
	lamp_pole.radial_segments = 8
	var lamp_arm := BoxMesh.new()
	lamp_arm.size = Vector3(1.15, 0.12, 0.14)
	var lamp_head := BoxMesh.new()
	lamp_head.size = Vector3(0.46, 0.10, 0.34)

	for z_l: int in [-162, -126, -112, -68, -32, -2, 28, 54, 104, 122]:
		for sx: float in [-1.0, 1.0]:
			var px: float = sx * 10.2
			batcher.add_instance("LampPoles", lamp_pole, pole_mat, Transform3D(Basis.IDENTITY, Vector3(px, 2.9, float(z_l))), 165.0)
			batcher.add_instance("LampArms", lamp_arm, pole_mat, Transform3D(Basis.IDENTITY, Vector3(px - sx * 0.45, 5.75, float(z_l))), 155.0, false)
			batcher.add_instance("LampHeads", lamp_head, bulb_mat, Transform3D(Basis.IDENTITY, Vector3(px - sx * 0.88, 5.65, float(z_l))), 150.0, false)

	for x_b: int in [-180, -118, -70, -36, 36, 70, 118, 180]:
		batcher.add_instance("LampPoles", lamp_pole, pole_mat, Transform3D(Basis.IDENTITY, Vector3(float(x_b), 2.9, 137.4)), 165.0)
		batcher.add_instance("LampArms", lamp_arm, pole_mat, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(float(x_b), 5.75, 137.85)), 155.0, false)
		batcher.add_instance("LampHeads", lamp_head, bulb_mat, Transform3D(Basis.IDENTITY, Vector3(float(x_b), 5.65, 138.25)), 150.0, false)

	var bollard_m := CylinderMesh.new()
	bollard_m.top_radius = 0.10
	bollard_m.bottom_radius = 0.12
	bollard_m.height = 0.88
	bollard_m.radial_segments = 8
	for bz in range(-8, 26, 4):
		batcher.add_instance("PlazaBollards", bollard_m, bollard_mat, Transform3D(Basis.IDENTITY, Vector3(-8.4, 0.56, float(bz))), 105.0, false)
		batcher.add_instance("PlazaBollards", bollard_m, bollard_mat, Transform3D(Basis.IDENTITY, Vector3(8.4, 0.56, float(bz))), 105.0, false)

	var hyd_m := CylinderMesh.new()
	hyd_m.top_radius = 0.14
	hyd_m.bottom_radius = 0.17
	hyd_m.height = 0.72
	hyd_m.radial_segments = 8
	var bin_m := BoxMesh.new()
	bin_m.size = Vector3(0.48, 0.78, 0.48)
	for pz: int in [-48, -34, 16, 46, 94, 128]:
		batcher.add_instance("FireHydrants", hyd_m, hydrant_mat, Transform3D(Basis.IDENTITY, Vector3(-10.5, 0.54, float(pz))), 100.0, false)
		batcher.add_instance("TrashBins", bin_m, bin_mat, Transform3D(Basis.IDENTITY, Vector3(10.5, 0.57, float(pz) + 2.0)), 100.0, false)

	var sign_post := CylinderMesh.new()
	sign_post.top_radius = 0.045
	sign_post.bottom_radius = 0.045
	sign_post.height = 2.6
	sign_post.radial_segments = 6
	var sign_plate := BoxMesh.new()
	sign_plate.size = Vector3(0.70, 0.70, 0.05)
	for sp: Vector3 in [Vector3(-9.2, 0.18, -32), Vector3(9.2, 0.18, -8), Vector3(-9.2, 0.18, 134), Vector3(9.2, 0.18, 134)]:
		batcher.add_instance("SignPosts", sign_post, pole_mat, Transform3D(Basis.IDENTITY, sp + Vector3(0, 1.3, 0)), 130.0, false)
		batcher.add_instance("SignPlates", sign_plate, sign_mat, Transform3D(Basis.IDENTITY, sp + Vector3(0, 2.35, 0)), 130.0, false)

	batcher.flush(infra, "BatchedCityFurniture")

func _build_downtown_district() -> void:
	var d := Node3D.new()
	d.name = "District_DOWNTOWN"
	add_child(d)

	var plaza_mat := materials.get_sidewalk()
	# Alun-alun Downtown berhenti tepat di pintu depan Polres & RS (x=±27.0) serta rata lantai interior (top y=0.10)
	NusantaraDistrictHelper.add_solid_box(d, "DowntownPlazaWest", Vector3(-19.1, 0.05, 10.0), Vector3(15.8, 0.10, 36.0), plaza_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(d, "DowntownPlazaEast", Vector3(19.1, 0.05, 10.0), Vector3(15.8, 0.10, 36.0), plaza_mat, 0.0, Vector3.ZERO, false)

	# Gedung Pencakar Langit, Mall & Perkantoran dengan jarak blok lebih renggang & rapi
	NusantaraDistrictHelper.add_skyscraper(d, "NusantaraTower", Vector3(-76, 0, -56), Vector2(22, 22), 72.0, materials, Color(0.16, 0.28, 0.42), Color(0.76, 0.74, 0.70))
	NusantaraDistrictHelper.add_skyscraper(d, "MenaraGaruda", Vector3(44, 0, -56), Vector2(24, 20), 62.0, materials, Color(0.14, 0.22, 0.30), Color(0.28, 0.30, 0.34))
	NusantaraDistrictHelper.add_skyscraper(d, "PlazaIndonesiaMall", Vector3(-72, 0, 44.5), Vector2(32, 26), 28.0, materials, Color(0.20, 0.32, 0.42), Color(0.72, 0.58, 0.42))
	NusantaraDistrictHelper.add_skyscraper(d, "GrandCityHotel", Vector3(72, 0, 46), Vector2(24, 24), 48.0, materials, Color(0.18, 0.30, 0.36), Color(0.70, 0.67, 0.62))
	NusantaraDistrictHelper.add_skyscraper(d, "SudirmanFinancial", Vector3(-50, 0, 96), Vector2(22, 20), 52.0, materials, Color(0.12, 0.24, 0.34), Color(0.60, 0.62, 0.66))
	NusantaraDistrictHelper.add_skyscraper(d, "MenaraMerdeka", Vector3(50, 0, 96), Vector2(22, 20), 42.0, materials, Color(0.22, 0.26, 0.32), Color(0.78, 0.72, 0.62))

	# Gedung Layanan Publik berinterior langsung masuk (Walk-In) & berjarak jauh antar blok (>64m):
	# Bank Nusantara (Barat-Utara), Polres Nusantara (Barat-Selatan), RS Nusantara (Timur)
	NusantaraCivicBuildings.build_bank(d, Vector3(-36.0, 0.0, -52.0), 0.0, materials)
	NusantaraCivicBuildings.build_police_station(d, Vector3(-38.0, 0.0, 12.0), 90.0, materials)
	NusantaraCivicBuildings.build_hospital(d, Vector3(38.0, 0.0, 12.0), -90.0, materials)
	# Balaikota Nusantara (KTP warga baru) & Toko Item Downtown
	NusantaraDistrictHelper.add_city_hall(d, Vector3(24.0, 0.0, -92.0), -90.0, materials)
	NusantaraDistrictHelper.add_item_shop(d, "TokoDowntown", Vector3(-24.0, 0.0, -92.0), 90.0, "TOKO NUSANTARA KOTA", materials)
	NusantaraDistrictHelper.add_clothing_store(d, "TokoPakaianNusantara", Vector3(52.0, 0.0, -86.0), 0.0, materials)
	# Bangunan pengisi lahan kosong Downtown
	NusantaraDistrictHelper.add_urban_building(d, "DT_ParkirMall_S", Vector3(-40.0, 0.0, 47.0), Vector3(16.0, 14.0, 18.0), Color(0.56, 0.60, 0.64), materials, Color(0.18, 0.52, 0.84))
	NusantaraDistrictHelper.add_urban_building(d, "DT_CafePlasa_SE", Vector3(43.0, 0.0, 46.0), Vector3(18.0, 12.0, 16.0), Color(0.84, 0.78, 0.68), materials, Color(0.88, 0.48, 0.16))
	NusantaraDistrictHelper.add_urban_building(d, "DT_Galeri_W", Vector3(-63.0, 0.0, 12.0), Vector3(14.0, 10.0, 14.0), Color(0.76, 0.80, 0.84), materials, Color(0.14, 0.64, 0.54))

	# Billboard Iklan Kota Nusantara (bebas trotoar & gang)
	NusantaraDistrictHelper.add_mesh_only_box(d, "BillboardPole", Vector3(-21.5, 4.5, 32.5), Vector3(0.45, 9.0, 0.45), materials.get_simple(Color(0.2, 0.22, 0.25), 0.4, 0.7), 180.0)
	NusantaraDistrictHelper.add_mesh_only_box(d, "BillboardSign", Vector3(-21.5, 8.6, 32.5), Vector3(8.5, 3.6, 0.35), materials.get_skyscraper_glass(Color(0.95, 0.62, 0.12)), 180.0)

	# Gerbang Uji Jongkok & Menara Panjat digeser ke Selatan agar halaman depan Polres & RS lega
	var arch_mat := materials.get_building_concrete(Color(0.75, 0.52, 0.16))
	NusantaraDistrictHelper.add_solid_box(d, "ArchPillarL", Vector3(-16.2, 1.38, 30.0), Vector3(0.5, 2.4, 2.2), arch_mat)
	NusantaraDistrictHelper.add_solid_box(d, "ArchPillarR", Vector3(-13.4, 1.38, 30.0), Vector3(0.5, 2.4, 2.2), arch_mat)
	NusantaraDistrictHelper.add_solid_box(d, "ArchLowRoof", Vector3(-14.8, 2.03, 30.0), Vector3(3.3, 1.0, 2.2), arch_mat)

	var deck_mat := materials.get_simple(Color(0.32, 0.36, 0.42), 0.75, 0.15)
	var ladder_mat := materials.get_simple(Color(0.92, 0.62, 0.08), 0.45, 0.4)
	NusantaraDistrictHelper.add_solid_box(d, "ClimbDeck", Vector3(15.2, 3.28, 31.5), Vector3(4.8, 0.25, 4.8), deck_mat)
	NusantaraDistrictHelper.add_solid_box(d, "ClimbPost1", Vector3(13.1, 1.68, 29.4), Vector3(0.35, 3.0, 0.35), deck_mat)
	NusantaraDistrictHelper.add_solid_box(d, "ClimbPost2", Vector3(17.3, 1.68, 29.4), Vector3(0.35, 3.0, 0.35), deck_mat)
	NusantaraDistrictHelper.add_solid_box(d, "ClimbPost3", Vector3(13.1, 1.68, 33.6), Vector3(0.35, 3.0, 0.35), deck_mat)
	NusantaraDistrictHelper.add_solid_box(d, "ClimbPost4", Vector3(17.3, 1.68, 33.6), Vector3(0.35, 3.0, 0.35), deck_mat)
	for r in range(1, 9):
		NusantaraDistrictHelper.add_solid_box(d, "LadderRung_%d" % r, Vector3(15.2, 0.18 + r * 0.36, 34.0), Vector3(0.68, 0.06, 0.06), ladder_mat)

	var climb_area := InteractableObject.new()
	climb_area.name = "ClimbLadderZone"
	climb_area.interact_type = InteractableObject.InteractType.CLIMB_LADDER
	climb_area.prompt_label = "Panjat Tangga"
	climb_area.climb_facing_dir = Vector3(0, 0, -1)
	climb_area.position = Vector3(15.2, 1.83, 34.25)
	var c_shape := CollisionShape3D.new()
	var c_box := BoxShape3D.new()
	c_box.size = Vector3(1.1, 3.3, 0.85)
	c_shape.shape = c_box
	climb_area.add_child(c_shape)
	d.add_child(climb_area)

	# Bangku Taman di atas Plaza Barat & Timur + Pohon Rindang di luar jalur jalan/trotoar
	var wood_mat := materials.get_simple(Color(0.48, 0.28, 0.14), 0.78)
	for bx: float in [-15.0, 15.0]:
		NusantaraDistrictHelper.add_solid_box(d, "BenchSeat_%s" % str(bx), Vector3(bx, 0.47, -2.0), Vector3(1.8, 0.10, 0.55), wood_mat, 120.0)
		var sit := InteractableObject.new()
		sit.name = "BenchSit_%s" % str(bx)
		sit.interact_type = InteractableObject.InteractType.SIT_BENCH
		sit.prompt_label = "Duduk di Bangku"
		sit.position = Vector3(bx, 0.10, -2.0)
		var ss := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.4
		ss.shape = sp
		sit.add_child(ss)
		d.add_child(sit)

	for tz: int in [-48, 28, 56, 98]:
		NusantaraDistrictHelper.add_tropical_tree(d, "DowntownTreeL_%d" % tz, Vector3(-13.6, 0, float(tz)), materials, false)
		NusantaraDistrictHelper.add_tropical_tree(d, "DowntownTreeR_%d" % tz, Vector3(13.6, 0, float(tz)), materials, false)

	# Jembatan Layang Nusantara (Flyover Driveable) melintasi HighwayNS di z = 70
	NusantaraDistrictHelper.add_flyover_bridge(d, "DowntownFlyover", Vector3(0, 0, 70), 176.0, 5.4, materials)

	# Deretan Ruko Nusantara 2-Lantai (Pertokoan) & Ruko Pesisir (rapi di belakang trotoar Barat)
	NusantaraDistrictHelper.add_ruko_row(d, "RukoRowWest", Vector3(-25.0, 0, 48), 2, true, 1.0, materials)
	NusantaraDistrictHelper.add_ruko_row(d, "RukoRowEast", Vector3(25.0, 0, 48), 2, true, -1.0, materials)
	NusantaraDistrictHelper.add_ruko_row(d, "RukoRowCoast", Vector3(-34.0, 0, 122.0), 3, false, 1.0, materials)

	# Gang Kota berbatu & properti gang di antara Polres dan Plaza Mall (z = 34)
	NusantaraDistrictHelper.add_mesh_only_box(d, "UrbanAlleyCobble", Vector3(-42, 0.07, 34.5), Vector3(24, 0.04, 4.6), materials.get_alley_cobble(), 160.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(d, "AlleyDumpster", Vector3(-50, 0.65, 33.0), Vector3(2.2, 1.2, 1.4), materials.get_corrugated_metal(Color(0.14, 0.34, 0.22)), 140.0)
	NusantaraDistrictHelper.add_solid_box(d, "AlleyUtilBox", Vector3(-34, 0.75, 36.2), Vector3(1.2, 1.4, 0.8), materials.get_simple(Color(0.46, 0.48, 0.50), 0.45, 0.6), 140.0)

	# Halte Bus TransNusantara menghadap jalan raya tanpa menyentuh tiang lampu atau trotoar
	NusantaraDistrictHelper.add_bus_shelter(d, "HalteDowntown", Vector3(14.0, 0, -39.0), -90.0, materials, "Halte Downtown", Color(0.98, 0.78, 0.16))
	NusantaraDistrictHelper.add_bus_shelter(d, "HalteCoastal", Vector3(-14.6, 0, 130.0), 90.0, materials, "Halte Pantai Garuda", Color(0.98, 0.78, 0.16))
	_build_citywide_bus_stops()

	# Penanda Roleplay luar gedung di pelataran pintu masuk (titik tugas utama ada di dalam ruangan!)
	NusantaraDistrictHelper.add_roleplay_marker(d, "RP_BankATM", Vector3(-36.0, 0.18, -36.5), "Info Bank / Masuk Gedung", "BANK NUSANTARA PUSAT", "Silakan masuk ke dalam lobi Bank Nusantara untuk bertransaksi di Teller, ATM, atau melihat Brankas!", Color(0.96, 0.62, 0.04), "OPEN_RP_BANK")
	NusantaraDistrictHelper.add_roleplay_marker(d, "RP_PoliceHQ", Vector3(-22.5, 0.10, 12.0), "Masuk Polres / Tugas Polisi", "POLRES NUSANTARA", "Masuk ke dalam gedung Polres untuk ganti seragam On Duty (Loker) dan ambil tugas Patroli, Tilang, atau Tangkap Kriminal!", Color(0.24, 0.58, 0.96), "DUTY_POLICE_TOGGLE")
	NusantaraDistrictHelper.add_roleplay_marker(d, "RP_Hospital", Vector3(21.5, 0.10, 12.0), "Info RS / Pulih HP", "RUMAH SAKIT NUSANTARA", "Masuk ke dalam RS Nusantara untuk Rawat IGD atau berganti seragam dinas Perawat!", Color(0.92, 0.24, 0.28), "HOSPITAL_HEAL")
	NusantaraDistrictHelper.add_roleplay_marker(d, "RP_TaxiStand", Vector3(-13.8, 0.10, -5.5), "Pangkalan Taksi & Toko", "PUSAT KOTA NUSANTARA", "Gunakan menu Roleplay untuk bekerja, belanja Toko/Armor, atau beli Kendaraan!", Color(0.06, 0.73, 0.51), "OPEN_RP_JOBS")

	streamer.register_chunk("DOWNTOWN", d, Vector3(0, 0, 0))

func _build_residential_district() -> void:
	var r := Node3D.new()
	r.name = "District_RESIDENTIAL"
	add_child(r)

	NusantaraDistrictHelper.add_solid_box(r, "ResRoadN", Vector3(-210, 0.038, -65), Vector3(140, 0.06, 11), materials.get_asphalt_road(), 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(r, "ResRoadS", Vector3(-210, 0.038, 25), Vector3(140, 0.06, 11), materials.get_asphalt_road(), 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(r, "ResRoadConnE", Vector3(-144, 0.026, -20), Vector3(10, 0.06, 101), materials.get_asphalt_road(), 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(r, "ResRoadConnW", Vector3(-275, 0.026, -20), Vector3(10, 0.06, 101), materials.get_asphalt_road(), 0.0, Vector3.ZERO, false)

	# Marka jalan lengkap & zebra cross untuk seluruh jalan perumahan
	var res_mark := NusantaraDistrictHelper.PropBatcher.new()
	NusantaraDistrictHelper.add_straight_road_markings(
		res_mark, Vector3(-210, 0, -65), 140.0, 11.0, true, materials,
		0.077, false, true, true, false, 3.6, 8.5,
		[Vector2(-280.0, -269.5), Vector2(-149.5, -138.5)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		res_mark, Vector3(-210, 0, 25), 140.0, 11.0, true, materials,
		0.077, false, true, true, false, 3.6, 8.5,
		[Vector2(-280.0, -269.5), Vector2(-149.5, -138.5)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		res_mark, Vector3(-144, 0, -20), 101.0, 10.0, false, materials,
		0.065, false, true, true, false, 3.6, 8.5,
		[Vector2(-70.5, -59.5), Vector2(-28.5, -11.5), Vector2(19.5, 30.5)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		res_mark, Vector3(-275, 0, -20), 101.0, 10.0, false, materials,
		0.065, false, true, true, false, 3.6, 8.5,
		[Vector2(-70.5, -59.5), Vector2(-28.5, -11.5), Vector2(19.5, 30.5)], 0.0
	)
	res_mark.flush(r, "BatchedResRoadMarkings")
	NusantaraDistrictHelper.add_crosswalk(r, "ResCrosswalk_NE", Vector3(-152.5, 0, -65.0), false, materials, 9.5, 0.080)
	NusantaraDistrictHelper.add_crosswalk(r, "ResCrosswalk_SE", Vector3(-152.5, 0, 25.0), false, materials, 9.5, 0.080)
	NusantaraDistrictHelper.add_crosswalk(r, "ResCrosswalk_EW", Vector3(-135.5, 0, -20.0), false, materials, 14.5, 0.080)

	var house_cols: Array = [Color(0.88, 0.85, 0.78), Color(0.82, 0.74, 0.62), Color(0.76, 0.82, 0.84), Color(0.90, 0.80, 0.72)]
	var roof_cols: Array = [Color(0.58, 0.24, 0.16), Color(0.28, 0.22, 0.18), Color(0.46, 0.22, 0.14)]

	for i in range(6):
		var hx: float = -260.0 + float(i) * 22.0
		var w_col_n: Color = house_cols[i % house_cols.size()]
		var r_col_n: Color = roof_cols[i % roof_cols.size()]
		var w_col_s: Color = house_cols[(i + 1) % house_cols.size()]
		var r_col_s: Color = roof_cols[(i + 1) % roof_cols.size()]
		NusantaraDistrictHelper.add_indonesian_house(r, "HouseN_%d" % i, Vector3(hx, 0, -82), w_col_n, r_col_n, materials, 1.0, i % 3, 0.0)
		NusantaraDistrictHelper.add_indonesian_house(r, "HouseS_%d" % i, Vector3(hx, 0, 42), w_col_s, r_col_s, materials, 1.1, (i + 1) % 3, 180.0)
		var tree_x := hx + 7.5
		if absf(tree_x + 144.0) < 8.0:
			tree_x = -154.0
		NusantaraDistrictHelper.add_tropical_tree(r, "ResTree_%d" % i, Vector3(tree_x, 0, -56), materials, false)

	NusantaraDistrictHelper.add_skyscraper(r, "ApartemenNusantara", Vector3(-165, 0, 2), Vector2(22, 16), 30.0, materials, Color(0.24, 0.34, 0.42), Color(0.82, 0.78, 0.72))
	NusantaraDistrictHelper.add_indonesian_house(r, "VillaKemang", Vector3(-240, 0, 2), Color(0.94, 0.92, 0.88), Color(0.48, 0.24, 0.16), materials, 1.55, 2, 0.0)
	NusantaraDistrictHelper.add_roleplay_marker(r, "RP_HouseDealer", Vector3(-224, 0, -6.5), "Beli Rumah & Garasi", "AGEN PROPERTI RESIDENSI", "Buka menu Properti di Roleplay untuk membeli Rumah / Villa pribadi Anda.", Color(0.96, 0.62, 0.04), "OPEN_RP_PROPERTY")
	NusantaraDistrictHelper.add_item_shop(r, "TokoResidensial", Vector3(-190.0, 0.0, -40.0), 0.0, "TOKO RESIDENSIAL", materials)
	# Bangunan pengisi lahan kosong Residential
	NusantaraDistrictHelper.add_landmark_filler(r, "Res_TamanAnak", Vector3(-208.0, 0.0, 7.0), 0.0, "taman", materials)
	NusantaraDistrictHelper.add_house_tiered(r, "Res_RumahTengah_1", Vector3(-225.0, 0.0, -41.0), 1, 180.0, materials, 5)
	NusantaraDistrictHelper.add_house_tiered(r, "Res_KafeTaman", Vector3(-250.0, 0.0, -42.0), 1, 180.0, materials, 6)
	NusantaraDistrictHelper.add_landmark_filler(r, "Res_WarungKopi", Vector3(-208.0, 0.0, -42.0), 180.0, "warung", materials)

	streamer.register_chunk("RESIDENTIAL", r, Vector3(-210, 0, -20))

func _build_industrial_district() -> void:
	var ind := Node3D.new()
	ind.name = "District_INDUSTRIAL"
	add_child(ind)

	# Halaman beton industri dipisah di Utara & Selatan HighwayEW agar jalan raya & marka tidak tertimbun
	NusantaraDistrictHelper.add_solid_box(ind, "IndYardNorth", Vector3(210, 0.02, -52), Vector3(135, 0.04, 41), materials.get_sidewalk(), 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(ind, "IndYardSouth", Vector3(210, 0.02, 32), Vector3(135, 0.04, 81), materials.get_sidewalk(), 0.0, Vector3.ZERO, false)

	NusantaraDistrictHelper.add_urban_building(ind, "FactoryMain", Vector3(185, 0, -54), Vector3(34, 12, 22), Color(0.36, 0.39, 0.42), materials, Color(0.92, 0.56, 0.12))
	NusantaraDistrictHelper.add_urban_building(ind, "WarehouseA", Vector3(235, 0, -54), Vector3(28, 10, 24), Color(0.45, 0.42, 0.36), materials, Color(0.06, 0.73, 0.51))
	NusantaraDistrictHelper.add_urban_building(ind, "BengkelBuilding", Vector3(172, 0, 14), Vector3(18, 7, 14), Color(0.68, 0.38, 0.18), materials, Color(0.95, 0.65, 0.14))

	# Tangki Silo Pabrik & Derek Pelabuhan (Harbor Crane)
	var silo_mat := materials.get_corrugated_metal(Color(0.64, 0.66, 0.68))
	for sx: float in [156.0, 163.0]:
		var silo := MeshInstance3D.new()
		silo.name = "SiloTank_%d" % int(sx)
		var cyl := CylinderMesh.new()
		cyl.top_radius = 2.6
		cyl.bottom_radius = 2.6
		cyl.height = 13.5
		cyl.radial_segments = 14
		silo.mesh = cyl
		silo.material_override = silo_mat
		silo.position = Vector3(sx, 6.75, -54.0)
		silo.visibility_range_end = 260.0
		ind.add_child(silo)

	NusantaraDistrictHelper.add_harbor_crane(ind, "HarborCrane_N", Vector3(248, 0, 22), materials)
	NusantaraDistrictHelper.add_harbor_crane(ind, "HarborCrane_S", Vector3(248, 0, 48), materials)

	var cont_cols: Array = [Color(0.72, 0.16, 0.16), Color(0.14, 0.38, 0.68), Color(0.16, 0.52, 0.32), Color(0.84, 0.58, 0.12)]
	for i in range(9):
		var cx := 204.0 + (i % 3) * 12.5
		var cz := 24.0 + floori(float(i) / 3.0) * 8.5
		var tier: int = 1 if (i % 2 == 0) else 2
		for t_i in range(tier):
			var c_col: Color = cont_cols[(i + t_i) % cont_cols.size()]
			var c_mat: StandardMaterial3D = materials.get_corrugated_metal(c_col)
			NusantaraDistrictHelper.add_solid_box(ind, "Container_%d_%d" % [i, t_i], Vector3(cx, 1.45 + float(t_i) * 2.8, cz), Vector3(9.5, 2.8, 3.2), c_mat)

	NusantaraDistrictHelper.add_roleplay_marker(ind, "RP_Mechanic", Vector3(172, 0.04, 24.5), "Tugas Mekanik", "BENGKEL INDUSTRI", "Ambil pekerjaan Mekanik (butuh persetujuan Admin) atau perbaiki kendaraan.", Color(0.95, 0.55, 0.12), "JOB_MECHANIC")
	NusantaraDistrictHelper.add_roleplay_marker(ind, "RP_Delivery", Vector3(235, 0.04, -36.5), "Side Job Pengangkut Sampah", "TPS PENGOLAHAN INDUSTRI", "Ambil side job Pengangkut Sampah (Upah Rp 70.000, jeda 3 menit setelah selesai).", Color(0.06, 0.73, 0.51), "JOB_GARBAGE")
	NusantaraDistrictHelper.add_item_shop(ind, "TokoIndustri", Vector3(162.0, 0.0, -39.5), 0.0, "TOKO INDUSTRI", materials)
	# Bangunan pengisi lahan kosong Kawasan Industri
	NusantaraDistrictHelper.add_urban_building(ind, "Ind_WarehouseB", Vector3(264.0, 0.0, -54.0), Vector3(20.0, 10.0, 20.0), Color(0.42, 0.40, 0.36), materials, Color(0.18, 0.56, 0.78))
	NusantaraDistrictHelper.add_urban_building(ind, "Ind_KantorLogistik", Vector3(265.0, 0.0, 32.0), Vector3(18.0, 11.0, 16.0), Color(0.58, 0.62, 0.66), materials, Color(0.92, 0.56, 0.14))
	NusantaraDistrictHelper.add_urban_building(ind, "Ind_GudangSelatan", Vector3(210.0, 0.0, 59.0), Vector3(28.0, 8.5, 14.0), Color(0.46, 0.42, 0.38), materials, Color(0.12, 0.64, 0.44))
	NusantaraDistrictHelper.add_urban_building(ind, "Ind_BengkelAlat", Vector3(171.0, 0.0, 50.0), Vector3(18.0, 8.0, 16.0), Color(0.58, 0.36, 0.22), materials, Color(0.92, 0.68, 0.14))
	NusantaraDistrictHelper.add_urban_building(ind, "Ind_PosKeamanan", Vector3(153.0, 0.0, 1.0), Vector3(8.0, 4.5, 8.0), Color(0.74, 0.76, 0.78), materials, Color(0.16, 0.48, 0.80))

	streamer.register_chunk("INDUSTRIAL", ind, Vector3(210, 0, -20))

func _build_coastal_district() -> void:
	var c := Node3D.new()
	c.name = "District_COASTAL"
	add_child(c)

	var sand_mat := materials.get_sand_beach()

	var slope_angle := rad_to_deg(atan2(8.0, 110.0))
	NusantaraDistrictHelper.add_solid_box(
		c,
		"SandyBeachSlope",
		Vector3(0, -4.5, 209.85),
		Vector3(840, 1.0, 110.0),
		sand_mat,
		0.0,
		Vector3(slope_angle, 0, 0),
		false
	)
	# Jalur pasir basah mengkilap di zona pasang-surut pantai
	var wet_sand_mat := materials.get_simple(Color(0.38, 0.33, 0.23), 0.24, 0.14)
	NusantaraDistrictHelper.add_mesh_only_box(
		c,
		"WetSandShoreStrip",
		Vector3(0, -0.34, 159.4),
		Vector3(840, 0.04, 4.2),
		wet_sand_mat,
		220.0,
		Vector3(slope_angle, 0, 0),
		false
	)
	NusantaraDistrictHelper.add_solid_box(c, "OceanFloor", Vector3(0, -8.5, 352), Vector3(840, 1.0, 178), sand_mat, 0.0, Vector3.ZERO, false)

	# Tanjung & Tebing Pesisir Alami di luar ujung Barat & Timur CoastalBoulevard (±220m)
	NusantaraTerrainBuilder.add_rolling_hill(c, "CoastalHeadland_W", Vector3(-278, -0.4, 166), Vector2(105, 78), 17.0, materials, 8111, true)
	NusantaraTerrainBuilder.add_rolling_hill(c, "CoastalHeadland_E", Vector3(278, -0.4, 166), Vector2(105, 78), 19.0, materials, 8223, true)

	var water_mesh := MeshInstance3D.new()
	water_mesh.name = "OceanSurface"
	var plane := PlaneMesh.new()
	plane.size = Vector2(840, 290)
	plane.subdivide_width = 20
	plane.subdivide_depth = 12
	water_mesh.mesh = plane
	_ocean_shader_mat = ShaderMaterial.new()
	_ocean_shader_mat.shader = OCEAN_SHADER
	_ocean_shader_mat.set_shader_parameter("shoreline_z", 159.66)
	_ocean_shader_mat.set_shader_parameter("water_quality", SettingsManager.get_water_quality())
	water_mesh.material_override = _ocean_shader_mat
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_mesh.visibility_range_end = 1150.0
	water_mesh.position = Vector3(0, WATER_LEVEL, 300)
	c.add_child(water_mesh)

	_active_water_volume = Area3D.new()
	_active_water_volume.name = "OceanWaterVolume"
	_active_water_volume.collision_layer = 8
	_active_water_volume.collision_mask = 0
	_active_water_volume.monitoring = true
	_active_water_volume.monitorable = true
	_active_water_volume.add_to_group("water_volume")
	_active_water_volume.set_meta("water_level", WATER_LEVEL)
	_active_water_volume.position = Vector3(0, -4.4, 300)
	var w_col := CollisionShape3D.new()
	var w_box := BoxShape3D.new()
	w_box.size = Vector3(840, 8.2, 285)
	w_col.shape = w_box
	_active_water_volume.add_child(w_col)
	c.add_child(_active_water_volume)

	# Dermaga Kayu & Ramp Penghubung mulus dari tepi CoastalBoulevard (tanpa memblokir aspal)
	var pier_wood := materials.get_simple(Color(0.45, 0.30, 0.17), 0.84)
	NusantaraDistrictHelper.add_solid_box(c, "PierRamp", Vector3(0, 0.18, 154.7), Vector3(6.5, 0.18, 4.0), pier_wood, 220.0, Vector3(-5.8, 0, 0), false)
	NusantaraDistrictHelper.add_solid_box(c, "PierDeck", Vector3(0, 0.35, 182.5), Vector3(6.5, 0.22, 52), pier_wood)
	for pz: int in [160, 172, 184, 196, 206]:
		NusantaraDistrictHelper.add_solid_box(c, "PierPilingL_%d" % pz, Vector3(-2.9, -1.2, float(pz)), Vector3(0.35, 3.8, 0.35), pier_wood, 150.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_solid_box(c, "PierPilingR_%d" % pz, Vector3(2.9, -1.2, float(pz)), Vector3(0.35, 3.8, 0.35), pier_wood, 150.0, Vector3.ZERO, false)

	NusantaraDistrictHelper.add_fishing_boat(c, "FishingBoat_East", Vector3(7.6, -0.30, 196), 8.0, materials)
	NusantaraDistrictHelper.add_fishing_boat(c, "FishingBoat_West", Vector3(-8.4, -0.30, 186), -12.0, materials)

	NusantaraDistrictHelper.add_skyscraper(c, "ResortPantaiGaruda", Vector3(-52, 0, 122), Vector2(26, 18), 30.0, materials, Color(0.22, 0.44, 0.50), Color(0.92, 0.88, 0.80))
	NusantaraDistrictHelper.add_indonesian_house(c, "RestoranLaut", Vector3(44, 0, 122), Color(0.90, 0.84, 0.72), Color(0.55, 0.26, 0.14), materials, 1.4, 0, 0.0)

	# Payung Pantai & Kursi Santai di zona pasir kering (di belakang aspal Boulevard)
	var umb_cols: Array = [Color(0.14, 0.54, 0.82), Color(0.92, 0.44, 0.14), Color(0.14, 0.66, 0.46)]
	for ui in range(5):
		var ux: float = -72.0 + float(ui) * 12.5
		var u_col_w: Color = umb_cols[ui % umb_cols.size()]
		NusantaraDistrictHelper.add_beach_umbrella_set(c, "BeachUmbrellaW_%d" % ui, Vector3(ux, -0.1, 157.0), u_col_w, materials)
	for ui in range(3):
		var ux: float = 24.0 + float(ui) * 14.0
		var u_col_e: Color = umb_cols[(ui + 1) % umb_cols.size()]
		NusantaraDistrictHelper.add_beach_umbrella_set(c, "BeachUmbrellaE_%d" % ui, Vector3(ux, -0.1, 157.0), u_col_e, materials)

	# Pohon Kelapa Pesisir berdiri di pasir pantai selatan Boulevard (z > 154, aman dari aspal)
	for px in range(-105, 110, 18):
		if absi(px) > 10:
			var p_scale: float = 0.88 + fmod(absf(float(px)) * 0.037, 0.34)
			var p_z := 155.0 + sin(float(px) * 0.06) * 0.7
			NusantaraDistrictHelper.add_tropical_tree(c, "Palm_%d" % px, Vector3(float(px), 0, p_z), materials, true, p_scale)

	# Gugusan Batu Karang Pantai (MultiMesh)
	var rock_batch := NusantaraDistrictHelper.PropBatcher.new()
	var rock_mesh := NusantaraTerrainBuilder.make_boulder_mesh(3301, 1.4)
	var rock_mat := materials.get_beach_rock_material()
	var rng := RandomNumberGenerator.new()
	rng.seed = 55201
	var rock_spots: Array = [
		Vector3(-92, -0.15, 158.5), Vector3(-118, -0.25, 161.2), Vector3(-156, -0.18, 159.4),
		Vector3(-192, -0.10, 156.8), Vector3(88, -0.15, 158.8), Vector3(122, -0.22, 161.5),
		Vector3(164, -0.15, 159.2), Vector3(198, -0.08, 156.5), Vector3(-44, -0.28, 161.8),
		Vector3(46, -0.28, 162.2),
	]
	for rs: Vector3 in rock_spots:
		for sub in range(3):
			var off := Vector3(rng.randf_range(-4.5, 4.5), rng.randf_range(-0.15, 0.25), rng.randf_range(-2.2, 2.2))
			var sc := rng.randf_range(0.65, 1.95)
			var rock_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc * 1.25, sc * 0.72, sc))
			rock_batch.add_instance("CoastalKarang", rock_mesh, rock_mat, Transform3D(rock_basis, rs + off), 220.0)
	rock_batch.flush(c, "BatchedCoastalRocks")

	NusantaraDistrictHelper.add_item_shop(c, "TokoPantai", Vector3(18.0, 0.0, 122.0), 0.0, "TOKO PANTAI GARUDA", materials)
	NusantaraDistrictHelper.add_roleplay_marker(c, "RP_BeachShop", Vector3(24, 0, 136.0), "Toko Perlengkapan Pantai", "WARUNG PESISIR", "Buka Toko Item untuk membeli Air Mineral, Makanan, Jerigen, Rokok, & Toolkit.", Color(0.06, 0.73, 0.51), "OPEN_ITEM_SHOP")

	streamer.register_chunk("COASTAL", c, Vector3(0, 0, 210))

func _build_countryside_district() -> void:
	var cs := Node3D.new()
	cs.name = "District_COUNTRYSIDE"
	add_child(cs)

	# Pegunungan Bertingkat mengapit koridor tol Utara (x = 0); sisi Timur digeser agar pelataran Terminal Bus (x=18..118, z=-340..-252) datar bebas bukit!
	NusantaraTerrainBuilder.add_mountain_range(cs, "MountainRange_West", Vector3(-245, -0.5, -355), Vector2(170, 140), 52.0, materials, 3011, 2200.0)
	NusantaraTerrainBuilder.add_mountain_range(cs, "MountainRange_East", Vector3(245, -0.5, -355), Vector2(170, 140), 52.0, materials, 4099, 2200.0)
	NusantaraTerrainBuilder.add_mountain_range(cs, "MountainRange_PassW", Vector3(-245, -0.5, -460), Vector2(200, 145), 72.0, materials, 5187, 2400.0)
	NusantaraTerrainBuilder.add_mountain_range(cs, "MountainRange_PassE", Vector3(245, -0.5, -460), Vector2(200, 145), 72.0, materials, 5299, 2400.0)

	NusantaraTerrainBuilder.add_rolling_hill(cs, "Foothill_W", Vector3(-186, -0.3, -272), Vector2(64, 48), 10.5, materials, 6101)
	NusantaraTerrainBuilder.add_rolling_hill(cs, "Foothill_E", Vector3(186, -0.3, -272), Vector2(64, 48), 10.5, materials, 6209)
	NusantaraTerrainBuilder.add_rolling_hill(cs, "ValleyKnoll_W", Vector3(-182, -0.3, -342), Vector2(58, 44), 11.5, materials, 6317)
	NusantaraTerrainBuilder.add_rolling_hill(cs, "ValleyKnoll_E", Vector3(182, -0.3, -342), Vector2(58, 44), 11.5, materials, 6421)

	# Jalur Tanah & Kerikil Pedesaan bercabang dari HighwayNS
	var dirt_mat := materials.get_dirt_trail_material()
	NusantaraDistrictHelper.add_solid_box(cs, "VillageDirtRoadEW", Vector3(0, 0.021, -214), Vector3(136, 0.05, 7.2), dirt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(cs, "FoothillTrailW", Vector3(-68, 0.021, -238), Vector3(6.2, 0.05, 48), dirt_mat, 220.0, Vector3(0, 14, 0), false)
	NusantaraDistrictHelper.add_solid_box(cs, "FoothillTrailE", Vector3(68, 0.021, -238), Vector3(6.2, 0.05, 48), dirt_mat, 220.0, Vector3(0, -14, 0), false)

	# Rumah Pedesaan Nusantara & Hutan Tropis Rindang Multiskala
	var house_xs: Array[float] = []
	for i in range(4):
		var vx := -56.0 + float(i) * 36.0
		if absf(vx) < 12.0:
			vx += 18.0
		house_xs.append(vx)
		NusantaraDistrictHelper.add_indonesian_house(cs, "VillageHouse_%d" % i, Vector3(vx, 0, -228), Color(0.74, 0.68, 0.56), Color(0.42, 0.22, 0.14), materials, 0.96, i % 3, 0.0)

	var forest_rng := RandomNumberGenerator.new()
	forest_rng.seed = 90421
	var grove_zones := [
		Vector3(-48, 0, -188), Vector3(-76, 0, -196), Vector3(-28, 0, -252), Vector3(-48, 0, -256),
		Vector3(44, 0, -186), Vector3(78, 0, -195), Vector3(134, 0, -264), Vector3(138, 0, -292),
		Vector3(-96, 0, -206), Vector3(98, 0, -206), Vector3(-24, 0, -172), Vector3(24, 0, -172),
	]
	for gi in range(grove_zones.size()):
		var gpos: Vector3 = grove_zones[gi]
		for ti in range(2):
			var tx := gpos.x + forest_rng.randf_range(-7.0, 7.0)
			var tz := gpos.z + forest_rng.randf_range(-7.0, 7.0)
			if absf(tx) < 13.5 or (absf(tz + 214.0) < 7.0 and absf(tx) < 72.0):
				continue
			if tx > 8.0 and tx < 126.0 and tz < -246.0 and tz > -348.0:
				continue
			if tx < -8.0 and tx > -106.0 and tz < -252.0 and tz > -344.0:
				continue
			var hits_house := false
			for hx_v: float in house_xs:
				if absf(tx - hx_v) < 8.5 and absf(tz + 228.0) < 10.0:
					hits_house = true
					break
			if hits_house:
				continue
			var t_scale := forest_rng.randf_range(0.86, 1.38)
			NusantaraDistrictHelper.add_tropical_tree(cs, "ForestTree_%d_%d" % [gi, ti], Vector3(tx, 0, tz), materials, false, t_scale)

	# Batu Gunung, Pagar Kayu Trail, & Rumpun Rumput Bergoyang (MultiMesh Tanpa Shadow)
	var nat_batch := NusantaraDistrictHelper.PropBatcher.new()
	var boulder_m := NusantaraTerrainBuilder.make_boulder_mesh(7411, 1.15)
	var boulder_mat := materials.get_beach_rock_material()
	var wood_mat := materials.get_simple(Color(0.36, 0.24, 0.14), 0.86)
	var fence_post := CylinderMesh.new()
	fence_post.top_radius = 0.08
	fence_post.bottom_radius = 0.10
	fence_post.height = 1.15
	fence_post.radial_segments = 6

	for fx in range(-62, 66, 8):
		if absi(fx) > 12:
			nat_batch.add_instance("TrailPosts", fence_post, wood_mat, Transform3D(Basis.IDENTITY, Vector3(fx, 0.56, -209.6)), 145.0)
			nat_batch.add_instance("TrailPosts", fence_post, wood_mat, Transform3D(Basis.IDENTITY, Vector3(fx, 0.56, -218.4)), 145.0)

	for _bi in range(24):
		var bx := forest_rng.randf_range(-135.0, 135.0)
		if absf(bx) < 14.0:
			continue
		var bz := forest_rng.randf_range(-272.0, -172.0)
		if absf(bz + 214.0) < 6.5 and absf(bx) < 72.0:
			continue
		if bx > 8.0 and bx < 126.0 and bz < -246.0 and bz > -348.0:
			continue
		var rock_in_house := false
		for hx_b: float in house_xs:
			if absf(bx - hx_b) < 8.5 and absf(bz + 228.0) < 10.0:
				rock_in_house = true
				break
		if rock_in_house:
			continue
		var bsc := forest_rng.randf_range(0.60, 1.85)
		var bb := Basis(Vector3.UP, forest_rng.randf_range(0.0, TAU)).scaled(Vector3(bsc * 1.15, bsc * 0.78, bsc))
		nat_batch.add_instance("ForestBoulders", boulder_m, boulder_mat, Transform3D(bb, Vector3(bx, -0.1, bz)), 190.0)

	var grass_m := NusantaraTerrainBuilder.make_cross_grass_mesh(0.95, 0.72)
	var grass_mat := materials.get_grass_tuft_material()
	for _gi in range(220):
		var gx := forest_rng.randf_range(-128.0, 128.0)
		var gz := forest_rng.randf_range(-268.0, -158.0)
		if absf(gx) < 12.2 or absf(gz + 214.0) < 4.5:
			continue
		if gx > 8.0 and gx < 126.0 and gz < -246.0 and gz > -348.0:
			continue
		if gx < -8.0 and gx > -106.0 and gz < -252.0 and gz > -344.0:
			continue
		var gsc := forest_rng.randf_range(0.75, 1.45)
		var gb := Basis(Vector3.UP, forest_rng.randf_range(0.0, TAU)).scaled(Vector3(gsc, gsc * forest_rng.randf_range(0.85, 1.25), gsc))
		nat_batch.add_instance("CountrysideGrassTufts", grass_m, grass_mat, Transform3D(gb, Vector3(gx, 0.0, gz)), 85.0, false)

	for cz in range(-140, 80, 7):
		for cx_side: float in [-120.0, -104.0, 104.0, 120.0]:
			var off_x := forest_rng.randf_range(-1.8, 1.8)
			var gsc := forest_rng.randf_range(0.8, 1.35)
			var gb := Basis(Vector3.UP, forest_rng.randf_range(0.0, TAU)).scaled(Vector3(gsc, gsc, gsc))
			nat_batch.add_instance("CanalBankGrass", grass_m, grass_mat, Transform3D(gb, Vector3(cx_side + off_x, 0.0, float(cz))), 80.0, false)

	nat_batch.flush(cs, "BatchedNatureProps")
	var batch_root: Node = cs.get_node_or_null("BatchedNatureProps")
	if batch_root != null:
		for ch: Node in batch_root.get_children():
			if ch is MultiMeshInstance3D and String(ch.name).contains("Grass"):
				_grass_batches.append(ch as MultiMeshInstance3D)

	NusantaraDistrictHelper.add_item_shop(cs, "TokoDesa", Vector3(26.0, 0.0, -198.0), 180.0, "TOKO PEDESAAN", materials)
	NusantaraDistrictHelper.add_bus_terminal(cs, materials)
	NusantaraDistrictHelper.add_sweeper_depot(cs, materials)
	NusantaraDistrictHelper.add_roleplay_marker(cs, "RP_VillageInfo", Vector3(-15.5, 0, -206.0), "Info Desa Nusantara", "DESA PEDESAAN", "Nikmati jalur pegunungan & hutan tropis! Gunakan SUV atau Motor untuk menjelajah.", Color(0.16, 0.74, 0.38), "")

	streamer.register_chunk("COUNTRYSIDE", cs, Vector3(0, 0, -240))

func _build_citywide_bus_stops() -> void:
	var stops_root := Node3D.new()
	stops_root.name = "CitywideBusStops"
	add_child(stops_root)

	# HalteDowntown & HalteCoastal sudah dibuat di District_DOWNTOWN
	var skip_ids: Array[String] = ["halte_downtown", "halte_pantai"]
	for r_data: Dictionary in NusantaraMapData.BUS_ROUTES:
		var accent_col: Color = r_data["color"] as Color
		var stops: Array = r_data["stops"] as Array
		for s_var: Variant in stops:
			var sd := s_var as Dictionary
			var sid := str(sd["id"])
			if skip_ids.has(sid):
				continue
			var pos: Vector3 = sd["pos"] as Vector3
			var lbl := str(sd["label"])
			var rot_deg := 0.0
			if absf(pos.x) > 2000.0:
				rot_deg = -90.0 if pos.x > -2800.0 and pos.x < 0.0 else 90.0
				if pos.x > 2700.0:
					rot_deg = 90.0 if pos.x < 2800.0 else -90.0
			elif absf(pos.x) < 20.0:
				rot_deg = -90.0 if pos.x > 0.0 else 90.0
			elif pos.z > 120.0:
				# Di utara CoastalBoulevard (z=146): hadap ke selatan (+Z) menuju jalan
				rot_deg = 0.0
			elif absf(pos.z + 34.0) < 4.0:
				rot_deg = 0.0
			elif pos.z < -40.0:
				# Di selatan ResRoadN (z=-65): hadap ke utara (-Z) menuju jalan
				rot_deg = 180.0
			else:
				rot_deg = 180.0
			var sh_holder := Node3D.new()
			sh_holder.name = "ShelterWrap_" + sid
			stops_root.add_child(sh_holder)
			NusantaraDistrictHelper.add_bus_shelter(sh_holder, "Shelter_" + sid, pos, rot_deg, materials, lbl, accent_col)
			if streamer != null:
				streamer.register_chunk("SHELTER_" + sid, sh_holder, pos, 210.0, 280.0, false)

func _build_world_vehicles() -> void:
	var garage := Node3D.new()
	garage.name = "WorldVehicles"
	add_child(garage)

	NusantaraDistrictHelper.add_vehicle_dealer(self, "DealerKendaraanNusantara", Vector3(204.0, 0.0, -80.5), 0.0, materials)

	# Hanya kendaraan resmi yang dipertahankan: Polisi (2), Ambulan RS (1), & Dealer Sedan (1)
	# Dealer_Sports (sports.glb 20 MB) dimuat deferred agar masuk ke dunia virtual cepat & anti-freeze di Android.
	var spawns: Array = [
		{"name": "PoliceCruiser_0", "type": NusantaraVehicleSpecs.VehicleType.SEDAN, "pos": Vector3(-20.5, 0.36, 4.0), "yaw": 0.0, "role": "police"},
		{"name": "PoliceCruiser_1", "type": NusantaraVehicleSpecs.VehicleType.SUV, "pos": Vector3(-20.5, 0.36, 20.0), "yaw": 180.0, "role": "police"},
		{"name": "Ambulance_RS", "type": NusantaraVehicleSpecs.VehicleType.MPV, "pos": Vector3(19.0, 0.36, 20.5), "yaw": 180.0, "role": "ambulance"},
		{"name": "Dealer_Sedan", "type": NusantaraVehicleSpecs.VehicleType.SEDAN, "pos": Vector3(199.0, 0.36, -77.5), "yaw": 0.0, "role": "dealer"},
	]

	for i in range(spawns.size()):
		var s: Dictionary = spawns[i]
		var role := str(s["role"])
		var veh: NusantaraVehicle = VEHICLE_SCENE.instantiate() as NusantaraVehicle
		veh.name = str(s["name"])
		var v_type_id: int = int(s["type"])
		veh.vehicle_type = v_type_id as NusantaraVehicleSpecs.VehicleType
		if role == "police":
			veh.custom_color = Color(0.08, 0.14, 0.28)
		elif role == "ambulance":
			veh.custom_color = Color(0.95, 0.96, 0.98)
		elif role == "dealer":
			veh.custom_color = Color(0.14, 0.38, 0.68)
		veh.position = s["pos"]
		veh.rotation_degrees = Vector3(0, float(s["yaw"]), 0)
		veh.is_locked = true
		veh.owner_id = ""
		if role == "dealer":
			veh.set_meta("is_dealer_display", true)
		garage.add_child(veh)
		veh.set_locked(true)
		if role == "police":
			_attach_police_lightbar(veh, v_type_id)
		elif role == "ambulance":
			_attach_ambulance_lightbar(veh, v_type_id)

	call_deferred("_spawn_dealer_sports_deferred", garage)

	# 9 Unit Bus Dinas di Terminal Bus Utama Nusantara (3 Halte Terminal × 3 Bus)
	var stall_offsets: Array[float] = [-5.2, 0.0, 5.2]
	for r_data: Dictionary in NusantaraMapData.BUS_ROUTES:
		var bay_num: int = int(r_data["bay"])
		var rid: String = str(r_data["id"])
		var bay_center: Vector3 = r_data["bay_center"] as Vector3
		var bus_col: Color = r_data["color"] as Color
		for si in range(stall_offsets.size()):
			var b_pos := Vector3(bay_center.x, 0.52, bay_center.z + stall_offsets[si])
			var bus_veh: NusantaraVehicle = VEHICLE_SCENE.instantiate() as NusantaraVehicle
			bus_veh.name = "TerminalBus_B%d_%d" % [bay_num, si]
			bus_veh.vehicle_type = NusantaraVehicleSpecs.VehicleType.BUS
			bus_veh.custom_color = bus_col
			bus_veh.plate_number = "TB %d0%d NR" % [bay_num, si + 1]
			bus_veh.position = b_pos
			bus_veh.rotation_degrees = Vector3(0.0, -90.0, 0.0)
			bus_veh.is_locked = false
			bus_veh.owner_id = ""
			bus_veh.is_terminal_bus = true
			bus_veh.bus_route_id = rid
			bus_veh.bus_bay_num = bay_num
			garage.add_child(bus_veh)
			bus_veh.register_terminal_home(b_pos, -90.0, rid, bay_num)

	# 9 Unit Kendaraan Sweeper Dinas di Depo Sweeper Utama (3 Jalur × 3 Sweeper)
	var sw_offsets: Array[float] = [-4.6, 0.0, 4.6]
	for r_data: Dictionary in NusantaraMapData.SWEEPER_ROUTES:
		var bay_num: int = int(r_data["bay"])
		var rid: String = str(r_data["id"])
		var bay_center: Vector3 = r_data["bay_center"] as Vector3
		var sw_col: Color = r_data["color"] as Color
		for si in range(sw_offsets.size()):
			var s_pos := Vector3(bay_center.x, 0.52, bay_center.z + sw_offsets[si])
			var sw_veh: NusantaraVehicle = VEHICLE_SCENE.instantiate() as NusantaraVehicle
			sw_veh.name = "DepotSweeper_B%d_%d" % [bay_num, si]
			sw_veh.vehicle_type = NusantaraVehicleSpecs.VehicleType.PICKUP
			sw_veh.custom_color = sw_col
			sw_veh.plate_number = "SW %d0%d NR" % [bay_num, si + 1]
			sw_veh.position = s_pos
			sw_veh.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			sw_veh.is_locked = false
			sw_veh.owner_id = ""
			sw_veh.is_depot_sweeper = true
			sw_veh.sweeper_route_id = rid
			sw_veh.sweeper_bay_num = bay_num
			garage.add_child(sw_veh)
			sw_veh.register_sweeper_home(s_pos, 90.0, rid, bay_num)
			_attach_sweeper_equipment(sw_veh, NusantaraVehicleSpecs.VehicleType.PICKUP)

func _attach_sweeper_equipment(veh: NusantaraVehicle, v_type_id: int) -> void:
	var sp := NusantaraVehicleSpecs.get_spec(v_type_id)
	var roof_y := float(sp["ground_clearance"]) + float(sp["hood_height"]) + float(sp["cabin_height"]) + 0.08
	var cab_z := float(sp["cabin_z_offset"])
	var front_z := float(sp["body_length"]) * 0.50 + 0.34
	var root := Node3D.new()
	root.name = "SweeperEquipment"
	veh.add_child(root)

	# Lampu rotator kuning/oranye di atap kabin
	var amber_mat := StandardMaterial3D.new()
	amber_mat.albedo_color = Color(1.0, 0.70, 0.12)
	amber_mat.emission_enabled = true
	amber_mat.emission = Color(1.0, 0.68, 0.10)
	amber_mat.emission_energy_multiplier = 2.6
	var beacon := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.14
	bcyl.bottom_radius = 0.17
	bcyl.height = 0.16
	beacon.mesh = bcyl
	beacon.material_override = amber_mat
	beacon.position = Vector3(0.0, roof_y, cab_z)
	root.add_child(beacon)

	# Sikat penyapu jalan ganda di bagian depan bumper
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.18, 0.22, 0.24)
	frame_mat.metallic = 0.65
	frame_mat.roughness = 0.45
	var arm := MeshInstance3D.new()
	var abox := BoxMesh.new()
	abox.size = Vector3(1.56, 0.12, 0.36)
	arm.mesh = abox
	arm.material_override = frame_mat
	arm.position = Vector3(0.0, 0.34, front_z - 0.14)
	root.add_child(arm)

	var bristle_mat := StandardMaterial3D.new()
	bristle_mat.albedo_color = Color(0.95, 0.78, 0.18)
	bristle_mat.roughness = 0.88
	for bx: float in [-0.62, 0.62]:
		var brush := MeshInstance3D.new()
		var br_cyl := CylinderMesh.new()
		br_cyl.top_radius = 0.34
		br_cyl.bottom_radius = 0.36
		br_cyl.height = 0.16
		brush.mesh = br_cyl
		brush.material_override = bristle_mat
		brush.position = Vector3(bx, 0.16, front_z)
		root.add_child(brush)

func _attach_police_lightbar(veh: NusantaraVehicle, v_type_id: int) -> void:
	var sp := NusantaraVehicleSpecs.get_spec(v_type_id)
	var roof_y := float(sp["ground_clearance"]) + float(sp["hood_height"]) + float(sp["cabin_height"]) + 0.06
	var cab_z := float(sp["cabin_z_offset"])
	var bar_root := Node3D.new()
	bar_root.name = "PoliceLightbar"
	bar_root.position = Vector3(0.0, roof_y, cab_z)
	veh.add_child(bar_root)

	var base_m := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.06, 0.06, 0.24)
	base_m.mesh = bm
	var dark_m := StandardMaterial3D.new(); dark_m.albedo_color = Color(0.10, 0.11, 0.14); dark_m.roughness = 0.35
	base_m.material_override = dark_m
	bar_root.add_child(base_m)

	var blue_m := MeshInstance3D.new()
	var bl_box := BoxMesh.new(); bl_box.size = Vector3(0.46, 0.09, 0.22)
	blue_m.mesh = bl_box; blue_m.position = Vector3(-0.28, 0.02, 0.0)
	var bm_mat := StandardMaterial3D.new()
	bm_mat.albedo_color = Color(0.12, 0.54, 1.0); bm_mat.emission_enabled = true
	bm_mat.emission = Color(0.18, 0.58, 1.0); bm_mat.emission_energy_multiplier = 2.4
	blue_m.material_override = bm_mat
	bar_root.add_child(blue_m)

	var red_m := MeshInstance3D.new()
	red_m.mesh = bl_box; red_m.position = Vector3(0.28, 0.02, 0.0)
	var rm_mat := StandardMaterial3D.new()
	rm_mat.albedo_color = Color(0.96, 0.16, 0.18); rm_mat.emission_enabled = true
	rm_mat.emission = Color(1.0, 0.20, 0.22); rm_mat.emission_energy_multiplier = 2.4
	red_m.material_override = rm_mat
	bar_root.add_child(red_m)

func _attach_ambulance_lightbar(veh: NusantaraVehicle, v_type_id: int) -> void:
	var sp := NusantaraVehicleSpecs.get_spec(v_type_id)
	var roof_y := float(sp["ground_clearance"]) + float(sp["hood_height"]) + float(sp["cabin_height"]) + 0.06
	var cab_z := float(sp["cabin_z_offset"])
	var bar_root := Node3D.new()
	bar_root.name = "AmbulanceLightbar"
	bar_root.position = Vector3(0.0, roof_y, cab_z)
	veh.add_child(bar_root)

	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.96, 0.14, 0.16)
	red_mat.emission_enabled = true
	red_mat.emission = Color(1.0, 0.18, 0.20)
	red_mat.emission_energy_multiplier = 2.2
	var bar_m := MeshInstance3D.new()
	var bx := BoxMesh.new(); bx.size = Vector3(0.92, 0.08, 0.20)
	bar_m.mesh = bx
	bar_m.material_override = red_mat
	bar_root.add_child(bar_m)

	var cross_h := MeshInstance3D.new()
	var ch_bx := BoxMesh.new(); ch_bx.size = Vector3(0.55, 0.16, 0.04)
	cross_h.mesh = ch_bx
	cross_h.position = Vector3(0.0, -0.45, -float(sp["body_length"]) * 0.5 - 0.02)
	cross_h.material_override = red_mat
	veh.add_child(cross_h)

	var cross_v := MeshInstance3D.new()
	var cv_bx := BoxMesh.new(); cv_bx.size = Vector3(0.16, 0.55, 0.04)
	cross_v.mesh = cv_bx
	cross_v.position = Vector3(0.0, -0.45, -float(sp["body_length"]) * 0.5 - 0.02)
	cross_v.material_override = red_mat
	veh.add_child(cross_v)

func _spawn_dealer_sports_deferred(garage: Node3D) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or garage == null or not is_instance_valid(garage):
		return
	var veh: NusantaraVehicle = VEHICLE_SCENE.instantiate() as NusantaraVehicle
	veh.name = "Dealer_Sports"
	veh.vehicle_type = NusantaraVehicleSpecs.VehicleType.SPORTS
	veh.custom_color = Color(0.78, 0.12, 0.14)
	veh.position = Vector3(209.0, 0.36, -77.5)
	veh.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	veh.is_locked = true
	veh.owner_id = ""
	veh.set_meta("is_dealer_display", true)
	garage.add_child(veh)
	veh.set_locked(true)
	var rt := get_node_or_null("WorldRuntime")
	if rt != null and rt.has_method("_connect_vehicle_signals"):
		rt.call("_connect_vehicle_signals", veh)
