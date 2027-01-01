class_name NusantaraCivicBuildings
extends RefCounted

## Pembangun Gedung Layanan Publik Downtown yang Bisa Dimasuki Langsung (Walk-In Interiors):
## - Rumah Sakit Nusantara (Lobi, Ruang IGD + Bed/Infus/EKG, Loker Perawat, & Apotek)
## - Kantor Polisi / Polres (Lobi SPKT, Ruang Loker Taktis, Ruang Briefing, & Sel Penjara)
## - Bank Nusantara Pusat (Aula Nasabah + Mesin ATM, Loket Teller Antipeluru, Ruang Manajer, & Ruang Brankas)
## Seluruh bangunan menggunakan dinding bersegmen & pintu kaca terbuka lebar + lampu interior agar
## pemain dapat berjalan langsung dari trotoar ke dalam ruangan tanpa layar loading.

static func _add_marker(
	parent: Node3D,
	m_name: String,
	local_pos: Vector3,
	prompt: String,
	title: String,
	message: String,
	marker_color: Color,
	rp_action: String
) -> InteractableObject:
	return NusantaraDistrictHelper.add_roleplay_marker(parent, m_name, local_pos, prompt, title, message, marker_color, rp_action)

static func _add_bench_sit(parent: Node3D, s_name: String, local_pos: Vector3, rot_y_deg: float, bench_mat: Material, leg_mat: Material) -> void:
	NusantaraDistrictHelper.add_solid_box(parent, s_name + "_Seat", local_pos + Vector3(0, 0.42, 0), Vector3(1.75, 0.08, 0.52), bench_mat, 75.0, Vector3(0, rot_y_deg, 0))
	NusantaraDistrictHelper.add_mesh_only_box(parent, s_name + "_Legs", local_pos + Vector3(0, 0.21, 0), Vector3(1.55, 0.42, 0.36), leg_mat, 65.0, Vector3(0, rot_y_deg, 0), false)
	var sit := InteractableObject.new()
	sit.name = s_name + "_Interact"
	sit.interact_type = InteractableObject.InteractType.SIT_BENCH
	sit.prompt_label = "Duduk di Kursi"
	sit.position = local_pos
	sit.rotation_degrees = Vector3(0, rot_y_deg, 0)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.15
	cs.shape = sph
	sit.add_child(cs)
	parent.add_child(sit)

static func _add_interior_light(parent: Node3D, l_name: String, local_pos: Vector3, col: Color, energy: float = 1.4, range_m: float = 14.5) -> void:
	var light := OmniLight3D.new()
	light.name = l_name
	light.position = local_pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.25
	light.shadow_enabled = false
	parent.add_child(light)

static func _make_window_glass(mats: NusantaraPBRMaterials, tint: Color) -> StandardMaterial3D:
	if mats != null and mats.has_method("get_window_glass"):
		return mats.get_window_glass(tint)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(tint.r, tint.g, tint.b, 0.28)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.08
	g.metallic = 0.18
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	return g

static func _build_shell(
	root: Node3D,
	w: float,
	h: float,
	d: float,
	floor_mat: Material,
	wall_mat: Material,
	trim_mat: Material,
	glass_mat: Material,
	ramp_mat: Material,
	door_w: float = 4.0,
	door_h: float = 3.2
) -> void:
	# Lantai interior rata tanah/aspal (permukaan atas pada y = 0.10, dasar tertanam di y = -0.20) + Ramp rata menyambung ke plaza
	NusantaraDistrictHelper.add_solid_box(root, "InteriorFloor", Vector3(0, -0.05, 0), Vector3(w, 0.30, d), floor_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "EntryRamp", Vector3(0, -0.02, d * 0.5 + 1.05), Vector3(door_w + 1.8, 0.24, 2.2), ramp_mat, 140.0, Vector3.ZERO, false)

	# Atap + Plafon + Parapet Atap
	NusantaraDistrictHelper.add_solid_box(root, "CeilingRoof", Vector3(0, h + 0.18, 0), Vector3(w + 0.4, 0.36, d + 0.4), trim_mat, 280.0, Vector3.ZERO, true)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofParapet", Vector3(0, h + 0.56, 0), Vector3(w + 0.65, 0.48, d + 0.65), trim_mat, 260.0, Vector3.ZERO, false)

	var wall_t := 0.38
	var half_w := w * 0.5
	var half_d := d * 0.5

	# Dinding Belakang (-Z) berjendela
	NusantaraDistrictHelper.add_solid_box(root, "BackWallLow", Vector3(0, 0.65, -half_d + wall_t * 0.5), Vector3(w, 1.3, wall_t), wall_mat, 240.0)
	NusantaraDistrictHelper.add_solid_box(root, "BackWallHigh", Vector3(0, h - 0.80, -half_d + wall_t * 0.5), Vector3(w, 1.6, wall_t), wall_mat, 240.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BackGlassBand", Vector3(0, 2.25, -half_d + wall_t * 0.5), Vector3(w - 1.2, h - 2.9, 0.10), glass_mat, 190.0, Vector3.ZERO, false)

	# Dinding Samping Kiri & Kanan (-X & +X) berjendela besar
	for sx: float in [-1.0, 1.0]:
		var px := sx * (half_w - wall_t * 0.5)
		var tag := "L" if sx < 0.0 else "R"
		NusantaraDistrictHelper.add_solid_box(root, "SideWallLow_" + tag, Vector3(px, 0.65, 0), Vector3(wall_t, 1.3, d), wall_mat, 240.0)
		NusantaraDistrictHelper.add_solid_box(root, "SideWallHigh_" + tag, Vector3(px, h - 0.80, 0), Vector3(wall_t, 1.6, d), wall_mat, 240.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "SideGlass_" + tag, Vector3(px, 2.25, 0), Vector3(0.10, h - 2.9, d - 1.6), glass_mat, 190.0, Vector3.ZERO, false)
		# Pilar sudut kokoh
		NusantaraDistrictHelper.add_solid_box(root, "CornerFront_" + tag, Vector3(sx * (half_w - 0.45), h * 0.5, half_d - 0.45), Vector3(0.9, h, 0.9), trim_mat, 250.0)
		NusantaraDistrictHelper.add_solid_box(root, "CornerBack_" + tag, Vector3(sx * (half_w - 0.45), h * 0.5, -half_d + 0.45), Vector3(0.9, h, 0.9), trim_mat, 250.0)

	# Dinding Depan (+Z) dengan Pintu Kaca Ganda Terbuka Permanen di Tengah (door_w x door_h)
	var wing_w := (w - door_w) * 0.5
	for sx: float in [-1.0, 1.0]:
		var tag := "L" if sx < 0.0 else "R"
		var wx := sx * (door_w * 0.5 + wing_w * 0.5)
		NusantaraDistrictHelper.add_solid_box(root, "FrontWallLow_" + tag, Vector3(wx, 0.65, half_d - wall_t * 0.5), Vector3(wing_w, 1.3, wall_t), wall_mat, 240.0)
		NusantaraDistrictHelper.add_solid_box(root, "FrontWallHigh_" + tag, Vector3(wx, h - 0.80, half_d - wall_t * 0.5), Vector3(wing_w, 1.6, wall_t), wall_mat, 240.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "FrontGlass_" + tag, Vector3(wx, 2.25, half_d - wall_t * 0.5), Vector3(maxf(wing_w - 0.8, 0.5), h - 2.9, 0.10), glass_mat, 190.0, Vector3.ZERO, false)
		# Daun pintu kaca terbuka 75 derajat ke luar agar jelas terlihat akses masuknya
		NusantaraDistrictHelper.add_mesh_only_box(root, "OpenGlassDoor_" + tag, Vector3(sx * (door_w * 0.5 - 0.18), door_h * 0.5 + 0.08, half_d + 0.85), Vector3(0.08, door_h, 1.75), glass_mat, 130.0, Vector3(0, sx * 14.0, 0), false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "DoorFramePillar_" + tag, Vector3(sx * (door_w * 0.5 + 0.12), h * 0.5, half_d - wall_t * 0.5), Vector3(0.28, h, 0.52), trim_mat, 200.0, Vector3.ZERO, false)

	# Balok ambang atas pintu (di atas y = door_h + 0.10)
	var header_h := maxf(h - (door_h + 0.10), 0.7)
	NusantaraDistrictHelper.add_solid_box(root, "FrontDoorHeader", Vector3(0, (door_h + 0.10) + header_h * 0.5, half_d - wall_t * 0.5), Vector3(door_w + 0.4, header_h, wall_t), trim_mat, 240.0)

static func _make_emissive_mat(albedo: Color, emission: Color, energy: float = 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m

static func _make_civic_label(
	parent: Node3D,
	l_name: String,
	local_pos: Vector3,
	text_str: String,
	col: Color,
	pixel_size: float = 0.016,
	rot_y_deg: float = 0.0,
	font_size: int = 38
) -> Label3D:
	var lbl := Label3D.new()
	lbl.name = l_name
	lbl.position = local_pos
	lbl.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	lbl.text = text_str
	lbl.modulate = col
	lbl.pixel_size = pixel_size
	lbl.font_size = font_size
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.04, 0.06, 0.10, 0.90)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(lbl)
	return lbl

static func _add_planter_box(parent: Node3D, p_name: String, local_pos: Vector3, pot_mat: Material, bush_mat: Material, w_len: float = 2.6) -> void:
	NusantaraDistrictHelper.add_solid_box(parent, p_name + "_Pot", local_pos + Vector3(0.0, 0.34, 0.0), Vector3(w_len, 0.68, 0.92), pot_mat, 110.0)
	var b_count := maxi(2, int(round(w_len / 0.85)))
	for i: int in range(b_count):
		var bx := -w_len * 0.36 + float(i) * (w_len * 0.72 / maxf(float(b_count - 1), 1.0))
		var bush := MeshInstance3D.new()
		bush.name = "%s_Bush_%d" % [p_name, i]
		var sm := SphereMesh.new()
		sm.radius = 0.42
		sm.height = 0.74
		sm.radial_segments = 10
		sm.rings = 6
		bush.mesh = sm
		bush.material_override = bush_mat
		bush.position = local_pos + Vector3(bx, 0.84, 0.0)
		parent.add_child(bush)

static func _add_flagpole(parent: Node3D, f_name: String, local_pos: Vector3, pole_mat: Material, top_mat: Material, bottom_mat: Material) -> void:
	var pole := MeshInstance3D.new()
	pole.name = f_name + "_Pole"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045; cm.bottom_radius = 0.07; cm.height = 6.8; cm.radial_segments = 8
	pole.mesh = cm
	pole.material_override = pole_mat
	pole.position = local_pos + Vector3(0.0, 3.4, 0.0)
	parent.add_child(pole)
	NusantaraDistrictHelper.add_mesh_only_box(parent, f_name + "_FlagTop", local_pos + Vector3(0.88, 6.28, 0.0), Vector3(1.65, 0.48, 0.05), top_mat, 120.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(parent, f_name + "_FlagBot", local_pos + Vector3(0.88, 5.80, 0.0), Vector3(1.65, 0.48, 0.05), bottom_mat, 120.0, Vector3.ZERO, false)

static func build_hospital(parent: Node3D, base_pos: Vector3, rot_y_deg: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = "HospitalRS"
	root.position = base_pos
	root.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(root)

	var w := 24.0
	var h := 5.6
	var d := 22.0
	var wall_mat := mats.get_building_concrete(Color(0.93, 0.95, 0.97))
	var upper_wall_mat := mats.get_building_concrete(Color(0.88, 0.92, 0.96))
	var trim_mat := mats.get_simple(Color(0.18, 0.25, 0.34), 0.44, 0.26)
	var alu_mat := mats.get_simple(Color(0.76, 0.80, 0.86), 0.26, 0.65)
	var floor_mat := mats.get_simple(Color(0.86, 0.89, 0.92), 0.28, 0.10)
	var red_mat := mats.get_simple(Color(0.88, 0.14, 0.18), 0.32, 0.18)
	var teal_mat := mats.get_simple(Color(0.10, 0.56, 0.64), 0.42, 0.14)
	var med_blue_mat := mats.get_simple(Color(0.14, 0.46, 0.72), 0.38, 0.18)
	var wood_mat := mats.get_teak_wood(Color(0.95, 0.88, 0.78))
	var chrome_mat := mats.get_simple(Color(0.80, 0.82, 0.86), 0.18, 0.88)
	var white_mat := mats.get_simple(Color(0.96, 0.97, 0.99), 0.45)
	var curtain_mat := mats.get_simple(Color(0.76, 0.90, 0.92), 0.78)
	var yellow_mat := mats.get_simple(Color(0.96, 0.78, 0.14), 0.45)
	var bush_mat := mats.get_simple(Color(0.18, 0.46, 0.22), 0.78)
	var glass_mat := _make_window_glass(mats, Color(0.56, 0.84, 0.96))
	var tower_glass := _make_window_glass(mats, Color(0.32, 0.66, 0.86))

	var sign_glow := _make_emissive_mat(Color(0.92, 0.18, 0.20), Color(1.0, 0.24, 0.26), 1.9)
	var led_white := _make_emissive_mat(Color(0.96, 0.99, 1.0), Color(0.94, 0.98, 1.0), 1.7)
	var screen_mat := _make_emissive_mat(Color(0.10, 0.66, 0.58), Color(0.16, 0.90, 0.74), 1.45)
	var beacon_red := _make_emissive_mat(Color(0.96, 0.18, 0.18), Color(1.0, 0.22, 0.22), 2.4)
	var med_box_colors: Array[Material] = [
		mats.get_simple(Color(0.16, 0.66, 0.86), 0.48),
		mats.get_simple(Color(0.92, 0.34, 0.30), 0.48),
		mats.get_simple(Color(0.18, 0.74, 0.48), 0.48),
		mats.get_simple(Color(0.96, 0.80, 0.22), 0.48),
	]

	_build_shell(root, w, h, d, floor_mat, wall_mat, trim_mat, glass_mat, floor_mat, 4.4, 3.35)

	# --- Lantai 2 Modern Rumah Sakit (Tower di atas shell, tidak mengubah tapak 24x22) ---
	var f2_y := h + 0.36
	var f2_h := 5.0
	var f2_cy := f2_y + f2_h * 0.5
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperCore", Vector3(0.0, f2_cy, 0.0), Vector3(22.4, f2_h, 20.4), upper_wall_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperBandLow", Vector3(0.0, f2_y + 0.42, 0.0), Vector3(23.1, 0.68, 21.1), teal_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperBandTop", Vector3(0.0, f2_y + f2_h - 0.32, 0.0), Vector3(23.3, 0.64, 21.3), trim_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperMedStrip", Vector3(0.0, f2_y + f2_h + 0.08, 0.0), Vector3(23.6, 0.22, 21.6), red_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperGlassFront", Vector3(0.0, f2_cy + 0.1, 10.26), Vector3(20.6, 2.85, 0.12), tower_glass, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperGlassBack", Vector3(0.0, f2_cy + 0.1, -10.26), Vector3(20.6, 2.85, 0.12), tower_glass, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperGlassL", Vector3(-11.26, f2_cy + 0.1, 0.0), Vector3(0.12, 2.85, 18.6), tower_glass, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperGlassR", Vector3(11.26, f2_cy + 0.1, 0.0), Vector3(0.12, 2.85, 18.6), tower_glass, 240.0, Vector3.ZERO, false)
	# Sirip arsitektural vertikal aluminium di fasad depan & belakang
	for fx_i: int in range(-4, 5):
		var fx: float = float(fx_i) * 2.35
		NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeFinF_%d" % (fx_i + 4), Vector3(fx, f2_cy, 10.42), Vector3(0.20, f2_h - 0.6, 0.44), alu_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeFinB_%d" % (fx_i + 4), Vector3(fx, f2_cy, -10.42), Vector3(0.20, f2_h - 0.6, 0.44), alu_mat, 220.0, Vector3.ZERO, false)
	for fz_i: int in range(-3, 4):
		var fz: float = float(fz_i) * 2.65
		NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeFinL_%d" % (fz_i + 3), Vector3(-11.42, f2_cy, fz), Vector3(0.44, f2_h - 0.6, 0.20), alu_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeFinR_%d" % (fz_i + 3), Vector3(11.42, f2_cy, fz), Vector3(0.44, f2_h - 0.6, 0.20), alu_mat, 220.0, Vector3.ZERO, false)

	# Atap Tower + Helipad + 4 Beacon Merah + Unit Chiller AC
	var top_y := f2_y + f2_h + 0.19
	NusantaraDistrictHelper.add_mesh_only_box(root, "UpperRoofSlab", Vector3(0.0, top_y, 0.0), Vector3(23.0, 0.34, 21.0), trim_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofHelipadDeck", Vector3(0.0, top_y + 0.24, 0.0), Vector3(10.8, 0.14, 10.8), mats.get_simple(Color(0.22, 0.26, 0.30), 0.72), 260.0, Vector3.ZERO, false)
	var heli_ring := MeshInstance3D.new()
	heli_ring.name = "HelipadRing"
	var htm := CylinderMesh.new()
	htm.top_radius = 4.5; htm.bottom_radius = 4.5; htm.height = 0.06; htm.radial_segments = 24
	heli_ring.mesh = htm
	heli_ring.material_override = yellow_mat
	heli_ring.position = Vector3(0.0, top_y + 0.32, 0.0)
	root.add_child(heli_ring)
	var heli_inner := MeshInstance3D.new()
	heli_inner.name = "HelipadInner"
	var hti := CylinderMesh.new()
	hti.top_radius = 4.15; hti.bottom_radius = 4.15; hti.height = 0.07; hti.radial_segments = 24
	heli_inner.mesh = hti
	heli_inner.material_override = mats.get_simple(Color(0.20, 0.24, 0.28), 0.75)
	heli_inner.position = Vector3(0.0, top_y + 0.33, 0.0)
	root.add_child(heli_inner)
	NusantaraDistrictHelper.add_mesh_only_box(root, "HeliH_L", Vector3(-1.35, top_y + 0.38, 0.0), Vector3(0.65, 0.06, 4.2), white_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "HeliH_R", Vector3(1.35, top_y + 0.38, 0.0), Vector3(0.65, 0.06, 4.2), white_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "HeliH_M", Vector3(0.0, top_y + 0.38, 0.0), Vector3(2.8, 0.06, 0.65), white_mat, 220.0, Vector3.ZERO, false)
	for bx_s: float in [-1.0, 1.0]:
		for bz_s: float in [-1.0, 1.0]:
			NusantaraDistrictHelper.add_mesh_only_box(root, "HeliBeacon_%d_%d" % [int(bx_s + 2), int(bz_s + 2)], Vector3(bx_s * 5.1, top_y + 0.42, bz_s * 5.1), Vector3(0.32, 0.36, 0.32), beacon_red, 200.0, Vector3.ZERO, false)
	for ac_i: int in range(2):
		NusantaraDistrictHelper.add_mesh_only_box(root, "RoofAC_%d" % ac_i, Vector3(-8.4 + float(ac_i) * 16.8, top_y + 0.72, -6.2), Vector3(3.2, 1.15, 2.4), alu_mat, 220.0, Vector3.ZERO, false)

	# Palang Merah 3D Besar di Fasad Tower Atas + Signboard Bercahaya
	NusantaraDistrictHelper.add_mesh_only_box(root, "TowerCrossBack", Vector3(0.0, f2_cy + 0.1, 10.65), Vector3(3.2, 3.2, 0.22), white_mat, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "TowerCrossH", Vector3(0.0, f2_cy + 0.1, 10.82), Vector3(2.35, 0.72, 0.26), sign_glow, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "TowerCrossV", Vector3(0.0, f2_cy + 0.1, 10.82), Vector3(0.72, 2.35, 0.26), sign_glow, 240.0, Vector3.ZERO, false)
	_make_civic_label(root, "TowerSignTitle", Vector3(0.0, f2_y + f2_h - 0.30, 10.74), "RS NUSANTARA", Color(1.0, 0.99, 0.96), 0.018, 0.0, 44)

	# --- Kanopi Ambulans / IGD Modern + LED Bawah + Marka Drop-Off ---
	NusantaraDistrictHelper.add_solid_box(root, "AmbulanceCanopy", Vector3(0.0, 3.98, d * 0.5 + 3.0), Vector3(12.6, 0.44, 6.0), white_mat, 220.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyFasciaRed", Vector3(0.0, 4.18, d * 0.5 + 6.04), Vector3(12.8, 0.28, 0.16), red_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyFasciaTeal", Vector3(0.0, 3.86, d * 0.5 + 6.04), Vector3(12.8, 0.16, 0.14), teal_mat, 220.0, Vector3.ZERO, false)
	for lx_s: float in [-3.8, 0.0, 3.8]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyLED_%d" % int(lx_s + 5), Vector3(lx_s, 3.74, d * 0.5 + 3.2), Vector3(2.8, 0.06, 0.42), led_white, 180.0, Vector3.ZERO, false)
	for sx: float in [-1.0, 1.0]:
		var tag := "L" if sx < 0.0 else "R"
		NusantaraDistrictHelper.add_solid_box(root, "CanopyPlinth_" + tag, Vector3(sx * 5.6, 0.28, d * 0.5 + 5.35), Vector3(0.82, 0.56, 0.82), trim_mat, 190.0)
		NusantaraDistrictHelper.add_solid_box(root, "CanopyPillar_" + tag, Vector3(sx * 5.6, 2.24, d * 0.5 + 5.35), Vector3(0.46, 3.55, 0.46), red_mat, 190.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "CanopyPillarCap_" + tag, Vector3(sx * 5.6, 2.24, d * 0.5 + 5.35), Vector3(0.54, 0.36, 0.54), white_mat, 160.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "HospitalSignBar", Vector3(0.0, 4.72, d * 0.5 + 0.16), Vector3(11.4, 0.88, 0.26), sign_glow, 220.0, Vector3.ZERO, false)
	_make_civic_label(root, "IGDSignLabel", Vector3(0.0, 4.72, d * 0.5 + 0.34), "IGD 24 JAM  •  DARURAT", Color(1.0, 0.98, 0.94), 0.015, 0.0, 38)
	NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeCrossH", Vector3(0.0, 4.70, d * 0.5 + 6.08), Vector3(1.65, 0.44, 0.22), sign_glow, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeCrossV", Vector3(0.0, 4.70, d * 0.5 + 6.08), Vector3(0.44, 1.65, 0.22), sign_glow, 220.0, Vector3.ZERO, false)
	for st_i: int in range(5):
		NusantaraDistrictHelper.add_mesh_only_box(root, "AmbStripe_%d" % st_i, Vector3(-4.0 + float(st_i) * 2.0, 0.09, d * 0.5 + 3.85), Vector3(1.1, 0.03, 0.34), yellow_mat, 120.0, Vector3.ZERO, false)

	# Taman Planter Depan & Tiang Bendera
	_add_planter_box(root, "HospPlanterL", Vector3(-8.6, 0.0, d * 0.5 + 1.15), white_mat, bush_mat, 3.2)
	_add_planter_box(root, "HospPlanterR", Vector3(8.6, 0.0, d * 0.5 + 1.15), white_mat, bush_mat, 3.2)
	_add_flagpole(root, "HospFlag", Vector3(9.8, 0.0, d * 0.5 + 3.2), chrome_mat, red_mat, white_mat)

	# --- Partisi Ruangan Dalam ---
	NusantaraDistrictHelper.add_solid_box(root, "DivIGDWallN", Vector3(-1.8, 1.75, -5.8), Vector3(0.28, 3.5, 7.6), wall_mat, 140.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "DivIGDTrim", Vector3(-1.8, 1.10, -5.8), Vector3(0.32, 0.24, 7.6), teal_mat, 120.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "DivNurseRoom", Vector3(6.8, 1.75, -1.2), Vector3(8.8, 3.5, 0.28), wall_mat, 140.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "DivNurseTrim", Vector3(6.8, 1.10, -1.2), Vector3(8.8, 0.24, 0.32), med_blue_mat, 120.0, Vector3.ZERO, false)

	# 1. Lobi & Meja Resepsionis Modern + Papan Antrian Digital
	NusantaraDistrictHelper.add_solid_box(root, "ReceptionDesk", Vector3(0.0, 0.66, 4.2), Vector3(4.8, 1.12, 1.12), white_mat, 100.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "ReceptionFrontAccent", Vector3(0.0, 0.56, 4.78), Vector3(4.6, 0.72, 0.06), wood_mat, 90.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "ReceptionTopTrim", Vector3(0.0, 1.24, 4.2), Vector3(4.95, 0.10, 1.22), teal_mat, 90.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "ReceptionSneezeGlass", Vector3(0.0, 1.62, 4.55), Vector3(4.3, 0.68, 0.05), glass_mat, 70.0, Vector3.ZERO, false)
	for mx: float in [-1.2, 1.2]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "RecMonitor_%d" % int(mx + 2), Vector3(mx, 1.56, 3.98), Vector3(0.72, 0.44, 0.06), screen_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "QueueBoardFrame", Vector3(0.0, 3.45, -1.25), Vector3(3.6, 1.25, 0.14), trim_mat, 80.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "QueueBoardScreen", Vector3(0.0, 3.45, -1.16), Vector3(3.35, 1.0, 0.06), screen_mat, 80.0, Vector3.ZERO, false)
	_make_civic_label(root, "QueueBoardText", Vector3(0.0, 3.45, -1.10), "ANTRIAN IGD\nA-01 • SIAGA 24J", Color(0.95, 1.0, 0.98), 0.009, 0.0, 32)
	_add_bench_sit(root, "HospWaitBenchL", Vector3(-6.2, 0.10, 6.8), 0.0, teal_mat, chrome_mat)
	_add_bench_sit(root, "HospWaitBenchR", Vector3(6.2, 0.10, 6.8), 0.0, teal_mat, chrome_mat)

	# 2. Ruang IGD / Perawatan Pasien (3 Bilik Bertirai, Ranjang Medis, Lampu Bedah, Infus, EKG)
	for bi: int in range(3):
		var bz: float = -7.2 + float(bi) * 3.8
		var bx: float = -8.8
		NusantaraDistrictHelper.add_solid_box(root, "MedBedFrame_%d" % bi, Vector3(bx, 0.46, bz), Vector3(2.35, 0.34, 1.15), chrome_mat, 80.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "MedBedHead_%d" % bi, Vector3(bx - 1.12, 0.88, bz), Vector3(0.12, 0.56, 1.12), white_mat, 75.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "MedBedMattress_%d" % bi, Vector3(bx, 0.70, bz), Vector3(2.22, 0.16, 1.05), white_mat, 75.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "MedBedPillow_%d" % bi, Vector3(bx - 0.82, 0.84, bz), Vector3(0.42, 0.14, 0.78), white_mat, 65.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "MedBedBlanket_%d" % bi, Vector3(bx + 0.32, 0.80, bz), Vector3(1.38, 0.06, 1.02), teal_mat, 75.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "IVStand_%d" % bi, Vector3(bx + 1.25, 1.25, bz - 0.62), Vector3(0.06, 2.1, 0.06), chrome_mat, 55.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "IVBag_%d" % bi, Vector3(bx + 1.25, 2.02, bz - 0.62), Vector3(0.18, 0.28, 0.08), glass_mat, 50.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ECGMonitor_%d" % bi, Vector3(bx + 1.35, 1.38, bz + 0.60), Vector3(0.32, 0.38, 0.22), screen_mat, 55.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "SurgLampArm_%d" % bi, Vector3(bx, 3.35, bz), Vector3(0.08, 1.15, 0.08), chrome_mat, 50.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "SurgLampHead_%d" % bi, Vector3(bx, 2.75, bz), Vector3(0.75, 0.12, 0.75), led_white, 50.0, Vector3.ZERO, false)
		if bi < 2:
			NusantaraDistrictHelper.add_mesh_only_box(root, "IGDCurtain_%d" % bi, Vector3(bx + 0.25, 1.48, bz + 1.9), Vector3(3.1, 2.1, 0.06), curtain_mat, 60.0, Vector3.ZERO, false)

	# 3. Ruang Loker & Dinas Perawat (Kanan Belakang) + Troli Obat
	for li: int in range(4):
		var lx: float = 4.2 + float(li) * 1.55
		NusantaraDistrictHelper.add_solid_box(root, "NurseLocker_%d" % li, Vector3(lx, 1.25, -9.8), Vector3(1.35, 2.1, 0.75), teal_mat, 80.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "NurseLockerTrim_%d" % li, Vector3(lx, 1.25, -9.41), Vector3(1.18, 1.85, 0.04), white_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "NurseDesk", Vector3(7.6, 0.68, -4.8), Vector3(2.8, 0.92, 1.05), white_mat, 80.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "NurseDeskTop", Vector3(7.6, 1.16, -4.8), Vector3(2.9, 0.06, 1.12), med_blue_mat, 70.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "MedCart", Vector3(4.1, 0.56, -4.8), Vector3(0.85, 0.92, 0.62), white_mat, 60.0, Vector3.ZERO, false)

	# 4. Konter Farmasi / Apotek Modern Ber-Rak Obat Berwarna
	NusantaraDistrictHelper.add_solid_box(root, "PharmacyCounter", Vector3(7.8, 0.68, 2.5), Vector3(3.6, 1.02, 0.98), white_mat, 85.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PharmacyTop", Vector3(7.8, 1.22, 2.5), Vector3(3.75, 0.08, 1.06), teal_mat, 80.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PharmacyGlass", Vector3(7.8, 1.72, 2.94), Vector3(3.3, 0.88, 0.06), glass_mat, 70.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "PharmacyShelf", Vector3(10.8, 1.35, 2.5), Vector3(0.68, 2.4, 4.4), wood_mat, 85.0)
	for sh_row: int in range(3):
		for sh_col: int in range(4):
			var c_mat: Material = med_box_colors[(sh_row + sh_col) % med_box_colors.size()]
			NusantaraDistrictHelper.add_mesh_only_box(root, "MedBox_%d_%d" % [sh_row, sh_col], Vector3(10.42, 0.88 + float(sh_row) * 0.56, 1.15 + float(sh_col) * 0.90), Vector3(0.24, 0.28, 0.58), c_mat, 45.0, Vector3.ZERO, false)
	_make_civic_label(root, "PharmacySign", Vector3(7.8, 3.15, 2.5), "APOTEK & FARMASI", Color(0.28, 0.96, 0.72), 0.011, -90.0, 34)

	# Lampu Plafon & Kanopi (tanpa bayangan agar FPS Android stabil)
	_add_interior_light(root, "HospLightLobby", Vector3(0, 4.4, 6.2), Color(0.95, 0.98, 1.0), 1.55, 16.0)
	_add_interior_light(root, "HospLightIGD", Vector3(-6.8, 4.4, -3.5), Color(0.92, 0.98, 1.0), 1.55, 15.0)
	_add_interior_light(root, "HospLightNurse", Vector3(6.8, 4.4, -4.8), Color(0.95, 0.98, 1.0), 1.40, 14.0)
	_add_interior_light(root, "HospLightCanopy", Vector3(0.0, 3.55, d * 0.5 + 3.4), Color(0.96, 0.98, 1.0), 1.50, 14.0)

	# Titik Interaksi Di Dalam Gedung Rumah Sakit (TIDAK BOLEH DIUBAH)
	_add_marker(root, "HospMarker_Heal", Vector3(-5.2, 0.10, -2.5), "Rawat IGD (Pulih HP & Armor)", "RUANG IGD RS NUSANTARA", "Perawatan medis darurat selesai: Darah & kondisi tubuh Anda telah dipulihkan 100%!", Color(0.94, 0.24, 0.28), "HOSPITAL_HEAL")
	_add_marker(root, "HospMarker_NurseDuty", Vector3(7.2, 0.10, -6.6), "On / Off Duty Perawat", "LOKER PERAWAT RS NUSANTARA", "Ubah status tugas dinas Perawat & ganti seragam medis Anda.", Color(0.14, 0.76, 0.78), "DUTY_NURSE_TOGGLE")
	_add_marker(root, "HospMarker_Pharmacy", Vector3(5.6, 0.10, 2.5), "Buka Apotek (Beli Obat)", "APOTEK RS NUSANTARA", "Buka toko perlengkapan medis untuk membeli Perban atau Medkit.", Color(0.16, 0.84, 0.56), "OPEN_RP_SHOP")

static func build_police_station(parent: Node3D, base_pos: Vector3, rot_y_deg: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = "PoliceStation"
	root.position = base_pos
	root.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(root)

	var w := 24.0
	var h := 5.6
	var d := 22.0
	var wall_mat := mats.get_building_concrete(Color(0.24, 0.30, 0.42))
	var upper_wall_mat := mats.get_building_concrete(Color(0.18, 0.24, 0.36))
	var trim_mat := mats.get_simple(Color(0.11, 0.15, 0.23), 0.42, 0.36)
	var floor_mat := mats.get_simple(Color(0.46, 0.49, 0.54), 0.38, 0.12)
	var wood_mat := mats.get_teak_wood(Color(0.84, 0.74, 0.64))
	var steel_mat := mats.get_simple(Color(0.32, 0.36, 0.42), 0.30, 0.82)
	var gold_mat := mats.get_simple(Color(0.94, 0.74, 0.18), 0.24, 0.82)
	var bench_mat := mats.get_simple(Color(0.16, 0.26, 0.44), 0.62)
	var white_mat := mats.get_simple(Color(0.94, 0.95, 0.97), 0.50)
	var glass_mat := _make_window_glass(mats, Color(0.40, 0.66, 0.92))
	var tower_glass := _make_window_glass(mats, Color(0.20, 0.38, 0.62))

	var blue_glow := _make_emissive_mat(Color(0.14, 0.52, 0.98), Color(0.18, 0.58, 1.0), 2.1)
	var red_glow := _make_emissive_mat(Color(0.95, 0.16, 0.18), Color(1.0, 0.20, 0.20), 2.1)
	var gold_glow := _make_emissive_mat(Color(0.96, 0.78, 0.22), Color(1.0, 0.80, 0.26), 1.45)
	var screen_mat := _make_emissive_mat(Color(0.14, 0.36, 0.62), Color(0.24, 0.58, 0.96), 1.5)
	var cctv_alt := _make_emissive_mat(Color(0.12, 0.48, 0.46), Color(0.18, 0.78, 0.68), 1.35)

	_build_shell(root, w, h, d, floor_mat, wall_mat, trim_mat, glass_mat, floor_mat, 4.4, 3.35)

	# --- Lantai 2 Gedung Markas Polres ---
	var f2_y := h + 0.36
	var f2_h := 4.7
	var f2_cy := f2_y + f2_h * 0.5
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolUpperCore", Vector3(0.0, f2_cy, 0.0), Vector3(22.6, f2_h, 20.6), upper_wall_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolGoldBandLow", Vector3(0.0, f2_y + 0.36, 0.0), Vector3(23.3, 0.28, 21.3), gold_mat, 260.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolGoldBandTop", Vector3(0.0, f2_y + f2_h - 0.16, 0.0), Vector3(23.5, 0.26, 21.5), gold_mat, 260.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolUpperParapet", Vector3(0.0, f2_y + f2_h + 0.34, 0.0), Vector3(23.8, 0.72, 21.8), trim_mat, 280.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolGlassF", Vector3(0.0, f2_cy + 0.05, 10.36), Vector3(20.0, 2.55, 0.12), tower_glass, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolGlassB", Vector3(0.0, f2_cy + 0.05, -10.36), Vector3(20.0, 2.55, 0.12), tower_glass, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolGlassL", Vector3(-11.36, f2_cy + 0.05, 0.0), Vector3(0.12, 2.55, 18.0), tower_glass, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolGlassR", Vector3(11.36, f2_cy + 0.05, 0.0), Vector3(0.12, 2.55, 18.0), tower_glass, 240.0, Vector3.ZERO, false)
	for px_i: int in range(-4, 5):
		var px: float = float(px_i) * 2.45
		NusantaraDistrictHelper.add_mesh_only_box(root, "PolPierF_%d" % (px_i + 4), Vector3(px, f2_cy, 10.48), Vector3(0.46, f2_h, 0.38), trim_mat, 220.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "PolPierB_%d" % (px_i + 4), Vector3(px, f2_cy, -10.48), Vector3(0.46, f2_h, 0.38), trim_mat, 220.0, Vector3.ZERO, false)

	# Lencana / Shield Emas Besar di Fasad Tower Atas + Signboard
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolShieldBack", Vector3(0.0, f2_cy + 0.15, 10.68), Vector3(2.8, 3.1, 0.24), trim_mat, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolShieldGold", Vector3(0.0, f2_cy + 0.15, 10.84), Vector3(2.2, 2.5, 0.20), gold_glow, 240.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolShieldInner", Vector3(0.0, f2_cy + 0.15, 10.96), Vector3(1.4, 1.65, 0.12), blue_glow, 220.0, Vector3.ZERO, false)
	_make_civic_label(root, "PolTowerSign", Vector3(0.0, f2_y + f2_h + 0.36, 11.96), "POLRES NUSANTARA", Color(1.0, 0.96, 0.78), 0.020, 0.0, 44)

	# Menara Antena Komunikasi & Radar Atap + AC Chiller
	var top_y := f2_y + f2_h + 0.70
	NusantaraDistrictHelper.add_mesh_only_box(root, "CommBase", Vector3(6.8, top_y + 0.35, -5.8), Vector3(2.2, 0.70, 2.2), steel_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CommMast", Vector3(6.8, top_y + 4.8, -5.8), Vector3(0.28, 8.8, 0.28), steel_mat, 200.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CommCross1", Vector3(6.8, top_y + 6.4, -5.8), Vector3(2.4, 0.14, 0.14), steel_mat, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CommCross2", Vector3(6.8, top_y + 7.9, -5.8), Vector3(1.5, 0.12, 0.12), steel_mat, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CommTipBeacon", Vector3(6.8, top_y + 9.35, -5.8), Vector3(0.28, 0.28, 0.28), red_glow, 180.0, Vector3.ZERO, false)
	var dish := MeshInstance3D.new()
	dish.name = "RoofSatDish"
	var dm := CylinderMesh.new()
	dm.top_radius = 1.15; dm.bottom_radius = 0.28; dm.height = 0.45; dm.radial_segments = 14
	dish.mesh = dm
	dish.material_override = white_mat
	dish.position = Vector3(-6.2, top_y + 0.95, -5.8)
	dish.rotation_degrees = Vector3(38.0, 25.0, 0.0)
	root.add_child(dish)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PolRoofAC", Vector3(-1.5, top_y + 0.62, -6.4), Vector3(3.4, 1.10, 2.2), steel_mat, 220.0, Vector3.ZERO, false)

	# --- Portico / Kanopi Grand 4 Pilar + Dual Sirine + Bollard + Tiang Bendera ---
	NusantaraDistrictHelper.add_solid_box(root, "PoliceCanopy", Vector3(0.0, 3.92, d * 0.5 + 2.3), Vector3(11.8, 0.44, 4.6), trim_mat, 220.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PoliceCanopyGold", Vector3(0.0, 3.68, d * 0.5 + 4.62), Vector3(12.0, 0.14, 0.14), gold_mat, 200.0, Vector3.ZERO, false)
	for px: float in [-5.1, -2.8, 2.8, 5.1]:
		NusantaraDistrictHelper.add_solid_box(root, "PolColBase_%d" % int(px + 10), Vector3(px, 0.26, d * 0.5 + 4.15), Vector3(0.76, 0.52, 0.76), gold_mat, 190.0)
		NusantaraDistrictHelper.add_solid_box(root, "PolCol_%d" % int(px + 10), Vector3(px, 2.15, d * 0.5 + 4.15), Vector3(0.46, 3.55, 0.46), trim_mat, 190.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PoliceSignBar", Vector3(0.0, 4.68, d * 0.5 + 0.16), Vector3(11.6, 0.90, 0.26), blue_glow, 220.0, Vector3.ZERO, false)
	_make_civic_label(root, "PolSPKTSign", Vector3(0.0, 4.68, d * 0.5 + 0.34), "SPKT 24 JAM  •  LAYANAN SIM", Color(1.0, 0.98, 0.92), 0.014, 0.0, 36)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BeaconL", Vector3(-4.2, 4.24, d * 0.5 + 4.35), Vector3(1.45, 0.26, 0.36), blue_glow, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BeaconR", Vector3(4.2, 4.24, d * 0.5 + 4.35), Vector3(1.45, 0.26, 0.36), red_glow, 180.0, Vector3.ZERO, false)

	for bi_s: int in range(6):
		var bpx: float = -10.0 + float(bi_s) * 4.0
		if absf(bpx) < 2.2:
			continue
		NusantaraDistrictHelper.add_solid_box(root, "SecBollard_%d" % bi_s, Vector3(bpx, 0.46, d * 0.5 + 4.9), Vector3(0.28, 0.92, 0.28), steel_mat, 160.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "SecBollardRing_%d" % bi_s, Vector3(bpx, 0.78, d * 0.5 + 4.9), Vector3(0.30, 0.12, 0.30), blue_glow if bi_s % 2 == 0 else gold_mat, 120.0, Vector3.ZERO, false)

	_add_flagpole(root, "PolFlagL", Vector3(-10.2, 0.0, d * 0.5 + 2.8), steel_mat, red_glow, white_mat)
	_add_flagpole(root, "PolFlagR", Vector3(10.2, 0.0, d * 0.5 + 2.8), steel_mat, blue_glow, gold_mat)

	# --- Partisi Ruangan Dalam ---
	NusantaraDistrictHelper.add_solid_box(root, "DivLockerWall", Vector3(-2.4, 1.75, -3.5), Vector3(0.28, 3.5, 10.5), wall_mat, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "DivCellSideWall", Vector3(2.8, 1.75, -5.8), Vector3(0.28, 3.5, 8.2), wall_mat, 140.0)

	# 1. Lobi Pelayanan & SPKT (Depan) + Papan DPO
	NusantaraDistrictHelper.add_solid_box(root, "SPKTDesk", Vector3(-4.5, 0.66, 4.8), Vector3(4.6, 1.12, 1.08), wood_mat, 100.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "SPKTDeskTrim", Vector3(-4.5, 1.24, 4.8), Vector3(4.75, 0.08, 1.16), trim_mat, 90.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "SPKTGlass", Vector3(-4.5, 1.68, 5.26), Vector3(4.2, 0.80, 0.06), glass_mat, 75.0, Vector3.ZERO, false)
	for smx: float in [-5.4, -3.6]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "SPKTMonitor_%d" % int(smx + 10), Vector3(smx, 1.54, 4.55), Vector3(0.75, 0.44, 0.08), screen_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "WantedBoard", Vector3(-11.4, 2.05, 5.2), Vector3(0.14, 1.85, 3.2), trim_mat, 80.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "WantedBoardInner", Vector3(-11.3, 2.05, 5.2), Vector3(0.06, 1.55, 2.9), wood_mat, 75.0, Vector3.ZERO, false)
	_make_civic_label(root, "WantedBoardLbl", Vector3(-11.24, 3.16, 5.2), "PAPAN DPO", Color(0.98, 0.84, 0.30), 0.011, 90.0, 32)
	_add_bench_sit(root, "PolWaitBench", Vector3(-6.2, 0.10, 8.0), 0.0, bench_mat, steel_mat)

	# 2. Ruang Loker & Perlengkapan Taktis (Kiri Belakang)
	for li: int in range(5):
		var lz: float = -8.8 + float(li) * 1.55
		NusantaraDistrictHelper.add_solid_box(root, "PolLocker_%d" % li, Vector3(-10.8, 1.25, lz), Vector3(0.85, 2.1, 1.35), steel_mat, 80.0)
	NusantaraDistrictHelper.add_solid_box(root, "LockerBench", Vector3(-7.6, 0.42, -5.5), Vector3(0.75, 0.45, 3.8), wood_mat, 75.0)
	NusantaraDistrictHelper.add_solid_box(root, "ArmorRack", Vector3(-4.6, 1.15, -9.6), Vector3(2.8, 2.0, 0.78), trim_mat, 75.0)
	for ai: int in range(3):
		NusantaraDistrictHelper.add_mesh_only_box(root, "VestDisplay_%d" % ai, Vector3(-5.4 + float(ai) * 0.82, 1.28, -9.16), Vector3(0.54, 0.78, 0.14), bench_mat, 60.0, Vector3.ZERO, false)
	_make_civic_label(root, "ArmorLbl", Vector3(-4.6, 2.48, -9.12), "ARMOR & TAKTIS", Color(0.72, 0.88, 1.0), 0.010, 0.0, 28)

	# 3. Ruang Briefing & Multi-Panel CCTV Kota (Kanan Tengah)
	NusantaraDistrictHelper.add_solid_box(root, "BriefingTable", Vector3(7.2, 0.68, 3.2), Vector3(4.2, 0.92, 1.9), wood_mat, 90.0)
	for ch_i: int in range(4):
		var chx: float = 5.6 + float(ch_i) * 1.05
		NusantaraDistrictHelper.add_mesh_only_box(root, "BriefChairN_%d" % ch_i, Vector3(chx, 0.46, 1.95), Vector3(0.46, 0.88, 0.46), trim_mat, 60.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "BriefChairS_%d" % ch_i, Vector3(chx, 0.46, 4.45), Vector3(0.46, 0.88, 0.46), trim_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CCTVFrame", Vector3(11.42, 2.25, 3.2), Vector3(0.14, 2.15, 4.5), trim_mat, 85.0, Vector3.ZERO, false)
	for cr: int in range(2):
		for cc: int in range(3):
			var c_mat: Material = screen_mat if (cr + cc) % 2 == 0 else cctv_alt
			NusantaraDistrictHelper.add_mesh_only_box(root, "CCTVPanel_%d_%d" % [cr, cc], Vector3(11.32, 1.75 + float(cr) * 0.98, 1.80 + float(cc) * 1.40), Vector3(0.06, 0.82, 1.24), c_mat, 80.0, Vector3.ZERO, false)
	_make_civic_label(root, "CCTVTitle", Vector3(11.24, 3.56, 3.2), "MONITOR CCTV KOTA", Color(0.55, 0.86, 1.0), 0.011, -90.0, 32)

	# 4. Ruang Sel Tahanan Berjeruji Besi + Toilet Sel Stainless
	NusantaraDistrictHelper.add_solid_box(root, "CellHeaderBar", Vector3(7.4, 3.12, -1.7), Vector3(9.0, 0.46, 0.28), steel_mat, 90.0)
	_make_civic_label(root, "CellSign", Vector3(7.4, 3.12, -1.52), "SEL TAHANAN", Color(1.0, 0.45, 0.45), 0.011, 0.0, 30)
	for bi: int in range(13):
		var bx: float = 3.2 + float(bi) * 0.68
		# Beri celah pintu sel di sisi kiri (bx ~ 4.5..5.6) supaya realistis
		if bi == 2 or bi == 3:
			continue
		NusantaraDistrictHelper.add_solid_box(root, "CellBar_%d" % bi, Vector3(bx, 1.55, -1.7), Vector3(0.09, 2.86, 0.09), steel_mat, 70.0)
	NusantaraDistrictHelper.add_solid_box(root, "CellBedL", Vector3(5.0, 0.46, -9.2), Vector3(2.2, 0.42, 1.05), steel_mat, 65.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CellPillowL", Vector3(4.25, 0.74, -9.2), Vector3(0.45, 0.14, 0.78), white_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "CellBedR", Vector3(9.8, 0.46, -9.2), Vector3(2.2, 0.42, 1.05), steel_mat, 65.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CellPillowR", Vector3(10.55, 0.74, -9.2), Vector3(0.45, 0.14, 0.78), white_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CellToilet", Vector3(7.4, 0.42, -9.8), Vector3(0.55, 0.65, 0.62), steel_mat, 60.0, Vector3.ZERO, false)

	# Lampu Plafon & Kanopi Polres (tanpa bayangan agar FPS Android stabil)
	_add_interior_light(root, "PolLightLobby", Vector3(0, 4.4, 6.4), Color(0.92, 0.96, 1.0), 1.55, 16.0)
	_add_interior_light(root, "PolLightLocker", Vector3(-7.0, 4.4, -4.8), Color(0.90, 0.95, 1.0), 1.40, 14.0)
	_add_interior_light(root, "PolLightBriefing", Vector3(7.2, 4.4, 2.5), Color(0.92, 0.96, 1.0), 1.45, 14.0)
	_add_interior_light(root, "PolLightCells", Vector3(7.4, 4.4, -6.2), Color(0.86, 0.90, 1.0), 1.30, 13.0)
	_add_interior_light(root, "PolLightPortico", Vector3(0.0, 3.55, d * 0.5 + 3.0), Color(0.88, 0.94, 1.0), 1.45, 13.0)

	# Titik Interaksi Di Dalam Polres (TIDAK BOLEH DIUBAH)
	_add_marker(root, "PolMarker_SIM", Vector3(-4.5, 0.10, 6.4), "Loket SIM Satlantas", "LOKET SIM KANTOR POLISI", "Ajukan permohonan SIM di sini. Penerbitan & pemberian SIM hanya dapat dilakukan oleh Anggota Polisi!", Color(0.24, 0.88, 0.96), "OPEN_SIM_POLISI")
	_add_marker(root, "PolMarker_Duty", Vector3(-6.4, 0.10, -3.5), "On / Off Duty Polisi (Seragam)", "LOKER POLRES NUSANTARA", "Kenakan Seragam Polisi + Rompi Taktis + Topi atau kembali ke pakaian sipil awal.", Color(0.24, 0.58, 0.98), "DUTY_POLICE_TOGGLE")
	_add_marker(root, "PolMarker_Patrol", Vector3(4.5, 0.10, 5.2), "Tugas 1: Patroli Kota", "BRIEFING PATROLI POLRES", "Jalankan patroli rute keamanan dari Downtown hingga pesisir.", Color(0.16, 0.72, 0.96), "POLICE_TASK_PATROL")
	_add_marker(root, "PolMarker_Ticket", Vector3(8.5, 0.10, 5.2), "Tugas 2: Razia & Tilang", "UNIT LALU LINTAS POLRES", "Tangani pelanggaran lalu lintas & terbitkan tilang di titik sasaran.", Color(0.96, 0.68, 0.14), "POLICE_TASK_TICKET")
	_add_marker(root, "PolMarker_Arrest", Vector3(6.8, 0.10, 0.6), "Tugas 3: Kejar Kriminal", "UNIT RESKRIM POLRES", "Lacak dan tangkap tersangka kriminal buronan di wilayah kota!", Color(0.94, 0.24, 0.28), "POLICE_TASK_ARREST")

static func build_bank(parent: Node3D, base_pos: Vector3, rot_y_deg: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = "CentralBank"
	root.position = base_pos
	root.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(root)

	var w := 22.0
	var h := 5.8
	var d := 20.0
	var marble_wall := mats.get_travertine_stone(Color(0.96, 0.92, 0.84))
	var trim_mat := mats.get_simple(Color(0.46, 0.36, 0.18), 0.38, 0.45)
	var floor_mat := mats.get_travertine_stone(Color(0.98, 0.95, 0.88))
	var wood_mat := mats.get_teak_wood(Color(0.76, 0.62, 0.48))
	var gold_mat := mats.get_simple(Color(0.94, 0.74, 0.18), 0.22, 0.88)
	var steel_mat := mats.get_simple(Color(0.24, 0.26, 0.30), 0.32, 0.85)
	var sofa_mat := mats.get_simple(Color(0.18, 0.14, 0.12), 0.58)
	var glass_mat := _make_window_glass(mats, Color(0.86, 0.80, 0.64))

	var bank_glow := StandardMaterial3D.new()
	bank_glow.albedo_color = Color(0.96, 0.72, 0.14)
	bank_glow.emission_enabled = true
	bank_glow.emission = Color(1.0, 0.78, 0.20)
	bank_glow.emission_energy_multiplier = 1.9

	var atm_screen := StandardMaterial3D.new()
	atm_screen.albedo_color = Color(0.14, 0.72, 0.96)
	atm_screen.emission_enabled = true
	atm_screen.emission = Color(0.20, 0.82, 1.0)
	atm_screen.emission_energy_multiplier = 1.5

	_build_shell(root, w, h, d, floor_mat, marble_wall, trim_mat, glass_mat, floor_mat, 4.2, 3.4)

	# Eksterior Klasik Bank: Pilar Marmer Depan + Kanopi + Papan Emas
	for px: float in [-7.6, -4.4, 4.4, 7.6]:
		NusantaraDistrictHelper.add_solid_box(root, "MarbleCol_%d" % int(px), Vector3(px, h * 0.5, d * 0.5 + 1.1), Vector3(0.75, h, 0.75), marble_wall, 220.0)
	NusantaraDistrictHelper.add_solid_box(root, "BankPorticoRoof", Vector3(0, h - 0.35, d * 0.5 + 1.1), Vector3(17.5, 0.70, 2.8), trim_mat, 240.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BankSignBar", Vector3(0, 4.6, d * 0.5 + 2.58), Vector3(10.8, 0.82, 0.24), bank_glow, 220.0, Vector3.ZERO, false)

	# 1. Aula Nasabah & Deretan ATM Dalam Lobi
	for ai: int in range(3):
		var ax: float = -7.8 + float(ai) * 1.45
		NusantaraDistrictHelper.add_solid_box(root, "ATMBody_%d" % ai, Vector3(ax, 1.05, 8.6), Vector3(0.95, 1.75, 0.75), steel_mat, 80.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ATMScreen_%d" % ai, Vector3(ax, 1.32, 8.20), Vector3(0.58, 0.42, 0.06), atm_screen, 65.0, Vector3.ZERO, false)
	_add_bench_sit(root, "BankWaitSofa", Vector3(6.8, 0.10, 6.4), 0.0, sofa_mat, gold_mat)

	# 2. Meja Loket Teller Ber-Kaca Antipeluru
	NusantaraDistrictHelper.add_solid_box(root, "TellerCounter", Vector3(0.0, 0.72, 1.6), Vector3(11.2, 1.04, 1.15), wood_mat, 110.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "TellerMarbleTop", Vector3(0.0, 1.26, 1.6), Vector3(11.4, 0.10, 1.25), floor_mat, 100.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "TellerSecurityGlass", Vector3(0.0, 1.98, 2.08), Vector3(10.6, 1.28, 0.08), glass_mat, 90.0, Vector3.ZERO, false)

	# 3. Partisi & Ruang Manajer Bank (Kiri Belakang) + Ruang Brankas / Vault (Kanan Belakang)
	NusantaraDistrictHelper.add_solid_box(root, "ManagerWall", Vector3(-1.4, 1.7, -5.8), Vector3(0.28, 3.4, 7.6), marble_wall, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "ManagerDesk", Vector3(-6.2, 0.68, -5.8), Vector3(2.8, 0.92, 1.35), wood_mat, 80.0)

	# Pintu & Ruang Brankas Baja Tebal (Kanan Belakang dengan pintu bundar terbuka lebar!)
	NusantaraDistrictHelper.add_solid_box(root, "VaultWallFrontL", Vector3(2.2, 1.85, -2.0), Vector3(2.6, 3.5, 0.52), steel_mat, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "VaultWallFrontR", Vector3(9.4, 1.85, -2.0), Vector3(2.4, 3.5, 0.52), steel_mat, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "VaultHeader", Vector3(5.8, 3.4, -2.0), Vector3(5.4, 0.85, 0.52), steel_mat, 140.0)
	# Pintu brankas bundar terbuka 70 derajat
	var vault_door := MeshInstance3D.new()
	vault_door.name = "VaultRoundDoor"
	var vc := CylinderMesh.new()
	vc.top_radius = 1.25; vc.bottom_radius = 1.25; vc.height = 0.34; vc.radial_segments = 16
	vault_door.mesh = vc
	vault_door.material_override = steel_mat
	vault_door.position = Vector3(3.4, 1.55, -0.75)
	vault_door.rotation_degrees = Vector3(90, 68, 0)
	root.add_child(vault_door)

	# Tumpukan Batangan Emas di dalam Brankas
	NusantaraDistrictHelper.add_solid_box(root, "VaultRack", Vector3(6.2, 0.55, -7.8), Vector3(3.6, 0.72, 1.3), steel_mat, 80.0)
	for gi: int in range(3):
		NusantaraDistrictHelper.add_mesh_only_box(root, "GoldStack_%d" % gi, Vector3(4.9 + float(gi) * 1.25, 1.10, -7.8), Vector3(0.85, 0.38, 0.75), gold_mat, 70.0, Vector3.ZERO, false)

	# Lampu Plafon Bank
	_add_interior_light(root, "BankLightLobby", Vector3(0, 4.6, 6.0), Color(1.0, 0.96, 0.86), 1.45, 15.0)
	_add_interior_light(root, "BankLightTeller", Vector3(0, 4.6, 0.5), Color(1.0, 0.96, 0.86), 1.35, 14.0)
	_add_interior_light(root, "BankLightVault", Vector3(6.0, 4.6, -5.8), Color(1.0, 0.88, 0.55), 1.35, 12.0)

	# Titik Interaksi Di Dalam Bank
	_add_marker(root, "BankMarker_Teller", Vector3(0.0, 0.10, 3.3), "Transaksi Teller Bank", "LOKET BANK NUSANTARA", "Kelola Setor Tunai, Tarik Tunai, dan saldo tabungan Anda.", Color(0.96, 0.72, 0.14), "OPEN_RP_BANK")
	_add_marker(root, "BankMarker_ATM", Vector3(-6.3, 0.10, 6.8), "Gunakan Mesin ATM", "ATM BANK NUSANTARA", "Akses cepat layanan setor & tarik tunai Bank Nusantara.", Color(0.24, 0.78, 0.98), "OPEN_RP_BANK")
	_add_marker(root, "BankMarker_Vault", Vector3(6.0, 0.10, -5.2), "Periksa Brankas Utama", "BRANKAS BANK NUSANTARA", "Brankas cadangan emas & dana nasabah dijaga keamanan tingkat tinggi.", Color(0.95, 0.82, 0.26), "")
