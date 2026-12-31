class_name NusantaraWorldRegions
extends RefCounted

## Pembangun Ekspansi Dunia Terbuka 10.000 x 10.000 m untuk NUSANTARA LIFE RP (Native Godot 4.3).
## Berisi:
## - 3 Bioma Utama: Kota Besar (Tengah), Hutan Rimba / Desa Rimba (Barat), Gurun / Kota Oasis (Timur)
## - Pegunungan Nusantara (Utara z < -1400) lengkap dengan Puncak Salju, Air Terjun, & Gardu Pandang
## - Pegunungan Dalam Kota (6 puncak hijau di sabuk hijau luar Kota Besar)
## - Jaringan Jalan Raya 9,8 km, Outer Ring Road, Danau Rimba, & Oasis Lagoon
## - Fasilitas Kota Kecil Walk-In: Rumah Sakit (RS), Restoran (RESTO_EAT), & SPBU (GAS_REFUEL)
## Seluruh properti berulang menggunakan MultiMeshInstance3D (PropBatcher) tanpa shadow demi FPS Android.

const WORLD_HALF := 5000.0
const SPBU_SPOTS: Array[Vector3] = [
	Vector3(52.0, 0.0, -112.0),     # SPBU Kota Besar
	Vector3(-2852.0, 0.0, 46.0),    # SPBU Desa Rimba
	Vector3(2852.0, 0.0, 46.0),     # SPBU Kota Oasis
]

const INSURANCE_DEPOTS: Dictionary = {
	"hutan": {
		"name": "Asuransi Kota Hutan",
		"office_pos": Vector3(-2854.0, 0.0, 76.0),
		"spawn_pos": Vector3(-2828.0, 0.65, 76.0),
		"spawn_yaw_deg": 90.0,
	},
	"gurun": {
		"name": "Asuransi Kota Gurun",
		"office_pos": Vector3(2854.0, 0.0, 76.0),
		"spawn_pos": Vector3(2828.0, 0.65, 76.0),
		"spawn_yaw_deg": -90.0,
	},
}

const GARKOT_LOTS: Dictionary = {
	"pusat": {
		"name": "Garkot Kota Besar",
		"center": Vector3(-28.0, 0.0, -132.0),
		"min_x": -44.0,
		"max_x": -12.0,
		"min_z": -145.0,
		"max_z": -119.0,
		"spawn_yaw_deg": 90.0,
	},
	"hutan": {
		"name": "Garkot Kota Hutan",
		"center": Vector3(-2768.0, 0.0, 76.0),
		"min_x": -2780.0,
		"max_x": -2756.0,
		"min_z": 66.0,
		"max_z": 86.0,
		"spawn_yaw_deg": -90.0,
	},
	"gurun": {
		"name": "Garkot Kota Gurun",
		"center": Vector3(2768.0, 0.0, 76.0),
		"min_x": 2756.0,
		"max_x": 2780.0,
		"min_z": 66.0,
		"max_z": 86.0,
		"spawn_yaw_deg": 90.0,
	},
}

static func find_garkot_at(world_pos: Vector3) -> String:
	for k: Variant in GARKOT_LOTS.keys():
		var info: Dictionary = GARKOT_LOTS[k]
		if world_pos.x >= float(info["min_x"]) and world_pos.x <= float(info["max_x"]) and world_pos.z >= float(info["min_z"]) and world_pos.z <= float(info["max_z"]) and absf(world_pos.y) < 4.5:
			return str(k)
	return ""

static func build_all(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> Array[Vector3]:
	_build_base_terrain_and_highways(world, mats)
	_build_kota_besar_extras(world, streamer, mats)
	_build_desa_rimba(world, streamer, mats)
	_build_kota_oasis(world, streamer, mats)
	_build_pegunungan_dalam_kota(world, streamer, mats)
	_build_pegunungan_nusantara(world, streamer, mats)
	return SPBU_SPOTS.duplicate()

static func _make_label_3d(parent: Node3D, l_name: String, pos: Vector3, text: String, col: Color, pixel_sz: float = 0.045, rot_y_deg: float = 0.0) -> void:
	var lbl := Label3D.new()
	lbl.name = l_name
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	lbl.modulate = col
	lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.9)
	lbl.outline_size = 6
	lbl.font_size = 44
	lbl.pixel_size = pixel_sz
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.visibility_range_end = 260.0
	parent.add_child(lbl)

static func _make_ground_label_3d(parent: Node3D, l_name: String, pos: Vector3, text: String, col: Color, pixel_sz: float = 0.028, rot_y_deg: float = 0.0) -> void:
	var lbl := Label3D.new()
	lbl.name = l_name
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = Vector3(-90.0, rot_y_deg, 0.0)
	lbl.modulate = col
	lbl.outline_modulate = Color(0.04, 0.05, 0.07, 0.92)
	lbl.outline_size = 6
	lbl.font_size = 44
	lbl.pixel_size = pixel_sz
	lbl.double_sided = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.visibility_range_end = 160.0
	parent.add_child(lbl)

static func _add_cone_peak(
	parent: Node3D,
	p_name: String,
	pos: Vector3,
	radius: float,
	height: float,
	rock_mat: Material,
	cap_mat: Material,
	cap_ratio: float = 0.34,
	lod_end: float = 3400.0
) -> void:
	var root := Node3D.new()
	root.name = p_name
	root.position = pos
	parent.add_child(root)

	var body_mi := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = maxf(radius * 0.14, 4.0)
	body_mesh.bottom_radius = radius
	body_mesh.height = height
	body_mesh.radial_segments = 11
	body_mi.mesh = body_mesh
	body_mi.material_override = rock_mat
	body_mi.position = Vector3(0.0, height * 0.5 - 1.5, 0.0)
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_mi.visibility_range_end = lod_end
	root.add_child(body_mi)

	if cap_ratio > 0.02:
		var cap_h: float = height * cap_ratio
		var cap_mi := MeshInstance3D.new()
		var cap_mesh := CylinderMesh.new()
		cap_mesh.top_radius = maxf(radius * 0.06, 2.0)
		cap_mesh.bottom_radius = radius * (cap_ratio + 0.12)
		cap_mesh.height = cap_h
		cap_mesh.radial_segments = 11
		cap_mi.mesh = cap_mesh
		cap_mi.material_override = cap_mat
		cap_mi.position = Vector3(0.0, height - cap_h * 0.5 - 1.2, 0.0)
		cap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap_mi.visibility_range_end = lod_end
		root.add_child(cap_mi)

static func _add_sit_bench(parent: Node3D, s_name: String, local_pos: Vector3, rot_y_deg: float, bench_mat: Material, leg_mat: Material) -> void:
	NusantaraDistrictHelper.add_solid_box(parent, s_name + "_Seat", local_pos + Vector3(0.0, 0.44, 0.0), Vector3(2.2, 0.09, 0.56), bench_mat, 140.0, Vector3(0.0, rot_y_deg, 0.0))
	NusantaraDistrictHelper.add_mesh_only_box(parent, s_name + "_Legs", local_pos + Vector3(0.0, 0.22, 0.0), Vector3(1.9, 0.44, 0.40), leg_mat, 120.0, Vector3(0.0, rot_y_deg, 0.0), false)
	var sit := InteractableObject.new()
	sit.name = s_name + "_Interact"
	sit.interact_type = InteractableObject.InteractType.SIT_BENCH
	sit.prompt_label = "Duduk Santai"
	sit.position = local_pos
	sit.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.45
	cs.shape = sph
	sit.add_child(cs)
	parent.add_child(sit)

static func _build_restaurant(
	parent: Node3D,
	r_name: String,
	base_pos: Vector3,
	rot_y_deg: float,
	label_title: String,
	mats: NusantaraPBRMaterials,
	accent_col: Color = Color(0.92, 0.44, 0.14)
) -> void:
	var root := Node3D.new()
	root.name = r_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var w: float = 16.0
	var h: float = 4.6
	var d: float = 13.0
	var floor_mat := mats.get_simple(Color(0.86, 0.80, 0.70), 0.42, 0.08)
	var wall_mat := mats.get_building_concrete(Color(0.92, 0.88, 0.80))
	var wood_mat := mats.get_teak_wood(Color(0.72, 0.50, 0.30))
	var accent_mat := mats.get_simple(accent_col, 0.38, 0.15)
	var dark_mat := mats.get_simple(Color(0.18, 0.18, 0.20), 0.55, 0.45)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.68, 0.84, 0.90, 0.28)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.08
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var sign_glow := StandardMaterial3D.new()
	sign_glow.albedo_color = accent_col
	sign_glow.emission_enabled = true
	sign_glow.emission = accent_col
	sign_glow.emission_energy_multiplier = 1.65

	# Lantai + Atap + Ramp masuk
	NusantaraDistrictHelper.add_solid_box(root, "Floor", Vector3(0.0, 0.11, 0.0), Vector3(w, 0.22, d), floor_mat, 260.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "EntryRamp", Vector3(0.0, 0.07, d * 0.5 + 0.9), Vector3(5.4, 0.16, 1.8), floor_mat, 180.0, Vector3(2.8, 0.0, 0.0), false)
	NusantaraDistrictHelper.add_solid_box(root, "Roof", Vector3(0.0, h + 0.2, 0.0), Vector3(w + 0.8, 0.4, d + 0.8), wood_mat, 320.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofAwning", Vector3(0.0, 3.55, d * 0.5 + 1.4), Vector3(w - 1.2, 0.22, 2.8), accent_mat, 260.0, Vector3(8.0, 0.0, 0.0), false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "SignBar", Vector3(0.0, 4.35, d * 0.5 + 0.22), Vector3(9.4, 0.72, 0.22), sign_glow, 280.0, Vector3.ZERO, false)
	_make_label_3d(root, "SignLabel", Vector3(0.0, 4.35, d * 0.5 + 0.42), label_title, Color(1.0, 0.98, 0.92), 0.025, 0.0)

	# Dinding belakang & samping berjendela besar
	NusantaraDistrictHelper.add_solid_box(root, "BackWall", Vector3(0.0, h * 0.5, -d * 0.5 + 0.2), Vector3(w, h, 0.4), wall_mat, 260.0)
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * (w * 0.5 - 0.2)
		NusantaraDistrictHelper.add_solid_box(root, "SideLow_%d" % int(sx), Vector3(px, 0.7, 0.0), Vector3(0.36, 1.4, d), wall_mat, 240.0)
		NusantaraDistrictHelper.add_solid_box(root, "SideHigh_%d" % int(sx), Vector3(px, h - 0.55, 0.0), Vector3(0.36, 1.1, d), wall_mat, 240.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "SideGlass_%d" % int(sx), Vector3(px, 2.3, 0.0), Vector3(0.08, 2.2, d - 1.2), glass_mat, 200.0, Vector3.ZERO, false)
		# Dinding depan mengapit pintu terbuka 3.8m
		NusantaraDistrictHelper.add_solid_box(root, "FrontWing_%d" % int(sx), Vector3(sx * 4.95, 0.7, d * 0.5 - 0.2), Vector3(6.1, 1.4, 0.36), wall_mat, 240.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "FrontGlass_%d" % int(sx), Vector3(sx * 4.95, 2.3, d * 0.5 - 0.2), Vector3(5.6, 2.2, 0.08), glass_mat, 200.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_solid_box(root, "CornerPillar_%d" % int(sx), Vector3(sx * (w * 0.5 - 0.32), h * 0.5, d * 0.5 - 0.32), Vector3(0.65, h, 0.65), dark_mat, 260.0)

	# Konter Kasir & Meja Makan Interior
	NusantaraDistrictHelper.add_solid_box(root, "OrderCounter", Vector3(0.0, 0.68, -2.6), Vector3(7.2, 0.96, 1.2), wood_mat, 140.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CounterTop", Vector3(0.0, 1.2, -2.6), Vector3(7.4, 0.1, 1.35), accent_mat, 120.0, Vector3.ZERO, false)
	for mx: float in [-4.8, 4.8]:
		for mz: float in [0.4, 3.6]:
			NusantaraDistrictHelper.add_solid_box(root, "Table_%d_%d" % [int(mx), int(mz)], Vector3(mx, 0.58, mz), Vector3(1.8, 0.72, 1.2), wood_mat, 110.0)
			NusantaraDistrictHelper.add_mesh_only_box(root, "ChairA_%d_%d" % [int(mx), int(mz)], Vector3(mx - 1.15, 0.42, mz), Vector3(0.5, 0.46, 0.5), accent_mat, 90.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "ChairB_%d_%d" % [int(mx), int(mz)], Vector3(mx + 1.15, 0.42, mz), Vector3(0.5, 0.46, 0.5), accent_mat, 90.0, Vector3.ZERO, false)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 3.7, 0.6)
	light.light_color = Color(1.0, 0.90, 0.72)
	light.light_energy = 1.45
	light.omni_range = 14.0
	light.shadow_enabled = false
	root.add_child(light)

	NusantaraDistrictHelper.add_roleplay_marker(
		root,
		r_name + "_EatMarker",
		Vector3(0.0, 0.22, -0.4),
		"Makan di %s (Rp 25.000)" % label_title,
		label_title,
		"Makanan hangat Nusantara disajikan — memulihkan HP +40% (Biaya Rp 25.000).",
		Color(0.95, 0.56, 0.14),
		"RESTO_EAT"
	)

static func _build_spbu(
	parent: Node3D,
	s_name: String,
	base_pos: Vector3,
	rot_y_deg: float,
	label_title: String,
	mats: NusantaraPBRMaterials
) -> void:
	var root := Node3D.new()
	root.name = s_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var apron_mat := mats.get_simple(Color(0.20, 0.22, 0.25), 0.78, 0.04)
	var curb_mat := mats.get_sidewalk()
	var red_mat := mats.get_simple(Color(0.86, 0.14, 0.16), 0.34, 0.20)
	var blue_mat := mats.get_simple(Color(0.10, 0.36, 0.78), 0.36, 0.18)
	var green_mat := mats.get_simple(Color(0.12, 0.64, 0.32), 0.42, 0.12)
	var white_mat := mats.get_simple(Color(0.94, 0.95, 0.97), 0.38, 0.14)
	var yellow_mat := mats.get_simple(Color(0.96, 0.78, 0.14), 0.44, 0.12)
	var dark_mat := mats.get_simple(Color(0.15, 0.17, 0.21), 0.46, 0.56)
	var chrome_mat := mats.get_simple(Color(0.80, 0.82, 0.86), 0.20, 0.86)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.54, 0.82, 0.96, 0.34)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.22
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.97, 0.90)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.94, 0.78)
	glow_mat.emission_energy_multiplier = 1.75

	var screen_glow := StandardMaterial3D.new()
	screen_glow.albedo_color = Color(0.12, 0.78, 0.48)
	screen_glow.emission_enabled = true
	screen_glow.emission = Color(0.20, 0.95, 0.62)
	screen_glow.emission_energy_multiplier = 1.35

	var sign_red_glow := StandardMaterial3D.new()
	sign_red_glow.albedo_color = Color(0.92, 0.18, 0.20)
	sign_red_glow.emission_enabled = true
	sign_red_glow.emission = Color(1.0, 0.28, 0.28)
	sign_red_glow.emission_energy_multiplier = 1.55

	# Pelataran Aspal SPBU datar (tapak tetap 22.0 x 16.0) + Marka Lane & Panah Arah
	NusantaraDistrictHelper.add_solid_box(root, "Apron", Vector3(0.0, 0.03, 0.0), Vector3(22.0, 0.06, 16.0), apron_mat, 320.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "ApronCurbBack", Vector3(0.0, 0.10, -7.85), Vector3(22.0, 0.14, 0.30), curb_mat, 280.0, Vector3.ZERO, false)
	for lx: float in [-8.4, 0.0, 8.4]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "LaneGuide_%d" % int(lx + 10), Vector3(lx, 0.068, 0.6), Vector3(0.16, 0.02, 11.4), yellow_mat, 240.0, Vector3.ZERO, false)
	for ax: float in [-5.8, 0.0, 5.8]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowStem_%d" % int(ax + 10), Vector3(ax, 0.069, 6.2), Vector3(0.28, 0.02, 1.45), white_mat, 200.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowTipL_%d" % int(ax + 10), Vector3(ax - 0.30, 0.069, 5.38), Vector3(0.22, 0.02, 0.72), white_mat, 200.0, Vector3(0.0, -35.0, 0.0), false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowTipR_%d" % int(ax + 10), Vector3(ax + 0.30, 0.069, 5.38), Vector3(0.22, 0.02, 0.72), white_mat, 200.0, Vector3(0.0, 35.0, 0.0), false)

	# Kanopi Arsitektural Tebal Berlapis (Putih / Merah / Biru) + Strip LED Terang
	NusantaraDistrictHelper.add_solid_box(root, "Canopy", Vector3(0.0, 5.25, 0.0), Vector3(18.0, 0.92, 10.8), white_mat, 420.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyFasciaRed", Vector3(0.0, 5.52, 0.0), Vector3(18.25, 0.38, 11.05), red_mat, 420.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyFasciaBlue", Vector3(0.0, 4.92, 0.0), Vector3(18.20, 0.24, 11.00), blue_mat, 420.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyRoofCap", Vector3(0.0, 5.78, 0.0), Vector3(17.6, 0.16, 10.4), dark_mat, 420.0, Vector3.ZERO, false)
	for slx: float in [-4.5, 0.0, 4.5]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyLED_%d" % int(slx + 6), Vector3(slx, 4.77, 0.0), Vector3(1.15, 0.06, 7.2), glow_mat, 260.0, Vector3.ZERO, false)
	for px: float in [-7.2, 7.2]:
		for pz: float in [-3.5, 3.5]:
			NusantaraDistrictHelper.add_solid_box(root, "Pillar_%d_%d" % [int(px), int(pz)], Vector3(px, 2.55, pz), Vector3(0.58, 5.1, 0.58), white_mat, 340.0)
			NusantaraDistrictHelper.add_mesh_only_box(root, "PillarBase_%d_%d" % [int(px), int(pz)], Vector3(px, 0.58, pz), Vector3(0.72, 1.12, 0.72), red_mat, 300.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "PillarGuard_%d_%d" % [int(px), int(pz)], Vector3(px, 0.34, pz), Vector3(0.92, 0.26, 0.92), yellow_mat, 280.0, Vector3.ZERO, false)

	# 2 Pulau Pompa + 4 Dispenser Digital (2 sisi per pulau), Selang/Nozzle, APAR, & Tong Sampah
	var octane_mats: Array[Material] = [green_mat, blue_mat]
	var octane_names: Array[String] = ["PERTALITE", "PERTAMAX"]
	for i_idx: int in range(2):
		var ix: float = -3.6 if i_idx == 0 else 3.6
		var o_mat: Material = octane_mats[i_idx]
		NusantaraDistrictHelper.add_solid_box(root, "PumpIsland_%d" % i_idx, Vector3(ix, 0.14, 0.0), Vector3(1.65, 0.28, 6.2), curb_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "PumpIslandRim_%d" % i_idx, Vector3(ix, 0.26, 0.0), Vector3(1.70, 0.06, 6.26), yellow_mat, 200.0, Vector3.ZERO, false)
		for sz_i: int in range(2):
			var dz: float = -1.35 if sz_i == 0 else 1.35
			var tag := "%d_%d" % [i_idx, sz_i]
			NusantaraDistrictHelper.add_solid_box(root, "DispenserBody_" + tag, Vector3(ix, 1.06, dz), Vector3(0.94, 1.56, 1.24), white_mat, 240.0)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DispenserTop_" + tag, Vector3(ix, 1.98, dz), Vector3(1.02, 0.32, 1.32), o_mat, 220.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DispenserBase_" + tag, Vector3(ix, 0.44, dz), Vector3(0.98, 0.36, 1.28), red_mat, 200.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DispenserScreenL_" + tag, Vector3(ix - 0.49, 1.42, dz), Vector3(0.05, 0.34, 0.62), screen_glow, 160.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DispenserScreenR_" + tag, Vector3(ix + 0.49, 1.42, dz), Vector3(0.05, 0.34, 0.62), screen_glow, 160.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DispenserHoseL_" + tag, Vector3(ix - 0.48, 1.04, dz + 0.56), Vector3(0.09, 0.72, 0.09), dark_mat, 120.0, Vector3.ZERO, false)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DispenserHoseR_" + tag, Vector3(ix + 0.48, 1.04, dz - 0.56), Vector3(0.09, 0.72, 0.09), dark_mat, 120.0, Vector3.ZERO, false)
		_make_label_3d(root, "OctaneLbl_%d" % i_idx, Vector3(ix, 2.38, 0.0), octane_names[i_idx], Color(1.0, 0.98, 0.90), 0.011, 0.0)
		# APAR Merah & Tong Sampah di ujung pulau
		NusantaraDistrictHelper.add_mesh_only_box(root, "APARBox_%d" % i_idx, Vector3(ix, 0.64, 2.68), Vector3(0.32, 0.72, 0.28), red_mat, 120.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "TrashBin_%d" % i_idx, Vector3(ix, 0.62, -2.68), Vector3(0.46, 0.68, 0.46), dark_mat, 120.0, Vector3.ZERO, false)

	# Kios Minimarket / Kasir Ber-Kaca Depan & Rak Produk + Unit Isi Angin/Nitrogen
	NusantaraDistrictHelper.add_solid_box(root, "Kiosk", Vector3(0.0, 1.65, -6.2), Vector3(7.4, 3.2, 2.8), white_mat, 320.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "KioskWindow", Vector3(0.0, 1.48, -4.78), Vector3(5.8, 1.85, 0.08), glass_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "KioskShelfBack", Vector3(0.0, 1.38, -5.45), Vector3(5.2, 1.55, 0.35), blue_mat, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "KioskCounter", Vector3(0.0, 0.65, -5.05), Vector3(2.8, 0.85, 0.45), red_mat, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "KioskTrimRed", Vector3(0.0, 3.12, -6.15), Vector3(7.7, 0.46, 3.15), red_mat, 320.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "KioskTrimBlue", Vector3(0.0, 2.82, -6.15), Vector3(7.65, 0.22, 3.10), blue_mat, 300.0, Vector3.ZERO, false)
	_make_label_3d(root, "KioskSignLbl", Vector3(0.0, 3.12, -4.52), "KASIR & MART", Color(1.0, 0.98, 0.92), 0.015, 0.0)

	# Unit Isi Angin / Nitrogen di sisi kanan belakang
	NusantaraDistrictHelper.add_solid_box(root, "NitrogenUnit", Vector3(6.8, 0.88, -6.1), Vector3(0.75, 1.65, 0.65), green_mat, 180.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "NitrogenScreen", Vector3(6.8, 1.28, -5.75), Vector3(0.36, 0.28, 0.06), chrome_mat, 120.0, Vector3.ZERO, false)
	_make_label_3d(root, "NitrogenLbl", Vector3(6.8, 1.88, -5.75), "NITROGEN", Color(0.78, 1.0, 0.82), 0.010, 0.0)

	# Tiang Totem Digital Harga BBM Tinggi
	NusantaraDistrictHelper.add_solid_box(root, "TotemPole", Vector3(9.4, 4.0, 5.8), Vector3(1.85, 8.0, 0.52), red_mat, 380.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "TotemPriceBox", Vector3(9.4, 4.2, 5.8), Vector3(1.75, 3.2, 0.58), dark_mat, 300.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "TotemCapGlow", Vector3(9.4, 7.65, 5.8), Vector3(1.95, 0.62, 0.60), sign_red_glow, 260.0, Vector3.ZERO, false)
	_make_label_3d(root, "TotemTopTxt", Vector3(9.4, 7.65, 6.14), "SPBU", Color(1.0, 0.98, 0.92), 0.018, 0.0)
	_make_label_3d(root, "TotemPrices", Vector3(9.4, 4.2, 6.12), "PERTALITE\nRp 10.000\nPERTAMAX\nRp 13.500\nSOLAR\nRp 6.800", Color(0.42, 0.98, 0.66), 0.009, 0.0)
	_make_label_3d(root, "TotemLabel", Vector3(0.0, 5.52, 5.58), label_title, Color(1.0, 0.97, 0.90), 0.030, 0.0)
	_make_label_3d(root, "TotemLabelBack", Vector3(0.0, 5.52, -5.58), label_title, Color(1.0, 0.97, 0.90), 0.030, 180.0)

	var l_spbu := OmniLight3D.new()
	l_spbu.position = Vector3(0.0, 4.5, 0.0)
	l_spbu.light_color = Color(1.0, 0.97, 0.90)
	l_spbu.light_energy = 1.75
	l_spbu.omni_range = 18.0
	l_spbu.shadow_enabled = false
	root.add_child(l_spbu)

	NusantaraDistrictHelper.add_roleplay_marker(
		root,
		s_name + "_FuelMarker",
		Vector3(0.0, 0.08, 2.6),
		"Isi BBM Penuh (Rp 40.000)",
		label_title,
		"Pengisian bahan bakar penuh 100% untuk kendaraan terdekat (Biaya Rp 40.000).",
		Color(0.95, 0.22, 0.22),
		"GAS_REFUEL"
	)

static func _build_base_terrain_and_highways(world: Node3D, mats: NusantaraPBRMaterials) -> void:
	var infra := Node3D.new()
	infra.name = "WorldTerrainAndHighways"
	world.add_child(infra)

	var grass_mat := mats.get_grass_terrain()
	var forest_mat := mats.get_forest_floor()
	var desert_mat := mats.get_desert_sand()
	var asphalt_mat := mats.get_asphalt_road()

	# Lempeng Tanah 10.000 x 10.000 m (MainLandMass existing: x -420..+420, z -420..+155; Ocean: x -420..+420, z 154..445)
	NusantaraDistrictHelper.add_solid_box(infra, "CityOuterNorth", Vector3(0.0, -0.5, -2710.0), Vector3(3200.0, 1.0, 4580.0), grass_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "CityOuterWest", Vector3(-1010.0, -0.5, 2290.0), Vector3(1180.0, 1.0, 5420.0), grass_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "CityOuterEast", Vector3(1010.0, -0.5, 2290.0), Vector3(1180.0, 1.0, 5420.0), grass_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "CityOuterSouth", Vector3(0.0, -0.5, 2722.5), Vector3(840.0, 1.0, 4555.0), grass_mat, 0.0, Vector3.ZERO, false)

	NusantaraDistrictHelper.add_solid_box(infra, "WestForestBiome", Vector3(-3300.0, -0.5, 0.0), Vector3(3400.0, 1.0, 10000.0), forest_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "EastDesertBiome", Vector3(3300.0, -0.5, 0.0), Vector3(3400.0, 1.0, 10000.0), desert_mat, 0.0, Vector3.ZERO, false)

	# Jalur pantai selatan teluk (ujung selatan ocean di z=445)
	NusantaraDistrictHelper.add_mesh_only_box(infra, "SouthBayShore", Vector3(0.0, 0.015, 448.0), Vector3(840.0, 0.04, 14.0), mats.get_sand_beach(), 900.0, Vector3.ZERO, false)

	# Jalur transisi halus antar bioma
	var blend_wf := mats.get_simple(Color(0.14, 0.21, 0.10), 0.94)
	var blend_ed := mats.get_simple(Color(0.56, 0.49, 0.30), 0.94)
	NusantaraDistrictHelper.add_mesh_only_box(infra, "TransitionForestCity", Vector3(-1600.0, 0.008, 0.0), Vector3(120.0, 0.016, 10000.0), blend_wf, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(infra, "TransitionCityDesert", Vector3(1600.0, 0.008, 0.0), Vector3(120.0, 0.016, 10000.0), blend_ed, 0.0, Vector3.ZERO, false)

	# Jalan Raya Ekspansi 9,8 km (EW top=0.068, NS top=0.056 -> bebas Z-fighting di seluruh persimpangan)
	# 1. Perpanjangan HighwayEW (existing x:-270..+270, z:-20)
	NusantaraDistrictHelper.add_solid_box(infra, "HighwayEW_WestExt", Vector3(-2585.0, 0.038, -20.0), Vector3(4630.0, 0.06, 16.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "HighwayEW_EastExt", Vector3(2585.0, 0.038, -20.0), Vector3(4630.0, 0.06, 16.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	# 2. Perpanjangan HighwayNS ke Utara (existing z:-247.5..+157.5, x:0)
	NusantaraDistrictHelper.add_solid_box(infra, "HighwayNS_NorthExt", Vector3(0.0, 0.026, -2573.75), Vector3(16.0, 0.06, 4652.5), asphalt_mat, 0.0, Vector3.ZERO, false)
	# 3. Jalan Raya Regional Hutan & Gurun + Jalan Pegunungan Utara
	NusantaraDistrictHelper.add_solid_box(infra, "RoadForestNS", Vector3(-2800.0, 0.026, 0.0), Vector3(14.0, 0.06, 2800.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RoadDesertNS", Vector3(2800.0, 0.026, 0.0), Vector3(14.0, 0.06, 2800.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RoadNorthAlpineEW", Vector3(0.0, 0.038, -1400.0), Vector3(8400.0, 0.06, 14.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RoadFarNorthEW", Vector3(0.0, 0.038, -4200.0), Vector3(7200.0, 0.06, 14.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	# 4. Outer Ring Road Kota Besar (menghindari teluk laut x:-420..+420, z:154..445)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadNorth", Vector3(0.0, 0.038, -680.0), Vector3(2240.0, 0.06, 14.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadOuterN", Vector3(0.0, 0.038, -1120.0), Vector3(2240.0, 0.06, 14.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadSouth", Vector3(0.0, 0.038, 680.0), Vector3(2240.0, 0.06, 14.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadW1", Vector3(-680.0, 0.026, -220.0), Vector3(14.0, 0.06, 1800.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadE1", Vector3(680.0, 0.026, -220.0), Vector3(14.0, 0.06, 1800.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadW2", Vector3(-1120.0, 0.026, -220.0), Vector3(14.0, 0.06, 1800.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(infra, "RingRoadE2", Vector3(1120.0, 0.026, -220.0), Vector3(14.0, 0.06, 1800.0), asphalt_mat, 0.0, Vector3.ZERO, false)

	# Marka jalan lengkap (garis tengah putus + garis tepi putih + pembagi lajur) untuk seluruh jalan tol, regional, & ring road
	var batch := NusantaraDistrictHelper.PropBatcher.new()
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(-2585.0, 0.0, -20.0), 4630.0, 16.0, true, mats,
		0.077, false, true, true, true, 7.0, 32.0,
		[Vector2(-2810.0, -2790.0), Vector2(-1130.0, -1110.0), Vector2(-690.0, -670.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(2585.0, 0.0, -20.0), 4630.0, 16.0, true, mats,
		0.077, false, true, true, true, 7.0, 32.0,
		[Vector2(670.0, 690.0), Vector2(1110.0, 1130.0), Vector2(2790.0, 2810.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(0.0, 0.0, -2573.75), 4652.5, 16.0, false, mats,
		0.065, false, true, true, true, 7.0, 32.0,
		[Vector2(-4210.0, -4190.0), Vector2(-1410.0, -1390.0), Vector2(-1130.0, -1110.0), Vector2(-690.0, -670.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(-2800.0, 0.0, 0.0), 2800.0, 14.0, false, mats,
		0.065, false, false, true, false, 7.0, 36.0,
		[Vector2(-1410.0, -1390.0), Vector2(-30.0, -10.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(2800.0, 0.0, 0.0), 2800.0, 14.0, false, mats,
		0.065, false, false, true, false, 7.0, 36.0,
		[Vector2(-1410.0, -1390.0), Vector2(-30.0, -10.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(0.0, 0.0, -1400.0), 8400.0, 14.0, true, mats,
		0.077, false, true, true, false, 7.0, 38.0,
		[Vector2(-2810.0, -2790.0), Vector2(-10.0, 10.0), Vector2(2790.0, 2810.0)], 0.0
	)
	NusantaraDistrictHelper.add_straight_road_markings(
		batch, Vector3(0.0, 0.0, -4200.0), 7200.0, 14.0, true, mats,
		0.077, false, true, true, false, 7.0, 40.0,
		[Vector2(-10.0, 10.0)], 0.0
	)
	# Ring Roads Kota Besar (garis tengah kuning putus + garis tepi putih)
	for rz: float in [-680.0, -1120.0, 680.0]:
		var skip_x: Array = [Vector2(-1130.0, -1110.0), Vector2(-690.0, -670.0), Vector2(-10.0, 10.0), Vector2(670.0, 690.0), Vector2(1110.0, 1130.0)]
		NusantaraDistrictHelper.add_straight_road_markings(batch, Vector3(0.0, 0.0, rz), 2240.0, 14.0, true, mats, 0.077, false, true, true, false, 6.5, 34.0, skip_x, 0.0)
	for rx: float in [-680.0, 680.0, -1120.0, 1120.0]:
		var skip_z: Array = [Vector2(-1130.0, -1110.0), Vector2(-690.0, -670.0), Vector2(-30.0, -10.0), Vector2(670.0, 690.0)]
		NusantaraDistrictHelper.add_straight_road_markings(batch, Vector3(rx, 0.0, -220.0), 1800.0, 14.0, false, mats, 0.065, false, true, true, false, 6.5, 34.0, skip_z, 0.0)
	batch.flush(infra, "BatchedRegionalMarkings")

	# Gantry Penunjuk Arah Wilayah
	NusantaraDistrictHelper.add_highway_gantry(infra, "GantryWestForest", Vector3(-1560.0, 0.0, -20.0), 18.0, mats)
	_make_label_3d(infra, "GantryWestLbl", Vector3(-1560.0, 8.2, -20.0), "← DESA RIMBA (HUTAN)", Color(0.56, 0.96, 0.62), 0.055, 90.0)
	NusantaraDistrictHelper.add_highway_gantry(infra, "GantryEastDesert", Vector3(1560.0, 0.0, -20.0), 18.0, mats)
	_make_label_3d(infra, "GantryEastLbl", Vector3(1560.0, 8.2, -20.0), "KOTA OASIS (GURUN) →", Color(1.0, 0.86, 0.46), 0.055, -90.0)
	NusantaraDistrictHelper.add_highway_gantry(infra, "GantryNorthAlpine", Vector3(0.0, 0.0, -1380.0), 18.0, mats)
	_make_label_3d(infra, "GantryNorthLbl", Vector3(0.0, 8.2, -1380.0), "▲ PEGUNUNGAN NUSANTARA", Color(0.84, 0.94, 1.0), 0.055, 0.0)

	# Cincin Pegunungan Horizon di tepi dunia (±5050 m)
	var rock_mat := mats.get_simple(Color(0.28, 0.30, 0.33), 0.92, 0.04)
	var snow_mat := mats.get_snow_peak()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99123
	for k in range(36):
		var ang: float = (TAU / 36.0) * float(k)
		var px: float = cos(ang) * 5180.0
		var pz: float = sin(ang) * 5180.0
		var h: float = rng.randf_range(260.0, 480.0)
		var r: float = rng.randf_range(340.0, 560.0)
		_add_cone_peak(infra, "HorizonPeak_%d" % k, Vector3(px, 0.0, pz), r, h, rock_mat, snow_mat, 0.30, 7500.0)

static func _build_kota_besar_extras(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var kb := Node3D.new()
	kb.name = "District_CITY_OUTER"
	world.add_child(kb)

	# Resto, SPBU, & Garkot (Garasi Kota) di Kota Besar (titik lapang Utara Downtown, aman dari gedung & kanal)
	_build_restaurant(kb, "RestoNusantara", Vector3(-62.0, 0.0, -98.0), 90.0, "RESTO NUSANTARA", mats, Color(0.90, 0.42, 0.14))
	_build_spbu(kb, "SPBU_KotaBesar", Vector3(52.0, 0.0, -112.0), -90.0, "SPBU NUSANTARA", mats)
	_build_garkot_lot(kb, "Garkot_KotaBesar", Vector3(-28.0, 0.0, -132.0), 90.0, "pusat", "GARKOT KOTA BESAR", "GARASI KOTA • SIMPAN / AMBIL", 26.0, 32.0, 4.2, 3, mats)

	# Skyline pencakar langit luar sepanjang outer ring road (MultiMesh super ringan)
	var batch := NusantaraDistrictHelper.PropBatcher.new()
	var tower_mesh := BoxMesh.new()
	tower_mesh.size = Vector3(1.0, 1.0, 1.0)
	var glass_a := mats.get_skyscraper_glass(Color(0.16, 0.28, 0.40))
	var glass_b := mats.get_skyscraper_glass(Color(0.20, 0.25, 0.32))
	var glass_c := mats.get_building_concrete(Color(0.68, 0.66, 0.62))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42081

	var spots: Array[Vector2] = [
		Vector2(-860, -480), Vector2(-940, -240), Vector2(-860, 220), Vector2(-960, 440),
		Vector2(860, -480), Vector2(940, -240), Vector2(860, 220), Vector2(960, 440),
		Vector2(-480, -880), Vector2(-240, -900), Vector2(240, -900), Vector2(480, -880),
		Vector2(-780, -860), Vector2(780, -860), Vector2(-780, 520), Vector2(780, 520),
		Vector2(-240, 880), Vector2(240, 880), Vector2(-520, 880), Vector2(520, 880),
	]
	for i in range(spots.size()):
		var sp: Vector2 = spots[i]
		for sub in range(3):
			var ox: float = rng.randf_range(-58.0, 58.0)
			var oz: float = rng.randf_range(-58.0, 58.0)
			var tx: float = sp.x + ox
			var tz: float = sp.y + oz
			if absf(tx) < 42.0 or absf(tz + 20.0) < 42.0:
				continue
			if absf(tz + 680.0) < 38.0 or absf(tz + 1120.0) < 38.0 or absf(tz - 680.0) < 38.0:
				continue
			if absf(absf(tx) - 680.0) < 38.0 or absf(absf(tx) - 1120.0) < 38.0:
				continue
			var wx: float = rng.randf_range(26.0, 46.0)
			var wz: float = rng.randf_range(26.0, 46.0)
			var wh: float = rng.randf_range(38.0, 128.0)
			var mat: Material = glass_a if ((i + sub) % 3 == 0) else (glass_b if ((i + sub) % 3 == 1) else glass_c)
			var xf := Transform3D(Basis.IDENTITY.scaled(Vector3(wx, wh, wz)), Vector3(tx, wh * 0.5, tz))
			batch.add_instance("OuterSkyline_%d" % ((i + sub) % 3), tower_mesh, mat, xf, 2400.0, false)
	batch.flush(kb, "BatchedOuterSkyline")

	streamer.register_chunk("CITY_OUTER", kb, Vector3(0.0, 0.0, -112.0), 680.0, 820.0)

static func _build_desa_rimba(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var rf := Node3D.new()
	rf.name = "District_REGION_FOREST"
	world.add_child(rf)

	var cx: float = -2800.0
	var plaza_mat := mats.get_simple(Color(0.32, 0.28, 0.22), 0.90)
	NusantaraDistrictHelper.add_solid_box(rf, "RimbaTownPlaza", Vector3(cx, 0.012, 0.0), Vector3(175.0, 0.03, 185.0), plaza_mat, 1400.0, Vector3.ZERO, false)

	# RS Rimba (reuse Hospital interior), Resto Rimba, SPBU Rimba
	NusantaraCivicBuildings.build_hospital(rf, Vector3(-2852.0, 0.0, -46.0), 90.0, mats)
	_make_label_3d(rf, "RSRimbaSign", Vector3(-2840.0, 7.2, -46.0), "RS DESA RIMBA", Color(1.0, 0.52, 0.54), 0.038, 90.0)
	_build_restaurant(rf, "RestoRimba", Vector3(-2750.0, 0.0, -46.0), -90.0, "RESTO RIMBA", mats, Color(0.24, 0.72, 0.34))
	_build_spbu(rf, "SPBU_Rimba", Vector3(-2852.0, 0.0, 46.0), 90.0, "SPBU RIMBA", mats)
	_build_insurance_office(rf, "Asuransi_KotaHutan", Vector3(-2854.0, 0.0, 76.0), 90.0, "hutan", "ASURANSI KENDARAAN", "CABANG KOTA HUTAN", mats, Color(0.14, 0.68, 0.92))
	_build_garkot_lot(rf, "Garkot_KotaHutan", Vector3(-2768.0, 0.0, 76.0), -90.0, "hutan", "GARKOT KOTA HUTAN", "GARASI KOTA • SIMPAN / AMBIL", 20.0, 24.0, 13.2, 2, mats)
	NusantaraDistrictHelper.add_item_shop(rf, "TokoRimba", Vector3(-2782.0, 0.0, -76.0), 0.0, "TOKO DESA RIMBA", mats)
	NusantaraDistrictHelper.add_urban_building(rf, "Rimba_BalaiDesa", Vector3(-2862.0, 0.0, -82.0), Vector3(16.0, 6.0, 12.0), Color(0.76, 0.68, 0.54), mats, Color(0.22, 0.66, 0.34))
	NusantaraDistrictHelper.add_landmark_filler(rf, "Rimba_KafeRimba", Vector3(-2752.0, 0.0, 20.0), 0.0, "warung", mats)
	NusantaraDistrictHelper.add_landmark_filler(rf, "Rimba_PasarDesa", Vector3(-2852.0, 0.0, 20.0), 90.0, "minimarket", mats)

	# Gazebo Santai Desa Rimba + Rumah Kayu
	var wood_mat := mats.get_teak_wood(Color(0.66, 0.44, 0.24))
	var roof_mat := mats.get_simple(Color(0.38, 0.22, 0.14), 0.84)
	NusantaraDistrictHelper.add_solid_box(rf, "GazeboFloor", Vector3(-2750.0, 0.12, 46.0), Vector3(8.5, 0.24, 8.5), wood_mat, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(rf, "GazeboRoof", Vector3(-2750.0, 3.6, 46.0), Vector3(9.4, 0.35, 9.4), roof_mat, 280.0)
	for gx: float in [-3.6, 3.6]:
		for gz: float in [-3.6, 3.6]:
			NusantaraDistrictHelper.add_solid_box(rf, "GazPost_%d_%d" % [int(gx), int(gz)], Vector3(-2750.0 + gx, 1.85, 46.0 + gz), Vector3(0.32, 3.5, 0.32), wood_mat, 220.0)
	_add_sit_bench(rf, "RimbaGazeboBench", Vector3(-2750.0, 0.24, 46.0), 0.0, wood_mat, roof_mat)

	for hx: float in [-2890.0, -2845.0, -2755.0, -2710.0]:
		NusantaraDistrictHelper.add_indonesian_house(rf, "RimbaCabinN_%d" % int(hx), Vector3(hx, 0.0, -104.0), Color(0.62, 0.48, 0.32), Color(0.34, 0.20, 0.12), mats, 0.96, 0, 0.0)
		NusantaraDistrictHelper.add_indonesian_house(rf, "RimbaCabinS_%d" % int(hx), Vector3(hx, 0.0, 104.0), Color(0.56, 0.44, 0.30), Color(0.28, 0.22, 0.14), mats, 0.96, 2, 180.0)

	# Danau Rimba + Dermaga Kayu
	var lake_mi := MeshInstance3D.new()
	lake_mi.name = "DanauRimba"
	var lake_cyl := CylinderMesh.new()
	lake_cyl.top_radius = 68.0
	lake_cyl.bottom_radius = 68.0
	lake_cyl.height = 0.08
	lake_cyl.radial_segments = 28
	lake_mi.mesh = lake_cyl
	lake_mi.material_override = mats.get_alpine_water()
	lake_mi.position = Vector3(-2945.0, 0.06, -265.0)
	lake_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake_mi.visibility_range_end = 1800.0
	rf.add_child(lake_mi)
	NusantaraDistrictHelper.add_solid_box(rf, "DanauRimbaPier", Vector3(-2925.0, 0.22, -214.0), Vector3(4.5, 0.22, 24.0), wood_mat, 380.0)

	# Lampu Jalan Desa Rimba (skip |dx| < 20 dari jalan raya)
	var batch := NusantaraDistrictHelper.PropBatcher.new()
	var pole_m := CylinderMesh.new()
	pole_m.top_radius = 0.08; pole_m.bottom_radius = 0.12; pole_m.height = 5.4; pole_m.radial_segments = 6
	var bulb_m := BoxMesh.new()
	bulb_m.size = Vector3(0.45, 0.12, 0.45)
	var pole_mat := mats.get_simple(Color(0.16, 0.18, 0.16), 0.45, 0.65)
	var bulb_mat := mats.get_street_lamp_bulb()
	for dz in range(-120, 121, 30):
		for sx: float in [-1.0, 1.0]:
			var lx: float = cx + sx * 22.0
			if absf(lx - cx) >= 20.0:
				batch.add_instance("RimbaLampPole", pole_m, pole_mat, Transform3D(Basis.IDENTITY, Vector3(lx, 2.7, float(dz))), 360.0, false)
				batch.add_instance("RimbaLampBulb", bulb_m, bulb_mat, Transform3D(Basis.IDENTITY, Vector3(lx, 5.45, float(dz))), 360.0, false)

	# Hutan Tropis Rindang MultiMesh (550 pohon + 90 batu besar)
	var trunk_m := CylinderMesh.new()
	trunk_m.top_radius = 0.26; trunk_m.bottom_radius = 0.42; trunk_m.height = 6.5; trunk_m.radial_segments = 7
	var canopy_m := SphereMesh.new()
	canopy_m.radius = 4.2; canopy_m.height = 5.8; canopy_m.radial_segments = 8; canopy_m.rings = 5
	var bark_mat := mats.get_bark_material()
	var leaf_mat := mats.get_rainforest_foliage()
	var boulder_m := NusantaraTerrainBuilder.make_boulder_mesh(2244, 1.8)
	var rock_mat := mats.get_beach_rock_material()

	var rng := RandomNumberGenerator.new()
	rng.seed = 31007
	for _i in range(560):
		var tx: float = rng.randf_range(-4450.0, -1660.0)
		var tz: float = rng.randf_range(-1280.0, 1280.0)
		if absf(tz + 20.0) < 20.0 or absf(tx - cx) < 20.0:
			continue
		if absf(tx - cx) < 125.0 and absf(tz) < 135.0:
			continue
		if Vector2(tx + 2945.0, tz + 265.0).length() < 80.0:
			continue
		var sc: float = rng.randf_range(0.95, 2.15)
		var tb := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.35), sc))
		batch.add_instance("RainforestTrunks", trunk_m, bark_mat, Transform3D(tb, Vector3(tx, 3.2 * sc, tz)), 1100.0, false)
		batch.add_instance("RainforestCanopies", canopy_m, leaf_mat, Transform3D(tb, Vector3(tx, 7.6 * sc, tz)), 1450.0, false)

	for _b in range(90):
		var bx: float = rng.randf_range(-4100.0, -1720.0)
		var bz: float = rng.randf_range(-1150.0, 1150.0)
		if absf(bz + 20.0) < 22.0 or absf(bx - cx) < 120.0:
			continue
		var bsc: float = rng.randf_range(0.9, 2.8)
		var bb := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(bsc * 1.2, bsc * 0.75, bsc))
		batch.add_instance("ForestRocks", boulder_m, rock_mat, Transform3D(bb, Vector3(bx, -0.2, bz)), 850.0, false)

	batch.flush(rf, "BatchedForestNature")
	streamer.register_chunk("REGION_FOREST", rf, Vector3(cx, 0.0, 0.0), 900.0, 1100.0)

static func _build_kota_oasis(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var ds := Node3D.new()
	ds.name = "District_REGION_DESERT"
	world.add_child(ds)

	var cx: float = 2800.0
	var plaza_mat := mats.get_simple(Color(0.76, 0.65, 0.48), 0.90)
	NusantaraDistrictHelper.add_solid_box(ds, "OasisTownPlaza", Vector3(cx, 0.012, 0.0), Vector3(175.0, 0.03, 185.0), plaza_mat, 1400.0, Vector3.ZERO, false)

	# RS Oasis, Resto Oasis, SPBU Oasis
	NusantaraCivicBuildings.build_hospital(ds, Vector3(2750.0, 0.0, -46.0), 90.0, mats)
	_make_label_3d(ds, "RSOasisSign", Vector3(2762.0, 7.2, -46.0), "RS KOTA OASIS", Color(1.0, 0.62, 0.42), 0.038, 90.0)
	_build_restaurant(ds, "RestoOasis", Vector3(2852.0, 0.0, -46.0), -90.0, "RESTO OASIS", mats, Color(0.86, 0.54, 0.16))
	_build_spbu(ds, "SPBU_Oasis", Vector3(2852.0, 0.0, 46.0), -90.0, "SPBU OASIS", mats)
	_build_insurance_office(ds, "Asuransi_KotaGurun", Vector3(2854.0, 0.0, 76.0), -90.0, "gurun", "ASURANSI KENDARAAN", "CABANG KOTA GURUN", mats, Color(0.14, 0.68, 0.92))
	_build_garkot_lot(ds, "Garkot_KotaGurun", Vector3(2768.0, 0.0, 76.0), 90.0, "gurun", "GARKOT KOTA GURUN", "GARASI KOTA • SIMPAN / AMBIL", 20.0, 24.0, 13.2, 2, mats)
	_build_illegal_gun_shop(ds, Vector3(2908.0, 0.0, 32.0), mats)
	NusantaraDistrictHelper.add_item_shop(ds, "TokoOasis", Vector3(2822.0, 0.0, -78.0), -90.0, "TOKO KOTA OASIS", mats)
	NusantaraDistrictHelper.add_urban_building(ds, "Oasis_BalaiKota", Vector3(2852.0, 0.0, 20.0), Vector3(16.0, 6.0, 12.0), Color(0.86, 0.74, 0.56), mats, Color(0.92, 0.58, 0.14))
	NusantaraDistrictHelper.add_landmark_filler(ds, "Oasis_KafeOasis", Vector3(2750.0, 0.0, 20.0), 0.0, "warung", mats)

	# Mini Kolam Oasis di pusat kota
	var pool_mi := MeshInstance3D.new()
	pool_mi.name = "OasisMiniPool"
	var p_cyl := CylinderMesh.new()
	p_cyl.top_radius = 12.0; p_cyl.bottom_radius = 12.0; p_cyl.height = 0.08; p_cyl.radial_segments = 18
	pool_mi.mesh = p_cyl
	pool_mi.material_override = mats.get_alpine_water()
	pool_mi.position = Vector3(2750.0, 0.07, 46.0)
	pool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ds.add_child(pool_mi)
	_add_sit_bench(ds, "OasisPoolBench", Vector3(2750.0, 0.02, 62.0), 180.0, mats.get_teak_wood(), mats.get_red_mesa())

	for hx: float in [2710.0, 2755.0, 2845.0, 2890.0]:
		NusantaraDistrictHelper.add_indonesian_house(ds, "OasisAdobeN_%d" % int(hx), Vector3(hx, 0.0, -104.0), Color(0.88, 0.76, 0.58), Color(0.68, 0.46, 0.28), mats, 0.98, 1, 0.0)
		NusantaraDistrictHelper.add_indonesian_house(ds, "OasisAdobeS_%d" % int(hx), Vector3(hx, 0.0, 104.0), Color(0.84, 0.70, 0.52), Color(0.62, 0.40, 0.24), mats, 0.98, 1, 180.0)

	# Oasis Lagoon besar
	var lag_mi := MeshInstance3D.new()
	lag_mi.name = "OasisLagoon"
	var lag_cyl := CylinderMesh.new()
	lag_cyl.top_radius = 64.0; lag_cyl.bottom_radius = 64.0; lag_cyl.height = 0.08; lag_cyl.radial_segments = 28
	lag_mi.mesh = lag_cyl
	lag_mi.material_override = mats.get_alpine_water()
	lag_mi.position = Vector3(2945.0, 0.06, -255.0)
	lag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lag_mi.visibility_range_end = 1800.0
	ds.add_child(lag_mi)
	for pk in range(8):
		var pa: float = (TAU / 8.0) * float(pk)
		NusantaraDistrictHelper.add_tropical_tree(ds, "OasisPalm_%d" % pk, Vector3(2945.0 + cos(pa) * 70.0, 0.0, -255.0 + sin(pa) * 70.0), mats, true, 1.15)

	# MultiMesh Bukti Pasir (Dunes), Red Sandstone Mesas, Kaktus Saguaro Berlengan, & Lampu Jalan
	var batch := NusantaraDistrictHelper.PropBatcher.new()
	var sand_mat := mats.get_desert_sand()
	var mesa_mat := mats.get_red_mesa()
	var cactus_mat := mats.get_cactus_green()
	var pole_m := CylinderMesh.new()
	pole_m.top_radius = 0.08; pole_m.bottom_radius = 0.12; pole_m.height = 5.4; pole_m.radial_segments = 6
	var bulb_m := BoxMesh.new()
	bulb_m.size = Vector3(0.45, 0.12, 0.45)
	var pole_mat := mats.get_simple(Color(0.24, 0.20, 0.16), 0.45, 0.65)
	var bulb_mat := mats.get_street_lamp_bulb()
	for dz in range(-120, 121, 30):
		for sx: float in [-1.0, 1.0]:
			var lx: float = cx + sx * 22.0
			if absf(lx - cx) >= 20.0:
				batch.add_instance("OasisLampPole", pole_m, pole_mat, Transform3D(Basis.IDENTITY, Vector3(lx, 2.7, float(dz))), 360.0, false)
				batch.add_instance("OasisLampBulb", bulb_m, bulb_mat, Transform3D(Basis.IDENTITY, Vector3(lx, 5.45, float(dz))), 360.0, false)

	var dune_m := SphereMesh.new()
	dune_m.radius = 28.0; dune_m.height = 14.0; dune_m.radial_segments = 12; dune_m.rings = 5
	var mesa_m := CylinderMesh.new()
	mesa_m.top_radius = 26.0; mesa_m.bottom_radius = 44.0; mesa_m.height = 48.0; mesa_m.radial_segments = 9
	var cac_trunk := CylinderMesh.new()
	cac_trunk.top_radius = 0.34; cac_trunk.bottom_radius = 0.40; cac_trunk.height = 4.6; cac_trunk.radial_segments = 7
	var cac_arm := CylinderMesh.new()
	cac_arm.top_radius = 0.24; cac_arm.bottom_radius = 0.26; cac_arm.height = 1.9; cac_arm.radial_segments = 6

	var rng := RandomNumberGenerator.new()
	rng.seed = 65123
	for _d in range(52):
		var dx: float = rng.randf_range(1740.0, 4600.0)
		var dz: float = rng.randf_range(-1240.0, 1240.0)
		if absf(dz + 20.0) < 55.0 or absf(dx - cx) < 165.0 or Vector2(dx - 2945.0, dz + 255.0).length() < 110.0:
			continue
		var dsc: float = rng.randf_range(1.1, 2.8)
		batch.add_instance("DesertDunes", dune_m, sand_mat, Transform3D(Basis.IDENTITY.scaled(Vector3(dsc * 1.4, rng.randf_range(0.65, 1.3), dsc)), Vector3(dx, -2.2, dz)), 2200.0, false)

	for _m in range(18):
		var mx: float = rng.randf_range(1900.0, 4550.0)
		var mz: float = rng.randf_range(-1180.0, 1180.0)
		if absf(mz + 20.0) < 75.0 or absf(mx - cx) < 220.0 or Vector2(mx - 2945.0, mz + 255.0).length() < 140.0:
			continue
		var msc: float = rng.randf_range(0.9, 2.2)
		batch.add_instance("RedMesas", mesa_m, mesa_mat, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(msc * 1.3, msc * rng.randf_range(0.9, 1.6), msc)), Vector3(mx, 22.0 * msc, mz)), 3000.0, false)

	for _c in range(210):
		var kx: float = rng.randf_range(1690.0, 4500.0)
		var kz: float = rng.randf_range(-1240.0, 1240.0)
		if absf(kz + 20.0) < 20.0 or absf(kx - cx) < 120.0 or Vector2(kx - 2945.0, kz + 255.0).length() < 80.0:
			continue
		var ksc: float = rng.randf_range(0.8, 1.55)
		var rot_y: float = rng.randf_range(0.0, TAU)
		var base_b := Basis(Vector3.UP, rot_y).scaled(Vector3(ksc, ksc, ksc))
		batch.add_instance("CactusTrunk", cac_trunk, cactus_mat, Transform3D(base_b, Vector3(kx, 2.3 * ksc, kz)), 680.0, false)
		var arm_l := Basis(Vector3.UP, rot_y) * Basis(Vector3.FORWARD, 0.35)
		batch.add_instance("CactusArmL", cac_arm, cactus_mat, Transform3D(arm_l.scaled(Vector3(ksc, ksc, ksc)), Vector3(kx, 2.5 * ksc, kz) + Basis(Vector3.UP, rot_y) * Vector3(-0.78 * ksc, 0.0, 0.0)), 520.0, false)
		var arm_r := Basis(Vector3.UP, rot_y) * Basis(Vector3.FORWARD, -0.35)
		batch.add_instance("CactusArmR", cac_arm, cactus_mat, Transform3D(arm_r.scaled(Vector3(ksc, ksc, ksc)), Vector3(kx, 2.9 * ksc, kz) + Basis(Vector3.UP, rot_y) * Vector3(0.78 * ksc, 0.0, 0.0)), 520.0, false)

	batch.flush(ds, "BatchedDesertProps")
	streamer.register_chunk("REGION_DESERT", ds, Vector3(cx, 0.0, 0.0), 900.0, 1100.0)

static func _build_pegunungan_dalam_kota(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var mc := Node3D.new()
	mc.name = "District_CITY_MOUNTAINS"
	world.add_child(mc)

	var inner_peaks: Array[Dictionary] = [
		{"name": "BukitBaratUtara", "pos": Vector3(-340.0, -0.5, -310.0), "span": Vector2(160.0, 145.0), "h": 58.0, "seed": 1101},
		{"name": "BukitTimurUtara", "pos": Vector3(340.0, -0.5, -310.0), "span": Vector2(165.0, 150.0), "h": 64.0, "seed": 1203},
		{"name": "BukitBaratSelatan", "pos": Vector3(-520.0, -0.5, 260.0), "span": Vector2(175.0, 165.0), "h": 54.0, "seed": 1307},
		{"name": "BukitTimurSelatan", "pos": Vector3(520.0, -0.5, 260.0), "span": Vector2(175.0, 165.0), "h": 60.0, "seed": 1409},
		{"name": "PuncakLuarBarat", "pos": Vector3(-560.0, -0.5, -280.0), "span": Vector2(180.0, 165.0), "h": 72.0, "seed": 1511},
		{"name": "PuncakLuarTimur", "pos": Vector3(560.0, -0.5, -280.0), "span": Vector2(180.0, 165.0), "h": 76.0, "seed": 1613},
	]
	for p: Dictionary in inner_peaks:
		var p_name: String = str(p["name"])
		var p_pos: Vector3 = p["pos"] as Vector3
		var p_span: Vector2 = p["span"] as Vector2
		var p_h: float = float(p["h"])
		var p_seed: int = int(p["seed"])
		NusantaraTerrainBuilder.add_mountain_range(mc, p_name, p_pos, p_span, p_h, mats, p_seed, 2200.0)

	streamer.register_chunk("CITY_MOUNTAINS", mc, Vector3(0.0, 0.0, -260.0), 850.0, 1020.0)

static func _build_pegunungan_nusantara(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var mt := Node3D.new()
	mt.name = "District_REGION_MOUNTAIN"
	world.add_child(mt)

	var rock_mat := mats.get_simple(Color(0.28, 0.30, 0.32), 0.92, 0.04)
	var snow_mat := mats.get_snow_peak()

	# 14 Puncak Alpine Bersalju (215 - 360 m), bersih dari koridor tol x=0 & z=-1400/-4200
	var alpine_peaks: Array[Dictionary] = [
		{"pos": Vector3(-420.0, 0.0, -1960.0), "r": 250.0, "h": 245.0},
		{"pos": Vector3(440.0, 0.0, -1980.0), "r": 260.0, "h": 265.0},
		{"pos": Vector3(-920.0, 0.0, -2380.0), "r": 320.0, "h": 310.0},
		{"pos": Vector3(940.0, 0.0, -2420.0), "r": 340.0, "h": 325.0},
		{"pos": Vector3(-1680.0, 0.0, -2200.0), "r": 310.0, "h": 280.0},
		{"pos": Vector3(1720.0, 0.0, -2260.0), "r": 320.0, "h": 290.0},
		{"pos": Vector3(-460.0, 0.0, -2960.0), "r": 300.0, "h": 340.0},
		{"pos": Vector3(480.0, 0.0, -3040.0), "r": 310.0, "h": 355.0},
		{"pos": Vector3(-1280.0, 0.0, -3350.0), "r": 360.0, "h": 360.0},
		{"pos": Vector3(1320.0, 0.0, -3380.0), "r": 350.0, "h": 345.0},
		{"pos": Vector3(-2400.0, 0.0, -2680.0), "r": 380.0, "h": 310.0},
		{"pos": Vector3(2420.0, 0.0, -2740.0), "r": 380.0, "h": 320.0},
		{"pos": Vector3(-310.0, 0.0, -3720.0), "r": 270.0, "h": 295.0},
		{"pos": Vector3(330.0, 0.0, -3740.0), "r": 275.0, "h": 305.0},
	]
	for i in range(alpine_peaks.size()):
		var ap: Dictionary = alpine_peaks[i]
		var ap_pos: Vector3 = ap["pos"] as Vector3
		var ap_r: float = float(ap["r"])
		var ap_h: float = float(ap["h"])
		_add_cone_peak(mt, "AlpinePeak_%d" % i, ap_pos, ap_r, ap_h, rock_mat, snow_mat, 0.36, 4800.0)

	# Air Terjun & Kolam Alpine (-148, 0, -1840)
	var cliff_mat := mats.get_simple(Color(0.24, 0.25, 0.26), 0.92)
	NusantaraDistrictHelper.add_solid_box(mt, "WaterfallCliff", Vector3(-148.0, 42.0, -1895.0), Vector3(68.0, 84.0, 48.0), cliff_mat, 2600.0)
	NusantaraDistrictHelper.add_mesh_only_box(mt, "WaterfallStream", Vector3(-148.0, 42.0, -1869.0), Vector3(14.0, 82.0, 1.8), mats.get_waterfall_foam(), 2400.0, Vector3.ZERO, false)
	var pool_mi := MeshInstance3D.new()
	pool_mi.name = "AlpinePool"
	var p_cyl := CylinderMesh.new()
	p_cyl.top_radius = 38.0; p_cyl.bottom_radius = 38.0; p_cyl.height = 0.1; p_cyl.radial_segments = 24
	pool_mi.mesh = p_cyl
	pool_mi.material_override = mats.get_alpine_water()
	pool_mi.position = Vector3(-148.0, 0.08, -1840.0)
	pool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool_mi.visibility_range_end = 2200.0
	mt.add_child(pool_mi)

	# Gardu Pandang Pegunungan (-38, 0, -1560) dengan Bangku Santai
	var wood_mat := mats.get_teak_wood(Color(0.68, 0.46, 0.26))
	var deck := Node3D.new()
	deck.name = "GarduPandang"
	deck.position = Vector3(-38.0, 0.0, -1560.0)
	mt.add_child(deck)
	NusantaraDistrictHelper.add_solid_box(deck, "DeckFloor", Vector3(0.0, 0.2, 0.0), Vector3(14.0, 0.4, 12.0), wood_mat, 420.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(deck, "DeckRoof", Vector3(0.0, 4.1, 0.0), Vector3(14.6, 0.36, 12.6), mats.get_simple(Color(0.32, 0.20, 0.14), 0.84), 480.0)
	for px: float in [-6.2, 6.2]:
		for pz: float in [-5.2, 5.2]:
			NusantaraDistrictHelper.add_solid_box(deck, "Post_%d_%d" % [int(px), int(pz)], Vector3(px, 2.15, pz), Vector3(0.38, 3.9, 0.38), wood_mat, 380.0)
	NusantaraDistrictHelper.add_solid_box(deck, "RailN", Vector3(0.0, 1.0, -5.8), Vector3(13.6, 0.16, 0.16), wood_mat, 320.0)
	NusantaraDistrictHelper.add_solid_box(deck, "RailW", Vector3(-6.8, 1.0, 0.0), Vector3(0.16, 0.16, 11.6), wood_mat, 320.0)
	_make_label_3d(deck, "GarduLabel", Vector3(0.0, 4.9, 6.1), "GARDU PANDANG PEGUNUNGAN", Color(0.88, 0.96, 1.0), 0.032, 0.0)
	_add_sit_bench(deck, "GarduBench", Vector3(0.0, 0.4, -3.6), 0.0, wood_mat, rock_mat)
	NusantaraDistrictHelper.add_item_shop(mt, "TokoAlpine", Vector3(24.0, 0.0, -1382.0), -90.0, "TOKO PEGUNUNGAN", mats)

	# Hutan Pinus Kaki Gunung (MultiMesh)
	var batch := NusantaraDistrictHelper.PropBatcher.new()
	var trunk_m := CylinderMesh.new()
	trunk_m.top_radius = 0.20; trunk_m.bottom_radius = 0.34; trunk_m.height = 5.5; trunk_m.radial_segments = 6
	var cone_m := CylinderMesh.new()
	cone_m.top_radius = 0.1; cone_m.bottom_radius = 3.2; cone_m.height = 9.8; cone_m.radial_segments = 7
	var bark_mat := mats.get_bark_material()
	var pine_mat := mats.get_pine_foliage()
	var rng := RandomNumberGenerator.new()
	rng.seed = 81045
	for _p in range(360):
		var tx: float = rng.randf_range(-1900.0, 1900.0)
		var tz: float = rng.randf_range(-3400.0, -1430.0)
		if absf(tx) < 24.0 or absf(tz + 1400.0) < 20.0 or absf(tz + 4200.0) < 20.0:
			continue
		if absf(tx + 38.0) < 20.0 and absf(tz + 1560.0) < 20.0:
			continue
		if Vector2(tx + 148.0, tz + 1840.0).length() < 55.0:
			continue
		var sc: float = rng.randf_range(0.85, 1.85)
		var tb := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc, sc, sc))
		batch.add_instance("PineTrunks", trunk_m, bark_mat, Transform3D(tb, Vector3(tx, 2.75 * sc, tz)), 1100.0, false)
		batch.add_instance("PineNeedles", cone_m, pine_mat, Transform3D(tb, Vector3(tx, 8.6 * sc, tz)), 1500.0, false)
	batch.flush(mt, "BatchedAlpinePines")

	streamer.register_chunk("REGION_MOUNTAIN", mt, Vector3(0.0, 0.0, -1560.0), 1150.0, 1380.0)

static func _build_illegal_gun_shop(parent: Node3D, base_pos: Vector3, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = "TokoSenjataGurun"
	root.position = base_pos
	parent.add_child(root)

	var gravel_mat := mats.get_simple(Color(0.56, 0.46, 0.34), 0.94)
	var wall_mat := mats.get_simple(Color(0.46, 0.38, 0.28), 0.88)
	var trim_mat := mats.get_simple(Color(0.18, 0.16, 0.15), 0.62, 0.45)
	var floor_mat := mats.get_simple(Color(0.16, 0.15, 0.15), 0.78, 0.12)
	var steel_mat := mats.get_simple(Color(0.12, 0.13, 0.16), 0.35, 0.82)
	var crate_mat := mats.get_teak_wood(Color(0.44, 0.31, 0.17))
	var counter_mat := mats.get_simple(Color(0.24, 0.18, 0.13), 0.68, 0.25)

	var neon_red := StandardMaterial3D.new()
	neon_red.albedo_color = Color(0.95, 0.22, 0.16)
	neon_red.emission_enabled = true
	neon_red.emission = Color(0.95, 0.22, 0.16)
	neon_red.emission_energy_multiplier = 2.6

	var warm_amber := StandardMaterial3D.new()
	warm_amber.albedo_color = Color(1.0, 0.72, 0.26)
	warm_amber.emission_enabled = true
	warm_amber.emission = Color(1.0, 0.65, 0.20)
	warm_amber.emission_energy_multiplier = 2.2

	# Landasan kerikil & jalur masuk dari jalan raya gurun
	NusantaraDistrictHelper.add_solid_box(root, "GunShopPad", Vector3(0.0, 0.02, -3.5), Vector3(19.0, 0.04, 21.0), gravel_mat, 900.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "GunShopSpurPath", Vector3(0.0, 0.02, -26.0), Vector3(8.5, 0.04, 34.0), gravel_mat, 900.0, Vector3.ZERO, false)

	# Lantai & atap bunker (14 x 12 x 4.4 m)
	NusantaraDistrictHelper.add_solid_box(root, "InteriorFloor", Vector3(0.0, 0.08, 0.0), Vector3(14.0, 0.16, 12.0), floor_mat, 520.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "BunkerRoof", Vector3(0.0, 4.45, 0.0), Vector3(14.8, 0.42, 12.8), trim_mat, 640.0)
	NusantaraDistrictHelper.add_solid_box(root, "FrontAwning", Vector3(0.0, 3.35, -7.2), Vector3(12.6, 0.18, 2.8), trim_mat, 520.0, Vector3(8.0, 0.0, 0.0))
	# Dinding belakang, kiri, & kanan
	NusantaraDistrictHelper.add_solid_box(root, "BackWall", Vector3(0.0, 2.2, 5.8), Vector3(14.0, 4.4, 0.42), wall_mat, 640.0)
	NusantaraDistrictHelper.add_solid_box(root, "LeftWall", Vector3(-6.8, 2.2, 0.0), Vector3(0.42, 4.4, 12.0), wall_mat, 640.0)
	NusantaraDistrictHelper.add_solid_box(root, "RightWall", Vector3(6.8, 2.2, 0.0), Vector3(0.42, 4.4, 12.0), wall_mat, 640.0)
	# Dinding depan terbelah dengan PINTU MASUK TERBUKA lebar 3.6m x tinggi 3.0m
	NusantaraDistrictHelper.add_solid_box(root, "FrontWallL", Vector3(-4.4, 2.2, -5.8), Vector3(5.2, 4.4, 0.42), wall_mat, 640.0)
	NusantaraDistrictHelper.add_solid_box(root, "FrontWallR", Vector3(4.4, 2.2, -5.8), Vector3(5.2, 4.4, 0.42), wall_mat, 640.0)
	NusantaraDistrictHelper.add_solid_box(root, "DoorLintel", Vector3(0.0, 3.7, -5.8), Vector3(3.8, 1.4, 0.46), wall_mat, 640.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "DoorFrameL", Vector3(-1.82, 1.5, -5.8), Vector3(0.18, 3.0, 0.56), trim_mat, 380.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "DoorFrameR", Vector3(1.82, 1.5, -5.8), Vector3(0.18, 3.0, 0.56), trim_mat, 380.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "DoorNeonTop", Vector3(0.0, 3.08, -6.1), Vector3(3.8, 0.14, 0.14), neon_red, 360.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "AwningStrip", Vector3(0.0, 3.22, -8.55), Vector3(11.6, 0.10, 0.10), warm_amber, 420.0, Vector3.ZERO, false)

	_make_label_3d(root, "GunShopTitle", Vector3(0.0, 4.05, -6.32), "TOKO SENJATA GURUN", Color(1.0, 0.34, 0.24), 0.036, 180.0)
	_make_label_3d(root, "GunShopSub", Vector3(0.0, 3.55, -6.32), "PASAR GELAP • BUKA 24 JAM", Color(1.0, 0.78, 0.32), 0.022, 180.0)

	# Rak senjata dinding belakang (display 3D pistol & senapan)
	NusantaraDistrictHelper.add_solid_box(root, "RearRackBoard", Vector3(0.0, 2.25, 5.42), Vector3(8.8, 2.3, 0.14), trim_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RearRackGlow", Vector3(0.0, 3.45, 5.28), Vector3(8.4, 0.08, 0.12), warm_amber, 240.0, Vector3.ZERO, false)
	for rx: float in [-3.1, -1.5, 0.0, 1.5, 3.1]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "RifleDisp_%d" % int(rx * 10.0), Vector3(rx, 2.55, 5.28), Vector3(1.15, 0.14, 0.08), steel_mat, 180.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "RifleStock_%d" % int(rx * 10.0), Vector3(rx - 0.45, 2.45, 5.28), Vector3(0.32, 0.18, 0.09), crate_mat, 180.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "PistolDisp_%d" % int(rx * 10.0), Vector3(rx, 1.85, 5.28), Vector3(0.34, 0.18, 0.07), steel_mat, 160.0, Vector3.ZERO, false)

	# Rak senjata samping kiri
	NusantaraDistrictHelper.add_solid_box(root, "SideRackBoard", Vector3(-6.4, 2.1, 0.6), Vector3(0.16, 2.1, 5.8), trim_mat, 260.0, Vector3.ZERO, false)
	for rz: float in [-1.2, 0.4, 2.0]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "SideWeapon_%d" % int(rz * 10.0), Vector3(-6.22, 2.35, rz), Vector3(0.08, 0.15, 1.1), steel_mat, 160.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "SideRackStrip", Vector3(-6.25, 3.22, 0.6), Vector3(0.10, 0.08, 5.4), neon_red, 220.0, Vector3.ZERO, false)

	# Tumpukan peti amunisi kayu di sisi kanan
	NusantaraDistrictHelper.add_solid_box(root, "AmmoCrate_1", Vector3(4.9, 0.48, 2.6), Vector3(1.9, 0.96, 1.25), crate_mat, 240.0)
	NusantaraDistrictHelper.add_solid_box(root, "AmmoCrate_2", Vector3(4.8, 1.32, 2.7), Vector3(1.4, 0.72, 1.0), crate_mat, 220.0, Vector3(0.0, 12.0, 0.0))
	NusantaraDistrictHelper.add_solid_box(root, "AmmoCrate_3", Vector3(4.9, 0.42, -1.6), Vector3(1.5, 0.84, 1.1), crate_mat, 220.0, Vector3(0.0, -8.0, 0.0))
	NusantaraDistrictHelper.add_solid_box(root, "AmmoCrate_4", Vector3(-4.8, 0.44, 3.6), Vector3(1.8, 0.88, 1.15), crate_mat, 220.0)

	# Meja kasir pembayaran & display kaca peluru
	NusantaraDistrictHelper.add_solid_box(root, "CashierCounter", Vector3(0.0, 0.56, 2.15), Vector3(6.8, 1.12, 0.95), counter_mat, 320.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CounterTop", Vector3(0.0, 1.14, 2.15), Vector3(7.0, 0.08, 1.12), trim_mat, 260.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CounterTrimGlow", Vector3(0.0, 0.92, 1.66), Vector3(6.4, 0.08, 0.06), warm_amber, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CashRegister", Vector3(1.9, 1.34, 2.15), Vector3(0.62, 0.34, 0.52), steel_mat, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CounterPistolBox", Vector3(-1.4, 1.24, 2.10), Vector3(0.85, 0.14, 0.48), steel_mat, 180.0, Vector3.ZERO, false)

	# Pencahayaan dalam ruangan (hemat performa Android — emissive strips + 1 OmniLight hangat)
	for lx: float in [-3.4, 3.4]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "CeilLight_%d" % int(lx * 10.0), Vector3(lx, 4.18, 0.0), Vector3(2.8, 0.08, 0.28), warm_amber, 260.0, Vector3.ZERO, false)
	var interior_light := OmniLight3D.new()
	interior_light.light_color = Color(1.0, 0.72, 0.36)
	interior_light.light_energy = 1.65
	interior_light.omni_range = 14.0
	interior_light.shadow_enabled = false
	interior_light.position = Vector3(0.0, 3.7, 0.8)
	root.add_child(interior_light)

	# NPC Kasir Penjual Senjata berdiri di belakang meja kasir menghadap pintu masuk (-Z)
	var seller := CharacterAnimator.new()
	seller.name = "GunShopSellerNPC"
	seller.follow_global_profile = false
	seller.position = Vector3(0.0, 0.16, 3.55)
	seller.rotation.y = 0.0
	root.add_child(seller)
	seller.set_npc_appearance(1, Color(0.14, 0.14, 0.16), Color(0.20, 0.18, 0.14), 1, Color(0.08, 0.06, 0.05), false)

	# Trigger interaksi pembelian senjata
	var shop_area := InteractableObject.new()
	shop_area.name = "GunShopInteract"
	shop_area.interact_type = InteractableObject.InteractType.INFO
	shop_area.prompt_label = "Beli Senjata (Pasar Gelap)"
	shop_area.info_title = "TOKO SENJATA GURUN"
	shop_area.info_message = "Pilih senjata atau amunisi dari pedagang pasar gelap Kota Oasis."
	shop_area.set_meta("rp_action", "OPEN_GUN_SHOP")
	shop_area.position = Vector3(0.0, 1.1, 1.05)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.2
	cs.shape = sph
	shop_area.add_child(cs)
	root.add_child(shop_area)

static func _build_insurance_office(
	parent: Node3D,
	o_name: String,
	base_pos: Vector3,
	rot_y_deg: float,
	depot_key: String,
	label_title: String,
	label_sub: String,
	mats: NusantaraPBRMaterials,
	accent_col: Color = Color(0.14, 0.68, 0.92)
) -> void:
	var root := Node3D.new()
	root.name = o_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var w: float = 14.0
	var h: float = 4.9
	var d: float = 11.5
	var floor_mat := mats.get_simple(Color(0.84, 0.88, 0.92), 0.38, 0.08)
	var wall_mat := mats.get_building_concrete(Color(0.92, 0.95, 0.98))
	var trim_mat := mats.get_simple(Color(0.12, 0.22, 0.34), 0.44, 0.42)
	var accent_mat := mats.get_simple(accent_col, 0.32, 0.22)
	var apron_mat := mats.get_simple(Color(0.20, 0.22, 0.25), 0.82, 0.06)
	var bay_line_mat := mats.get_simple(Color(0.96, 0.82, 0.18), 0.60, 0.05)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.56, 0.84, 0.98, 0.28)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.06
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var sign_glow := StandardMaterial3D.new()
	sign_glow.albedo_color = accent_col
	sign_glow.emission_enabled = true
	sign_glow.emission = accent_col
	sign_glow.emission_energy_multiplier = 1.75

	# Pelataran parkir klaim asuransi (rata menghubungkan bangunan tepat ke tepi jalan raya)
	NusantaraDistrictHelper.add_solid_box(root, "ClaimApron", Vector3(0.0, 0.03, d * 0.5 + 20.6), Vector3(17.5, 0.05, 41.2), apron_mat, 420.0, Vector3.ZERO, false)
	# Garis marka kotak bay pengambilan kendaraan (sekitar local z = 26 -> world x = +-2828)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BayLineL", Vector3(-3.8, 0.062, d * 0.5 + 20.0), Vector3(0.18, 0.012, 8.6), bay_line_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BayLineR", Vector3(3.8, 0.062, d * 0.5 + 20.0), Vector3(0.18, 0.012, 8.6), bay_line_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BayLineBack", Vector3(0.0, 0.062, d * 0.5 + 15.8), Vector3(7.7, 0.012, 0.18), bay_line_mat, 220.0, Vector3.ZERO, false)
	_make_ground_label_3d(root, "BaySign", Vector3(0.0, 0.076, d * 0.5 + 20.0), "AREA KLAIM", Color(0.98, 0.88, 0.24), 0.028, 0.0)

	# Lantai + Ramp Masuk + Atap + Kanopi Depan
	NusantaraDistrictHelper.add_solid_box(root, "Floor", Vector3(0.0, 0.10, 0.0), Vector3(w, 0.20, d), floor_mat, 320.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "EntryRamp", Vector3(0.0, 0.06, d * 0.5 + 0.85), Vector3(5.2, 0.12, 1.7), floor_mat, 200.0, Vector3(2.5, 0.0, 0.0), false)
	NusantaraDistrictHelper.add_solid_box(root, "Roof", Vector3(0.0, h + 0.22, 0.0), Vector3(w + 0.9, 0.44, d + 0.9), trim_mat, 420.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofBand", Vector3(0.0, h + 0.12, d * 0.5 + 0.48), Vector3(w + 0.92, 0.34, 0.18), accent_mat, 360.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "FrontAwning", Vector3(0.0, 3.65, d * 0.5 + 1.55), Vector3(w - 1.4, 0.22, 3.1), trim_mat, 300.0, Vector3(6.0, 0.0, 0.0))
	NusantaraDistrictHelper.add_mesh_only_box(root, "SignBar", Vector3(0.0, 4.45, d * 0.5 + 0.30), Vector3(10.6, 0.88, 0.24), sign_glow, 380.0, Vector3.ZERO, false)
	_make_label_3d(root, "SignTitle", Vector3(0.0, 4.55, d * 0.5 + 0.52), label_title, Color(1.0, 1.0, 1.0), 0.026, 0.0)
	_make_label_3d(root, "SignSub", Vector3(0.0, 4.08, d * 0.5 + 0.52), label_sub, Color(0.86, 0.96, 1.0), 0.017, 0.0)

	# Dinding belakang, samping berkaca, dan depan terbuka 3.6m
	NusantaraDistrictHelper.add_solid_box(root, "BackWall", Vector3(0.0, h * 0.5, -d * 0.5 + 0.2), Vector3(w, h, 0.4), wall_mat, 320.0)
	for sx: float in [-1.0, 1.0]:
		var px: float = sx * (w * 0.5 - 0.2)
		NusantaraDistrictHelper.add_solid_box(root, "SideLow_%d" % int(sx), Vector3(px, 0.72, 0.0), Vector3(0.36, 1.44, d), wall_mat, 280.0)
		NusantaraDistrictHelper.add_solid_box(root, "SideHigh_%d" % int(sx), Vector3(px, h - 0.58, 0.0), Vector3(0.36, 1.16, d), wall_mat, 280.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "SideGlass_%d" % int(sx), Vector3(px, 2.38, 0.0), Vector3(0.08, 2.25, d - 1.2), glass_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_solid_box(root, "FrontLow_%d" % int(sx), Vector3(sx * 4.4, 0.72, d * 0.5 - 0.2), Vector3(5.2, 1.44, 0.36), wall_mat, 280.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "FrontGlass_%d" % int(sx), Vector3(sx * 4.4, 2.38, d * 0.5 - 0.2), Vector3(4.8, 2.25, 0.08), glass_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_solid_box(root, "Pillar_%d" % int(sx), Vector3(sx * (w * 0.5 - 0.30), h * 0.5, d * 0.5 - 0.30), Vector3(0.62, h, 0.62), trim_mat, 320.0)

	# Loket Pelayanan Asuransi + NPC Petugas
	NusantaraDistrictHelper.add_solid_box(root, "ServiceCounter", Vector3(0.0, 0.64, -2.0), Vector3(7.0, 1.08, 1.15), trim_mat, 200.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CounterTop", Vector3(0.0, 1.20, -2.0), Vector3(7.2, 0.09, 1.3), accent_mat, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "WaitBench", Vector3(-4.2, 0.42, 2.2), Vector3(2.4, 0.48, 0.75), accent_mat, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "InfoBoard", Vector3(4.4, 1.9, -d * 0.5 + 0.52), Vector3(3.2, 1.8, 0.12), trim_mat, 160.0, Vector3.ZERO, false)
	_make_label_3d(root, "InfoText", Vector3(4.4, 2.0, -d * 0.5 + 0.62), "KLAIM ASURANSI\nMAKS. 3x / MOBIL", Color(0.86, 0.96, 1.0), 0.015, 0.0)

	var officer := CharacterAnimator.new()
	officer.name = "InsuranceOfficerNPC"
	officer.follow_global_profile = false
	officer.position = Vector3(0.0, 0.20, -3.35)
	officer.rotation.y = PI
	root.add_child(officer)
	officer.set_npc_appearance(0, Color(0.10, 0.36, 0.62), Color(0.12, 0.14, 0.18), 0, Color(0.10, 0.08, 0.06), false)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 3.85, 0.6)
	light.light_color = Color(0.86, 0.95, 1.0)
	light.light_energy = 1.6
	light.omni_range = 14.5
	light.shadow_enabled = false
	root.add_child(light)

	var rp_act := "OPEN_INSURANCE_HUTAN" if depot_key == "hutan" else "OPEN_INSURANCE_GURUN"
	NusantaraDistrictHelper.add_roleplay_marker(
		root,
		o_name + "_Marker",
		Vector3(0.0, 0.20, -0.35),
		"Klaim Asuransi Kendaraan",
		"%s (%s)" % [label_title, label_sub],
		"Tebus kendaraan yang meledak atau masuk air. Dibatasi maksimal 3 kali klaim per kendaraan.",
		accent_col,
		rp_act
	)

static func _build_garkot_lot(
	parent: Node3D,
	g_name: String,
	center_pos: Vector3,
	rot_y_deg: float,
	garkot_key: String,
	label_title: String,
	label_sub: String,
	lot_w: float,
	lot_d: float,
	driveway_len: float,
	bays_per_side: int,
	mats: NusantaraPBRMaterials
) -> void:
	var root := Node3D.new()
	root.name = g_name
	root.position = center_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var accent_col := Color(0.08, 0.80, 0.50)
	var asphalt_mat := mats.get_simple(Color(0.17, 0.19, 0.22), 0.84, 0.05)
	var curb_mat := mats.get_building_concrete(Color(0.68, 0.70, 0.72))
	var white_line_mat := mats.get_simple(Color(0.95, 0.96, 0.98), 0.55, 0.04)
	var yellow_line_mat := mats.get_simple(Color(0.98, 0.82, 0.16), 0.55, 0.04)
	var frame_mat := mats.get_simple(Color(0.11, 0.16, 0.20), 0.44, 0.58)
	var booth_wall_mat := mats.get_building_concrete(Color(0.88, 0.92, 0.90))
	var accent_mat := mats.get_simple(accent_col, 0.34, 0.18)

	var sign_glow := StandardMaterial3D.new()
	sign_glow.albedo_color = accent_col
	sign_glow.emission_enabled = true
	sign_glow.emission = accent_col
	sign_glow.emission_energy_multiplier = 1.65

	# Lahan parkir aspal + akses driveway rata menyambung ke tepi jalan raya
	NusantaraDistrictHelper.add_solid_box(root, "GarkotAsphalt", Vector3(0.0, 0.030, 0.0), Vector3(lot_w, 0.050, lot_d), asphalt_mat, 600.0, Vector3.ZERO, false)
	if driveway_len > 0.2:
		var drive_w: float = minf(lot_w - 4.0, 12.0)
		var drive_z: float = lot_d * 0.5 + driveway_len * 0.5
		NusantaraDistrictHelper.add_solid_box(root, "GarkotDriveway", Vector3(0.0, 0.028, drive_z), Vector3(drive_w, 0.048, driveway_len), asphalt_mat, 520.0, Vector3.ZERO, false)
		# Marka garis tepi & tengah driveway (kuning putus-putus + putih tepi)
		for sx: float in [-1.0, 1.0]:
			NusantaraDistrictHelper.add_mesh_only_box(root, "DriveEdge_%d" % int(sx), Vector3(sx * (drive_w * 0.5 - 0.25), 0.064, drive_z), Vector3(0.18, 0.010, driveway_len), white_line_mat, 280.0, Vector3.ZERO, false)
		var dash_step: float = 2.6
		var d_z: float = lot_d * 0.5 + 1.1
		var d_idx: int = 0
		while d_z < lot_d * 0.5 + driveway_len - 0.6:
			var seg_len: float = minf(1.3, lot_d * 0.5 + driveway_len - d_z)
			NusantaraDistrictHelper.add_mesh_only_box(root, "DriveDash_%d" % d_idx, Vector3(0.0, 0.064, d_z + seg_len * 0.5), Vector3(0.16, 0.010, seg_len), yellow_line_mat, 260.0, Vector3.ZERO, false)
			d_z += dash_step
			d_idx += 1

	# Pembatas beton (curb) keliling belakang & samping (sisi depan terbuka lebar)
	var hw: float = lot_w * 0.5
	var hd: float = lot_d * 0.5
	NusantaraDistrictHelper.add_solid_box(root, "CurbBack", Vector3(0.0, 0.24, -hd + 0.22), Vector3(lot_w, 0.44, 0.44), curb_mat, 380.0)
	NusantaraDistrictHelper.add_solid_box(root, "CurbLeft", Vector3(-hw + 0.22, 0.24, 0.0), Vector3(0.44, 0.44, lot_d), curb_mat, 380.0)
	NusantaraDistrictHelper.add_solid_box(root, "CurbRight", Vector3(hw - 0.22, 0.24, 0.0), Vector3(0.44, 0.44, lot_d), curb_mat, 380.0)
	var wing_w: float = maxf(2.0, (lot_w - minf(lot_w - 4.0, 12.0)) * 0.5)
	for sx: float in [-1.0, 1.0]:
		NusantaraDistrictHelper.add_solid_box(root, "CurbFront_%d" % int(sx), Vector3(sx * (hw - wing_w * 0.5), 0.24, hd - 0.22), Vector3(wing_w, 0.44, 0.44), curb_mat, 360.0)

	# Garis marka tepi dalam putih keliling
	NusantaraDistrictHelper.add_mesh_only_box(root, "BorderBack", Vector3(0.0, 0.064, -hd + 0.68), Vector3(lot_w - 1.2, 0.010, 0.16), white_line_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BorderLeft", Vector3(-hw + 0.68, 0.064, 0.0), Vector3(0.16, 0.010, lot_d - 1.2), white_line_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BorderRight", Vector3(hw - 0.68, 0.064, 0.0), Vector3(0.16, 0.010, lot_d - 1.2), white_line_mat, 280.0, Vector3.ZERO, false)

	# Marka garis lane tengah (kuning putus-putus + dua garis bahu hijau tipis)
	var lane_len: float = lot_d - 3.6
	var lane_z: float = -hd + 2.4
	var l_idx: int = 0
	while lane_z < hd - 2.0:
		var l_seg: float = minf(1.9, hd - 2.0 - lane_z)
		NusantaraDistrictHelper.add_mesh_only_box(root, "CenterLane_%d" % l_idx, Vector3(0.0, 0.064, lane_z + l_seg * 0.5), Vector3(0.18, 0.010, l_seg), yellow_line_mat, 280.0, Vector3.ZERO, false)
		lane_z += 3.6
		l_idx += 1
	for sx: float in [-1.0, 1.0]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "LaneGuide_%d" % int(sx), Vector3(sx * 3.8, 0.064, 0.0), Vector3(0.12, 0.010, lane_len), accent_mat, 280.0, Vector3.ZERO, false)

	# Panah penunjuk arah Masuk (kiri) & Keluar (kanan) di atas lane
	for arrow_z: float in [-hd + 7.5, hd - 6.0]:
		# Masuk (menuju -Z)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowInStem_%d" % int(arrow_z), Vector3(-1.85, 0.065, arrow_z + 0.5), Vector3(0.26, 0.010, 1.8), white_line_mat, 240.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowInL_%d" % int(arrow_z), Vector3(-2.22, 0.065, arrow_z - 0.35), Vector3(0.22, 0.010, 1.05), white_line_mat, 240.0, Vector3(0.0, -35.0, 0.0), false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowInR_%d" % int(arrow_z), Vector3(-1.48, 0.065, arrow_z - 0.35), Vector3(0.22, 0.010, 1.05), white_line_mat, 240.0, Vector3(0.0, 35.0, 0.0), false)
		# Keluar (menuju +Z)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowOutStem_%d" % int(arrow_z), Vector3(1.85, 0.065, arrow_z - 0.5), Vector3(0.26, 0.010, 1.8), white_line_mat, 240.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowOutL_%d" % int(arrow_z), Vector3(1.48, 0.065, arrow_z + 0.35), Vector3(0.22, 0.010, 1.05), white_line_mat, 240.0, Vector3(0.0, 35.0, 0.0), false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ArrowOutR_%d" % int(arrow_z), Vector3(2.22, 0.065, arrow_z + 0.35), Vector3(0.22, 0.010, 1.05), white_line_mat, 240.0, Vector3(0.0, -35.0, 0.0), false)

	# Marka petak parkir (P1..P6) + wheel stop kuning di kiri & kanan lane tengah
	var bay_usable_d: float = lot_d - 6.8
	var bay_pitch: float = bay_usable_d / float(bays_per_side)
	var bay_depth: float = maxf(4.6, hw - 4.55)
	var bay_center_x: float = hw - 0.9 - bay_depth * 0.5
	var bay_num: int = 1
	for sx: float in [-1.0, 1.0]:
		var z_start: float = -bay_usable_d * 0.5
		for bi in range(bays_per_side + 1):
			var div_z: float = z_start + float(bi) * bay_pitch
			NusantaraDistrictHelper.add_mesh_only_box(root, "BayDiv_%d_%d" % [int(sx), bi], Vector3(sx * bay_center_x, 0.064, div_z), Vector3(bay_depth, 0.010, 0.16), white_line_mat, 280.0, Vector3.ZERO, false)
		for bi in range(bays_per_side):
			var bz: float = z_start + (float(bi) + 0.5) * bay_pitch
			var stop_x: float = sx * (hw - 1.55)
			NusantaraDistrictHelper.add_solid_box(root, "WheelStop_%d_%d" % [int(sx), bi], Vector3(stop_x, 0.125, bz), Vector3(0.30, 0.14, minf(2.4, bay_pitch * 0.52)), yellow_line_mat, 220.0)
			_make_ground_label_3d(root, "BayLbl_%d" % bay_num, Vector3(sx * (bay_center_x - 0.2), 0.075, bz), "P%d" % bay_num, Color(0.95, 0.98, 0.95), 0.028, 0.0)
			bay_num += 1

	# Label marka aspal datar di area masuk lane (tidak berdiri melintang di tengah jalan)
	_make_ground_label_3d(root, "LaneHintMain", Vector3(0.0, 0.076, hd - 5.2), "GARASI KOTA", Color(0.32, 0.98, 0.68), 0.024, 0.0)
	_make_ground_label_3d(root, "LaneHintSub", Vector3(0.0, 0.076, hd - 3.6), "KLAKSON SIMPAN • TOMBOL AMBIL", Color(0.98, 0.94, 0.42), 0.013, 0.0)

	# Gerbang Portal Baja GARKOT di mulut masuk (tinggi aman 5.0m untuk bus/truk)
	var gate_half_w: float = minf(hw - 1.4, 6.2)
	var gate_z: float = hd - 1.1
	for sx: float in [-1.0, 1.0]:
		NusantaraDistrictHelper.add_solid_box(root, "GatePillar_%d" % int(sx), Vector3(sx * gate_half_w, 2.55, gate_z), Vector3(0.48, 5.1, 0.48), frame_mat, 380.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "GateStripe_%d" % int(sx), Vector3(sx * gate_half_w, 1.45, gate_z), Vector3(0.54, 0.42, 0.54), accent_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "GateBeam", Vector3(0.0, 5.05, gate_z), Vector3(gate_half_w * 2.0 + 1.0, 0.95, 0.68), frame_mat, 420.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "GateGlow", Vector3(0.0, 5.05, gate_z + 0.36), Vector3(gate_half_w * 2.0 + 0.2, 0.72, 0.08), sign_glow, 400.0, Vector3.ZERO, false)
	_make_label_3d(root, "GateTitle", Vector3(0.0, 5.16, gate_z + 0.46), label_title, Color(1.0, 1.0, 1.0), 0.028, 0.0)
	_make_label_3d(root, "GateSub", Vector3(0.0, 4.78, gate_z + 0.46), label_sub, Color(0.90, 1.0, 0.95), 0.016, 0.0)

	# Pos Penjaga Garkot kecil di sudut depan kanan + NPC Petugas
	var booth_pos := Vector3(hw - 1.75, 0.0, hd - 2.35)
	if lot_w >= 20.0:
		NusantaraDistrictHelper.add_solid_box(root, "GuardBoothBase", booth_pos + Vector3(0.0, 0.65, 0.0), Vector3(2.1, 1.25, 2.2), booth_wall_mat, 240.0)
		NusantaraDistrictHelper.add_solid_box(root, "GuardBoothRoof", booth_pos + Vector3(0.0, 2.55, 0.0), Vector3(2.5, 0.22, 2.6), frame_mat, 240.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "GuardBoothTrim", booth_pos + Vector3(0.0, 2.42, 0.0), Vector3(2.54, 0.14, 2.64), accent_mat, 220.0, Vector3.ZERO, false)
		for bsx: float in [-0.95, 0.95]:
			for bsz: float in [-1.0, 1.0]:
				NusantaraDistrictHelper.add_solid_box(root, "BoothPost_%d_%d" % [int(bsx * 10), int(bsz)], booth_pos + Vector3(bsx, 1.88, bsz), Vector3(0.14, 1.22, 0.14), frame_mat, 180.0)
		var guard := CharacterAnimator.new()
		guard.name = "GarkotAttendantNPC"
		guard.follow_global_profile = false
		guard.position = booth_pos + Vector3(-1.85, 0.06, -0.2)
		guard.rotation.y = -PI * 0.5
		root.add_child(guard)
		guard.set_npc_appearance(1, Color(0.08, 0.56, 0.36), Color(0.14, 0.16, 0.18), 0, Color(0.12, 0.09, 0.07), false)

	# Lampu sorot area parkir (ringan tanpa shadow)
	for lx: float in [-hw + 1.4, hw - 1.4]:
		NusantaraDistrictHelper.add_solid_box(root, "LampPole_%d" % int(lx), Vector3(lx, 2.3, -hd + 1.2), Vector3(0.18, 4.6, 0.18), frame_mat, 280.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "LampHead_%d" % int(lx), Vector3(lx, 4.65, -hd + 1.5), Vector3(0.62, 0.18, 0.44), sign_glow, 260.0, Vector3.ZERO, false)
	var lot_light := OmniLight3D.new()
	lot_light.position = Vector3(0.0, 4.8, 0.0)
	lot_light.light_color = Color(0.88, 1.0, 0.94)
	lot_light.light_energy = 1.65
	lot_light.omni_range = maxf(lot_w, lot_d) * 0.95
	lot_light.shadow_enabled = false
	root.add_child(lot_light)

	var rp_act := "OPEN_GARKOT_" + garkot_key.to_upper()
	NusantaraDistrictHelper.add_roleplay_marker(
		root,
		g_name + "_Marker",
		Vector3(0.0, 0.08, 0.0),
		"Buka Garasi Kota",
		"%s (%s)" % [label_title, label_sub],
		"Tekan Klakson [H] saat berkendara di area parkir ini untuk menyimpan kendaraan otomatis. Saat berjalan kaki di dalam area parkir, tekan tombol GARASI KOTA untuk membuka tabel kendaraan tersimpan & mengeluarkannya tepat di depan Anda.",
		accent_col,
		rp_act
	)


