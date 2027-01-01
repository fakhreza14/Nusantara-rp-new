class_name NusantaraDistrictHelper
extends RefCounted

## Utilitas Konstruksi Kota Realistis (Gedung Fasad PBR, Ruko Nusantara, Rumah Bervariasi,
## Jembatan Layang & Kanal, Halte Bus, Rambu Lalin, Derek Pelabuhan, & Batching MultiMesh).

class PropBatcher extends RefCounted:
	var _buckets: Dictionary = {}
	var _unit_box: BoxMesh = null

	func add_instance(key: String, mesh: Mesh, mat: Material, xform: Transform3D, lod_end: float = 160.0, cast_shadows: bool = true) -> void:
		if not _buckets.has(key):
			_buckets[key] = {
				"mesh": mesh,
				"mat": mat,
				"lod_end": lod_end,
				"cast_shadows": cast_shadows,
				"transforms": [],
			}
		var b: Dictionary = _buckets[key]
		(b["transforms"] as Array).append(xform)

	func add_box(key: String, size: Vector3, mat: Material, pos: Vector3, rot_basis: Basis = Basis.IDENTITY, lod_end: float = 180.0, cast_shadows: bool = false) -> void:
		if _unit_box == null:
			_unit_box = BoxMesh.new()
			_unit_box.size = Vector3.ONE
		add_instance(key, _unit_box, mat, Transform3D(rot_basis.scaled(size), pos), lod_end, cast_shadows)

	func flush(parent: Node3D, batch_name: String = "BatchedCityProps") -> void:
		var root := Node3D.new()
		root.name = batch_name
		parent.add_child(root)
		for key in _buckets.keys():
			var b: Dictionary = _buckets[key]
			var xforms: Array = b["transforms"]
			if xforms.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = b["mesh"]
			mm.instance_count = xforms.size()
			for i in range(xforms.size()):
				mm.set_instance_transform(i, xforms[i])

			var mmi := MultiMeshInstance3D.new()
			mmi.name = str(key)
			mmi.multimesh = mm
			mmi.material_override = b["mat"]
			if not bool(b.get("cast_shadows", true)):
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var lod_end: float = float(b["lod_end"])
			if lod_end > 0.0:
				mmi.visibility_range_end = lod_end
				mmi.visibility_range_end_margin = 18.0
			root.add_child(mmi)
		_buckets.clear()

static func try_spawn_external_building(parent: Node3D, model_id: String, pos: Vector3, rot_y_deg: float = 0.0) -> bool:
	var ext_path := "res://assets/models/buildings/%s.glb" % model_id
	if not ResourceLoader.exists(ext_path):
		return false
	var packed := load(ext_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	inst.position = pos
	inst.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(inst)
	return true

static func add_box_occluder(parent: Node3D, occ_name: String, pos: Vector3, box_size: Vector3) -> OccluderInstance3D:
	var occ := OccluderInstance3D.new()
	occ.name = occ_name
	var shape := BoxOccluder3D.new()
	shape.size = box_size
	occ.occluder = shape
	occ.position = pos
	parent.add_child(occ)
	return occ

static var _box_mesh_cache: Dictionary = {}
static var _box_shape_cache: Dictionary = {}

static func _get_cached_box_mesh(box_size: Vector3) -> BoxMesh:
	var key := "%.3f_%.3f_%.3f" % [box_size.x, box_size.y, box_size.z]
	if _box_mesh_cache.has(key):
		return _box_mesh_cache[key] as BoxMesh
	var m := BoxMesh.new()
	m.size = box_size
	_box_mesh_cache[key] = m
	return m

static func _get_cached_box_shape(box_size: Vector3) -> BoxShape3D:
	var key := "%.3f_%.3f_%.3f" % [box_size.x, box_size.y, box_size.z]
	if _box_shape_cache.has(key):
		return _box_shape_cache[key] as BoxShape3D
	var s := BoxShape3D.new()
	s.size = box_size
	_box_shape_cache[key] = s
	return s

static func add_solid_box(
	parent: Node3D,
	box_name: String,
	pos: Vector3,
	box_size: Vector3,
	mat: Material,
	lod_end: float = 0.0,
	rot_deg: Vector3 = Vector3.ZERO,
	cast_shadows: bool = true
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg

	var col := CollisionShape3D.new()
	col.shape = _get_cached_box_shape(box_size)
	body.add_child(col)

	var mi := MeshInstance3D.new()
	mi.mesh = _get_cached_box_mesh(box_size)
	mi.material_override = mat
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod_end > 0.0:
		mi.visibility_range_end = lod_end
		mi.visibility_range_end_margin = 18.0
	body.add_child(mi)

	parent.add_child(body)
	return body

static func add_mesh_only_box(
	parent: Node3D,
	box_name: String,
	pos: Vector3,
	box_size: Vector3,
	mat: Material,
	lod_end: float = 0.0,
	rot_deg: Vector3 = Vector3.ZERO,
	cast_shadows: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	mi.mesh = _get_cached_box_mesh(box_size)
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod_end > 0.0:
		mi.visibility_range_end = lod_end
		mi.visibility_range_end_margin = 16.0
	parent.add_child(mi)
	return mi

static func add_skyscraper(
	parent: Node3D,
	b_name: String,
	base_pos: Vector3,
	footprint: Vector2,
	height: float,
	mats: NusantaraPBRMaterials,
	glass_tint: Color,
	frame_tint: Color
) -> void:
	if try_spawn_external_building(parent, b_name.to_lower(), base_pos):
		return

	var root := Node3D.new()
	root.name = b_name
	root.position = base_pos
	parent.add_child(root)

	var glass_mat := mats.get_skyscraper_glass(glass_tint)
	var frame_mat := mats.get_building_concrete(frame_tint)
	var trim_mat := mats.get_simple(Color(0.14, 0.15, 0.18), 0.42, 0.68)

	var podium_h := 7.2
	add_mesh_only_box(root, "FoundationSkirt", Vector3(0, -0.06, 0), Vector3(footprint.x + 0.45, 0.36, footprint.y + 0.45), trim_mat, 220.0, Vector3.ZERO, false)
	add_solid_box(root, "Podium", Vector3(0, podium_h * 0.5 - 0.10, 0), Vector3(footprint.x, podium_h + 0.20, footprint.y), frame_mat)
	add_mesh_only_box(root, "LobbyGlassBand", Vector3(0, 2.8, 0), Vector3(footprint.x + 0.18, 4.2, footprint.y + 0.18), glass_mat, 240.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "EntranceCanopy", Vector3(0, 4.8, footprint.y * 0.5 + 1.6), Vector3(footprint.x * 0.52, 0.28, 3.2), trim_mat, 180.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "PodiumTerrace", Vector3(0, podium_h + 0.35, 0), Vector3(footprint.x + 0.4, 0.6, footprint.y + 0.4), trim_mat, 220.0, Vector3.ZERO, false)

	var main_h := height - podium_h
	var tw := footprint.x * 0.84
	var td := footprint.y * 0.84
	add_solid_box(root, "TowerCore", Vector3(0, podium_h + main_h * 0.5, 0), Vector3(tw, main_h, td), glass_mat)
	add_box_occluder(root, "TowerOccluder", Vector3(0, height * 0.48, 0), Vector3(tw * 0.94, height * 0.92, td * 0.94))

	# Sirip arsitektural & kolom sudut agar siluet gedung modern seperti GTA V Downtown
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			add_mesh_only_box(
				root,
				"CornerPillar_%d_%d" % [int(sx), int(sz)],
				Vector3(sx * (tw * 0.5 - 0.35), podium_h + main_h * 0.5, sz * (td * 0.5 - 0.35)),
				Vector3(1.2, main_h + 0.5, 1.2),
				frame_mat,
				300.0,
				Vector3.ZERO,
				false
			)
	for fin_x: float in [-tw * 0.22, tw * 0.22]:
		add_mesh_only_box(root, "VertFin_%s" % str(fin_x), Vector3(fin_x, podium_h + main_h * 0.5, 0), Vector3(0.45, main_h, td + 0.55), frame_mat, 260.0, Vector3.ZERO, false)

	var mid_y := podium_h + main_h * 0.52
	add_mesh_only_box(root, "MidBelt", Vector3(0, mid_y, 0), Vector3(tw + 0.65, 1.2, td + 0.65), frame_mat, 280.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "UpperSetback", Vector3(0, height + 2.2, 0), Vector3(tw * 0.72, 4.4, td * 0.72), glass_mat, 340.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "CrownParapet", Vector3(0, height + 4.5, 0), Vector3(tw * 0.75, 0.55, td * 0.75), frame_mat, 320.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "HelipadTrim", Vector3(0, height + 4.85, 0), Vector3(tw * 0.54, 0.22, td * 0.54), trim_mat, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "MechPenthouse", Vector3(tw * 0.20, height + 5.65, -td * 0.18), Vector3(tw * 0.22, 1.6, td * 0.22), frame_mat, 240.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "Spire", Vector3(0, height + 9.2, 0), Vector3(0.44, 9.2, 0.44), trim_mat, 260.0, Vector3.ZERO, false)

	var beacon_mat: StandardMaterial3D
	if mats != null and mats.has_method("get_emissive_beacon"):
		beacon_mat = mats.get_emissive_beacon()
	else:
		beacon_mat = StandardMaterial3D.new()
		beacon_mat.albedo_color = Color(0.95, 0.14, 0.12)
		beacon_mat.emission_enabled = true
		beacon_mat.emission = Color(1.0, 0.18, 0.12)
		beacon_mat.emission_energy_multiplier = 2.8
	add_mesh_only_box(root, "AviationBeacon", Vector3(0, height + 13.8, 0), Vector3(0.46, 0.42, 0.46), beacon_mat, 300.0, Vector3.ZERO, false)

static func add_urban_building(
	parent: Node3D,
	b_name: String,
	base_pos: Vector3,
	b_size: Vector3,
	wall_col: Color,
	mats: NusantaraPBRMaterials,
	accent_col: Color = Color(0.74, 0.54, 0.18)
) -> void:
	if try_spawn_external_building(parent, b_name.to_lower(), base_pos):
		return

	var root := Node3D.new()
	root.name = b_name
	root.position = base_pos
	parent.add_child(root)

	var facade_mat := mats.get_urban_facade(wall_col, maxi(3, int(b_size.x / 3.5)), maxi(2, int(b_size.y / 3.2)))
	var trim_mat := mats.get_building_concrete(wall_col.darkened(0.28))
	var accent_mat := mats.get_simple(accent_col, 0.48, 0.28)
	var metal_mat := mats.get_corrugated_metal(Color(0.32, 0.35, 0.38))

	add_solid_box(root, "Body", Vector3(0, b_size.y * 0.5 - 0.10, 0), Vector3(b_size.x, b_size.y + 0.20, b_size.z), facade_mat)
	add_box_occluder(root, "BuildingOccluder", Vector3(0, b_size.y * 0.48, 0), Vector3(b_size.x * 0.94, b_size.y * 0.90, b_size.z * 0.94))
	add_mesh_only_box(root, "BasePlinth", Vector3(0, -0.02, 0), Vector3(b_size.x + 0.34, 0.44, b_size.z + 0.34), trim_mat, 200.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "RoofParapet", Vector3(0, b_size.y + 0.28, 0), Vector3(b_size.x + 0.5, 0.55, b_size.z + 0.5), trim_mat, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "SignBand", Vector3(0, 3.8, b_size.z * 0.5 + 0.12), Vector3(b_size.x * 0.65, 0.85, 0.22), accent_mat, 180.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "EntryCanopy", Vector3(0, 3.1, b_size.z * 0.5 + 1.05), Vector3(b_size.x * 0.44, 0.22, 2.1), trim_mat, 180.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "ACUnit", Vector3(b_size.x * 0.22, b_size.y + 0.90, -b_size.z * 0.15), Vector3(2.4, 0.9, 1.8), metal_mat, 180.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "WaterTank", Vector3(-b_size.x * 0.24, b_size.y + 1.15, b_size.z * 0.16), Vector3(1.5, 1.5, 1.5), mats.get_simple(Color(0.20, 0.32, 0.44), 0.38, 0.45), 180.0, Vector3.ZERO, false)

static func add_ruko_row(
	parent: Node3D,
	r_name: String,
	start_pos: Vector3,
	count: int,
	along_z: bool,
	facing_dir: float,
	mats: NusantaraPBRMaterials
) -> void:
	var root := Node3D.new()
	root.name = r_name
	root.position = start_pos
	parent.add_child(root)

	var wall_cols := [
		Color(0.84, 0.81, 0.74),
		Color(0.72, 0.76, 0.78),
		Color(0.82, 0.70, 0.58),
		Color(0.68, 0.66, 0.62),
	]
	var sign_cols := [
		Color(0.92, 0.54, 0.10),
		Color(0.14, 0.52, 0.86),
		Color(0.12, 0.66, 0.44),
		Color(0.84, 0.20, 0.24),
	]

	var unit_w := 6.8
	var unit_d := 9.2
	var unit_h := 9.6
	var glass_mat := mats.get_skyscraper_glass(Color(0.16, 0.26, 0.34))
	var canopy_mat := mats.get_corrugated_metal(Color(0.22, 0.25, 0.30))
	var trim_mat := mats.get_building_concrete(Color(0.32, 0.33, 0.35))

	for i in range(count):
		var offset := Vector3(0, 0, i * unit_w) if along_z else Vector3(i * unit_w, 0, 0)
		var b := Node3D.new()
		b.name = "Ruko_%d" % i
		b.position = offset
		b.rotation_degrees = Vector3(0, 90.0 * facing_dir if along_z else (0.0 if facing_dir > 0 else 180.0), 0)
		root.add_child(b)

		var w_col: Color = wall_cols[i % wall_cols.size()]
		var s_col: Color = sign_cols[i % sign_cols.size()]
		var facade := mats.get_urban_facade(w_col, 3, 3)

		add_solid_box(b, "Body", Vector3(0, unit_h * 0.5 - 0.10, 0), Vector3(unit_w - 0.12, unit_h + 0.20, unit_d), facade)
		add_mesh_only_box(b, "ShopGlass", Vector3(0, 1.75, unit_d * 0.5 + 0.05), Vector3(unit_w * 0.76, 2.8, 0.08), glass_mat, 150.0, Vector3.ZERO, false)
		add_mesh_only_box(b, "Canopy", Vector3(0, 3.45, unit_d * 0.5 + 1.1), Vector3(unit_w - 0.2, 0.16, 2.2), canopy_mat, 170.0, Vector3(10, 0, 0), false)
		add_mesh_only_box(b, "SignBoard", Vector3(0, 4.15, unit_d * 0.5 + 0.15), Vector3(unit_w * 0.82, 0.72, 0.18), mats.get_simple(s_col, 0.42, 0.25), 160.0, Vector3.ZERO, false)
		add_mesh_only_box(b, "BalconySlab", Vector3(0, 6.2, unit_d * 0.5 + 0.55), Vector3(unit_w * 0.86, 0.18, 1.1), trim_mat, 170.0, Vector3.ZERO, false)
		add_mesh_only_box(b, "BalconyRail", Vector3(0, 6.75, unit_d * 0.5 + 1.05), Vector3(unit_w * 0.86, 0.85, 0.06), glass_mat, 150.0, Vector3.ZERO, false)
		add_mesh_only_box(b, "RoofTrim", Vector3(0, unit_h + 0.25, 0), Vector3(unit_w + 0.15, 0.5, unit_d + 0.3), trim_mat, 200.0, Vector3.ZERO, false)

static func add_indonesian_house(
	parent: Node3D,
	h_name: String,
	base_pos: Vector3,
	wall_col: Color,
	roof_col: Color,
	mats: NusantaraPBRMaterials,
	scale_mult: float = 1.0,
	style_variant: int = -1,
	rot_y_deg: float = 0.0
) -> void:
	if try_spawn_external_building(parent, h_name.to_lower(), base_pos, rot_y_deg):
		return

	var variant: int = style_variant if style_variant >= 0 else absi(h_name.hash()) % 3
	var root := Node3D.new()
	root.name = h_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var w := 9.5 * scale_mult
	var d := 8.5 * scale_mult
	var roof_mat := mats.get_building_concrete(roof_col)
	var porch_mat := mats.get_building_concrete(Color(0.76, 0.74, 0.68))
	var fence_mat := mats.get_brick_wall(Color(0.46, 0.42, 0.38))

	if variant == 1:
		# Rumah Modern Minimalis 2-Lantai + Balkon + Carport
		var h1 := 3.6 * scale_mult
		var h2 := 3.2 * scale_mult
		add_solid_box(root, "Floor1", Vector3(0, h1 * 0.5 - 0.10, 0), Vector3(w, h1 + 0.20, d), mats.get_urban_facade(wall_col, 3, 1))
		add_solid_box(root, "Floor2", Vector3(-w * 0.08, h1 + h2 * 0.5, -d * 0.06), Vector3(w * 0.80, h2, d * 0.82), mats.get_urban_facade(wall_col.lightened(0.06), 3, 1))
		add_mesh_only_box(root, "ModernFlatRoof", Vector3(-w * 0.08, h1 + h2 + 0.18, -d * 0.06), Vector3(w * 0.88, 0.36, d * 0.90), roof_mat, 240.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BalconyRail", Vector3(-w * 0.08, h1 + 0.55, d * 0.42), Vector3(w * 0.76, 0.9, 0.08), mats.get_skyscraper_glass(Color(0.18, 0.30, 0.38)), 180.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "CarportCanopy", Vector3(w * 0.34, h1 * 0.85, d * 0.5 + 1.6 * scale_mult), Vector3(w * 0.42, 0.14, 3.2 * scale_mult), mats.get_corrugated_metal(Color(0.24, 0.26, 0.30)), 180.0, Vector3(6, 0, 0), false)
		add_mesh_only_box(root, "FrontDoor", Vector3(-w * 0.16, 1.3 * scale_mult, d * 0.51), Vector3(1.25 * scale_mult, 2.35 * scale_mult, 0.14), mats.get_simple(Color(0.24, 0.14, 0.08), 0.65), 180.0, Vector3.ZERO, false)
	else:
		# Rumah Tropis Nusantara Atap Genteng Miring + Beranda + Pagar (variant 0 atau 2)
		var h := (4.8 if variant == 2 else 4.3) * scale_mult
		add_solid_box(root, "HouseWalls", Vector3(0, h * 0.5 - 0.10, 0), Vector3(w, h + 0.20, d), mats.get_urban_facade(wall_col, 3, 2))

		var roof_mi := MeshInstance3D.new()
		roof_mi.name = "PitchedRoof"
		var prism := PrismMesh.new()
		prism.left_to_right = 0.5
		prism.size = Vector3(w + 1.5, 2.4 * scale_mult, d + 1.6)
		roof_mi.mesh = prism
		roof_mi.material_override = roof_mat
		roof_mi.position = Vector3(0, h + 1.18 * scale_mult, 0)
		roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		roof_mi.visibility_range_end = 260.0
		root.add_child(roof_mi)

		add_solid_box(root, "PorchFloor", Vector3(0, -0.02, d * 0.5 + 1.1 * scale_mult), Vector3(w * 0.74, 0.28, 2.2 * scale_mult), mats.get_sidewalk(), 200.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "PorchRoof", Vector3(0, h * 0.78, d * 0.5 + 1.1 * scale_mult), Vector3(w * 0.78, 0.18, 2.4 * scale_mult), roof_mat, 200.0, Vector3(12, 0, 0), false)
		add_mesh_only_box(root, "PorchPillarL", Vector3(-w * 0.30, h * 0.38, d * 0.5 + 1.9 * scale_mult), Vector3(0.30, h * 0.76, 0.30), porch_mat, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "PorchPillarR", Vector3(w * 0.30, h * 0.38, d * 0.5 + 1.9 * scale_mult), Vector3(0.30, h * 0.76, 0.30), porch_mat, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "FrontDoor", Vector3(0, 1.32 * scale_mult, d * 0.51), Vector3(1.22 * scale_mult, 2.30 * scale_mult, 0.14), mats.get_simple(Color(0.28, 0.16, 0.09), 0.68), 180.0, Vector3.ZERO, false)

		if variant == 2:
			add_solid_box(root, "GardenWallL", Vector3(-w * 0.36, 0.65, d * 0.5 + 2.8 * scale_mult), Vector3(w * 0.40, 1.3, 0.28), fence_mat, 160.0, Vector3.ZERO, false)
			add_solid_box(root, "GardenWallR", Vector3(w * 0.36, 0.65, d * 0.5 + 2.8 * scale_mult), Vector3(w * 0.40, 1.3, 0.28), fence_mat, 160.0, Vector3.ZERO, false)

static func add_bus_shelter(
	parent: Node3D,
	s_name: String,
	pos: Vector3,
	rot_y_deg: float,
	mats: NusantaraPBRMaterials,
	sign_label: String = "",
	accent_col: Color = Color(0.12, 0.46, 0.78)
) -> void:
	var root := Node3D.new()
	root.name = s_name
	root.position = pos
	root.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(root)

	var frame_mat := mats.get_simple(Color(0.14, 0.18, 0.24), 0.40, 0.72)
	var accent_mat := mats.get_simple(accent_col, 0.34, 0.24)
	var glass_mat := mats.get_skyscraper_glass(Color(0.16, 0.32, 0.44))
	var bench_mat := mats.get_simple(Color(0.86, 0.54, 0.10), 0.50)

	add_solid_box(root, "PlatformBase", Vector3(0, -0.02, -0.1), Vector3(6.2, 0.18, 2.8), mats.get_sidewalk(), 190.0, Vector3.ZERO, false)
	add_solid_box(root, "BackGlass", Vector3(0, 1.35, -0.8), Vector3(4.8, 2.3, 0.08), glass_mat, 180.0)
	add_mesh_only_box(root, "PostL", Vector3(-2.3, 1.35, -0.8), Vector3(0.14, 2.7, 0.14), frame_mat, 180.0)
	add_mesh_only_box(root, "PostR", Vector3(2.3, 1.35, -0.8), Vector3(0.14, 2.7, 0.14), frame_mat, 180.0)
	add_mesh_only_box(root, "CanopyRoof", Vector3(0, 2.75, 0.1), Vector3(5.4, 0.14, 2.2), frame_mat, 200.0, Vector3(-5, 0, 0))
	add_mesh_only_box(root, "CanopyStrip", Vector3(0, 2.86, 1.12), Vector3(5.46, 0.30, 0.16), accent_mat, 210.0)
	add_solid_box(root, "WaitBench", Vector3(0, 0.48, -0.35), Vector3(3.6, 0.12, 0.52), bench_mat, 160.0)
	add_mesh_only_box(root, "BusTotem", Vector3(2.8, 1.8, 0.2), Vector3(0.22, 3.4, 0.55), accent_mat, 180.0)
	if not sign_label.is_empty():
		_make_sign_label(root, "HalteSignF", Vector3(0.0, 2.88, 1.24), sign_label.to_upper(), Color(1.0, 1.0, 1.0), 24, 0.0085, 0.0)
		_make_sign_label(root, "HalteSignB", Vector3(0.0, 2.88, 1.00), sign_label.to_upper(), Color(1.0, 1.0, 1.0), 24, 0.0085, 180.0)

static func add_highway_gantry(parent: Node3D, g_name: String, pos: Vector3, span_w: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = g_name
	root.position = pos
	parent.add_child(root)

	var steel_mat := mats.get_simple(Color(0.46, 0.49, 0.52), 0.42, 0.78)
	var sign_mat := mats.get_simple(Color(0.06, 0.44, 0.24), 0.38, 0.12)
	add_mesh_only_box(root, "PillarL", Vector3(-span_w * 0.5, 3.4, 0), Vector3(0.38, 6.8, 0.38), steel_mat, 220.0)
	add_mesh_only_box(root, "PillarR", Vector3(span_w * 0.5, 3.4, 0), Vector3(0.38, 6.8, 0.38), steel_mat, 220.0)
	add_mesh_only_box(root, "CrossTruss", Vector3(0, 6.6, 0), Vector3(span_w + 0.6, 0.45, 0.45), steel_mat, 240.0)
	add_mesh_only_box(root, "SignLeft", Vector3(-span_w * 0.22, 6.6, 0.28), Vector3(4.6, 1.5, 0.12), sign_mat, 240.0)
	add_mesh_only_box(root, "SignRight", Vector3(span_w * 0.22, 6.6, 0.28), Vector3(4.6, 1.5, 0.12), sign_mat, 240.0)

static func add_flyover_bridge(
	parent: Node3D,
	b_name: String,
	center_pos: Vector3,
	total_len: float,
	deck_h: float,
	mats: NusantaraPBRMaterials
) -> void:
	var root := Node3D.new()
	root.name = b_name
	root.position = center_pos
	parent.add_child(root)

	var asphalt_mat := mats.get_asphalt_road()
	var concrete_mat := mats.get_building_concrete(Color(0.62, 0.62, 0.60))
	var rail_mat := mats.get_simple(Color(0.36, 0.38, 0.42), 0.45, 0.65)
	var yellow_mat := mats.get_simple(Color(0.95, 0.78, 0.24), 0.55)

	var deck_w := 12.0
	var flat_len := total_len * 0.44
	var ramp_len := total_len * 0.28
	var deck_top := deck_h + 0.275
	var ground_top := 0.02
	var ramp_rise := deck_top - ground_top
	var ramp_hyp := sqrt(ramp_len * ramp_len + ramp_rise * ramp_rise)
	var ramp_rad := atan2(ramp_rise, ramp_len)
	var ramp_deg := rad_to_deg(ramp_rad)
	var ramp_center_y := (deck_top + ground_top) * 0.5 - cos(ramp_rad) * 0.25
	var barrier_center_y := (deck_top + ground_top) * 0.5 + cos(ramp_rad) * 0.375

	# Dek datar tengah melintang sumbu X (melintasi HighwayNS di x=0)
	add_solid_box(root, "BridgeDeck", Vector3(0, deck_h, 0), Vector3(flat_len, 0.55, deck_w), asphalt_mat)
	add_mesh_only_box(root, "BridgeLine", Vector3(0, deck_h + 0.29, 0), Vector3(flat_len, 0.02, 0.22), yellow_mat, 220.0)
	add_solid_box(root, "BridgeBarrierN", Vector3(0, deck_h + 0.65, -deck_w * 0.5 + 0.25), Vector3(flat_len, 0.85, 0.40), concrete_mat)
	add_solid_box(root, "BridgeBarrierS", Vector3(0, deck_h + 0.65, deck_w * 0.5 - 0.25), Vector3(flat_len, 0.85, 0.40), concrete_mat)

	# Tanjakan Barat (-X) & Timur (+X) mulus menyentuh aspal tanah di y=0.02 tanpa undakan
	var ramp_x := flat_len * 0.5 + ramp_len * 0.5
	add_solid_box(root, "RampWest", Vector3(-ramp_x, ramp_center_y, 0), Vector3(ramp_hyp, 0.50, deck_w), asphalt_mat, 0.0, Vector3(0, 0, ramp_deg))
	add_solid_box(root, "RampEast", Vector3(ramp_x, ramp_center_y, 0), Vector3(ramp_hyp, 0.50, deck_w), asphalt_mat, 0.0, Vector3(0, 0, -ramp_deg))

	add_solid_box(root, "RampBarrierWN", Vector3(-ramp_x, barrier_center_y, -deck_w * 0.5 + 0.25), Vector3(ramp_hyp, 0.75, 0.36), rail_mat, 0.0, Vector3(0, 0, ramp_deg))
	add_solid_box(root, "RampBarrierWS", Vector3(-ramp_x, barrier_center_y, deck_w * 0.5 - 0.25), Vector3(ramp_hyp, 0.75, 0.36), rail_mat, 0.0, Vector3(0, 0, ramp_deg))
	add_solid_box(root, "RampBarrierEN", Vector3(ramp_x, barrier_center_y, -deck_w * 0.5 + 0.25), Vector3(ramp_hyp, 0.75, 0.36), rail_mat, 0.0, Vector3(0, 0, -ramp_deg))
	add_solid_box(root, "RampBarrierES", Vector3(ramp_x, barrier_center_y, deck_w * 0.5 - 0.25), Vector3(ramp_hyp, 0.75, 0.36), rail_mat, 0.0, Vector3(0, 0, -ramp_deg))

	# Tiang pancang beton di kiri-kanan HighwayNS (aman dari jalur jalan x=±14 dan ±28)
	for px: float in [-28.0, -14.0, 14.0, 28.0]:
		add_solid_box(root, "Pier_%d" % int(px), Vector3(px, deck_h * 0.48, 0), Vector3(1.6, deck_h * 0.96, 2.2), concrete_mat)

static func add_canal_and_arch_bridge(parent: Node3D, c_name: String, canal_x: float, road_z: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = c_name
	parent.add_child(root)

	var concrete_mat := mats.get_building_concrete(Color(0.42, 0.42, 0.40))
	var water_mat := mats.get_canal_water()
	var arch_mat := mats.get_simple(Color(0.76, 0.18, 0.16), 0.36, 0.62)

	# Saluran kanal air membentang Utara-Selatan sejajar distrik
	add_mesh_only_box(root, "CanalWater", Vector3(canal_x, 0.06, -45), Vector3(11.5, 0.04, 240), water_mat, 260.0, Vector3.ZERO, false)
	add_solid_box(root, "CanalWallL", Vector3(canal_x - 6.1, 0.28, -45), Vector3(0.7, 0.56, 240), concrete_mat, 220.0, Vector3.ZERO, false)
	add_solid_box(root, "CanalWallR", Vector3(canal_x + 6.1, 0.28, -45), Vector3(0.7, 0.56, 240), concrete_mat, 220.0, Vector3.ZERO, false)

	# Jembatan jalan raya di atas kanal pada sumbu road_z (landai mulus menyambung ke HighwayEW)
	var br_w := 17.0
	var deck_h := 1.15
	add_solid_box(root, "BridgeSpan", Vector3(canal_x, deck_h, road_z), Vector3(16.2, 0.38, br_w), mats.get_asphalt_road())
	add_solid_box(root, "BridgeRampW", Vector3(canal_x - 14.70, 0.533, road_z), Vector3(13.4, 0.34, br_w), mats.get_asphalt_road(), 0.0, Vector3(0, 0, 5.45))
	add_solid_box(root, "BridgeRampE", Vector3(canal_x + 14.70, 0.533, road_z), Vector3(13.4, 0.34, br_w), mats.get_asphalt_road(), 0.0, Vector3(0, 0, -5.45))
	add_solid_box(root, "ArchRailN", Vector3(canal_x, deck_h + 0.55, road_z - br_w * 0.48), Vector3(16.2, 0.72, 0.35), concrete_mat)
	add_solid_box(root, "ArchRailS", Vector3(canal_x, deck_h + 0.55, road_z + br_w * 0.48), Vector3(16.2, 0.72, 0.35), concrete_mat)

	# Pelengkung baja merah ikon jembatan Nusantara
	for rz: float in [road_z - br_w * 0.48, road_z + br_w * 0.48]:
		add_mesh_only_box(root, "ArchSideL_%d" % int(rz), Vector3(canal_x - 4.2, deck_h + 2.4, rz), Vector3(8.5, 0.45, 0.45), arch_mat, 220.0, Vector3(0, 0, 26))
		add_mesh_only_box(root, "ArchSideR_%d" % int(rz), Vector3(canal_x + 4.2, deck_h + 2.4, rz), Vector3(8.5, 0.45, 0.45), arch_mat, 220.0, Vector3(0, 0, -26))
		add_mesh_only_box(root, "ArchCrown_%d" % int(rz), Vector3(canal_x, deck_h + 4.0, rz), Vector3(3.6, 0.45, 0.45), arch_mat, 220.0)

static func add_harbor_crane(parent: Node3D, c_name: String, pos: Vector3, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = c_name
	root.position = pos
	parent.add_child(root)

	var yellow_steel := mats.get_simple(Color(0.88, 0.58, 0.08), 0.42, 0.68)
	var dark_steel := mats.get_simple(Color(0.18, 0.20, 0.24), 0.46, 0.72)

	for sx: float in [-3.5, 3.5]:
		for sz: float in [-3.5, 3.5]:
			add_solid_box(root, "Leg_%d_%d" % [int(sx), int(sz)], Vector3(sx, 8.5, sz), Vector3(0.75, 17.0, 0.75), yellow_steel, 260.0)
	add_mesh_only_box(root, "TopBeam", Vector3(0, 17.5, 0), Vector3(9.0, 1.4, 24.0), yellow_steel, 280.0)
	add_mesh_only_box(root, "OperatorCab", Vector3(0, 14.5, 3.5), Vector3(2.8, 2.4, 3.2), dark_steel, 240.0)

static func add_tropical_tree(parent: Node3D, t_name: String, base_pos: Vector3, mats: NusantaraPBRMaterials, is_palm: bool = false, scale_mult: float = 1.0) -> void:
	var bark_mat := mats.get_bark_material()
	var foliage_mat := mats.get_foliage_material(is_palm)

	var trunk_h := (6.4 if is_palm else 4.0) * scale_mult
	var body := StaticBody3D.new()
	body.name = t_name + "_Body"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = base_pos + Vector3(0, trunk_h * 0.5, 0)
	body.rotation_degrees = Vector3(randf_range(-4.0, 4.0), randf_range(0.0, 360.0), randf_range(-4.0, 4.0))

	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.30 * scale_mult
	cyl.height = trunk_h
	cs.shape = cyl
	body.add_child(cs)

	var card := QuadMesh.new()
	card.size = Vector2(3.5 * scale_mult, 3.1 * scale_mult) if not is_palm else Vector2(3.3 * scale_mult, 1.65 * scale_mult)

	if is_palm:
		# Batang kelapa melengkung 3 ruas alami
		var seg_h := trunk_h / 3.0
		var lean_x := 0.0
		var top_center := Vector3(0, trunk_h * 0.5 - 0.15, 0)
		for s in range(3):
			var seg_mesh := CylinderMesh.new()
			var t0 := float(s) / 3.0
			var t1 := float(s + 1) / 3.0
			seg_mesh.bottom_radius = lerpf(0.30, 0.13, t0) * scale_mult
			seg_mesh.top_radius = lerpf(0.30, 0.13, t1) * scale_mult
			seg_mesh.height = seg_h + 0.12
			seg_mesh.radial_segments = 7
			var seg_mi := MeshInstance3D.new()
			seg_mi.mesh = seg_mesh
			seg_mi.material_override = bark_mat
			var y_off := -trunk_h * 0.5 + (float(s) + 0.5) * seg_h
			lean_x += 0.24 * float(s) * scale_mult
			seg_mi.position = Vector3(lean_x, y_off, 0.0)
			seg_mi.rotation_degrees = Vector3(0, 0, -4.5 * float(s))
			seg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if s > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			seg_mi.visibility_range_end = 210.0
			body.add_child(seg_mi)
			if s == 2:
				top_center = Vector3(lean_x + 0.16 * scale_mult, y_off + seg_h * 0.48, 0.0)

		for i in range(6):
			var ang := (TAU / 6.0) * float(i)
			var frond := MeshInstance3D.new()
			frond.name = "Frond_%d" % i
			frond.mesh = card
			frond.material_override = foliage_mat
			frond.position = top_center + Vector3(cos(ang) * 1.48 * scale_mult, -0.05, sin(ang) * 1.48 * scale_mult)
			frond.rotation_degrees = Vector3(-66.0 if (i % 2 == 0) else -54.0, -rad_to_deg(ang) + 90.0, 0.0)
			frond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			frond.visibility_range_end = 190.0
			body.add_child(frond)
	else:
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.21 * scale_mult
		trunk.bottom_radius = 0.40 * scale_mult
		trunk.height = trunk_h
		trunk.radial_segments = 7
		var t_mi := MeshInstance3D.new()
		t_mi.mesh = trunk
		t_mi.material_override = bark_mat
		t_mi.visibility_range_end = 190.0
		body.add_child(t_mi)

		for b in range(2):
			var branch_mi := MeshInstance3D.new()
			var b_cyl := CylinderMesh.new()
			b_cyl.top_radius = 0.07 * scale_mult
			b_cyl.bottom_radius = 0.13 * scale_mult
			b_cyl.height = 1.9 * scale_mult
			b_cyl.radial_segments = 5
			branch_mi.mesh = b_cyl
			branch_mi.material_override = bark_mat
			branch_mi.position = Vector3((0.45 if b == 0 else -0.45) * scale_mult, trunk_h * 0.42, (0.15 if b == 0 else -0.15) * scale_mult)
			branch_mi.rotation_degrees = Vector3(14.0 if b == 0 else -14.0, 0, -32.0 if b == 0 else 32.0)
			branch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			branch_mi.visibility_range_end = 150.0
			body.add_child(branch_mi)

		var cluster_offsets := [
			Vector3(0.0, trunk_h * 0.5 + 1.05 * scale_mult, 0.0),
			Vector3(1.12 * scale_mult, trunk_h * 0.5 + 0.55 * scale_mult, 0.62 * scale_mult),
			Vector3(-1.08 * scale_mult, trunk_h * 0.5 + 0.60 * scale_mult, -0.58 * scale_mult),
			Vector3(0.45 * scale_mult, trunk_h * 0.5 + 1.48 * scale_mult, -0.78 * scale_mult),
		]
		for j in range(cluster_offsets.size()):
			var off: Vector3 = cluster_offsets[j]
			for k in range(2):
				var leaf_card := MeshInstance3D.new()
				leaf_card.name = "Foliage_%d_%d" % [j, k]
				leaf_card.mesh = card
				leaf_card.material_override = foliage_mat
				leaf_card.position = off
				leaf_card.rotation_degrees = Vector3(18.0 * float(k) - 9.0, float(j * 45 + k * 82), 10.0 - float(k * 20))
				leaf_card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				leaf_card.visibility_range_end = 190.0
				leaf_card.visibility_range_end_margin = 18.0
				body.add_child(leaf_card)

	parent.add_child(body)

static func add_fishing_boat(parent: Node3D, b_name: String, pos: Vector3, yaw_deg: float, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = b_name
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	parent.add_child(root)

	var hull_mat := mats.get_simple(Color(0.88, 0.89, 0.90), 0.38, 0.10)
	var stripe_mat := mats.get_simple(Color(0.10, 0.36, 0.68), 0.42, 0.15)
	var wood_mat := mats.get_simple(Color(0.46, 0.30, 0.16), 0.78)
	var glass_mat := mats.get_skyscraper_glass(Color(0.16, 0.36, 0.50))

	add_solid_box(root, "MainHull", Vector3(0, 0.18, 0), Vector3(2.6, 0.90, 6.2), hull_mat, 240.0)
	add_mesh_only_box(root, "HullStripe", Vector3(0, 0.44, 0), Vector3(2.66, 0.20, 6.22), stripe_mat, 220.0)
	add_mesh_only_box(root, "BowProw", Vector3(0, 0.25, 3.85), Vector3(1.5, 0.78, 2.2), hull_mat, 220.0, Vector3(-12, 45, 0))
	add_mesh_only_box(root, "DeckWood", Vector3(0, 0.64, -0.3), Vector3(2.2, 0.08, 5.2), wood_mat, 200.0)
	add_mesh_only_box(root, "CabinBody", Vector3(0, 1.25, 0.3), Vector3(1.85, 1.15, 2.5), hull_mat, 220.0)
	add_mesh_only_box(root, "CabinWindshield", Vector3(0, 1.32, 1.56), Vector3(1.65, 0.65, 0.12), glass_mat, 200.0, Vector3(-14, 0, 0))
	add_mesh_only_box(root, "Mast", Vector3(0, 2.55, 0.1), Vector3(0.10, 2.6, 0.10), wood_mat, 200.0)
	add_mesh_only_box(root, "OutboardMotor", Vector3(0, 0.45, -3.25), Vector3(0.45, 0.85, 0.55), mats.get_simple(Color(0.16, 0.18, 0.20), 0.35, 0.7), 180.0)

static func add_beach_umbrella_set(parent: Node3D, u_name: String, pos: Vector3, canopy_col: Color, mats: NusantaraPBRMaterials) -> void:
	var root := Node3D.new()
	root.name = u_name
	root.position = pos
	parent.add_child(root)

	var wood_mat := mats.get_simple(Color(0.55, 0.38, 0.22), 0.78)
	var fabric_mat := mats.get_simple(canopy_col, 0.82)
	var cushion_mat := mats.get_simple(Color(0.92, 0.90, 0.86), 0.86)

	var pole := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.04
	pcyl.bottom_radius = 0.04
	pcyl.height = 2.4
	pole.mesh = pcyl
	pole.material_override = wood_mat
	pole.position = Vector3(0, 1.2, 0)
	pole.visibility_range_end = 150.0
	root.add_child(pole)

	var canopy := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.08
	cone.bottom_radius = 1.65
	cone.height = 0.52
	cone.radial_segments = 10
	canopy.mesh = cone
	canopy.material_override = fabric_mat
	canopy.position = Vector3(0, 2.32, 0)
	canopy.visibility_range_end = 165.0
	root.add_child(canopy)

	for lx: float in [-1.1, 1.1]:
		add_mesh_only_box(root, "LoungerFrame_%d" % int(lx), Vector3(lx, 0.22, 0.35), Vector3(0.75, 0.14, 1.85), wood_mat, 130.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "LoungerPad_%d" % int(lx), Vector3(lx, 0.32, 0.35), Vector3(0.68, 0.08, 1.75), cushion_mat, 130.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "LoungerBack_%d" % int(lx), Vector3(lx, 0.52, -0.45), Vector3(0.68, 0.08, 0.65), cushion_mat, 130.0, Vector3(-32, 0, 0), false)

static func add_street_lamp(parent: Node3D, l_name: String, base_pos: Vector3, mats: NusantaraPBRMaterials) -> void:
	var pole_mat := mats.get_simple(Color(0.14, 0.15, 0.18), 0.42, 0.72)
	var bulb_mat := mats.get_street_lamp_bulb()
	add_mesh_only_box(parent, l_name + "_Pole", base_pos + Vector3(0, 2.9, 0), Vector3(0.16, 5.8, 0.16), pole_mat, 145.0, Vector3.ZERO, false)
	add_mesh_only_box(parent, l_name + "_Arm", base_pos + Vector3(0, 5.75, 0.45), Vector3(0.14, 0.12, 1.1), pole_mat, 140.0, Vector3.ZERO, false)
	add_mesh_only_box(parent, l_name + "_Head", base_pos + Vector3(0, 5.65, 0.85), Vector3(0.36, 0.10, 0.46), bulb_mat, 135.0, Vector3.ZERO, false)

static func add_traffic_light(parent: Node3D, tl_name: String, base_pos: Vector3, mats: NusantaraPBRMaterials, rot_y_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.name = tl_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0, rot_y_deg, 0)
	parent.add_child(root)

	var pole_mat := mats.get_simple(Color(0.13, 0.14, 0.17), 0.42, 0.70)
	add_mesh_only_box(root, "Pole", Vector3(0, 2.6, 0), Vector3(0.20, 5.2, 0.20), pole_mat, 145.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "Cantilever", Vector3(1.8, 5.0, 0), Vector3(3.6, 0.18, 0.18), pole_mat, 145.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "SignalBox", Vector3(2.8, 4.6, 0.12), Vector3(0.42, 1.15, 0.30), pole_mat, 135.0, Vector3.ZERO, false)

	var colors := [Color(0.88, 0.16, 0.14), Color(0.92, 0.68, 0.10), Color(0.14, 0.82, 0.34)]
	for i in range(3):
		var m := StandardMaterial3D.new()
		m.albedo_color = colors[i]
		m.emission_enabled = true
		m.emission = colors[i]
		m.emission_energy_multiplier = 2.0 if i == 2 else 0.30
		add_mesh_only_box(root, "Bulb_%d" % i, Vector3(2.8, 4.95 - i * 0.34, 0.28), Vector3(0.22, 0.22, 0.06), m, 130.0, Vector3.ZERO, false)

static func add_crosswalk(parent: Node3D, cw_name: String, center_pos: Vector3, along_x: bool, mats: NusantaraPBRMaterials, road_width: float = 14.0, y_top: float = 0.075) -> void:
	var white_mat := mats.get_simple(Color(0.90, 0.91, 0.90), 0.72)
	var batch := PropBatcher.new()
	var usable_w := maxf(road_width - 2.2, 4.0)
	var step := 1.85
	var count := maxi(3, int(usable_w / step) + 1)
	var half_span := float(count - 1) * step * 0.5
	var s_size := Vector3(0.90, 0.014, 3.6) if along_x else Vector3(3.6, 0.014, 0.90)
	for i in range(count):
		var c_off := -half_span + float(i) * step
		var offset := Vector3(c_off, y_top, 0.0) if along_x else Vector3(0.0, y_top, c_off)
		batch.add_box("Stripes", s_size, white_mat, center_pos + offset, Basis.IDENTITY, 150.0, false)
	batch.flush(parent, cw_name)

static func add_stop_bar(batch: PropBatcher, key: String, pos: Vector3, half_lane_w: float, along_x: bool, mats: NusantaraPBRMaterials, y_top: float = 0.076, lod_end: float = 155.0) -> void:
	## Garis berhenti (stop line) putih tebal di depan persimpangan atau zebra cross (satu sisi lajur atau penuh).
	var white_mat := mats.get_simple(Color(0.94, 0.95, 0.94), 0.65)
	var sz := Vector3(half_lane_w, 0.014, 0.48) if along_x else Vector3(0.48, 0.014, half_lane_w)
	batch.add_box(key, sz, white_mat, Vector3(pos.x, y_top, pos.z), Basis.IDENTITY, lod_end, false)

static func _split_axis_ranges(c_min: float, c_max: float, skip_ranges: Array) -> Array[Vector2]:
	var segs: Array[Vector2] = [Vector2(c_min, c_max)]
	for sr: Variant in skip_ranges:
		var r: Vector2 = sr as Vector2
		var next_segs: Array[Vector2] = []
		for seg: Vector2 in segs:
			if r.y <= seg.x or r.x >= seg.y:
				next_segs.append(seg)
			else:
				if r.x > seg.x + 0.4:
					next_segs.append(Vector2(seg.x, r.x))
				if r.y < seg.y - 0.4:
					next_segs.append(Vector2(r.y, seg.y))
		segs = next_segs
	return segs

static func add_straight_road_markings(
	batch: PropBatcher,
	center: Vector3,
	length: float,
	width: float,
	along_x: bool,
	mats: NusantaraPBRMaterials,
	y_top: float = 0.068,
	double_center: bool = false,
	center_is_yellow: bool = true,
	add_edge_lines: bool = true,
	add_lane_dividers: bool = false,
	dash_len: float = 4.5,
	dash_step: float = 10.0,
	skip_ranges: Array = [],
	lod_end: float = 240.0
) -> void:
	## Tambahkan marka jalan lurus lengkap (garis tengah ganda/putus, garis tepi putih, pembagi lajur) dalam batch MultiMesh tunggal.
	var yellow_mat := mats.get_simple(Color(0.95, 0.78, 0.24), 0.55)
	var white_mat := mats.get_simple(Color(0.92, 0.93, 0.94), 0.60)
	var c_mat: Material = yellow_mat if center_is_yellow else white_mat
	var c_key := "MarkYellow" if center_is_yellow else "MarkWhite"
	var axis_c := center.x if along_x else center.z
	var segs := _split_axis_ranges(axis_c - length * 0.5, axis_c + length * 0.5, skip_ranges)
	var edge_off := maxf(width * 0.5 - 0.58, 1.5)
	var lane_off := width * 0.25

	for seg: Vector2 in segs:
		var s_len := seg.y - seg.x
		var s_mid := (seg.x + seg.y) * 0.5
		if s_len < 1.2:
			continue

		if double_center:
			for sd: float in [-0.20, 0.20]:
				var pos := Vector3(s_mid, y_top, center.z + sd) if along_x else Vector3(center.x + sd, y_top, s_mid)
				var sz := Vector3(s_len, 0.012, 0.16) if along_x else Vector3(0.16, 0.012, s_len)
				batch.add_box(c_key, sz, c_mat, pos, Basis.IDENTITY, lod_end, false)
		else:
			var t_cur := seg.x + dash_len * 0.5 + 0.6
			while t_cur + dash_len * 0.5 <= seg.y - 0.4:
				var pos := Vector3(t_cur, y_top, center.z) if along_x else Vector3(center.x, y_top, t_cur)
				var sz := Vector3(dash_len, 0.012, 0.22) if along_x else Vector3(0.22, 0.012, dash_len)
				batch.add_box(c_key, sz, c_mat, pos, Basis.IDENTITY, lod_end, false)
				t_cur += dash_step

		if add_edge_lines:
			for side: float in [-1.0, 1.0]:
				var off := side * edge_off
				var e_pos := Vector3(s_mid, y_top, center.z + off) if along_x else Vector3(center.x + off, y_top, s_mid)
				var e_sz := Vector3(s_len, 0.012, 0.18) if along_x else Vector3(0.18, 0.012, s_len)
				batch.add_box("MarkWhite", e_sz, white_mat, e_pos, Basis.IDENTITY, lod_end, false)

		if add_lane_dividers and width >= 13.0:
			for side: float in [-1.0, 1.0]:
				var l_off := side * lane_off
				var lt := seg.x + 2.5
				while lt + 2.0 <= seg.y - 1.5:
					var l_pos := Vector3(lt, y_top, center.z + l_off) if along_x else Vector3(center.x + l_off, y_top, lt)
					var l_sz := Vector3(3.2, 0.012, 0.14) if along_x else Vector3(0.14, 0.012, 3.2)
					batch.add_box("MarkWhite", l_sz, white_mat, l_pos, Basis.IDENTITY, minf(lod_end, 190.0), false)
					lt += 12.0

static func add_storm_drain(parent: Node3D, sd_name: String, pos: Vector3, mats: NusantaraPBRMaterials) -> void:
	var iron_mat := mats.get_simple(Color(0.14, 0.15, 0.17), 0.52, 0.72)
	add_mesh_only_box(parent, sd_name + "_Frame", pos + Vector3(0, 0.068, 0), Vector3(0.75, 0.02, 1.25), iron_mat, 110.0, Vector3.ZERO, false)

static func add_roleplay_marker(
	parent: Node3D,
	m_name: String,
	pos: Vector3,
	prompt: String,
	title: String,
	message: String,
	marker_color: Color,
	rp_action: String = ""
) -> InteractableObject:
	var mi := MeshInstance3D.new()
	mi.name = m_name + "_Beacon"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.78
	cyl.bottom_radius = 0.78
	cyl.height = 0.16
	mi.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = marker_color
	mat.emission_enabled = true
	mat.emission = marker_color
	mat.emission_energy_multiplier = 1.6
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.09, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 140.0
	parent.add_child(mi)

	var area := InteractableObject.new()
	area.name = m_name
	area.interact_type = InteractableObject.InteractType.INFO
	area.prompt_label = prompt
	area.info_title = title
	area.info_message = message
	area.set_meta("rp_action", rp_action)
	area.position = pos + Vector3(0, 0.9, 0)

	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.0
	cs.shape = sph
	area.add_child(cs)
	parent.add_child(area)
	return area

# ---------------------------------------------------------------------------
# EKSPANSI KOTA: RUMAH 3 KELAS (RENDAH / MENENGAH / MEWAH), JALAN MELIUK L/U/Y,
# RAMBU LALU LINTAS, PETUNJUK ARAH, & BANGUNAN PENGISI LAHAN KOSONG
# ---------------------------------------------------------------------------

static func _make_sign_label(parent: Node3D, l_name: String, pos: Vector3, txt: String, col: Color, font_sz: int = 38, px_sz: float = 0.011, rot_y_deg: float = 0.0) -> void:
	var lbl := Label3D.new()
	lbl.name = l_name
	lbl.text = txt
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	lbl.modulate = col
	lbl.outline_modulate = Color(0.04, 0.05, 0.07, 0.92)
	lbl.outline_size = 5
	lbl.font_size = font_sz
	lbl.pixel_size = px_sz
	lbl.visibility_range_end = 120.0
	lbl.visibility_range_end_margin = 12.0
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	parent.add_child(lbl)

static func add_house_tiered(
	parent: Node3D,
	h_name: String,
	base_pos: Vector3,
	tier: int,
	rot_y_deg: float,
	mats: NusantaraPBRMaterials,
	seed_idx: int = 0
) -> void:
	## tier 0 = Rendah (Rumah Sederhana / Subsidi)
	## tier 1 = Menengah (Minimalis Modern 1.5 - 2 Lantai + Carport)
	## tier 2 = Mewah (Villa / Residence 2 Lantai + Balkon Kaca, Kolam, Garasi Ganda, Pagar Pilar)
	var root := Node3D.new()
	root.name = h_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var concrete_grey := mats.get_building_concrete(Color(0.74, 0.72, 0.68))
	var dark_metal := mats.get_simple(Color(0.18, 0.20, 0.24), 0.44, 0.72)
	var wood_mat := mats.get_teak_wood(Color(0.46, 0.29, 0.16))
	var glass_mat := mats.get_skyscraper_glass(Color(0.16, 0.34, 0.46))

	if tier <= 0:
		# KELAS RENDAH — Rumah Sederhana / Subsidi (Tipe 36/45)
		var wall_palette: Array = [
			Color(0.84, 0.80, 0.70),
			Color(0.74, 0.82, 0.78),
			Color(0.88, 0.78, 0.66),
			Color(0.78, 0.78, 0.82),
		]
		var roof_palette: Array = [
			Color(0.56, 0.24, 0.16),
			Color(0.42, 0.26, 0.18),
			Color(0.32, 0.36, 0.40),
		]
		var w_col: Color = wall_palette[absi(seed_idx) % wall_palette.size()]
		var r_col: Color = roof_palette[absi(seed_idx) % roof_palette.size()]
		var wall_mat := mats.get_urban_facade(w_col, 2, 1)
		var roof_mat := mats.get_corrugated_metal(r_col)

		add_solid_box(root, "Body", Vector3(0, 1.60, 0), Vector3(6.8, 3.60, 6.2), wall_mat, 220.0, Vector3.ZERO, true)
		var roof_mi := MeshInstance3D.new()
		roof_mi.name = "Roof"
		var prism := PrismMesh.new()
		prism.left_to_right = 0.5
		prism.size = Vector3(7.6, 1.45, 7.0)
		roof_mi.mesh = prism
		roof_mi.material_override = roof_mat
		roof_mi.position = Vector3(0, 4.10, 0)
		roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		roof_mi.visibility_range_end = 210.0
		root.add_child(roof_mi)

		add_mesh_only_box(root, "PorchSlab", Vector3(0, -0.02, 3.7), Vector3(4.6, 0.22, 1.4), concrete_grey, 160.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "Awning", Vector3(0, 2.55, 3.75), Vector3(4.8, 0.12, 1.5), roof_mat, 160.0, Vector3(11.0, 0.0, 0.0), false)
		add_mesh_only_box(root, "Door", Vector3(-0.7, 1.15, 3.14), Vector3(0.95, 2.1, 0.10), wood_mat, 140.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "LowFenceL", Vector3(-2.3, 0.45, 4.8), Vector3(2.4, 0.9, 0.20), concrete_grey, 140.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "LowFenceR", Vector3(2.3, 0.45, 4.8), Vector3(2.4, 0.9, 0.20), concrete_grey, 140.0, Vector3.ZERO, false)

	elif tier == 1:
		# KELAS MENENGAH — Minimalis Modern 2 Lantai + Carport + Kisi Kayu
		var wall_palette: Array = [
			Color(0.90, 0.89, 0.85),
			Color(0.84, 0.86, 0.88),
			Color(0.88, 0.83, 0.76),
		]
		var accent_palette: Array = [
			Color(0.32, 0.36, 0.42),
			Color(0.46, 0.34, 0.24),
			Color(0.24, 0.40, 0.38),
		]
		var w_col: Color = wall_palette[absi(seed_idx) % wall_palette.size()]
		var a_col: Color = accent_palette[absi(seed_idx) % accent_palette.size()]
		var wall_mat := mats.get_urban_facade(w_col, 3, 2)
		var accent_mat := mats.get_building_concrete(a_col)

		add_solid_box(root, "GroundFloor", Vector3(0, 1.75, 0), Vector3(9.6, 3.90, 8.8), wall_mat, 260.0, Vector3.ZERO, true)
		add_solid_box(root, "UpperFloor", Vector3(-0.75, 5.25, -0.35), Vector3(8.0, 3.2, 7.6), wall_mat, 260.0, Vector3.ZERO, true)
		add_mesh_only_box(root, "FlatRoof", Vector3(-0.75, 7.05, -0.35), Vector3(8.7, 0.42, 8.4), accent_mat, 240.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "TimberPanel", Vector3(2.9, 5.15, 3.42), Vector3(1.15, 2.9, 0.14), wood_mat, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BalconySlab", Vector3(-0.75, 3.78, 3.95), Vector3(7.6, 0.20, 1.25), concrete_grey, 190.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BalconyGlass", Vector3(-0.75, 4.35, 4.50), Vector3(7.4, 0.92, 0.08), glass_mat, 175.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "CarportRoof", Vector3(2.9, 3.05, 5.65), Vector3(3.6, 0.14, 3.1), dark_metal, 185.0, Vector3(4.0, 0.0, 0.0), false)
		add_mesh_only_box(root, "CarportPost", Vector3(4.45, 1.52, 6.95), Vector3(0.22, 3.05, 0.22), dark_metal, 170.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "CarportPad", Vector3(2.9, -0.02, 5.65), Vector3(3.7, 0.16, 3.4), concrete_grey, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "Door", Vector3(-1.8, 1.22, 4.46), Vector3(1.3, 2.35, 0.12), wood_mat, 160.0, Vector3.ZERO, false)
		add_solid_box(root, "FenceL", Vector3(-3.3, 0.72, 7.2), Vector3(3.4, 1.45, 0.26), accent_mat, 170.0, Vector3.ZERO, false)
		add_solid_box(root, "FenceR", Vector3(3.8, 0.72, 7.2), Vector3(2.0, 1.45, 0.26), accent_mat, 170.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "IronGate", Vector3(0.5, 0.70, 7.2), Vector3(4.2, 1.32, 0.08), dark_metal, 160.0, Vector3.ZERO, false)

	else:
		# KELAS MEWAH — Villa / Residence Tropis 2 Lantai + Balkon Kaca, Kolam, Garasi Ganda & Pilar Gerbang
		var marble_mat := mats.get_building_concrete(Color(0.95, 0.94, 0.90))
		var slate_mat := mats.get_building_concrete(Color(0.22, 0.24, 0.28))
		var pool_water := mats.get_canal_water()
		var lawn_mat := mats.get_simple(Color(0.20, 0.48, 0.22), 0.90)
		var gold_trim := mats.get_simple(Color(0.84, 0.68, 0.28), 0.30, 0.75)

		add_solid_box(root, "MainGround", Vector3(0, 2.15, -0.4), Vector3(16.2, 4.70, 11.4), marble_mat, 300.0, Vector3.ZERO, true)
		add_solid_box(root, "UpperSuite", Vector3(-1.4, 6.45, -0.8), Vector3(13.0, 4.0, 9.6), marble_mat, 300.0, Vector3.ZERO, true)
		add_mesh_only_box(root, "GrandOverhang", Vector3(-0.8, 8.70, -0.4), Vector3(15.4, 0.56, 12.2), slate_mat, 280.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "AccentTrim", Vector3(-0.8, 8.42, 5.65), Vector3(15.2, 0.18, 0.18), gold_trim, 230.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GlassCurtain1", Vector3(-2.6, 2.2, 5.36), Vector3(7.4, 3.6, 0.12), glass_mat, 230.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GlassCurtain2", Vector3(-2.0, 6.3, 4.08), Vector3(9.4, 3.1, 0.12), glass_mat, 230.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "UpperBalconyDeck", Vector3(-1.4, 4.56, 5.05), Vector3(13.0, 0.26, 2.2), slate_mat, 240.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "UpperBalconyGlass", Vector3(-1.4, 5.18, 6.08), Vector3(12.8, 0.98, 0.08), glass_mat, 210.0, Vector3.ZERO, false)
		# Garasi ganda samping kanan
		add_solid_box(root, "DoubleGarage", Vector3(5.6, 1.80, 5.8), Vector3(5.8, 4.00, 4.8), slate_mat, 240.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GarageDoor", Vector3(5.6, 1.45, 8.24), Vector3(4.8, 2.6, 0.12), dark_metal, 200.0, Vector3.ZERO, false)
		# Teras & kolam renang pribadi depan kiri
		add_mesh_only_box(root, "LawnPad", Vector3(-1.2, -0.02, 8.0), Vector3(14.0, 0.16, 6.2), lawn_mat, 210.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "PoolRim", Vector3(-3.8, 0.06, 8.2), Vector3(6.6, 0.28, 3.6), marble_mat, 220.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "PoolWater", Vector3(-3.8, 0.17, 8.2), Vector3(5.8, 0.10, 2.9), pool_water, 220.0, Vector3.ZERO, false)
		# Pagar pilar mewah + gerbang besi
		add_solid_box(root, "PillarWallL", Vector3(-5.8, 1.15, 11.2), Vector3(6.0, 2.3, 0.42), slate_mat, 210.0, Vector3.ZERO, false)
		add_solid_box(root, "PillarWallR", Vector3(6.2, 1.15, 11.2), Vector3(5.2, 2.3, 0.42), slate_mat, 210.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GatePillarL", Vector3(-2.6, 1.45, 11.2), Vector3(0.75, 2.9, 0.75), marble_mat, 200.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GatePillarR", Vector3(3.4, 1.45, 11.2), Vector3(0.75, 2.9, 0.75), marble_mat, 200.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "LuxuryGate", Vector3(0.4, 1.05, 11.2), Vector3(5.4, 2.0, 0.12), dark_metal, 190.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GateLampL", Vector3(-2.6, 3.05, 11.2), Vector3(0.36, 0.28, 0.36), gold_trim, 160.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "GateLampR", Vector3(3.4, 3.05, 11.2), Vector3(0.36, 0.28, 0.36), gold_trim, 160.0, Vector3.ZERO, false)

static func add_curved_road_chain(
	parent: Node3D,
	r_name: String,
	points: Array,
	road_w: float,
	mats: NusantaraPBRMaterials,
	add_guardrail: bool = false,
	y_base: float = 0.028
) -> void:
	## Bangun jaringan jalan melengkung / liter L / liter U / persimpangan Y tanpa z-fighting & tanpa celah.
	if points.size() < 2:
		return
	var root := Node3D.new()
	root.name = r_name
	parent.add_child(root)

	var asphalt_mat := mats.get_asphalt_road()
	var curb_mat := mats.get_building_concrete(Color(0.56, 0.56, 0.54))
	var dash_mat := mats.get_simple(Color(0.95, 0.80, 0.24), 0.52)
	var edge_mat := mats.get_simple(Color(0.86, 0.86, 0.84), 0.65)
	var rail_mat := mats.get_simple(Color(0.68, 0.71, 0.75), 0.42, 0.62)

	var curb_batch := PropBatcher.new()
	var mark_batch := PropBatcher.new()
	var cap_cyl := CylinderMesh.new()
	cap_cyl.top_radius = road_w * 0.50
	cap_cyl.bottom_radius = road_w * 0.50
	cap_cyl.height = 0.08
	cap_cyl.radial_segments = 18

	var last_idx := points.size() - 2
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var delta := b - a
		delta.y = 0.0
		var seg_len := delta.length()
		if seg_len < 1.0:
			continue
		var mid := (a + b) * 0.5
		var dir_n := delta / seg_len
		var yaw_rad := atan2(delta.x, delta.z)
		var yaw_deg := rad_to_deg(yaw_rad)
		var basis_rot := Basis(Vector3.UP, yaw_rad)
		# Sedikit overlap di ujung tikungan agar mulus tanpa celah segitiga
		var overlap_len := seg_len + minf(road_w * 0.44, 3.6)
		var seg_y := y_base + float(i % 2) * 0.006

		add_solid_box(
			root,
			"Seg_%d" % i,
			Vector3(mid.x, seg_y, mid.z),
			Vector3(road_w, 0.08, overlap_len),
			asphalt_mat,
			0.0,
			Vector3(0.0, yaw_deg, 0.0),
			false
		)

		# Garis tengah putus-putus (shared unit box batch)
		var dash_count := maxi(1, int(seg_len / 7.5))
		for di in range(dash_count):
			var t := (float(di) + 0.5) / float(dash_count)
			var dp := a.lerp(b, t)
			mark_batch.add_box("CenterDash", Vector3(0.24, 0.02, 2.8), dash_mat, Vector3(dp.x, seg_y + 0.049, dp.z), basis_rot, 0.0, false)

		# Pangkas curb & guardrail di ujung awal/akhir agar mulut persimpangan terbuka lega untuk kendaraan
		var trim_start := 2.6 if i == 0 else 0.0
		var trim_end := 2.6 if i == last_idx else 0.0
		var side_len := seg_len - trim_start - trim_end
		var side_mid := a + dir_n * (trim_start + side_len * 0.5)

		# Garis tepi putih + trotoar/pembatas kiri-kanan
		for side: float in [-1.0, 1.0]:
			var lat: Vector3 = basis_rot.x * (side * (road_w * 0.45))
			mark_batch.add_box("EdgeLine", Vector3(0.16, 0.02, seg_len), edge_mat, Vector3(mid.x + lat.x, seg_y + 0.047, mid.z + lat.z), basis_rot, 0.0, false)

			if side_len >= 1.0:
				var curb_lat: Vector3 = basis_rot.x * (side * (road_w * 0.5 + 0.24))
				curb_batch.add_box("Curb", Vector3(0.45, 0.16, side_len), curb_mat, Vector3(side_mid.x + curb_lat.x, seg_y + 0.08, side_mid.z + curb_lat.z), basis_rot, 0.0, false)

				if add_guardrail:
					var rail_lat: Vector3 = basis_rot.x * (side * (road_w * 0.5 + 0.52))
					curb_batch.add_box("Guardrail", Vector3(0.18, 0.56, side_len * 0.96), rail_mat, Vector3(side_mid.x + rail_lat.x, seg_y + 0.46, side_mid.z + rail_lat.z), basis_rot, 0.0, false)

		# Tutup sambungan bulat di vertex tikungan tajam (di-batch ke MultiMesh agar hemat draw call)
		if i < points.size() - 2:
			curb_batch.add_instance("BendCaps", cap_cyl, asphalt_mat, Transform3D(Basis.IDENTITY, Vector3(b.x, seg_y - 0.001, b.z)), 0.0, false)

	mark_batch.flush(root, "Markings")
	curb_batch.flush(root, "Curbs")

static func add_traffic_sign(
	parent: Node3D,
	s_name: String,
	pos: Vector3,
	rot_y_deg: float,
	sign_kind: String,
	mats: NusantaraPBRMaterials
) -> void:
	## Rambu lalu lintas ringan (tanpa shadow, visibility 120m): stop, speed_40, speed_60, curve_l, curve_r, fork_y, crosswalk, yield, no_park.
	var root := Node3D.new()
	root.name = s_name
	root.position = pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var pole_mat := mats.get_simple(Color(0.55, 0.58, 0.62), 0.45, 0.72)
	add_mesh_only_box(root, "Pole", Vector3(0.0, 1.55, 0.0), Vector3(0.09, 3.1, 0.09), pole_mat, 120.0, Vector3.ZERO, false)

	var bg_col := Color(0.95, 0.76, 0.08)
	var fg_col := Color(0.08, 0.09, 0.12)
	var label_txt := "!"
	var is_round := false
	var is_rect := false

	match sign_kind:
		"stop":
			bg_col = Color(0.84, 0.12, 0.14)
			fg_col = Color(1.0, 1.0, 1.0)
			label_txt = "STOP"
			is_round = true
		"speed_40":
			bg_col = Color(0.96, 0.96, 0.96)
			fg_col = Color(0.82, 0.12, 0.12)
			label_txt = "40"
			is_round = true
		"speed_60":
			bg_col = Color(0.96, 0.96, 0.96)
			fg_col = Color(0.82, 0.12, 0.12)
			label_txt = "60"
			is_round = true
		"no_park":
			bg_col = Color(0.12, 0.34, 0.78)
			fg_col = Color(1.0, 1.0, 1.0)
			label_txt = "P×"
			is_round = true
		"curve_l":
			bg_col = Color(0.96, 0.78, 0.08)
			label_txt = "↰"
		"curve_r":
			bg_col = Color(0.96, 0.78, 0.08)
			label_txt = "↱"
		"fork_y":
			bg_col = Color(0.96, 0.78, 0.08)
			label_txt = "Y"
		"yield":
			bg_col = Color(0.96, 0.96, 0.96)
			fg_col = Color(0.84, 0.12, 0.14)
			label_txt = "▽"
		"crosswalk":
			bg_col = Color(0.10, 0.44, 0.82)
			fg_col = Color(1.0, 1.0, 1.0)
			label_txt = "ZEBRA"
			is_rect = true

	var board_mat := mats.get_simple(bg_col, 0.35, 0.15)
	if is_round:
		var rim := MeshInstance3D.new()
		rim.name = "PlateRim"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.46
		cyl.bottom_radius = 0.46
		cyl.height = 0.06
		cyl.radial_segments = 8 if sign_kind == "stop" else 14
		rim.mesh = cyl
		rim.material_override = mats.get_simple(Color(0.84, 0.12, 0.14), 0.35, 0.15)
		rim.position = Vector3(0.0, 3.02, 0.04)
		rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.visibility_range_end = 120.0
		root.add_child(rim)

		var face := MeshInstance3D.new()
		face.name = "PlateFace"
		var fcyl := CylinderMesh.new()
		fcyl.top_radius = 0.37 if sign_kind != "stop" else 0.43
		fcyl.bottom_radius = fcyl.top_radius
		fcyl.height = 0.07
		fcyl.radial_segments = 8 if sign_kind == "stop" else 14
		face.mesh = fcyl
		face.material_override = board_mat
		face.position = Vector3(0.0, 3.02, 0.045)
		face.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.visibility_range_end = 120.0
		root.add_child(face)
	elif is_rect:
		add_mesh_only_box(root, "Plate", Vector3(0.0, 3.02, 0.04), Vector3(0.88, 0.72, 0.06), board_mat, 120.0, Vector3.ZERO, false)
	else:
		add_mesh_only_box(root, "Plate", Vector3(0.0, 3.02, 0.04), Vector3(0.70, 0.70, 0.06), board_mat, 120.0, Vector3(0.0, 0.0, 45.0), false)

	_make_sign_label(root, "SignText", Vector3(0.0, 3.02, 0.095), label_txt, fg_col, 34 if label_txt.length() > 2 else 46, 0.0085, 0.0)

static func add_direction_board(
	parent: Node3D,
	d_name: String,
	pos: Vector3,
	rot_y_deg: float,
	line1: String,
	line2: String,
	mats: NusantaraPBRMaterials
) -> void:
	## Papan petunjuk arah hijau khas jalan raya Indonesia dengan tulisan dua baris.
	var root := Node3D.new()
	root.name = d_name
	root.position = pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var pole_mat := mats.get_simple(Color(0.52, 0.55, 0.60), 0.45, 0.70)
	var board_mat := mats.get_simple(Color(0.05, 0.42, 0.23), 0.36, 0.10)
	var border_mat := mats.get_simple(Color(0.95, 0.96, 0.96), 0.42, 0.05)

	add_mesh_only_box(root, "PoleL", Vector3(-1.55, 2.0, 0.0), Vector3(0.14, 4.0, 0.14), pole_mat, 160.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "PoleR", Vector3(1.55, 2.0, 0.0), Vector3(0.14, 4.0, 0.14), pole_mat, 160.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "Frame", Vector3(0.0, 3.75, 0.08), Vector3(4.55, 1.80, 0.08), border_mat, 160.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "Board", Vector3(0.0, 3.75, 0.12), Vector3(4.32, 1.56, 0.06), board_mat, 160.0, Vector3.ZERO, false)

	_make_sign_label(root, "Line1", Vector3(0.0, 4.05, 0.18), line1, Color(1.0, 1.0, 1.0), 34, 0.009, 0.0)
	_make_sign_label(root, "Line2", Vector3(0.0, 3.45, 0.18), line2, Color(0.96, 0.88, 0.42), 30, 0.0085, 0.0)

static func add_landmark_filler(
	parent: Node3D,
	l_name: String,
	pos: Vector3,
	rot_y_deg: float,
	kind: String,
	mats: NusantaraPBRMaterials,
	is_main_park: bool = false
) -> void:
	## Bangunan fasilitas pengisi lahan kosong agar kota hidup & autentik Indonesia.
	var root := Node3D.new()
	root.name = l_name
	root.position = pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var conc := mats.get_building_concrete(Color(0.86, 0.85, 0.81))
	var glass := mats.get_skyscraper_glass(Color(0.20, 0.38, 0.50))

	match kind:
		"minimarket":
			var red := mats.get_simple(Color(0.84, 0.18, 0.18), 0.38, 0.12)
			var blue := mats.get_simple(Color(0.10, 0.38, 0.78), 0.38, 0.12)
			var yellow := mats.get_simple(Color(0.96, 0.76, 0.10), 0.38, 0.10)
			add_solid_box(root, "Body", Vector3(0, 2.25, 0), Vector3(13.0, 4.90, 9.5), conc, 240.0, Vector3.ZERO, true)
			add_mesh_only_box(root, "FrontGlass", Vector3(0, 1.55, 4.82), Vector3(9.6, 2.8, 0.10), glass, 175.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "StripeRed", Vector3(0, 4.25, 4.88), Vector3(13.2, 0.45, 0.24), red, 200.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "StripeBlue", Vector3(0, 3.80, 4.88), Vector3(13.2, 0.35, 0.24), blue, 200.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "StripeYellow", Vector3(0, 3.45, 4.88), Vector3(13.2, 0.22, 0.24), yellow, 200.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "ParkingApron", Vector3(0, -0.02, 6.8), Vector3(13.4, 0.16, 4.2), mats.get_sidewalk(), 170.0, Vector3.ZERO, false)
			_make_sign_label(root, "Sign", Vector3(0, 4.10, 5.06), "MINIMARKET 24 JAM", Color(1.0, 1.0, 1.0), 32, 0.010, 0.0)
		"musholla":
			var white := mats.get_building_concrete(Color(0.94, 0.94, 0.92))
			var green := mats.get_simple(Color(0.08, 0.50, 0.28), 0.34, 0.22)
			var gold := mats.get_simple(Color(0.88, 0.72, 0.22), 0.28, 0.78)
			add_solid_box(root, "Hall", Vector3(0, 2.10, 0), Vector3(10.5, 4.60, 10.5), white, 240.0, Vector3.ZERO, true)
			add_mesh_only_box(root, "Veranda", Vector3(0, -0.02, 6.2), Vector3(10.5, 0.22, 2.4), conc, 180.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "RoofTrim", Vector3(0, 4.55, 0), Vector3(11.6, 0.45, 11.6), green, 230.0, Vector3.ZERO, false)
			var dome := MeshInstance3D.new()
			dome.name = "Dome"
			var sph := SphereMesh.new()
			sph.radius = 2.6
			sph.height = 3.2
			sph.radial_segments = 14
			sph.rings = 8
			dome.mesh = sph
			dome.material_override = green
			dome.position = Vector3(0, 5.2, 0)
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dome.visibility_range_end = 250.0
			root.add_child(dome)
			add_mesh_only_box(root, "Finial", Vector3(0, 7.25, 0), Vector3(0.24, 1.1, 0.24), gold, 220.0, Vector3.ZERO, false)
			_make_sign_label(root, "Sign", Vector3(0, 3.65, 5.36), "MUSHOLLA AL-IKHLAS", Color(0.95, 0.98, 0.90), 30, 0.0095, 0.0)
		"klinik":
			var white := mats.get_building_concrete(Color(0.95, 0.95, 0.96))
			var teal := mats.get_simple(Color(0.08, 0.56, 0.54), 0.36, 0.15)
			var red := mats.get_simple(Color(0.86, 0.16, 0.18), 0.38, 0.12)
			add_solid_box(root, "Body", Vector3(0, 3.10, 0), Vector3(14.5, 6.60, 10.2), white, 260.0, Vector3.ZERO, true)
			add_mesh_only_box(root, "TealBand", Vector3(0, 5.9, 5.18), Vector3(14.7, 0.85, 0.22), teal, 220.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "Canopy", Vector3(0, 3.0, 6.4), Vector3(6.4, 0.22, 2.6), teal, 190.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "CrossV", Vector3(0, 4.45, 5.26), Vector3(0.32, 1.15, 0.14), red, 200.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "CrossH", Vector3(0, 4.45, 5.26), Vector3(1.15, 0.32, 0.14), red, 200.0, Vector3.ZERO, false)
			_make_sign_label(root, "Sign", Vector3(0, 5.9, 5.38), "KLINIK SEHAT NUSANTARA", Color(1.0, 1.0, 1.0), 30, 0.009, 0.0)
		"sekolah":
			var cream := mats.get_building_concrete(Color(0.92, 0.88, 0.78))
			var blue := mats.get_simple(Color(0.14, 0.36, 0.68), 0.42, 0.15)
			var roof_red := mats.get_corrugated_metal(Color(0.58, 0.22, 0.16))
			add_solid_box(root, "MainWing", Vector3(0, 3.30, 0), Vector3(22.0, 7.00, 9.2), cream, 280.0, Vector3.ZERO, true)
			add_mesh_only_box(root, "TrimBand", Vector3(0, 3.45, 4.68), Vector3(22.2, 0.48, 0.18), blue, 220.0, Vector3.ZERO, false)
			var roof_mi := MeshInstance3D.new()
			roof_mi.name = "SchoolRoof"
			var prism := PrismMesh.new()
			prism.left_to_right = 0.5
			prism.size = Vector3(23.0, 2.2, 10.6)
			roof_mi.mesh = prism
			roof_mi.material_override = roof_red
			roof_mi.position = Vector3(0, 7.9, 0)
			roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			roof_mi.visibility_range_end = 260.0
			root.add_child(roof_mi)
			add_mesh_only_box(root, "Yard", Vector3(0, -0.02, 8.0), Vector3(22.0, 0.16, 6.8), mats.get_sidewalk(), 180.0, Vector3.ZERO, false)
			_make_sign_label(root, "Sign", Vector3(0, 5.4, 4.86), "SDN NUSANTARA 01", Color(0.10, 0.20, 0.44), 34, 0.011, 0.0)
		"warung":
			var wood := mats.get_teak_wood(Color(0.58, 0.38, 0.20))
			var tarp := mats.get_simple(Color(0.14, 0.52, 0.80), 0.72)
			add_solid_box(root, "Stall", Vector3(0, 1.35, 0), Vector3(6.2, 3.10, 4.4), wood, 190.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "Awning", Vector3(0, 2.65, 2.8), Vector3(6.6, 0.12, 2.2), tarp, 175.0, Vector3(14.0, 0.0, 0.0), false)
			add_mesh_only_box(root, "Counter", Vector3(0, 0.85, 2.3), Vector3(5.6, 0.96, 0.7), conc, 165.0, Vector3.ZERO, false)
			_make_sign_label(root, "Sign", Vector3(0, 2.95, 2.34), "WARUNG KOPI & MAKAN", Color(1.0, 0.94, 0.72), 26, 0.008, 0.0)
		"taman":
			var grass := mats.get_simple(Color(0.18, 0.46, 0.20), 0.92)
			var paver := mats.get_sidewalk()
			var stone := mats.get_building_concrete(Color(0.68, 0.68, 0.66))
			add_mesh_only_box(root, "Lawn", Vector3(0, -0.04, 0), Vector3(18.0, 0.18, 16.0), grass, 220.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "WalkX", Vector3(0, -0.02, 0), Vector3(18.0, 0.18, 2.6), paver, 180.0, Vector3.ZERO, false)
			add_mesh_only_box(root, "WalkZ", Vector3(0, -0.02, 0), Vector3(2.6, 0.18, 16.0), paver, 180.0, Vector3.ZERO, false)
			var fountain := MeshInstance3D.new()
			fountain.name = "Fountain"
			var cyl := CylinderMesh.new()
			cyl.top_radius = 2.2
			cyl.bottom_radius = 2.4
			cyl.height = 0.75
			cyl.radial_segments = 12
			fountain.mesh = cyl
			fountain.material_override = stone
			fountain.position = Vector3(0, 0.36, 0)
			fountain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fountain.visibility_range_end = 180.0
			root.add_child(fountain)
			add_mesh_only_box(root, "Pool", Vector3(0, 0.74, 0), Vector3(3.2, 0.06, 3.2), mats.get_canal_water(), 170.0, Vector3.ZERO, false)
			add_tropical_tree(root, "ParkTree_NW", Vector3(-6.2, 0, -5.2), mats, false, 0.92)
			add_tropical_tree(root, "ParkTree_NE", Vector3(6.2, 0, -5.2), mats, false, 0.96)
			add_tropical_tree(root, "ParkTree_SW", Vector3(-6.2, 0, 5.2), mats, true, 0.85)
			add_tropical_tree(root, "ParkTree_SE", Vector3(6.2, 0, 5.2), mats, true, 0.88)
			if is_main_park:
				var slate_mon := mats.get_simple(Color(0.08, 0.13, 0.22), 0.38, 0.24)
				var gold_mon := mats.get_simple(Color(0.96, 0.74, 0.14), 0.26, 0.78)
				var emerald_mon := mats.get_simple(Color(0.06, 0.74, 0.50), 0.30, 0.18)
				add_solid_box(root, "MonumentBase", Vector3(0, 0.28, -5.6), Vector3(8.2, 0.76, 1.3), stone, 260.0, Vector3.ZERO, false)
				add_solid_box(root, "MonumentTrim", Vector3(0, 0.72, -5.6), Vector3(7.6, 0.16, 0.9), gold_mon, 260.0, Vector3.ZERO, false)
				add_solid_box(root, "MonumentBoard", Vector3(0, 1.95, -5.6), Vector3(7.2, 2.30, 0.42), slate_mon, 280.0, Vector3.ZERO, false)
				add_mesh_only_box(root, "MonumentTopBar", Vector3(0, 3.16, -5.6), Vector3(7.4, 0.18, 0.50), gold_mon, 280.0, Vector3.ZERO, false)
				add_mesh_only_box(root, "MonumentAccentBar", Vector3(0, 1.15, -5.36), Vector3(5.6, 0.10, 0.08), emerald_mon, 240.0, Vector3.ZERO, false)
				_make_sign_label(root, "MonumentTitleF", Vector3(0, 2.28, -5.34), "NUSANTARA LIFE RP", Color(1.0, 0.84, 0.24), 48, 0.013, 0.0)
				_make_sign_label(root, "MonumentSubF", Vector3(0, 1.56, -5.34), "TAMAN KOTA • CHECKPOINT WARGA BARU", Color(0.92, 0.98, 0.96), 24, 0.0085, 0.0)
				_make_sign_label(root, "MonumentTitleB", Vector3(0, 2.28, -5.86), "NUSANTARA LIFE RP", Color(1.0, 0.84, 0.24), 48, 0.013, 180.0)
				_make_sign_label(root, "MonumentSubB", Vector3(0, 1.56, -5.86), "TAMAN KOTA • CHECKPOINT WARGA BARU", Color(0.92, 0.98, 0.96), 24, 0.0085, 180.0)

static func add_city_hall(
	parent: Node3D,
	base_pos: Vector3,
	rot_y_deg: float,
	mats: NusantaraPBRMaterials
) -> void:
	## Balaikota Nusantara — layanan pembuatan KTP warga baru & administrasi kependudukan.
	var root := Node3D.new()
	root.name = "BalaikotaNusantara"
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var marble := mats.get_building_concrete(Color(0.95, 0.94, 0.90))
	var cream := mats.get_building_concrete(Color(0.88, 0.84, 0.76))
	var navy := mats.get_simple(Color(0.10, 0.22, 0.42), 0.36, 0.24)
	var gold := mats.get_simple(Color(0.90, 0.72, 0.20), 0.28, 0.72)
	var glass := mats.get_skyscraper_glass(Color(0.18, 0.34, 0.48))
	var red_flag := mats.get_simple(Color(0.86, 0.14, 0.16), 0.55)
	var white_flag := mats.get_simple(Color(0.96, 0.96, 0.96), 0.55)
	var pole_mat := mats.get_simple(Color(0.75, 0.78, 0.82), 0.32, 0.78)

	# Teras & tangga depan rata dengan aspal/trotoar
	add_solid_box(root, "Plinth", Vector3(0.0, -0.06, 0.0), Vector3(20.0, 0.48, 14.0), cream, 320.0, Vector3.ZERO, false)
	add_solid_box(root, "FrontStep", Vector3(0.0, -0.05, 7.6), Vector3(11.0, 0.30, 1.8), marble, 260.0, Vector3.ZERO, false)
	# Bangunan utama
	add_solid_box(root, "MainHall", Vector3(0.0, 3.85, -0.4), Vector3(18.0, 7.70, 11.2), marble, 360.0, Vector3.ZERO, true)
	add_mesh_only_box(root, "RoofCornice", Vector3(0.0, 7.90, -0.2), Vector3(19.4, 0.55, 12.8), navy, 340.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GoldTrim", Vector3(0.0, 7.52, 5.26), Vector3(18.8, 0.22, 0.24), gold, 300.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "PorticoRoof", Vector3(0.0, 5.95, 6.2), Vector3(12.2, 0.45, 3.2), navy, 300.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "FrontGlass", Vector3(0.0, 2.25, 5.26), Vector3(9.4, 4.0, 0.12), glass, 240.0, Vector3.ZERO, false)
	# 4 Pilar depan megah
	for px: float in [-5.2, -2.0, 2.0, 5.2]:
		add_solid_box(root, "Pillar_%s" % str(px), Vector3(px, 2.95, 7.1), Vector3(0.62, 5.8, 0.62), marble, 260.0, Vector3.ZERO, false)
	# Tiang bendera Merah Putih di depan kanan
	add_mesh_only_box(root, "FlagPole", Vector3(7.6, 5.0, 6.6), Vector3(0.14, 10.4, 0.14), pole_mat, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "FlagRed", Vector3(8.55, 9.55, 6.6), Vector3(1.8, 0.56, 0.06), red_flag, 240.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "FlagWhite", Vector3(8.55, 8.99, 6.6), Vector3(1.8, 0.56, 0.06), white_flag, 240.0, Vector3.ZERO, false)

	_make_sign_label(root, "CityHallTitle", Vector3(0.0, 6.55, 7.90), "BALAIKOTA NUSANTARA", Color(1.0, 0.92, 0.56), 40, 0.011, 0.0)
	_make_sign_label(root, "CityHallSub", Vector3(0.0, 5.88, 7.90), "LAYANAN KTP & DATA WARGA", Color(0.95, 0.98, 1.0), 26, 0.0085, 0.0)

	add_roleplay_marker(
		root,
		"RP_BalaikotaKTP",
		Vector3(0.0, 0.08, 9.4),
		"Buat / Lihat KTP Warga",
		"BALAIKOTA NUSANTARA",
		"Warga baru wajib membuat KTP di Balaikota Nusantara untuk bekerja dan membeli kendaraan dealer.",
		Color(0.96, 0.78, 0.14),
		"OPEN_KTP_BALAIKOTA"
	)

static func add_item_shop(
	parent: Node3D,
	s_name: String,
	base_pos: Vector3,
	rot_y_deg: float,
	label_txt: String,
	mats: NusantaraPBRMaterials
) -> void:
	## Bangunan Toko Item / Minimarket Nusantara (Air Mineral, Makanan, Jerigen, Rokok, Toolkit).
	var root := Node3D.new()
	root.name = s_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var conc := mats.get_building_concrete(Color(0.92, 0.91, 0.87))
	var glass := mats.get_skyscraper_glass(Color(0.20, 0.42, 0.54))
	var red := mats.get_simple(Color(0.84, 0.16, 0.16), 0.36, 0.14)
	var blue := mats.get_simple(Color(0.10, 0.38, 0.78), 0.36, 0.14)
	var yellow := mats.get_simple(Color(0.96, 0.76, 0.10), 0.36, 0.12)
	var door_dark := mats.get_simple(Color(0.12, 0.16, 0.22), 0.42, 0.35)

	add_solid_box(root, "Body", Vector3(0.0, 2.12, 0.0), Vector3(11.0, 4.56, 8.2), conc, 260.0, Vector3.ZERO, true)
	add_mesh_only_box(root, "FrontGlass", Vector3(0.0, 1.45, 4.16), Vector3(8.2, 2.5, 0.10), glass, 200.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "DoorFrame", Vector3(0.0, 1.25, 4.21), Vector3(2.2, 2.4, 0.10), door_dark, 200.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "StripeRed", Vector3(0.0, 4.02, 4.22), Vector3(11.2, 0.44, 0.26), red, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "StripeBlue", Vector3(0.0, 3.58, 4.22), Vector3(11.2, 0.34, 0.26), blue, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "StripeYellow", Vector3(0.0, 3.24, 4.22), Vector3(11.2, 0.22, 0.26), yellow, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "Canopy", Vector3(0.0, 2.95, 4.95), Vector3(9.6, 0.18, 1.5), blue, 200.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "ParkingApron", Vector3(0.0, -0.02, 5.9), Vector3(11.8, 0.16, 3.6), mats.get_sidewalk(), 190.0, Vector3.ZERO, false)

	_make_sign_label(root, "Sign", Vector3(0.0, 3.84, 4.44), label_txt, Color(1.0, 1.0, 1.0), 30, 0.0095, 0.0)

	add_roleplay_marker(
		root,
		"RP_" + s_name,
		Vector3(0.0, 0.06, 6.2),
		"Belanja di " + label_txt,
		label_txt,
		"Beli Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), dan Toolkit Mekanik (50% perbaikan).",
		Color(0.06, 0.78, 0.56),
		"OPEN_ITEM_SHOP"
	)

static func add_clothing_store(
	parent: Node3D,
	s_name: String,
	base_pos: Vector3,
	rot_y_deg: float,
	mats: NusantaraPBRMaterials
) -> void:
	## Butik Toko Pakaian & Aksesoris Nusantara lengkap dengan pintu kaca otomatis & interior walk-in:
	## - Area Etalase Depan dengan manekin display
	## - Rak Baju (kiri) & Rak Sepatu/Tas (kanan)
	## - Bangku Tunggu tengah (SIT_BENCH)
	## - Kasir & Katalog (belakang kanan -> OPEN_CLOTHING_SHOP)
	## - Ruang Ganti ber-tirai & cermin (belakang kiri -> OPEN_FITTING_ROOM)
	var root := Node3D.new()
	root.name = s_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var w := 14.0
	var h := 4.6
	var d := 10.6
	var half_w := w * 0.5
	var half_d := d * 0.5
	var wall_t := 0.34
	var door_w := 3.2
	var door_h := 2.9

	var cream := mats.get_building_concrete(Color(0.95, 0.92, 0.88))
	var wall_in := mats.get_building_concrete(Color(0.92, 0.88, 0.83))
	var floor_tile := mats.get_building_concrete(Color(0.86, 0.82, 0.76))
	var charcoal := mats.get_simple(Color(0.14, 0.15, 0.19), 0.42, 0.25)
	var wood_warm := mats.get_simple(Color(0.44, 0.30, 0.20), 0.58, 0.05)
	var gold := mats.get_simple(Color(0.92, 0.72, 0.22), 0.28, 0.76)
	var rose := mats.get_simple(Color(0.76, 0.22, 0.44), 0.38, 0.15)
	var curtain_mat := mats.get_simple(Color(0.74, 0.34, 0.48), 0.86, 0.0)
	var rug_mat := mats.get_simple(Color(0.68, 0.28, 0.40), 0.92, 0.0)
	var mirror_mat := mats.get_simple(Color(0.78, 0.86, 0.92), 0.08, 0.88)
	var metal_rail := mats.get_simple(Color(0.72, 0.74, 0.78), 0.22, 0.85)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.72, 0.86, 0.96, 0.26)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	glass.metallic = 0.18
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 1. Lantai interior, ramp masuk, plafon, & atap parapet
	add_solid_box(root, "InteriorFloor", Vector3(0.0, -0.05, 0.0), Vector3(w, 0.30, d), floor_tile, 260.0, Vector3.ZERO, false)
	add_solid_box(root, "EntryRamp", Vector3(0.0, -0.04, half_d + 1.05), Vector3(door_w + 2.2, 0.24, 2.2), mats.get_sidewalk(), 200.0, Vector3(1.2, 0.0, 0.0), false)
	add_mesh_only_box(root, "Apron", Vector3(0.0, -0.06, half_d + 1.9), Vector3(w + 0.8, 0.16, 3.8), mats.get_sidewalk(), 190.0, Vector3.ZERO, false)
	add_solid_box(root, "CeilingRoof", Vector3(0.0, h + 0.18, 0.0), Vector3(w + 0.5, 0.36, d + 0.5), charcoal, 280.0, Vector3.ZERO, true)
	add_mesh_only_box(root, "RoofFascia", Vector3(0.0, h + 0.56, 0.0), Vector3(w + 0.7, 0.42, d + 0.7), charcoal, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GoldBand", Vector3(0.0, h + 0.08, half_d + 0.24), Vector3(w + 0.4, 0.20, 0.22), gold, 220.0, Vector3.ZERO, false)

	# 2. Dinding Belakang (-Z) solid agar cermin & kasir terlihat rapi
	add_solid_box(root, "BackWall", Vector3(0.0, h * 0.5, -half_d + wall_t * 0.5), Vector3(w, h, wall_t), wall_in, 260.0)

	# 3. Dinding Samping Kiri & Kanan (-X / +X) berjendela kaca lebar
	for sx: float in [-1.0, 1.0]:
		var side_lbl := "L" if sx < 0.0 else "R"
		var wx := sx * (half_w - wall_t * 0.5)
		add_solid_box(root, "SideWallLow_" + side_lbl, Vector3(wx, 0.65, 0.0), Vector3(wall_t, 1.30, d), cream, 240.0)
		add_solid_box(root, "SideWallHigh_" + side_lbl, Vector3(wx, h - 0.65, 0.0), Vector3(wall_t, 1.30, d), cream, 240.0)
		add_solid_box(root, "SidePillarBack_" + side_lbl, Vector3(wx, h * 0.5, -half_d + 1.4), Vector3(wall_t, h, 2.8), cream, 240.0)
		add_solid_box(root, "SidePillarFront_" + side_lbl, Vector3(wx, h * 0.5, half_d - 0.9), Vector3(wall_t, h, 1.8), cream, 240.0)
		add_mesh_only_box(root, "SideGlass_" + side_lbl, Vector3(wx, 2.25, 0.5), Vector3(0.08, h - 2.6, d - 4.6), glass, 190.0, Vector3.ZERO, false)

	# 4. Dinding Depan (+Z) bersegmen dengan bukaan pintu 3.2m x 2.9m & etalase kaca
	var fz := half_d - wall_t * 0.5
	var wing_w := (w - door_w) * 0.5 # 5.4m per sisi
	var wing_cx := door_w * 0.5 + wing_w * 0.5 # 4.3m
	for sx: float in [-1.0, 1.0]:
		var wl := "L" if sx < 0.0 else "R"
		add_solid_box(root, "FrontLow_" + wl, Vector3(sx * wing_cx, 0.38, fz), Vector3(wing_w, 0.76, wall_t), cream, 240.0)
		add_solid_box(root, "FrontPillarOuter_" + wl, Vector3(sx * (half_w - 0.45), h * 0.5, fz), Vector3(0.90, h, wall_t), cream, 240.0)
		add_solid_box(root, "FrontPillarDoor_" + wl, Vector3(sx * (door_w * 0.5 + 0.16), door_h * 0.5, fz), Vector3(0.32, door_h, wall_t), charcoal, 220.0)
		add_mesh_only_box(root, "FrontGlass_" + wl, Vector3(sx * (door_w * 0.5 + 0.32 + (wing_w - 1.22) * 0.5), 1.84, fz), Vector3(wing_w - 1.22, 2.16, 0.08), glass, 200.0, Vector3.ZERO, false)
	# Transom atas pintu & etalase
	add_solid_box(root, "FrontHeader", Vector3(0.0, door_h + (h - door_h) * 0.5, fz), Vector3(w, h - door_h, wall_t), cream, 240.0)

	# 5. Papan Nama & Kanopi Depan
	add_mesh_only_box(root, "SignBoard", Vector3(0.0, 3.88, half_d + 0.14), Vector3(11.4, 0.90, 0.24), charcoal, 240.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "Awning", Vector3(0.0, 3.16, half_d + 0.85), Vector3(12.2, 0.18, 1.75), rose, 210.0, Vector3(8.0, 0.0, 0.0), false)
	_make_sign_label(root, "StoreTitle", Vector3(0.0, 3.98, half_d + 0.30), "TOKO PAKAIAN NUSANTARA", Color(1.0, 0.88, 0.42), 34, 0.010, 0.0)
	_make_sign_label(root, "StoreSub", Vector3(0.0, 3.36, half_d + 0.30), "BUKA • KASIR & RUANG GANTI DI DALAM", Color(0.98, 0.94, 0.96), 21, 0.008, 0.0)

	# 6. Pintu Kaca Ganda Berengsel Dua Arah:
	# - Poros engsel kiri di x = -1.58 & kanan di x = +1.58 (bebas dari kusen ±1.60)
	# - Karakter dari luar (+Z): otomatis mengayun ke luar
	# - Karakter dari dalam / terdorong (Z <= 0): langsung mengayun ke dalam
	var door_rig := AutoSlidingDoor.new()
	door_rig.name = "AutoSlidingDoors"
	door_rig.position = Vector3(0.0, 0.10, fz)
	root.add_child(door_rig)

	var left_hinge := Node3D.new()
	left_hinge.name = "DoorHingeL"
	left_hinge.position = Vector3(-1.58, 0.0, 0.0)
	door_rig.add_child(left_hinge)
	var right_hinge := Node3D.new()
	right_hinge.name = "DoorHingeR"
	right_hinge.position = Vector3(1.58, 0.0, 0.0)
	door_rig.add_child(right_hinge)

	var leaf_bodies: Array[CollisionObject3D] = []
	for pair: Array in [[left_hinge, 1.0], [right_hinge, -1.0]]:
		var hinge: Node3D = pair[0]
		var inward_x: float = pair[1] # +1 dari kiri menuju tengah, -1 dari kanan menuju tengah
		var cx := inward_x * 0.78
		var glass_body := add_solid_box(hinge, "GlassPane", Vector3(cx, 1.40, 0.0), Vector3(1.54, 2.76, 0.06), glass, 180.0, Vector3.ZERO, false)
		leaf_bodies.append(glass_body)
		add_mesh_only_box(hinge, "FrameTop", Vector3(cx, 2.78, 0.0), Vector3(1.56, 0.08, 0.09), charcoal, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(hinge, "FrameBot", Vector3(cx, 0.06, 0.0), Vector3(1.56, 0.12, 0.09), charcoal, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(hinge, "FrameOuter", Vector3(inward_x * 0.03, 1.40, 0.0), Vector3(0.06, 2.76, 0.09), charcoal, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(hinge, "FrameInner", Vector3(inward_x * 1.53, 1.40, 0.0), Vector3(0.06, 2.76, 0.09), charcoal, 180.0, Vector3.ZERO, false)
		# Pegangan emas di sisi luar & dalam agar rapi saat berayun
		add_mesh_only_box(hinge, "HandleOut", Vector3(inward_x * 1.32, 1.18, 0.07), Vector3(0.04, 0.54, 0.04), gold, 180.0, Vector3.ZERO, false)
		add_mesh_only_box(hinge, "HandleIn", Vector3(inward_x * 1.32, 1.18, -0.07), Vector3(0.04, 0.54, 0.04), gold, 180.0, Vector3.ZERO, false)

	door_rig.setup(left_hinge, right_hinge, Vector3(4.6, 3.2, 5.4), leaf_bodies)

	# 7. Pencahayaan Interior Hangat (2 OmniLight tanpa shadow agar ringan di Android)
	for lx: float in [-3.2, 3.2]:
		var light := OmniLight3D.new()
		light.name = "BoutiqueLight_%s" % ("L" if lx < 0.0 else "R")
		light.position = Vector3(lx, 3.7, 0.0)
		light.light_color = Color(1.0, 0.94, 0.84)
		light.light_energy = 1.45
		light.omni_range = 13.0
		light.omni_attenuation = 1.2
		light.shadow_enabled = false
		root.add_child(light)
		add_mesh_only_box(root, "CeilingFixture_%s" % ("L" if lx < 0.0 else "R"), Vector3(lx, h - 0.06, 0.0), Vector3(1.6, 0.08, 0.36), gold, 140.0, Vector3.ZERO, false)

	# 8. Karpet Tengah & Bangku Tunggu (SIT_BENCH)
	add_mesh_only_box(root, "CenterRug", Vector3(0.0, 0.11, 0.4), Vector3(3.6, 0.02, 4.4), rug_mat, 140.0, Vector3.ZERO, false)
	add_solid_box(root, "WaitingBench_Seat", Vector3(0.0, 0.52, -0.3), Vector3(1.85, 0.08, 0.56), wood_warm, 110.0)
	add_mesh_only_box(root, "WaitingBench_Legs", Vector3(0.0, 0.31, -0.3), Vector3(1.62, 0.42, 0.38), charcoal, 100.0, Vector3.ZERO, false)
	var bench_sit := InteractableObject.new()
	bench_sit.name = "WaitingBench_Interact"
	bench_sit.interact_type = InteractableObject.InteractType.SIT_BENCH
	bench_sit.prompt_label = "Duduk di Bangku Butik"
	bench_sit.position = Vector3(0.0, 0.10, -0.3)
	var b_cs := CollisionShape3D.new()
	var b_sph := SphereShape3D.new()
	b_sph.radius = 1.15
	b_cs.shape = b_sph
	bench_sit.add_child(b_cs)
	root.add_child(bench_sit)

	# 9. Etalase Manekin Depan (tampak dari luar lewat kaca)
	var mannequin_cols: Array[Color] = [Color(0.84, 0.24, 0.34), Color(0.18, 0.46, 0.72)]
	for mi in range(2):
		var mx := -4.3 if mi == 0 else 4.3
		add_solid_box(root, "DisplayPodium_%d" % mi, Vector3(mx, 0.30, 3.65), Vector3(1.5, 0.40, 1.1), charcoal, 140.0)
		add_mesh_only_box(root, "MannequinPole_%d" % mi, Vector3(mx, 0.96, 3.65), Vector3(0.08, 0.92, 0.08), metal_rail, 140.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "MannequinTorso_%d" % mi, Vector3(mx, 1.48, 3.65), Vector3(0.46, 0.62, 0.24), mats.get_simple(mannequin_cols[mi], 0.72), 140.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "MannequinHead_%d" % mi, Vector3(mx, 1.94, 3.65), Vector3(0.22, 0.24, 0.22), cream, 140.0, Vector3.ZERO, false)

	# 10. Rak Baju Sisi Kiri (X = -5.75)
	var shirt_cols: Array[Color] = [
		Color(0.76, 0.48, 0.14), Color(0.14, 0.38, 0.68), Color(0.16, 0.52, 0.36),
		Color(0.72, 0.18, 0.24), Color(0.20, 0.22, 0.28), Color(0.86, 0.78, 0.64)
	]
	add_solid_box(root, "RackBaseL", Vector3(-5.75, 0.20, 0.1), Vector3(0.85, 0.20, 3.8), charcoal, 120.0)
	add_mesh_only_box(root, "RackPostL1", Vector3(-5.75, 1.15, -1.6), Vector3(0.06, 1.90, 0.06), metal_rail, 120.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "RackPostL2", Vector3(-5.75, 1.15, 1.8), Vector3(0.06, 1.90, 0.06), metal_rail, 120.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "RackBarL", Vector3(-5.75, 2.02, 0.1), Vector3(0.06, 0.06, 3.5), metal_rail, 120.0, Vector3.ZERO, false)
	for si in range(shirt_cols.size()):
		var sz := -1.25 + float(si) * 0.54
		add_mesh_only_box(root, "HangingShirt_%d" % si, Vector3(-5.75, 1.56, sz), Vector3(0.46, 0.78, 0.14), mats.get_simple(shirt_cols[si], 0.80), 110.0, Vector3.ZERO, false)

	# 11. Rak Sepatu & Tas Sisi Kanan (X = +5.75)
	add_solid_box(root, "ShelfBackR", Vector3(6.20, 1.20, 0.1), Vector3(0.18, 2.20, 3.6), wood_warm, 120.0)
	for sy: float in [0.58, 1.16, 1.74]:
		add_solid_box(root, "ShelfTier_%d" % int(sy * 10.0), Vector3(5.82, sy, 0.1), Vector3(0.66, 0.08, 3.4), wood_warm, 110.0)
	var item_cols: Array[Color] = [Color(0.18, 0.18, 0.22), Color(0.76, 0.34, 0.20), Color(0.92, 0.88, 0.82), Color(0.24, 0.44, 0.62)]
	for ti in range(4):
		var tz := -1.10 + float(ti) * 0.72
		add_mesh_only_box(root, "DisplayBag_%d" % ti, Vector3(5.78, 1.98, tz), Vector3(0.26, 0.36, 0.32), mats.get_simple(item_cols[ti], 0.64), 100.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "DisplayShoe_%d" % ti, Vector3(5.78, 1.32, tz), Vector3(0.32, 0.18, 0.22), mats.get_simple(item_cols[(ti + 1) % 4], 0.56), 100.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "DisplayBox_%d" % ti, Vector3(5.78, 0.76, tz), Vector3(0.36, 0.22, 0.34), cream, 100.0, Vector3.ZERO, false)

	# 12. Meja Kasir & Katalog (Belakang Kanan -> OPEN_CLOTHING_SHOP)
	add_solid_box(root, "CashierDesk", Vector3(3.15, 0.62, -3.15), Vector3(3.4, 1.04, 1.05), cream, 160.0)
	add_mesh_only_box(root, "CashierTop", Vector3(3.15, 1.18, -3.15), Vector3(3.55, 0.10, 1.18), charcoal, 150.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "CashierTrim", Vector3(3.15, 0.88, -2.60), Vector3(3.38, 0.08, 0.05), gold, 140.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "CashierMonitor", Vector3(2.45, 1.44, -3.18), Vector3(0.54, 0.38, 0.08), charcoal, 130.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "CashierBackdrop", Vector3(3.15, 2.35, -4.86), Vector3(4.2, 2.3, 0.12), charcoal, 160.0, Vector3.ZERO, false)
	_make_sign_label(root, "CashierSign", Vector3(3.15, 2.55, -4.74), "KASIR & KATALOG", Color(1.0, 0.88, 0.42), 28, 0.009, 0.0)

	add_roleplay_marker(
		root,
		"RP_" + s_name + "_Cashier",
		Vector3(3.15, 0.12, -1.65),
		"Buka Katalog & Belanja",
		"KASIR TOKO PAKAIAN",
		"Beli rambut (sesuai gender), baju, celana, sepatu, kacamata, topi, dan tas. Item langsung bisa dipakai!",
		Color(0.92, 0.34, 0.62),
		"OPEN_CLOTHING_SHOP"
	)

	# 13. Ruang Ganti / Fitting Room (Belakang Kiri -> OPEN_FITTING_ROOM)
	add_solid_box(root, "FittingSideWall", Vector3(-1.85, 1.45, -3.65), Vector3(0.24, 2.70, 2.65), wall_in, 160.0)
	add_mesh_only_box(root, "FittingRod", Vector3(-3.85, 2.52, -2.35), Vector3(3.8, 0.06, 0.06), gold, 130.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "FittingCurtainL", Vector3(-5.25, 1.32, -2.35), Vector3(1.1, 2.40, 0.08), curtain_mat, 130.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "FittingCurtainR", Vector3(-2.45, 1.32, -2.35), Vector3(1.0, 2.40, 0.08), curtain_mat, 130.0, Vector3.ZERO, false)
	# Cermin Ruang Ganti + bingkai emas
	add_mesh_only_box(root, "FittingMirrorFrame", Vector3(-3.85, 1.42, -4.86), Vector3(1.96, 2.26, 0.08), gold, 130.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "FittingMirrorGlass", Vector3(-3.85, 1.42, -4.81), Vector3(1.76, 2.06, 0.04), mirror_mat, 130.0, Vector3.ZERO, false)
	_make_sign_label(root, "FittingSign", Vector3(-3.85, 2.95, -4.74), "RUANG GANTI", Color(1.0, 0.88, 0.42), 28, 0.009, 0.0)

	add_roleplay_marker(
		root,
		"RP_" + s_name + "_FittingRoom",
		Vector3(-3.85, 0.12, -1.65),
		"Masuk Ruang Ganti",
		"RUANG GANTI PAKAIAN",
		"Ganti rambut, baju, celana, sepatu, dan aksesori yang sudah Anda miliki di sini.",
		Color(0.24, 0.78, 0.92),
		"OPEN_FITTING_ROOM"
	)

static func add_vehicle_dealer(
	parent: Node3D,
	s_name: String,
	base_pos: Vector3,
	rot_y_deg: float,
	mats: NusantaraPBRMaterials
) -> void:
	## Showroom & Kanopi Dealer Kendaraan Nusantara (terbuka di depan agar mobil display tidak terhalang dinding).
	var root := Node3D.new()
	root.name = s_name
	root.position = base_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var conc := mats.get_building_concrete(Color(0.24, 0.27, 0.32))
	var apron_mat := mats.get_sidewalk()
	var navy := mats.get_simple(Color(0.08, 0.18, 0.36), 0.36, 0.28)
	var gold := mats.get_simple(Color(0.96, 0.72, 0.14), 0.28, 0.74)
	var steel := mats.get_simple(Color(0.32, 0.36, 0.42), 0.35, 0.72)

	add_mesh_only_box(root, "ShowroomApron", Vector3(0.0, -0.07, 3.0), Vector3(24.0, 0.16, 17.0), apron_mat, 240.0, Vector3.ZERO, false)
	add_solid_box(root, "BackOffice", Vector3(0.0, 2.25, -4.6), Vector3(20.0, 4.70, 3.6), navy, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "CanopyRoof", Vector3(0.0, 4.65, 2.0), Vector3(22.0, 0.36, 11.2), conc, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GoldFascia", Vector3(0.0, 4.55, 7.62), Vector3(22.2, 0.56, 0.24), gold, 240.0, Vector3.ZERO, false)
	for px: float in [-10.0, 0.0, 10.0]:
		add_solid_box(root, "Pillar_%d" % int(px), Vector3(px, 2.25, 7.0), Vector3(0.45, 4.6, 0.45), steel, 220.0, Vector3.ZERO, false)

	_make_sign_label(root, "DealerTitle", Vector3(0.0, 5.20, 7.75), "DEALER KENDARAAN NUSANTARA", Color(1.0, 0.88, 0.36), 36, 0.011, 0.0)

	add_roleplay_marker(
		root,
		"RP_" + s_name,
		Vector3(0.0, 0.06, 8.6),
		"Buka Dealer Kendaraan",
		"DEALER KENDARAAN NUSANTARA",
		"Beli kendaraan pribadi Anda (wajib KTP). Kendaraan milik sendiri dapat dikunci & dibuka kapan saja.",
		Color(0.96, 0.68, 0.14),
		"OPEN_RP_PROPERTY"
	)

static func add_bus_terminal(parent: Node3D, mats: NusantaraPBRMaterials) -> void:
	## Terminal Bus Utama Nusantara (Utara, dekat Balaikota & Desa):
	## - 1 jalan keluar-masuk tunggal menyambung ke HighwayNS di (x=8, z=-296)
	## - 3 Halte Terminal berdampingan dengan plang besar "NUSANTARA LIFE RP"
	## - Masing-masing halte menampung 3 unit Bus (total 9 slot parkir bus)
	## - Area Parkiran Khusus Bus & Loket Dispatcher rute 6/8/10 halte
	var root := Node3D.new()
	root.name = "TerminalBusUtamaNusantara"
	parent.add_child(root)

	var asphalt_mat := mats.get_asphalt_road()
	var conc_mat := mats.get_building_concrete(Color(0.76, 0.76, 0.74))
	var fence_mat := mats.get_building_concrete(Color(0.24, 0.28, 0.34))
	var steel_mat := mats.get_simple(Color(0.18, 0.22, 0.28), 0.40, 0.74)
	var yellow_mat := mats.get_simple(Color(0.98, 0.78, 0.16), 0.42, 0.12)
	var white_mat := mats.get_simple(Color(0.94, 0.95, 0.96), 0.55)
	var navy_mat := mats.get_simple(Color(0.08, 0.16, 0.30), 0.36, 0.24)
	var glass_mat := mats.get_skyscraper_glass(Color(0.20, 0.36, 0.48))

	# 1. Pelataran aspal rata terminal (x: 18..118, z: -340..-252) & 1 Jalan Keluar-Masuk rapat ke tepi HighwayNS (x: 8..18.25)
	add_solid_box(root, "TerminalApron", Vector3(68.0, 0.025, -296.0), Vector3(100.0, 0.05, 88.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	add_solid_box(root, "SingleEntryExitRoad", Vector3(13.125, 0.028, -296.0), Vector3(10.25, 0.06, 18.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GateCenterDivider", Vector3(13.125, 0.068, -296.0), Vector3(9.0, 0.015, 0.24), yellow_mat, 220.0, Vector3.ZERO, false)

	# 2. Pagar keliling terminal — HANYA 1 bukaan di sisi Barat (x=18, z=-305..-287)
	add_solid_box(root, "WallNorth", Vector3(68.0, 1.15, -340.0), Vector3(100.8, 2.3, 0.5), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallSouth", Vector3(68.0, 1.15, -252.0), Vector3(100.8, 2.3, 0.5), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallEast", Vector3(118.0, 1.15, -296.0), Vector3(0.5, 2.3, 88.8), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallWestN", Vector3(18.0, 1.15, -322.5), Vector3(0.5, 2.3, 35.0), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallWestS", Vector3(18.0, 1.15, -269.5), Vector3(0.5, 2.3, 35.0), fence_mat, 280.0, Vector3.ZERO, false)

	# 3. Gerbang Utama Keluar-Masuk + Plang Besar "NUSANTARA LIFE RP"
	add_solid_box(root, "GatePillarN", Vector3(18.0, 3.6, -305.4), Vector3(0.95, 7.2, 0.95), navy_mat, 320.0, Vector3.ZERO, false)
	add_solid_box(root, "GatePillarS", Vector3(18.0, 3.6, -286.6), Vector3(0.95, 7.2, 0.95), navy_mat, 320.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GateBeam", Vector3(18.0, 6.95, -296.0), Vector3(1.1, 1.75, 20.4), navy_mat, 360.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GateTrimTop", Vector3(18.0, 7.88, -296.0), Vector3(1.22, 0.22, 20.6), yellow_mat, 320.0, Vector3.ZERO, false)
	_make_sign_label(root, "GateTitleOut", Vector3(17.38, 7.22, -296.0), "NUSANTARA LIFE RP", Color(1.0, 0.86, 0.26), 44, 0.012, -90.0)
	_make_sign_label(root, "GateSubOut", Vector3(17.38, 6.50, -296.0), "TERMINAL BUS UTAMA • MASUK / KELUAR", Color(0.96, 0.98, 1.0), 26, 0.0085, -90.0)
	_make_sign_label(root, "GateTitleIn", Vector3(18.62, 7.22, -296.0), "NUSANTARA LIFE RP", Color(1.0, 0.86, 0.26), 44, 0.012, 90.0)
	_make_sign_label(root, "GateSubIn", Vector3(18.62, 6.50, -296.0), "1 JALAN KELUAR MENUJU JALAN RAYA", Color(0.96, 0.98, 1.0), 24, 0.008, 90.0)

	# 4. Loket Dispatcher & Area Parkiran Khusus Bus
	add_solid_box(root, "DispatchPlinth", Vector3(40.0, 0.02, -328.0), Vector3(16.0, 0.22, 11.0), mats.get_sidewalk(), 240.0, Vector3.ZERO, false)
	add_solid_box(root, "DispatchOffice", Vector3(40.0, 2.15, -329.0), Vector3(13.6, 4.3, 8.2), conc_mat, 280.0, Vector3.ZERO, true)
	add_mesh_only_box(root, "DispatchRoof", Vector3(40.0, 4.52, -328.6), Vector3(15.2, 0.48, 10.0), navy_mat, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "DispatchGlass", Vector3(40.0, 1.65, -324.82), Vector3(9.8, 2.1, 0.10), glass_mat, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "DispatchBand", Vector3(40.0, 4.18, -324.72), Vector3(14.0, 0.26, 0.22), yellow_mat, 240.0, Vector3.ZERO, false)
	_make_sign_label(root, "DispatchTitle", Vector3(40.0, 4.56, -323.52), "PARKIRAN KHUSUS BUS • LOKET RUTE", Color(1.0, 0.88, 0.34), 30, 0.0095, 0.0)

	add_roleplay_marker(
		root,
		"RP_BusTerminalKiosk",
		NusantaraMapData.BUS_TERMINAL_KIOSK_POS,
		"Pilih Rute Side Job Bus",
		"TERMINAL BUS UTAMA NUSANTARA",
		"Ambil bus dari Parkiran Khusus (Halte Terminal 1, 2, atau 3) untuk menjalankan rute 6/8/10 halte! Berhenti 30 detik di tiap halte.",
		Color(0.98, 0.78, 0.16),
		"OPEN_BUS_TERMINAL"
	)

	# Marka bingkai kuning di sekeliling Parkiran Khusus Bus (x: 74..98, z: -334..-258)
	add_mesh_only_box(root, "ParkBorderW", Vector3(74.0, 0.068, -296.0), Vector3(0.28, 0.014, 76.0), yellow_mat, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "ParkBorderN", Vector3(86.0, 0.068, -334.0), Vector3(24.0, 0.014, 0.28), yellow_mat, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "ParkBorderS", Vector3(86.0, 0.068, -258.0), Vector3(24.0, 0.014, 0.28), yellow_mat, 220.0, Vector3.ZERO, false)

	# 5. Tiga Halte Terminal (Bay 1, Bay 2, Bay 3), masing-masing 3 slot parkir bus + Plang "NUSANTARA LIFE RP"
	for r_data: Dictionary in NusantaraMapData.BUS_ROUTES:
		var bay_num: int = int(r_data["bay"])
		var bay_center: Vector3 = r_data["bay_center"] as Vector3
		var bz: float = bay_center.z
		var acc_col: Color = r_data["color"] as Color
		var acc_mat := mats.get_simple(acc_col, 0.34, 0.22)
		var bay_lbl := "HALTE TERMINAL %d" % bay_num
		var route_lbl := "%s • %s" % [str(r_data["short_name"]).to_upper(), GameManager.format_rupiah(int(r_data["reward"]))]

		# Peron tunggu & kanopi halte di belakang 3 bus (x = 98.0)
		add_solid_box(root, "BayPlatform_%d" % bay_num, Vector3(99.0, 0.12, bz), Vector3(6.8, 0.28, 18.6), mats.get_sidewalk(), 260.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BayCanopy_%d" % bay_num, Vector3(98.5, 4.35, bz), Vector3(7.2, 0.28, 19.2), steel_mat, 280.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BayCanopyTrim_%d" % bay_num, Vector3(94.9, 4.42, bz), Vector3(0.28, 0.56, 19.4), acc_mat, 260.0, Vector3.ZERO, false)
		for pz_off: float in [-8.2, 0.0, 8.2]:
			add_solid_box(root, "BayPost_%d_%d" % [bay_num, int(pz_off)], Vector3(96.0, 2.2, bz + pz_off), Vector3(0.32, 4.3, 0.32), steel_mat, 220.0, Vector3.ZERO, false)
			add_solid_box(root, "BayBackPost_%d_%d" % [bay_num, int(pz_off)], Vector3(101.6, 2.2, bz + pz_off), Vector3(0.32, 4.3, 0.32), steel_mat, 220.0, Vector3.ZERO, false)

		# Plang Gantri di atas depan masing-masing Halte Terminal (menghadap Barat/gerbang masuk)
		add_solid_box(root, "BayArchN_%d" % bay_num, Vector3(77.5, 2.9, bz - 9.0), Vector3(0.42, 5.8, 0.42), steel_mat, 260.0, Vector3.ZERO, false)
		add_solid_box(root, "BayArchS_%d" % bay_num, Vector3(77.5, 2.9, bz + 9.0), Vector3(0.42, 5.8, 0.42), steel_mat, 260.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BaySignBoard_%d" % bay_num, Vector3(77.5, 5.75, bz), Vector3(0.55, 2.05, 18.8), navy_mat, 320.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "BaySignAccent_%d" % bay_num, Vector3(77.18, 4.80, bz), Vector3(0.18, 0.28, 18.9), acc_mat, 280.0, Vector3.ZERO, false)
		_make_sign_label(root, "BayGameTitleF_%d" % bay_num, Vector3(77.16, 6.26, bz), "NUSANTARA LIFE RP", Color(1.0, 0.88, 0.28), 38, 0.0115, -90.0)
		_make_sign_label(root, "BayNameF_%d" % bay_num, Vector3(77.16, 5.62, bz), bay_lbl, Color(1.0, 1.0, 1.0), 34, 0.010, -90.0)
		_make_sign_label(root, "BayRouteF_%d" % bay_num, Vector3(77.16, 5.08, bz), route_lbl, acc_col, 24, 0.0085, -90.0)

		# Marka 3 slot parkir bus sejajar (pitch 5.2m)
		for lane_off: float in [-7.8, -2.6, 2.6, 7.8]:
			add_mesh_only_box(root, "BayLaneLine_%d_%d" % [bay_num, int(lane_off * 10.0)], Vector3(86.0, 0.068, bz + lane_off), Vector3(11.4, 0.012, 0.16), white_mat, 200.0, Vector3.ZERO, false)

		# Titik berhenti kembali ke Halte Terminal (checkpoint akhir)
		var ret_pos: Vector3 = r_data["return_pos"] as Vector3
		add_mesh_only_box(root, "BayReturnBox_%d" % bay_num, Vector3(ret_pos.x, 0.064, ret_pos.z), Vector3(9.0, 0.012, 6.0), acc_mat, 210.0, Vector3.ZERO, false)

static func add_sweeper_depot(parent: Node3D, mats: NusantaraPBRMaterials) -> void:
	## Depo Sweeper Utama Nusantara (Barat HighwayNS, seberang Terminal Bus):
	## - 1 jalan keluar-masuk tunggal menyambung ke HighwayNS di (x=-8, z=-298)
	## - Parkiran Khusus Sweeper (3 jalur × 3 unit = 9 slot kendaraan)
	## - TANPA halte / kanopi tunggu (langsung lewat titik jalan tanpa hitung mundur)
	var root := Node3D.new()
	root.name = "DepoSweeperUtamaNusantara"
	parent.add_child(root)

	var asphalt_mat := mats.get_asphalt_road()
	var conc_mat := mats.get_building_concrete(Color(0.76, 0.78, 0.74))
	var fence_mat := mats.get_building_concrete(Color(0.20, 0.28, 0.26))
	var steel_mat := mats.get_simple(Color(0.16, 0.24, 0.22), 0.40, 0.74)
	var emerald_mat := mats.get_simple(Color(0.14, 0.88, 0.56), 0.42, 0.14)
	var white_mat := mats.get_simple(Color(0.94, 0.96, 0.94), 0.55)
	var dark_teal_mat := mats.get_simple(Color(0.06, 0.22, 0.18), 0.36, 0.24)
	var glass_mat := mats.get_skyscraper_glass(Color(0.18, 0.40, 0.38))

	# 1. Pelataran aspal rata depo (x: -98..-18, z: -336..-260) & 1 Jalan Keluar-Masuk rapat ke tepi HighwayNS (x: -18.25..-8)
	add_solid_box(root, "SweeperApron", Vector3(-58.0, 0.025, -298.0), Vector3(80.0, 0.05, 76.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	add_solid_box(root, "SingleEntryExitRoad", Vector3(-13.125, 0.028, -298.0), Vector3(10.25, 0.06, 16.0), asphalt_mat, 0.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GateCenterDivider", Vector3(-13.125, 0.068, -298.0), Vector3(9.0, 0.015, 0.24), emerald_mat, 220.0, Vector3.ZERO, false)

	# 2. Pagar keliling depo — HANYA 1 bukaan di sisi Timur (x=-18, z=-306..-290)
	add_solid_box(root, "WallNorth", Vector3(-58.0, 1.15, -336.0), Vector3(80.8, 2.3, 0.5), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallSouth", Vector3(-58.0, 1.15, -260.0), Vector3(80.8, 2.3, 0.5), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallWest", Vector3(-98.0, 1.15, -298.0), Vector3(0.5, 2.3, 76.8), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallEastN", Vector3(-18.0, 1.15, -321.0), Vector3(0.5, 2.3, 30.0), fence_mat, 280.0, Vector3.ZERO, false)
	add_solid_box(root, "WallEastS", Vector3(-18.0, 1.15, -275.0), Vector3(0.5, 2.3, 30.0), fence_mat, 280.0, Vector3.ZERO, false)

	# 3. Gerbang Utama Keluar-Masuk + Plang "NUSANTARA LIFE RP"
	add_solid_box(root, "GatePillarN", Vector3(-18.0, 3.6, -306.4), Vector3(0.95, 7.2, 0.95), dark_teal_mat, 320.0, Vector3.ZERO, false)
	add_solid_box(root, "GatePillarS", Vector3(-18.0, 3.6, -289.6), Vector3(0.95, 7.2, 0.95), dark_teal_mat, 320.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GateBeam", Vector3(-18.0, 6.95, -298.0), Vector3(1.1, 1.75, 18.4), dark_teal_mat, 360.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "GateTrimTop", Vector3(-18.0, 7.88, -298.0), Vector3(1.22, 0.22, 18.6), emerald_mat, 320.0, Vector3.ZERO, false)
	_make_sign_label(root, "GateTitleOut", Vector3(-17.38, 7.22, -298.0), "NUSANTARA LIFE RP", Color(0.28, 0.98, 0.68), 42, 0.0115, 90.0)
	_make_sign_label(root, "GateSubOut", Vector3(-17.38, 6.50, -298.0), "DEPO SWEEPER UTAMA • MASUK / KELUAR", Color(0.96, 0.99, 0.98), 24, 0.0085, 90.0)
	_make_sign_label(root, "GateTitleIn", Vector3(-18.62, 7.22, -298.0), "NUSANTARA LIFE RP", Color(0.28, 0.98, 0.68), 42, 0.0115, -90.0)
	_make_sign_label(root, "GateSubIn", Vector3(-18.62, 6.50, -298.0), "1 JALAN KELUAR MENUJU JALAN RAYA", Color(0.96, 0.99, 0.98), 22, 0.008, -90.0)

	# 4. Kantor Dispatcher & Loket Rute Sweeper
	add_solid_box(root, "DispatchPlinth", Vector3(-36.0, 0.02, -326.0), Vector3(15.0, 0.22, 10.0), mats.get_sidewalk(), 240.0, Vector3.ZERO, false)
	add_solid_box(root, "DispatchOffice", Vector3(-36.0, 2.05, -326.5), Vector3(13.0, 4.1, 7.6), conc_mat, 280.0, Vector3.ZERO, true)
	add_mesh_only_box(root, "DispatchRoof", Vector3(-36.0, 4.32, -326.2), Vector3(14.6, 0.44, 9.4), dark_teal_mat, 260.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "DispatchGlass", Vector3(-36.0, 1.55, -322.62), Vector3(9.2, 2.0, 0.10), glass_mat, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "DispatchBand", Vector3(-36.0, 4.02, -322.52), Vector3(13.4, 0.26, 0.22), emerald_mat, 240.0, Vector3.ZERO, false)
	_make_sign_label(root, "DispatchTitle", Vector3(-36.0, 4.44, -321.4), "PARKIRAN KHUSUS SWEEPER • LOKET RUTE", Color(0.32, 0.98, 0.70), 28, 0.009, 0.0)

	add_roleplay_marker(
		root,
		"RP_SweeperDepotKiosk",
		NusantaraMapData.SWEEPER_DEPOT_KIOSK_POS,
		"Pilih Rute Side Job Sweeper",
		"DEPO SWEEPER UTAMA NUSANTARA",
		"Ambil kendaraan Sweeper di Parkiran Khusus (Jalur 1, 2, atau 3) untuk menyapu 6/8/10 titik jalan! Tanpa halte & tanpa hitung mundur.",
		Color(0.14, 0.88, 0.56),
		"OPEN_SWEEPER_DEPOT"
	)

	# Marka bingkai hijau di sekeliling Parkiran Khusus Sweeper (x: -84..-62, z: -332..-264)
	add_mesh_only_box(root, "ParkBorderE", Vector3(-62.0, 0.068, -298.0), Vector3(0.28, 0.014, 68.0), emerald_mat, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "ParkBorderN", Vector3(-73.0, 0.068, -332.0), Vector3(22.0, 0.014, 0.28), emerald_mat, 220.0, Vector3.ZERO, false)
	add_mesh_only_box(root, "ParkBorderS", Vector3(-73.0, 0.068, -264.0), Vector3(22.0, 0.014, 0.28), emerald_mat, 220.0, Vector3.ZERO, false)

	# 5. Tiga Jalur Parkir Sweeper (tanpa halte/kanopi tunggu), masing-masing 3 slot kendaraan + marka kembali
	for r_data: Dictionary in NusantaraMapData.SWEEPER_ROUTES:
		var bay_num: int = int(r_data["bay"])
		var bay_center: Vector3 = r_data["bay_center"] as Vector3
		var bz: float = bay_center.z
		var acc_col: Color = r_data["color"] as Color
		var acc_mat := mats.get_simple(acc_col, 0.34, 0.22)
		var bay_lbl := "JALUR SWEEPER %d" % bay_num
		var route_lbl := "%s • %s" % [str(r_data["short_name"]).to_upper(), GameManager.format_rupiah(int(r_data["reward"]))]

		# Papan gantri penanda jalur (menghadap Timur / gerbang masuk) — tanpa peron halte
		add_solid_box(root, "SwArchN_%d" % bay_num, Vector3(-64.5, 2.7, bz - 7.4), Vector3(0.36, 5.4, 0.36), steel_mat, 240.0, Vector3.ZERO, false)
		add_solid_box(root, "SwArchS_%d" % bay_num, Vector3(-64.5, 2.7, bz + 7.4), Vector3(0.36, 5.4, 0.36), steel_mat, 240.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "SwSignBoard_%d" % bay_num, Vector3(-64.5, 5.15, bz), Vector3(0.45, 1.85, 15.2), dark_teal_mat, 300.0, Vector3.ZERO, false)
		add_mesh_only_box(root, "SwSignAccent_%d" % bay_num, Vector3(-64.22, 4.30, bz), Vector3(0.16, 0.24, 15.3), acc_mat, 260.0, Vector3.ZERO, false)
		_make_sign_label(root, "SwGameTitleF_%d" % bay_num, Vector3(-64.20, 5.62, bz), "NUSANTARA LIFE RP", Color(0.92, 0.99, 0.88), 32, 0.0105, 90.0)
		_make_sign_label(root, "SwNameF_%d" % bay_num, Vector3(-64.20, 5.04, bz), bay_lbl, Color(1.0, 1.0, 1.0), 30, 0.0095, 90.0)
		_make_sign_label(root, "SwRouteF_%d" % bay_num, Vector3(-64.20, 4.54, bz), route_lbl, acc_col, 22, 0.008, 90.0)

		# Marka 3 slot parkir sejajar (pitch 4.6m)
		for lane_off: float in [-6.9, -2.3, 2.3, 6.9]:
			add_mesh_only_box(root, "SwLaneLine_%d_%d" % [bay_num, int(lane_off * 10.0)], Vector3(-74.0, 0.068, bz + lane_off), Vector3(8.8, 0.012, 0.16), white_mat, 200.0, Vector3.ZERO, false)

		# Kotak kembali ke Depo Sweeper (titik akhir rute)
		var ret_pos: Vector3 = r_data["return_pos"] as Vector3
		add_mesh_only_box(root, "SwReturnBox_%d" % bay_num, Vector3(ret_pos.x, 0.064, ret_pos.z), Vector3(7.6, 0.012, 5.2), acc_mat, 210.0, Vector3.ZERO, false)


