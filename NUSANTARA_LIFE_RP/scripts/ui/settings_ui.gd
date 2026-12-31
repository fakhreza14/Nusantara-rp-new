class_name NusantaraSettingsPanel
extends PanelContainer

## Panel Pengaturan Grafis (LOW/MEDIUM/HIGH/ULTRA), Audio, dan Info Perangkat Android.

signal closed
signal open_hud_editor_requested

@onready var btn_close: Button = $Margin/VBox/HeaderRow/BtnClose
@onready var btn_low: Button = $Margin/VBox/ScrollContainer/Content/PresetRow/BtnLow
@onready var btn_medium: Button = $Margin/VBox/ScrollContainer/Content/PresetRow/BtnMedium
@onready var btn_high: Button = $Margin/VBox/ScrollContainer/Content/PresetRow/BtnHigh
@onready var btn_ultra: Button = $Margin/VBox/ScrollContainer/Content/PresetRow/BtnUltra
@onready var preset_desc_label: Label = $Margin/VBox/ScrollContainer/Content/PresetDescLabel
@onready var render_scale_value: Label = $Margin/VBox/ScrollContainer/Content/RenderScaleHeader/RenderScaleValue
@onready var check_dyn_res: CheckButton = $Margin/VBox/ScrollContainer/Content/RenderScaleHeader/CheckDynRes
@onready var render_scale_slider: HSlider = $Margin/VBox/ScrollContainer/Content/RenderScaleSlider
@onready var btn_fps_30: Button = $Margin/VBox/ScrollContainer/Content/FpsRow/BtnFps30
@onready var btn_fps_60: Button = $Margin/VBox/ScrollContainer/Content/FpsRow/BtnFps60
@onready var check_show_fps: CheckButton = $Margin/VBox/ScrollContainer/Content/FpsRow/CheckShowFps
@onready var master_val: Label = $Margin/VBox/ScrollContainer/Content/MasterHeader/MasterVal
@onready var master_slider: HSlider = $Margin/VBox/ScrollContainer/Content/MasterSlider
@onready var music_val: Label = $Margin/VBox/ScrollContainer/Content/MusicHeader/MusicVal
@onready var music_slider: HSlider = $Margin/VBox/ScrollContainer/Content/MusicSlider
@onready var sfx_val: Label = $Margin/VBox/ScrollContainer/Content/SfxHeader/SfxVal
@onready var sfx_slider: HSlider = $Margin/VBox/ScrollContainer/Content/SfxSlider
@onready var device_info_label: Label = $Margin/VBox/ScrollContainer/Content/DeviceInfoLabel

func _ready() -> void:
	add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	UIThemeHelper.style_button(btn_close, false)
	TouchScrollHelper.attach($Margin/VBox/ScrollContainer as ScrollContainer, false)

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		emit_signal("closed")
	)

	btn_low.pressed.connect(func() -> void: _pick_preset(GraphicsPresets.Quality.LOW))
	btn_medium.pressed.connect(func() -> void: _pick_preset(GraphicsPresets.Quality.MEDIUM))
	btn_high.pressed.connect(func() -> void: _pick_preset(GraphicsPresets.Quality.HIGH))
	btn_ultra.pressed.connect(func() -> void: _pick_preset(GraphicsPresets.Quality.ULTRA))

	render_scale_slider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_custom_render_scale(v)
		var pct := roundi(v * 100.0)
		render_scale_value.text = ("%d%% (Auto)" % pct) if SettingsManager.dynamic_resolution else ("%d%%" % pct)
	)
	check_dyn_res.toggled.connect(func(on: bool) -> void:
		AudioManager.play_ui_click()
		SettingsManager.set_dynamic_resolution(on)
		_sync_ui()
	)

	btn_fps_30.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SettingsManager.set_target_fps(30)
		_sync_ui()
	)
	btn_fps_60.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SettingsManager.set_target_fps(60)
		_sync_ui()
	)
	check_show_fps.toggled.connect(func(on: bool) -> void:
		AudioManager.play_ui_click()
		SettingsManager.set_show_fps(on)
	)

	master_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_master_volume(v)
		master_val.text = "%d%%" % int(round(v * 100.0))
	)
	music_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_music_volume(v)
		music_val.text = "%d%%" % int(round(v * 100.0))
	)
	sfx_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_sfx_volume(v)
		sfx_val.text = "%d%%" % int(round(v * 100.0))
	)
	_build_hud_layout_button()

func _build_hud_layout_button() -> void:
	var content := $Margin/VBox/ScrollContainer/Content as VBoxContainer
	if content == null or content.has_node("BtnEditHudLayout"):
		return
	var sep := HSeparator.new()
	sep.name = "HudLayoutSep"
	content.add_child(sep)
	var heading := Label.new()
	heading.name = "HudLayoutHeading"
	heading.text = "KONTROL & TATA LETAK HUD"
	heading.add_theme_font_size_override("font_size", 16)
	heading.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	content.add_child(heading)
	var btn := Button.new()
	btn.name = "BtnEditHudLayout"
	btn.text = "ATUR POSISI & UKURAN KONTROL HUD"
	btn.custom_minimum_size = Vector2(0, 52)
	UIThemeHelper.style_button(btn, true)
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		emit_signal("open_hud_editor_requested")
	)
	content.add_child(btn)
	if device_info_label != null and device_info_label.get_parent() == content:
		var dev_idx := device_info_label.get_index()
		content.move_child(sep, dev_idx)
		content.move_child(heading, dev_idx + 1)
		content.move_child(btn, dev_idx + 2)

func open_panel() -> void:
	_sync_ui()
	_update_device_info()
	visible = true

func _pick_preset(q: int) -> void:
	AudioManager.play_ui_click()
	SettingsManager.set_preset(q)
	_sync_ui()

func _sync_ui() -> void:
	var q := SettingsManager.quality_preset
	UIThemeHelper.style_button(btn_low, q == GraphicsPresets.Quality.LOW)
	UIThemeHelper.style_button(btn_medium, q == GraphicsPresets.Quality.MEDIUM)
	UIThemeHelper.style_button(btn_high, q == GraphicsPresets.Quality.HIGH)
	UIThemeHelper.style_button(btn_ultra, q == GraphicsPresets.Quality.ULTRA)

	var p := GraphicsPresets.get_preset_data(q)
	preset_desc_label.text = "%s — MSAA: %s, Bayangan: %dpx" % [
		p["label"],
		"Mati" if int(p["msaa_3d"]) == 0 else ("2x" if int(p["msaa_3d"]) == 1 else "4x"),
		int(p["shadow_size"])
	]

	check_dyn_res.set_pressed_no_signal(SettingsManager.dynamic_resolution)
	render_scale_slider.set_value_no_signal(SettingsManager.render_scale)
	var eff_pct := roundi(SettingsManager.get_effective_render_scale() * 100.0)
	render_scale_value.text = ("%d%% (Auto)" % eff_pct) if SettingsManager.dynamic_resolution else ("%d%%" % eff_pct)

	UIThemeHelper.style_button(btn_fps_30, SettingsManager.target_fps <= 30)
	UIThemeHelper.style_button(btn_fps_60, SettingsManager.target_fps > 30)
	check_show_fps.set_pressed_no_signal(SettingsManager.show_fps_counter)

	master_slider.set_value_no_signal(AudioManager.master_volume)
	master_val.text = "%d%%" % int(round(AudioManager.master_volume * 100.0))
	music_slider.set_value_no_signal(AudioManager.music_volume)
	music_val.text = "%d%%" % int(round(AudioManager.music_volume * 100.0))
	sfx_slider.set_value_no_signal(AudioManager.sfx_volume)
	sfx_val.text = "%d%%" % int(round(AudioManager.sfx_volume * 100.0))

func _update_device_info() -> void:
	var adapter := RenderingServer.get_video_adapter_name()
	var win_size := DisplayServer.window_get_size()
	device_info_label.text = "Perangkat: %s | GPU: %s | Resolusi: %dx%d | Skala Aktif: %d%%" % [
		OS.get_name(),
		adapter if not adapter.is_empty() else "Mobile Renderer",
		win_size.x,
		win_size.y,
		int(round(SettingsManager.get_effective_render_scale() * 100.0))
	]
