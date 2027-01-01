extends Node

## Mengelola pengaturan grafis Android, target FPS, render scale, dan menyimpannya ke user://settings.cfg.

signal graphics_applied(preset_quality: int)
signal hud_layout_changed

const SETTINGS_PATH := "user://settings.cfg"

var quality_preset: int = GraphicsPresets.Quality.MEDIUM
var render_scale: float = 0.80
var dynamic_resolution: bool = true
var target_fps: int = 60
var show_fps_counter: bool = true
var hud_control_layout: Dictionary = {} # ctrl_id -> {"dx": float, "dy": float, "scale": float, "opacity": float}

var _effective_render_scale: float = 0.78
var _dyn_timer: float = 0.0
var _low_fps_streak: int = 0
var _high_fps_streak: int = 0
var _last_tex_tier: int = -1

func _ready() -> void:
	Engine.max_physics_steps_per_frame = 2
	load_settings()
	_effective_render_scale = render_scale
	call_deferred("apply_graphics_settings")

func _process(delta: float) -> void:
	if not dynamic_resolution:
		return
	_dyn_timer += delta
	if _dyn_timer < 0.75:
		return
	_dyn_timer = 0.0

	var fps := float(Engine.get_frames_per_second())
	if fps <= 4.0:
		return

	var floor_fps := float(target_fps) * 0.86
	var recover_fps := float(target_fps) * 0.96
	var min_scale := maxf(0.45, render_scale - 0.25)

	if fps < floor_fps:
		_high_fps_streak = 0
		_low_fps_streak += 1
		if _low_fps_streak >= (1 if fps < 22.0 else 2) and _effective_render_scale > min_scale + 0.005:
			_low_fps_streak = 0
			_effective_render_scale = snappedf(maxf(min_scale, _effective_render_scale - 0.05), 0.05)
			_apply_viewport_scale_only()
	elif fps >= recover_fps:
		_low_fps_streak = 0
		_high_fps_streak += 1
		if _high_fps_streak >= 3 and _effective_render_scale < render_scale - 0.005:
			_high_fps_streak = 0
			_effective_render_scale = snappedf(minf(render_scale, _effective_render_scale + 0.05), 0.05)
			_apply_viewport_scale_only()
	else:
		_low_fps_streak = 0
		_high_fps_streak = 0

func _apply_viewport_scale_only() -> void:
	var root_vp := get_viewport()
	if root_vp != null:
		root_vp.scaling_3d_scale = _effective_render_scale

func get_effective_render_scale() -> float:
	return _effective_render_scale if dynamic_resolution else render_scale

func get_far_clip() -> float:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return float(p.get("far_clip", 1650.0))

func get_grass_distance() -> float:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return float(p.get("grass_distance", 72.0))

func get_shadow_distance() -> float:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return float(p.get("shadow_distance", 82.0))

func get_shadow_splits() -> int:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return int(p.get("shadow_splits", DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS))

func get_npc_density() -> float:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return float(p.get("npc_density", 0.55))

func get_vehicle_density() -> float:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return float(p.get("vehicle_density", 0.55))

func get_water_quality() -> int:
	var p := GraphicsPresets.get_preset_data(quality_preset)
	return int(p.get("water_quality", 1))

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		# Deteksi awal untuk perangkat Android: gunakan LOW agar HP kelas menengah/bawah lancar tanpa lag
		var default_preset := GraphicsPresets.Quality.MEDIUM
		if OS.get_name() == "Android":
			default_preset = GraphicsPresets.Quality.LOW
		dynamic_resolution = true
		set_preset(default_preset, false)
		return

	quality_preset = int(cfg.get_value("graphics", "quality_preset", GraphicsPresets.Quality.MEDIUM))
	var preset := GraphicsPresets.get_preset_data(quality_preset)
	render_scale = float(cfg.get_value("graphics", "render_scale", preset["render_scale"]))
	dynamic_resolution = bool(cfg.get_value("graphics", "dynamic_resolution", true))
	var raw_fps := int(cfg.get_value("graphics", "target_fps", preset["target_fps"]))
	target_fps = 30 if raw_fps <= 30 else 60
	show_fps_counter = bool(cfg.get_value("graphics", "show_fps_counter", true))
	hud_control_layout.clear()
	if cfg.has_section("hud_layout"):
		for key_name: String in cfg.get_section_keys("hud_layout"):
			var raw: Variant = cfg.get_value("hud_layout", key_name, {})
			if raw is Dictionary:
				var d := raw as Dictionary
				hud_control_layout[key_name] = {
					"dx": clampf(float(d.get("dx", 0.0)), -1800.0, 1800.0),
					"dy": clampf(float(d.get("dy", 0.0)), -1100.0, 1100.0),
					"scale": clampf(float(d.get("scale", 1.0)), 0.55, 1.85),
					"opacity": clampf(float(d.get("opacity", 1.0)), 0.25, 1.0),
				}
	_effective_render_scale = render_scale

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("graphics", "quality_preset", quality_preset)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "dynamic_resolution", dynamic_resolution)
	cfg.set_value("graphics", "target_fps", target_fps)
	cfg.set_value("graphics", "show_fps_counter", show_fps_counter)
	if cfg.has_section("hud_layout"):
		cfg.erase_section("hud_layout")
	for ctrl_id_v: Variant in hud_control_layout.keys():
		var cid := str(ctrl_id_v)
		cfg.set_value("hud_layout", cid, hud_control_layout[ctrl_id_v])
	cfg.save(SETTINGS_PATH)

func get_control_layout(ctrl_id: String) -> Dictionary:
	if hud_control_layout.has(ctrl_id):
		var copy := (hud_control_layout[ctrl_id] as Dictionary).duplicate()
		if not copy.has("opacity"):
			copy["opacity"] = 1.0
		return copy
	return {"dx": 0.0, "dy": 0.0, "scale": 1.0, "opacity": 1.0}

func set_control_layout(ctrl_id: String, dx: float, dy: float, scale_val: float, save_now: bool = false, opacity_val: float = -1.0) -> void:
	var final_op := 1.0
	if opacity_val >= 0.0:
		final_op = clampf(opacity_val, 0.25, 1.0)
	elif hud_control_layout.has(ctrl_id):
		final_op = clampf(float((hud_control_layout[ctrl_id] as Dictionary).get("opacity", 1.0)), 0.25, 1.0)
	hud_control_layout[ctrl_id] = {
		"dx": clampf(dx, -1800.0, 1800.0),
		"dy": clampf(dy, -1100.0, 1100.0),
		"scale": clampf(scale_val, 0.55, 1.85),
		"opacity": final_op,
	}
	if save_now:
		save_settings()
	emit_signal("hud_layout_changed")

func reset_all_control_layouts(save_now: bool = true) -> void:
	hud_control_layout.clear()
	if save_now:
		save_settings()
	emit_signal("hud_layout_changed")

func set_preset(new_quality: int, save_now: bool = true) -> void:
	quality_preset = clampi(new_quality, GraphicsPresets.Quality.LOW, GraphicsPresets.Quality.ULTRA)
	var preset := GraphicsPresets.get_preset_data(quality_preset)
	render_scale = float(preset["render_scale"])
	_effective_render_scale = render_scale
	_low_fps_streak = 0
	_high_fps_streak = 0
	target_fps = int(preset["target_fps"])
	apply_graphics_settings()
	if save_now:
		save_settings()

func set_custom_render_scale(value: float) -> void:
	render_scale = clampf(value, 0.45, 1.0)
	_effective_render_scale = render_scale
	_low_fps_streak = 0
	_high_fps_streak = 0
	apply_graphics_settings()
	save_settings()

func set_dynamic_resolution(enabled: bool) -> void:
	dynamic_resolution = enabled
	_effective_render_scale = render_scale
	_low_fps_streak = 0
	_high_fps_streak = 0
	apply_graphics_settings()
	save_settings()

func set_target_fps(fps: int) -> void:
	target_fps = 30 if fps <= 30 else 60
	_low_fps_streak = 0
	_high_fps_streak = 0
	apply_graphics_settings()
	save_settings()

func set_show_fps(enabled: bool) -> void:
	show_fps_counter = enabled
	save_settings()
	emit_signal("graphics_applied", quality_preset)

func apply_graphics_settings() -> void:
	var preset := GraphicsPresets.get_preset_data(quality_preset)
	var root_vp := get_viewport()
	if root_vp != null:
		root_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root_vp.scaling_3d_scale = get_effective_render_scale()
		root_vp.msaa_3d = int(preset["msaa_3d"]) as Viewport.MSAA
		root_vp.use_occlusion_culling = true
		root_vp.screen_space_aa = int(preset.get("screen_space_aa", Viewport.SCREEN_SPACE_AA_DISABLED)) as Viewport.ScreenSpaceAA

	RenderingServer.directional_shadow_atlas_set_size(int(preset["shadow_size"]), true)
	var shadow_q := int(preset.get("soft_shadow_quality", RenderingServer.SHADOW_QUALITY_HARD))
	RenderingServer.directional_soft_shadow_filter_set_quality(shadow_q as RenderingServer.ShadowQuality)

	var new_tex_tier := 0 if quality_preset <= GraphicsPresets.Quality.LOW else (2 if quality_preset >= GraphicsPresets.Quality.ULTRA else 1)
	if _last_tex_tier != -1 and _last_tex_tier != new_tex_tier:
		NusantaraVehicleTextures.clear_cache()
	_last_tex_tier = new_tex_tier

	Engine.max_fps = target_fps
	emit_signal("graphics_applied", quality_preset)
