class_name NusantaraLobbyStage
extends Node3D

## Stage 3D Lobi Utama: Interior Kamar Tidur Nusantara modern lengkap dengan
## cermin dinding full-body reflektif real-time (SubViewport planar frustum mirror).

@onready var character_pivot: Node3D = $CharacterPivot
@onready var lobby_camera: Camera3D = $LobbyCamera
@onready var mirror_viewport: SubViewport = $MirrorViewport
@onready var mirror_camera: Camera3D = $MirrorViewport/MirrorCamera
@onready var bedroom_root: Node3D = $BedroomInterior
@onready var window_sun_light: DirectionalLight3D = $WindowSunLight
@onready var key_warm_light: OmniLight3D = $KeyWarmLight
@onready var mirror_fill_light: OmniLight3D = $MirrorFillLight
@onready var bedside_glow_light: OmniLight3D = $BedsideGlowLight
@onready var world_env: WorldEnvironment = $WorldEnvironment

const SKIN_TONES: Array = [
	Color(0.95, 0.80, 0.69), # Cerah
	Color(0.82, 0.61, 0.45), # Sawo Matang Terang
	Color(0.67, 0.45, 0.31), # Sawo Matang Nusantara
	Color(0.45, 0.29, 0.20), # Gelap Hangat
]

const SHIRT_COLORS: Array = [
	Color(0.76, 0.48, 0.12), # Batik Emas Nusantara
	Color(0.11, 0.34, 0.62), # Biru Samudra
	Color(0.13, 0.48, 0.34), # Hijau Zamrud
	Color(0.68, 0.16, 0.20), # Merah Garuda
	Color(0.16, 0.18, 0.22), # Jaket Hitam Urban
]

const PANTS_COLORS: Array = [
	Color(0.14, 0.18, 0.25), # Denim Gelap
	Color(0.24, 0.22, 0.19), # Chino Khaki Gelap
	Color(0.09, 0.10, 0.12), # Celana Bahan Hitam
	Color(0.28, 0.35, 0.44), # Jeans Biru
]

const HAIR_COLORS: Array = [
	Color(0.08, 0.07, 0.07), # Hitam Natural
	Color(0.22, 0.14, 0.10), # Cokelat Tua
	Color(0.45, 0.32, 0.18), # Cokelat Terang
]

const MIRROR_CENTER := Vector3(-0.04, 1.38, -1.92)
const MIRROR_SIZE := Vector2(1.78, 2.38)

var _time: float = 0.0
var _target_yaw: float = 0.20
var _auto_idle_rotate: bool = true
var _human_avatar: CharacterAnimator = null
var _mirror_surface: MeshInstance3D = null
var _default_cam_pos: Vector3 = Vector3(0.0, 1.38, 2.75)
var _cam_target_pos: Vector3 = Vector3(0.0, 1.38, 2.75)
var _cam_look_target: Vector3 = Vector3(0.0, 1.05, 0.0)
var _cam_look_current: Vector3 = Vector3(0.0, 1.05, 0.0)
var _focus_active: bool = false
var _mirror_paused: bool = false
var _mirror_enabled_by_preset: bool = false
var _mirror_refresh_timer: float = 0.0
var _mirror_refresh_interval: float = 0.08
var _mirror_dirty: bool = true
var _mirror_live_mat: StandardMaterial3D = null
var _mirror_frosted_mat: StandardMaterial3D = null
var _box_mesh_cache: Dictionary = {}
var _cyl_mesh_cache: Dictionary = {}

func _ready() -> void:
	_build_bedroom_interior()
	_setup_mirror_texture()
	if lobby_camera != null:
		_default_cam_pos = lobby_camera.position
		_cam_target_pos = _default_cam_pos

	_human_avatar = CharacterAnimator.new()
	_human_avatar.name = "LobbyHumanAvatar"
	_human_avatar.rotation.y = PI
	character_pivot.add_child(_human_avatar)
	apply_profile(GameManager.current_profile)
	GameManager.profile_updated.connect(_on_profile_updated)
	SettingsManager.graphics_applied.connect(_apply_lobby_graphics)
	_apply_lobby_graphics()
	_update_mirror_camera()

func _exit_tree() -> void:
	if GameManager.profile_updated.is_connected(_on_profile_updated):
		GameManager.profile_updated.disconnect(_on_profile_updated)
	if SettingsManager.graphics_applied.is_connected(_apply_lobby_graphics):
		SettingsManager.graphics_applied.disconnect(_apply_lobby_graphics)

func set_mirror_paused(paused: bool) -> void:
	_mirror_paused = paused
	if not paused:
		_mirror_dirty = true
	_apply_lobby_graphics()

func _apply_lobby_graphics(_preset_q: int = -1) -> void:
	var q: int = SettingsManager.quality_preset
	if window_sun_light != null:
		window_sun_light.shadow_enabled = (q >= GraphicsPresets.Quality.MEDIUM)
		window_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		window_sun_light.directional_shadow_max_distance = 10.0 if q == GraphicsPresets.Quality.MEDIUM else 14.0
	if key_warm_light != null:
		key_warm_light.visible = true
		key_warm_light.light_energy = 2.15 if q <= GraphicsPresets.Quality.LOW else 1.9
	if mirror_fill_light != null:
		mirror_fill_light.visible = (q >= GraphicsPresets.Quality.MEDIUM)
	if bedside_glow_light != null:
		bedside_glow_light.visible = (q >= GraphicsPresets.Quality.HIGH)
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = (q >= GraphicsPresets.Quality.HIGH)
	if mirror_viewport != null:
		_mirror_enabled_by_preset = (q >= GraphicsPresets.Quality.MEDIUM)
		var target_sz := Vector2i(224, 300)
		_mirror_refresh_interval = 0.085 # ~12 Hz di MEDIUM (halus namun hemat GPU)
		if q == GraphicsPresets.Quality.HIGH:
			target_sz = Vector2i(288, 384)
			_mirror_refresh_interval = 0.05 # ~20 Hz
		elif q >= GraphicsPresets.Quality.ULTRA:
			target_sz = Vector2i(384, 512)
			_mirror_refresh_interval = 0.033 # ~30 Hz
		if mirror_viewport.size != target_sz:
			mirror_viewport.size = target_sz
		var show_live := _mirror_enabled_by_preset and (not _mirror_paused)
		if _mirror_surface != null:
			_mirror_surface.material_override = _mirror_live_mat if _mirror_enabled_by_preset else _mirror_frosted_mat
		if show_live:
			_mirror_dirty = true
			_request_mirror_refresh()
		else:
			mirror_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _request_mirror_refresh() -> void:
	if mirror_viewport == null or _mirror_paused or not _mirror_enabled_by_preset:
		return
	mirror_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _on_profile_updated(profile: PlayerProfile) -> void:
	apply_profile(profile)

func apply_profile(profile: PlayerProfile) -> void:
	if _human_avatar != null:
		_human_avatar.apply_profile(profile)
	_mirror_dirty = true

func rotate_by_drag(delta_x: float) -> void:
	_auto_idle_rotate = false
	_target_yaw += delta_x * 0.01
	_mirror_dirty = true

func set_camera_focus(zone: String) -> void:
	_focus_active = true
	if zone == "head":
		_cam_target_pos = Vector3(0.0, 1.62, 1.35)
		_cam_look_target = Vector3(0.0, 1.56, 0.0)
		_auto_idle_rotate = false
		_target_yaw = 0.14
	elif zone == "torso":
		_cam_target_pos = Vector3(0.0, 1.30, 1.85)
		_cam_look_target = Vector3(0.0, 1.22, 0.0)
		_auto_idle_rotate = false
		_target_yaw = 0.18
	elif zone == "feet":
		_cam_target_pos = Vector3(0.0, 0.62, 1.75)
		_cam_look_target = Vector3(0.0, 0.42, 0.0)
		_auto_idle_rotate = false
		_target_yaw = 0.24
	elif zone == "back":
		_cam_target_pos = Vector3(0.0, 1.32, 1.95)
		_cam_look_target = Vector3(0.0, 1.20, 0.0)
		_auto_idle_rotate = false
		_target_yaw = PI - 0.30
	else:
		_cam_target_pos = _default_cam_pos
		_cam_look_target = Vector3(0.0, 1.05, 0.0)
		_auto_idle_rotate = true

func _process(delta: float) -> void:
	_time += delta
	if _auto_idle_rotate:
		_target_yaw = 0.20 + sin(_time * 0.50) * 0.16

	var prev_yaw := character_pivot.rotation.y
	character_pivot.rotation.y = lerp_angle(prev_yaw, _target_yaw, clampf(delta * 8.0, 0.0, 1.0))
	if absf(character_pivot.rotation.y - prev_yaw) > 0.002:
		_mirror_dirty = true

	if _focus_active and lobby_camera != null:
		var t := clampf(delta * 6.5, 0.0, 1.0)
		if lobby_camera.position.distance_squared_to(_cam_target_pos) > 0.0001 or _cam_look_current.distance_squared_to(_cam_look_target) > 0.0001:
			lobby_camera.position = lobby_camera.position.lerp(_cam_target_pos, t)
			_cam_look_current = _cam_look_current.lerp(_cam_look_target, t)
			lobby_camera.look_at(_cam_look_current, Vector3.UP)
			_mirror_dirty = true
		else:
			_focus_active = false

	if _mirror_enabled_by_preset and not _mirror_paused:
		_mirror_refresh_timer += delta
		if _mirror_refresh_timer >= _mirror_refresh_interval:
			_mirror_refresh_timer = 0.0
			_update_mirror_camera()
			if _mirror_dirty:
				_mirror_dirty = false
				_request_mirror_refresh()
			elif _auto_idle_rotate:
				_request_mirror_refresh()

func _setup_mirror_texture() -> void:
	if _mirror_surface == null or mirror_viewport == null:
		return
	_mirror_live_mat = StandardMaterial3D.new()
	_mirror_live_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mirror_live_mat.albedo_color = Color(0.93, 0.96, 0.98)
	_mirror_live_mat.albedo_texture = mirror_viewport.get_texture()
	_mirror_live_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_mirror_live_mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	_mirror_live_mat.uv1_offset = Vector3(1.0, 0.0, 0.0)

	# Fallback cermin buram estetik untuk mode LOW (tanpa render SubViewport kedua)
	_mirror_frosted_mat = StandardMaterial3D.new()
	_mirror_frosted_mat.albedo_color = Color(0.68, 0.74, 0.78)
	_mirror_frosted_mat.roughness = 0.16
	_mirror_frosted_mat.metallic = 0.72
	_mirror_surface.material_override = _mirror_live_mat if _mirror_enabled_by_preset else _mirror_frosted_mat

func _update_mirror_camera() -> void:
	if _mirror_paused or not _mirror_enabled_by_preset or lobby_camera == null or mirror_camera == null or mirror_viewport == null:
		return
	var cam_pos := lobby_camera.global_position
	var mirror_z := MIRROR_CENTER.z
	var dist := maxf(cam_pos.z - mirror_z, 0.25)

	# Kamera cermin berada pada posisi bayangan kamera utama terhadap bidang cermin z = mirror_z
	mirror_camera.global_position = Vector3(cam_pos.x, cam_pos.y, 2.0 * mirror_z - cam_pos.z)
	mirror_camera.global_rotation = Vector3(0.0, PI, 0.0)
	mirror_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	# Frustum off-axis agar bidang near plane tepat berimpit dengan permukaan cermin
	mirror_camera.set_frustum(
		MIRROR_SIZE.y,
		Vector2(cam_pos.x - MIRROR_CENTER.x, MIRROR_CENTER.y - cam_pos.y),
		dist,
		14.0
	)

func _make_mat(color: Color, roughness: float = 0.72, metallic: float = 0.0, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	return mat

func _get_cached_box(size: Vector3) -> BoxMesh:
	var key := "%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	if _box_mesh_cache.has(key):
		return _box_mesh_cache[key] as BoxMesh
	var box := BoxMesh.new()
	box.size = size
	_box_mesh_cache[key] = box
	return box

func _get_cached_cyl(top_r: float, bottom_r: float, height: float, segs: int) -> CylinderMesh:
	var key := "%.3f_%.3f_%.3f_%d" % [top_r, bottom_r, height, segs]
	if _cyl_mesh_cache.has(key):
		return _cyl_mesh_cache[key] as CylinderMesh
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bottom_r
	cyl.height = height
	cyl.radial_segments = segs
	_cyl_mesh_cache[key] = cyl
	return cyl

func _make_parquet_floor_mat() -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var col_a := Color(0.46, 0.31, 0.19)
	var col_b := Color(0.40, 0.27, 0.16)
	var seam := Color(0.30, 0.20, 0.12)
	for y in range(64):
		var band := (y / 8) % 2
		var is_seam := (y % 8 == 0)
		for x in range(64):
			if is_seam:
				img.set_pixel(x, y, seam)
			else:
				var grain := 0.97 + 0.03 * sin(float(x) * 0.45 + float(y) * 0.9)
				var base := col_b if band == 0 else col_a
				img.set_pixel(x, y, Color(base.r * grain, base.g * grain, base.b * grain, 1.0))
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(4.0, 4.0, 1.0)
	mat.roughness = 0.50
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return mat

func _add_box(node_name: String, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _get_cached_box(size)
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bedroom_root.add_child(mi)
	return mi

func _add_cyl(node_name: String, pos: Vector3, top_r: float, bottom_r: float, height: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _get_cached_cyl(top_r, bottom_r, height, mini(segs, 16))
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bedroom_root.add_child(mi)
	return mi

func _build_bedroom_interior() -> void:
	if bedroom_root == null:
		return

	var wall_plaster := _make_mat(Color(0.89, 0.85, 0.79), 0.90)
	var wall_accent := _make_mat(Color(0.80, 0.75, 0.68), 0.88)
	var ceiling_mat := _make_mat(Color(0.95, 0.93, 0.90), 0.92)
	var wood_teak := _make_mat(Color(0.28, 0.18, 0.11), 0.44)
	var wood_light := _make_mat(Color(0.58, 0.43, 0.28), 0.50)
	var brass_mat := _make_mat(Color(0.84, 0.67, 0.30), 0.24, 0.86)
	var cream_fabric := _make_mat(Color(0.93, 0.90, 0.84), 0.94)
	var rug_border := _make_mat(Color(0.60, 0.34, 0.24), 0.95)
	var bed_sheet := _make_mat(Color(0.95, 0.93, 0.90), 0.90)
	var duvet_mat := _make_mat(Color(0.22, 0.39, 0.40), 0.92)
	var throw_mat := _make_mat(Color(0.76, 0.44, 0.28), 0.92)
	var wardrobe_door := _make_mat(Color(0.91, 0.88, 0.83), 0.62)
	var curtain_mat := _make_mat(Color(0.95, 0.91, 0.84), 0.88)
	var lamp_glow := _make_mat(Color(1.0, 0.92, 0.76), 0.35, 0.0, Color(1.0, 0.84, 0.58), 2.3)
	var window_glow := _make_mat(Color(1.0, 0.94, 0.80), 0.2, 0.0, Color(1.0, 0.88, 0.68), 1.9)
	var pot_mat := _make_mat(Color(0.74, 0.49, 0.36), 0.78)
	var soil_mat := _make_mat(Color(0.18, 0.13, 0.09), 0.95)
	var leaf_a := _make_mat(Color(0.16, 0.38, 0.20), 0.62)
	var leaf_b := _make_mat(Color(0.22, 0.46, 0.24), 0.60)
	var art_mat_a := _make_mat(Color(0.78, 0.52, 0.33), 0.72)
	var art_mat_b := _make_mat(Color(0.24, 0.38, 0.46), 0.72)
	var book_a := _make_mat(Color(0.62, 0.22, 0.20), 0.70)
	var book_b := _make_mat(Color(0.20, 0.34, 0.48), 0.70)

	# 1. Lantai parket kayu hangat (1 mesh bertekstur prosedural menggantikan 18 strip terpisah)
	var parquet_mat := _make_parquet_floor_mat()
	_add_box("FloorBase", Vector3(0.0, -0.06, 1.3), Vector3(9.4, 0.12, 7.6), parquet_mat, Vector3.ZERO, false)

	# Karpet tenun Nusantara di bawah kaki karakter
	_add_box("RugBorder", Vector3(-0.04, 0.006, 0.05), Vector3(2.38, 0.010, 1.98), rug_border, Vector3.ZERO, false)
	_add_box("RugInner", Vector3(-0.04, 0.009, 0.05), Vector3(2.14, 0.008, 1.74), cream_fabric, Vector3.ZERO, false)

	# 2. Dinding kamar, list kayu (baseboard), & plafon
	_add_box("WallBack", Vector3(0.0, 1.80, -2.06), Vector3(9.2, 3.64, 0.14), wall_plaster, Vector3.ZERO, false)
	_add_box("WallLeft", Vector3(-4.25, 1.80, 1.35), Vector3(0.14, 3.64, 7.4), wall_plaster, Vector3.ZERO, false)
	_add_box("WallRight", Vector3(4.25, 1.80, 1.35), Vector3(0.14, 3.64, 7.4), wall_plaster, Vector3.ZERO, false)
	_add_box("WallBehindCam", Vector3(0.0, 1.80, 5.05), Vector3(9.2, 3.64, 0.14), wall_accent, Vector3.ZERO, false)
	_add_box("Ceiling", Vector3(0.0, 3.64, 1.45), Vector3(9.2, 0.14, 7.4), ceiling_mat, Vector3.ZERO, false)

	# Baseboard & panel molding dinding belakang
	_add_box("BaseboardBack", Vector3(0.0, 0.08, -1.97), Vector3(8.5, 0.16, 0.05), wood_teak, Vector3.ZERO, false)
	_add_box("BaseboardLeft", Vector3(-4.16, 0.08, 1.35), Vector3(0.05, 0.16, 7.2), wood_teak, Vector3.ZERO, false)
	_add_box("BaseboardRight", Vector3(4.16, 0.08, 1.35), Vector3(0.05, 0.16, 7.2), wood_teak, Vector3.ZERO, false)
	_add_box("DadoRailBack", Vector3(0.0, 0.96, -1.98), Vector3(8.5, 0.04, 0.04), wall_accent, Vector3.ZERO, false)
	_add_box("CrownBack", Vector3(0.0, 3.53, -1.97), Vector3(8.5, 0.10, 0.08), ceiling_mat, Vector3.ZERO, false)

	# Panel kisi kayu dekoratif vertikal (digabung 1 MultiMeshInstance3D = 1 draw call)
	var slat_mm := MultiMesh.new()
	slat_mm.transform_format = MultiMesh.TRANSFORM_3D
	slat_mm.instance_count = 6
	slat_mm.mesh = _get_cached_box(Vector3(0.055, 3.45, 0.045))
	for s_idx: int in range(6):
		var sx: float = -3.75 + float(s_idx) * 0.14
		slat_mm.set_instance_transform(s_idx, Transform3D(Basis.IDENTITY, Vector3(sx, 1.80, -1.97)))
	var slat_mmi := MultiMeshInstance3D.new()
	slat_mmi.name = "WoodSlatsBatch"
	slat_mmi.multimesh = slat_mm
	slat_mmi.material_override = wood_light
	slat_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bedroom_root.add_child(slat_mmi)

	# 3. CERMIN DINDING FULL-BODY REFLEKTIF (REAL-TIME)
	var mw := MIRROR_SIZE.x
	var mh := MIRROR_SIZE.y
	var mc := MIRROR_CENTER
	var frame_t := 0.085
	var frame_d := 0.09
	# Backing frame di belakang permukaan kaca
	_add_box("MirrorBackPlate", Vector3(mc.x, mc.y, mc.z - 0.04), Vector3(mw + frame_t * 2.0, mh + frame_t * 2.0, 0.04), wood_teak, Vector3.ZERO, false)
	# Bingkai kayu jati luar
	_add_box("MirrorFrameTop", Vector3(mc.x, mc.y + mh * 0.5 + frame_t * 0.5, mc.z - 0.01), Vector3(mw + frame_t * 2.0, frame_t, frame_d), wood_teak, Vector3.ZERO, false)
	_add_box("MirrorFrameBot", Vector3(mc.x, mc.y - mh * 0.5 - frame_t * 0.5, mc.z - 0.01), Vector3(mw + frame_t * 2.0, frame_t, frame_d), wood_teak, Vector3.ZERO, false)
	_add_box("MirrorFrameL", Vector3(mc.x - mw * 0.5 - frame_t * 0.5, mc.y, mc.z - 0.01), Vector3(frame_t, mh, frame_d), wood_teak, Vector3.ZERO, false)
	_add_box("MirrorFrameR", Vector3(mc.x + mw * 0.5 + frame_t * 0.5, mc.y, mc.z - 0.01), Vector3(frame_t, mh, frame_d), wood_teak, Vector3.ZERO, false)
	# List kuningan tipis di sekeliling kaca
	_add_box("MirrorBrassTop", Vector3(mc.x, mc.y + mh * 0.5 + 0.01, mc.z + 0.02), Vector3(mw + 0.04, 0.022, 0.03), brass_mat, Vector3.ZERO, false)
	_add_box("MirrorBrassBot", Vector3(mc.x, mc.y - mh * 0.5 - 0.01, mc.z + 0.02), Vector3(mw + 0.04, 0.022, 0.03), brass_mat, Vector3.ZERO, false)
	_add_box("MirrorBrassL", Vector3(mc.x - mw * 0.5 - 0.01, mc.y, mc.z + 0.02), Vector3(0.022, mh, 0.03), brass_mat, Vector3.ZERO, false)
	_add_box("MirrorBrassR", Vector3(mc.x + mw * 0.5 + 0.01, mc.y, mc.z + 0.02), Vector3(0.022, mh, 0.03), brass_mat, Vector3.ZERO, false)

	# Permukaan kaca cermin reflektif real-time (Layer 2 agar dikecualikan dari MirrorCamera)
	_mirror_surface = MeshInstance3D.new()
	_mirror_surface.name = "MirrorGlassSurface"
	var quad := QuadMesh.new()
	quad.size = MIRROR_SIZE
	_mirror_surface.mesh = quad
	_mirror_surface.position = mc
	_mirror_surface.layers = 2
	_mirror_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bedroom_root.add_child(_mirror_surface)

	# Kilau diagonal tipis agar kaca cermin tampak nyata
	var sheen := MeshInstance3D.new()
	sheen.name = "MirrorSheenStrip"
	var sheen_quad := QuadMesh.new()
	sheen_quad.size = Vector2(0.28, mh * 1.12)
	sheen.mesh = sheen_quad
	sheen.position = Vector3(mc.x - 0.34, mc.y + 0.02, mc.z + 0.008)
	sheen.rotation_degrees = Vector3(0.0, 0.0, 18.0)
	sheen.layers = 2
	var sheen_mat := StandardMaterial3D.new()
	sheen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheen_mat.albedo_color = Color(1.0, 0.98, 0.94, 0.06)
	sheen.material_override = sheen_mat
	sheen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bedroom_root.add_child(sheen)

	# Sepasang lampu dinding (sconce) di kiri & kanan cermin
	for side_x: float in [mc.x - mw * 0.5 - 0.22, mc.x + mw * 0.5 + 0.22]:
		var sname := "L" if side_x < mc.x else "R"
		_add_box("SconcePlate_%s" % sname, Vector3(side_x, 1.92, -1.96), Vector3(0.11, 0.16, 0.03), brass_mat, Vector3.ZERO, false)
		_add_cyl("SconceArm_%s" % sname, Vector3(side_x, 1.92, -1.89), 0.015, 0.015, 0.14, brass_mat, Vector3(90, 0, 0), 10)
		_add_cyl("SconceShade_%s" % sname, Vector3(side_x, 1.98, -1.82), 0.075, 0.095, 0.20, lamp_glow, Vector3.ZERO, 16)

	# 4. Tempat Tidur Minimalis (hanya siluet utama yang melempar bayangan)
	var bed_x := -2.28
	_add_box("BedFrame", Vector3(bed_x, 0.24, -0.82), Vector3(1.56, 0.24, 2.08), wood_teak, Vector3.ZERO, true)
	_add_box("BedLegFL", Vector3(bed_x - 0.68, 0.07, 0.14), Vector3(0.08, 0.14, 0.08), wood_teak)
	_add_box("BedLegFR", Vector3(bed_x + 0.68, 0.07, 0.14), Vector3(0.08, 0.14, 0.08), wood_teak)
	_add_box("BedHeadboard", Vector3(bed_x, 0.72, -1.88), Vector3(1.68, 1.12, 0.12), wood_teak, Vector3.ZERO, true)
	_add_box("BedHeadPad", Vector3(bed_x, 0.78, -1.80), Vector3(1.52, 0.80, 0.08), cream_fabric)
	_add_box("BedMattress", Vector3(bed_x, 0.44, -0.80), Vector3(1.46, 0.24, 1.96), bed_sheet, Vector3.ZERO, true)
	_add_box("BedDuvet", Vector3(bed_x, 0.50, -0.45), Vector3(1.52, 0.20, 1.28), duvet_mat)
	_add_box("BedThrow", Vector3(bed_x, 0.53, 0.02), Vector3(1.54, 0.18, 0.36), throw_mat)
	_add_box("PillowL", Vector3(bed_x - 0.34, 0.62, -1.52), Vector3(0.56, 0.14, 0.36), cream_fabric, Vector3(16, 0, 0))
	_add_box("PillowR", Vector3(bed_x + 0.34, 0.62, -1.52), Vector3(0.56, 0.14, 0.36), cream_fabric, Vector3(16, 0, 0))

	# Rak dinding minimalis & bingkai foto di atas tempat tidur
	_add_box("WallShelf", Vector3(bed_x, 1.66, -1.86), Vector3(1.30, 0.05, 0.22), wood_light)
	_add_box("ShelfFrameA", Vector3(bed_x - 0.32, 1.92, -1.89), Vector3(0.32, 0.44, 0.04), wood_teak)
	_add_box("ShelfArtA", Vector3(bed_x - 0.32, 1.92, -1.868), Vector3(0.26, 0.38, 0.01), art_mat_a, Vector3.ZERO, false)
	_add_box("ShelfFrameB", Vector3(bed_x + 0.08, 1.88, -1.89), Vector3(0.28, 0.36, 0.04), wood_teak)
	_add_box("ShelfArtB", Vector3(bed_x + 0.08, 1.88, -1.868), Vector3(0.22, 0.30, 0.01), art_mat_b, Vector3.ZERO, false)
	_add_box("ShelfBook1", Vector3(bed_x + 0.42, 1.79, -1.85), Vector3(0.06, 0.22, 0.16), book_a)
	_add_box("ShelfBook2", Vector3(bed_x + 0.49, 1.80, -1.85), Vector3(0.06, 0.24, 0.16), book_b)

	# Nakas (nightstand) & lampu meja hangat di sebelah kiri tempat tidur
	var ns_x := -3.38
	_add_box("NightstandBody", Vector3(ns_x, 0.34, -1.58), Vector3(0.52, 0.46, 0.44), wood_teak)
	_add_box("NightstandDrawerLine", Vector3(ns_x, 0.34, -1.355), Vector3(0.46, 0.018, 0.015), wood_light)
	_add_box("NightstandHandle", Vector3(ns_x, 0.44, -1.345), Vector3(0.14, 0.02, 0.025), brass_mat)
	_add_cyl("LampBase", Vector3(ns_x, 0.61, -1.56), 0.08, 0.10, 0.08, brass_mat, Vector3.ZERO, 16)
	_add_cyl("LampStem", Vector3(ns_x, 0.78, -1.56), 0.018, 0.018, 0.30, brass_mat, Vector3.ZERO, 10)
	_add_cyl("LampShade", Vector3(ns_x, 0.96, -1.56), 0.13, 0.18, 0.24, lamp_glow, Vector3.ZERO, 20)

	# Bangku kecil ujung tempat tidur
	_add_box("BedBenchTop", Vector3(bed_x, 0.38, 0.56), Vector3(1.18, 0.14, 0.40), cream_fabric)
	_add_box("BedBenchLegL", Vector3(bed_x - 0.50, 0.16, 0.56), Vector3(0.06, 0.32, 0.32), wood_teak)
	_add_box("BedBenchLegR", Vector3(bed_x + 0.50, 0.16, 0.56), Vector3(0.06, 0.32, 0.32), wood_teak)

	# 5. Lemari pakaian modern & tanaman hias pot (sisi kanan latar belakang)
	var ward_x := 2.42
	_add_box("WardrobeBody", Vector3(ward_x, 1.32, -1.62), Vector3(1.48, 2.58, 0.66), wood_teak, Vector3.ZERO, true)
	_add_box("WardrobeDoorL", Vector3(ward_x - 0.36, 1.32, -1.28), Vector3(0.70, 2.44, 0.04), wardrobe_door)
	_add_box("WardrobeDoorR", Vector3(ward_x + 0.36, 1.32, -1.28), Vector3(0.70, 2.44, 0.04), wardrobe_door)
	_add_box("WardrobeHandleL", Vector3(ward_x - 0.07, 1.24, -1.245), Vector3(0.025, 0.42, 0.03), brass_mat)
	_add_box("WardrobeHandleR", Vector3(ward_x + 0.07, 1.24, -1.245), Vector3(0.025, 0.42, 0.03), brass_mat)

	# Tanaman hias pot keramik antara cermin dan lemari
	var plant_pos := Vector3(1.26, 0.0, -1.52)
	_add_cyl("PlantPot", plant_pos + Vector3(0, 0.22, 0), 0.20, 0.15, 0.44, pot_mat, Vector3.ZERO, 12, true)
	_add_cyl("PlantSoil", plant_pos + Vector3(0, 0.41, 0), 0.175, 0.175, 0.04, soil_mat, Vector3.ZERO, 10)
	_add_cyl("PlantStem1", plant_pos + Vector3(-0.04, 0.66, 0.0), 0.016, 0.022, 0.56, leaf_a, Vector3(0, 0, 10), 8)
	_add_cyl("PlantStem2", plant_pos + Vector3(0.05, 0.72, -0.03), 0.016, 0.022, 0.66, leaf_a, Vector3(8, 0, -12), 8)
	_add_cyl("PlantStem3", plant_pos + Vector3(0.0, 0.80, 0.05), 0.015, 0.020, 0.82, leaf_a, Vector3(-12, 0, 4), 8)
	_add_box("PlantLeaf1", plant_pos + Vector3(-0.18, 0.90, 0.04), Vector3(0.32, 0.02, 0.18), leaf_b, Vector3(14, 18, 22))
	_add_box("PlantLeaf2", plant_pos + Vector3(0.20, 1.00, -0.08), Vector3(0.34, 0.02, 0.20), leaf_a, Vector3(-10, -25, -24))
	_add_box("PlantLeaf3", plant_pos + Vector3(-0.04, 1.18, 0.14), Vector3(0.30, 0.02, 0.18), leaf_b, Vector3(26, 8, -8))
	_add_box("PlantLeaf4", plant_pos + Vector3(0.10, 0.82, 0.16), Vector3(0.26, 0.02, 0.15), leaf_a, Vector3(22, -16, 12))
	_add_box("PlantLeaf5", plant_pos + Vector3(-0.14, 1.08, -0.14), Vector3(0.28, 0.02, 0.17), leaf_a, Vector3(-18, 30, 14))

	# 6. Jendela sinar pagi & tirai lembut di dinding kiri
	var win_z := -0.15
	_add_box("WindowGlow", Vector3(-4.15, 1.85, win_z), Vector3(0.03, 1.86, 2.04), window_glow, Vector3.ZERO, false)
	_add_box("WinFrameTop", Vector3(-4.10, 2.81, win_z), Vector3(0.10, 0.08, 2.22), wood_teak)
	_add_box("WinFrameBot", Vector3(-4.10, 0.89, win_z), Vector3(0.14, 0.08, 2.28), wood_teak)
	_add_box("WinFrameL", Vector3(-4.10, 1.85, win_z - 1.06), Vector3(0.10, 1.92, 0.08), wood_teak)
	_add_box("WinFrameR", Vector3(-4.10, 1.85, win_z + 1.06), Vector3(0.10, 1.92, 0.08), wood_teak)
	_add_box("WinMullionV", Vector3(-4.12, 1.85, win_z), Vector3(0.06, 1.86, 0.05), wood_teak)
	_add_box("WinMullionH", Vector3(-4.12, 1.85, win_z), Vector3(0.06, 0.05, 2.04), wood_teak)
	_add_cyl("CurtainRod", Vector3(-3.98, 2.98, win_z), 0.02, 0.02, 2.85, brass_mat, Vector3(90, 0, 0), 12)
	_add_box("CurtainL", Vector3(-3.96, 1.56, win_z - 1.18), Vector3(0.12, 2.84, 0.44), curtain_mat)
	_add_box("CurtainR", Vector3(-3.96, 1.56, win_z + 1.18), Vector3(0.12, 2.84, 0.44), curtain_mat)

	# 7. Lukisan dinding besar di sisi kanan
	_add_box("RightArtFrame", Vector3(4.14, 1.86, 0.15), Vector3(0.06, 1.24, 0.96), wood_teak)
	_add_box("RightArtCanvas", Vector3(4.10, 1.86, 0.15), Vector3(0.02, 1.10, 0.82), art_mat_b, Vector3.ZERO, false)

	# 8. Lampu plafon bundar hangat
	_add_cyl("CeilingLightTrim", Vector3(0.0, 3.55, 0.25), 0.34, 0.34, 0.06, brass_mat, Vector3.ZERO, 24)
	_add_cyl("CeilingLightDiffuser", Vector3(0.0, 3.51, 0.25), 0.29, 0.29, 0.04, lamp_glow, Vector3.ZERO, 24)
