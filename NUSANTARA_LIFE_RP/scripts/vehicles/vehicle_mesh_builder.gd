class_name NusantaraVehicleBuilder
extends RefCounted

## Pembangun Kendaraan 3D Realistis HD (Otomotif Eksterior Terpahat + Material PBR 1K/2K + Velg Split-Spoke + Hook .GLB):
## - Mendukung model .glb eksternal otomatis di res://assets/models/vehicles/<id>.glb
## - Bodi terpahat 8-irisan SurfaceTool dengan lekukan fender arch, garis bahu, kap berkontur,
##   celah panel pintu, bumper melengkung, grille bertekstur, emblem Nusantara, & reflektor lampu LED.
## - Material PBR berbagi-pakai dengan peta tekstur adaptif (512 / 1K / 2K) & mipmap anisotropik.
## - Roda HD dengan alur tapak ban nyata, velg 5-Y split-spoke + 5 baut roda dalam 1 ArrayMesh tergabung.

static var _shared_mat_tier: int = -1
static var _shared_trim_mat: StandardMaterial3D = null
static var _shared_wheelwell_mat: StandardMaterial3D = null
static var _shared_chrome_mat: StandardMaterial3D = null
static var _shared_caliper_mat: StandardMaterial3D = null
static var _shared_glass_mat: StandardMaterial3D = null
static var _shared_interior_mat: StandardMaterial3D = null
static var _shared_seat_mat: StandardMaterial3D = null
static var _shared_seat_fabric_mat: StandardMaterial3D = null
static var _shared_tan_leather_mat: StandardMaterial3D = null
static var _shared_cream_leather_mat: StandardMaterial3D = null
static var _shared_carbon_mat: StandardMaterial3D = null
static var _shared_wood_mat: StandardMaterial3D = null
static var _shared_carpet_mat: StandardMaterial3D = null
static var _shared_headliner_mat: StandardMaterial3D = null
static var _shared_red_stitch_mat: StandardMaterial3D = null
static var _shared_needle_mat: StandardMaterial3D = null
static var _shared_bus_blue_mat: StandardMaterial3D = null
static var _shared_brushed_metal_mat: StandardMaterial3D = null
static var _shared_classic_leather_mat: StandardMaterial3D = null
static var _shared_classic_trim_mat: StandardMaterial3D = null
static var _shared_dash_mat: StandardMaterial3D = null
static var _shared_mirror_mat: StandardMaterial3D = null
static var _shared_plate_mat: StandardMaterial3D = null
static var _shared_grille_mat: StandardMaterial3D = null
static var _shared_emblem_mat: StandardMaterial3D = null
static var _shared_tire_mat: StandardMaterial3D = null
static var _shared_rim_mat: StandardMaterial3D = null
static var _shared_brake_disc_mat: StandardMaterial3D = null
static var _shared_tr_dash_glow_mat: StandardMaterial3D = null
static var _shared_tr_ac_mat: StandardMaterial3D = null
static var _shared_tr_classic_dash_glow_mat: StandardMaterial3D = null
static var _shared_tr_classic_ac_mat: StandardMaterial3D = null
static var _shared_tr_dummy_mat: StandardMaterial3D = null
static var _traffic_paint_cache: Dictionary = {}
static var _hero_paint_mats: Array[StandardMaterial3D] = []

# Cache mesh roda & komponen berulang agar draw-call & VRAM hemat pada Android
static var _wheel_mesh_cache: Dictionary = {}

static func _tex_filter() -> BaseMaterial3D.TextureFilter:
	return BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if SettingsManager.quality_preset >= GraphicsPresets.Quality.HIGH else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func _ensure_shared_materials() -> Dictionary:
	var tex: Dictionary = NusantaraVehicleTextures.get_textures()
	var tier := SettingsManager.quality_preset
	if _shared_trim_mat != null and _shared_mat_tier == tier:
		return tex
	_shared_mat_tier = tier
	_traffic_paint_cache.clear()
	var flt := _tex_filter()

	_shared_trim_mat = StandardMaterial3D.new()
	_shared_trim_mat.albedo_color = Color(0.075, 0.082, 0.098)
	_shared_trim_mat.metallic = 0.20
	_shared_trim_mat.roughness = 0.56
	_shared_trim_mat.texture_filter = flt

	_shared_wheelwell_mat = StandardMaterial3D.new()
	_shared_wheelwell_mat.albedo_color = Color(0.025, 0.028, 0.032)
	_shared_wheelwell_mat.roughness = 0.96

	_shared_chrome_mat = StandardMaterial3D.new()
	_shared_chrome_mat.albedo_color = Color(0.92, 0.94, 0.97)
	_shared_chrome_mat.metallic = 1.0
	_shared_chrome_mat.roughness = 0.05
	_shared_chrome_mat.clearcoat_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_chrome_mat.clearcoat = 0.85
	_shared_chrome_mat.clearcoat_roughness = 0.03

	_shared_caliper_mat = StandardMaterial3D.new()
	_shared_caliper_mat.albedo_color = Color(0.90, 0.12, 0.10)
	_shared_caliper_mat.metallic = 0.72
	_shared_caliper_mat.roughness = 0.18
	_shared_caliper_mat.clearcoat_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_caliper_mat.clearcoat = 0.85
	_shared_caliper_mat.clearcoat_roughness = 0.04

	_shared_glass_mat = StandardMaterial3D.new()
	_shared_glass_mat.albedo_color = Color(0.94, 0.97, 1.0, 1.0)
	_shared_glass_mat.albedo_texture = tex["glass_albedo"] as Texture2D
	_shared_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shared_glass_mat.metallic = 0.56
	_shared_glass_mat.roughness = 0.025
	_shared_glass_mat.clearcoat_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_glass_mat.clearcoat = 1.0
	_shared_glass_mat.clearcoat_roughness = 0.02
	_shared_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shared_glass_mat.texture_filter = flt

	_shared_interior_mat = StandardMaterial3D.new()
	_shared_interior_mat.albedo_color = Color(0.095, 0.100, 0.110)
	_shared_interior_mat.metallic = 0.0
	_shared_interior_mat.roughness = 0.82
	_shared_interior_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_interior_mat.normal_texture = tex["leather_normal"] as Texture2D
	_shared_interior_mat.normal_scale = 0.50

	_shared_dash_mat = StandardMaterial3D.new()
	_shared_dash_mat.albedo_color = Color(0.078, 0.082, 0.094)
	_shared_dash_mat.metallic = 0.0
	_shared_dash_mat.roughness = 0.86
	_shared_dash_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_dash_mat.normal_texture = tex["dash_normal"] as Texture2D
	_shared_dash_mat.normal_scale = 0.45
	_shared_dash_mat.uv1_scale = Vector3(4.5, 4.5, 4.5)
	_shared_dash_mat.texture_filter = flt

	_shared_seat_mat = StandardMaterial3D.new()
	var perf_leather_path := "res://assets/textures/tex_perforated_leather.jpg"
	if ResourceLoader.exists(perf_leather_path):
		_shared_seat_mat.albedo_color = Color(0.28, 0.26, 0.27)
		_shared_seat_mat.albedo_texture = load(perf_leather_path) as Texture2D
	else:
		_shared_seat_mat.albedo_color = Color(0.22, 0.20, 0.21)
		_shared_seat_mat.albedo_texture = tex["seat_stitch_albedo"] as Texture2D
	_shared_seat_mat.metallic = 0.0
	_shared_seat_mat.roughness = 0.58
	_shared_seat_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_seat_mat.normal_texture = tex["leather_normal"] as Texture2D
	_shared_seat_mat.normal_scale = 0.65
	_shared_seat_mat.uv1_scale = Vector3(2.2, 2.2, 2.2)
	_shared_seat_mat.texture_filter = flt

	_shared_seat_fabric_mat = StandardMaterial3D.new()
	_shared_seat_fabric_mat.albedo_color = Color(0.105, 0.112, 0.130)
	_shared_seat_fabric_mat.metallic = 0.0
	_shared_seat_fabric_mat.roughness = 0.90
	_shared_seat_fabric_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_seat_fabric_mat.normal_texture = tex["seat_fabric_normal"] as Texture2D
	_shared_seat_fabric_mat.normal_scale = 0.85
	_shared_seat_fabric_mat.uv1_scale = Vector3(4.0, 4.0, 4.0)

	_shared_tan_leather_mat = StandardMaterial3D.new()
	_shared_tan_leather_mat.albedo_color = Color(0.46, 0.26, 0.15)
	_shared_tan_leather_mat.albedo_texture = tex["seat_stitch_albedo"] as Texture2D
	_shared_tan_leather_mat.metallic = 0.0
	_shared_tan_leather_mat.roughness = 0.54
	_shared_tan_leather_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_tan_leather_mat.normal_texture = tex["leather_normal"] as Texture2D
	_shared_tan_leather_mat.normal_scale = 0.60
	_shared_tan_leather_mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	_shared_tan_leather_mat.texture_filter = flt

	_shared_cream_leather_mat = StandardMaterial3D.new()
	_shared_cream_leather_mat.albedo_color = Color(0.76, 0.70, 0.60)
	_shared_cream_leather_mat.albedo_texture = tex["seat_stitch_albedo"] as Texture2D
	_shared_cream_leather_mat.metallic = 0.0
	_shared_cream_leather_mat.roughness = 0.56
	_shared_cream_leather_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_cream_leather_mat.normal_texture = tex["leather_normal"] as Texture2D
	_shared_cream_leather_mat.normal_scale = 0.52
	_shared_cream_leather_mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	_shared_cream_leather_mat.texture_filter = flt

	_shared_carbon_mat = StandardMaterial3D.new()
	_shared_carbon_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_carbon_mat.albedo_texture = tex["carbon_albedo"] as Texture2D
	_shared_carbon_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_carbon_mat.normal_texture = tex["carbon_normal"] as Texture2D
	_shared_carbon_mat.normal_scale = 0.75
	_shared_carbon_mat.metallic = 0.16
	_shared_carbon_mat.roughness = 0.28
	_shared_carbon_mat.clearcoat_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_carbon_mat.clearcoat = 0.80
	_shared_carbon_mat.uv1_scale = Vector3(4.5, 4.5, 4.5)
	_shared_carbon_mat.texture_filter = flt

	_shared_wood_mat = StandardMaterial3D.new()
	_shared_wood_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_wood_mat.albedo_texture = tex["wood_albedo"] as Texture2D
	_shared_wood_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_wood_mat.normal_texture = tex["wood_normal"] as Texture2D
	_shared_wood_mat.normal_scale = 0.45
	_shared_wood_mat.metallic = 0.04
	_shared_wood_mat.roughness = 0.24
	_shared_wood_mat.clearcoat_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_wood_mat.clearcoat = 0.85
	_shared_wood_mat.uv1_scale = Vector3(2.5, 2.5, 2.5)
	_shared_wood_mat.texture_filter = flt

	_shared_carpet_mat = StandardMaterial3D.new()
	_shared_carpet_mat.albedo_color = Color(0.065, 0.070, 0.082)
	_shared_carpet_mat.metallic = 0.0
	_shared_carpet_mat.roughness = 0.96
	_shared_carpet_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_carpet_mat.normal_texture = tex["carpet_normal"] as Texture2D
	_shared_carpet_mat.normal_scale = 0.90
	_shared_carpet_mat.uv1_scale = Vector3(6.0, 6.0, 6.0)

	_shared_headliner_mat = StandardMaterial3D.new()
	_shared_headliner_mat.albedo_color = Color(0.58, 0.56, 0.52)
	_shared_headliner_mat.metallic = 0.0
	_shared_headliner_mat.roughness = 0.94
	_shared_headliner_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_headliner_mat.normal_texture = tex["seat_fabric_normal"] as Texture2D
	_shared_headliner_mat.normal_scale = 0.42
	_shared_headliner_mat.uv1_scale = Vector3(6.0, 6.0, 6.0)

	_shared_red_stitch_mat = StandardMaterial3D.new()
	_shared_red_stitch_mat.albedo_color = Color(0.88, 0.16, 0.14)
	_shared_red_stitch_mat.roughness = 0.42
	_shared_red_stitch_mat.metallic = 0.08

	_shared_needle_mat = StandardMaterial3D.new()
	_shared_needle_mat.albedo_color = Color(1.0, 0.28, 0.10)
	_shared_needle_mat.roughness = 0.22
	_shared_needle_mat.emission_enabled = true
	_shared_needle_mat.emission = Color(1.0, 0.30, 0.10)
	_shared_needle_mat.emission_energy_multiplier = 2.1

	_shared_bus_blue_mat = StandardMaterial3D.new()
	_shared_bus_blue_mat.albedo_color = Color(0.14, 0.34, 0.62)
	_shared_bus_blue_mat.roughness = 0.86
	_shared_bus_blue_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_bus_blue_mat.normal_texture = tex["seat_fabric_normal"] as Texture2D
	_shared_bus_blue_mat.normal_scale = 0.75
	_shared_bus_blue_mat.uv1_scale = Vector3(4.0, 4.0, 4.0)

	_shared_brushed_metal_mat = StandardMaterial3D.new()
	_shared_brushed_metal_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_brushed_metal_mat.albedo_texture = tex["brushed_albedo"] as Texture2D
	_shared_brushed_metal_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_brushed_metal_mat.normal_texture = tex["brushed_normal"] as Texture2D
	_shared_brushed_metal_mat.normal_scale = 0.65
	_shared_brushed_metal_mat.roughness_texture = tex["brushed_roughness"] as Texture2D
	_shared_brushed_metal_mat.metallic = 0.82
	_shared_brushed_metal_mat.uv1_scale = Vector3(2.2, 2.2, 2.2)
	_shared_brushed_metal_mat.texture_filter = flt

	_shared_classic_leather_mat = StandardMaterial3D.new()
	_shared_classic_leather_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_classic_leather_mat.albedo_texture = tex["classic_leather_albedo"] as Texture2D
	_shared_classic_leather_mat.metallic = 0.0
	_shared_classic_leather_mat.roughness = 0.56
	_shared_classic_leather_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_classic_leather_mat.normal_texture = tex["leather_normal"] as Texture2D
	_shared_classic_leather_mat.normal_scale = 0.68
	_shared_classic_leather_mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	_shared_classic_leather_mat.texture_filter = flt

	_shared_classic_trim_mat = StandardMaterial3D.new()
	_shared_classic_trim_mat.albedo_color = Color(0.17, 0.18, 0.21)
	_shared_classic_trim_mat.metallic = 0.22
	_shared_classic_trim_mat.roughness = 0.48
	_shared_classic_trim_mat.texture_filter = flt

	_shared_mirror_mat = StandardMaterial3D.new()
	_shared_mirror_mat.albedo_color = Color(0.90, 0.93, 0.97)
	_shared_mirror_mat.metallic = 0.98
	_shared_mirror_mat.roughness = 0.03

	_shared_plate_mat = StandardMaterial3D.new()
	_shared_plate_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_plate_mat.albedo_texture = tex["plate_albedo"] as Texture2D
	_shared_plate_mat.roughness = 0.34
	_shared_plate_mat.metallic = 0.18
	_shared_plate_mat.texture_filter = flt

	_shared_grille_mat = StandardMaterial3D.new()
	_shared_grille_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_grille_mat.albedo_texture = tex["grille_albedo"] as Texture2D
	_shared_grille_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_grille_mat.normal_texture = tex["grille_normal"] as Texture2D
	_shared_grille_mat.normal_scale = 1.25
	_shared_grille_mat.roughness_texture = tex["grille_roughness"] as Texture2D
	_shared_grille_mat.metallic = 0.45
	_shared_grille_mat.texture_filter = flt

	_shared_emblem_mat = StandardMaterial3D.new()
	_shared_emblem_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_emblem_mat.albedo_texture = tex["emblem_albedo"] as Texture2D
	_shared_emblem_mat.metallic = 0.88
	_shared_emblem_mat.roughness = 0.16
	_shared_emblem_mat.texture_filter = flt

	_shared_tire_mat = StandardMaterial3D.new()
	_shared_tire_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_tire_mat.albedo_texture = tex["tire_albedo"] as Texture2D
	_shared_tire_mat.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
	_shared_tire_mat.normal_texture = tex["tire_normal"] as Texture2D
	_shared_tire_mat.normal_scale = 1.35
	_shared_tire_mat.roughness_texture = tex["tire_roughness"] as Texture2D
	_shared_tire_mat.metallic = 0.02
	_shared_tire_mat.texture_filter = flt

	_shared_rim_mat = StandardMaterial3D.new()
	_shared_rim_mat.albedo_color = Color(1.0, 1.0, 1.0)
	_shared_rim_mat.albedo_texture = tex["rim_albedo"] as Texture2D
	_shared_rim_mat.roughness_texture = tex["rim_roughness"] as Texture2D
	_shared_rim_mat.metallic = 0.92
	_shared_rim_mat.texture_filter = flt

	_shared_brake_disc_mat = StandardMaterial3D.new()
	_shared_brake_disc_mat.albedo_color = Color(0.60, 0.62, 0.66)
	_shared_brake_disc_mat.metallic = 0.88
	_shared_brake_disc_mat.roughness = 0.26

	_shared_tr_dash_glow_mat = _make_cluster_material(tex, 0.65)
	_shared_tr_ac_mat = _make_ac_material(tex, 0.45)
	_shared_tr_classic_dash_glow_mat = _make_cluster_material(tex, 0.65, true)
	_shared_tr_classic_ac_mat = _make_ac_material(tex, 0.45, true)

	_shared_tr_dummy_mat = StandardMaterial3D.new()
	_shared_tr_dummy_mat.albedo_color = Color(0.55, 0.34, 0.06)

	for pm: StandardMaterial3D in _hero_paint_mats:
		if is_instance_valid(pm):
			pm.clearcoat_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
			pm.normal_enabled = (tier >= GraphicsPresets.Quality.MEDIUM)
			pm.texture_filter = flt

	return tex

static func _make_cluster_material(tex: Dictionary, initial_energy: float, is_classic_gt: bool = false) -> StandardMaterial3D:
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(1.0, 1.0, 1.0)
	cm.albedo_texture = tex["classic_cluster_albedo" if is_classic_gt else "cluster_albedo"] as Texture2D
	cm.roughness = 0.18
	cm.metallic = 0.05
	cm.emission_enabled = true
	cm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	cm.emission_texture = tex["classic_cluster_emission" if is_classic_gt else "cluster_emission"] as Texture2D
	cm.emission = Color(1.0, 1.0, 1.0)
	cm.emission_energy_multiplier = initial_energy
	cm.texture_filter = _tex_filter()
	return cm

static func _make_ac_material(tex: Dictionary, initial_energy: float, is_classic_gt: bool = false) -> StandardMaterial3D:
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(1.0, 1.0, 1.0)
	am.albedo_texture = tex["classic_console_albedo" if is_classic_gt else "ac_albedo"] as Texture2D
	am.roughness = 0.24
	am.metallic = 0.12 if is_classic_gt else 0.04
	am.emission_enabled = true
	am.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	am.emission_texture = tex["classic_console_emission" if is_classic_gt else "ac_emission"] as Texture2D
	am.emission = Color(1.0, 1.0, 1.0)
	am.emission_energy_multiplier = initial_energy
	am.texture_filter = _tex_filter()
	return am

static func _make_paint_material(paint_color: Color, tex: Dictionary, clearcoat_val: float, is_traffic: bool = false) -> StandardMaterial3D:
	if is_traffic:
		var ck := paint_color.to_html(false)
		if _traffic_paint_cache.has(ck):
			return _traffic_paint_cache[ck] as StandardMaterial3D
	var q := SettingsManager.quality_preset
	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = paint_color
	paint_mat.metallic = 0.78 if is_traffic else 0.84
	paint_mat.metallic_specular = 0.75
	paint_mat.roughness = 0.11 if (is_traffic or q <= GraphicsPresets.Quality.LOW) else 0.72
	if not is_traffic and q >= GraphicsPresets.Quality.MEDIUM:
		paint_mat.roughness_texture = tex["paint_roughness"] as Texture2D
		paint_mat.normal_enabled = true
		paint_mat.normal_texture = tex["paint_normal"] as Texture2D
		paint_mat.normal_scale = 0.06
		paint_mat.clearcoat_enabled = true
		paint_mat.clearcoat = maxf(clearcoat_val, 0.96)
		paint_mat.clearcoat_roughness = 0.025
		paint_mat.rim_enabled = true
		paint_mat.rim = 0.22
		paint_mat.rim_tint = 0.45
		paint_mat.uv1_scale = Vector3(3.2, 3.2, 3.2)
	else:
		paint_mat.normal_enabled = false
		paint_mat.clearcoat_enabled = (q >= GraphicsPresets.Quality.MEDIUM)
		paint_mat.clearcoat = 0.88 if is_traffic else maxf(clearcoat_val, 0.92)
		paint_mat.clearcoat_roughness = 0.04
	paint_mat.texture_filter = _tex_filter()
	if is_traffic:
		_traffic_paint_cache[paint_color.to_html(false)] = paint_mat
	else:
		_hero_paint_mats.append(paint_mat)
	return paint_mat

static func _make_headlight_material(tex: Dictionary, initial_energy: float) -> StandardMaterial3D:
	var hl := StandardMaterial3D.new()
	hl.albedo_color = Color(1.0, 1.0, 1.0)
	hl.albedo_texture = tex["headlight_albedo"] as Texture2D
	hl.metallic = 0.45
	hl.roughness = 0.12
	hl.clearcoat_enabled = (SettingsManager.quality_preset >= GraphicsPresets.Quality.HIGH)
	hl.clearcoat = 0.95
	hl.emission_enabled = true
	hl.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	hl.emission_texture = tex["headlight_emission"] as Texture2D
	hl.emission = Color(1.0, 0.96, 0.88)
	hl.emission_energy_multiplier = initial_energy
	hl.texture_filter = _tex_filter()
	return hl

static func _make_taillight_material(tex: Dictionary, initial_energy: float) -> StandardMaterial3D:
	var tl := StandardMaterial3D.new()
	tl.albedo_color = Color(1.0, 1.0, 1.0)
	tl.albedo_texture = tex["taillight_albedo"] as Texture2D
	tl.metallic = 0.20
	tl.roughness = 0.14
	tl.clearcoat_enabled = (SettingsManager.quality_preset >= GraphicsPresets.Quality.HIGH)
	tl.clearcoat = 0.90
	tl.emission_enabled = true
	tl.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	tl.emission_texture = tex["taillight_emission"] as Texture2D
	tl.emission = Color(1.0, 0.14, 0.10)
	tl.emission_energy_multiplier = initial_energy
	tl.texture_filter = _tex_filter()
	return tl

static func _make_turn_material(tex: Dictionary) -> StandardMaterial3D:
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(1.0, 1.0, 1.0)
	tm.albedo_texture = tex["turn_albedo"] as Texture2D
	tm.roughness = 0.18
	tm.emission_enabled = true
	tm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	tm.emission_texture = tex["turn_emission"] as Texture2D
	tm.emission = Color(1.0, 0.58, 0.04)
	tm.emission_energy_multiplier = 0.0
	return tm

static func _optimize_submeshes(node: Node, is_traffic: bool, inside_cabin: bool = false) -> void:
	for child in node.get_children():
		var cname: String = String(child.name)
		var is_cabin := inside_cabin or cname.begins_with("Seat") or cname.begins_with("Dashboard") or cname.begins_with("Dash") or cname.begins_with("Speedo") or cname.begins_with("SpeedNeedle") or cname.begins_with("RpmNeedle") or cname.begins_with("Center") or cname.begins_with("Steering") or cname.begins_with("Steer") or cname.begins_with("Paddle") or cname.begins_with("Pedal") or cname.begins_with("AC") or cname.begins_with("SideVent") or cname.begins_with("Cup") or cname.begins_with("GearShifter") or cname.begins_with("Cabin") or cname.begins_with("Inner") or cname.begins_with("BusAisle") or cname.begins_with("BusFarebox") or cname.begins_with("AuxGauge") or cname.begins_with("Glovebox") or cname.begins_with("RearFirewall") or cname.begins_with("ConsoleToggle") or cname == "Armrest" or cname == "DoorPocket" or cname == "Footrest" or cname == "ShifterBoot"
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if is_cabin:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 28.0 if is_traffic else 46.0
			elif cname in ["WheelWell", "PlateFront", "PlateRear", "SharkFinAntenna", "DoorHandle", "MirrorArm", "MirrorShell", "MirrorGlass", "MirrorTurn", "WiperBlade", "Windshield", "RearWindow", "WindowGlass", "HatchUpperGlass", "BusFrontGlass", "BusSideGlassL", "BusSideGlassR", "TailgateHandle", "HatchHandle", "EmblemFront", "EmblemRear", "FrontSplitter", "RearDiffuser", "RoofRail", "ClassicHubCap", "HoodScoopLouver"] or cname.begins_with("Exhaust") or cname.begins_with("Headlight") or cname.begins_with("Taillight") or cname.begins_with("Turn") or cname.begins_with("RevLight") or cname.begins_with("PanelSeam") or cname.begins_with("Fog") or cname.begins_with("SideLouverFin") or cname.begins_with("EngineBayLouver") or cname.begins_with("WindowChrome") or cname.begins_with("WindshieldChrome"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 68.0 if is_traffic else 135.0
		_optimize_submeshes(child, is_traffic, is_cabin)

static func build_vehicle(body: VehicleBody3D, v_type: int, paint_color: Color) -> Dictionary:
	var tex := _ensure_shared_materials()
	var spec := NusantaraVehicleSpecs.get_spec(v_type)
	var is_moto := bool(spec["is_motorcycle"])

	var visual_root := Node3D.new()
	visual_root.name = "VisualBody"
	body.add_child(visual_root)

	var paint_mat := _make_paint_material(paint_color, tex, 0.96)
	var headlight_mat := _make_headlight_material(tex, 2.2)
	var taillight_mat := _make_taillight_material(tex, 0.9)
	var turn_left_mat := _make_turn_material(tex)
	var turn_right_mat := _make_turn_material(tex)

	var reverse_light_mat := StandardMaterial3D.new()
	reverse_light_mat.albedo_color = Color(0.88, 0.90, 0.94)
	reverse_light_mat.roughness = 0.16
	reverse_light_mat.emission_enabled = true
	reverse_light_mat.emission = Color(0.98, 0.99, 1.0)
	reverse_light_mat.emission_energy_multiplier = 0.0

	var is_classic_gt := (v_type == NusantaraVehicleSpecs.VehicleType.SPORTS)
	var dash_glow_mat := _make_cluster_material(tex, 1.15, is_classic_gt)
	var ac_panel_mat := _make_ac_material(tex, 0.85, is_classic_gt)

	# Hook otomatis untuk model .glb otomotif realistis eksternal (termasuk Nissan GT-R R35 DEF-Wheel*)
	var ext_path := "res://assets/models/vehicles/%s.glb" % str(spec["id"])
	var headlights_spot: Array[SpotLight3D] = []
	if ResourceLoader.exists(ext_path):
		var ext_packed := load(ext_path) as PackedScene
		if ext_packed != null:
			var ext_inst := ext_packed.instantiate() as Node3D
			if ext_inst != null:
				visual_root.add_child(ext_inst)
				var glb_res := _setup_custom_glb_vehicle(body, visual_root, ext_inst, spec, paint_mat, headlight_mat, taillight_mat, is_moto)
				var w_ext := float(spec["body_width"])
				var l_ext := float(spec["body_length"])
				var c_ext := float(spec["ground_clearance"])
				var h_ext := float(spec["hood_height"])
				var cab_h_ext := float(spec["cabin_height"])
				var cab_l_ext := float(spec["cabin_length"])
				var cab_z_ext := float(spec["cabin_z_offset"])
				_add_collider_box(body, "LowerBodyCol", Vector3(0, c_ext + 0.02 + h_ext * 0.56, 0), Vector3(w_ext * 0.94, h_ext * 1.12, l_ext * 0.94))
				if not is_moto:
					_add_collider_box(body, "CabinCol", Vector3(0, c_ext + h_ext + cab_h_ext * 0.5, cab_z_ext), Vector3(w_ext * 0.80, cab_h_ext * 0.95, cab_l_ext))
				var hl_ext := _add_headlight_spots(visual_root, w_ext, c_ext + h_ext * 0.55, l_ext * 0.5, is_moto)
				for s in hl_ext:
					headlights_spot.append(s)
				return {
					"spec": spec,
					"visual_root": visual_root,
					"steering_wheel": ext_inst.find_child("SteeringWheelPivot", true, false),
					"driver_seat_pos": Vector3(0 if is_moto else -w_ext * 0.22, c_ext + 0.16, float(spec["cabin_z_offset"]) - 0.04),
					"headlight_mat": headlight_mat,
					"taillight_mat": taillight_mat,
					"reverse_light_mat": reverse_light_mat,
					"turn_left_mat": turn_left_mat,
					"turn_right_mat": turn_right_mat,
					"dash_glow_mat": dash_glow_mat,
					"headlights_spot": headlights_spot,
					"wheels": glb_res["wheels"],
					"custom_wheel_brakes": glb_res["wheel_brakes"],
					"door_driver_pivot": ext_inst.find_child("DoorDriverPivot", true, false),
					"door_pass_pivot": ext_inst.find_child("DoorPassPivot", true, false),
					"trunk_pivot": ext_inst.find_child("TrunkPivot", true, false),
					"front_bumper": ext_inst.find_child("FrontBumper", true, false),
				}

	var steering_wheel: Node3D = null
	var driver_seat_pos := Vector3.ZERO
	var door_driver_pivot: Node3D = null
	var door_pass_pivot: Node3D = null
	var trunk_pivot: Node3D = null
	var front_bumper: Node3D = null
	var pedal_gas_pivot: Node3D = null
	var pedal_brake_pivot: Node3D = null
	var shifter_pivot: Node3D = null
	var speed_needle_pivot: Node3D = null
	var rpm_needle_pivot: Node3D = null
	var cabin_light: OmniLight3D = null
	var wiper_l: Node3D = null
	var wiper_r: Node3D = null

	if is_moto:
		var m_res := _build_motorcycle_meshes(
			body, visual_root, spec, paint_mat, dash_glow_mat,
			headlight_mat, taillight_mat, turn_left_mat, turn_right_mat, headlights_spot
		)
		steering_wheel = m_res["steer"]
		driver_seat_pos = m_res["seat_pos"]
		front_bumper = m_res.get("front_bumper")
	else:
		var c_res := _build_four_wheel_meshes(
			body, visual_root, v_type, spec, paint_mat, dash_glow_mat, ac_panel_mat,
			headlight_mat, taillight_mat, reverse_light_mat, turn_left_mat, turn_right_mat,
			headlights_spot
		)
		steering_wheel = c_res["steer"]
		driver_seat_pos = c_res["seat_pos"]
		door_driver_pivot = c_res.get("door_driver_pivot") as Node3D
		door_pass_pivot = c_res.get("door_pass_pivot") as Node3D
		trunk_pivot = c_res.get("trunk_pivot") as Node3D
		front_bumper = c_res.get("front_bumper") as Node3D
		pedal_gas_pivot = c_res.get("pedal_gas_pivot") as Node3D
		pedal_brake_pivot = c_res.get("pedal_brake_pivot") as Node3D
		shifter_pivot = c_res.get("shifter_pivot") as Node3D
		speed_needle_pivot = c_res.get("speed_needle_pivot") as Node3D
		rpm_needle_pivot = c_res.get("rpm_needle_pivot") as Node3D
		cabin_light = c_res.get("cabin_light") as OmniLight3D
		wiper_l = c_res.get("wiper_l") as Node3D
		wiper_r = c_res.get("wiper_r") as Node3D

	var wheels := _build_wheels(body, spec)
	_optimize_submeshes(visual_root, false)

	return {
		"spec": spec,
		"visual_root": visual_root,
		"steering_wheel": steering_wheel,
		"driver_seat_pos": driver_seat_pos,
		"headlight_mat": headlight_mat,
		"taillight_mat": taillight_mat,
		"reverse_light_mat": reverse_light_mat,
		"turn_left_mat": turn_left_mat,
		"turn_right_mat": turn_right_mat,
		"dash_glow_mat": dash_glow_mat,
		"ac_panel_mat": ac_panel_mat,
		"headlights_spot": headlights_spot,
		"wheels": wheels,
		"door_driver_pivot": door_driver_pivot,
		"door_pass_pivot": door_pass_pivot,
		"trunk_pivot": trunk_pivot,
		"front_bumper": front_bumper,
		"pedal_gas_pivot": pedal_gas_pivot,
		"pedal_brake_pivot": pedal_brake_pivot,
		"shifter_pivot": shifter_pivot,
		"speed_needle_pivot": speed_needle_pivot,
		"rpm_needle_pivot": rpm_needle_pivot,
		"cabin_light": cabin_light,
		"wiper_l": wiper_l,
		"wiper_r": wiper_r,
	}

static func build_traffic_vehicle(body: CollisionObject3D, v_type: int, paint_color: Color) -> Dictionary:
	var tex := _ensure_shared_materials()
	var spec := NusantaraVehicleSpecs.get_spec(v_type)
	var visual_root := Node3D.new()
	visual_root.name = "TrafficVisualBody"
	body.add_child(visual_root)

	var paint_mat := _make_paint_material(paint_color, tex, 0.0, true)
	var headlight_mat := _make_headlight_material(tex, 0.25)
	var taillight_mat := _make_taillight_material(tex, 0.65)
	var spots_out: Array[SpotLight3D] = []

	var is_classic_gt := (v_type == NusantaraVehicleSpecs.VehicleType.SPORTS)
	_build_four_wheel_meshes(
		body, visual_root, v_type, spec, paint_mat,
		_shared_tr_classic_dash_glow_mat if is_classic_gt else _shared_tr_dash_glow_mat,
		_shared_tr_classic_ac_mat if is_classic_gt else _shared_tr_ac_mat,
		headlight_mat, taillight_mat, _shared_tr_dummy_mat, _shared_tr_dummy_mat, _shared_tr_dummy_mat, spots_out, true
	)
	for sp in spots_out:
		sp.queue_free()

	_optimize_submeshes(visual_root, true)

	var wheel_pivots: Array[Node3D] = []
	var r := float(spec["wheel_radius"])
	var w_width := float(spec["wheel_width"])
	var track := float(spec["track_half"])
	var z_f := float(spec["wheelbase_front"])
	var z_r := float(spec["wheelbase_rear"])
	var y_pos := r

	var rim_style := "classic_5spoke" if is_classic_gt else "modern"
	var tire_mesh := _get_or_build_tire_mesh(r, w_width, false)
	var rim_mesh := _get_or_build_rim_mesh(r, w_width, false, rim_style)

	for wp: Vector3 in [Vector3(track, y_pos, z_f), Vector3(-track, y_pos, z_f), Vector3(track, y_pos, z_r), Vector3(-track, y_pos, z_r)]:
		var piv := Node3D.new()
		piv.position = wp
		visual_root.add_child(piv)
		var tm := MeshInstance3D.new()
		tm.mesh = tire_mesh
		tm.material_override = _shared_tire_mat
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(tm)

		var rm := MeshInstance3D.new()
		rm.mesh = rim_mesh
		rm.material_override = _shared_rim_mat
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rm.visibility_range_end = 85.0
		piv.add_child(rm)

		if is_classic_gt:
			var hub := _add_cyl(piv, "ClassicHubCap", Vector3.ZERO, r * 0.22, r * 0.22, w_width * 0.90, _shared_trim_mat, Vector3(0, 0, 90), 12)
			hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hub.visibility_range_end = 85.0
		wheel_pivots.append(piv)

	return {
		"spec": spec,
		"wheel_pivots": wheel_pivots,
		"headlight_mat": headlight_mat,
		"taillight_mat": taillight_mat,
	}

static func _add_headlight_spots(root: Node3D, w: float, hl_y: float, front_z: float, is_moto: bool) -> Array[SpotLight3D]:
	var spots: Array[SpotLight3D] = []
	if is_moto:
		var spot := SpotLight3D.new()
		spot.position = Vector3(0, hl_y, front_z + 0.08)
		spot.rotation_degrees = Vector3(-8, 180, 0)
		spot.light_energy = 3.0
		spot.spot_range = 32.0
		spot.spot_angle = 36.0
		spot.light_color = Color(1.0, 0.95, 0.85)
		spot.shadow_enabled = false
		root.add_child(spot)
		spots.append(spot)
	else:
		for side: float in [-1.0, 1.0]:
			var spot := SpotLight3D.new()
			spot.position = Vector3(side * w * 0.32, hl_y, front_z + 0.10)
			spot.rotation_degrees = Vector3(-6, 180, 0)
			spot.light_energy = 2.8
			spot.spot_range = 34.0
			spot.spot_angle = 38.0
			spot.light_color = Color(1.0, 0.95, 0.86)
			spot.shadow_enabled = false
			root.add_child(spot)
			spots.append(spot)
	return spots

static func _add_box(parent: Node3D, box_name: String, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var m := BoxMesh.new()
	m.size = sz
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_quad_panel(parent: Node3D, p_name: String, pos: Vector3, sz: Vector2, mat: Material, rot_deg: Vector3 = Vector3.ZERO, camber: float = 0.03) -> MeshInstance3D:
	# Panel melengkung 3x3 grid dengan UV utuh untuk kaca/lampu/plat nomor agar tidak datar kaku
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := sz.x * 0.5
	var hh := sz.y * 0.5
	var cols := 4
	var rows := 3
	var grid: Array = []
	for iy in range(rows + 1):
		var v := float(iy) / float(rows)
		var y := lerpf(-hh, hh, v)
		var row_pts := PackedVector3Array()
		for ix in range(cols + 1):
			var u := float(ix) / float(cols)
			var x := lerpf(-hw, hw, u)
			var arch := (1.0 - pow((u - 0.5) * 2.0, 2.0)) * camber
			row_pts.append(Vector3(x, y, arch))
		grid.append(row_pts)

	for iy in range(rows):
		var r0: PackedVector3Array = grid[iy]
		var r1: PackedVector3Array = grid[iy + 1]
		var v0 := float(iy) / float(rows)
		var v1 := float(iy + 1) / float(rows)
		for ix in range(cols):
			var u0 := float(ix) / float(cols)
			var u1 := float(ix + 1) / float(cols)
			st.set_uv(Vector2(u0, 1.0 - v0)); st.add_vertex(r0[ix])
			st.set_uv(Vector2(u0, 1.0 - v1)); st.add_vertex(r1[ix])
			st.set_uv(Vector2(u1, 1.0 - v0)); st.add_vertex(r0[ix + 1])
			st.set_uv(Vector2(u1, 1.0 - v0)); st.add_vertex(r0[ix + 1])
			st.set_uv(Vector2(u0, 1.0 - v1)); st.add_vertex(r1[ix])
			st.set_uv(Vector2(u1, 1.0 - v1)); st.add_vertex(r1[ix + 1])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = p_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_beveled_pod(parent: Node3D, p_name: String, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, taper_x: float = 0.84, taper_y: float = 0.80) -> MeshInstance3D:
	# Rumah lampu / bumper / spoiler ber-bevel halus dengan UV penuh di muka depan (+Z & -Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := sz.x * 0.5
	var hh := sz.y * 0.5
	var hd := sz.z * 0.5
	var fw := hw * taper_x
	var fh := hh * taper_y

	var f0 := Vector3(-fw, -fh, hd)
	var f1 := Vector3(fw, -fh, hd)
	var f2 := Vector3(fw, fh, hd)
	var f3 := Vector3(-fw, fh, hd)
	var b0 := Vector3(-hw, -hh, -hd)
	var b1 := Vector3(hw, -hh, -hd)
	var b2 := Vector3(hw, hh, -hd)
	var b3 := Vector3(-hw, hh, -hd)

	var quads := [
		[f0, f1, f2, f3], # Front (+Z)
		[b1, b0, b3, b2], # Back (-Z)
		[b0, f0, f3, b3], # Left
		[f1, b1, b2, f2], # Right
		[f3, f2, b2, b3], # Top
		[b0, b1, f1, f0], # Bottom
	]
	for q: Array in quads:
		st.set_uv(Vector2(0, 1)); st.add_vertex(q[0])
		st.set_uv(Vector2(0, 0)); st.add_vertex(q[3])
		st.set_uv(Vector2(1, 0)); st.add_vertex(q[2])
		st.set_uv(Vector2(0, 1)); st.add_vertex(q[0])
		st.set_uv(Vector2(1, 0)); st.add_vertex(q[2])
		st.set_uv(Vector2(1, 1)); st.add_vertex(q[1])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = p_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_fender_arch(parent: Node3D, a_name: String, side_sign: float, center_pos: Vector3, r_in: float, r_out: float, thick: float, mat: Material) -> MeshInstance3D:
	# Lengkung fender setengah lingkaran di atas ruang roda
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	var inner_pts: Array[Vector3] = []
	var outer_pts: Array[Vector3] = []
	for i in range(segs + 1):
		var ang := lerpf(0.0, PI, float(i) / float(segs))
		var cz := cos(ang)
		var sy := sin(ang)
		# Pangkal pada bodi lebih tinggi (r_out), bibir luar melengkung turun membungkus roda (r_in)
		inner_pts.append(Vector3(0.0, sy * r_out, cz * r_out))
		outer_pts.append(Vector3(side_sign * thick, sy * r_in, cz * r_in))

	for i in range(segs):
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var i0 := inner_pts[i]
		var i1 := inner_pts[i + 1]
		var o0 := outer_pts[i]
		var o1 := outer_pts[i + 1]
		if side_sign > 0.0:
			st.set_uv(Vector2(u0, 1)); st.add_vertex(i0)
			st.set_uv(Vector2(u1, 1)); st.add_vertex(i1)
			st.set_uv(Vector2(u0, 0)); st.add_vertex(o0)
			st.set_uv(Vector2(u0, 0)); st.add_vertex(o0)
			st.set_uv(Vector2(u1, 1)); st.add_vertex(i1)
			st.set_uv(Vector2(u1, 0)); st.add_vertex(o1)
		else:
			st.set_uv(Vector2(u0, 1)); st.add_vertex(i0)
			st.set_uv(Vector2(u0, 0)); st.add_vertex(o0)
			st.set_uv(Vector2(u1, 1)); st.add_vertex(i1)
			st.set_uv(Vector2(u0, 0)); st.add_vertex(o0)
			st.set_uv(Vector2(u1, 0)); st.add_vertex(o1)
			st.set_uv(Vector2(u1, 1)); st.add_vertex(i1)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = a_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = center_pos
	parent.add_child(mi)
	return mi

static func _add_cyl(parent: Node3D, c_name: String, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = c_name
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = segs
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_collider_box(body: CollisionObject3D, col_name: String, pos: Vector3, sz: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.name = col_name
	var box := BoxShape3D.new()
	box.size = sz
	cs.shape = box
	cs.position = pos
	body.add_child(cs)

static func _add_sculpted_profile_loft(parent: Node3D, s_name: String, sections: Array, mat: Material) -> MeshInstance3D:
	# 10-titik kontur otomotif per penampang Z + pemetaan UV halus untuk tekstur cat/normal map
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	var z_min := 999.0
	var z_max := -999.0
	for s in sections:
		var sd: Dictionary = s
		var z: float = float(sd["z"])
		z_min = minf(z_min, z)
		z_max = maxf(z_max, z)
		var yb: float = float(sd["y_bot"])
		var yl: float = float(sd.get("y_low", lerpf(yb, float(sd["y_mid"]), 0.45)))
		var ym: float = float(sd["y_mid"])
		var yt: float = float(sd["y_top"])
		var wb: float = float(sd["w_bot"]) * 0.5
		var wl: float = float(sd.get("w_low", lerpf(wb * 2.0, float(sd["w_mid"]), 0.65))) * 0.5
		var wm: float = float(sd["w_mid"]) * 0.5
		var wt: float = float(sd["w_top"]) * 0.5
		var crown: float = float(sd.get("crown", 0.032))

		var ring := PackedVector3Array([
			Vector3(-wb, yb, z),
			Vector3(-wl, yl, z),
			Vector3(-wm, ym, z),
			Vector3(-wt, yt, z),
			Vector3(0.0, yt + crown, z),
			Vector3(wt, yt, z),
			Vector3(wm, ym, z),
			Vector3(wl, yl, z),
			Vector3(wb, yb, z),
			Vector3(0.0, yb, z),
		])
		rings.append(ring)

	var z_span := maxf(0.1, z_max - z_min)
	for i in range(rings.size() - 1):
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var n: int = r0.size()
		var v0 := (r0[0].z - z_min) / z_span
		var v1 := (r1[0].z - z_min) / z_span
		for k in range(n):
			var kn: int = (k + 1) % n
			var u0 := float(k) / float(n)
			var u1 := float(k + 1) / float(n)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[k])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[kn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[k])

			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[kn])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[kn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[k])

	for end_idx: int in [0, rings.size() - 1]:
		var er: PackedVector3Array = rings[end_idx]
		var center := Vector3.ZERO
		for pt in er:
			center += pt
		center /= float(er.size())
		var n_e: int = er.size()
		for k in range(n_e):
			var kn: int = (k + 1) % n_e
			if end_idx == 0:
				st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
				st.set_uv(Vector2(0.8, 0.5)); st.add_vertex(er[kn])
				st.set_uv(Vector2(0.2, 0.5)); st.add_vertex(er[k])
			else:
				st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
				st.set_uv(Vector2(0.2, 0.5)); st.add_vertex(er[k])
				st.set_uv(Vector2(0.8, 0.5)); st.add_vertex(er[kn])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = s_name
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _build_ergonomic_seat(parent: Node3D, seat_name: String, pos: Vector3, seat_mat: Material, trim_mat: Material, is_rear: bool = false, is_traffic: bool = false, insert_mat: Material = null, is_sport_bucket: bool = false, harness_mat: Material = null) -> void:
	var root := Node3D.new()
	root.name = seat_name
	root.position = pos
	parent.add_child(root)
	var seat_w := 0.48 if not is_rear else 0.44
	if is_traffic:
		_add_box(root, "Cushion", Vector3(0, 0.06, 0.04), Vector3(seat_w, 0.11, 0.44), trim_mat)
		_add_box(root, "Backrest", Vector3(0, 0.36, -0.18), Vector3(seat_w * 0.90, 0.56, 0.11), trim_mat, Vector3(-14, 0, 0))
		return
	var mid_insert: Material = insert_mat if insert_mat != null else _shared_seat_fabric_mat
	var slot_mat: Material = harness_mat if harness_mat != null else _shared_red_stitch_mat
	_add_beveled_pod(root, "Cushion", Vector3(0, 0.06, 0.04), Vector3(seat_w, 0.11, 0.46), seat_mat, Vector3(6, 0, 0), 0.90, 0.86)
	_add_beveled_pod(root, "SeatInsertCushion", Vector3(0, 0.075, 0.04), Vector3(seat_w * 0.56, 0.095, 0.40), mid_insert, Vector3(6, 0, 0), 0.90, 0.88)
	_add_beveled_pod(root, "Backrest", Vector3(0, 0.34, -0.18), Vector3(seat_w * 0.92, 0.54, 0.11), seat_mat, Vector3(-14, 0, 0), 0.88, 0.94)
	_add_beveled_pod(root, "SeatInsertBack", Vector3(0, 0.35, -0.155), Vector3(seat_w * 0.52, 0.46, 0.075), mid_insert, Vector3(-14, 0, 0), 0.88, 0.92)
	var b_scale := 1.24 if is_sport_bucket else 1.0
	_add_box(root, "BolsterL", Vector3(seat_w * 0.44, 0.32, -0.13), Vector3(0.072 * b_scale, 0.45, 0.14 * b_scale), trim_mat, Vector3(-14, 0, 0))
	_add_box(root, "BolsterR", Vector3(-seat_w * 0.44, 0.32, -0.13), Vector3(0.072 * b_scale, 0.45, 0.14 * b_scale), trim_mat, Vector3(-14, 0, 0))
	if is_sport_bucket:
		_add_box(root, "SeatHarnessSlotL", Vector3(0.075, 0.55, -0.22), Vector3(0.06, 0.04, 0.05), slot_mat, Vector3(-12, 0, 0))
		_add_box(root, "SeatHarnessSlotR", Vector3(-0.075, 0.55, -0.22), Vector3(0.06, 0.04, 0.05), slot_mat, Vector3(-12, 0, 0))
	_add_cyl(root, "HeadrestPostL", Vector3(0.055, 0.58, -0.23), 0.009, 0.009, 0.10, _shared_chrome_mat, Vector3(-8, 0, 0), 8)
	_add_cyl(root, "HeadrestPostR", Vector3(-0.055, 0.58, -0.23), 0.009, 0.009, 0.10, _shared_chrome_mat, Vector3(-8, 0, 0), 8)
	_add_beveled_pod(root, "Headrest", Vector3(0, 0.67, -0.25), Vector3(0.22, 0.16, 0.09), seat_mat, Vector3(-8, 0, 0), 0.85, 0.85)

static func _build_car_door(
	parent: Node3D,
	door_name: String,
	side_sign: float,
	hinge_pos: Vector3,
	door_len: float,
	door_h: float,
	glass_h: float,
	paint_mat: Material,
	turn_mat: Material,
	is_traffic: bool = false,
	door_seat_mat: Material = null,
	door_accent_mat: Material = null
) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = door_name
	pivot.position = hinge_pos
	parent.add_child(pivot)

	var mid_z := -door_len * 0.50
	var pad_mat: Material = door_seat_mat if door_seat_mat != null else _shared_seat_mat
	var acc_mat: Material = door_accent_mat if door_accent_mat != null else _shared_chrome_mat
	# Panel bodi pintu terpahat dengan garis lekuk bahu & trim interior lengkap (speaker, armrest, trim aksen, tuas krom)
	_add_beveled_pod(pivot, "OuterSkin", Vector3(0, 0, mid_z), Vector3(0.065, door_h, door_len), paint_mat, Vector3.ZERO, 0.94, 0.94)
	if not is_traffic:
		_add_box(pivot, "PanelSeam", Vector3(side_sign * 0.032, -door_h * 0.18, mid_z), Vector3(0.015, 0.035, door_len * 0.96), _shared_trim_mat)
		_add_box(pivot, "InnerCard", Vector3(-side_sign * 0.045, -0.02, mid_z), Vector3(0.04, door_h * 0.88, door_len * 0.94), _shared_dash_mat)
		_add_box(pivot, "InnerDoorTrimStrip", Vector3(-side_sign * 0.067, 0.14, mid_z), Vector3(0.016, 0.038, door_len * 0.82), acc_mat)
		_add_beveled_pod(pivot, "InnerDoorCenterPad", Vector3(-side_sign * 0.066, 0.02, mid_z), Vector3(0.020, 0.18, door_len * 0.72), pad_mat, Vector3.ZERO, 0.88, 0.88)
		_add_beveled_pod(pivot, "Armrest", Vector3(-side_sign * 0.080, -0.04, mid_z - 0.06), Vector3(0.075, 0.05, door_len * 0.56), pad_mat, Vector3.ZERO, 0.88, 0.86)
		_add_beveled_pod(pivot, "InnerHandle", Vector3(-side_sign * 0.072, 0.17, mid_z - 0.16), Vector3(0.024, 0.032, 0.13), _shared_chrome_mat, Vector3.ZERO, 0.78, 0.80)
		_add_box(pivot, "WindowSwitch", Vector3(-side_sign * 0.082, -0.012, mid_z + 0.06), Vector3(0.04, 0.015, 0.13), _shared_trim_mat)
		_add_cyl(pivot, "InnerDoorSpeaker", Vector3(-side_sign * 0.068, -0.15, mid_z + door_len * 0.24), 0.072, 0.072, 0.016, _shared_trim_mat, Vector3(0, 0, 90), 12)
		_add_box(pivot, "DoorPocket", Vector3(-side_sign * 0.068, -0.16, mid_z - 0.06), Vector3(0.045, 0.085, door_len * 0.42), _shared_interior_mat)

	if glass_h > 0.02:
		_add_quad_panel(pivot, "WindowGlass", Vector3(-side_sign * 0.04, door_h * 0.5 + glass_h * 0.45, mid_z - 0.04), Vector2(door_len * 0.84, glass_h * 0.88), _shared_glass_mat, Vector3(-10.0, 90.0 * side_sign, 0.0), 0.02)
		_add_box(pivot, "BFramePillar", Vector3(-side_sign * 0.04, door_h * 0.5 + glass_h * 0.45, -door_len + 0.04), Vector3(0.05, glass_h * 0.96, 0.07), _shared_trim_mat, Vector3(0, 0, side_sign * 10))

	# Gagang pintu berkontur krom + rumah spion aerodinamis + cermin spion reflektif
	_add_beveled_pod(pivot, "DoorHandle", Vector3(side_sign * 0.042, door_h * 0.25, -door_len * 0.78), Vector3(0.034, 0.040, 0.19), _shared_chrome_mat, Vector3.ZERO, 0.78, 0.80)
	_add_box(pivot, "MirrorArm", Vector3(side_sign * 0.075, door_h * 0.52, -0.14), Vector3(0.11, 0.036, 0.055), _shared_trim_mat)
	_add_beveled_pod(pivot, "MirrorShell", Vector3(side_sign * 0.148, door_h * 0.56, -0.16), Vector3(0.16, 0.095, 0.12), paint_mat, Vector3(0, side_sign * -12.0, 0), 0.72, 0.78)
	if not is_traffic:
		_add_box(pivot, "MirrorTurn", Vector3(side_sign * 0.156, door_h * 0.56, -0.098), Vector3(0.11, 0.018, 0.018), turn_mat)
		_add_box(pivot, "MirrorGlass", Vector3(side_sign * 0.148, door_h * 0.56, -0.222), Vector3(0.13, 0.072, 0.012), _shared_mirror_mat)

	return pivot

static func _build_four_wheel_meshes(
	body: CollisionObject3D,
	root: Node3D,
	v_type: int,
	spec: Dictionary,
	paint_mat: Material,
	dash_glow_mat: Material,
	ac_panel_mat: Material,
	headlight_mat: Material,
	taillight_mat: Material,
	reverse_light_mat: Material,
	turn_left_mat: Material,
	turn_right_mat: Material,
	headlights_spot: Array[SpotLight3D],
	is_traffic: bool = false
) -> Dictionary:
	var w := float(spec["body_width"])
	var l := float(spec["body_length"])
	var clearance := float(spec["ground_clearance"])
	var hood_h := float(spec["hood_height"])
	var cab_h := float(spec["cabin_height"])
	var cab_l := float(spec["cabin_length"])
	var cab_z := float(spec["cabin_z_offset"])
	var z_f := float(spec["wheelbase_front"])
	var z_r := float(spec["wheelbase_rear"])
	var wr := float(spec["wheel_radius"])
	var track := float(spec["track_half"])

	var lower_y := clearance + hood_h * 0.5
	var belt_y := clearance + hood_h
	var roof_y := belt_y + cab_h
	var front_z := l * 0.5
	var rear_z := -l * 0.5

	_add_collider_box(body, "LowerBodyCol", Vector3(0, lower_y, 0), Vector3(w * 0.95, hood_h * 0.9, l * 0.95))
	_add_collider_box(body, "CabinCol", Vector3(0, belt_y + cab_h * 0.45, cab_z), Vector3(w * 0.84, cab_h * 0.9, cab_l * 0.90))

	# Sasis bawah, ruang roda gelap (wheel wells), lip lengkung fender, skirt samping & plat bertekstur
	_add_box(root, "ChassisFloor", Vector3(0, clearance + 0.04, 0), Vector3(w * 0.82, 0.10, l * 0.88), _shared_interior_mat)
	for wz: float in [z_f, z_r]:
		for ws: float in [-1.0, 1.0]:
			_add_cyl(root, "WheelWell", Vector3(ws * (track - 0.06), wr + 0.06, wz), wr + 0.12, wr + 0.12, 0.34, _shared_wheelwell_mat, Vector3(0, 0, 90), 14)
			if v_type != NusantaraVehicleSpecs.VehicleType.BUS:
				_add_fender_arch(root, "FenderFlare", ws, Vector3(ws * (w * 0.485), wr + 0.04, wz), wr + 0.06, wr + 0.16, 0.055, _shared_trim_mat if v_type == NusantaraVehicleSpecs.VehicleType.SUV or v_type == NusantaraVehicleSpecs.VehicleType.PICKUP else paint_mat)

	var is_sport_classic := (v_type == NusantaraVehicleSpecs.VehicleType.SPORTS)
	var skirt_mat: Material = _shared_classic_trim_mat if is_sport_classic else _shared_trim_mat
	_add_beveled_pod(root, "SideSkirtL", Vector3(w * 0.475, clearance + 0.075, 0), Vector3(0.085, 0.12 if is_sport_classic else 0.11, (z_f - z_r) * (0.74 if is_sport_classic else 0.68)), skirt_mat, Vector3.ZERO, 0.84, 0.86)
	_add_beveled_pod(root, "SideSkirtR", Vector3(-w * 0.475, clearance + 0.075, 0), Vector3(0.085, 0.12 if is_sport_classic else 0.11, (z_f - z_r) * (0.74 if is_sport_classic else 0.68)), skirt_mat, Vector3.ZERO, 0.84, 0.86)
	_add_quad_panel(root, "PlateFront", Vector3(0, clearance + (0.14 if is_sport_classic else 0.17), front_z + (0.04 if is_sport_classic else 0.092)), Vector2(0.44, 0.12), _shared_plate_mat, Vector3(12 if is_sport_classic else 0, 0, 0), 0.010)
	_add_quad_panel(root, "PlateRear", Vector3(0, clearance + 0.25, rear_z - 0.092), Vector2(0.46, 0.14), _shared_plate_mat, Vector3(0, 180, 0), 0.012)

	_add_cyl(root, "ExhaustPipeL", Vector3(w * 0.30, clearance + 0.09, rear_z - 0.04), 0.054, 0.054, 0.28, _shared_chrome_mat, Vector3(90, 0, 0), 14)
	if is_sport_classic:
		_add_cyl(root, "ExhaustPipeR", Vector3(-w * 0.30, clearance + 0.09, rear_z - 0.04), 0.054, 0.054, 0.28, _shared_chrome_mat, Vector3(90, 0, 0), 14)
		_add_cyl(root, "ExhaustPipeL2", Vector3(w * 0.23, clearance + 0.09, rear_z - 0.04), 0.048, 0.048, 0.26, _shared_chrome_mat, Vector3(90, 0, 0), 12)
		_add_cyl(root, "ExhaustPipeR2", Vector3(-w * 0.23, clearance + 0.09, rear_z - 0.04), 0.048, 0.048, 0.26, _shared_chrome_mat, Vector3(90, 0, 0), 12)

	var door_driver_pivot: Node3D = null
	var door_pass_pivot: Node3D = null
	var trunk_pivot: Node3D = null
	var wiper_l: Node3D = null
	var wiper_r: Node3D = null

	if v_type == NusantaraVehicleSpecs.VehicleType.BUS:
		var bus_secs := [
			{"z": rear_z + 0.10, "y_bot": clearance + 0.12, "y_low": clearance + 0.48, "y_mid": belt_y, "y_top": roof_y - 0.12, "w_bot": w * 0.94, "w_low": w * 0.99, "w_mid": w, "w_top": w * 0.92, "crown": 0.06},
			{"z": -1.5, "y_bot": clearance + 0.08, "y_low": clearance + 0.48, "y_mid": belt_y, "y_top": roof_y, "w_bot": w * 0.96, "w_low": w * 1.01, "w_mid": w * 1.02, "w_top": w * 0.94, "crown": 0.07},
			{"z": 1.5, "y_bot": clearance + 0.08, "y_low": clearance + 0.48, "y_mid": belt_y, "y_top": roof_y, "w_bot": w * 0.96, "w_low": w * 1.01, "w_mid": w * 1.02, "w_top": w * 0.94, "crown": 0.07},
			{"z": front_z - 0.28, "y_bot": clearance + 0.10, "y_low": clearance + 0.48, "y_mid": belt_y, "y_top": roof_y - 0.06, "w_bot": w * 0.94, "w_low": w * 0.99, "w_mid": w, "w_top": w * 0.90, "crown": 0.05},
			{"z": front_z, "y_bot": clearance + 0.16, "y_low": clearance + 0.42, "y_mid": belt_y * 0.88, "y_top": roof_y - 0.28, "w_bot": w * 0.88, "w_low": w * 0.91, "w_mid": w * 0.92, "w_top": w * 0.84, "crown": 0.04},
		]
		_add_sculpted_profile_loft(root, "BusBodyShell", bus_secs, paint_mat)
		_add_quad_panel(root, "BusFrontGlass", Vector3(0, belt_y + cab_h * 0.48, front_z - 0.03), Vector2(w * 0.86, cab_h * 0.76), _shared_glass_mat, Vector3(-6, 0, 0), 0.045)
		_add_quad_panel(root, "BusSideGlassL", Vector3(w * 0.505, belt_y + cab_h * 0.48, -0.35), Vector2(l * 0.72, cab_h * 0.62), _shared_glass_mat, Vector3(0, 90, 0), 0.015)
		_add_quad_panel(root, "BusSideGlassR", Vector3(-w * 0.505, belt_y + cab_h * 0.48, 0), Vector2(l * 0.84, cab_h * 0.62), _shared_glass_mat, Vector3(0, -90, 0), 0.015)
		_add_beveled_pod(root, "BusACPod", Vector3(0, roof_y + 0.14, -0.4), Vector3(w * 0.56, 0.24, l * 0.45), _shared_trim_mat, Vector3.ZERO, 0.88, 0.78)
		door_driver_pivot = _build_car_door(root, "DoorBusPivot", 1.0, Vector3(w * 0.49, lower_y + 0.24, front_z - 0.95), 0.98, 1.85, 0.0, _shared_trim_mat, turn_right_mat, is_traffic)
	else:
		# Bodi terpahat: supercar klasik mid-engine Pegassi Monroe vs mobil modern
		var lower_secs: Array = []
		if is_sport_classic:
			lower_secs = [
				{"z": rear_z, "y_bot": clearance + 0.14, "y_low": lower_y + 0.02, "y_mid": lower_y + 0.15, "y_top": belt_y + 0.03, "w_bot": w * 0.80, "w_low": w * 0.89, "w_mid": w * 0.91, "w_top": w * 0.83, "crown": 0.018},
				{"z": rear_z + 0.38, "y_bot": clearance + 0.09, "y_low": lower_y + 0.02, "y_mid": lower_y + 0.16, "y_top": belt_y + 0.09, "w_bot": w * 0.92, "w_low": w * 1.00, "w_mid": w * 1.02, "w_top": w * 0.93, "crown": 0.022},
				{"z": z_r, "y_bot": clearance + 0.07, "y_low": lower_y + 0.02, "y_mid": lower_y + 0.17, "y_top": belt_y + 0.12, "w_bot": w * 0.95, "w_low": w * 1.03, "w_mid": w * 1.05, "w_top": w * 0.96, "crown": 0.024},
				{"z": cab_z - cab_l * 0.48, "y_bot": clearance + 0.06, "y_low": lower_y - 0.02, "y_mid": lower_y + 0.12, "y_top": belt_y + 0.04, "w_bot": w * 0.93, "w_low": w * 0.99, "w_mid": w * 1.01, "w_top": w * 0.93, "crown": 0.016},
				{"z": cab_z, "y_bot": clearance + 0.06, "y_low": lower_y - 0.03, "y_mid": lower_y + 0.09, "y_top": belt_y, "w_bot": w * 0.92, "w_low": w * 0.98, "w_mid": w * 1.00, "w_top": w * 0.92, "crown": 0.014},
				{"z": cab_z + cab_l * 0.46, "y_bot": clearance + 0.06, "y_low": lower_y - 0.02, "y_mid": lower_y + 0.10, "y_top": belt_y + 0.02, "w_bot": w * 0.93, "w_low": w * 1.00, "w_mid": w * 1.02, "w_top": w * 0.92, "crown": 0.020},
				{"z": z_f, "y_bot": clearance + 0.07, "y_low": lower_y, "y_mid": lower_y + 0.13, "y_top": belt_y + 0.06, "w_bot": w * 0.93, "w_low": w * 1.01, "w_mid": w * 1.03, "w_top": w * 0.91, "crown": 0.024},
				{"z": front_z - 0.36, "y_bot": clearance + 0.09, "y_low": clearance + hood_h * 0.40, "y_mid": lower_y + 0.07, "y_top": clearance + hood_h * 0.80, "w_bot": w * 0.84, "w_low": w * 0.92, "w_mid": w * 0.94, "w_top": w * 0.82, "crown": 0.016},
				{"z": front_z, "y_bot": clearance + 0.12, "y_low": clearance + hood_h * 0.25, "y_mid": clearance + hood_h * 0.36, "y_top": clearance + hood_h * 0.44, "w_bot": w * 0.70, "w_low": w * 0.76, "w_mid": w * 0.78, "w_top": w * 0.66, "crown": 0.012},
			]
		else:
			var nose_y := clearance + hood_h * 0.66
			lower_secs = [
				{"z": rear_z, "y_bot": clearance + 0.14, "y_low": lower_y - 0.02, "y_mid": lower_y + 0.09, "y_top": belt_y - 0.05, "w_bot": w * 0.82, "w_low": w * 0.91, "w_mid": w * 0.93, "w_top": w * 0.85, "crown": 0.025},
				{"z": rear_z + 0.40, "y_bot": clearance + 0.08, "y_low": lower_y - 0.04, "y_mid": lower_y + 0.09, "y_top": belt_y, "w_bot": w * 0.91, "w_low": w * 1.00, "w_mid": w * 1.02, "w_top": w * 0.92, "crown": 0.03},
				{"z": z_r, "y_bot": clearance + 0.07, "y_low": lower_y - 0.05, "y_mid": lower_y + 0.09, "y_top": belt_y + 0.01, "w_bot": w * 0.93, "w_low": w * 1.02, "w_mid": w * 1.04, "w_top": w * 0.94, "crown": 0.02},
				{"z": cab_z, "y_bot": clearance + 0.06, "y_low": lower_y - 0.06, "y_mid": lower_y + 0.07, "y_top": belt_y, "w_bot": w * 0.92, "w_low": w * 1.01, "w_mid": w * 1.03, "w_top": w * 0.93, "crown": 0.018},
				{"z": front_z - 1.32, "y_bot": clearance + 0.06, "y_low": lower_y - 0.05, "y_mid": lower_y + 0.07, "y_top": belt_y - 0.01, "w_bot": w * 0.93, "w_low": w * 1.02, "w_mid": w * 1.04, "w_top": w * 0.92, "crown": 0.04},
				{"z": z_f, "y_bot": clearance + 0.07, "y_low": clearance + hood_h * 0.42, "y_mid": lower_y + 0.02, "y_top": nose_y + 0.16, "w_bot": w * 0.90, "w_low": w * 0.98, "w_mid": w * 1.00, "w_top": w * 0.89, "crown": 0.048},
				{"z": front_z - 0.38, "y_bot": clearance + 0.09, "y_low": clearance + hood_h * 0.35, "y_mid": lower_y - 0.02, "y_top": nose_y + 0.08, "w_bot": w * 0.86, "w_low": w * 0.93, "w_mid": w * 0.95, "w_top": w * 0.83, "crown": 0.042},
				{"z": front_z, "y_bot": clearance + 0.15, "y_low": clearance + hood_h * 0.28, "y_mid": clearance + hood_h * 0.42, "y_top": nose_y - 0.04, "w_bot": w * 0.74, "w_low": w * 0.80, "w_mid": w * 0.83, "w_top": w * 0.70, "crown": 0.028},
			]
		_add_sculpted_profile_loft(root, "SculptedHull", lower_secs, paint_mat)

		if is_sport_classic:
			# Tonjolan lengkung spakbor depan & pinggul belakang khas Pegassi Monroe GT + ventilasi tengah kap
			for fs: float in [-1.0, 1.0]:
				_add_beveled_pod(root, "FrontFenderCrown_%d" % int(fs), Vector3(fs * w * 0.33, belt_y + 0.045, z_f + 0.08), Vector3(0.46, 0.13, 0.88), paint_mat, Vector3(6, 0, fs * -4), 0.74, 0.76)
				_add_beveled_pod(root, "RearHaunchCrown_%d" % int(fs), Vector3(fs * w * 0.35, belt_y + 0.095, z_r + 0.02), Vector3(0.46, 0.15, 0.94), paint_mat, Vector3(-4, 0, fs * 4), 0.76, 0.76)
			# Ceruk NACA / Intake kap depan tengah yang menjorok turun
			_add_beveled_pod(root, "HoodScoopWell", Vector3(0.0, belt_y - 0.015, z_f + 0.04), Vector3(0.56, 0.045, 0.62), _shared_classic_trim_mat, Vector3(11, 0, 0), 0.88, 0.85)
			_add_quad_panel(root, "HoodScoopLouver", Vector3(0.0, belt_y + 0.018, z_f - 0.22), Vector2(0.50, 0.12), _shared_grille_mat, Vector3(-72, 0, 0), 0.004)

		if v_type == NusantaraVehicleSpecs.VehicleType.PICKUP:
			_add_box(root, "PickupBedFloor", Vector3(0, clearance + 0.24, rear_z + 1.02), Vector3(w * 0.88, 0.10, 1.92), _shared_interior_mat)
			_add_beveled_pod(root, "PickupWallL", Vector3(w * 0.44, lower_y + 0.06, rear_z + 1.02), Vector3(0.09, hood_h * 0.78, 1.92), paint_mat, Vector3.ZERO, 0.92, 0.94)
			_add_beveled_pod(root, "PickupWallR", Vector3(-w * 0.44, lower_y + 0.06, rear_z + 1.02), Vector3(0.09, hood_h * 0.78, 1.92), paint_mat, Vector3.ZERO, 0.92, 0.94)
			_add_box(root, "RollBarTop", Vector3(0, roof_y - 0.08, rear_z + 1.85), Vector3(w * 0.84, 0.07, 0.07), _shared_trim_mat)
			_add_cyl(root, "RollBarStrutL", Vector3(w * 0.38, belt_y + cab_h * 0.44, rear_z + 1.85), 0.036, 0.036, cab_h * 0.88, _shared_trim_mat)
			_add_cyl(root, "RollBarStrutR", Vector3(-w * 0.38, belt_y + cab_h * 0.44, rear_z + 1.85), 0.036, 0.036, cab_h * 0.88, _shared_trim_mat)

		var cab_front := cab_z + cab_l * 0.50
		var cab_rear := cab_z - cab_l * 0.50
		var roof_front := cab_z + cab_l * (0.18 if is_sport_classic else 0.28)
		var roof_rear := cab_z - cab_l * (0.34 if is_sport_classic else 0.30)
		var roof_center_z := (roof_front + roof_rear) * 0.5
		_add_beveled_pod(root, "RoofPanel", Vector3(0, roof_y, roof_center_z), Vector3(w * (0.72 if is_sport_classic else 0.78), 0.065 if is_sport_classic else 0.075, absf(roof_front - roof_rear)), paint_mat, Vector3.ZERO, 0.90, 0.88)
		if not is_sport_classic:
			_add_beveled_pod(root, "SharkFinAntenna", Vector3(0, roof_y + 0.07, roof_rear + 0.22), Vector3(0.04, 0.09, 0.18), _shared_trim_mat, Vector3(-18, 0, 0), 0.50, 0.70)
		var ws_tilt := -46.0 if is_sport_classic else -34.0
		_add_quad_panel(root, "Windshield", Vector3(0, belt_y + cab_h * 0.48, (cab_front + roof_front) * 0.5), Vector2(w * (0.74 if is_sport_classic else 0.78), cab_h * (1.28 if is_sport_classic else 1.08)), _shared_glass_mat, Vector3(ws_tilt, 0, 0), 0.075 if is_sport_classic else 0.045)

		if is_sport_classic:
			# Bingkai kaca depan & jendela samping berlapis krom klasik
			_add_box(root, "WindshieldChromeTop", Vector3(0, roof_y - 0.01, roof_front + 0.015), Vector3(w * 0.72, 0.024, 0.026), _shared_chrome_mat)
			_add_box(root, "WindshieldChromeBot", Vector3(0, belt_y + 0.02, cab_front + 0.01), Vector3(w * 0.78, 0.020, 0.024), _shared_chrome_mat)
			for side_c: float in [-1.0, 1.0]:
				_add_box(root, "WindowChromeRail_%d" % int(side_c), Vector3(side_c * w * 0.375, roof_y - 0.018, roof_center_z - 0.02), Vector3(0.022, 0.022, absf(roof_front - roof_rear) * 1.04), _shared_chrome_mat)

		if not is_traffic:
			_add_cyl(root, "CabinMirrorMount", Vector3(0, roof_y - 0.06, roof_front - 0.08), 0.012, 0.012, 0.09, _shared_trim_mat, Vector3(-20, 0, 0), 8)
			_add_beveled_pod(root, "CabinMirrorShell", Vector3(0, roof_y - 0.12, roof_front - 0.10), Vector3(0.20, 0.056, 0.038), _shared_dash_mat, Vector3.ZERO, 0.88, 0.84)
			_add_box(root, "CabinMirrorFace", Vector3(0, roof_y - 0.12, roof_front - 0.121), Vector3(0.18, 0.044, 0.008), _shared_mirror_mat)

			wiper_l = Node3D.new()
			wiper_l.name = "WiperLPivot"
			wiper_l.position = Vector3(-w * 0.24, belt_y + 0.05, cab_front + 0.03)
			wiper_l.rotation_degrees = Vector3(ws_tilt, 0, 0)
			root.add_child(wiper_l)
			_add_box(wiper_l, "WiperBlade", Vector3(0.18, 0.0, 0.0), Vector3(0.40, 0.014, 0.018), _shared_chrome_mat if is_sport_classic else _shared_trim_mat)

			wiper_r = Node3D.new()
			wiper_r.name = "WiperRPivot"
			wiper_r.position = Vector3(w * 0.03, belt_y + 0.05, cab_front + 0.03)
			wiper_r.rotation_degrees = Vector3(ws_tilt, 0, 0)
			root.add_child(wiper_r)
			_add_box(wiper_r, "WiperBlade", Vector3(0.18, 0.0, 0.0), Vector3(0.38, 0.014, 0.018), _shared_chrome_mat if is_sport_classic else _shared_trim_mat)

		if v_type == NusantaraVehicleSpecs.VehicleType.SUV:
			for rx: float in [-w * 0.32, w * 0.32]:
				_add_beveled_pod(root, "RoofRail", Vector3(rx, roof_y + 0.055, roof_center_z), Vector3(0.05, 0.05, absf(roof_front - roof_rear) * 0.85), _shared_chrome_mat, Vector3.ZERO, 0.78, 0.82)

		var door_len := clampf(cab_l * (0.62 if is_sport_classic else 0.52), 0.92, 1.18)
		var door_hinge_z := cab_front - 0.04
		var door_h := hood_h * (0.76 if is_sport_classic else 0.70)
		var door_pad_mat: Material = _shared_seat_mat
		var door_acc_mat: Material = _shared_chrome_mat
		match v_type:
			NusantaraVehicleSpecs.VehicleType.SEDAN:
				door_pad_mat = _shared_seat_mat
				door_acc_mat = _shared_wood_mat
			NusantaraVehicleSpecs.VehicleType.MPV:
				door_pad_mat = _shared_cream_leather_mat
				door_acc_mat = _shared_wood_mat
			NusantaraVehicleSpecs.VehicleType.SUV:
				door_pad_mat = _shared_tan_leather_mat
				door_acc_mat = _shared_chrome_mat
			NusantaraVehicleSpecs.VehicleType.SPORTS:
				door_pad_mat = _shared_classic_leather_mat
				door_acc_mat = _shared_brushed_metal_mat
			NusantaraVehicleSpecs.VehicleType.PICKUP:
				door_pad_mat = _shared_seat_fabric_mat
				door_acc_mat = _shared_trim_mat
		door_driver_pivot = _build_car_door(root, "DoorDriverPivot", -1.0, Vector3(-w * 0.485, lower_y + 0.05, door_hinge_z), door_len, door_h, cab_h * 0.84, paint_mat, turn_right_mat, is_traffic, door_pad_mat, door_acc_mat)
		door_pass_pivot = _build_car_door(root, "DoorPassPivot", 1.0, Vector3(w * 0.485, lower_y + 0.05, door_hinge_z), door_len, door_h, cab_h * 0.84, paint_mat, turn_left_mat, is_traffic, door_pad_mat, door_acc_mat)

		if is_sport_classic:
			# Kisi ventilasi udara mesin tengah di belakang kaca pintu (B-pillar vertical louvers)
			for side_v: float in [-1.0, 1.0]:
				var intake_z := cab_rear + 0.14
				var intake_y := belt_y + cab_h * 0.36
				_add_beveled_pod(root, "SideIntakeScoop_%d" % int(side_v), Vector3(side_v * w * 0.415, intake_y, intake_z), Vector3(0.065, cab_h * 0.56, 0.24), _shared_classic_trim_mat, Vector3(-16, 0, side_v * 14), 0.86, 0.88)
				for li in range(3):
					_add_box(root, "SideLouverFin_%d_%d" % [int(side_v), li], Vector3(side_v * w * 0.432, intake_y - 0.08 + float(li) * 0.08, intake_z - 0.01), Vector3(0.04, 0.020, 0.18), _shared_chrome_mat, Vector3(-16, 0, side_v * 14))

		if v_type != NusantaraVehicleSpecs.VehicleType.MPV and v_type != NusantaraVehicleSpecs.VehicleType.SUV:
			_add_quad_panel(root, "RearWindow", Vector3(0, belt_y + cab_h * 0.48, (cab_rear + roof_rear) * 0.5), Vector2(w * (0.70 if is_sport_classic else 0.76), cab_h * (1.24 if is_sport_classic else 1.06)), _shared_glass_mat, Vector3(-46 if is_sport_classic else -32, 180, 0), 0.04)

		for side: float in [-1.0, 1.0]:
			var ap_mat: Material = _shared_chrome_mat if is_sport_classic else _shared_trim_mat
			_add_box(root, "APillar_%d" % int(side), Vector3(side * w * 0.38, belt_y + cab_h * 0.48, (cab_front + roof_front) * 0.5), Vector3(0.045 if is_sport_classic else 0.08, cab_h * (1.24 if is_sport_classic else 1.08), 0.055 if is_sport_classic else 0.09), ap_mat, Vector3(ws_tilt, 0, side * 12))
			_add_box(root, "CPillar_%d" % int(side), Vector3(side * w * 0.39, belt_y + cab_h * 0.46, (cab_rear + roof_rear) * 0.5), Vector3(0.11, cab_h * (1.24 if is_sport_classic else 1.08), 0.22 if is_sport_classic else 0.14), paint_mat, Vector3(44 if is_sport_classic else 32, 0, side * 12))

		trunk_pivot = Node3D.new()
		trunk_pivot.name = "TrunkPivot"
		root.add_child(trunk_pivot)
		if bool(spec.get("trunk_is_tailgate", false)):
			trunk_pivot.position = Vector3(0, clearance + 0.28, rear_z + 0.06)
			_add_beveled_pod(trunk_pivot, "TailgatePanel", Vector3(0, hood_h * 0.36, 0), Vector3(w * 0.86, hood_h * 0.72, 0.09), paint_mat, Vector3.ZERO, 0.94, 0.94)
			_add_beveled_pod(trunk_pivot, "TailgateHandle", Vector3(0, hood_h * 0.62, -0.05), Vector3(0.22, 0.05, 0.04), _shared_chrome_mat)
		elif v_type == NusantaraVehicleSpecs.VehicleType.SUV or v_type == NusantaraVehicleSpecs.VehicleType.MPV:
			trunk_pivot.position = Vector3(0, roof_y - 0.02, roof_rear)
			_add_quad_panel(trunk_pivot, "HatchUpperGlass", Vector3(0, -cab_h * 0.42, -0.14), Vector2(w * 0.76, cab_h * 0.88), _shared_glass_mat, Vector3(-22, 180, 0), 0.03)
			_add_beveled_pod(trunk_pivot, "HatchLowerPanel", Vector3(0, -cab_h - 0.16, -0.24), Vector3(w * 0.82, 0.38, 0.08), paint_mat, Vector3.ZERO, 0.92, 0.90)
			_add_box(trunk_pivot, "HatchHandle", Vector3(0, -cab_h - 0.10, -0.29), Vector3(0.26, 0.04, 0.03), _shared_chrome_mat)
			_add_quad_panel(trunk_pivot, "EmblemRear", Vector3(0, -cab_h - 0.02, -0.295), Vector2(0.11, 0.11), _shared_emblem_mat, Vector3(0, 180, 0), 0.005)
		elif is_sport_classic:
			# Dek mesin tengah ber-kisi (rear louvers) & ducktail terintegrasi khas Pegassi Monroe
			var deck_len := maxf(0.85, (cab_rear - rear_z) * 0.88)
			trunk_pivot.position = Vector3(0, belt_y + 0.09, cab_rear)
			_add_beveled_pod(trunk_pivot, "TrunkLid", Vector3(0, 0.0, -deck_len * 0.50), Vector3(w * 0.78, 0.06, deck_len), paint_mat, Vector3(3.5, 0, 0), 0.92, 0.88)
			for ei in range(5):
				_add_box(trunk_pivot, "EngineBayLouver_%d" % ei, Vector3(0, 0.040 - float(ei) * 0.006, -0.18 - float(ei) * 0.18), Vector3(w * 0.56, 0.024, 0.085), _shared_classic_trim_mat, Vector3(14, 0, 0))
			_add_beveled_pod(trunk_pivot, "RearDucktailLip", Vector3(0, 0.05, -deck_len + 0.06), Vector3(w * 0.86, 0.075, 0.16), paint_mat, Vector3(22, 0, 0), 0.90, 0.78)
			_add_quad_panel(trunk_pivot, "EmblemRear", Vector3(0, -0.02, -deck_len - 0.02), Vector2(0.10, 0.10), _shared_emblem_mat, Vector3(0, 180, 0), 0.005)
		else:
			var trunk_len := maxf(0.42, (cab_rear - rear_z) * 0.88)
			trunk_pivot.position = Vector3(0, belt_y + 0.01, cab_rear)
			_add_beveled_pod(trunk_pivot, "TrunkLid", Vector3(0, 0.02, -trunk_len * 0.5), Vector3(w * 0.80, 0.07, trunk_len), paint_mat, Vector3.ZERO, 0.92, 0.88)
			_add_beveled_pod(trunk_pivot, "TrunkLip", Vector3(0, 0.04, -trunk_len + 0.03), Vector3(w * 0.78, 0.04, 0.08), _shared_trim_mat)
			_add_quad_panel(trunk_pivot, "EmblemRear", Vector3(0, -0.02, -trunk_len - 0.015), Vector2(0.10, 0.10), _shared_emblem_mat, Vector3(0, 180, 0), 0.005)

	# Interior Kabin: versi HD penuh bertema unik tiap jenis mobil, atau siluet hemat draw-call untuk lalu lintas AI
	var steer_pivot: Node3D = null
	var shifter_pivot: Node3D = null
	var pedal_gas_pivot: Node3D = null
	var pedal_brake_pivot: Node3D = null
	var speed_needle_pivot: Node3D = null
	var rpm_needle_pivot: Node3D = null
	var cabin_light: OmniLight3D = null
	var seat_origin := Vector3(-w * 0.22, clearance + 0.16, cab_z - 0.04)

	if is_traffic:
		var tr_dash_z := (front_z - 0.45) if v_type == NusantaraVehicleSpecs.VehicleType.BUS else (cab_z + cab_l * 0.36)
		var tr_seat_z := (front_z - 1.32) if v_type == NusantaraVehicleSpecs.VehicleType.BUS else (cab_z - 0.04)
		var tr_dash_y := clearance + hood_h * 0.72
		_add_box(root, "DashboardMain", Vector3(0, tr_dash_y, tr_dash_z), Vector3(w * 0.76, 0.22, 0.36), _shared_classic_leather_mat if is_sport_classic else _shared_dash_mat)
		_build_ergonomic_seat(root, "SeatDriver", Vector3(-w * 0.22, clearance + 0.10, tr_seat_z), _shared_classic_leather_mat if is_sport_classic else _shared_seat_mat, _shared_dash_mat, false, true)
		_build_ergonomic_seat(root, "SeatPassenger", Vector3(w * 0.22, clearance + 0.10, tr_seat_z), _shared_classic_leather_mat if is_sport_classic else _shared_seat_mat, _shared_dash_mat, false, true)
	else:
		var cab_res := _build_four_wheel_hd_cabin(root, v_type, spec, dash_glow_mat, ac_panel_mat)
		steer_pivot = cab_res["steer"] as Node3D
		seat_origin = cab_res["seat_pos"] as Vector3
		shifter_pivot = cab_res.get("shifter_pivot") as Node3D
		pedal_gas_pivot = cab_res.get("pedal_gas_pivot") as Node3D
		pedal_brake_pivot = cab_res.get("pedal_brake_pivot") as Node3D
		speed_needle_pivot = cab_res.get("speed_needle_pivot") as Node3D
		rpm_needle_pivot = cab_res.get("rpm_needle_pivot") as Node3D
		cabin_light = cab_res.get("cabin_light") as OmniLight3D

	# Bumper, Grille Kisi Berbingkai Perak + Lampu Kabut Bulat (khusus Monroe GT) vs Bumper Modern
	var front_bumper: Node3D = null
	if is_sport_classic:
		front_bumper = _add_beveled_pod(root, "FrontBumper", Vector3(0, clearance + 0.11, front_z - 0.01), Vector3(w * 0.80, 0.11, 0.12), _shared_classic_trim_mat, Vector3.ZERO, 0.88, 0.84)
		_add_beveled_pod(root, "FrontGrilleBezel", Vector3(0, clearance + 0.145, front_z + 0.015), Vector3(w * 0.50, 0.115, 0.055), _shared_chrome_mat, Vector3(12, 0, 0), 0.94, 0.90)
		_add_quad_panel(root, "FrontGrille", Vector3(0, clearance + 0.145, front_z + 0.046), Vector2(w * 0.45, 0.088), _shared_grille_mat, Vector3(12, 0, 0), 0.014)
		for fgs: float in [-1.0, 1.0]:
			_add_cyl(root, "FogBezel_%d" % int(fgs), Vector3(fgs * w * 0.30, clearance + 0.15, front_z - 0.04), 0.046, 0.048, 0.04, _shared_chrome_mat, Vector3(90, 0, 0), 12)
			_add_cyl(root, "FogLamp_%d" % int(fgs), Vector3(fgs * w * 0.30, clearance + 0.15, front_z - 0.025), 0.036, 0.036, 0.03, headlight_mat, Vector3(90, 0, 0), 12)
		_add_quad_panel(root, "EmblemFront", Vector3(0, clearance + hood_h * 0.58, front_z - 0.14), Vector2(0.085, 0.085), _shared_emblem_mat, Vector3(-72, 0, 0), 0.004)
		_add_beveled_pod(root, "RearBumper", Vector3(0, clearance + 0.13, rear_z - 0.01), Vector3(w * 0.84, 0.14, 0.12), _shared_classic_trim_mat, Vector3.ZERO, 0.86, 0.84)
		if not is_traffic:
			_add_beveled_pod(root, "RearDiffuser", Vector3(0, clearance + 0.07, rear_z - 0.03), Vector3(w * 0.68, 0.06, 0.09), _shared_classic_trim_mat, Vector3.ZERO, 0.88, 0.82)
	else:
		front_bumper = _add_beveled_pod(root, "FrontBumper", Vector3(0, clearance + 0.17, front_z + 0.01), Vector3(w * 0.88, 0.22, 0.15), _shared_trim_mat, Vector3.ZERO, 0.86, 0.84)
		if not is_traffic:
			_add_beveled_pod(root, "FrontSplitter", Vector3(0, clearance + 0.07, front_z + 0.06), Vector3(w * 0.86, 0.04, 0.14), _shared_trim_mat, Vector3.ZERO, 0.84, 0.78)
			_add_beveled_pod(root, "RearDiffuser", Vector3(0, clearance + 0.08, rear_z - 0.04), Vector3(w * 0.64, 0.08, 0.10), _shared_interior_mat, Vector3.ZERO, 0.88, 0.82)
		_add_beveled_pod(root, "FrontGrilleBezel", Vector3(0, clearance + hood_h * 0.39, front_z + 0.01), Vector3(w * 0.50, hood_h * 0.32, 0.06), _shared_chrome_mat, Vector3.ZERO, 0.90, 0.88)
		_add_quad_panel(root, "FrontGrille", Vector3(0, clearance + hood_h * 0.39, front_z + 0.045), Vector2(w * 0.44, hood_h * 0.26), _shared_grille_mat, Vector3.ZERO, 0.015)
		_add_quad_panel(root, "EmblemFront", Vector3(0, clearance + hood_h * 0.41, front_z + 0.068), Vector2(0.11, 0.11), _shared_emblem_mat, Vector3.ZERO, 0.006)
		_add_beveled_pod(root, "RearBumper", Vector3(0, clearance + 0.17, rear_z - 0.01), Vector3(w * 0.88, 0.22, 0.15), _shared_trim_mat, Vector3.ZERO, 0.86, 0.84)

	# Sistem Lampu Berreflektor & Bertekstur Optik
	var hl_y := clearance + hood_h * 0.50
	if is_sport_classic:
		# Lampu depan tertanam di spakbor depan dengan penutup kaca miring (faired-in Monroe headlights)
		var c_hl_y := clearance + hood_h * 0.80
		_add_beveled_pod(root, "HeadlightL", Vector3(w * 0.32, c_hl_y, front_z - 0.36), Vector3(0.24, 0.11, 0.16), headlight_mat, Vector3(-16, -8, 0), 0.86, 0.82)
		_add_beveled_pod(root, "HeadlightR", Vector3(-w * 0.32, c_hl_y, front_z - 0.36), Vector3(0.24, 0.11, 0.16), headlight_mat, Vector3(-16, 8, 0), 0.86, 0.82)
		_add_quad_panel(root, "HeadlightCoverL", Vector3(w * 0.32, c_hl_y + 0.03, front_z - 0.30), Vector2(0.26, 0.34), _shared_glass_mat, Vector3(-72, 0, -4), 0.018)
		_add_quad_panel(root, "HeadlightCoverR", Vector3(-w * 0.32, c_hl_y + 0.03, front_z - 0.30), Vector2(0.26, 0.34), _shared_glass_mat, Vector3(-72, 0, 4), 0.018)
	else:
		_add_beveled_pod(root, "HeadlightL", Vector3(w * 0.32, hl_y, front_z - 0.02), Vector3(0.30, 0.13, 0.09), headlight_mat, Vector3(0, -14, 0), 0.86, 0.82)
		_add_beveled_pod(root, "HeadlightR", Vector3(-w * 0.32, hl_y, front_z - 0.02), Vector3(0.30, 0.13, 0.09), headlight_mat, Vector3(0, 14, 0), 0.86, 0.82)

	_add_beveled_pod(root, "TurnFrontL", Vector3(w * 0.42, hl_y - 0.02, front_z - (0.14 if is_sport_classic else 0.06)), Vector3(0.08, 0.06, 0.07), turn_left_mat, Vector3(0, -24, 0), 0.82, 0.82)
	_add_beveled_pod(root, "TurnFrontR", Vector3(-w * 0.42, hl_y - 0.02, front_z - (0.14 if is_sport_classic else 0.06)), Vector3(0.08, 0.06, 0.07), turn_right_mat, Vector3(0, 24, 0), 0.82, 0.82)

	_add_beveled_pod(root, "TaillightL", Vector3(w * 0.30, hl_y + (0.12 if is_sport_classic else 0.06), rear_z + 0.01), Vector3(0.30, 0.11, 0.065), taillight_mat, Vector3(0, 10, 0), 0.88, 0.84)
	_add_beveled_pod(root, "TaillightR", Vector3(-w * 0.30, hl_y + (0.12 if is_sport_classic else 0.06), rear_z + 0.01), Vector3(0.30, 0.11, 0.065), taillight_mat, Vector3(0, -10, 0), 0.88, 0.84)
	_add_beveled_pod(root, "TurnRearL", Vector3(w * 0.42, hl_y + (0.12 if is_sport_classic else 0.06), rear_z + 0.01), Vector3(0.09, 0.09, 0.06), turn_left_mat, Vector3(0, 16, 0), 0.82, 0.82)
	_add_beveled_pod(root, "TurnRearR", Vector3(-w * 0.42, hl_y + (0.12 if is_sport_classic else 0.06), rear_z + 0.01), Vector3(0.09, 0.09, 0.06), turn_right_mat, Vector3(0, -16, 0), 0.82, 0.82)
	_add_beveled_pod(root, "RevLightL", Vector3(w * 0.20, hl_y + (0.04 if is_sport_classic else -0.02), rear_z + 0.01), Vector3(0.11, 0.055, 0.06), reverse_light_mat)
	_add_beveled_pod(root, "RevLightR", Vector3(-w * 0.20, hl_y + (0.04 if is_sport_classic else -0.02), rear_z + 0.01), Vector3(0.11, 0.055, 0.06), reverse_light_mat)

	var spots := _add_headlight_spots(root, w, hl_y, front_z, false)
	for s in spots:
		headlights_spot.append(s)

	return {
		"steer": steer_pivot,
		"seat_pos": seat_origin,
		"door_driver_pivot": door_driver_pivot,
		"door_pass_pivot": door_pass_pivot,
		"trunk_pivot": trunk_pivot,
		"front_bumper": front_bumper,
		"pedal_gas_pivot": pedal_gas_pivot,
		"pedal_brake_pivot": pedal_brake_pivot,
		"shifter_pivot": shifter_pivot,
		"speed_needle_pivot": speed_needle_pivot,
		"rpm_needle_pivot": rpm_needle_pivot,
		"cabin_light": cabin_light,
		"wiper_l": wiper_l,
		"wiper_r": wiper_r,
	}

static func _attach_cluster_needles(cluster_mi: MeshInstance3D, cl_w: float, cl_h: float) -> Dictionary:
	var needle_len := cl_h * 0.34
	var rpm_pivot := Node3D.new()
	rpm_pivot.name = "RpmNeedlePivot"
	rpm_pivot.position = Vector3(-0.28125 * cl_w, 0.0, 0.011)
	rpm_pivot.rotation.z = deg_to_rad(130.0)
	cluster_mi.add_child(rpm_pivot)
	_add_cyl(rpm_pivot, "RpmNeedleHub", Vector3.ZERO, 0.008, 0.008, 0.006, _shared_chrome_mat, Vector3(90, 0, 0), 10)
	_add_box(rpm_pivot, "RpmNeedleBar", Vector3(0.0, needle_len * 0.42, 0.002), Vector3(0.0038, needle_len, 0.003), _shared_needle_mat)

	var speed_pivot := Node3D.new()
	speed_pivot.name = "SpeedNeedlePivot"
	speed_pivot.position = Vector3(0.28125 * cl_w, 0.0, 0.011)
	speed_pivot.rotation.z = deg_to_rad(130.0)
	cluster_mi.add_child(speed_pivot)
	_add_cyl(speed_pivot, "SpeedNeedleHub", Vector3.ZERO, 0.008, 0.008, 0.006, _shared_chrome_mat, Vector3(90, 0, 0), 10)
	_add_box(speed_pivot, "SpeedNeedleBar", Vector3(0.0, needle_len * 0.42, 0.002), Vector3(0.0038, needle_len, 0.003), _shared_needle_mat)

	return {"speed": speed_pivot, "rpm": rpm_pivot}

static func _build_four_wheel_hd_cabin(
	root: Node3D,
	v_type: int,
	spec: Dictionary,
	dash_glow_mat: Material,
	ac_panel_mat: Material
) -> Dictionary:
	var w := float(spec["body_width"])
	var l := float(spec["body_length"])
	var clearance := float(spec["ground_clearance"])
	var hood_h := float(spec["hood_height"])
	var cab_h := float(spec["cabin_height"])
	var cab_l := float(spec["cabin_length"])
	var cab_z := float(spec["cabin_z_offset"])
	var belt_y := clearance + hood_h
	var roof_y := belt_y + cab_h
	var front_z := l * 0.5
	var rear_z := -l * 0.5

	if v_type == NusantaraVehicleSpecs.VehicleType.BUS:
		var bus_floor_y := clearance + 0.24
		var drv_x := -w * 0.26
		var drv_seat_z := front_z - 1.34
		var b_dash_z := front_z - 0.46
		var b_dash_y := belt_y - 0.08

		# Lantai dek penuh, karpet lorong tengah, & sekat kokpit pengemudi depan
		_add_box(root, "InnerBusDeckFloor", Vector3(0.0, bus_floor_y - 0.04, 0.0), Vector3(w * 0.90, 0.07, l * 0.90), _shared_trim_mat)
		_add_box(root, "BusAisleCarpet", Vector3(0.0, bus_floor_y + 0.005, -0.35), Vector3(0.72, 0.015, l * 0.78), _shared_carpet_mat)
		_add_box(root, "InnerBusHeadliner", Vector3(0.0, roof_y - 0.055, 0.0), Vector3(w * 0.84, 0.03, l * 0.88), _shared_headliner_mat)

		# Lampu plafon bus sepanjang kabin (plus OmniLight pengisi kokpit lembut)
		for lzi: int in [-2, 0, 2]:
			_add_box(root, "CabinBusDomeStrip_%d" % (lzi + 2), Vector3(0.0, roof_y - 0.08, float(lzi) * 1.15), Vector3(0.32, 0.025, 0.65), ac_panel_mat)
		var bus_light := OmniLight3D.new()
		bus_light.name = "CabinDomePointLight"
		bus_light.position = Vector3(drv_x + 0.15, roof_y - 0.16, drv_seat_z + 0.25)
		bus_light.light_color = Color(0.92, 0.96, 1.0)
		bus_light.light_energy = 0.0
		bus_light.omni_range = 2.6
		bus_light.shadow_enabled = false
		root.add_child(bus_light)

		# Dashboard Coach Depan + Panel Instrumen + Card Reader / Farebox di pintu masuk
		_add_beveled_pod(root, "DashboardMain", Vector3(drv_x * 0.45, b_dash_y, b_dash_z), Vector3(w * 0.56, 0.26, 0.44), _shared_dash_mat, Vector3.ZERO, 0.94, 0.90)
		_add_beveled_pod(root, "DashboardBrow", Vector3(drv_x, b_dash_y + 0.15, b_dash_z + 0.04), Vector3(0.46, 0.10, 0.28), _shared_dash_mat, Vector3.ZERO, 0.88, 0.84)
		var bus_cluster := _add_quad_panel(root, "SpeedoClusterScreen", Vector3(drv_x, b_dash_y + 0.10, b_dash_z - 0.13), Vector2(0.36, 0.14), dash_glow_mat, Vector3(-14, 180, 0), 0.006)
		var bus_needles := _attach_cluster_needles(bus_cluster, 0.36, 0.14)
		_add_quad_panel(root, "ACPanelScreen", Vector3(drv_x + 0.34, b_dash_y + 0.06, b_dash_z - 0.16), Vector2(0.24, 0.17), ac_panel_mat, Vector3(-14, 180, 0), 0.005)
		_add_beveled_pod(root, "InnerBusSideConsole", Vector3(drv_x - 0.36, bus_floor_y + 0.48, drv_seat_z + 0.15), Vector3(0.16, 0.48, 0.72), _shared_dash_mat, Vector3.ZERO, 0.90, 0.90)

		# Mesin Tap Kartu Penumpang / Farebox di sisi pintu masuk kanan depan
		_add_beveled_pod(root, "BusFareboxBody", Vector3(w * 0.24, bus_floor_y + 0.44, front_z - 0.95), Vector3(0.22, 0.88, 0.26), _shared_trim_mat, Vector3.ZERO, 0.90, 0.92)
		_add_box(root, "BusFareboxScreen", Vector3(w * 0.24, bus_floor_y + 0.90, front_z - 0.95), Vector3(0.16, 0.12, 0.18), ac_panel_mat, Vector3(-24, 0, 0))

		# Tuas Persneling Panjang Coach & Pedal Kaki Besar
		var b_shifter := Node3D.new()
		b_shifter.name = "GearShifterPivot"
		b_shifter.position = Vector3(drv_x + 0.33, bus_floor_y + 0.10, drv_seat_z + 0.28)
		root.add_child(b_shifter)
		_add_beveled_pod(b_shifter, "ShifterBoot", Vector3(0, 0.04, 0), Vector3(0.12, 0.08, 0.12), _shared_interior_mat)
		_add_cyl(b_shifter, "GearShifterShaft", Vector3(0, 0.28, 0), 0.013, 0.015, 0.46, _shared_chrome_mat, Vector3.ZERO, 10)
		_add_beveled_pod(b_shifter, "GearShifterKnob", Vector3(0, 0.52, 0), Vector3(0.052, 0.070, 0.052), _shared_seat_mat)

		var b_gas := Node3D.new()
		b_gas.name = "PedalGasPivot"
		b_gas.position = Vector3(drv_x - 0.09, bus_floor_y + 0.14, b_dash_z - 0.16)
		root.add_child(b_gas)
		_add_box(b_gas, "PedalGas", Vector3(0, -0.06, 0), Vector3(0.065, 0.15, 0.020), _shared_chrome_mat, Vector3(32, 0, 0))

		var b_brk := Node3D.new()
		b_brk.name = "PedalBrakePivot"
		b_brk.position = Vector3(drv_x + 0.06, bus_floor_y + 0.14, b_dash_z - 0.16)
		root.add_child(b_brk)
		_add_box(b_brk, "PedalBrake", Vector3(0, -0.06, 0), Vector3(0.11, 0.11, 0.022), _shared_trim_mat, Vector3(32, 0, 0))

		# Kursi Pengemudi Bus + Partisi Pelindung Belakang Supir
		_build_ergonomic_seat(root, "SeatDriver", Vector3(drv_x, bus_floor_y + 0.10, drv_seat_z), _shared_seat_mat, _shared_dash_mat, false, false, _shared_bus_blue_mat, false)
		_add_box(root, "InnerBusDriverPartition", Vector3(drv_x, bus_floor_y + 0.64, drv_seat_z - 0.42), Vector3(0.76, 1.18, 0.045), _shared_trim_mat)
		_add_quad_panel(root, "InnerBusPartitionGlass", Vector3(drv_x, bus_floor_y + 1.38, drv_seat_z - 0.42), Vector2(0.72, 0.44), _shared_glass_mat, Vector3.ZERO, 0.004)
		_add_cyl(root, "InnerBusDriverPole", Vector3(drv_x + 0.40, (bus_floor_y + roof_y) * 0.5, drv_seat_z - 0.42), 0.022, 0.022, roof_y - bus_floor_y, _shared_chrome_mat, Vector3.ZERO, 10)

		# Kolom & Kemudi Coach Besar bersudut miring khas Bus TransNusantara
		_add_cyl(root, "SteeringColumn", Vector3(drv_x, b_dash_y + 0.02, b_dash_z - 0.22), 0.042, 0.048, 0.46, _shared_dash_mat, Vector3(44, 0, 0), 10)
		var b_steer := Node3D.new()
		b_steer.name = "SteeringWheelPivot"
		b_steer.position = Vector3(drv_x, b_dash_y + 0.18, b_dash_z - 0.38)
		b_steer.rotation_degrees = Vector3(-42, 0, 0)
		root.add_child(b_steer)
		var b_torus_mi := MeshInstance3D.new()
		var b_torus := TorusMesh.new()
		b_torus.inner_radius = 0.185
		b_torus.outer_radius = 0.220
		b_torus_mi.mesh = b_torus
		b_torus_mi.material_override = _shared_seat_mat
		b_torus_mi.rotation_degrees = Vector3(90, 0, 0)
		b_steer.add_child(b_torus_mi)
		_add_box(b_steer, "SteerSpokeH", Vector3(0, 0, 0), Vector3(0.37, 0.036, 0.028), _shared_trim_mat)
		_add_box(b_steer, "SteerSpokeV", Vector3(0, -0.09, 0), Vector3(0.038, 0.18, 0.028), _shared_trim_mat)
		_add_cyl(b_steer, "SteerHub", Vector3(0, 0, 0), 0.060, 0.060, 0.048, _shared_dash_mat, Vector3(90, 0, 0), 12)
		_add_quad_panel(b_steer, "SteerEmblem", Vector3(0, 0, -0.026), Vector2(0.056, 0.056), _shared_emblem_mat, Vector3(0, 180, 0), 0.002)

		# Deretan Kursi Penumpang (5 baris x kiri & kanan) + Rak Bagasi Atas + Tiang & Pegangan Gantung
		for ri: int in range(5):
			var rz: float = 1.75 - float(ri) * 1.16
			_build_ergonomic_seat(root, "SeatBusL_%d" % ri, Vector3(w * 0.30, bus_floor_y + 0.02, rz), _shared_bus_blue_mat, _shared_trim_mat, true, false, _shared_seat_fabric_mat, false)
			_build_ergonomic_seat(root, "SeatBusR_%d" % ri, Vector3(-w * 0.30, bus_floor_y + 0.02, rz), _shared_bus_blue_mat, _shared_trim_mat, true, false, _shared_seat_fabric_mat, false)
			if ri % 2 == 0:
				_add_cyl(root, "InnerBusPoleL_%d" % ri, Vector3(0.38, (bus_floor_y + roof_y) * 0.5, rz + 0.35), 0.018, 0.018, roof_y - bus_floor_y, _shared_chrome_mat, Vector3.ZERO, 8)
				_add_cyl(root, "InnerBusPoleR_%d" % ri, Vector3(-0.38, (bus_floor_y + roof_y) * 0.5, rz + 0.35), 0.018, 0.018, roof_y - bus_floor_y, _shared_chrome_mat, Vector3.ZERO, 8)
			_add_box(root, "InnerBusStrapL_%d" % ri, Vector3(0.34, roof_y - 0.36, rz - 0.15), Vector3(0.03, 0.18, 0.05), _shared_red_stitch_mat)
			_add_box(root, "InnerBusStrapR_%d" % ri, Vector3(-0.34, roof_y - 0.36, rz - 0.15), Vector3(0.03, 0.18, 0.05), _shared_red_stitch_mat)

		for side_s: float in [-1.0, 1.0]:
			_add_cyl(root, "InnerBusRail_%d" % int(side_s), Vector3(side_s * 0.38, roof_y - 0.24, -0.55), 0.016, 0.016, 5.4, _shared_chrome_mat, Vector3(90, 0, 0), 8)
			_add_box(root, "CabinBusRack_%d" % int(side_s), Vector3(side_s * w * 0.34, roof_y - 0.44, -0.65), Vector3(0.34, 0.04, 5.2), _shared_trim_mat)

		return {
			"steer": b_steer,
			"seat_pos": Vector3(drv_x, bus_floor_y + 0.12, drv_seat_z),
			"shifter_pivot": b_shifter,
			"pedal_gas_pivot": b_gas,
			"pedal_brake_pivot": b_brk,
			"speed_needle_pivot": bus_needles["speed"] as Node3D,
			"rpm_needle_pivot": bus_needles["rpm"] as Node3D,
			"cabin_light": bus_light,
		}

	# --- Mobil Roda 4 (SEDAN, MPV, SUV, SPORTS, PICKUP) ---
	var floor_y := clearance + 0.095
	var dash_z := cab_z + cab_l * 0.36
	var dash_y := clearance + hood_h * 0.72
	var roof_front := cab_z + cab_l * 0.28
	var roof_rear := cab_z - cab_l * 0.30
	var roof_center_z := (roof_front + roof_rear) * 0.5

	# Pilih palet material khas sesuai kelas kendaraan
	var seat_mat: Material = _shared_seat_mat
	var seat_insert: Material = _shared_seat_fabric_mat
	var bolster_mat: Material = _shared_dash_mat
	var dash_accent: Material = _shared_chrome_mat
	var is_sport := (v_type == NusantaraVehicleSpecs.VehicleType.SPORTS)

	match v_type:
		NusantaraVehicleSpecs.VehicleType.SEDAN:
			seat_mat = _shared_seat_mat
			seat_insert = _shared_seat_fabric_mat
			bolster_mat = _shared_seat_mat
			dash_accent = _shared_wood_mat
		NusantaraVehicleSpecs.VehicleType.MPV:
			seat_mat = _shared_cream_leather_mat
			seat_insert = _shared_tan_leather_mat
			bolster_mat = _shared_cream_leather_mat
			dash_accent = _shared_wood_mat
		NusantaraVehicleSpecs.VehicleType.SUV:
			seat_mat = _shared_tan_leather_mat
			seat_insert = _shared_seat_mat
			bolster_mat = _shared_seat_mat
			dash_accent = _shared_chrome_mat
		NusantaraVehicleSpecs.VehicleType.SPORTS:
			seat_mat = _shared_classic_leather_mat
			seat_insert = _shared_classic_leather_mat
			bolster_mat = _shared_seat_mat
			dash_accent = _shared_brushed_metal_mat
		NusantaraVehicleSpecs.VehicleType.PICKUP:
			seat_mat = _shared_seat_fabric_mat
			seat_insert = _shared_interior_mat
			bolster_mat = _shared_dash_mat
			dash_accent = _shared_trim_mat

	# Penutup kabin penuh: Lantai karpet beralur, terowongan transmisi, firewall depan, plafon headliner, sun-visor & lampu dome
	_add_box(root, "InnerFloorCarpet", Vector3(0.0, floor_y, cab_z), Vector3(w * 0.84, 0.03, cab_l * 0.92), _shared_trim_mat if v_type == NusantaraVehicleSpecs.VehicleType.SUV or v_type == NusantaraVehicleSpecs.VehicleType.PICKUP else _shared_carpet_mat)
	_add_beveled_pod(root, "InnerTransTunnel", Vector3(0.0, floor_y + 0.055, cab_z + 0.06), Vector3(0.28, 0.11, cab_l * 0.82), _shared_carpet_mat, Vector3.ZERO, 0.78, 0.85)
	_add_box(root, "InnerFirewall", Vector3(0.0, floor_y + 0.28, dash_z + 0.21), Vector3(w * 0.82, 0.56, 0.05), _shared_interior_mat)
	_add_box(root, "CabinHeadliner", Vector3(0.0, roof_y - 0.045, roof_center_z), Vector3(w * 0.74, 0.025, absf(roof_front - roof_rear) * 0.94), _shared_headliner_mat)
	_add_box(root, "CabinSunVisorL", Vector3(-w * 0.21, roof_y - 0.085, roof_front - 0.05), Vector3(0.32, 0.022, 0.14), _shared_headliner_mat, Vector3(-16, 0, 0))
	_add_box(root, "CabinSunVisorR", Vector3(w * 0.21, roof_y - 0.085, roof_front - 0.05), Vector3(0.32, 0.022, 0.14), _shared_headliner_mat, Vector3(-16, 0, 0))
	_add_box(root, "CabinDomeFixture", Vector3(0.0, roof_y - 0.062, cab_z + 0.08), Vector3(0.16, 0.020, 0.10), _shared_chrome_mat if is_sport else _shared_headliner_mat)
	_add_box(root, "CabinDomeGlow", Vector3(0.0, roof_y - 0.072, cab_z + 0.08), Vector3(0.11, 0.008, 0.065), ac_panel_mat)

	var cab_light := OmniLight3D.new()
	cab_light.name = "CabinDomePointLight"
	cab_light.position = Vector3(0.0, roof_y - 0.14, cab_z + 0.04)
	cab_light.light_color = Color(1.0, 0.90, 0.74) if is_sport else Color(1.0, 0.94, 0.86)
	cab_light.light_energy = 0.0
	cab_light.omni_range = 1.9
	cab_light.shadow_enabled = false
	root.add_child(cab_light)

	for side_p: float in [-1.0, 1.0]:
		_add_box(root, "InnerAPillarTrim_%d" % int(side_p), Vector3(side_p * w * 0.365, belt_y + cab_h * 0.48, (cab_z + cab_l * 0.50 + roof_front) * 0.5 - 0.02), Vector3(0.036 if is_sport else 0.045, cab_h * 1.12, 0.048 if is_sport else 0.055), _shared_classic_leather_mat if is_sport else _shared_headliner_mat, Vector3(-44 if is_sport else -34, 0, side_p * 12))
		_add_box(root, "InnerBPillarTrim_%d" % int(side_p), Vector3(side_p * w * 0.405, belt_y + cab_h * 0.46, cab_z - cab_l * 0.14), Vector3(0.055, cab_h * 0.96, 0.11), _shared_classic_leather_mat if is_sport else _shared_dash_mat)
		_add_beveled_pod(root, "CabinGrabHandle_%d" % int(side_p), Vector3(side_p * w * 0.34, roof_y - 0.09, cab_z + 0.05), Vector3(0.024, 0.026, 0.18), _shared_chrome_mat if is_sport else _shared_trim_mat)

	# Dashboard utama + Lis aksen tematik + Klaster & Jarum 3D + Konsol/Radio + Ventilasi
	var dash_shell_mat: Material = _shared_classic_leather_mat if is_sport else _shared_dash_mat
	var sp_dash_y := dash_y + (0.04 if is_sport else 0.0)
	_add_beveled_pod(root, "DashboardMain", Vector3(0, sp_dash_y, dash_z), Vector3(w * 0.80, 0.21 if is_sport else 0.23, 0.36 if is_sport else 0.38), dash_shell_mat, Vector3.ZERO, 0.94, 0.90)
	_add_box(root, "DashAccentStrip", Vector3(w * 0.06, sp_dash_y + 0.015, dash_z - 0.182), Vector3(w * 0.62, 0.048 if is_sport else 0.036, 0.018), dash_accent)
	_add_beveled_pod(root, "DashboardBrow", Vector3(-w * 0.22, sp_dash_y + 0.135, dash_z + 0.03), Vector3(0.42, 0.085, 0.26), dash_shell_mat, Vector3.ZERO, 0.88, 0.84)
	var cluster_mi := _add_quad_panel(root, "SpeedoClusterScreen", Vector3(-w * 0.22, sp_dash_y + 0.082, dash_z - 0.120), Vector2(0.32, 0.12), dash_glow_mat, Vector3(-10, 180, 0), 0.006)
	var needles := _attach_cluster_needles(cluster_mi, 0.32, 0.12)

	var ac_yaw := 174.0 if is_sport else 180.0
	var ac_pos := Vector3(0.0, sp_dash_y + 0.040, dash_z - 0.182)
	_add_quad_panel(root, "ACPanelScreen", ac_pos, Vector2(0.24, 0.17), ac_panel_mat, Vector3(-14, ac_yaw, 0), 0.005)
	_add_box(root, "SideVentL", Vector3(-w * 0.35, sp_dash_y + 0.055, dash_z - 0.165), Vector3(0.11, 0.06, 0.03), _shared_chrome_mat if is_sport else _shared_trim_mat)
	_add_box(root, "SideVentR", Vector3(w * 0.35, sp_dash_y + 0.055, dash_z - 0.165), Vector3(0.11, 0.06, 0.03), _shared_chrome_mat if is_sport else _shared_trim_mat)

	# Detail khusus dasbor tiap tipe kendaraan
	match v_type:
		NusantaraVehicleSpecs.VehicleType.SUV:
			_add_cyl(root, "DashGrabBarMain", Vector3(w * 0.22, sp_dash_y + 0.04, dash_z - 0.22), 0.016, 0.016, 0.34, _shared_chrome_mat, Vector3(0, 0, 90), 10)
			_add_box(root, "DashGrabMountL", Vector3(w * 0.06, sp_dash_y + 0.04, dash_z - 0.19), Vector3(0.03, 0.03, 0.07), _shared_trim_mat)
			_add_box(root, "DashGrabMountR", Vector3(w * 0.38, sp_dash_y + 0.04, dash_z - 0.19), Vector3(0.03, 0.03, 0.07), _shared_trim_mat)
			_add_beveled_pod(root, "InnerPitchPod", Vector3(0.0, sp_dash_y + 0.13, dash_z - 0.08), Vector3(0.16, 0.055, 0.10), _shared_dash_mat)
			_add_quad_panel(root, "InnerPitchScreen", Vector3(0.0, sp_dash_y + 0.13, dash_z - 0.132), Vector2(0.13, 0.04), ac_panel_mat, Vector3(-12, 180, 0), 0.002)
		NusantaraVehicleSpecs.VehicleType.SPORTS:
			# Panel brushed metal sarung dasbor + 2 dial klasik tambahan di konsol + laci berbingkai krom
			_add_beveled_pod(root, "InnerClassicFasciaPlate", Vector3(-w * 0.08, sp_dash_y + 0.055, dash_z - 0.168), Vector3(w * 0.56, 0.12, 0.025), _shared_brushed_metal_mat, Vector3.ZERO, 0.96, 0.94)
			_add_beveled_pod(root, "DashGloveboxDoor", Vector3(w * 0.22, sp_dash_y - 0.01, dash_z - 0.175), Vector3(0.36, 0.11, 0.028), _shared_classic_leather_mat)
			_add_box(root, "DashGloveboxLatch", Vector3(w * 0.22, sp_dash_y + 0.025, dash_z - 0.192), Vector3(0.055, 0.016, 0.014), _shared_chrome_mat)
			_add_cyl(root, "InnerAuxGaugeBezelL", Vector3(-w * 0.06, sp_dash_y + 0.115, dash_z - 0.132), 0.026, 0.026, 0.018, _shared_chrome_mat, Vector3(90, 0, 0), 12)
			_add_cyl(root, "InnerAuxGaugeBezelR", Vector3(w * 0.01, sp_dash_y + 0.115, dash_z - 0.132), 0.026, 0.026, 0.018, _shared_chrome_mat, Vector3(90, 0, 0), 12)
		NusantaraVehicleSpecs.VehicleType.PICKUP:
			_add_box(root, "DashUtilityTray", Vector3(w * 0.21, sp_dash_y + 0.122, dash_z - 0.06), Vector3(0.38, 0.022, 0.16), _shared_trim_mat)
			_add_beveled_pod(root, "DashGloveboxDoor", Vector3(w * 0.22, sp_dash_y - 0.045, dash_z - 0.185), Vector3(0.36, 0.11, 0.03), _shared_interior_mat)

	# Konsol tengah, pelat brushed metal / kayu, cup holder, armrest & gated shifter klasik
	var console_mat: Material = _shared_classic_leather_mat if is_sport else _shared_dash_mat
	_add_beveled_pod(root, "CenterConsole", Vector3(0.0, clearance + 0.18, cab_z + 0.04), Vector3(0.24, 0.22, 0.78), console_mat, Vector3.ZERO, 0.90, 0.90)
	if is_sport:
		_add_box(root, "CenterConsoleMetalPlate", Vector3(0.0, clearance + 0.295, cab_z + 0.14), Vector3(0.20, 0.012, 0.42), _shared_brushed_metal_mat)
		_add_box(root, "InnerGatedShiftPlate", Vector3(0.0, clearance + 0.304, cab_z + 0.18), Vector3(0.11, 0.012, 0.13), _shared_chrome_mat)
		for gi: int in [-1, 0, 1]:
			_add_box(root, "InnerGateSlot_%d" % (gi + 1), Vector3(float(gi) * 0.028, clearance + 0.312, cab_z + 0.18), Vector3(0.008, 0.006, 0.09), _shared_interior_mat)
	elif v_type == NusantaraVehicleSpecs.VehicleType.SEDAN or v_type == NusantaraVehicleSpecs.VehicleType.MPV:
		_add_box(root, "CenterConsoleWoodPanel", Vector3(0.0, clearance + 0.312, cab_z + 0.14), Vector3(0.19, 0.010, 0.32), _shared_wood_mat)
	_add_cyl(root, "CupHolderL", Vector3(-0.046, clearance + 0.304, cab_z - 0.02), 0.036, 0.032, 0.025, _shared_chrome_mat if is_sport else _shared_trim_mat, Vector3.ZERO, 12)
	_add_cyl(root, "CupHolderR", Vector3(0.046, clearance + 0.304, cab_z - 0.02), 0.036, 0.032, 0.025, _shared_chrome_mat if is_sport else _shared_trim_mat, Vector3.ZERO, 12)
	_add_beveled_pod(root, "CenterArmrest", Vector3(0.0, clearance + 0.31, cab_z - 0.18), Vector3(0.21, 0.07, 0.30), seat_mat, Vector3.ZERO, 0.90, 0.86)
	if v_type == NusantaraVehicleSpecs.VehicleType.SUV:
		_add_cyl(root, "Inner4x4Selector", Vector3(-0.055, clearance + 0.318, cab_z + 0.10), 0.026, 0.028, 0.024, _shared_chrome_mat, Vector3.ZERO, 12)
	elif v_type == NusantaraVehicleSpecs.VehicleType.PICKUP:
		_add_cyl(root, "InnerTransferLever", Vector3(0.055, clearance + 0.36, cab_z + 0.12), 0.010, 0.010, 0.13, _shared_chrome_mat, Vector3(-12, 0, 0), 8)
		_add_beveled_pod(root, "InnerTransferKnob", Vector3(0.055, clearance + 0.43, cab_z + 0.105), Vector3(0.034, 0.038, 0.034), _shared_trim_mat)

	var shifter_pivot := Node3D.new()
	shifter_pivot.name = "GearShifterPivot"
	shifter_pivot.position = Vector3(0.0, clearance + 0.28, cab_z + 0.18)
	root.add_child(shifter_pivot)
	_add_beveled_pod(shifter_pivot, "ShifterBoot", Vector3(0, 0.02, 0), Vector3(0.085, 0.04, 0.10), _shared_chrome_mat if is_sport else _shared_interior_mat, Vector3.ZERO, 0.65, 0.75)
	_add_cyl(shifter_pivot, "GearShifterShaft", Vector3(0, 0.095 if is_sport else 0.08, 0), 0.009 if is_sport else 0.011, 0.009 if is_sport else 0.011, 0.15 if is_sport else (0.13 if v_type == NusantaraVehicleSpecs.VehicleType.PICKUP else 0.10), _shared_chrome_mat, Vector3.ZERO, 10)
	_add_beveled_pod(shifter_pivot, "GearShifterKnob", Vector3(0, 0.18 if is_sport else (0.15 if v_type == NusantaraVehicleSpecs.VehicleType.PICKUP else 0.135), 0), Vector3(0.040, 0.048, 0.042), _shared_classic_leather_mat if is_sport else seat_mat, Vector3.ZERO, 0.78, 0.80)

	# Pedal gas, rem, & kopling sport berbahan brushed metal
	var pedal_gas_pivot := Node3D.new()
	pedal_gas_pivot.name = "PedalGasPivot"
	pedal_gas_pivot.position = Vector3(-w * 0.27, clearance + 0.20, dash_z - 0.04)
	root.add_child(pedal_gas_pivot)
	_add_box(pedal_gas_pivot, "PedalGas", Vector3(0, -0.06, 0), Vector3(0.055, 0.12, 0.018), _shared_brushed_metal_mat if is_sport else _shared_chrome_mat, Vector3(28, 0, 0))

	var pedal_brake_pivot := Node3D.new()
	pedal_brake_pivot.name = "PedalBrakePivot"
	pedal_brake_pivot.position = Vector3(-w * 0.17, clearance + 0.21, dash_z - 0.04)
	root.add_child(pedal_brake_pivot)
	_add_box(pedal_brake_pivot, "PedalBrake", Vector3(0, -0.06, 0), Vector3(0.095, 0.085, 0.020), _shared_brushed_metal_mat if is_sport else _shared_trim_mat, Vector3(28, 0, 0))
	if is_sport:
		_add_box(root, "PedalClutchSport", Vector3(-w * 0.10, clearance + 0.15, dash_z - 0.05), Vector3(0.058, 0.085, 0.020), _shared_brushed_metal_mat, Vector3(28, 0, 0))
	_add_box(root, "Footrest", Vector3(-w * 0.34, clearance + 0.14, dash_z - 0.05), Vector3(0.07, 0.14, 0.02), _shared_brushed_metal_mat if is_sport else _shared_chrome_mat, Vector3(32, 0, 0))

	# Jok pengemudi & penumpang + baris belakang per kelas
	var h_slot_mat: Material = _shared_brushed_metal_mat if is_sport else _shared_red_stitch_mat
	_build_ergonomic_seat(root, "SeatDriver", Vector3(-w * 0.22, clearance + 0.09, cab_z - 0.06), seat_mat, bolster_mat, false, false, seat_insert, is_sport, h_slot_mat)
	_build_ergonomic_seat(root, "SeatPassenger", Vector3(w * 0.22, clearance + 0.09, cab_z - 0.06), seat_mat, bolster_mat, false, false, seat_insert, is_sport, h_slot_mat)
	match v_type:
		NusantaraVehicleSpecs.VehicleType.SEDAN:
			_build_ergonomic_seat(root, "SeatRearL", Vector3(w * 0.22, clearance + 0.10, cab_z - 0.72), seat_mat, bolster_mat, true, false, seat_insert, false)
			_build_ergonomic_seat(root, "SeatRearR", Vector3(-w * 0.22, clearance + 0.10, cab_z - 0.72), seat_mat, bolster_mat, true, false, seat_insert, false)
			_add_box(root, "InnerRearParcelShelf", Vector3(0.0, belt_y - 0.03, cab_z - cab_l * 0.44), Vector3(w * 0.78, 0.03, 0.28), _shared_carpet_mat)
		NusantaraVehicleSpecs.VehicleType.MPV:
			_build_ergonomic_seat(root, "SeatMidL", Vector3(w * 0.24, clearance + 0.10, cab_z - 0.62), seat_mat, bolster_mat, true, false, seat_insert, false)
			_build_ergonomic_seat(root, "SeatMidR", Vector3(-w * 0.24, clearance + 0.10, cab_z - 0.62), seat_mat, bolster_mat, true, false, seat_insert, false)
			_build_ergonomic_seat(root, "SeatRear3L", Vector3(w * 0.21, clearance + 0.12, cab_z - 1.16), seat_mat, bolster_mat, true, false, seat_insert, false)
			_build_ergonomic_seat(root, "SeatRear3R", Vector3(-w * 0.21, clearance + 0.12, cab_z - 1.16), seat_mat, bolster_mat, true, false, seat_insert, false)
			_add_beveled_pod(root, "CabinRearACBlower", Vector3(0.0, roof_y - 0.08, cab_z - 0.36), Vector3(0.46, 0.045, 0.24), _shared_headliner_mat)
		NusantaraVehicleSpecs.VehicleType.SUV:
			_build_ergonomic_seat(root, "SeatRearL", Vector3(w * 0.23, clearance + 0.10, cab_z - 0.72), seat_mat, bolster_mat, true, false, seat_insert, false)
			_build_ergonomic_seat(root, "SeatRearR", Vector3(-w * 0.23, clearance + 0.10, cab_z - 0.72), seat_mat, bolster_mat, true, false, seat_insert, false)
			_add_box(root, "InnerCargoFloor", Vector3(0.0, floor_y + 0.04, cab_z - 1.16), Vector3(w * 0.80, 0.04, 0.62), _shared_trim_mat)
		NusantaraVehicleSpecs.VehicleType.SPORTS:
			_add_box(root, "InnerRearFirewallPanel", Vector3(0.0, belt_y - 0.02, cab_z - cab_l * 0.44), Vector3(w * 0.80, 0.42, 0.08), _shared_classic_leather_mat)
			_add_box(root, "InnerRearFirewallTrim", Vector3(0.0, belt_y + 0.16, cab_z - cab_l * 0.41), Vector3(w * 0.72, 0.032, 0.025), _shared_brushed_metal_mat)
		NusantaraVehicleSpecs.VehicleType.PICKUP:
			var bulk_z := cab_z - cab_l * 0.48
			var lower_y := clearance + hood_h * 0.5
			_add_box(root, "InnerRearCabBulkhead", Vector3(0.0, lower_y + 0.05, bulk_z), Vector3(w * 0.84, hood_h * 0.76, 0.08), _shared_dash_mat)
			_add_quad_panel(root, "InnerRearCabGlass", Vector3(0.0, belt_y + cab_h * 0.42, bulk_z), Vector2(w * 0.64, cab_h * 0.64), _shared_glass_mat, Vector3(0, 180, 0), 0.005)

	# Kolom kemudi & setir custom: Setir Klasik 3-Palang Krom Berlubang (Pegassi Monroe GT) vs Setir Klasik Modern
	_add_cyl(root, "SteeringColumn", Vector3(-w * 0.22, sp_dash_y + 0.08, dash_z - 0.13), 0.034, 0.040, 0.18, _shared_chrome_mat if is_sport else _shared_dash_mat, Vector3(68, 0, 0), 10)
	var steer_pivot := Node3D.new()
	steer_pivot.name = "SteeringWheelPivot"
	steer_pivot.position = Vector3(-w * 0.22, sp_dash_y + 0.12, dash_z - 0.21)
	steer_pivot.rotation_degrees = Vector3(-22, 0, 0)
	root.add_child(steer_pivot)

	if is_sport:
		var sp_torus_mi := MeshInstance3D.new()
		var sp_torus := TorusMesh.new()
		sp_torus.inner_radius = 0.146
		sp_torus.outer_radius = 0.168
		sp_torus_mi.mesh = sp_torus
		sp_torus_mi.material_override = _shared_classic_leather_mat
		sp_torus_mi.rotation_degrees = Vector3(90, 0, 0)
		steer_pivot.add_child(sp_torus_mi)
		_add_box(steer_pivot, "SteerSpokeL", Vector3(-0.072, 0.008, 0.006), Vector3(0.14, 0.028, 0.014), _shared_chrome_mat, Vector3(0, 0, -6))
		_add_box(steer_pivot, "SteerSpokeR", Vector3(0.072, 0.008, 0.006), Vector3(0.14, 0.028, 0.014), _shared_chrome_mat, Vector3(0, 0, 6))
		_add_box(steer_pivot, "SteerSpokeV", Vector3(0, -0.075, 0.006), Vector3(0.030, 0.14, 0.014), _shared_chrome_mat)
		_add_cyl(steer_pivot, "SteerHornRing", Vector3(0, 0, -0.010), 0.058, 0.058, 0.014, _shared_chrome_mat, Vector3(90, 0, 0), 14)
	else:
		var wheel_torus := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.135
		torus.outer_radius = 0.170
		wheel_torus.mesh = torus
		wheel_torus.material_override = seat_mat
		wheel_torus.rotation_degrees = Vector3(90, 0, 0)
		steer_pivot.add_child(wheel_torus)
		_add_box(steer_pivot, "SteerSpokeH", Vector3(0, 0, 0), Vector3(0.28, 0.034, 0.026), _shared_chrome_mat)
		_add_box(steer_pivot, "SteerSpokeV", Vector3(0, -0.07, 0), Vector3(0.036, 0.14, 0.026), _shared_chrome_mat)

	_add_cyl(steer_pivot, "SteerHub", Vector3(0, 0, 0), 0.048 if is_sport else 0.052, 0.048 if is_sport else 0.052, 0.042, _shared_dash_mat, Vector3(90, 0, 0), 12)
	_add_quad_panel(steer_pivot, "SteerEmblem", Vector3(0, 0, -0.024), Vector2(0.044, 0.044), _shared_emblem_mat, Vector3(0, 180, 0), 0.002)

	return {
		"steer": steer_pivot,
		"seat_pos": Vector3(-w * 0.22, clearance + 0.15, cab_z - 0.06),
		"shifter_pivot": shifter_pivot,
		"pedal_gas_pivot": pedal_gas_pivot,
		"pedal_brake_pivot": pedal_brake_pivot,
		"speed_needle_pivot": needles["speed"] as Node3D,
		"rpm_needle_pivot": needles["rpm"] as Node3D,
		"cabin_light": cab_light,
	}

static func _build_motorcycle_meshes(
	body: VehicleBody3D,
	root: Node3D,
	spec: Dictionary,
	paint_mat: Material,
	dash_glow_mat: Material,
	headlight_mat: Material,
	taillight_mat: Material,
	turn_left_mat: Material,
	turn_right_mat: Material,
	headlights_spot: Array[SpotLight3D]
) -> Dictionary:
	var clearance := float(spec["ground_clearance"])
	_add_collider_box(body, "MotoCol", Vector3(0, clearance + 0.36, 0), Vector3(0.46, 0.68, 1.85))

	# Tangki & Fairing Sport Terpahat SurfaceTool
	var tank_secs := [
		{"z": -0.05, "y_bot": clearance + 0.42, "y_low": clearance + 0.48, "y_mid": clearance + 0.56, "y_top": clearance + 0.64, "w_bot": 0.24, "w_low": 0.30, "w_mid": 0.32, "w_top": 0.22, "crown": 0.03},
		{"z": 0.24, "y_bot": clearance + 0.42, "y_low": clearance + 0.50, "y_mid": clearance + 0.60, "y_top": clearance + 0.70, "w_bot": 0.28, "w_low": 0.38, "w_mid": 0.42, "w_top": 0.28, "crown": 0.04},
		{"z": 0.64, "y_bot": clearance + 0.46, "y_low": clearance + 0.52, "y_mid": clearance + 0.60, "y_top": clearance + 0.68, "w_bot": 0.22, "w_low": 0.32, "w_mid": 0.34, "w_top": 0.24, "crown": 0.03},
		{"z": 0.80, "y_bot": clearance + 0.48, "y_low": clearance + 0.52, "y_mid": clearance + 0.56, "y_top": clearance + 0.60, "w_bot": 0.14, "w_low": 0.18, "w_mid": 0.20, "w_top": 0.14, "crown": 0.02},
	]
	_add_sculpted_profile_loft(root, "FuelTankSculpt", tank_secs, paint_mat)
	_add_beveled_pod(root, "ShroudL", Vector3(0.18, clearance + 0.48, 0.44), Vector3(0.06, 0.22, 0.34), paint_mat, Vector3(14, -10, 0), 0.75, 0.80)
	_add_beveled_pod(root, "ShroudR", Vector3(-0.18, clearance + 0.48, 0.44), Vector3(0.06, 0.22, 0.34), paint_mat, Vector3(14, 10, 0), 0.75, 0.80)
	_add_beveled_pod(root, "BellyPan", Vector3(0, clearance + 0.14, 0.22), Vector3(0.24, 0.12, 0.56), _shared_trim_mat, Vector3(-10, 0, 0), 0.76, 0.82)

	_add_cyl(root, "EngineBlock", Vector3(0, clearance + 0.26, 0.08), 0.15, 0.15, 0.38, _shared_chrome_mat, Vector3(0, 0, 90), 14)
	_add_box(root, "Frame", Vector3(0, clearance + 0.34, -0.05), Vector3(0.22, 0.18, 1.08), _shared_trim_mat)
	_add_box(root, "SwingarmL", Vector3(0.11, clearance + 0.12, -0.45), Vector3(0.04, 0.07, 0.56), _shared_chrome_mat)
	_add_box(root, "SwingarmR", Vector3(-0.11, clearance + 0.12, -0.45), Vector3(0.04, 0.07, 0.56), _shared_chrome_mat)
	_add_quad_panel(root, "Windscreen", Vector3(0, clearance + 0.82, 0.64), Vector2(0.26, 0.24), _shared_glass_mat, Vector3(-34, 0, 0), 0.03)
	_add_quad_panel(root, "CockpitLCD", Vector3(0, clearance + 0.78, 0.51), Vector2(0.16, 0.085), dash_glow_mat, Vector3(-38, 180, 0), 0.004)

	var seat_mi := MeshInstance3D.new()
	var seat_cap := CapsuleMesh.new()
	seat_cap.radius = 0.145
	seat_cap.height = 0.66
	seat_mi.mesh = seat_cap
	seat_mi.material_override = _shared_seat_mat
	seat_mi.position = Vector3(0, clearance + 0.46, -0.26)
	seat_mi.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(seat_mi)

	_add_cyl(root, "FrontForkL", Vector3(0.11, clearance + 0.38, 0.66), 0.028, 0.028, 0.62, _shared_chrome_mat, Vector3(-18, 0, 0), 10)
	_add_cyl(root, "FrontForkR", Vector3(-0.11, clearance + 0.38, 0.66), 0.028, 0.028, 0.62, _shared_chrome_mat, Vector3(-18, 0, 0), 10)
	_add_cyl(root, "ExhaustMuffler", Vector3(-0.18, clearance + 0.16, -0.46), 0.055, 0.045, 0.72, _shared_chrome_mat, Vector3(84, 0, 0), 12)

	_add_beveled_pod(root, "TailCowl", Vector3(0, clearance + 0.52, -0.66), Vector3(0.24, 0.15, 0.38), paint_mat, Vector3(12, 0, 0), 0.78, 0.82)
	var f_fender := _add_beveled_pod(root, "FrontFender", Vector3(0, clearance + 0.34, 0.72), Vector3(0.16, 0.05, 0.38), paint_mat, Vector3(-12, 0, 0), 0.82, 0.82)
	_add_box(root, "RearFender", Vector3(0, clearance + 0.38, -0.82), Vector3(0.16, 0.16, 0.20), _shared_trim_mat, Vector3(24, 0, 0))
	_add_quad_panel(root, "PlateRear", Vector3(0, clearance + 0.34, -0.945), Vector2(0.22, 0.12), _shared_plate_mat, Vector3(0, 180, 0), 0.008)
	_add_beveled_pod(root, "Headlight", Vector3(0, clearance + 0.64, 0.78), Vector3(0.19, 0.12, 0.08), headlight_mat, Vector3.ZERO, 0.82, 0.82)
	_add_beveled_pod(root, "Taillight", Vector3(0, clearance + 0.52, -0.86), Vector3(0.16, 0.08, 0.06), taillight_mat)
	_add_box(root, "TurnFrontL", Vector3(0.16, clearance + 0.64, 0.72), Vector3(0.06, 0.04, 0.05), turn_left_mat)
	_add_box(root, "TurnFrontR", Vector3(-0.16, clearance + 0.64, 0.72), Vector3(0.06, 0.04, 0.05), turn_right_mat)
	_add_box(root, "TurnRearL", Vector3(0.14, clearance + 0.48, -0.85), Vector3(0.06, 0.04, 0.05), turn_left_mat)
	_add_box(root, "TurnRearR", Vector3(-0.14, clearance + 0.48, -0.85), Vector3(0.06, 0.04, 0.05), turn_right_mat)

	var handle_pivot := Node3D.new()
	handle_pivot.name = "HandlebarPivot"
	handle_pivot.position = Vector3(0, clearance + 0.76, 0.46)
	root.add_child(handle_pivot)
	_add_cyl(handle_pivot, "Handlebar", Vector3(0, 0, 0), 0.022, 0.022, 0.68, _shared_chrome_mat, Vector3(0, 0, 90), 10)
	_add_cyl(handle_pivot, "GripL", Vector3(0.32, 0, 0), 0.030, 0.030, 0.13, _shared_trim_mat, Vector3(0, 0, 90), 10)
	_add_cyl(handle_pivot, "GripR", Vector3(-0.32, 0, 0), 0.030, 0.030, 0.13, _shared_trim_mat, Vector3(0, 0, 90), 10)
	_add_box(handle_pivot, "BrakeLeverL", Vector3(0.28, -0.01, 0.05), Vector3(0.12, 0.012, 0.016), _shared_chrome_mat, Vector3(0, -14, 0))
	_add_box(handle_pivot, "BrakeLeverR", Vector3(-0.28, -0.01, 0.05), Vector3(0.12, 0.012, 0.016), _shared_chrome_mat, Vector3(0, 14, 0))
	_add_beveled_pod(handle_pivot, "MirrorL", Vector3(0.30, 0.12, 0.04), Vector3(0.11, 0.07, 0.04), _shared_trim_mat)
	_add_box(handle_pivot, "MirrorFaceL", Vector3(0.30, 0.12, 0.018), Vector3(0.09, 0.05, 0.008), _shared_mirror_mat)
	_add_beveled_pod(handle_pivot, "MirrorR", Vector3(-0.30, 0.12, 0.04), Vector3(0.11, 0.07, 0.04), _shared_trim_mat)
	_add_box(handle_pivot, "MirrorFaceR", Vector3(-0.30, 0.12, 0.018), Vector3(0.09, 0.05, 0.008), _shared_mirror_mat)

	var spots := _add_headlight_spots(root, 0.4, clearance + 0.64, 0.76, true)
	for s in spots:
		headlights_spot.append(s)

	return {"steer": handle_pivot, "seat_pos": Vector3(0, clearance + 0.14, -0.22), "front_bumper": f_fender}

static func _get_or_build_tire_mesh(r: float, w_width: float, high_detail: bool) -> ArrayMesh:
	var key := "tire_%.3f_%.3f_%s" % [r, w_width, "hd" if high_detail else "tr"]
	if _wheel_mesh_cache.has(key):
		return _wheel_mesh_cache[key] as ArrayMesh

	# Profil ban radial melingkar (sidewall membulat + mahkota tapak) dengan UV wrap melingkar
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28 if high_detail else 16
	var hw := w_width * 0.5
	var r_bead := r * 0.65
	var r_sh := r * 0.94
	var r_tread := r * 1.00
	var prof := [
		Vector2(-hw * 0.88, r_bead),
		Vector2(-hw * 1.02, r_sh),
		Vector2(-hw * 0.80, r_tread),
		Vector2(hw * 0.80, r_tread),
		Vector2(hw * 1.02, r_sh),
		Vector2(hw * 0.88, r_bead),
	]
	var p_cnt := prof.size()
	for si in range(segs):
		var a0 := (float(si) / float(segs)) * TAU
		var a1 := (float(si + 1) / float(segs)) * TAU
		var v0 := float(si) / float(segs) * 4.0
		var v1 := float(si + 1) / float(segs) * 4.0
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		for pi in range(p_cnt - 1):
			var pt0: Vector2 = prof[pi]
			var pt1: Vector2 = prof[pi + 1]
			var u0 := float(pi) / float(p_cnt - 1)
			var u1 := float(pi + 1) / float(p_cnt - 1)
			var q00 := Vector3(pt0.x, c0 * pt0.y, s0 * pt0.y)
			var q10 := Vector3(pt1.x, c0 * pt1.y, s0 * pt1.y)
			var q01 := Vector3(pt0.x, c1 * pt0.y, s1 * pt0.y)
			var q11 := Vector3(pt1.x, c1 * pt1.y, s1 * pt1.y)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(q00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(q10)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(q01)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(q10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(q11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(q01)

	st.generate_normals()
	var mesh := st.commit()
	_wheel_mesh_cache[key] = mesh
	return mesh

static func _append_box_to_st(st: SurfaceTool, center: Vector3, sz: Vector3, basis: Basis) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var p := [
		center + basis * Vector3(-hx, -hy, hz),
		center + basis * Vector3(hx, -hy, hz),
		center + basis * Vector3(hx, hy, hz),
		center + basis * Vector3(-hx, hy, hz),
		center + basis * Vector3(-hx, -hy, -hz),
		center + basis * Vector3(hx, -hy, -hz),
		center + basis * Vector3(hx, hy, -hz),
		center + basis * Vector3(-hx, hy, -hz),
	]
	var faces := [
		[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7],
		[1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0],
	]
	for f: Array in faces:
		st.set_uv(Vector2(0, 1)); st.add_vertex(p[int(f[0])])
		st.set_uv(Vector2(0, 0)); st.add_vertex(p[int(f[3])])
		st.set_uv(Vector2(1, 0)); st.add_vertex(p[int(f[2])])
		st.set_uv(Vector2(0, 1)); st.add_vertex(p[int(f[0])])
		st.set_uv(Vector2(1, 0)); st.add_vertex(p[int(f[2])])
		st.set_uv(Vector2(1, 1)); st.add_vertex(p[int(f[1])])

static func _get_or_build_rim_mesh(r: float, w_width: float, high_detail: bool, rim_style: String = "modern") -> ArrayMesh:
	var key := "rim_%.3f_%.3f_%s_%s" % [r, w_width, "hd" if high_detail else "tr", rim_style]
	if _wheel_mesh_cache.has(key):
		return _wheel_mesh_cache[key] as ArrayMesh

	# Velg Deep-Dish 5-Spoke Klasik (Pegassi Monroe GT) vs 5-Y Split-Spoke Alloy Modern
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var is_classic := (rim_style == "classic_5spoke")
	var rim_r_out := r * (0.69 if is_classic else 0.67)
	var rim_r_in := r * (0.58 if is_classic else 0.60)
	var hw := w_width * (0.48 if is_classic else 0.45)
	var segs := 24 if high_detail else 12
	for si in range(segs):
		var a0 := (float(si) / float(segs)) * TAU
		var a1 := (float(si + 1) / float(segs)) * TAU
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		# Barrel dalam + bibir luar
		for x_pair: Array in [[-hw, hw]]:
			var x0 := float(x_pair[0])
			var x1 := float(x_pair[1])
			st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x0, c0 * rim_r_out, s0 * rim_r_out))
			st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x1, c0 * rim_r_out, s0 * rim_r_out))
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x0, c1 * rim_r_out, s1 * rim_r_out))
			st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x1, c0 * rim_r_out, s0 * rim_r_out))
			st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x1, c1 * rim_r_out, s1 * rim_r_out))
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x0, c1 * rim_r_out, s1 * rim_r_out))
			# Cincin sisi luar (+X menghadap +X, -X menghadap -X)
			st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x1, c0 * rim_r_in, s0 * rim_r_in))
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x1, c1 * rim_r_in, s1 * rim_r_in))
			st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x1, c0 * rim_r_out, s0 * rim_r_out))
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x1, c1 * rim_r_in, s1 * rim_r_in))
			st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x1, c1 * rim_r_out, s1 * rim_r_out))
			st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x1, c0 * rim_r_out, s0 * rim_r_out))

			st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x0, c0 * rim_r_in, s0 * rim_r_in))
			st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x0, c0 * rim_r_out, s0 * rim_r_out))
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x0, c1 * rim_r_in, s1 * rim_r_in))
			st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x0, c0 * rim_r_out, s0 * rim_r_out))
			st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x0, c1 * rim_r_out, s1 * rim_r_out))
			st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x0, c1 * rim_r_in, s1 * rim_r_in))

	var spoke_pairs := 5
	var face_x := w_width * (0.36 if is_classic else 0.44)
	for pi in range(spoke_pairs):
		var base_ang := (float(pi) / float(spoke_pairs)) * TAU
		if is_classic:
			# 5 Palang Lebar Klasik Deep-Dish dengan 5 baut roda di sekitar mangkuk tengah
			var b_rot := Basis(Vector3.RIGHT, base_ang)
			var mid_r := r * 0.38
			_append_box_to_st(st, Vector3(0.0, cos(base_ang) * mid_r, sin(base_ang) * mid_r), Vector3(w_width * 0.22, r * 0.46, r * 0.145), b_rot)
			if high_detail:
				var lug_r := r * 0.135
				_append_box_to_st(st, Vector3(face_x + 0.02, cos(base_ang) * lug_r, sin(base_ang) * lug_r), Vector3(0.026, 0.024, 0.024), Basis.IDENTITY)
				_append_box_to_st(st, Vector3(-face_x - 0.02, cos(base_ang) * lug_r, sin(base_ang) * lug_r), Vector3(0.026, 0.024, 0.024), Basis.IDENTITY)
		elif high_detail:
			for sub_sign: float in [-1.0, 1.0]:
				var ang := base_ang + sub_sign * 0.14
				var b_rot := Basis(Vector3.RIGHT, ang)
				var mid_r := r * 0.37
				_append_box_to_st(st, Vector3(0.0, cos(ang) * mid_r, sin(ang) * mid_r), Vector3(w_width * 0.14, r * 0.50, r * 0.065), b_rot)
			var lug_r := r * 0.13
			_append_box_to_st(st, Vector3(face_x, cos(base_ang) * lug_r, sin(base_ang) * lug_r), Vector3(0.032, 0.024, 0.024), Basis.IDENTITY)
			_append_box_to_st(st, Vector3(-face_x, cos(base_ang) * lug_r, sin(base_ang) * lug_r), Vector3(0.032, 0.024, 0.024), Basis.IDENTITY)
		else:
			var b_rot := Basis(Vector3.RIGHT, base_ang)
			_append_box_to_st(st, Vector3.ZERO, Vector3(w_width * 0.18, r * 1.18, r * 0.09), b_rot)

	_append_box_to_st(st, Vector3.ZERO, Vector3(w_width * (0.82 if is_classic else 0.96), r * 0.24, r * 0.24), Basis.IDENTITY)

	st.generate_normals()
	var mesh := st.commit()
	_wheel_mesh_cache[key] = mesh
	return mesh

static func _build_wheels(body: VehicleBody3D, spec: Dictionary) -> Array[VehicleWheel3D]:
	var wheels: Array[VehicleWheel3D] = []
	var is_moto := bool(spec["is_motorcycle"])
	var is_classic_gt := (str(spec.get("id", "")) == "sports")
	var r := float(spec["wheel_radius"])
	var w_width := float(spec["wheel_width"])
	var track := float(spec["track_half"])
	var z_f := float(spec["wheelbase_front"])
	var z_r := float(spec["wheelbase_rear"])
	var y_pos := r + float(spec["rest_length"]) * 0.45

	var configs: Array = []
	if is_moto:
		configs = [
			{"name": "WheelFront", "pos": Vector3(0, y_pos, z_f), "steer": true, "drive": false},
			{"name": "WheelRear", "pos": Vector3(0, y_pos, z_r), "steer": false, "drive": true},
		]
	else:
		configs = [
			{"name": "WheelFL", "pos": Vector3(track, y_pos, z_f), "steer": true, "drive": true},
			{"name": "WheelFR", "pos": Vector3(-track, y_pos, z_f), "steer": true, "drive": true},
			{"name": "WheelRL", "pos": Vector3(track, y_pos, z_r), "steer": false, "drive": true},
			{"name": "WheelRR", "pos": Vector3(-track, y_pos, z_r), "steer": false, "drive": true},
		]

	var rim_style := "classic_5spoke" if is_classic_gt else "modern"
	var tire_mesh := _get_or_build_tire_mesh(r, w_width, true)
	var rim_mesh := _get_or_build_rim_mesh(r, w_width, true, rim_style)

	for cfg_raw in configs:
		var cfg: Dictionary = cfg_raw
		var wheel := VehicleWheel3D.new()
		wheel.name = str(cfg["name"])
		wheel.position = cfg["pos"] as Vector3
		wheel.use_as_steering = bool(cfg["steer"])
		wheel.use_as_traction = bool(cfg["drive"])
		wheel.wheel_radius = r
		wheel.wheel_rest_length = float(spec["rest_length"])
		wheel.wheel_friction_slip = float(spec["friction_slip"])
		wheel.suspension_travel = float(spec["susp_travel"])
		wheel.suspension_stiffness = float(spec["susp_stiffness"])
		wheel.suspension_max_force = float(spec["susp_max_force"])
		wheel.damping_compression = float(spec["damping_comp"])
		wheel.damping_relaxation = float(spec["damping_relax"])
		wheel.wheel_roll_influence = 0.22 if not is_moto else 0.05

		var tire_mi := MeshInstance3D.new()
		tire_mi.name = "TireMesh"
		tire_mi.mesh = tire_mesh
		tire_mi.material_override = _shared_tire_mat
		tire_mi.extra_cull_margin = 0.35
		wheel.add_child(tire_mi)

		var rim_mi := MeshInstance3D.new()
		rim_mi.name = "AlloyRimMesh"
		rim_mi.mesh = rim_mesh
		rim_mi.material_override = _shared_rim_mat
		rim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim_mi.visibility_range_end = 105.0
		rim_mi.extra_cull_margin = 0.35
		wheel.add_child(rim_mi)

		if is_classic_gt:
			var hub_mi := _add_cyl(wheel, "ClassicHubCap", Vector3.ZERO, r * 0.22, r * 0.22, w_width * 0.88, _shared_trim_mat, Vector3(0, 0, 90), 12)
			hub_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hub_mi.visibility_range_end = 90.0
			hub_mi.extra_cull_margin = 0.25

		var disc_mi := _add_cyl(wheel, "BrakeDisc", Vector3.ZERO, r * 0.48, r * 0.48, w_width * 0.42, _shared_brake_disc_mat, Vector3(0, 0, 90), 14)
		disc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc_mi.visibility_range_end = 45.0
		disc_mi.extra_cull_margin = 0.25

		var cal_mi := _add_box(wheel, "Caliper", Vector3(0, r * 0.26, -r * 0.26), Vector3(w_width * 0.68, r * 0.22, r * 0.18), _shared_caliper_mat)
		cal_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cal_mi.visibility_range_end = 40.0
		cal_mi.extra_cull_margin = 0.25

		body.add_child(wheel)
		wheels.append(wheel)

	return wheels

static func _get_relative_transform(ancestor: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf

static func _collect_mesh_instances(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_mesh_instances(ch, out)

static func _is_shadow_mesh(mi: MeshInstance3D) -> bool:
	var n_low := String(mi.name).to_lower()
	if n_low == "shadow" or n_low.begins_with("shadow_") or n_low.ends_with("_shadow"):
		return true
	if mi.mesh != null:
		for si in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(si)
			if mat != null and "shadow" in String(mat.resource_name).to_lower():
				return true
	return false

static func _compute_subtree_aabb(root: Node3D, subtree: Node3D, skip_shadow: bool = true) -> Dictionary:
	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(subtree, meshes)
	var has_aabb := false
	var total := AABB()
	for mi in meshes:
		if mi.mesh == null:
			continue
		if skip_shadow and _is_shadow_mesh(mi):
			continue
		var rel := _get_relative_transform(root, mi)
		var b := rel * mi.mesh.get_aabb()
		if not has_aabb:
			total = b
			has_aabb = true
		else:
			total = total.merge(b)
	return {"valid": has_aabb, "aabb": total}

static func _bind_glb_materials(ext_inst: Node3D, paint_mat: StandardMaterial3D, headlight_mat: StandardMaterial3D, taillight_mat: StandardMaterial3D, body_center_z: float) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(ext_inst, meshes)
	var paint_tokens := ["material", "carpaint", "chassis_paint", "body", "paint"]
	var glass_tokens := ["glass", "glass.001", "tintedglass", "roughglass"]
	var no_shadow_tokens := ["glass", "glass.001", "tintedglass", "roughglass", "tire", "calipers", "brakepades", "plate", "logo", "border", "mirror", "roughmirror", "light", "glass_red"]

	var tinted_glass := StandardMaterial3D.new()
	tinted_glass.albedo_color = Color(0.05, 0.08, 0.12, 0.48)
	tinted_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinted_glass.metallic = 0.45
	tinted_glass.roughness = 0.04
	tinted_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	var clear_lens := StandardMaterial3D.new()
	clear_lens.albedo_color = Color(0.86, 0.91, 0.98, 0.24)
	clear_lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear_lens.metallic = 0.30
	clear_lens.roughness = 0.03
	clear_lens.cull_mode = BaseMaterial3D.CULL_DISABLED

	var amber_blinker := StandardMaterial3D.new()
	amber_blinker.albedo_color = Color(0.95, 0.56, 0.08, 0.92)
	amber_blinker.roughness = 0.18
	amber_blinker.emission_enabled = true
	amber_blinker.emission = Color(1.0, 0.52, 0.05)
	amber_blinker.emission_energy_multiplier = 0.35

	for mi in meshes:
		if mi.mesh == null:
			continue
		# Sembunyikan bidang bayangan statis bawaan model (.glb Shadow plane, termasuk Object_136)
		if _is_shadow_mesh(mi):
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue

		var rel := _get_relative_transform(ext_inst, mi)
		var mi_z := (rel * mi.mesh.get_aabb()).get_center().z
		var is_front_half := (mi_z > body_center_z + 0.6)
		var is_rear_half := (mi_z < body_center_z - 0.6)
		var parent_low := String(mi.get_parent().name).to_lower() if mi.get_parent() != null else ""

		var disable_shadow := ("wheel" in parent_low or "brake" in parent_low or "tire" in parent_low or "caliper" in parent_low)
		var surf_count := mi.mesh.get_surface_count()
		for si in range(surf_count):
			var mat := mi.get_active_material(si)
			if mat == null:
				continue
			var mat_name := String(mat.resource_name).to_lower()
			if mat_name in no_shadow_tokens:
				disable_shadow = true
			if mat_name == "shadow":
				mi.visible = false
				disable_shadow = true
				break
			elif mat_name == "glass_red" or "taillight" in mat_name or "brakelight" in mat_name:
				# Perbaiki material lampu depan yang keliru memakai Glass_Red (FrontBlinker_18)
				if is_front_half and not ("tail" in parent_low or "back" in parent_low):
					mi.set_surface_override_material(si, amber_blinker)
				else:
					mi.set_surface_override_material(si, taillight_mat)
			elif mat_name == "light" or "headlight" in mat_name:
				# Perbaiki material lampu belakang yang keliru memakai Light (FrontBlinker.003_21)
				if is_rear_half and not ("head" in parent_low):
					mi.set_surface_override_material(si, taillight_mat)
				else:
					mi.set_surface_override_material(si, headlight_mat)
			elif mat_name in glass_tokens:
				# Ganti material kaca glTF (yang pbr: null agar tidak putih pekat)
				if "headlight" in parent_low or "light" in parent_low or "bumper" in parent_low or "tail" in parent_low or mat_name == "roughglass":
					mi.set_surface_override_material(si, clear_lens)
				else:
					mi.set_surface_override_material(si, tinted_glass)
			elif mat_name in paint_tokens:
				mi.set_surface_override_material(si, paint_mat)

		if disable_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _find_named_wheel_nodes(root: Node, out_wheels: Dictionary, out_brakes: Dictionary) -> void:
	var nl := String(root.name).to_lower()
	if root is Node3D:
		if nl.begins_with("def-wheelbrake"):
			if "ft.l" in nl or ".fl" in nl:
				out_brakes["fl"] = root as Node3D
			elif "ft.r" in nl or ".fr" in nl:
				out_brakes["fr"] = root as Node3D
			elif "bk.l" in nl or ".rl" in nl:
				out_brakes["rl"] = root as Node3D
			elif "bk.r" in nl or ".rr" in nl:
				out_brakes["rr"] = root as Node3D
		elif nl.begins_with("def-wheel"):
			if "ft.l" in nl or ".fl" in nl:
				out_wheels["fl"] = root as Node3D
			elif "ft.r" in nl or ".fr" in nl:
				out_wheels["fr"] = root as Node3D
			elif "bk.l" in nl or ".rl" in nl:
				out_wheels["rl"] = root as Node3D
			elif "bk.r" in nl or ".rr" in nl:
				out_wheels["rr"] = root as Node3D
	for ch in root.get_children():
		_find_named_wheel_nodes(ch, out_wheels, out_brakes)

static func _setup_custom_glb_vehicle(
	body: VehicleBody3D,
	visual_root: Node3D,
	ext_inst: Node3D,
	spec: Dictionary,
	paint_mat: StandardMaterial3D,
	headlight_mat: StandardMaterial3D,
	taillight_mat: StandardMaterial3D,
	is_moto: bool
) -> Dictionary:
	var bounds_res := _compute_subtree_aabb(ext_inst, ext_inst, true)
	var body_center_z := 0.0
	var scale_f := 1.0
	if bool(bounds_res["valid"]):
		var aabb: AABB = bounds_res["aabb"]
		body_center_z = aabb.get_center().z
		var cur_len := maxf(aabb.size.z, 0.001)
		var target_len := float(spec["body_length"])
		scale_f = target_len / cur_len
		ext_inst.scale = Vector3(scale_f, scale_f, scale_f)
		var center_xz := aabb.position + aabb.size * 0.5
		ext_inst.position = Vector3(-center_xz.x * scale_f, -aabb.position.y * scale_f, -center_xz.z * scale_f)

	_bind_glb_materials(ext_inst, paint_mat, headlight_mat, taillight_mat, body_center_z)

	var wheel_nodes: Dictionary = {}
	var brake_nodes: Dictionary = {}
	_find_named_wheel_nodes(ext_inst, wheel_nodes, brake_nodes)

	var wheel_brakes: Array = []
	var wheels: Array[VehicleWheel3D] = []

	if wheel_nodes.size() >= 4 and not is_moto:
		var slot_order := ["fl", "fr", "rl", "rr"]
		for slot: String in slot_order:
			if not wheel_nodes.has(slot):
				continue
			var wn := wheel_nodes[slot] as Node3D
			if wn == null:
				continue
			var w_rel := _get_relative_transform(visual_root, wn)
			var w_bounds := _compute_subtree_aabb(visual_root, wn, true)
			if not bool(w_bounds["valid"]):
				continue
			var wb: AABB = w_bounds["aabb"]
			var w_center := wb.position + wb.size * 0.5
			var w_radius := maxf(wb.size.y * 0.5, 0.25)

			var is_front := (slot == "fl" or slot == "fr")
			var wheel := VehicleWheel3D.new()
			wheel.name = "Wheel_" + slot.to_upper()
			wheel.position = Vector3(w_center.x, w_center.y + float(spec["rest_length"]) * 0.45, w_center.z)
			wheel.use_as_steering = is_front
			wheel.use_as_traction = true
			wheel.wheel_radius = w_radius
			wheel.wheel_rest_length = float(spec["rest_length"])
			wheel.wheel_friction_slip = float(spec["friction_slip"])
			wheel.suspension_travel = float(spec["susp_travel"])
			wheel.suspension_stiffness = float(spec["susp_stiffness"])
			wheel.suspension_max_force = float(spec["susp_max_force"])
			wheel.damping_compression = float(spec["damping_comp"])
			wheel.damping_relaxation = float(spec["damping_relax"])
			wheel.wheel_roll_influence = 0.14 if str(spec.get("id", "")) == "sports" else 0.20

			# Pindahkan mesh roda asli GT-R ke dalam VehicleWheel3D dengan titik poros tepat di tengah ban
			var spin_holder := Node3D.new()
			spin_holder.name = "SpinPivot_" + slot.to_upper()
			wheel.add_child(spin_holder)

			var w_parent := wn.get_parent()
			if w_parent != null:
				w_parent.remove_child(wn)
			var shifted_xform := Transform3D(w_rel.basis, w_rel.origin - w_center)
			wn.transform = shifted_xform
			spin_holder.add_child(wn)

			body.add_child(wheel)
			wheels.append(wheel)

			# Pindahkan kaliper/piringan rem ke node terpisah agar ikut belok & suspensi tanpa ikut berputar
			if brake_nodes.has(slot):
				var bn := brake_nodes[slot] as Node3D
				if bn != null:
					var b_rel := _get_relative_transform(visual_root, bn)
					var b_parent := bn.get_parent()
					if b_parent != null:
						b_parent.remove_child(bn)
					var brake_pivot := Node3D.new()
					brake_pivot.name = "BrakePivot_" + slot.to_upper()
					brake_pivot.position = w_center
					bn.transform = Transform3D(b_rel.basis, b_rel.origin - w_center)
					brake_pivot.add_child(bn)
					body.add_child(brake_pivot)
					wheel_brakes.append({
						"wheel": wheel,
						"pivot": brake_pivot,
						"is_front": is_front,
						"rest_hub_y": w_center.y,
					})
	else:
		wheels = _build_wheels(body, spec)

	return {
		"wheels": wheels,
		"wheel_brakes": wheel_brakes,
	}

