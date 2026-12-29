extends Control

## Controller Lobi Pemilihan Karakter bergaya City RP (Ultra-Ringan 2D).
## Mengikuti tata letak referensi: pill minimalis di atas, kartu profil vertikal ramping di kiri,
## serta dok slot karakter kompak di tengah bawah dengan tombol aksi hijau emerald.

const DiagLog := preload("res://scripts/core/diag_log.gd")

@onready var city_bg: TextureRect = $CityBgClip/CityBgTexture

@onready var brand_pill: PanelContainer = $TopBar/TopHBox/BrandPill
@onready var fps_label: Label = $TopBar/TopHBox/FpsLabel
@onready var slot_count_pill: PanelContainer = $TopBar/TopHBox/SlotCountPill
@onready var slot_count_lbl: Label = $TopBar/TopHBox/SlotCountPill/SlotCountHBox/SlotCountLabel
@onready var camera_pill: PanelContainer = $TopBar/TopHBox/CameraPill
@onready var cam_label: Label = $TopBar/TopHBox/CameraPill/CamHBox/CamLabel
@onready var btn_cam_prev: Button = $TopBar/TopHBox/CameraPill/CamHBox/BtnCamPrev
@onready var btn_cam_next: Button = $TopBar/TopHBox/CameraPill/CamHBox/BtnCamNext

@onready var char_info_card: PanelContainer = $CharacterInfoCard
@onready var avatar_badge: PanelContainer = $CharacterInfoCard/CardVBox/HeaderRow/AvatarBadge
@onready var avatar_initial_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/AvatarBadge/AvatarInitial
@onready var char_name_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/CharNameLabel
@onready var job_tag: PanelContainer = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/TagRow/JobTag
@onready var job_tag_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/TagRow/JobTag/JobTagLabel
@onready var gender_tag: PanelContainer = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/TagRow/GenderTag
@onready var gender_tag_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/TagRow/GenderTag/GenderTagLabel
@onready var level_pill: PanelContainer = $CharacterInfoCard/CardVBox/HeaderRow/LevelPill
@onready var level_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/LevelPill/LevelLabel
@onready var cash_box: PanelContainer = $CharacterInfoCard/CardVBox/MoneyRow/CashBox
@onready var cash_lbl: Label = $CharacterInfoCard/CardVBox/MoneyRow/CashBox/CashVBox/CashLabel
@onready var bank_box: PanelContainer = $CharacterInfoCard/CardVBox/MoneyRow/BankBox
@onready var bank_lbl: Label = $CharacterInfoCard/CardVBox/MoneyRow/BankBox/BankVBox/BankLabel
@onready var job_value_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/JobCol/JobValue
@onready var server_value_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/ServerCol/ServerValue
@onready var account_type_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/SessionCol/AccountTypeLabel
@onready var spawn_value_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/SpawnCol/SpawnValue
@onready var btn_tab_properties: Button = $CharacterInfoCard/CardVBox/TabRow/BtnTabProperties
@onready var btn_tab_vehicles: Button = $CharacterInfoCard/CardVBox/TabRow/BtnTabVehicles
@onready var asset_scroll: ScrollContainer = $CharacterInfoCard/CardVBox/AssetScroll
@onready var asset_list: VBoxContainer = $CharacterInfoCard/CardVBox/AssetScroll/AssetList

@onready var bottom_dock: PanelContainer = $BottomDock
@onready var slots_scroll: ScrollContainer = $BottomDock/DockVBox/SlotsScroll
@onready var slots_row: HBoxContainer = $BottomDock/DockVBox/SlotsScroll/SlotsRow
@onready var server_chip_btn: Button = $BottomDock/DockVBox/ActionRow/ServerChipButton
@onready var account_btn: Button = $BottomDock/DockVBox/ActionRow/AccountButton
@onready var btn_settings: Button = $BottomDock/DockVBox/ActionRow/BtnSettings
@onready var btn_exit: Button = $BottomDock/DockVBox/ActionRow/BtnExit
@onready var hint_lbl: Label = $BottomDock/DockVBox/ActionRow/HintLabel
@onready var btn_character: Button = $BottomDock/DockVBox/ActionRow/BtnCharacter
@onready var btn_play_world: Button = $BottomDock/DockVBox/ActionRow/BtnPlayWorld
@onready var version_watermark: Label = $VersionWatermark

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var login_panel: NusantaraLoginPanel = $LoginPanel
@onready var character_panel: NusantaraCharacterSelectPanel = $CharacterSelectPanel
@onready var server_panel: NusantaraServerSelectPanel = $ServerSelectPanel
@onready var settings_panel: NusantaraSettingsPanel = $SettingsPanel

@onready var info_modal: PanelContainer = $InfoModal
@onready var info_title: Label = $InfoModal/Margin/VBox/TitleLabel
@onready var info_body: Label = $InfoModal/Margin/VBox/BodyLabel
@onready var info_btn_confirm: Button = $InfoModal/Margin/VBox/BtnRow/BtnConfirm
@onready var info_btn_cancel: Button = $InfoModal/Margin/VBox/BtnRow/BtnCancel

const COL_GLASS_PILL := Color(0.05, 0.07, 0.10, 0.72)
const COL_GLASS_CARD := Color(0.05, 0.07, 0.10, 0.78)
const COL_GLASS_DOCK := Color(0.05, 0.07, 0.10, 0.84)
const COL_BORDER_SOFT := Color(1.0, 1.0, 1.0, 0.12)
const COL_INSET_BG := Color(0.10, 0.13, 0.17, 0.62)
const COL_MINT := Color(0.09, 0.91, 0.62, 1.0)
const COL_MINT_DARK := Color(0.02, 0.14, 0.10, 1.0)

const CAMERA_PRESETS: Array[Dictionary] = [
	{"name": "Alun-Alun Kota", "offset": Vector2(30.0, 8.0)},
	{"name": "Jalan Protokol", "offset": Vector2(-64.0, -6.0)},
	{"name": "Panorama Skyline", "offset": Vector2(-10.0, 28.0)},
]

const DIAG_MODE_ENABLED := true

var _pending_exit: bool = false
var _entering_world: bool = false
var _active_asset_tab: String = "properties"
var _cam_preset_idx: int = 0
var _drift_time: float = 0.0
var _current_bg_offset: Vector2 = Vector2(30.0, 8.0)
var _last_fps_shown: int = -1
var _last_slot_tap_idx: int = -1
var _last_slot_tap_msec: int = 0
var _last_discovered_count: int = 0

var _diag_btn: Button = null
var _diag_dot: ColorRect = null
var _diag_modal: PanelContainer = null
var _diag_tab_trace: Button = null
var _diag_tab_godot: Button = null
var _diag_text: TextEdit = null
var _diag_status_lbl: Label = null
var _diag_active_tab: String = "trace"
var _godot_log_has_err: bool = false

func _ready() -> void:
	GameManager.current_state = GameManager.GameState.MAIN_MENU
	get_tree().paused = false
	_apply_styles()
	_build_diag_ui()
	_connect_signals()
	TouchScrollHelper.attach(asset_scroll, false)
	TouchScrollHelper.attach(slots_scroll, true)
	version_watermark.text = "Nusantara Life RP • %s" % UpdateManager.get_version_label()
	_close_all_modals()
	_update_camera_label()
	DiagLog.info("Lobby", "Lobi siap. logged_in=%s, online_ready=%s" % [str(GameManager.is_logged_in), str(NetworkManager.is_online_ready())])
	_godot_log_has_err = DiagLog.godot_log_has_errors()
	if _godot_log_has_err:
		DiagLog.warn("Lobby", "Ditemukan ERROR/SCRIPT ERROR di user://logs/godot.log — ketuk LOG untuk melihat.")
	_refresh_hud()
	_update_diag_badge()

	if not GameManager.is_logged_in:
		var discovered := GameManager.discover_all_saved_slots()
		_last_discovered_count = discovered.size()
		DiagLog.info("Lobby", "Karakter tersimpan terdeteksi: %d" % _last_discovered_count)
		if discovered.is_empty():
			_open_modal(login_panel)
		else:
			hint_lbl.text = "Ketuk kartu karakter Anda untuk langsung masuk!"

func _make_style(bg: Color, border: Color, radius: int = 10, border_w: int = 1, pad_l: int = 12, pad_r: int = 12, pad_t: int = 6, pad_b: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_l
	sb.content_margin_right = pad_r
	sb.content_margin_top = pad_t
	sb.content_margin_bottom = pad_b
	return sb

func _style_btn(btn: Button, bg: Color, border: Color, fg: Color, radius: int = 8, border_w: int = 1, pad_h: int = 10, pad_v: int = 5) -> void:
	var n := _make_style(bg, border, radius, border_w, pad_h, pad_h, pad_v, pad_v)
	var h := _make_style(bg.lightened(0.09), border.lightened(0.16), radius, border_w, pad_h, pad_h, pad_v, pad_v)
	var p := _make_style(bg.darkened(0.09), border, radius, border_w, pad_h, pad_h, pad_v, pad_v)
	var d := _make_style(Color(bg.r, bg.g, bg.b, 0.45), Color(border.r, border.g, border.b, 0.25), radius, border_w, pad_h, pad_h, pad_v, pad_v)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.55))

func _apply_styles() -> void:
	brand_pill.add_theme_stylebox_override("panel", _make_style(COL_GLASS_PILL, COL_BORDER_SOFT, 10, 1, 16, 16, 8, 8))
	slot_count_pill.add_theme_stylebox_override("panel", _make_style(COL_GLASS_PILL, COL_BORDER_SOFT, 10, 1, 14, 14, 8, 8))
	camera_pill.add_theme_stylebox_override("panel", _make_style(COL_GLASS_PILL, COL_BORDER_SOFT, 10, 1, 8, 8, 5, 5))

	_style_btn(btn_cam_prev, Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), Color(0.92, 0.96, 0.99), 7, 1, 6, 2)
	_style_btn(btn_cam_next, Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), Color(0.92, 0.96, 0.99), 7, 1, 6, 2)

	char_info_card.add_theme_stylebox_override("panel", _make_style(COL_GLASS_CARD, COL_BORDER_SOFT, 16, 1, 20, 20, 20, 18))
	job_tag.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.10), 6, 1, 9, 9, 3, 3))
	gender_tag.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.10), 6, 1, 9, 9, 3, 3))
	level_pill.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.91, 0.62, 0.16), Color(0.09, 0.91, 0.62, 0.48), 999, 1, 11, 11, 5, 5))
	cash_box.add_theme_stylebox_override("panel", _make_style(COL_INSET_BG, Color(1, 1, 1, 0.08), 10, 1, 14, 14, 11, 11))
	bank_box.add_theme_stylebox_override("panel", _make_style(COL_INSET_BG, Color(1, 1, 1, 0.08), 10, 1, 14, 14, 11, 11))

	bottom_dock.add_theme_stylebox_override("panel", _make_style(COL_GLASS_DOCK, COL_BORDER_SOFT, 16, 1, 16, 16, 12, 12))
	_style_btn(server_chip_btn, Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.12), Color(0.86, 0.91, 0.95), 8, 1, 13, 6)
	_style_btn(account_btn, Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.12), Color(0.86, 0.91, 0.95), 8, 1, 13, 6)
	_style_btn(btn_settings, Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.12), Color(0.86, 0.91, 0.95), 8, 1, 13, 6)
	_style_btn(btn_exit, Color(0.90, 0.28, 0.30, 0.18), Color(0.90, 0.28, 0.30, 0.40), Color(1.0, 0.80, 0.80), 8, 1, 13, 6)
	_style_btn(btn_character, Color(0.11, 0.15, 0.20, 0.90), Color(1, 1, 1, 0.20), Color(0.94, 0.97, 1.0), 10, 1, 16, 8)
	_style_btn(btn_play_world, COL_MINT, Color(0.35, 0.98, 0.76, 0.95), COL_MINT_DARK, 10, 1, 18, 8)

	info_modal.add_theme_stylebox_override("panel", _make_style(COL_GLASS_DOCK, COL_MINT, 16, 2, 18, 18, 18, 18))
	_style_btn(info_btn_confirm, COL_MINT, Color(0.35, 0.98, 0.76, 0.95), COL_MINT_DARK, 10, 1, 16, 10)
	_style_btn(info_btn_cancel, Color(0.11, 0.15, 0.20, 0.90), COL_BORDER_SOFT, Color(0.94, 0.97, 1.0), 10, 1, 16, 10)

	_refresh_asset_tab_styles()

func _exit_tree() -> void:
	if GameManager.profile_updated.is_connected(_on_profile_updated):
		GameManager.profile_updated.disconnect(_on_profile_updated)
	if GameManager.slots_updated.is_connected(_on_slots_updated):
		GameManager.slots_updated.disconnect(_on_slots_updated)
	if GameManager.session_changed.is_connected(_on_session_changed):
		GameManager.session_changed.disconnect(_on_session_changed)
	if GameManager.server_selected.is_connected(_on_server_selected):
		GameManager.server_selected.disconnect(_on_server_selected)
	if GameManager.android_back_pressed.is_connected(_on_android_back):
		GameManager.android_back_pressed.disconnect(_on_android_back)
	if NetworkManager.connection_state_changed.is_connected(_on_net_state_changed):
		NetworkManager.connection_state_changed.disconnect(_on_net_state_changed)
	if RoleplayManager.economy_updated.is_connected(_on_economy_updated):
		RoleplayManager.economy_updated.disconnect(_on_economy_updated)

func _on_net_state_changed(_ok: bool, _msg: String) -> void:
	_refresh_hud()

func _on_profile_updated(_p: PlayerProfile) -> void:
	_refresh_hud()

func _on_slots_updated(_slots: Array, _active_idx: int) -> void:
	_refresh_hud()

func _on_session_changed(_ok: bool) -> void:
	_refresh_hud()

func _on_server_selected(_s: Dictionary) -> void:
	_refresh_hud()

func _on_economy_updated() -> void:
	_refresh_asset_list()

func _connect_signals() -> void:
	GameManager.profile_updated.connect(_on_profile_updated)
	GameManager.slots_updated.connect(_on_slots_updated)
	GameManager.session_changed.connect(_on_session_changed)
	GameManager.server_selected.connect(_on_server_selected)
	GameManager.android_back_pressed.connect(_on_android_back)
	NetworkManager.connection_state_changed.connect(_on_net_state_changed)
	RoleplayManager.economy_updated.connect(_on_economy_updated)

	btn_cam_prev.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_cam_preset_idx = posmod(_cam_preset_idx - 1, CAMERA_PRESETS.size())
		_update_camera_label()
	)
	btn_cam_next.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_cam_preset_idx = posmod(_cam_preset_idx + 1, CAMERA_PRESETS.size())
		_update_camera_label()
	)
	server_chip_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(server_panel)
	)
	account_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(login_panel)
	)
	btn_settings.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(settings_panel)
	)
	btn_tab_properties.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_active_asset_tab = "properties"
		_refresh_asset_tab_styles()
		_refresh_asset_list()
	)
	btn_tab_vehicles.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_active_asset_tab = "vehicles"
		_refresh_asset_tab_styles()
		_refresh_asset_list()
	)
	btn_character.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(character_panel)
	)
	btn_play_world.pressed.connect(_on_play_world_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)

	login_panel.closed.connect(func() -> void:
		_close_all_modals()
		_refresh_hud()
	)
	character_panel.closed.connect(func() -> void:
		_close_all_modals()
		_refresh_hud()
	)
	server_panel.closed.connect(_close_all_modals)
	settings_panel.closed.connect(_close_all_modals)

	info_btn_cancel.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_all_modals()
	)
	info_btn_confirm.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _pending_exit:
			GameManager.save_profile()
			get_tree().quit()
		else:
			_close_all_modals()
	)

func _update_camera_label() -> void:
	cam_label.text = str(CAMERA_PRESETS[_cam_preset_idx]["name"])

func _process(delta: float) -> void:
	_drift_time += delta
	if city_bg != null:
		var target_off: Vector2 = CAMERA_PRESETS[_cam_preset_idx]["offset"] as Vector2
		var sway := Vector2(sin(_drift_time * 0.16) * 14.0, cos(_drift_time * 0.12) * 6.0)
		_current_bg_offset = _current_bg_offset.lerp(target_off + sway, clampf(delta * 2.2, 0.0, 1.0))
		city_bg.offset_left = -90.0 + _current_bg_offset.x
		city_bg.offset_right = 90.0 + _current_bg_offset.x
		city_bg.offset_top = -50.0 + _current_bg_offset.y
		city_bg.offset_bottom = 50.0 + _current_bg_offset.y

	var show_fps := SettingsManager.show_fps_counter
	fps_label.visible = show_fps
	if show_fps:
		var fps := Engine.get_frames_per_second()
		if fps != _last_fps_shown:
			_last_fps_shown = fps
			fps_label.text = "%d FPS" % fps

func _refresh_asset_tab_styles() -> void:
	var prop_active := (_active_asset_tab == "properties")
	_style_btn(
		btn_tab_properties,
		Color(0.09, 0.91, 0.62, 0.16) if prop_active else Color(1, 1, 1, 0.04),
		Color(0.09, 0.91, 0.62, 0.45) if prop_active else Color(1, 1, 1, 0.08),
		COL_MINT if prop_active else Color(0.68, 0.75, 0.80),
		7,
		1,
		8,
		4
	)
	_style_btn(
		btn_tab_vehicles,
		Color(0.09, 0.91, 0.62, 0.16) if not prop_active else Color(1, 1, 1, 0.04),
		Color(0.09, 0.91, 0.62, 0.45) if not prop_active else Color(1, 1, 1, 0.08),
		COL_MINT if not prop_active else Color(0.68, 0.75, 0.80),
		7,
		1,
		8,
		4
	)

func _refresh_hud() -> void:
	var srv_name := str(GameManager.selected_server.get("name", "ID-JKT-01 • Nusantara Alpha"))
	var srv_short := srv_name.split("•")[0].strip_edges()
	server_value_lbl.text = srv_short

	var logged_in_ready := (GameManager.is_logged_in and GameManager.current_profile != null)
	var slots: Array[PlayerProfile] = []
	if logged_in_ready:
		slots = GameManager.get_character_slots()
	var discovered_entries: Array[Dictionary] = []
	if not logged_in_ready:
		discovered_entries = GameManager.discover_all_saved_slots()
	_last_discovered_count = discovered_entries.size()
	var shown_count := slots.size() if logged_in_ready else discovered_entries.size()
	var max_slots := WardrobeCatalog.MAX_CHARACTER_SLOTS
	slot_count_lbl.text = "%d / %d SLOTS" % [shown_count, max_slots]

	var net_ok := NetworkManager.is_online_ready()
	# Sembunyikan tombol login akun setelah login pertama berhasil
	account_btn.visible = not logged_in_ready

	if logged_in_ready:
		var p := GameManager.current_profile
		char_name_lbl.text = p.character_name
		job_tag_lbl.text = p.job_title
		gender_tag_lbl.text = p.gender
		level_lbl.text = "Lv.%d" % p.level
		cash_lbl.text = GameManager.format_rupiah(p.cash)
		bank_lbl.text = GameManager.format_rupiah(p.bank_balance)
		job_value_lbl.text = p.job_title
		var role_tag := "Tamu" if p.is_guest else ("Admin" if p.is_admin else "Warga")
		account_type_lbl.text = ("Online • %s" % role_tag) if net_ok else "Menghubungkan..."
		spawn_value_lbl.text = "Koordinat Akhir" if GameManager.get_saved_checkpoint().get("valid", false) else "Taman Kota"

		var initial := p.character_name.strip_edges().substr(0, 1).to_upper()
		avatar_initial_lbl.text = initial if not initial.is_empty() else "W"
		var shirt_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, p.shirt_color_index)
		avatar_badge.add_theme_stylebox_override("panel", _make_style(shirt_col.darkened(0.22), COL_MINT, 999, 2, 0, 0, 0, 0))

		var short_name := p.character_name.split(" ")[0]
		if short_name.length() > 12:
			short_name = short_name.substr(0, 10) + "…"
		if not _entering_world:
			btn_play_world.text = "▶ Masuk sbg " + short_name
			btn_play_world.disabled = false
		hint_lbl.text = "Ketuk 2x kartu untuk masuk cepat" if net_ok else "Menghubungkan ke server online..."
	elif not discovered_entries.is_empty():
		var preview_p := discovered_entries[0].get("profile") as PlayerProfile
		if preview_p != null:
			char_name_lbl.text = preview_p.character_name
			job_tag_lbl.text = preview_p.job_title
			gender_tag_lbl.text = preview_p.gender
			level_lbl.text = "Lv.%d" % preview_p.level
			cash_lbl.text = GameManager.format_rupiah(preview_p.cash)
			bank_lbl.text = GameManager.format_rupiah(preview_p.bank_balance)
			job_value_lbl.text = preview_p.job_title
			var init_p := preview_p.character_name.strip_edges().substr(0, 1).to_upper()
			avatar_initial_lbl.text = init_p if not init_p.is_empty() else "W"
			var sc_p: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, preview_p.shirt_color_index)
			avatar_badge.add_theme_stylebox_override("panel", _make_style(sc_p.darkened(0.22), COL_MINT, 999, 2, 0, 0, 0, 0))
			var sn := preview_p.character_name.split(" ")[0]
			if sn.length() > 12:
				sn = sn.substr(0, 10) + "…"
			if not _entering_world:
				btn_play_world.text = "▶ Masuk sbg " + sn
				btn_play_world.disabled = false
		account_type_lbl.text = "Tersimpan • Pilih" if net_ok else "Menghubungkan..."
		spawn_value_lbl.text = "Taman Kota"
		hint_lbl.text = "Karakter ditemukan! Ketuk kartu atau tekan Masuk"
	else:
		char_name_lbl.text = "Belum Masuk"
		job_tag_lbl.text = "Tamu"
		gender_tag_lbl.text = "-"
		level_lbl.text = "Lv.-"
		cash_lbl.text = "Rp 0"
		bank_lbl.text = "Rp 0"
		job_value_lbl.text = "-"
		account_type_lbl.text = "Belum Aktif" if net_ok else "Menghubungkan..."
		spawn_value_lbl.text = "Taman Kota"
		avatar_initial_lbl.text = "?"
		avatar_badge.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.18, 0.24, 0.90), COL_BORDER_SOFT, 999, 2, 0, 0, 0, 0))
		if not _entering_world:
			btn_play_world.text = "▶ Masuk Akun"
			btn_play_world.disabled = false
		hint_lbl.text = "Pilih Login atau Guest untuk bermain"

	_rebuild_slot_cards(slots, max_slots, discovered_entries)
	_refresh_asset_list()

func _refresh_asset_list() -> void:
	var house_count := RoleplayManager.owned_houses.size()
	var veh_count := RoleplayManager.owned_vehicles.size()
	btn_tab_properties.text = "Properti  %d" % house_count
	btn_tab_vehicles.text = "Kendaraan  %d" % veh_count

	for ch: Node in asset_list.get_children():
		asset_list.remove_child(ch)
		ch.queue_free()

	if _active_asset_tab == "properties":
		asset_list.alignment = BoxContainer.ALIGNMENT_CENTER if house_count == 0 else BoxContainer.ALIGNMENT_BEGIN
		if house_count == 0:
			_add_asset_empty("Belum ada properti dimiliki")
		else:
			for h_name: String in RoleplayManager.owned_houses:
				_add_asset_row(h_name, "Dimiliki")
	else:
		asset_list.alignment = BoxContainer.ALIGNMENT_CENTER if veh_count == 0 else BoxContainer.ALIGNMENT_BEGIN
		if veh_count == 0:
			_add_asset_empty("Belum ada kendaraan dimiliki")
		else:
			for v_type: int in RoleplayManager.owned_vehicles:
				var v_name := _get_vehicle_catalog_name(v_type)
				var plate := RoleplayManager.get_owned_vehicle_plate(v_type)
				_add_asset_row(v_name, plate if not plate.is_empty() else "Aktif")

func _get_vehicle_catalog_name(v_type: int) -> String:
	for entry: Dictionary in RoleplayManager.VEHICLE_CATALOG:
		if int(entry.get("type", -1)) == v_type:
			return str(entry.get("name", "Kendaraan"))
	return "Kendaraan #%d" % v_type

func _add_asset_empty(msg: String) -> void:
	var lbl := Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(0, 140)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.60, 0.68, 0.74, 0.88))
	asset_list.add_child(lbl)

func _add_asset_row(title: String, sub: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), 10, 1, 14, 14, 10, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.add_theme_font_size_override("font_size", 16)
	t_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	var s_lbl := Label.new()
	s_lbl.text = sub
	s_lbl.add_theme_font_size_override("font_size", 14)
	s_lbl.add_theme_color_override("font_color", COL_MINT)
	row.add_child(t_lbl)
	row.add_child(s_lbl)
	card.add_child(row)
	asset_list.add_child(card)

func _clear_slots_row() -> void:
	for ch: Node in slots_row.get_children():
		slots_row.remove_child(ch)
		ch.queue_free()

func _make_slot_card(prof: PlayerProfile, is_active: bool, on_tap: Callable) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(304, 88)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bg := Color(0.09, 0.91, 0.62, 0.16) if is_active else Color(1, 1, 1, 0.06)
	var brd := Color(0.09, 0.91, 0.62, 0.88) if is_active else Color(1, 1, 1, 0.14)
	card.add_theme_stylebox_override("panel", _make_style(bg, brd, 12, 2 if is_active else 1, 0, 0, 0, 0))

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)

	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(48, 48)
	av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shirt_c: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, prof.shirt_color_index)
	av.add_theme_stylebox_override("panel", _make_style(shirt_c.darkened(0.22), COL_MINT if is_active else COL_BORDER_SOFT, 999, 2 if is_active else 1, 0, 0, 0, 0))
	var av_lbl := Label.new()
	var init_c := prof.character_name.strip_edges().substr(0, 1).to_upper()
	av_lbl.text = init_c if not init_c.is_empty() else "W"
	av_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av_lbl.add_theme_font_size_override("font_size", 20)
	av_lbl.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	av_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.add_child(av_lbl)
	row.add_child(av)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)

	var top_r := HBoxContainer.new()
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm_lbl := Label.new()
	nm_lbl.text = prof.character_name
	nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm_lbl.add_theme_font_size_override("font_size", 16)
	nm_lbl.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
	nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lv_l := Label.new()
	lv_l.text = "Lv.%d" % prof.level
	lv_l.add_theme_font_size_override("font_size", 13)
	lv_l.add_theme_color_override("font_color", COL_MINT)
	lv_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(nm_lbl)
	top_r.add_child(lv_l)

	var jb_lbl := Label.new()
	jb_lbl.text = prof.job_title
	jb_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	jb_lbl.add_theme_font_size_override("font_size", 13)
	jb_lbl.add_theme_color_override("font_color", Color(0.70, 0.77, 0.83))
	jb_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mn_lbl := Label.new()
	mn_lbl.text = "%s • %s" % [GameManager.format_rupiah(prof.cash), GameManager.format_rupiah(prof.bank_balance)]
	mn_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mn_lbl.add_theme_font_size_override("font_size", 12)
	mn_lbl.add_theme_color_override("font_color", Color(0.32, 0.92, 0.67) if is_active else Color(0.60, 0.68, 0.74))
	mn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	col.add_child(top_r)
	col.add_child(jb_lbl)
	col.add_child(mn_lbl)
	row.add_child(col)
	pad.add_child(row)
	card.add_child(pad)

	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", _make_style(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 12, 0, 0, 0, 0, 0))
	hit.add_theme_stylebox_override("pressed", _make_style(Color(0.09, 0.91, 0.62, 0.14), Color(0, 0, 0, 0), 12, 0, 0, 0, 0, 0))
	hit.pressed.connect(on_tap)
	card.add_child(hit)
	return card

func _rebuild_slot_cards(slots: Array[PlayerProfile], max_slots: int, discovered_entries: Array[Dictionary] = []) -> void:
	_clear_slots_row()
	var shown_slots := 0

	if not slots.is_empty():
		shown_slots = slots.size()
		for i in range(slots.size()):
			var prof := slots[i]
			var is_active := (GameManager.current_profile != null and i == GameManager.active_slot_index)
			var idx_cap := i
			var card := _make_slot_card(prof, is_active, func() -> void:
				AudioManager.play_ui_click()
				var now := Time.get_ticks_msec()
				var is_double := (_last_slot_tap_idx == idx_cap and (now - _last_slot_tap_msec) <= 380)
				_last_slot_tap_idx = idx_cap
				_last_slot_tap_msec = now
				GameManager.switch_character_slot(idx_cap)
				if is_double:
					call_deferred("_on_play_world_pressed")
			)
			slots_row.add_child(card)
	elif not discovered_entries.is_empty():
		shown_slots = discovered_entries.size()
		for i in range(discovered_entries.size()):
			var entry: Dictionary = discovered_entries[i]
			var prof := entry.get("profile") as PlayerProfile
			if prof == null:
				continue
			var entry_cap := entry
			var idx_cap := i
			var card := _make_slot_card(prof, i == 0, func() -> void:
				AudioManager.play_ui_click()
				var now := Time.get_ticks_msec()
				var is_double := (_last_slot_tap_idx == idx_cap and (now - _last_slot_tap_msec) <= 380)
				_last_slot_tap_idx = idx_cap
				_last_slot_tap_msec = now
				GameManager.activate_discovered_character(entry_cap)
				if is_double:
					call_deferred("_on_play_world_pressed")
			)
			slots_row.add_child(card)

	if shown_slots < max_slots:
		var create_card := PanelContainer.new()
		create_card.custom_minimum_size = Vector2(246, 88)
		create_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		create_card.add_theme_stylebox_override("panel", _make_style(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.16), 12, 1, 0, 0, 0, 0))
		var cpad := MarginContainer.new()
		cpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cpad.add_theme_constant_override("margin_left", 14)
		cpad.add_theme_constant_override("margin_right", 14)
		cpad.add_theme_constant_override("margin_top", 10)
		cpad.add_theme_constant_override("margin_bottom", 10)
		var crow := HBoxContainer.new()
		crow.alignment = BoxContainer.ALIGNMENT_CENTER
		crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crow.add_theme_constant_override("separation", 10)
		var plus_l := Label.new()
		plus_l.text = "+"
		plus_l.add_theme_font_size_override("font_size", 28)
		plus_l.add_theme_color_override("font_color", COL_MINT)
		plus_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cv := VBoxContainer.new()
		cv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ct := Label.new()
		ct.text = "Buat Karakter"
		ct.add_theme_font_size_override("font_size", 16)
		ct.add_theme_color_override("font_color", Color(0.93, 0.96, 0.99))
		ct.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cs := Label.new()
		cs.text = "Slot %d dari %d" % [shown_slots + 1, max_slots]
		cs.add_theme_font_size_override("font_size", 13)
		cs.add_theme_color_override("font_color", Color(0.60, 0.68, 0.76))
		cs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ct)
		cv.add_child(cs)
		crow.add_child(plus_l)
		crow.add_child(cv)
		cpad.add_child(crow)
		create_card.add_child(cpad)

		var create_hit := Button.new()
		create_hit.flat = true
		create_hit.focus_mode = Control.FOCUS_NONE
		create_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		create_hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		create_hit.add_theme_stylebox_override("hover", _make_style(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 12, 0, 0, 0, 0, 0))
		create_hit.add_theme_stylebox_override("pressed", _make_style(Color(0.09, 0.91, 0.62, 0.14), Color(0, 0, 0, 0), 12, 0, 0, 0, 0, 0))
		create_hit.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_open_modal(character_panel)
		)
		create_card.add_child(create_hit)
		slots_row.add_child(create_card)

func _open_modal(target: Control) -> void:
	_close_all_modals()
	dim_overlay.visible = true
	if target.has_method("open_panel"):
		target.call("open_panel")
	else:
		target.visible = true

func _close_all_modals() -> void:
	_pending_exit = false
	dim_overlay.visible = false
	login_panel.visible = false
	character_panel.visible = false
	server_panel.visible = false
	settings_panel.visible = false
	info_modal.visible = false
	if _diag_modal != null:
		_diag_modal.visible = false

func _on_play_world_pressed() -> void:
	DiagLog.info("PlayBtn", "Tombol Masuk Kota ditekan (entering=%s, logged_in=%s, online_ready=%s)." % [
		str(_entering_world),
		str(GameManager.is_logged_in),
		str(NetworkManager.is_online_ready()),
	])
	if _entering_world:
		DiagLog.warn("PlayBtn", "Diabaikan karena transisi sedang berjalan (_entering_world=true).")
		hint_lbl.text = "Sedang memproses transisi — ketuk LOG jika macet."
		_update_diag_badge()
		return
	AudioManager.play_ui_click()
	if not NetworkManager.is_online_ready():
		var net_msg := "Koneksi belum siap (phase=%d, attempt=%d) — mencoba ulang..." % [NetworkManager.connection_phase, NetworkManager.reconnect_attempt]
		DiagLog.warn("PlayBtn", net_msg)
		hint_lbl.text = "Koneksi belum siap — mencoba ulang..."
		account_type_lbl.text = "Menghubungkan..."
		btn_play_world.text = "Menunggu Koneksi..."
		NetworkManager.retry_reconnect_now()
		_update_diag_badge()
		return
	if not GameManager.is_logged_in or GameManager.current_profile == null:
		var discovered := GameManager.discover_all_saved_slots()
		_last_discovered_count = discovered.size()
		DiagLog.info("PlayBtn", "Belum login; karakter tersimpan=%d" % discovered.size())
		if not discovered.is_empty():
			var ok_act := GameManager.activate_discovered_character(discovered[0])
			DiagLog.info("PlayBtn", "Auto-aktifkan karakter[0] -> ok=%s" % str(ok_act))
		else:
			DiagLog.warn("PlayBtn", "Tidak ada karakter ditemukan — membuka panel login.")
			hint_lbl.text = "Masuk akun atau Guest terlebih dahulu."
			_open_modal(login_panel)
			_update_diag_badge()
			return

	_close_all_modals()
	_entering_world = true
	btn_play_world.disabled = true
	btn_play_world.text = "Memasuki Kota..."
	hint_lbl.text = "Menyiapkan dunia Nusantara Life RP..."
	DiagLog.info("PlayBtn", "Memanggil load_scene_async('%s')..." % GameManager.WORLD_SCENE_PATH)

	var started := GameManager.load_scene_async(
		GameManager.WORLD_SCENE_PATH,
		"Tips: Gunakan joystick kiri untuk berjalan/berlari, geser sisi kanan layar untuk kamera, dan dekati bangku atau kendaraan untuk berinteraksi."
	)
	if not started:
		_entering_world = false
		DiagLog.error("PlayBtn", "load_scene_async mengembalikan false!")
		hint_lbl.text = "Gagal membuka dunia — ketuk LOG untuk detail error."
		btn_play_world.disabled = false
		btn_play_world.text = "▶ Gagal — Cek LOG"
		_update_diag_badge()
		_open_diag_modal("trace")
	else:
		_update_diag_badge()

func _on_exit_pressed() -> void:
	AudioManager.play_ui_click()
	_pending_exit = true
	_close_all_modals()
	dim_overlay.visible = true
	info_title.text = "KELUAR DARI NUSANTARA LIFE RP?"
	info_body.text = "Progres karakter dan pengaturan perangkat Anda akan disimpan secara otomatis."
	info_btn_cancel.visible = true
	info_btn_cancel.text = "BATAL"
	info_btn_confirm.text = "KELUAR GAME"
	info_modal.visible = true

func _on_android_back() -> void:
	if login_panel.visible or character_panel.visible or server_panel.visible or settings_panel.visible or info_modal.visible or (_diag_modal != null and _diag_modal.visible):
		_close_all_modals()
	else:
		_on_exit_pressed()

func _build_diag_ui() -> void:
	if not DIAG_MODE_ENABLED:
		return
	var top_hbox := $TopBar/TopHBox as HBoxContainer
	if top_hbox != null:
		var pill := PanelContainer.new()
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pill.add_theme_stylebox_override("panel", _make_style(COL_GLASS_PILL, COL_BORDER_SOFT, 10, 1, 8, 8, 4, 4))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_diag_dot = ColorRect.new()
		_diag_dot.custom_minimum_size = Vector2(9, 9)
		_diag_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_diag_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_diag_dot.color = COL_MINT
		_diag_btn = Button.new()
		_diag_btn.text = "LOG"
		_diag_btn.flat = true
		_diag_btn.focus_mode = Control.FOCUS_NONE
		_diag_btn.custom_minimum_size = Vector2(54, 28)
		_diag_btn.add_theme_font_size_override("font_size", 14)
		_diag_btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		_diag_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_open_diag_modal("godot" if _godot_log_has_err and DiagLog.get_max_level() == DiagLog.Level.INFO else _diag_active_tab)
		)
		hbox.add_child(_diag_dot)
		hbox.add_child(_diag_btn)
		pill.add_child(hbox)
		top_hbox.add_child(pill)
		var slot_idx := slot_count_pill.get_index()
		top_hbox.move_child(pill, maxi(0, slot_idx))

	_diag_modal = PanelContainer.new()
	_diag_modal.visible = false
	_diag_modal.set_anchors_preset(Control.PRESET_CENTER)
	_diag_modal.custom_minimum_size = Vector2(1180, 680)
	_diag_modal.offset_left = -590.0
	_diag_modal.offset_top = -340.0
	_diag_modal.offset_right = 590.0
	_diag_modal.offset_bottom = 340.0
	_diag_modal.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.06, 0.09, 0.96), COL_MINT, 16, 2, 20, 20, 18, 18))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_diag_modal.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "DIAGNOSTIK & LOG GODOT (ANDROID)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COL_MINT)
	var btn_x := Button.new()
	btn_x.text = "TUTUP"
	btn_x.custom_minimum_size = Vector2(116, 42)
	btn_x.focus_mode = Control.FOCUS_NONE
	_style_btn(btn_x, Color(1, 1, 1, 0.08), COL_BORDER_SOFT, Color(0.95, 0.98, 1.0), 8, 1, 12, 6)
	btn_x.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_all_modals()
	)
	hdr.add_child(title)
	hdr.add_child(btn_x)
	vb.add_child(hdr)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	_diag_tab_trace = Button.new()
	_diag_tab_trace.text = "Jejak Transisi & Status"
	_diag_tab_trace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diag_tab_trace.custom_minimum_size = Vector2(0, 44)
	_diag_tab_trace.focus_mode = Control.FOCUS_NONE
	_diag_tab_trace.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_diag_active_tab = "trace"
		_refresh_diag_modal()
	)
	_diag_tab_godot = Button.new()
	_diag_tab_godot.text = "Error Godot (godot.log)"
	_diag_tab_godot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diag_tab_godot.custom_minimum_size = Vector2(0, 44)
	_diag_tab_godot.focus_mode = Control.FOCUS_NONE
	_diag_tab_godot.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_diag_active_tab = "godot"
		_refresh_diag_modal()
	)
	tab_row.add_child(_diag_tab_trace)
	tab_row.add_child(_diag_tab_godot)
	vb.add_child(tab_row)

	_diag_text = TextEdit.new()
	_diag_text.editable = false
	_diag_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_diag_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_diag_text.add_theme_font_size_override("font_size", 15)
	_diag_text.add_theme_color_override("font_readonly_color", Color(0.92, 0.96, 1.0, 1.0))
	_diag_text.add_theme_color_override("background_color", Color(0.02, 0.03, 0.05, 0.96))
	vb.add_child(_diag_text)

	_diag_status_lbl = Label.new()
	_diag_status_lbl.text = ""
	_diag_status_lbl.add_theme_font_size_override("font_size", 14)
	_diag_status_lbl.add_theme_color_override("font_color", COL_MINT)
	vb.add_child(_diag_status_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 12)
	var btn_copy := Button.new()
	btn_copy.text = "SALIN LOG"
	btn_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_copy.custom_minimum_size = Vector2(0, 48)
	btn_copy.focus_mode = Control.FOCUS_NONE
	_style_btn(btn_copy, COL_MINT, Color(0.35, 0.98, 0.76, 0.95), COL_MINT_DARK, 10, 1, 14, 8)
	btn_copy.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		DisplayServer.clipboard_set(_diag_text.text)
		_diag_status_lbl.text = "Log disalin ke clipboard — silakan tempel untuk dianalisis."
	)
	var btn_refresh := Button.new()
	btn_refresh.text = "SEGAR"
	btn_refresh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_refresh.custom_minimum_size = Vector2(0, 48)
	btn_refresh.focus_mode = Control.FOCUS_NONE
	_style_btn(btn_refresh, Color(0.11, 0.15, 0.20, 0.95), COL_BORDER_SOFT, Color(0.94, 0.97, 1.0), 10, 1, 14, 8)
	btn_refresh.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_godot_log_has_err = DiagLog.godot_log_has_errors()
		_refresh_diag_modal()
		_update_diag_badge()
		_diag_status_lbl.text = "Log diperbarui."
	)
	var btn_clear := Button.new()
	btn_clear.text = "BERSIHKAN"
	btn_clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_clear.custom_minimum_size = Vector2(0, 48)
	btn_clear.focus_mode = Control.FOCUS_NONE
	_style_btn(btn_clear, Color(0.90, 0.28, 0.30, 0.20), Color(0.90, 0.28, 0.30, 0.45), Color(1.0, 0.84, 0.84), 10, 1, 14, 8)
	btn_clear.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		DiagLog.clear()
		_refresh_diag_modal()
		_update_diag_badge()
		_diag_status_lbl.text = "Jejak transisi dibersihkan."
	)
	var btn_retry := Button.new()
	btn_retry.text = "UJI MASUK KOTA"
	btn_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_retry.custom_minimum_size = Vector2(0, 48)
	btn_retry.focus_mode = Control.FOCUS_NONE
	_style_btn(btn_retry, Color(0.14, 0.22, 0.32, 0.95), Color(0.32, 0.65, 0.96, 0.65), Color(0.92, 0.97, 1.0), 10, 1, 14, 8)
	btn_retry.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_entering_world = false
		_close_all_modals()
		_on_play_world_pressed()
	)
	act_row.add_child(btn_copy)
	act_row.add_child(btn_refresh)
	act_row.add_child(btn_clear)
	act_row.add_child(btn_retry)
	vb.add_child(act_row)

	add_child(_diag_modal)

func _open_diag_modal(tab_name: String = "trace") -> void:
	if _diag_modal == null:
		return
	_diag_active_tab = tab_name
	_close_all_modals()
	dim_overlay.visible = true
	_diag_modal.visible = true
	_diag_status_lbl.text = ""
	_refresh_diag_modal()

func _refresh_diag_modal() -> void:
	if _diag_modal == null or _diag_text == null:
		return
	var trace_on := (_diag_active_tab == "trace")
	_style_btn(
		_diag_tab_trace,
		Color(0.09, 0.91, 0.62, 0.18) if trace_on else Color(1, 1, 1, 0.05),
		Color(0.09, 0.91, 0.62, 0.55) if trace_on else COL_BORDER_SOFT,
		COL_MINT if trace_on else Color(0.75, 0.82, 0.88),
		8, 1, 12, 6
	)
	_style_btn(
		_diag_tab_godot,
		Color(0.09, 0.91, 0.62, 0.18) if not trace_on else Color(1, 1, 1, 0.05),
		Color(0.09, 0.91, 0.62, 0.55) if not trace_on else COL_BORDER_SOFT,
		COL_MINT if not trace_on else Color(0.75, 0.82, 0.88),
		8, 1, 12, 6
	)
	if trace_on:
		var snap := DiagLog.build_lobby_snapshot(
			GameManager,
			NetworkManager,
			UpdateManager,
			_last_discovered_count,
			_entering_world,
			GameManager.WORLD_SCENE_PATH,
			GameManager.LOADING_SCENE_PATH
		)
		_diag_text.text = "=== STATUS LOBI SAAT INI ===\n%s\n\n=== JEJAK TRANSISI ===\n%s" % [snap, DiagLog.get_lines_text()]
	else:
		_diag_text.text = DiagLog.read_godot_log_tail(100)

func _update_diag_badge() -> void:
	if _diag_dot == null:
		return
	var lvl := DiagLog.get_max_level()
	if lvl == DiagLog.Level.ERROR or _godot_log_has_err:
		_diag_dot.color = Color(0.98, 0.36, 0.36, 1.0)
	elif lvl == DiagLog.Level.WARN:
		_diag_dot.color = Color(0.98, 0.72, 0.22, 1.0)
	else:
		_diag_dot.color = COL_MINT
