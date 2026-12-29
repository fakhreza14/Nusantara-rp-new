extends Control

## Controller Utama Lobi Pemilihan Karakter Bergaya City RP (Ultra-Ringan 2D).
## Tanpa interior 3D kamar / tanpa cermin SubViewport kedua agar ringan 60 FPS di semua perangkat.

@onready var city_bg: TextureRect = $CityBgClip/CityBgTexture

@onready var brand_pill: PanelContainer = $TopBar/TopHBox/BrandPill
@onready var fps_pill: PanelContainer = $TopBar/TopHBox/FpsPill
@onready var fps_label: Label = $TopBar/TopHBox/FpsPill/FpsLabel
@onready var slot_count_pill: PanelContainer = $TopBar/TopHBox/SlotCountPill
@onready var slot_count_lbl: Label = $TopBar/TopHBox/SlotCountPill/SlotCountHBox/SlotCountLabel
@onready var camera_pill: PanelContainer = $TopBar/TopHBox/CameraPill
@onready var cam_label: Label = $TopBar/TopHBox/CameraPill/CamHBox/CamLabel
@onready var btn_cam_prev: Button = $TopBar/TopHBox/CameraPill/CamHBox/BtnCamPrev
@onready var btn_cam_next: Button = $TopBar/TopHBox/CameraPill/CamHBox/BtnCamNext
@onready var server_chip_btn: Button = $TopBar/TopHBox/ServerChipButton
@onready var account_btn: Button = $TopBar/TopHBox/AccountButton
@onready var btn_settings: Button = $TopBar/TopHBox/BtnSettings

@onready var char_info_card: PanelContainer = $CharacterInfoCard
@onready var avatar_badge: PanelContainer = $CharacterInfoCard/CardVBox/HeaderRow/AvatarBadge
@onready var avatar_initial_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/AvatarBadge/AvatarInitial
@onready var char_name_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/CharNameLabel
@onready var sub_meta_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/IdentityCol/SubMetaLabel
@onready var level_pill: PanelContainer = $CharacterInfoCard/CardVBox/HeaderRow/LevelPill
@onready var level_lbl: Label = $CharacterInfoCard/CardVBox/HeaderRow/LevelPill/LevelLabel
@onready var cash_box: PanelContainer = $CharacterInfoCard/CardVBox/MoneyRow/CashBox
@onready var cash_lbl: Label = $CharacterInfoCard/CardVBox/MoneyRow/CashBox/CashVBox/CashLabel
@onready var bank_box: PanelContainer = $CharacterInfoCard/CardVBox/MoneyRow/BankBox
@onready var bank_lbl: Label = $CharacterInfoCard/CardVBox/MoneyRow/BankBox/BankVBox/BankLabel
@onready var job_value_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/JobCol/JobValue
@onready var account_type_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/SessionCol/AccountTypeLabel
@onready var server_value_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/ServerCol/ServerValue
@onready var spawn_value_lbl: Label = $CharacterInfoCard/CardVBox/MetaGrid/SpawnCol/SpawnValue
@onready var btn_tab_properties: Button = $CharacterInfoCard/CardVBox/TabRow/BtnTabProperties
@onready var btn_tab_vehicles: Button = $CharacterInfoCard/CardVBox/TabRow/BtnTabVehicles
@onready var asset_box: PanelContainer = $CharacterInfoCard/CardVBox/AssetBox
@onready var asset_scroll: ScrollContainer = $CharacterInfoCard/CardVBox/AssetBox/AssetScroll
@onready var asset_list: VBoxContainer = $CharacterInfoCard/CardVBox/AssetBox/AssetScroll/AssetList

@onready var bottom_dock: PanelContainer = $BottomDock
@onready var slots_scroll: ScrollContainer = $BottomDock/DockVBox/SlotsScroll
@onready var slots_row: HBoxContainer = $BottomDock/DockVBox/SlotsScroll/SlotsRow
@onready var hint_lbl: Label = $BottomDock/DockVBox/ActionRow/HintLabel
@onready var btn_exit: Button = $BottomDock/DockVBox/ActionRow/BtnExit
@onready var btn_character: Button = $BottomDock/DockVBox/ActionRow/BtnCharacter
@onready var btn_play_world: Button = $BottomDock/DockVBox/ActionRow/BtnPlayWorld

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

const COL_GLASS_BG := Color(0.05, 0.08, 0.12, 0.80)
const COL_GLASS_DARK := Color(0.03, 0.05, 0.08, 0.86)
const COL_GLASS_BORDER := Color(0.45, 0.58, 0.68, 0.28)
const COL_MINT := Color(0.0627451, 0.85098, 0.584314, 1.0)
const COL_MINT_DARK := Color(0.02, 0.16, 0.11, 1.0)
const COL_INSET_BG := Color(0.08, 0.12, 0.17, 0.72)

const CAMERA_PRESETS: Array[Dictionary] = [
	{"name": "Alun-Alun Kota", "offset": Vector2(28.0, 6.0)},
	{"name": "Jalan Protokol", "offset": Vector2(-58.0, -8.0)},
	{"name": "Panorama Skyline", "offset": Vector2(-8.0, 26.0)},
]

var _pending_exit: bool = false
var _entering_world: bool = false
var _active_asset_tab: String = "properties"
var _cam_preset_idx: int = 0
var _drift_time: float = 0.0
var _current_bg_offset: Vector2 = Vector2(28.0, 6.0)
var _last_fps_shown: int = -1

func _ready() -> void:
	GameManager.current_state = GameManager.GameState.MAIN_MENU
	get_tree().paused = false
	_apply_styles()
	_connect_signals()
	TouchScrollHelper.attach(asset_scroll, false)
	TouchScrollHelper.attach(slots_scroll, true)
	_close_all_modals()
	_update_camera_label()
	_refresh_hud()

	if not GameManager.is_logged_in:
		_open_modal(login_panel)

func _make_glass_style(bg: Color, border: Color, radius: int = 14, border_w: int = 1, pad_h: int = 14, pad_v: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

func _style_flat_button(btn: Button, bg: Color, border: Color, fg: Color, radius: int = 10, border_w: int = 1) -> void:
	var n := _make_glass_style(bg, border, radius, border_w, 14, 7)
	var h := _make_glass_style(bg.lightened(0.10), border.lightened(0.18), radius, border_w, 14, 7)
	var p := _make_glass_style(bg.darkened(0.10), border, radius, border_w, 14, 7)
	var d := _make_glass_style(Color(bg.r, bg.g, bg.b, 0.45), Color(border.r, border.g, border.b, 0.25), radius, border_w, 14, 7)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.55))

func _apply_styles() -> void:
	brand_pill.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_DARK, COL_GLASS_BORDER, 999, 1, 16, 8))
	fps_pill.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_DARK, Color(0.06, 0.85, 0.58, 0.35), 999, 1, 12, 8))
	slot_count_pill.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_DARK, COL_GLASS_BORDER, 999, 1, 14, 8))
	camera_pill.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_DARK, COL_GLASS_BORDER, 999, 1, 10, 5))

	_style_flat_button(btn_cam_prev, Color(0.12, 0.16, 0.22, 0.80), COL_GLASS_BORDER, Color(0.92, 0.96, 1.0), 999, 1)
	_style_flat_button(btn_cam_next, Color(0.12, 0.16, 0.22, 0.80), COL_GLASS_BORDER, Color(0.92, 0.96, 1.0), 999, 1)
	_style_flat_button(server_chip_btn, COL_GLASS_DARK, COL_GLASS_BORDER, Color(0.92, 0.96, 0.99), 999, 1)
	_style_flat_button(account_btn, COL_GLASS_DARK, COL_GLASS_BORDER, Color(0.92, 0.96, 0.99), 999, 1)
	_style_flat_button(btn_settings, COL_GLASS_DARK, COL_GLASS_BORDER, Color(0.92, 0.96, 0.99), 999, 1)

	char_info_card.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_BG, COL_GLASS_BORDER, 16, 1, 16, 16))
	level_pill.add_theme_stylebox_override("panel", _make_glass_style(Color(0.06, 0.85, 0.58, 0.16), Color(0.06, 0.85, 0.58, 0.55), 999, 1, 10, 4))
	cash_box.add_theme_stylebox_override("panel", _make_glass_style(COL_INSET_BG, Color(0.06, 0.85, 0.58, 0.25), 10, 1, 12, 9))
	bank_box.add_theme_stylebox_override("panel", _make_glass_style(COL_INSET_BG, Color(0.42, 0.72, 1.0, 0.25), 10, 1, 12, 9))
	asset_box.add_theme_stylebox_override("panel", _make_glass_style(Color(0.03, 0.05, 0.08, 0.56), COL_GLASS_BORDER, 10, 1, 10, 10))

	bottom_dock.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_DARK, COL_GLASS_BORDER, 16, 1, 14, 12))
	_style_flat_button(btn_exit, Color(0.24, 0.09, 0.11, 0.82), Color(0.90, 0.34, 0.36, 0.45), Color(1.0, 0.82, 0.82), 10, 1)
	_style_flat_button(btn_character, Color(0.11, 0.16, 0.22, 0.90), COL_GLASS_BORDER, Color(0.92, 0.96, 0.99), 10, 1)
	_style_flat_button(btn_play_world, COL_MINT, Color(0.35, 0.96, 0.75, 0.9), COL_MINT_DARK, 10, 1)

	info_modal.add_theme_stylebox_override("panel", _make_glass_style(COL_GLASS_DARK, COL_MINT, 18, 2, 16, 16))
	_style_flat_button(info_btn_confirm, COL_MINT, Color(0.35, 0.96, 0.75, 0.9), COL_MINT_DARK, 10, 1)
	_style_flat_button(info_btn_cancel, Color(0.11, 0.16, 0.22, 0.90), COL_GLASS_BORDER, Color(0.92, 0.96, 0.99), 10, 1)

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

	login_panel.closed.connect(_close_all_modals)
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
	var preset: Dictionary = CAMERA_PRESETS[_cam_preset_idx]
	cam_label.text = "KAMERA • " + str(preset["name"])

func _process(delta: float) -> void:
	# Pergerakan latar 2D ultra-ringan (tanpa 3D render pass sama sekali)
	_drift_time += delta
	if city_bg != null:
		var target_off: Vector2 = CAMERA_PRESETS[_cam_preset_idx]["offset"] as Vector2
		var sway := Vector2(sin(_drift_time * 0.16) * 14.0, cos(_drift_time * 0.12) * 6.0)
		_current_bg_offset = _current_bg_offset.lerp(target_off + sway, clampf(delta * 2.2, 0.0, 1.0))
		city_bg.offset_left = -80.0 + _current_bg_offset.x
		city_bg.offset_right = 80.0 + _current_bg_offset.x
		city_bg.offset_top = -45.0 + _current_bg_offset.y
		city_bg.offset_bottom = 45.0 + _current_bg_offset.y

	var show_fps := SettingsManager.show_fps_counter
	fps_pill.visible = show_fps
	if show_fps:
		var fps := Engine.get_frames_per_second()
		if fps != _last_fps_shown:
			_last_fps_shown = fps
			fps_label.text = "%d FPS" % fps

func _refresh_asset_tab_styles() -> void:
	var prop_active := (_active_asset_tab == "properties")
	_style_flat_button(
		btn_tab_properties,
		Color(0.06, 0.85, 0.58, 0.22) if prop_active else COL_INSET_BG,
		Color(0.06, 0.85, 0.58, 0.75) if prop_active else COL_GLASS_BORDER,
		COL_MINT if prop_active else Color(0.80, 0.87, 0.92),
		8,
		1
	)
	_style_flat_button(
		btn_tab_vehicles,
		Color(0.06, 0.85, 0.58, 0.22) if not prop_active else COL_INSET_BG,
		Color(0.06, 0.85, 0.58, 0.75) if not prop_active else COL_GLASS_BORDER,
		COL_MINT if not prop_active else Color(0.80, 0.87, 0.92),
		8,
		1
	)

func _refresh_hud() -> void:
	var srv_name := str(GameManager.selected_server.get("name", "ID-JKT-01 • Nusantara Alpha"))
	var srv_short := srv_name.split("•")[0].strip_edges()
	server_chip_btn.text = "SERVER: " + srv_short
	server_value_lbl.text = srv_short

	var slots: Array[PlayerProfile] = GameManager.get_character_slots()
	var max_slots := WardrobeCatalog.MAX_CHARACTER_SLOTS
	slot_count_lbl.text = "%d / %d SLOT" % [slots.size(), max_slots]

	var net_ok := NetworkManager.is_online_ready()
	if GameManager.is_logged_in and GameManager.current_profile != null:
		var p := GameManager.current_profile
		account_btn.text = p.username
		char_name_lbl.text = p.character_name
		sub_meta_lbl.text = "%s • %s" % [p.job_title, p.gender]
		level_lbl.text = "Lv. %d" % p.level
		cash_lbl.text = GameManager.format_rupiah(p.cash)
		bank_lbl.text = GameManager.format_rupiah(p.bank_balance)
		job_value_lbl.text = p.job_title
		var role_tag := "Tamu" if p.is_guest else ("Admin" if p.is_admin else "Warga")
		account_type_lbl.text = ("Online • %s" if net_ok else "Menghubungkan...") % role_tag
		spawn_value_lbl.text = "Koordinat Terakhir" if GameManager.get_saved_checkpoint().get("valid", false) else "Taman Kota"

		var initial := p.character_name.strip_edges().substr(0, 1).to_upper()
		avatar_initial_lbl.text = initial if not initial.is_empty() else "W"
		var shirt_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, p.shirt_color_index)
		avatar_badge.add_theme_stylebox_override("panel", _make_glass_style(shirt_col.darkened(0.18), COL_MINT, 999, 2, 0, 0))

		var short_name := p.character_name.split(" ")[0]
		if short_name.length() > 14:
			short_name = short_name.substr(0, 12) + "…"
		if not _entering_world:
			btn_play_world.text = "▶ Masuk sebagai " + short_name
			btn_play_world.disabled = false
		hint_lbl.text = "Pilih kartu karakter lalu tekan Masuk sebagai %s" % short_name if net_ok else "Menghubungkan ke server online Nusantara Life RP..."
	else:
		account_btn.text = "LOGIN"
		char_name_lbl.text = "Belum Masuk"
		sub_meta_lbl.text = "Silakan Login atau Guest"
		level_lbl.text = "Lv. -"
		cash_lbl.text = "Rp 0"
		bank_lbl.text = "Rp 0"
		job_value_lbl.text = "-"
		account_type_lbl.text = "Belum Aktif" if net_ok else "Menghubungkan..."
		spawn_value_lbl.text = "Taman Kota"
		avatar_initial_lbl.text = "?"
		avatar_badge.add_theme_stylebox_override("panel", _make_glass_style(Color(0.15, 0.20, 0.26, 0.90), COL_GLASS_BORDER, 999, 2, 0, 0))
		if not _entering_world:
			btn_play_world.text = "▶ Masuk Akun"
			btn_play_world.disabled = false
		hint_lbl.text = "Masuk akun atau pilih mode Guest untuk mulai bermain"

	_rebuild_slot_cards(slots, max_slots)
	_refresh_asset_list()

func _refresh_asset_list() -> void:
	var house_count := RoleplayManager.owned_houses.size()
	var veh_count := RoleplayManager.owned_vehicles.size()
	btn_tab_properties.text = "Properti (%d)" % house_count
	btn_tab_vehicles.text = "Kendaraan (%d)" % veh_count

	for ch: Node in asset_list.get_children():
		ch.queue_free()

	if _active_asset_tab == "properties":
		if house_count == 0:
			_add_asset_empty("Belum ada properti yang dimiliki")
		else:
			for h_name: String in RoleplayManager.owned_houses:
				_add_asset_row(h_name, "Properti Aktif")
	else:
		if veh_count == 0:
			_add_asset_empty("Belum ada kendaraan yang dimiliki")
		else:
			for v_type: int in RoleplayManager.owned_vehicles:
				var v_name := _get_vehicle_catalog_name(v_type)
				var plate := RoleplayManager.get_owned_vehicle_plate(v_type)
				_add_asset_row(v_name, plate if not plate.is_empty() else "Terdaftar")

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
	lbl.custom_minimum_size = Vector2(0, 62)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.55, 0.64, 0.72, 0.9))
	asset_list.add_child(lbl)

func _add_asset_row(title: String, sub: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_glass_style(Color(0.09, 0.14, 0.20, 0.76), COL_GLASS_BORDER, 8, 1, 10, 7))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 0.99))
	var s_lbl := Label.new()
	s_lbl.text = sub
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.add_theme_color_override("font_color", COL_MINT)
	row.add_child(t_lbl)
	row.add_child(s_lbl)
	card.add_child(row)
	asset_list.add_child(card)

func _rebuild_slot_cards(slots: Array[PlayerProfile], max_slots: int) -> void:
	for ch: Node in slots_row.get_children():
		ch.queue_free()

	for i in range(slots.size()):
		var prof := slots[i]
		var is_active := (GameManager.is_logged_in and i == GameManager.active_slot_index)
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(246, 72)
		slot_btn.focus_mode = Control.FOCUS_NONE
		var bg := Color(0.06, 0.85, 0.58, 0.17) if is_active else Color(0.08, 0.12, 0.17, 0.78)
		var brd := COL_MINT if is_active else COL_GLASS_BORDER
		_style_flat_button(slot_btn, bg, brd, Color(0.95, 0.98, 1.0), 12, 2 if is_active else 1)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.offset_top = 8
		row.offset_bottom = -8
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)

		var av := PanelContainer.new()
		av.custom_minimum_size = Vector2(44, 44)
		av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shirt_c: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, prof.shirt_color_index)
		av.add_theme_stylebox_override("panel", _make_glass_style(shirt_c.darkened(0.18), COL_MINT if is_active else COL_GLASS_BORDER, 999, 2 if is_active else 1, 0, 0))
		var av_lbl := Label.new()
		av_lbl.text = prof.character_name.strip_edges().substr(0, 1).to_upper()
		if av_lbl.text.is_empty():
			av_lbl.text = "W"
		av_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		av_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		av_lbl.add_theme_font_size_override("font_size", 18)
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
		nm_lbl.add_theme_font_size_override("font_size", 14)
		nm_lbl.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
		nm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lv_l := Label.new()
		lv_l.text = "Lv.%d" % prof.level
		lv_l.add_theme_font_size_override("font_size", 11)
		lv_l.add_theme_color_override("font_color", COL_MINT)
		lv_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(nm_lbl)
		top_r.add_child(lv_l)

		var jb_lbl := Label.new()
		jb_lbl.text = prof.job_title
		jb_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		jb_lbl.add_theme_font_size_override("font_size", 11)
		jb_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.82))
		jb_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var mn_lbl := Label.new()
		mn_lbl.text = "%s • %s" % [GameManager.format_rupiah(prof.cash), GameManager.format_rupiah(prof.bank_balance)]
		mn_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		mn_lbl.add_theme_font_size_override("font_size", 11)
		mn_lbl.add_theme_color_override("font_color", Color(0.32, 0.88, 0.66) if is_active else Color(0.58, 0.70, 0.78))
		mn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		col.add_child(top_r)
		col.add_child(jb_lbl)
		col.add_child(mn_lbl)
		row.add_child(col)
		slot_btn.add_child(row)

		var idx_cap := i
		slot_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			GameManager.switch_character_slot(idx_cap)
		)
		slots_row.add_child(slot_btn)

	if slots.size() < max_slots:
		var create_btn := Button.new()
		create_btn.custom_minimum_size = Vector2(216, 72)
		create_btn.focus_mode = Control.FOCUS_NONE
		_style_flat_button(create_btn, Color(0.06, 0.09, 0.14, 0.54), Color(0.45, 0.58, 0.68, 0.35), Color(0.88, 0.94, 0.98), 12, 1)
		var crow := HBoxContainer.new()
		crow.set_anchors_preset(Control.PRESET_FULL_RECT)
		crow.offset_left = 14
		crow.offset_right = -14
		crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crow.alignment = BoxContainer.ALIGNMENT_CENTER
		crow.add_theme_constant_override("separation", 10)
		var plus_l := Label.new()
		plus_l.text = "+"
		plus_l.add_theme_font_size_override("font_size", 24)
		plus_l.add_theme_color_override("font_color", COL_MINT)
		plus_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cv := VBoxContainer.new()
		cv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ct := Label.new()
		ct.text = "Buat Karakter"
		ct.add_theme_font_size_override("font_size", 14)
		ct.add_theme_color_override("font_color", Color(0.92, 0.96, 0.99))
		ct.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cs := Label.new()
		cs.text = "Slot %d dari %d" % [slots.size() + 1, max_slots]
		cs.add_theme_font_size_override("font_size", 11)
		cs.add_theme_color_override("font_color", Color(0.58, 0.68, 0.76))
		cs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ct)
		cv.add_child(cs)
		crow.add_child(plus_l)
		crow.add_child(cv)
		create_btn.add_child(crow)
		create_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_open_modal(character_panel)
		)
		slots_row.add_child(create_btn)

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

func _on_play_world_pressed() -> void:
	if _entering_world:
		return
	AudioManager.play_ui_click()
	if not NetworkManager.is_online_ready():
		hint_lbl.text = "Koneksi server belum siap — mencoba menghubungkan ulang..."
		account_type_lbl.text = "Menghubungkan..."
		NetworkManager.retry_reconnect_now()
		return
	if not GameManager.is_logged_in or GameManager.current_profile == null:
		_open_modal(login_panel)
		return

	_entering_world = true
	btn_play_world.disabled = true
	btn_play_world.text = "Memasuki Kota..."
	hint_lbl.text = "Menyiapkan dunia Nusantara Life RP..."

	GameManager.load_scene_async(
		GameManager.WORLD_SCENE_PATH,
		"Tips: Gunakan joystick kiri untuk berjalan/berlari, geser sisi kanan layar untuk kamera, dan dekati bangku atau kendaraan untuk berinteraksi."
	)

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
	if login_panel.visible or character_panel.visible or server_panel.visible or settings_panel.visible or info_modal.visible:
		_close_all_modals()
	else:
		_on_exit_pressed()
