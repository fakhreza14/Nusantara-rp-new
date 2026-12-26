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
	# Lantai interior rata tanah/aspal (permukaan atas pada y = 0.10, dasar tertanam di y = -0.20) + Ramp landai dari aspal/plaza
	NusantaraDistrictHelper.add_solid_box(root, "InteriorFloor", Vector3(0, -0.05, 0), Vector3(w, 0.30, d), floor_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_solid_box(root, "EntryRamp", Vector3(0, -0.04, d * 0.5 + 1.05), Vector3(door_w + 1.8, 0.24, 2.2), ramp_mat, 140.0, Vector3(1.2, 0, 0), false)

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

static func build_hospital(parent: Node3D, base_pos: Vector3, rot_y_deg: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = "HospitalRS"
	root.position = base_pos
	root.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(root)

	var w := 24.0
	var h := 5.6
	var d := 22.0
	var wall_mat := mats.get_building_concrete(Color(0.92, 0.94, 0.96))
	var trim_mat := mats.get_simple(Color(0.20, 0.26, 0.34), 0.48, 0.24)
	var floor_mat := mats.get_simple(Color(0.84, 0.87, 0.90), 0.32, 0.10)
	var red_mat := mats.get_simple(Color(0.88, 0.15, 0.18), 0.36, 0.18)
	var teal_mat := mats.get_simple(Color(0.12, 0.56, 0.62), 0.48, 0.10)
	var wood_mat := mats.get_teak_wood(Color(0.95, 0.88, 0.78))
	var chrome_mat := mats.get_simple(Color(0.78, 0.80, 0.84), 0.20, 0.88)
	var white_mat := mats.get_simple(Color(0.96, 0.97, 0.98), 0.55)
	var glass_mat := _make_window_glass(mats, Color(0.58, 0.84, 0.96))

	var sign_glow := StandardMaterial3D.new()
	sign_glow.albedo_color = Color(0.92, 0.18, 0.20)
	sign_glow.emission_enabled = true
	sign_glow.emission = Color(1.0, 0.24, 0.26)
	sign_glow.emission_energy_multiplier = 1.8

	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.12, 0.68, 0.58)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.16, 0.88, 0.72)
	screen_mat.emission_energy_multiplier = 1.4

	_build_shell(root, w, h, d, floor_mat, wall_mat, trim_mat, glass_mat, floor_mat, 4.2, 3.3)

	# Eksterior Khas RS: Kanopi IGD Ambulans, Palang Merah Besar di Fasad & Atap
	NusantaraDistrictHelper.add_solid_box(root, "AmbulanceCanopy", Vector3(0, 3.9, d * 0.5 + 2.6), Vector3(11.0, 0.32, 5.2), white_mat, 220.0)
	NusantaraDistrictHelper.add_solid_box(root, "CanopyPillarL", Vector3(-4.8, 1.95, d * 0.5 + 4.8), Vector3(0.45, 3.9, 0.45), red_mat, 190.0)
	NusantaraDistrictHelper.add_solid_box(root, "CanopyPillarR", Vector3(4.8, 1.95, d * 0.5 + 4.8), Vector3(0.45, 3.9, 0.45), red_mat, 190.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "HospitalSignBar", Vector3(0, 4.5, d * 0.5 + 0.16), Vector3(10.5, 0.85, 0.24), sign_glow, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeCrossH", Vector3(0, 4.5, d * 0.5 + 2.85), Vector3(1.8, 0.52, 0.25), sign_glow, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "FacadeCrossV", Vector3(0, 4.5, d * 0.5 + 2.85), Vector3(0.52, 1.8, 0.25), sign_glow, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofHelipadBase", Vector3(0, h + 0.40, 0), Vector3(9.5, 0.08, 9.5), trim_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofCrossH", Vector3(0, h + 0.46, 0), Vector3(4.5, 0.06, 1.3), red_mat, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "RoofCrossV", Vector3(0, h + 0.46, 0), Vector3(1.3, 0.06, 4.5), red_mat, 220.0, Vector3.ZERO, false)

	# Partisi Ruangan Dalam (terbuka lebar di koridor tengah x = -1.8 .. +2.2 & lorong)
	NusantaraDistrictHelper.add_solid_box(root, "DivIGDWallN", Vector3(-1.8, 1.7, -5.8), Vector3(0.28, 3.4, 7.6), wall_mat, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "DivNurseRoom", Vector3(6.8, 1.7, -1.2), Vector3(8.8, 3.4, 0.28), wall_mat, 140.0)

	# 1. Lobi & Meja Resepsionis Depan
	NusantaraDistrictHelper.add_solid_box(root, "ReceptionDesk", Vector3(0.0, 0.72, 4.2), Vector3(4.4, 1.04, 1.05), white_mat, 100.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "ReceptionTopTrim", Vector3(0.0, 1.25, 4.2), Vector3(4.5, 0.08, 1.15), teal_mat, 90.0, Vector3.ZERO, false)
	for mx: float in [-1.1, 1.1]:
		NusantaraDistrictHelper.add_mesh_only_box(root, "RecMonitor_%d" % int(mx), Vector3(mx, 1.56, 4.0), Vector3(0.68, 0.42, 0.06), screen_mat, 60.0, Vector3.ZERO, false)
	_add_bench_sit(root, "HospWaitBenchL", Vector3(-6.2, 0.10, 6.8), 0.0, teal_mat, chrome_mat)
	_add_bench_sit(root, "HospWaitBenchR", Vector3(6.2, 0.10, 6.8), 0.0, teal_mat, chrome_mat)

	# 2. Ruang IGD / Perawatan Pasien (3 Ranjang Medis, Tiang Infus, Monitor EKG)
	for bi: int in range(3):
		var bz: float = -7.2 + float(bi) * 3.8
		var bx: float = -8.8
		NusantaraDistrictHelper.add_solid_box(root, "MedBedFrame_%d" % bi, Vector3(bx, 0.46, bz), Vector3(2.3, 0.34, 1.15), chrome_mat, 80.0)
		NusantaraDistrictHelper.add_mesh_only_box(root, "MedBedMattress_%d" % bi, Vector3(bx, 0.70, bz), Vector3(2.2, 0.16, 1.05), white_mat, 75.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "MedBedBlanket_%d" % bi, Vector3(bx - 0.35, 0.79, bz), Vector3(1.35, 0.05, 1.02), teal_mat, 75.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "IVStand_%d" % bi, Vector3(bx + 1.25, 1.25, bz - 0.62), Vector3(0.06, 2.1, 0.06), chrome_mat, 55.0, Vector3.ZERO, false)
		NusantaraDistrictHelper.add_mesh_only_box(root, "ECGMonitor_%d" % bi, Vector3(bx + 1.35, 1.38, bz + 0.60), Vector3(0.32, 0.38, 0.22), screen_mat, 55.0, Vector3.ZERO, false)

	# 3. Ruang Loker & Dinas Perawat (Kanan Belakang)
	for li: int in range(4):
		var lx: float = 4.2 + float(li) * 1.55
		NusantaraDistrictHelper.add_solid_box(root, "NurseLocker_%d" % li, Vector3(lx, 1.25, -9.8), Vector3(1.35, 2.1, 0.75), teal_mat, 80.0)
	NusantaraDistrictHelper.add_solid_box(root, "NurseDesk", Vector3(7.6, 0.68, -4.8), Vector3(2.6, 0.92, 1.0), white_mat, 80.0)

	# 4. Konter Farmasi / Apotek (Kanan Tengah)
	NusantaraDistrictHelper.add_solid_box(root, "PharmacyCounter", Vector3(7.8, 0.70, 2.5), Vector3(3.4, 0.98, 0.95), white_mat, 85.0)
	NusantaraDistrictHelper.add_solid_box(root, "PharmacyShelf", Vector3(10.8, 1.35, 2.5), Vector3(0.65, 2.3, 4.2), wood_mat, 85.0)

	# Lampu Plafon Terang Siang-Malam
	_add_interior_light(root, "HospLightLobby", Vector3(0, 4.4, 6.2), Color(0.95, 0.98, 1.0), 1.45, 15.0)
	_add_interior_light(root, "HospLightIGD", Vector3(-6.8, 4.4, -3.5), Color(0.92, 0.97, 1.0), 1.45, 14.0)
	_add_interior_light(root, "HospLightNurse", Vector3(6.8, 4.4, -4.8), Color(0.95, 0.98, 1.0), 1.35, 14.0)

	# Titik Interaksi Di Dalam Gedung Rumah Sakit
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
	var trim_mat := mats.get_simple(Color(0.12, 0.16, 0.24), 0.45, 0.32)
	var floor_mat := mats.get_simple(Color(0.46, 0.49, 0.54), 0.42, 0.12)
	var wood_mat := mats.get_teak_wood(Color(0.84, 0.74, 0.64))
	var steel_mat := mats.get_simple(Color(0.32, 0.35, 0.40), 0.34, 0.82)
	var bench_mat := mats.get_simple(Color(0.16, 0.26, 0.44), 0.65)
	var glass_mat := _make_window_glass(mats, Color(0.44, 0.68, 0.94))

	var blue_glow := StandardMaterial3D.new()
	blue_glow.albedo_color = Color(0.14, 0.52, 0.98)
	blue_glow.emission_enabled = true
	blue_glow.emission = Color(0.18, 0.58, 1.0)
	blue_glow.emission_energy_multiplier = 2.0

	var red_glow := StandardMaterial3D.new()
	red_glow.albedo_color = Color(0.95, 0.16, 0.18)
	red_glow.emission_enabled = true
	red_glow.emission = Color(1.0, 0.20, 0.20)
	red_glow.emission_energy_multiplier = 2.0

	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.14, 0.36, 0.62)
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.24, 0.58, 0.96)
	screen_mat.emission_energy_multiplier = 1.4

	_build_shell(root, w, h, d, floor_mat, wall_mat, trim_mat, glass_mat, floor_mat, 4.2, 3.3)

	# Eksterior Khas Polres: Kanopi Biru-Emas + Sirine Fasad + Bollard Pengaman
	NusantaraDistrictHelper.add_solid_box(root, "PoliceCanopy", Vector3(0, 3.85, d * 0.5 + 1.8), Vector3(9.8, 0.32, 3.6), trim_mat, 220.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "PoliceSignBar", Vector3(0, 4.55, d * 0.5 + 0.16), Vector3(11.2, 0.85, 0.24), blue_glow, 220.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BeaconL", Vector3(-3.8, 4.10, d * 0.5 + 3.4), Vector3(1.1, 0.24, 0.35), blue_glow, 180.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "BeaconR", Vector3(3.8, 4.10, d * 0.5 + 3.4), Vector3(1.1, 0.24, 0.35), red_glow, 180.0, Vector3.ZERO, false)

	# Partisi Ruangan Dalam
	NusantaraDistrictHelper.add_solid_box(root, "DivLockerWall", Vector3(-2.4, 1.7, -3.5), Vector3(0.28, 3.4, 10.5), wall_mat, 140.0)
	NusantaraDistrictHelper.add_solid_box(root, "DivCellSideWall", Vector3(2.8, 1.7, -5.8), Vector3(0.28, 3.4, 8.2), wall_mat, 140.0)

	# 1. Lobi Pelayanan & SPKT (Depan)
	NusantaraDistrictHelper.add_solid_box(root, "SPKTDesk", Vector3(-4.5, 0.72, 4.8), Vector3(4.2, 1.04, 1.0), wood_mat, 100.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "SPKTMonitor", Vector3(-4.5, 1.54, 4.6), Vector3(0.75, 0.44, 0.08), screen_mat, 60.0, Vector3.ZERO, false)
	NusantaraDistrictHelper.add_mesh_only_box(root, "WantedBoard", Vector3(-11.4, 2.0, 5.2), Vector3(0.12, 1.6, 2.8), wood_mat, 80.0, Vector3.ZERO, false)
	_add_bench_sit(root, "PolWaitBench", Vector3(-6.2, 0.10, 8.0), 0.0, bench_mat, steel_mat)

	# 2. Ruang Loker & Perlengkapan Taktis (Kiri Belakang)
	for li: int in range(5):
		var lz: float = -8.8 + float(li) * 1.55
		NusantaraDistrictHelper.add_solid_box(root, "PolLocker_%d" % li, Vector3(-10.8, 1.25, lz), Vector3(0.85, 2.1, 1.35), steel_mat, 80.0)
	NusantaraDistrictHelper.add_solid_box(root, "LockerBench", Vector3(-7.6, 0.42, -5.5), Vector3(0.75, 0.45, 3.8), wood_mat, 75.0)
	NusantaraDistrictHelper.add_solid_box(root, "ArmorRack", Vector3(-4.6, 1.15, -9.6), Vector3(2.4, 1.9, 0.75), trim_mat, 75.0)

	# 3. Ruang Briefing & Monitor CCTV Kota (Kanan Tengah)
	NusantaraDistrictHelper.add_solid_box(root, "BriefingTable", Vector3(7.2, 0.68, 3.2), Vector3(3.8, 0.92, 1.8), wood_mat, 90.0)
	NusantaraDistrictHelper.add_mesh_only_box(root, "CCTVWallScreen", Vector3(11.4, 2.2, 3.2), Vector3(0.14, 1.7, 3.8), screen_mat, 85.0, Vector3.ZERO, false)

	# 4. Ruang Sel Tahanan Berjeruji Besi (Kanan Belakang)
	NusantaraDistrictHelper.add_solid_box(root, "CellHeaderBar", Vector3(7.4, 3.1, -1.7), Vector3(9.0, 0.42, 0.26), steel_mat, 90.0)
	for bi: int in range(13):
		var bx: float = 3.2 + float(bi) * 0.68
		# Beri celah pintu sel di sisi kiri (bx ~ 4.5..5.6) supaya realistis
		if bi == 2 or bi == 3:
			continue
		NusantaraDistrictHelper.add_solid_box(root, "CellBar_%d" % bi, Vector3(bx, 1.55, -1.7), Vector3(0.08, 2.8, 0.08), steel_mat, 70.0)
	NusantaraDistrictHelper.add_solid_box(root, "CellBedL", Vector3(5.0, 0.46, -9.2), Vector3(2.2, 0.42, 1.05), steel_mat, 65.0)
	NusantaraDistrictHelper.add_solid_box(root, "CellBedR", Vector3(9.8, 0.46, -9.2), Vector3(2.2, 0.42, 1.05), steel_mat, 65.0)

	# Lampu Plafon Ruangan Polres
	_add_interior_light(root, "PolLightLobby", Vector3(0, 4.4, 6.4), Color(0.92, 0.96, 1.0), 1.45, 15.0)
	_add_interior_light(root, "PolLightLocker", Vector3(-7.0, 4.4, -4.8), Color(0.90, 0.95, 1.0), 1.35, 14.0)
	_add_interior_light(root, "PolLightBriefing", Vector3(7.2, 4.4, 2.5), Color(0.92, 0.96, 1.0), 1.40, 14.0)
	_add_interior_light(root, "PolLightCells", Vector3(7.4, 4.4, -6.2), Color(0.86, 0.90, 1.0), 1.25, 13.0)

	# Titik Interaksi Di Dalam Polres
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
