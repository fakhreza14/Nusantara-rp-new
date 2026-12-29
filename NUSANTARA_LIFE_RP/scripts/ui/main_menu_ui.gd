extends Control

## Controller Utama Halaman Main Menu & Lobby 3D.

@onready var lobby_subviewport: SubViewport = $StageViewportContainer/LobbySubViewport
@onready var lobby_stage: NusantaraLobbyStage = $StageViewportContainer/LobbySubViewport/Lobby3DStage
@onready var touch_rotate_area: Control = $TouchRotateArea

@onready var top_bar: PanelContainer = $TopBar
@onready var fps_label: Label = $TopBar/TopHBox/FpsLabel
@onready var server_chip_btn: Button = $TopBar/TopHBox/ServerChipButton
@onready var account_btn: Button = $TopBar/TopHBox/AccountButton

@onready var profile_card: PanelContainer = $BottomLeftProfileCard
@onready var char_name_lbl: Label = $BottomLeftProfileCard/CardVBox/CharNameLabel
@onready var job_level_lbl: Label = $BottomLeftProfileCard/CardVBox/JobLevelLabel
@onready var cash_lbl: Label = $BottomLeftProfileCard/CardVBox/CashLabel
@onready var bank_lbl: Label = $BottomLeftProfileCard/CardVBox/BankLabel
@onready var account_type_lbl: Label = $BottomLeftProfileCard/CardVBox/AccountTypeLabel

@onready var right_nav_panel: PanelContainer = $RightNavPanel
@onready var btn_play_world: Button = $RightNavPanel/NavVBox/BtnPlayWorld
@onready var btn_character: Button = $RightNavPanel/NavVBox/BtnCharacter
@onready var btn_servers: Button = $RightNavPanel/NavVBox/BtnServers
@onready var btn_account: Button = $RightNavPanel/NavVBox/BtnAccount
@onready var btn_settings: Button = $RightNavPanel/NavVBox/BtnSettings
@onready var btn_exit: Button = $RightNavPanel/NavVBox/BtnExit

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

var _is_dragging_3d: bool = false
var _pending_exit: bool = false
var _stage_warmup_frames: int = 2
var _modal_pauses_stage: bool = false

func _ready() -> void:
	GameManager.current_state = GameManager.GameState.MAIN_MENU
	_apply_styles()
	_connect_signals()
	_sync_lobby_viewport_quality(SettingsManager.quality_preset)
	_refresh_hud()
	_close_all_modals()

	# Jika belum login sama sekali saat pertama kali buka, tampilkan panel Login/Guest
	if not GameManager.is_logged_in:
		_open_modal(login_panel)

func _apply_styles() -> void:
	top_bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 14, 1))
	profile_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_GOLD_SOFT, 16, 2))
	right_nav_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 18, 2))
	info_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))

	UIThemeHelper.style_button(server_chip_btn, false)
	UIThemeHelper.style_button(account_btn, false)
	UIThemeHelper.style_button(btn_play_world, true)
	UIThemeHelper.style_button(btn_character, false)
	UIThemeHelper.style_button(btn_servers, false)
	UIThemeHelper.style_button(btn_account, false)
	UIThemeHelper.style_button(btn_settings, false)
	UIThemeHelper.style_button(btn_exit, false, true)
	UIThemeHelper.style_button(info_btn_confirm, true)
	UIThemeHelper.style_button(info_btn_cancel, false)

func _exit_tree() -> void:
	if GameManager.profile_updated.is_connected(_on_profile_updated):
		GameManager.profile_updated.disconnect(_on_profile_updated)
	if GameManager.session_changed.is_connected(_on_session_changed):
		GameManager.session_changed.disconnect(_on_session_changed)
	if GameManager.server_selected.is_connected(_on_server_selected):
		GameManager.server_selected.disconnect(_on_server_selected)
	if GameManager.android_back_pressed.is_connected(_on_android_back):
		GameManager.android_back_pressed.disconnect(_on_android_back)
	if NetworkManager.connection_state_changed.is_connected(_on_net_state_changed):
		NetworkManager.connection_state_changed.disconnect(_on_net_state_changed)
	if SettingsManager.graphics_applied.is_connected(_sync_lobby_viewport_quality):
		SettingsManager.graphics_applied.disconnect(_sync_lobby_viewport_quality)

func _sync_lobby_viewport_quality(preset_q: int = -1) -> void:
	if lobby_subviewport == null:
		return
	var q: int = preset_q if preset_q >= 0 else SettingsManager.quality_preset
	var p := GraphicsPresets.get_preset_data(q)
	lobby_subviewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	lobby_subviewport.scaling_3d_scale = clampf(SettingsManager.get_effective_render_scale(), 0.50, 1.0)
	lobby_subviewport.msaa_3d = int(p.get("msaa_3d", Viewport.MSAA_DISABLED)) as Viewport.MSAA
	lobby_subviewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	lobby_subviewport.use_occlusion_culling = false
	if _modal_pauses_stage and _stage_warmup_frames <= 0:
		lobby_subviewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _on_net_state_changed(_ok: bool, _msg: String) -> void:
	_refresh_hud()

func _on_profile_updated(_p: PlayerProfile) -> void:
	_refresh_hud()

func _on_session_changed(_ok: bool) -> void:
	_refresh_hud()

func _on_server_selected(_s: Dictionary) -> void:
	_refresh_hud()

func _connect_signals() -> void:
	GameManager.profile_updated.connect(_on_profile_updated)
	GameManager.session_changed.connect(_on_session_changed)
	GameManager.server_selected.connect(_on_server_selected)
	GameManager.android_back_pressed.connect(_on_android_back)
	NetworkManager.connection_state_changed.connect(_on_net_state_changed)
	SettingsManager.graphics_applied.connect(_sync_lobby_viewport_quality)

	touch_rotate_area.gui_input.connect(_on_touch_rotate_input)

	server_chip_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(server_panel)
	)
	account_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(login_panel)
	)
	btn_play_world.pressed.connect(_on_play_world_pressed)
	btn_character.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(character_panel)
	)
	btn_servers.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(server_panel)
	)
	btn_account.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(login_panel)
	)
	btn_settings.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_modal(settings_panel)
	)
	btn_exit.pressed.connect(_on_exit_pressed)

	login_panel.closed.connect(_close_all_modals)
	character_panel.closed.connect(func() -> void:
		if lobby_stage != null:
			lobby_stage.apply_profile(GameManager.current_profile)
		_close_all_modals()
	)
	character_panel.draft_preview_requested.connect(func(draft_prof: PlayerProfile) -> void:
		if lobby_stage != null and draft_prof != null:
			lobby_stage.apply_profile(draft_prof)
	)
	character_panel.focus_requested.connect(func(zone: String) -> void:
		if lobby_stage != null:
			lobby_stage.set_camera_focus(zone)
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

func _process(_delta: float) -> void:
	if _stage_warmup_frames > 0:
		_stage_warmup_frames -= 1
		if _stage_warmup_frames == 0 and _modal_pauses_stage and lobby_subviewport != null:
			lobby_subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	fps_label.visible = SettingsManager.show_fps_counter
	if SettingsManager.show_fps_counter:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _on_touch_rotate_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_is_dragging_3d = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging_3d = event.pressed
	elif event is InputEventScreenDrag and lobby_stage != null:
		lobby_stage.rotate_by_drag(event.relative.x)
	elif event is InputEventMouseMotion and _is_dragging_3d and lobby_stage != null:
		lobby_stage.rotate_by_drag(event.relative.x)

func _refresh_hud() -> void:
	var srv_name := str(GameManager.selected_server.get("name", "ID-JKT-01 • Nusantara Alpha"))
	server_chip_btn.text = "Server: " + srv_name

	if GameManager.is_logged_in and GameManager.current_profile != null:
		var p := GameManager.current_profile
		account_btn.text = "Akun: " + p.username
		char_name_lbl.text = p.character_name
		job_level_lbl.text = "%s  •  Level %d" % [p.job_title, p.level]
		cash_lbl.text = "Tunai: " + GameManager.format_rupiah(p.cash)
		bank_lbl.text = "Bank: " + GameManager.format_rupiah(p.bank_balance)
		var net_tag := "Online" if NetworkManager.is_online_ready() else "Menghubungkan..."
		account_type_lbl.text = ("Sesi: Tamu (%s)" if p.is_guest else "Sesi: Warga Terdaftar (%s)") % net_tag
	else:
		account_btn.text = "Masuk / Daftar"
		char_name_lbl.text = "Belum Masuk"
		job_level_lbl.text = "Pilih Login atau Guest"
		cash_lbl.text = "Tunai: Rp 0"
		bank_lbl.text = "Bank: Rp 0"
		account_type_lbl.text = "Status: Tamu Belum Aktif"

func _open_modal(target: Control) -> void:
	_close_all_modals()
	dim_overlay.visible = true
	var need_live_3d := (target == character_panel)
	_modal_pauses_stage = not need_live_3d
	if lobby_stage != null:
		lobby_stage.set_mirror_paused(not need_live_3d)
	if lobby_subviewport != null:
		if need_live_3d:
			lobby_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		elif _stage_warmup_frames <= 0:
			lobby_subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if target.has_method("open_panel"):
		target.call("open_panel")
	else:
		target.visible = true

func _close_all_modals() -> void:
	_pending_exit = false
	_modal_pauses_stage = false
	dim_overlay.visible = false
	login_panel.visible = false
	character_panel.visible = false
	server_panel.visible = false
	settings_panel.visible = false
	info_modal.visible = false
	if lobby_subviewport != null:
		lobby_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if lobby_stage != null:
		lobby_stage.set_mirror_paused(false)

func _on_play_world_pressed() -> void:
	AudioManager.play_ui_click()
	if not NetworkManager.is_online_ready():
		account_type_lbl.text = "Status: Menghubungkan ke server online..."
		NetworkManager.retry_reconnect_now()
		return
	if not GameManager.is_logged_in or GameManager.current_profile == null:
		_open_modal(login_panel)
		return

	GameManager.load_scene_async(
		GameManager.WORLD_SCENE_PATH,
		"Tips: Gunakan joystick kiri untuk berjalan/berlari, geser sisi kanan layar untuk kamera, dan dekati bangku atau tangga untuk berinteraksi."
	)

func _on_exit_pressed() -> void:
	AudioManager.play_ui_click()
	_pending_exit = true
	_close_all_modals()
	dim_overlay.visible = true
	info_title.text = "KELUAR DARI NUSANTARA LIFE RP?"
	info_body.text = "Progres profil lokal dan pengaturan perangkat Android Anda akan disimpan secara otomatis."
	info_btn_cancel.visible = true
	info_btn_cancel.text = "BATAL"
	info_btn_confirm.text = "KELUAR GAME"
	info_modal.visible = true

func _on_android_back() -> void:
	if login_panel.visible or character_panel.visible or server_panel.visible or settings_panel.visible or info_modal.visible:
		_close_all_modals()
	else:
		_on_exit_pressed()
