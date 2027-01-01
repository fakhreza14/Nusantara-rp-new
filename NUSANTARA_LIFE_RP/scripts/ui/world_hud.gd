extends CanvasLayer

## HUD Utama Dunia Terbuka Nusantara:
## Mengelola Peta Maps Kecil (Minimap), Bar Darah Utama (HP), Bar Darah Putih (Armor),
## Bar Oksigen saat masuk air, kontrol jalan kaki/berenang/mengemudi, chat, Roleplay, & menu jeda.

@export var player_path: NodePath

@onready var underwater_tint: ColorRect = $UnderwaterTint
@onready var touch_layer: Control = $TouchLayer
@onready var joystick: NusantaraJoystick = $TouchLayer/Joystick
@onready var camera_zone: Control = $TouchLayer/CameraSwipeZone
@onready var driving_hud: NusantaraDrivingHUD = $DrivingHUD

@onready var btn_jump: Button = $TouchLayer/ActionCluster/BtnJump
@onready var btn_sprint: NusantaraTouchPadButton = $TouchLayer/ActionCluster/BtnSprint
@onready var btn_crouch: Button = $TouchLayer/ActionCluster/BtnCrouch
@onready var btn_interact: Button = $TouchLayer/BtnInteract
@onready var water_controls: HBoxContainer = $TouchLayer/WaterControls
@onready var btn_swim_up: NusantaraTouchPadButton = $TouchLayer/WaterControls/BtnSwimUp
@onready var btn_dive_down: NusantaraTouchPadButton = $TouchLayer/WaterControls/BtnDiveDown

@onready var top_bar: PanelContainer = $TopBar
@onready var player_name_lbl: Label = $TopBar/HBox/InfoCol/PlayerNameLabel
@onready var state_lbl: Label = $TopBar/HBox/InfoCol/StateLabel
@onready var district_time_lbl: Label = $TopBar/HBox/DistrictTimeLabel
@onready var cash_lbl: Label = $TopBar/HBox/CashLabel
@onready var fps_lbl: Label = $TopBar/HBox/FpsLabel
@onready var ping_lbl: Label = $TopBar/HBox/PingLabel
@onready var btn_mic: NusantaraTouchPadButton = $TouchLayer/BtnMicPTT
@onready var btn_radio: NusantaraTouchPadButton = $TouchLayer/BtnRadioPTT
@onready var btn_chat: Button = $TopBar/HBox/BtnChat
@onready var btn_inventory: Button = $TopBar/HBox/BtnInventory
@onready var btn_roleplay: Button = $TopBar/HBox/BtnRoleplay
@onready var btn_pause: Button = $TopBar/HBox/BtnPause

@onready var minimap_box: PanelContainer = $MinimapBox
@onready var minimap: NusantaraMinimap = $MinimapBox/Margin/VBox/MinimapControl
@onready var status_rings_bar: HBoxContainer = $StatusRingsBar
@onready var ring_health: NusantaraStatusRing = $StatusRingsBar/RingHealth
@onready var ring_armor: NusantaraStatusRing = $StatusRingsBar/RingArmor
@onready var ring_hunger: NusantaraStatusRing = $StatusRingsBar/RingHunger
@onready var ring_thirst: NusantaraStatusRing = $StatusRingsBar/RingThirst
@onready var ring_oxygen: NusantaraStatusRing = $StatusRingsBar/RingOxygen
@onready var ring_radio: NusantaraStatusRing = $StatusRingsBar/RingRadio
@onready var ring_mic: NusantaraStatusRing = $StatusRingsBar/RingMic
@onready var clock_badge: PanelContainer = $ClockBadge
@onready var clock_time_lbl: Label = $ClockBadge/VBox/TopRow/ClockTimeLabel
@onready var clock_phase_lbl: Label = $ClockBadge/VBox/TopRow/ClockPhaseLabel
@onready var clock_sub_lbl: Label = $ClockBadge/VBox/ClockSubLabel

@onready var mission_banner: PanelContainer = $MissionBanner
@onready var mission_lbl: Label = $MissionBanner/MissionLabel
@onready var quick_inv_badge: Button = $QuickInvBadge
@onready var item_toast: PanelContainer = $ItemToast
@onready var toast_lbl: Label = $ItemToast/ToastLabel

@onready var chat_panel: PanelContainer = $ChatPanel
@onready var chat_log: RichTextLabel = $ChatPanel/VBox/ChatLog
@onready var chat_input: LineEdit = $ChatPanel/VBox/InputRow/ChatInput
@onready var btn_send_chat: Button = $ChatPanel/VBox/InputRow/BtnSendChat

@onready var dim_overlay: ColorRect = $DimOverlay
@onready var pause_modal: PanelContainer = $PauseModal
@onready var btn_resume: Button = $PauseModal/Margin/VBox/BtnResume
@onready var btn_open_settings: Button = $PauseModal/Margin/VBox/BtnSettings
@onready var btn_back_lobby: Button = $PauseModal/Margin/VBox/BtnBackLobby
@onready var settings_panel: NusantaraSettingsPanel = $SettingsPanel
@onready var roleplay_panel: NusantaraRoleplayPanel = $RoleplayPanel
@onready var inventory_wheel: NusantaraInventoryWheelHUD = $InventoryWheelHUD
@onready var world_map_overlay: NusantaraWorldMapOverlay = $WorldMapOverlay

@onready var info_popup: PanelContainer = $InfoPopup
@onready var info_title_lbl: Label = $InfoPopup/Margin/VBox/TitleLabel
@onready var info_body_lbl: Label = $InfoPopup/Margin/VBox/BodyLabel
@onready var info_close_btn: Button = $InfoPopup/Margin/VBox/BtnClose

var _player: PlayerController = null
var _active_vehicle: NusantaraVehicle = null
var _streamer: NusantaraWorldStreamer = null
var _env_ctrl: NusantaraEnvironmentController = null
var _runtime: NusantaraWorldRuntime = null
var _open_world: NusantaraOpenWorld = null
var _sprint_on: bool = false
var _cam_finger_index: int = -1
var _cam_mouse_down: bool = false
var _current_district: String = "DOWNTOWN"
var _mission_active: bool = false
var _mission_title: String = ""
var _mission_target: Vector3 = Vector3.ZERO
var _hud_tick: float = 0.0
var _toast_timer: float = 0.0
var _gps_active: bool = false
var _gps_target: Vector3 = Vector3.ZERO
var _gps_label: String = ""
var _gps_poi_id: String = ""
var _last_clock_stage: String = ""
var _last_fps_shown: int = -1
var _last_ping_shown: int = -2
var _last_mission_dist: int = -1
var _last_mission_shown_title: String = ""
var _last_clock_sec: int = -1
var _last_clock_weather: String = ""
var _last_clock_y: float = -1.0
var _smartphone_ui: NusantaraSmartphoneUI = null
var _wardrobe_panel: NusantaraCharacterSelectPanel = null
var _btn_wardrobe: Button = null
var _gun_shop_modal: PanelContainer = null
var _insurance_modal: PanelContainer = null
var _insurance_title_lbl: Label = null
var _insurance_feedback_lbl: Label = null
var _insurance_list_box: VBoxContainer = null
var _active_insurance_depot: String = "hutan"
var _garkot_modal: PanelContainer = null
var _garkot_title_lbl: Label = null
var _garkot_money_lbl: Label = null
var _garkot_store_btn: Button = null
var _garkot_tab_saya: Button = null
var _garkot_tab_lain: Button = null
var _garkot_tab_asuransi: Button = null
var _garkot_active_tab: String = "saya"
var _garkot_feedback_lbl: Label = null
var _garkot_list_box: VBoxContainer = null
var _btn_horn_foot: Button = null
var _garkot_foot_audio: AudioStreamPlayer = null
var _active_garkot_key: String = "pusat"
var _current_foot_garkot_key: String = ""
var _btn_punch: Button = null
var _btn_shoot: Button = null
var _btn_reload: Button = null
var _ammo_badge: Label = null
var _ktp_modal: PanelContainer = null
var _ktp_birth_place_in: LineEdit = null
var _ktp_birth_date_in: LineEdit = null
var _ktp_address_in: LineEdit = null
var _ktp_feedback_lbl: Label = null
var _item_shop_modal: PanelContainer = null
var _shop_cash_lbl: Label = null
var _shop_feedback_lbl: Label = null
var _identity_card_hud: NusantaraIdentityCardHUD = null
var _hud_doc_row: HBoxContainer = null
var _btn_hud_ktp: Button = null
var _btn_hud_sim: Button = null
var _sim_polisi_modal: PanelContainer = null
var _sim_modal_content: VBoxContainer = null
var _sim_modal_feedback: Label = null
var _sim_selected_type_idx: int = 0
var _clothing_shop_modal: NusantaraClothingShopUI = null
var _bus_terminal_modal: PanelContainer = null
var _bus_modal_content: VBoxContainer = null
var _bus_modal_feedback: Label = null
var _bus_countdown_card: PanelContainer = null
var _bus_cd_title_lbl: Label = null
var _bus_cd_stop_lbl: Label = null
var _bus_cd_timer_lbl: Label = null
var _bus_cd_bar: ProgressBar = null
var _bus_cd_hint_lbl: Label = null
var _sweeper_depot_modal: PanelContainer = null
var _sweeper_modal_content: VBoxContainer = null
var _sweeper_modal_feedback: Label = null
var _sweeper_status_card: PanelContainer = null
var _sweeper_st_title_lbl: Label = null
var _sweeper_st_point_lbl: Label = null
var _sweeper_st_badge_lbl: Label = null
var _sweeper_st_bar: ProgressBar = null
var _sweeper_st_hint_lbl: Label = null
var _voice_range_btn: Button = null
var _voice_level_bar: ProgressBar = null
var _voice_status_lbl: Label = null
var _chat_tween: Tween = null
var _chat_open: bool = false
var _chat_auto_close_timer: float = 0.0

var _compass_bar: Control = null
var _compass_yaw_rad: float = 0.0
var _top_right_hud: VBoxContainer = null
var _tr_status_lbl: Label = null
var _tr_signal_ctrl: Control = null
var _tr_ping_lbl: Label = null
var _tr_id_lbl: Label = null
var _tr_datetime_lbl: Label = null
var _tr_weather_lbl: Label = null
var _tr_players_lbl: Label = null
var _tr_cash_lbl: Label = null
var _tr_bank_lbl: Label = null
var _tr_dirty_lbl: Label = null
var _tr_job_lbl: Label = null
var _tr_family_lbl: Label = null
var _tr_last_ping: int = -999
var _tr_last_clock_key: String = ""
var _tr_last_weather_key: String = ""
var _tr_last_id: int = -999
var _tr_last_players_key: String = ""
var _tr_last_cash: int = -999999
var _tr_last_bank: int = -999999
var _tr_last_dirty: int = -999999
var _tr_last_job: String = ""
var _tr_last_family: String = ""
var _tr_last_has_profile: bool = false
var _map_hub_modal: PanelContainer = null
var _map_hub_sub_lbl: Label = null
var _minimap_tap_btn: Button = null
var _map_hub_last_open_ms: int = 0
var _fallback_ping_http: HTTPRequest = null
var _fallback_ping_in_flight: bool = false
var _fallback_ping_start_msec: int = 0
var _fallback_ping_ms: int = -1
var _fallback_ping_timer: float = 0.0
var _fallback_ping_url_idx: int = 0
var _last_ping_retry_timer: float = 0.0
const _FALLBACK_PING_URLS: Array[String] = [
	"https://clients3.google.com/generate_204",
	"https://www.gstatic.com/generate_204",
	"https://cp.cloudflare.com/generate_204",
]

var _hud_editor_overlay: Control = null
var _hud_editor_active: bool = false
var _hud_editor_mode: String = "foot"
var _hud_editor_selected_id: String = ""
var _hud_editor_dragging: bool = false
var _hud_editor_drag_touch_idx: int = -1
var _hud_editor_drag_start_pos: Vector2 = Vector2.ZERO
var _hud_editor_drag_start_dxy: Vector2 = Vector2.ZERO
var _hud_editor_entries: Dictionary = {}
var _hud_editor_handles: Dictionary = {}
var _hud_editor_sel_lbl: Label = null
var _hud_editor_scale_slider: HSlider = null
var _hud_editor_scale_val: Label = null
var _hud_editor_opacity_slider: HSlider = null
var _hud_editor_opacity_val: Label = null
var _hud_editor_btn_foot: Button = null
var _hud_editor_btn_drive: Button = null
var _hud_editor_saved_vis: Dictionary = {}

var _sickness_overlay: ColorRect = null
var _sickness_badge: PanelContainer = null
var _sickness_badge_lbl: Label = null
var _is_sick_ui: bool = false
var _sick_pulse_t: float = 0.0

var _fainted_blur_rect: ColorRect = null
var _fainted_panel: PanelContainer = null
var _fainted_reason_lbl: Label = null
var _fainted_waiting_lbl: Label = null
var _fainted_timer_lbl: Label = null
var _fainted_status_lbl: Label = null
var _fainted_signal_btn: Button = null
var _fainted_ui_active: bool = false
var _fainted_has_nurse: bool = false
var _fainted_pulse_t: float = 0.0
var _fainted_last_cd_sec: int = -1

var _spawn_fade_rect: ColorRect = null
var _spawn_fade_tween: Tween = null
var _fps_badge_panel: PanelContainer = null
var _hud_shop_hidden: bool = false

const CHAT_REST_TOP := 258.0
const CHAT_HIDDEN_TOP := -260.0
const CHAT_HEIGHT := 246.0
const CHAT_AUTO_CLOSE_SEC := 4.5

const STATE_ID := {
	"IDLE": "DIAM",
	"WALK": "JALAN",
	"WALKING": "JALAN",
	"RUN": "LARI",
	"RUNNING": "LARI",
	"SPRINT": "SPRINT",
	"AIRBORNE": "MELOMPAT",
	"JUMP_PREPARATION": "SIAP LOMPAT",
	"JUMP_TAKEOFF": "TOLAKAN",
	"JUMP_AIRBORNE": "MELOMPAT",
	"FALLING": "JATUH",
	"JUMP_LANDING": "MENDARAT",
	"RECOVERING": "PULIH",
	"CROUCH": "JONGKOK",
	"CLIMB": "MEMANJAT",
	"SIT": "DUDUK",
	"SWIM": "BERENANG",
	"DIVE": "MENYELAM",
	"ENTERING_VEHICLE": "MASUK KENDARAAN",
	"EXITING_VEHICLE": "KELUAR KENDARAAN",
	"FAINTED": "PINGSAN",
}

func _ready() -> void:
	_apply_styles()
	_build_combat_and_phone_ui()
	_setup_modern_top_hud()
	_build_map_hub_modal()
	_bind_world_nodes()
	_connect_controls()
	_refresh_profile_bar()
	_refresh_ping_label()
	_refresh_top_right_hud(true)
	if _safe_get_ping_ms() <= 0:
		if NetworkManager.has_method("ensure_ping_refresh"):
			NetworkManager.call("ensure_ping_refresh")
		else:
			_start_fallback_ping_probe()
	_close_overlays()
	_trigger_screen_spawn_fade(0.75, 1.15)
	GameManager.android_back_pressed.connect(_on_android_back)
	GameManager.profile_updated.connect(_on_profile_updated)
	if SettingsManager.has_signal("graphics_applied"):
		SettingsManager.graphics_applied.connect(_on_graphics_settings_changed)
	call_deferred("_init_hud_layout_system")

func _exit_tree() -> void:
	if GameManager.android_back_pressed.is_connected(_on_android_back):
		GameManager.android_back_pressed.disconnect(_on_android_back)
	if GameManager.profile_updated.is_connected(_on_profile_updated):
		GameManager.profile_updated.disconnect(_on_profile_updated)
	if NetworkManager.chat_received.is_connected(_on_chat_received):
		NetworkManager.chat_received.disconnect(_on_chat_received)
	if NetworkManager.reconnect_state_changed.is_connected(_on_reconnect_state_changed_hud):
		NetworkManager.reconnect_state_changed.disconnect(_on_reconnect_state_changed_hud)
	if NetworkManager.medical_distress_received.is_connected(_on_medical_distress_received):
		NetworkManager.medical_distress_received.disconnect(_on_medical_distress_received)
	if NetworkManager.has_signal("online_players_changed") and NetworkManager.online_players_changed.is_connected(_on_top_hud_network_changed):
		NetworkManager.online_players_changed.disconnect(_on_top_hud_network_changed)
	if NetworkManager.has_signal("ping_updated") and NetworkManager.ping_updated.is_connected(_on_network_ping_updated):
		NetworkManager.ping_updated.disconnect(_on_network_ping_updated)
	if SettingsManager.has_signal("hud_layout_changed") and SettingsManager.hud_layout_changed.is_connected(_apply_all_hud_layouts):
		SettingsManager.hud_layout_changed.disconnect(_apply_all_hud_layouts)
	if SettingsManager.has_signal("graphics_applied") and SettingsManager.graphics_applied.is_connected(_on_graphics_settings_changed):
		SettingsManager.graphics_applied.disconnect(_on_graphics_settings_changed)
	if RoleplayManager.economy_updated.is_connected(_refresh_profile_bar):
		RoleplayManager.economy_updated.disconnect(_refresh_profile_bar)
	if RoleplayManager.mission_updated.is_connected(_on_mission_updated):
		RoleplayManager.mission_updated.disconnect(_on_mission_updated)
	if RoleplayManager.mission_completed.is_connected(_on_mission_completed):
		RoleplayManager.mission_completed.disconnect(_on_mission_completed)
	if RoleplayManager.duty_changed.is_connected(_on_duty_changed):
		RoleplayManager.duty_changed.disconnect(_on_duty_changed)
	if RoleplayManager.job_rejected.is_connected(_on_job_rejected):
		RoleplayManager.job_rejected.disconnect(_on_job_rejected)
	if RoleplayManager.ktp_updated.is_connected(_refresh_doc_hud_buttons):
		RoleplayManager.ktp_updated.disconnect(_refresh_doc_hud_buttons)
	if RoleplayManager.sim_updated.is_connected(_refresh_doc_hud_buttons):
		RoleplayManager.sim_updated.disconnect(_refresh_doc_hud_buttons)
	if RoleplayManager.document_shared.is_connected(_on_document_shared):
		RoleplayManager.document_shared.disconnect(_on_document_shared)
	if RoleplayManager.has_signal("bus_job_updated") and RoleplayManager.bus_job_updated.is_connected(_on_bus_job_updated):
		RoleplayManager.bus_job_updated.disconnect(_on_bus_job_updated)
	if RoleplayManager.has_signal("bus_job_failed") and RoleplayManager.bus_job_failed.is_connected(_on_bus_job_failed):
		RoleplayManager.bus_job_failed.disconnect(_on_bus_job_failed)
	if RoleplayManager.has_signal("sweeper_job_updated") and RoleplayManager.sweeper_job_updated.is_connected(_on_sweeper_job_updated):
		RoleplayManager.sweeper_job_updated.disconnect(_on_sweeper_job_updated)
	if RoleplayManager.has_signal("sweeper_job_failed") and RoleplayManager.sweeper_job_failed.is_connected(_on_sweeper_job_failed):
		RoleplayManager.sweeper_job_failed.disconnect(_on_sweeper_job_failed)
	if RoleplayManager.has_signal("vehicle_insurance_changed") and RoleplayManager.vehicle_insurance_changed.is_connected(_on_vehicle_insurance_changed):
		RoleplayManager.vehicle_insurance_changed.disconnect(_on_vehicle_insurance_changed)
	if RoleplayManager.has_signal("garkot_storage_changed") and RoleplayManager.garkot_storage_changed.is_connected(_on_garkot_storage_changed):
		RoleplayManager.garkot_storage_changed.disconnect(_on_garkot_storage_changed)

	if InventoryManager.inventory_changed.is_connected(_refresh_quick_inv_badge):
		InventoryManager.inventory_changed.disconnect(_refresh_quick_inv_badge)
	if InventoryManager.equipped_changed.is_connected(_on_equipped_item_changed):
		InventoryManager.equipped_changed.disconnect(_on_equipped_item_changed)
	if VoiceChatManager.mic_state_changed.is_connected(_on_voice_mic_state_changed):
		VoiceChatManager.mic_state_changed.disconnect(_on_voice_mic_state_changed)
	if VoiceChatManager.has_signal("talk_channel_changed") and VoiceChatManager.talk_channel_changed.is_connected(_on_voice_talk_channel_changed):
		VoiceChatManager.talk_channel_changed.disconnect(_on_voice_talk_channel_changed)
	if InventoryManager.inventory_changed.is_connected(_refresh_radio_ui):
		InventoryManager.inventory_changed.disconnect(_refresh_radio_ui)
	if VoiceChatManager.mic_level_changed.is_connected(_on_voice_mic_level_changed):
		VoiceChatManager.mic_level_changed.disconnect(_on_voice_mic_level_changed)
	if VoiceChatManager.voice_range_changed.is_connected(_on_voice_range_changed):
		VoiceChatManager.voice_range_changed.disconnect(_on_voice_range_changed)
	if VoiceChatManager.voice_feedback.is_connected(_show_toast):
		VoiceChatManager.voice_feedback.disconnect(_show_toast)

func _on_profile_updated(_profile: PlayerProfile) -> void:
	_refresh_profile_bar()

func _apply_styles() -> void:
	top_bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 14, 1))
	minimap_box.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_GOLD, 12, 2))
	var clock_sb := UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 10, 1)
	clock_sb.content_margin_left = 10
	clock_sb.content_margin_right = 10
	clock_sb.content_margin_top = 5
	clock_sb.content_margin_bottom = 5
	clock_badge.add_theme_stylebox_override("panel", clock_sb)
	mission_banner.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_EMERALD, 12, 1))
	item_toast.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_GOLD, 12, 1))
	chat_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 14, 1))
	pause_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	info_popup.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_EMERALD, 18, 2))

	UIThemeHelper.style_input(chat_input)
	HudIconDrawer.apply_to_button(btn_jump, "jump", Color(0.96, 0.98, 1.0, 0.96), 0.66, true, Color(0.24, 0.72, 1.0, 1.0), false)
	HudIconDrawer.apply_to_button(btn_crouch, "crouch", Color(0.96, 0.98, 1.0, 0.96), 0.66, true, Color(0.24, 0.72, 1.0, 1.0), false)
	UIThemeHelper.style_touch_button(btn_interact, true)
	UIThemeHelper.style_touch_button(quick_inv_badge, false)
	top_bar.visible = false
	clock_badge.visible = false
	minimap_box.anchor_left = 0.0
	minimap_box.anchor_top = 0.0
	minimap_box.anchor_right = 0.0
	minimap_box.anchor_bottom = 0.0
	minimap_box.offset_left = 18.0
	minimap_box.offset_top = 14.0
	minimap_box.offset_right = 330.0
	minimap_box.offset_bottom = 236.0
	btn_roleplay.visible = false
	btn_roleplay.disabled = true
	btn_pause.visible = false
	btn_pause.disabled = true
	HudIconDrawer.apply_to_button(btn_chat, "chat", Color(0.96, 0.98, 1.0, 0.96), 0.66, false, Color(0.24, 0.72, 1.0, 1.0), false)
	HudIconDrawer.apply_to_button(btn_inventory, "bag", Color(0.98, 0.86, 0.42, 0.98), 0.66, false, Color(0.96, 0.62, 0.04, 1.0), false)
	for mb: BaseButton in [btn_jump, btn_crouch, btn_interact, btn_chat, btn_inventory]:
		MultiTouchButtonHelper.attach(mb)
	UIThemeHelper.style_button(btn_send_chat, true)
	UIThemeHelper.style_button(btn_resume, true)
	UIThemeHelper.style_button(btn_open_settings, false)
	UIThemeHelper.style_button(btn_back_lobby, false, true)
	UIThemeHelper.style_button(info_close_btn, true)

	btn_interact.visible = false
	water_controls.visible = false
	ring_oxygen.visible = false
	item_toast.visible = false
	if btn_mic != null:
		btn_mic.visible = true
	_build_voice_chat_row()
	_refresh_mic_button(VoiceChatManager.mic_enabled, VoiceChatManager.is_speaking)
	_refresh_radio_ui()
	_refresh_voice_range_ui()
	_refresh_quick_inv_badge()

func _bind_world_nodes() -> void:
	var tree := get_tree()
	var scene: Node = tree.current_scene if tree != null else null
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController
	if _player == null and scene != null:
		_player = scene.find_child("PlayerCharacter", true, false) as PlayerController

	if _player != null:
		_player.state_changed.connect(_on_player_state_changed)
		_player.interact_prompt_changed.connect(_on_interact_prompt_changed)
		_player.info_interact_triggered.connect(_on_info_interact_triggered)
		_player.vehicle_entered.connect(_on_vehicle_entered)
		_player.vehicle_exited.connect(_on_vehicle_exited)
		_player.water_state_changed.connect(_on_water_state_changed)
		_player.vitals_changed.connect(_on_vitals_changed)
		_player.needs_changed.connect(_on_needs_changed)
		_player.fainted_started.connect(_on_player_fainted_started)
		_player.fainted_updated.connect(_on_player_fainted_updated)
		_player.revived.connect(_on_player_revived)
		_player.sickness_changed.connect(_on_player_sickness_changed)
		_player.player_fainted.connect(func() -> void:
			_reset_sprint_hold()
		)
		_player.underwater_camera_changed.connect(func(uw: bool) -> void: underwater_tint.visible = uw)
		_player.attack_feedback.connect(_show_toast)
		_player.weapon_state_changed.connect(_on_weapon_state_changed)
		_on_vitals_changed(_player.health, _player.armor, 100.0, false)
		_on_needs_changed(_player.hunger, _player.thirst)
		_on_weapon_state_changed(InventoryManager.equipped_item_id, _player.pistol_mag_ammo, InventoryManager.get_item_qty("ammo_9mm"))

	if scene != null:
		_streamer = scene.find_child("WorldStreamer", true, false) as NusantaraWorldStreamer
		if _streamer != null:
			_streamer.district_changed.connect(func(d_name: String) -> void: _current_district = d_name)

		_env_ctrl = scene.find_child("EnvironmentController", true, false) as NusantaraEnvironmentController
		if _env_ctrl != null:
			_env_ctrl.time_updated.connect(_on_time_updated)
			_on_time_updated(_env_ctrl.current_hour, _env_ctrl.get_weather_label())

		_runtime = scene.find_child("WorldRuntime", true, false) as NusantaraWorldRuntime
		_open_world = scene as NusantaraOpenWorld

func _connect_controls() -> void:
	joystick.joystick_moved.connect(func(vec: Vector2) -> void:
		if _player != null:
			_player.set_move_input(vec)
	)
	camera_zone.gui_input.connect(_on_camera_zone_input)

	btn_jump.pressed.connect(func() -> void:
		if _player != null:
			_player.request_jump()
	)
	btn_sprint.hold_changed.connect(func(is_held: bool) -> void:
		_sprint_on = is_held
		if _player != null:
			_player.toggle_sprint(is_held)
	)
	btn_crouch.pressed.connect(func() -> void:
		if _player != null:
			_player.toggle_crouch()
			if _sprint_on or btn_sprint.is_held:
				_reset_sprint_hold()
	)
	btn_interact.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _player != null:
			_player.trigger_interact()
	)

	btn_swim_up.hold_changed.connect(func(_h: bool) -> void: _sync_water_vertical())
	btn_dive_down.hold_changed.connect(func(_h: bool) -> void: _sync_water_vertical())

	btn_mic.hold_changed.connect(func(is_held: bool) -> void:
		if VoiceChatManager.has_method("set_mic_held"):
			VoiceChatManager.set_mic_held(is_held)
		else:
			VoiceChatManager.set_mic_enabled(is_held)
	)
	if btn_radio != null:
		btn_radio.hold_changed.connect(func(is_held: bool) -> void:
			if VoiceChatManager.has_method("set_radio_held"):
				VoiceChatManager.set_radio_held(is_held)
		)
	VoiceChatManager.mic_state_changed.connect(_on_voice_mic_state_changed)
	if VoiceChatManager.has_signal("talk_channel_changed"):
		VoiceChatManager.talk_channel_changed.connect(_on_voice_talk_channel_changed)
	VoiceChatManager.mic_level_changed.connect(_on_voice_mic_level_changed)
	VoiceChatManager.voice_range_changed.connect(_on_voice_range_changed)
	VoiceChatManager.voice_feedback.connect(_show_toast)
	InventoryManager.inventory_changed.connect(_refresh_radio_ui)

	btn_chat.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_chat_open(not _chat_open)
	)
	btn_send_chat.pressed.connect(_send_chat)
	chat_input.text_submitted.connect(func(_t: String) -> void: _send_chat())
	chat_input.text_changed.connect(func(_t: String) -> void:
		if _chat_open:
			_chat_auto_close_timer = CHAT_AUTO_CLOSE_SEC
	)
	NetworkManager.chat_received.connect(_on_chat_received)
	NetworkManager.reconnect_state_changed.connect(_on_reconnect_state_changed_hud)
	NetworkManager.medical_distress_received.connect(_on_medical_distress_received)
	if NetworkManager.has_signal("online_players_changed"):
		NetworkManager.online_players_changed.connect(_on_top_hud_network_changed)
	if SettingsManager.has_signal("hud_layout_changed"):
		SettingsManager.hud_layout_changed.connect(_apply_all_hud_layouts)

	btn_inventory.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_toggle_inventory_wheel()
	)
	quick_inv_badge.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_toggle_inventory_wheel()
	)
	inventory_wheel.closed.connect(func() -> void:
		_refresh_quick_inv_badge()
	)
	inventory_wheel.item_activated.connect(_on_wheel_item_activated)
	inventory_wheel.open_shop_requested.connect(func() -> void:
		if _player != null and _player.is_fainted:
			_show_toast("Kamu sedang pingsan! Tidak bisa membuka toko.")
			return
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(2)
	)
	InventoryManager.inventory_changed.connect(_refresh_quick_inv_badge)
	InventoryManager.equipped_changed.connect(_on_equipped_item_changed)

	minimap_box.gui_input.connect(_on_minimap_box_input)
	world_map_overlay.closed.connect(_on_world_map_closed)
	if world_map_overlay.has_signal("menu_requested"):
		world_map_overlay.menu_requested.connect(_open_map_hub)
	world_map_overlay.gps_waypoint_changed.connect(_on_gps_waypoint_changed)
	world_map_overlay.fast_travel_requested.connect(_on_fast_travel_requested)
	driving_hud.refuel_requested.connect(_on_spbu_refuel_requested)
	driving_hud.horn_pressed.connect(_on_driving_horn_pressed)

	btn_roleplay.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(0)
	)
	roleplay_panel.closed.connect(_close_overlays)
	roleplay_panel.item_used.connect(_on_rp_item_used)
	roleplay_panel.admin_command_requested.connect(_on_admin_command_requested)
	roleplay_panel.open_ktp_form_requested.connect(_open_ktp_modal)
	roleplay_panel.view_ktp_card_requested.connect(_open_my_ktp_card)
	roleplay_panel.view_sim_card_requested.connect(_open_my_sim_card)
	roleplay_panel.open_sim_desk_requested.connect(_open_sim_polisi_modal)
	roleplay_panel.view_shared_document_requested.connect(_open_shared_document_card)

	RoleplayManager.economy_updated.connect(_refresh_profile_bar)
	RoleplayManager.mission_updated.connect(_on_mission_updated)
	RoleplayManager.mission_completed.connect(_on_mission_completed)
	RoleplayManager.duty_changed.connect(_on_duty_changed)
	RoleplayManager.job_rejected.connect(_on_job_rejected)
	RoleplayManager.ktp_updated.connect(_refresh_doc_hud_buttons)
	RoleplayManager.sim_updated.connect(_refresh_doc_hud_buttons)
	RoleplayManager.document_shared.connect(_on_document_shared)
	if RoleplayManager.has_signal("bus_job_updated"):
		RoleplayManager.bus_job_updated.connect(_on_bus_job_updated)
	if RoleplayManager.has_signal("bus_job_failed"):
		RoleplayManager.bus_job_failed.connect(_on_bus_job_failed)
	if RoleplayManager.has_signal("sweeper_job_updated"):
		RoleplayManager.sweeper_job_updated.connect(_on_sweeper_job_updated)
	if RoleplayManager.has_signal("sweeper_job_failed"):
		RoleplayManager.sweeper_job_failed.connect(_on_sweeper_job_failed)
	if RoleplayManager.has_signal("vehicle_insurance_changed"):
		RoleplayManager.vehicle_insurance_changed.connect(_on_vehicle_insurance_changed)
	if RoleplayManager.has_signal("garkot_storage_changed"):
		RoleplayManager.garkot_storage_changed.connect(_on_garkot_storage_changed)
	if NetworkManager.has_signal("ping_updated") and not NetworkManager.ping_updated.is_connected(_on_network_ping_updated):
		NetworkManager.ping_updated.connect(_on_network_ping_updated)

	btn_pause.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_pause()
	)
	btn_resume.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	btn_open_settings.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		pause_modal.visible = false
		dim_overlay.visible = true
		_bring_overlay_to_front(settings_panel)
		settings_panel.open_panel()
	)
	settings_panel.closed.connect(func() -> void: _open_map_hub())
	if settings_panel.has_signal("open_hud_editor_requested"):
		settings_panel.open_hud_editor_requested.connect(_open_hud_editor)
	btn_back_lobby.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_save_logout_checkpoint()
		if _env_ctrl != null:
			_env_ctrl.save_world_time()
		NetworkManager.disconnect_session()
		GameManager.load_scene_async(GameManager.MAIN_MENU_SCENE_PATH, "Kembali ke Lobi 3D Nusantara...")
	)
	info_close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)

	driving_hud.exit_requested.connect(_on_exit_vehicle_requested)

func _sync_water_vertical() -> void:
	if _player != null:
		_player.set_water_vertical_inputs(btn_swim_up.is_held, btn_dive_down.is_held)

func _on_reconnect_state_changed_hud(is_blocking: bool, _title: String, _subtitle: String, _attempt: int, _retry_sec: float, _recovered: bool) -> void:
	if is_blocking:
		_cam_finger_index = -1
		_cam_mouse_down = false
		_reset_sprint_hold()
		if _player != null:
			_player.set_move_input(Vector2.ZERO)

func _set_chat_open(should_open: bool) -> void:
	if should_open:
		_chat_auto_close_timer = CHAT_AUTO_CLOSE_SEC
	else:
		_chat_auto_close_timer = 0.0
	if _chat_open == should_open and chat_panel.visible == should_open:
		return
	_chat_open = should_open
	if _chat_tween != null and _chat_tween.is_valid():
		_chat_tween.kill()
	if should_open:
		if chat_panel.get_parent() == self:
			move_child(chat_panel, get_child_count() - 1)
		if item_toast != null and item_toast.get_parent() == self:
			move_child(item_toast, get_child_count() - 1)
		chat_panel.visible = true
		chat_panel.clip_contents = true
		chat_panel.offset_top = CHAT_HIDDEN_TOP
		chat_panel.offset_bottom = CHAT_HIDDEN_TOP + CHAT_HEIGHT
		chat_panel.modulate.a = 0.0
		_chat_tween = create_tween()
		_chat_tween.set_parallel(true)
		_chat_tween.set_trans(Tween.TRANS_CUBIC)
		_chat_tween.set_ease(Tween.EASE_OUT)
		_chat_tween.tween_property(chat_panel, "offset_top", CHAT_REST_TOP, 0.34)
		_chat_tween.tween_property(chat_panel, "offset_bottom", CHAT_REST_TOP + CHAT_HEIGHT, 0.34)
		_chat_tween.tween_property(chat_panel, "modulate:a", 1.0, 0.26)
	else:
		chat_input.release_focus()
		_chat_tween = create_tween()
		_chat_tween.set_parallel(true)
		_chat_tween.set_trans(Tween.TRANS_CUBIC)
		_chat_tween.set_ease(Tween.EASE_IN)
		_chat_tween.tween_property(chat_panel, "offset_top", CHAT_HIDDEN_TOP, 0.48)
		_chat_tween.tween_property(chat_panel, "offset_bottom", CHAT_HIDDEN_TOP + CHAT_HEIGHT, 0.48)
		_chat_tween.tween_property(chat_panel, "modulate:a", 0.0, 0.42)
		_chat_tween.finished.connect(func() -> void:
			if not _chat_open:
				chat_panel.visible = false
		)

func _send_chat() -> void:
	var txt := chat_input.text.strip_edges()
	if txt.is_empty():
		return
	if not NetworkManager.is_online_ready():
		_show_toast("Koneksi terputus. Menghubungkan ulang ke server...")
		NetworkManager.retry_reconnect_now()
		return
	chat_input.text = ""
	_chat_auto_close_timer = CHAT_AUTO_CLOSE_SEC
	NetworkManager.send_chat_message(txt)

func _on_chat_received(sender: String, msg: String) -> void:
	chat_log.append_text("%s: %s\n" % [sender, msg])
	if not _is_any_overlay_open() and not _hud_editor_active:
		if not _chat_open:
			_set_chat_open(true)
		else:
			_chat_auto_close_timer = CHAT_AUTO_CLOSE_SEC

func _build_voice_chat_row() -> void:
	var chat_vbox := $ChatPanel/VBox as VBoxContainer
	if chat_vbox == null or _voice_range_btn != null:
		return
	var row := HBoxContainer.new()
	row.name = "VoiceRow"
	row.add_theme_constant_override("separation", 8)

	_voice_status_lbl = Label.new()
	_voice_status_lbl.name = "VoiceStatusLabel"
	_voice_status_lbl.custom_minimum_size = Vector2(96, 0)
	_voice_status_lbl.add_theme_font_size_override("font_size", 13)
	_voice_status_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88, 1))
	_voice_status_lbl.text = "VOICE: OFF"
	row.add_child(_voice_status_lbl)

	_voice_level_bar = ProgressBar.new()
	_voice_level_bar.name = "VoiceLevelBar"
	_voice_level_bar.custom_minimum_size = Vector2(0, 12)
	_voice_level_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_voice_level_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_voice_level_bar.min_value = 0.0
	_voice_level_bar.max_value = 100.0
	_voice_level_bar.value = 0.0
	_voice_level_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.08, 0.10, 0.14, 0.92)
	bar_bg.set_corner_radius_all(4)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = UIThemeHelper.COL_EMERALD
	bar_fill.set_corner_radius_all(4)
	_voice_level_bar.add_theme_stylebox_override("background", bar_bg)
	_voice_level_bar.add_theme_stylebox_override("fill", bar_fill)
	row.add_child(_voice_level_bar)

	_voice_range_btn = Button.new()
	_voice_range_btn.name = "BtnVoiceRange"
	_voice_range_btn.custom_minimum_size = Vector2(126, 36)
	_voice_range_btn.add_theme_font_size_override("font_size", 13)
	UIThemeHelper.style_button(_voice_range_btn, false)
	_voice_range_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		VoiceChatManager.cycle_range_mode()
	)
	row.add_child(_voice_range_btn)

	chat_vbox.add_child(row)
	chat_vbox.move_child(row, 0)

func _on_voice_mic_state_changed(is_enabled: bool, is_speaking: bool) -> void:
	_refresh_mic_button(is_enabled, is_speaking)

func _on_voice_talk_channel_changed(_channel: int, is_enabled: bool, is_speaking: bool) -> void:
	_refresh_mic_button(is_enabled, is_speaking)
	_refresh_radio_ui()

func _on_voice_mic_level_changed(level: float) -> void:
	var pct := clampf(level * 100.0, 0.0, 100.0)
	if _voice_level_bar != null:
		_voice_level_bar.value = pct
	if ring_radio != null and VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.RADIO and VoiceChatManager.mic_enabled:
		ring_radio.value = maxf(35.0, pct)

func _on_voice_range_changed(_range_mode: int, _label: String) -> void:
	_refresh_voice_range_ui()

func _get_mic_phase_value() -> float:
	match VoiceChatManager.range_mode:
		VoiceChatManager.RangeMode.WHISPER:
			return 33.33
		VoiceChatManager.RangeMode.SHOUT:
			return 100.0
		_:
			return 66.67

func _refresh_radio_ui() -> void:
	var owned := InventoryManager.get_item_qty("radio") > 0
	var radio_active := (VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.RADIO) and VoiceChatManager.mic_enabled
	var radio_speaking := radio_active and VoiceChatManager.is_speaking
	if btn_radio != null:
		btn_radio.modulate = Color(1.0, 1.0, 1.0, 1.0) if owned else Color(0.68, 0.72, 0.80, 0.52)
		btn_radio.set_icon_active(radio_active, radio_speaking)
	if ring_radio != null:
		ring_radio.active_state = radio_active
		ring_radio.speaking_state = radio_speaking
		if radio_active:
			ring_radio.accent_color = Color(0.09, 0.88, 0.56, 1.0)
			ring_radio.value = maxf(ring_radio.value, 85.0)
		elif owned:
			ring_radio.accent_color = Color(0.84, 0.32, 0.92, 1.0)
			ring_radio.value = 0.0
		else:
			ring_radio.accent_color = Color(0.46, 0.48, 0.56, 1.0)
			ring_radio.value = 0.0

func _refresh_voice_range_ui() -> void:
	var mode := VoiceChatManager.range_mode
	if btn_mic != null:
		var dots := 2
		if mode == VoiceChatManager.RangeMode.WHISPER:
			dots = 1
		elif mode == VoiceChatManager.RangeMode.SHOUT:
			dots = 3
		btn_mic.set_range_dots(dots)
	if ring_mic != null:
		ring_mic.value = _get_mic_phase_value()
	_refresh_radio_ui()
	if _voice_range_btn == null:
		return
	var lbl := VoiceChatManager.get_range_label()
	var dist := VoiceChatManager.get_range_distance()
	_voice_range_btn.text = "JARAK: %s (%dm)" % [lbl, int(dist)]

func _refresh_mic_button(is_enabled: bool, is_speaking: bool) -> void:
	var mic_on := is_enabled and (VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.MIC or VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.RADIO)
	var mic_btn_on := is_enabled and (VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.MIC)
	if btn_mic != null:
		btn_mic.set_icon_active(mic_btn_on, mic_btn_on and is_speaking)
	# Indikator HUD mic melingkar: panjang busur mengikuti 3 fase (Bisik 1/3, Normal 2/3, Teriak 3/3)
	# dan berubah hijau penuh saat tombol bicara ditekan.
	if ring_mic != null:
		ring_mic.active_state = mic_on
		ring_mic.speaking_state = mic_on and is_speaking
		ring_mic.value = _get_mic_phase_value()
		if mic_on:
			ring_mic.accent_color = Color(0.14, 0.92, 0.54, 1.0)
		else:
			ring_mic.accent_color = Color(0.96, 0.98, 1.0, 0.92)
	_refresh_radio_ui()
	if not is_enabled:
		if _voice_status_lbl != null:
			_voice_status_lbl.text = "VOICE: TAHAN"
			_voice_status_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88, 1))
		if _voice_level_bar != null:
			_voice_level_bar.value = 0.0
	elif is_speaking:
		if _voice_status_lbl != null:
			_voice_status_lbl.text = "RADIO ON" if VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.RADIO else "BICARA"
			_voice_status_lbl.add_theme_color_override("font_color", Color(0.24, 0.96, 0.62, 1))
	else:
		if _voice_status_lbl != null:
			_voice_status_lbl.text = "RADIO: SIAP" if VoiceChatManager.active_channel == VoiceChatManager.TalkChannel.RADIO else "VOICE: AKTIF"
			_voice_status_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)

func _on_mission_completed(title: String, reward: int) -> void:
	_on_info_interact_triggered("MISI SELESAI!", "%s\nUpah diterima: %s" % [title, GameManager.format_rupiah(reward)])

func _on_duty_changed(_job_id: String, on_duty: bool, _uniform_id: String) -> void:
	_refresh_profile_bar()
	if on_duty:
		_show_toast("ON DUTY: " + RoleplayManager.get_active_job_title())
	else:
		_show_toast("OFF DUTY: Kembali ke pakaian sipil awal")

func _on_job_rejected(reason: String) -> void:
	_show_toast(reason if not reason.is_empty() else "Pekerjaan terkunci!")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_V and not ke.echo:
			if ke.pressed:
				if not chat_input.has_focus():
					VoiceChatManager.set_mic_enabled(true)
					get_viewport().set_input_as_handled()
			else:
				VoiceChatManager.set_mic_enabled(false)
			return
		if ke.pressed and not ke.echo:
			if chat_input.has_focus():
				return
			if _player != null and _player.is_fainted:
				if ke.keycode == KEY_TAB or ke.keycode == KEY_I:
					_toggle_inventory_wheel()
					get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_TAB or ke.keycode == KEY_I:
				_toggle_inventory_wheel()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_M:
				_toggle_world_map()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_F and _player != null:
				_player.trigger_punch()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_H and _active_vehicle == null and not _is_any_overlay_open() and not _current_foot_garkot_key.is_empty():
				_play_foot_garkot_horn()
				_open_garkot_modal(_current_foot_garkot_key)
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_G and _player != null:
				_player.trigger_shoot()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_R and _player != null:
				_player.reload_pistol()
				get_viewport().set_input_as_handled()

func _on_minimap_box_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tapped = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			tapped = true
	if tapped:
		minimap_box.accept_event()
		_request_open_map_hub()

func _request_open_map_hub() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _map_hub_last_open_ms < 220:
		return
	_map_hub_last_open_ms = now_ms
	if _hud_editor_active or _fainted_ui_active:
		return
	AudioManager.play_ui_click()
	_open_map_hub()

func _bring_overlay_to_front(overlay: Control) -> void:
	if dim_overlay != null and dim_overlay.get_parent() == self:
		move_child(dim_overlay, get_child_count() - 1)
	if overlay != null and overlay.get_parent() == self:
		move_child(overlay, get_child_count() - 1)
	if item_toast != null and item_toast.get_parent() == self:
		move_child(item_toast, get_child_count() - 1)

func _toggle_world_map() -> void:
	if world_map_overlay.visible:
		world_map_overlay.close_map()
	else:
		_close_overlays()
		if _player != null:
			_player.set_move_input(Vector2.ZERO)
		_sync_world_map_state()
		world_map_overlay.open_map()

func _on_world_map_closed() -> void:
	_refresh_quick_inv_badge()

func _on_gps_waypoint_changed(active: bool, target_pos: Vector3, label: String) -> void:
	var was_active := _gps_active
	_gps_active = active
	_gps_target = target_pos
	_gps_label = label
	_gps_poi_id = world_map_overlay.get_gps_poi_id() if active else ""
	if active:
		_show_toast("GPS dipasang ke: " + label)
	elif was_active:
		_show_toast("Penanda GPS dihapus.")

func _on_fast_travel_requested(region_id: String) -> void:
	if _open_world != null:
		var dest_label: String = _open_world.teleport_to_region(region_id)
		_show_toast("Tiba di: " + dest_label)

func _sync_world_map_state() -> void:
	if _player == null:
		return
	var in_veh := (_active_vehicle != null and is_instance_valid(_active_vehicle))
	var pos: Vector3 = _active_vehicle.global_position if in_veh else _player.global_position
	var yaw: float = (_active_vehicle.global_rotation.y + PI) if in_veh else (_player.visual_root.global_rotation.y if _player.visual_root != null else _player.global_rotation.y)
	var rem_pts: Array[Vector3] = []
	if _runtime != null:
		rem_pts = _runtime.get_remote_positions()
	world_map_overlay.update_live_state(pos, yaw, _mission_active, _mission_target, _mission_title, rem_pts, _gps_active, _gps_target, _gps_label, _gps_poi_id)

func _toggle_inventory_wheel() -> void:
	if inventory_wheel.visible:
		inventory_wheel.close_wheel()
	else:
		_close_overlays()
		inventory_wheel.open_wheel()

func _on_equipped_item_changed(_item_id: String) -> void:
	_refresh_quick_inv_badge()

func _refresh_quick_inv_badge() -> void:
	if quick_inv_badge != null:
		quick_inv_badge.visible = false

func _show_toast(msg: String) -> void:
	toast_lbl.text = msg
	item_toast.visible = true
	_toast_timer = 2.4

func _on_wheel_item_activated(item_id: String) -> void:
	if _player != null and _player.is_fainted:
		_show_toast("Kamu sedang pingsan! Tidak bisa makan, minum, atau memakai barang.")
		return
	var def := InventoryManager.get_item_def(item_id)
	if bool(def.get("consumable", false)):
		if item_id == "toolkit" or item_id == "jerrycan":
			_on_rp_item_used(item_id)
			return
		if InventoryManager.consume_item(item_id):
			_on_rp_item_used(item_id)
		return

	InventoryManager.equip_item(item_id)
	if item_id == "smartphone":
		_close_overlays()
		if _smartphone_ui != null:
			var t_str := clock_time_lbl.text if clock_time_lbl != null else "12:00 WIB"
			if _smartphone_ui.get_parent() == self:
				move_child(_smartphone_ui, get_child_count() - 1)
			_smartphone_ui.open_phone(t_str)
	elif item_id == "citizen_card":
		if RoleplayManager.has_ktp():
			_open_my_ktp_card()
		else:
			_close_overlays()
			dim_overlay.visible = true
			_bring_overlay_to_front(roleplay_panel)
			roleplay_panel.open_panel(5)
	else:
		_show_toast("Perlengkapan aktif: " + str(def["name"]))

func _find_nearest_vehicle(max_dist: float = 8.0) -> NusantaraVehicle:
	if _active_vehicle != null and is_instance_valid(_active_vehicle):
		return _active_vehicle
	var tree := get_tree()
	var scene: Node = tree.current_scene if tree != null else null
	if _player == null or scene == null:
		return null
	var best_veh: NusantaraVehicle = null
	var best_d2 := max_dist * max_dist
	var candidates: Array[Node] = []
	var garage: Node = scene.get_node_or_null("WorldVehicles")
	if garage != null:
		candidates.append_array(garage.get_children())
	candidates.append_array(scene.get_children())
	for n: Node in candidates:
		if n is NusantaraVehicle:
			var v := n as NusantaraVehicle
			var d2 := v.global_position.distance_squared_to(_player.global_position)
			if d2 < best_d2:
				best_d2 = d2
				best_veh = v
	return best_veh

func _try_repair_nearest_vehicle(consume_toolkit: bool = false) -> bool:
	var best_veh := _find_nearest_vehicle(6.5)
	if best_veh == null:
		_show_toast("Dekati kendaraan (maks 6m) untuk memakai Toolkit.")
		return false
	if best_veh.get_health() >= 99.5:
		_show_toast("Kondisi kendaraan sudah prima (100%)!")
		return false
	var rep := best_veh.repair_damage_fraction(0.5)
	if consume_toolkit:
		InventoryManager.consume_item("toolkit")
	_show_toast("Toolkit dipakai: kerusakan diperbaiki 50%% (%d%% → %d%%)!" % [roundi(float(rep["old_hp"])), roundi(float(rep["new_hp"]))])
	return true

func _try_refuel_nearest_jerrycan(consume_can: bool = false) -> bool:
	var best_veh := _find_nearest_vehicle(8.0)
	if best_veh == null:
		_show_toast("Dekati kendaraan (maks 8m) untuk memakai Jerigen Minyak.")
		return false
	if best_veh.get_fuel() >= 99.5:
		_show_toast("Tangki BBM kendaraan sudah penuh 100%!")
		return false
	var added := best_veh.refuel_amount(50.0)
	if consume_can:
		InventoryManager.consume_item("jerrycan")
	_show_toast("Jerigen Minyak digunakan: +%d%% BBM (sekarang %d%%)!" % [roundi(added), roundi(best_veh.get_fuel())])
	return true

func _debit_cash(amount: int) -> bool:
	if GameManager.current_profile == null:
		return false
	if GameManager.current_profile.cash < amount:
		return false
	GameManager.current_profile.cash -= amount
	GameManager.save_profile()
	if RoleplayManager != null and RoleplayManager.has_signal("economy_updated"):
		RoleplayManager.emit_signal("economy_updated")
	_refresh_profile_bar()
	return true

func _is_near_spbu(pos: Vector3) -> bool:
	if _open_world == null:
		return false
	for sp: Vector3 in _open_world.get_spbu_spots():
		if Vector2(pos.x - sp.x, pos.z - sp.z).length() <= 16.0:
			return true
	return false

func _on_spbu_refuel_requested() -> void:
	var veh := _find_nearest_vehicle(14.0)
	if veh == null:
		_show_toast("Dekati kendaraan untuk mengisi BBM di SPBU.")
		return
	if veh.get_fuel() >= 99.5:
		_show_toast("Tangki BBM sudah penuh 100%!")
		return
	if not _debit_cash(40000):
		_show_toast("Uang tunai kurang (butuh Rp 40.000)!")
		return
	veh.refuel_full()
	_show_toast("BBM diisi penuh 100% (-Rp 40.000)!")

func _on_rp_item_used(item_id: String) -> void:
	if _player == null:
		return
	if _player.is_fainted:
		_show_toast("Kamu sedang pingsan! Tidak bisa makan, minum, atau memakai barang.")
		return
	match item_id:
		"water":
			_player.add_thirst(45.0)
			_show_toast("Air Mineral diminum (+45 Haus)")
		"nasi_padang":
			_player.add_hunger(50.0)
			_show_toast("Nasi Padang dimakan (+50 Lapar)")
		"cigarette":
			_player.add_armor(25.0)
			_show_toast("Rokok dihisap (+25 Darah Putih / Armor)")
		"bandage":
			_player.heal_health(25.0)
			_show_toast("Perban dipasang (+25 HP)")
		"medkit":
			_player.heal_health(100.0)
			_player.refill_oxygen_full()
			_show_toast("Kotak P3K digunakan (HP & O2 100%)")
		"armor_vest":
			_player.add_armor(100.0)
			_show_toast("Rompi Pelindung dipakai (Armor 100%)")
		"float_vest":
			_player.refill_oxygen_full()
			_show_toast("Rompi Pelampung aktif (O2 100%)")
		"jerrycan":
			_try_refuel_nearest_jerrycan(true)
		"toolkit":
			_try_repair_nearest_vehicle(true)

func _is_any_overlay_open() -> bool:
	if _fainted_ui_active:
		return true
	if inventory_wheel.visible or roleplay_panel.visible or pause_modal.visible or settings_panel.visible or world_map_overlay.visible or info_popup.visible:
		return true
	if _smartphone_ui != null and _smartphone_ui.visible:
		return true
	if _wardrobe_panel != null and _wardrobe_panel.visible:
		return true
	if _gun_shop_modal != null and _gun_shop_modal.visible:
		return true
	if _insurance_modal != null and _insurance_modal.visible:
		return true
	if _garkot_modal != null and _garkot_modal.visible:
		return true
	if _ktp_modal != null and _ktp_modal.visible:
		return true
	if _item_shop_modal != null and _item_shop_modal.visible:
		return true
	if _identity_card_hud != null and _identity_card_hud.visible:
		return true
	if _sim_polisi_modal != null and _sim_polisi_modal.visible:
		return true
	if _clothing_shop_modal != null and _clothing_shop_modal.visible:
		return true
	if _bus_terminal_modal != null and _bus_terminal_modal.visible:
		return true
	if _sweeper_depot_modal != null and _sweeper_depot_modal.visible:
		return true
	if _map_hub_modal != null and _map_hub_modal.visible:
		return true
	if _hud_editor_active:
		return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_cam_finger_index = -1
		_cam_mouse_down = false

func _on_camera_zone_input(event: InputEvent) -> void:
	if _player == null or _is_any_overlay_open():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled and _cam_finger_index == -1:
			_cam_finger_index = st.index
			camera_zone.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			camera_zone.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _cam_finger_index == -1:
			_cam_mouse_down = true
			camera_zone.accept_event()

func _input(event: InputEvent) -> void:
	if _hud_editor_active:
		_handle_hud_editor_input(event)
		return
	if _is_any_overlay_open():
		_cam_finger_index = -1
		_cam_mouse_down = false
		return
	# Fallback hit-test langsung pada MinimapBox agar ketukan Maps selalu membuka Menu Pengaturan/Peta di semua perangkat
	if minimap_box != null and minimap_box.is_visible_in_tree() and not _fainted_ui_active:
		var map_tap_pos := Vector2(-9999.0, -9999.0)
		var is_map_tap := false
		if event is InputEventScreenTouch:
			var mst := event as InputEventScreenTouch
			if mst.pressed and not mst.canceled:
				map_tap_pos = mst.position
				is_map_tap = true
		elif event is InputEventMouseButton:
			var mmb := event as InputEventMouseButton
			if mmb.pressed and mmb.button_index == MOUSE_BUTTON_LEFT:
				map_tap_pos = mmb.position
				is_map_tap = true
		if is_map_tap:
			var inv_map := minimap_box.get_global_transform_with_canvas().affine_inverse()
			var local_map_pt := inv_map * map_tap_pos
			if Rect2(Vector2.ZERO, minimap_box.size).has_point(local_map_pt):
				_cam_finger_index = -1
				_cam_mouse_down = false
				get_viewport().set_input_as_handled()
				_request_open_map_hub()
				return
	# Semua perpindahan & pelepasan kamera aktif diproses di SATU jalur (_input)
	# agar tidak double-fire atau nyangkut saat jari bergeser melewati tepi zona.
	if _cam_finger_index != -1:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if (not st.pressed or st.canceled) and st.index == _cam_finger_index:
				_cam_finger_index = -1
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.index == _cam_finger_index and _player != null:
				_player.add_camera_look(sd.relative)
	if _cam_mouse_down:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device != -1 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_cam_mouse_down = false
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != -1 and _player != null:
				_player.add_camera_look(mm.relative)

func _process(delta: float) -> void:
	if _chat_open and not _hud_editor_active and not chat_input.has_focus():
		_chat_auto_close_timer -= delta
		if _chat_auto_close_timer <= 0.0:
			_set_chat_open(false)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			item_toast.visible = false

	if _is_sick_ui and not _fainted_ui_active and _sickness_overlay != null:
		_sick_pulse_t += delta
		var mat := _sickness_overlay.material as ShaderMaterial
		if mat != null:
			var pulse := 0.55 + 0.35 * sin(_sick_pulse_t * 3.4)
			mat.set_shader_parameter("intensity", pulse)

	if _fainted_ui_active:
		_fainted_pulse_t += delta
		if _fainted_waiting_lbl != null:
			_fainted_waiting_lbl.modulate.a = 0.55 + 0.45 * absf(sin(_fainted_pulse_t * 2.1))
		if _player != null and _fainted_signal_btn != null:
			var cd_sec := ceili(_player.get_faint_signal_cooldown())
			if cd_sec != _fainted_last_cd_sec:
				_fainted_last_cd_sec = cd_sec
				if cd_sec > 0:
					_fainted_signal_btn.disabled = true
					_fainted_signal_btn.text = "SINYAL TERKIRIM (%dd)" % cd_sec
				else:
					_fainted_signal_btn.disabled = false
					_fainted_signal_btn.text = "KIRIM SINYAL KE PERAWAT"

	_hud_tick += delta
	if _hud_tick < 0.10:
		return
	_hud_tick = 0.0

	_refresh_fps_badge(false)
	_refresh_ping_label()
	_last_ping_retry_timer += 0.10
	if _last_ping_retry_timer >= 6.0:
		_last_ping_retry_timer = 0.0
		if NetworkManager.has_method("ensure_ping_refresh") and _safe_get_ping_ms() <= 0:
			NetworkManager.call("ensure_ping_refresh")
		if _safe_get_ping_ms() <= 0 or not NetworkManager.has_method("get_ping_ms"):
			_start_fallback_ping_probe()
	elif not NetworkManager.has_method("get_ping_ms"):
		_fallback_ping_timer += 0.10
		if _fallback_ping_timer >= 6.0:
			_fallback_ping_timer = 0.0
			_start_fallback_ping_probe()

	if _player != null:
		var in_veh := (_active_vehicle != null and is_instance_valid(_active_vehicle))
		var pos: Vector3 = _active_vehicle.global_position if in_veh else _player.global_position
		var yaw: float = (_active_vehicle.global_rotation.y + PI) if in_veh else _player.visual_root.global_rotation.y
		var rem_pts: Array[Vector3] = []
		if _runtime != null:
			rem_pts = _runtime.get_remote_positions()
		if _gps_active and Vector2(pos.x - _gps_target.x, pos.z - _gps_target.z).length() <= 12.0:
			var arrived_lbl := _gps_label
			_gps_active = false
			_gps_target = Vector3.ZERO
			_gps_label = ""
			_gps_poi_id = ""
			world_map_overlay.clear_gps()
			_show_toast("Tiba di tujuan GPS: " + arrived_lbl)
		if _mission_active and not RoleplayManager.active_mission.is_empty():
			var tpos_val: Variant = RoleplayManager.active_mission.get("target_pos", _mission_target)
			if tpos_val is Vector3:
				_mission_target = tpos_val
		minimap.update_radar(pos, yaw, _mission_active, _mission_target, rem_pts, _gps_active, _gps_target)
		var cam := get_viewport().get_camera_3d()
		var heading_yaw := cam.global_rotation.y if cam != null else yaw
		if _compass_bar != null:
			_compass_yaw_rad = heading_yaw
			_compass_bar.queue_redraw()
		if world_map_overlay.visible:
			world_map_overlay.update_live_state(pos, yaw, _mission_active, _mission_target, _mission_title, rem_pts, _gps_active, _gps_target, _gps_label, _gps_poi_id)

		if _mission_active:
			var dist := roundi(Vector2(pos.x - _mission_target.x, pos.z - _mission_target.z).length())
			if dist != _last_mission_dist or _mission_title != _last_mission_shown_title:
				_last_mission_dist = dist
				_last_mission_shown_title = _mission_title
				mission_lbl.text = "%s  •  Jarak: %dm" % [_mission_title, dist]

		if _open_world != null:
			_current_district = _open_world.get_active_biome_label(pos)
			if _env_ctrl != null:
				_env_ctrl.set_biome_fog_tint(_open_world.get_active_biome_id(pos))
		var gk_key: String = NusantaraWorldRegions.find_garkot_at(pos)
		_current_foot_garkot_key = "" if driving_hud.visible else gk_key
		if driving_hud.visible:
			driving_hud.set_near_spbu(_is_near_spbu(pos))
			driving_hud.set_near_garkot(gk_key, _safe_get_garkot_name(gk_key) if not gk_key.is_empty() else "")
		if _btn_horn_foot != null and not _hud_editor_active:
			_btn_horn_foot.visible = (not driving_hud.visible) and (not _fainted_ui_active) and (not _current_foot_garkot_key.is_empty()) and (not _is_any_overlay_open())

	if _env_ctrl != null:
		_refresh_clock_ui(_env_ctrl.current_hour, _env_ctrl.get_weather_label())
	_refresh_top_right_hud(false)

func _get_indonesia_dt_safe() -> Dictionary:
	if _env_ctrl != null and _env_ctrl.has_method("get_indonesia_datetime"):
		var v: Variant = _env_ctrl.call("get_indonesia_datetime")
		if v is Dictionary:
			return v as Dictionary
	var unix_id: int = int(Time.get_unix_time_from_system()) + (7 * 3600)
	return Time.get_datetime_dict_from_unix_time(unix_id)

func _get_weather_summary_safe(weather_name: String) -> String:
	if _env_ctrl != null and _env_ctrl.has_method("get_weather_summary_text"):
		return str(_env_ctrl.call("get_weather_summary_text"))
	return weather_name.to_upper()

func _get_date_full_safe() -> String:
	if _env_ctrl != null and _env_ctrl.has_method("get_date_full_text"):
		return str(_env_ctrl.call("get_date_full_text"))
	var dt := _get_indonesia_dt_safe()
	var wdays := ["MINGGU", "SENIN", "SELASA", "RABU", "KAMIS", "JUMAT", "SABTU"]
	var wd := posmod(int(dt.get("weekday", 1)), wdays.size())
	return "%s, %02d/%02d/%04d" % [str(wdays[wd]), int(dt.get("day", 1)), int(dt.get("month", 1)), int(dt.get("year", 2027))]

func _on_time_updated(hour_24: float, weather_name: String) -> void:
	var hh := floori(hour_24)
	var mm := floori((hour_24 - float(hh)) * 60.0)
	var stage: String = _env_ctrl.get_time_stage_label() if _env_ctrl != null else ""
	var w_txt: String = _get_weather_summary_safe(weather_name)
	district_time_lbl.text = "%s • %02d:%02d WIB (%s) • %s" % [_current_district, hh, mm, stage, w_txt]
	_refresh_clock_ui(hour_24, weather_name)
	_refresh_top_right_hud(false)

func _refresh_clock_ui(hour_24: float, weather_name: String) -> void:
	var total_sec := floori(hour_24 * 3600.0)
	if total_sec != _last_clock_sec:
		_last_clock_sec = total_sec
		var hh := posmod(total_sec / 3600, 24)
		var mm := posmod((total_sec % 3600) / 60, 60)
		var ss := posmod(total_sec, 60)
		clock_time_lbl.text = "%02d:%02d:%02d WIB" % [hh, mm, ss]
	var stage: String = _env_ctrl.get_time_stage_label() if _env_ctrl != null else "Pagi"
	if stage != _last_clock_stage:
		_last_clock_stage = stage
		clock_phase_lbl.text = stage.to_upper()
		var phase_col := UIThemeHelper.COL_GOLD
		if stage == "Malam":
			phase_col = Color(0.45, 0.72, 1.0)
		elif stage == "Senja" or stage == "Fajar":
			phase_col = Color(1.0, 0.56, 0.30)
		elif stage == "Siang":
			phase_col = Color(0.98, 0.86, 0.42)
		clock_phase_lbl.add_theme_color_override("font_color", phase_col)
	var date_txt: String = _get_date_full_safe()
	var w_summary: String = _get_weather_summary_safe(weather_name)
	var sub_key := "%s|%s" % [date_txt, w_summary]
	if sub_key != _last_clock_weather:
		_last_clock_weather = sub_key
		clock_sub_lbl.text = "%s • %s" % [date_txt, w_summary]
	var target_y := minimap_box.position.y + minimap_box.size.y + 6.0
	if absf(target_y - _last_clock_y) > 0.5:
		_last_clock_y = target_y
		clock_badge.position.y = target_y
	if _hud_doc_row != null:
		var doc_y := minimap_box.position.y + minimap_box.size.y + 8.0
		if absf(_hud_doc_row.position.y - doc_y) > 0.5:
			_hud_doc_row.position = Vector2(minimap_box.position.x + 150.0, doc_y)
	if _smartphone_ui != null and _smartphone_ui.visible:
		_smartphone_ui.update_clock(clock_time_lbl.text)

func _refresh_profile_bar() -> void:
	if GameManager.current_profile != null:
		var adm_prefix := "[ADMIN] " if GameManager.is_admin_session() else ""
		player_name_lbl.text = "%s%s (%s)" % [adm_prefix, GameManager.current_profile.character_name, GameManager.current_profile.job_title]
		cash_lbl.text = GameManager.format_rupiah(GameManager.current_profile.cash)
	else:
		player_name_lbl.text = "Warga Nusantara"
		cash_lbl.text = "Rp 0"
	if _shop_cash_lbl != null and GameManager.current_profile != null:
		_shop_cash_lbl.text = "Saldo Tunai Anda: " + GameManager.format_rupiah(GameManager.current_profile.cash)
	if _clothing_shop_modal != null and _clothing_shop_modal.visible:
		_clothing_shop_modal._refresh_all()
	_refresh_doc_hud_buttons()
	_refresh_top_right_hud(true)

func _safe_get_ping_ms() -> int:
	var p := -1
	if NetworkManager != null:
		if NetworkManager.has_method("get_ping_ms"):
			p = int(NetworkManager.call("get_ping_ms"))
		elif "last_ping_ms" in NetworkManager:
			p = int(NetworkManager.get("last_ping_ms"))
	if p <= 0 and _fallback_ping_ms > 0:
		p = _fallback_ping_ms
	return p

func _safe_is_internet_online() -> bool:
	if NetworkManager != null:
		if NetworkManager.has_method("is_online_ready"):
			return bool(NetworkManager.call("is_online_ready"))
		if "is_internet_online" in NetworkManager:
			return bool(NetworkManager.get("is_internet_online"))
	return _fallback_ping_ms > 0

func _safe_is_mp_online() -> bool:
	if NetworkManager != null and NetworkManager.has_method("is_online"):
		return bool(NetworkManager.call("is_online"))
	return false

func _safe_get_local_player_id() -> int:
	if NetworkManager != null and NetworkManager.has_method("get_local_player_id"):
		return int(NetworkManager.call("get_local_player_id"))
	return 100

func _safe_get_online_player_count() -> int:
	if NetworkManager != null and NetworkManager.has_method("get_online_player_count"):
		return int(NetworkManager.call("get_online_player_count"))
	return 1

func _safe_get_max_players() -> int:
	if NetworkManager != null and NetworkManager.has_method("get_max_players"):
		return int(NetworkManager.call("get_max_players"))
	return 128

func _safe_get_dirty_money() -> int:
	if RoleplayManager != null and RoleplayManager.has_method("get_dirty_money"):
		return int(RoleplayManager.call("get_dirty_money"))
	if GameManager != null and GameManager.current_profile != null and "dirty_money" in GameManager.current_profile:
		return maxi(0, int(GameManager.current_profile.get("dirty_money")))
	return 0

func _safe_get_family_name() -> String:
	if RoleplayManager != null and RoleplayManager.has_method("get_family_name"):
		return str(RoleplayManager.call("get_family_name"))
	return "Non-Family"

func _safe_get_garkot_name(key: String) -> String:
	if RoleplayManager != null and RoleplayManager.has_method("get_garkot_name"):
		return str(RoleplayManager.call("get_garkot_name", key))
	if NusantaraWorldRegions.GARKOT_LOTS.has(key):
		var lot: Dictionary = NusantaraWorldRegions.GARKOT_LOTS[key]
		return str(lot.get("name", "Garasi Kota"))
	return "Garasi Kota"

func _safe_get_garkot_summary_list() -> Array[Dictionary]:
	if RoleplayManager != null and RoleplayManager.has_method("get_garkot_summary_list"):
		var raw: Variant = RoleplayManager.call("get_garkot_summary_list")
		if raw is Array:
			var out: Array[Dictionary] = []
			for item: Variant in raw:
				if item is Dictionary:
					out.append(item as Dictionary)
			return out
	return []

func _start_fallback_ping_probe() -> void:
	if _fallback_ping_in_flight or DisplayServer.get_name().contains("headless"):
		return
	if _fallback_ping_http == null or not is_instance_valid(_fallback_ping_http):
		_fallback_ping_http = HTTPRequest.new()
		_fallback_ping_http.name = "FallbackPingHTTP"
		_fallback_ping_http.process_mode = Node.PROCESS_MODE_ALWAYS
		_fallback_ping_http.use_threads = false
		_fallback_ping_http.timeout = 3.5
		_fallback_ping_http.max_redirects = 2
		_fallback_ping_http.request_completed.connect(_on_fallback_ping_completed)
		add_child(_fallback_ping_http)
	var url := _FALLBACK_PING_URLS[_fallback_ping_url_idx % _FALLBACK_PING_URLS.size()]
	_fallback_ping_url_idx = (_fallback_ping_url_idx + 1) % _FALLBACK_PING_URLS.size()
	var final_url := "%s?t=%d" % [url, Time.get_ticks_msec()]
	_fallback_ping_in_flight = true
	_fallback_ping_start_msec = Time.get_ticks_msec()
	var err := _fallback_ping_http.request(final_url, PackedStringArray(["Cache-Control: no-cache"]), HTTPClient.METHOD_GET)
	if err != OK:
		_fallback_ping_in_flight = false

func _on_fallback_ping_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_fallback_ping_in_flight = false
	if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 400:
		_fallback_ping_ms = maxi(1, Time.get_ticks_msec() - _fallback_ping_start_msec)
		_last_ping_shown = -999
		_tr_last_ping = -999
		_refresh_ping_label()

func _on_network_ping_updated(_ping_ms: int, _src: String) -> void:
	_last_ping_shown = -999
	_tr_last_ping = -999
	_refresh_ping_label()

func _refresh_ping_label() -> void:
	var ping_ms: int = _safe_get_ping_ms()
	if ping_ms == _last_ping_shown:
		return
	_last_ping_shown = ping_ms
	if ping_lbl != null:
		if ping_ms <= 0:
			ping_lbl.text = "-- ms"
			ping_lbl.add_theme_color_override("font_color", Color(0.64, 0.70, 0.80, 1.0))
		else:
			ping_lbl.text = "%d ms" % ping_ms
			var col := Color(0.14, 0.86, 0.52, 1.0) if ping_ms <= 80 else (Color(0.98, 0.72, 0.16, 1.0) if ping_ms <= 160 else Color(0.96, 0.34, 0.34, 1.0))
			ping_lbl.add_theme_color_override("font_color", col)
	_refresh_top_right_hud(false)

func _on_player_state_changed(state_name: String) -> void:
	state_lbl.text = "Status: " + str(STATE_ID.get(state_name, state_name))
	HudIconDrawer.style_glass_button(btn_crouch, true, Color(0.24, 0.72, 1.0, 1.0), state_name == "CROUCH")

func _on_vitals_changed(hp_val: float, armor_val: float, o2_val: float, in_w: bool) -> void:
	if ring_health != null:
		ring_health.value = hp_val
	if ring_armor != null:
		ring_armor.value = armor_val
	if ring_oxygen != null:
		ring_oxygen.value = o2_val
		ring_oxygen.visible = in_w

func _on_needs_changed(hunger_val: float, thirst_val: float) -> void:
	if ring_hunger != null:
		ring_hunger.value = hunger_val
	if ring_thirst != null:
		ring_thirst.value = thirst_val

func _on_water_state_changed(in_water: bool, _is_diving: bool, oxygen_pct: float) -> void:
	water_controls.visible = in_water
	if ring_oxygen != null:
		ring_oxygen.visible = in_water
		ring_oxygen.value = oxygen_pct

func _on_mission_updated(active: bool, title: String, target_pos: Vector3, _reward: int) -> void:
	_mission_active = active
	_mission_title = title
	_mission_target = target_pos
	mission_banner.visible = active

func _on_interact_prompt_changed(show_prompt: bool, label: String) -> void:
	btn_interact.visible = show_prompt
	if show_prompt:
		btn_interact.text = label.to_upper()

func _on_info_interact_triggered(title: String, message: String) -> void:
	var parts: PackedStringArray = message.split("|")
	var clean_msg: String = parts[0]
	var rp_act: String = parts[1] if parts.size() > 1 else ""

	match rp_act:
		"OPEN_RP_JOBS":
			_close_overlays()
			dim_overlay.visible = true
			_bring_overlay_to_front(roleplay_panel)
			roleplay_panel.open_panel(0)
			return
		"OPEN_RP_BANK":
			_close_overlays()
			dim_overlay.visible = true
			_bring_overlay_to_front(roleplay_panel)
			roleplay_panel.open_panel(1)
			return
		"OPEN_RP_SHOP":
			_close_overlays()
			dim_overlay.visible = true
			_bring_overlay_to_front(roleplay_panel)
			roleplay_panel.open_panel(2)
			return
		"OPEN_ITEM_SHOP":
			_open_item_shop_modal(title)
			return
		"OPEN_CLOTHING_SHOP":
			_open_clothing_shop_modal()
			return
		"OPEN_FITTING_ROOM":
			if _wardrobe_panel != null:
				_close_overlays()
				dim_overlay.visible = true
				_bring_overlay_to_front(_wardrobe_panel)
				_wardrobe_panel.open_wardrobe_mode()
			return
		"OPEN_KTP_BALAIKOTA":
			_open_ktp_modal()
			return
		"OPEN_SIM_POLISI":
			_open_sim_polisi_modal()
			return
		"OPEN_BUS_TERMINAL":
			_open_bus_terminal_modal()
			return
		"OPEN_SWEEPER_DEPOT":
			_open_sweeper_depot_modal()
			return
		"OPEN_ADMIN_PANEL":
			if GameManager.is_admin_session():
				_close_overlays()
				dim_overlay.visible = true
				_bring_overlay_to_front(roleplay_panel)
				roleplay_panel.open_panel(6)
			else:
				_show_toast("Akses ditolak. Hanya akun Admin.")
			return
		"OPEN_RP_PROPERTY":
			_close_overlays()
			dim_overlay.visible = true
			_bring_overlay_to_front(roleplay_panel)
			roleplay_panel.open_panel(3)
			return
		"OPEN_GUN_SHOP":
			_open_gun_shop_modal()
			return
		"OPEN_INSURANCE_HUTAN":
			_open_insurance_modal("hutan")
			return
		"OPEN_INSURANCE_GURUN":
			_open_insurance_modal("gurun")
			return
		"OPEN_GARKOT_PUSAT":
			_open_garkot_modal("pusat")
			return
		"OPEN_GARKOT_HUTAN":
			_open_garkot_modal("hutan")
			return
		"OPEN_GARKOT_GURUN":
			_open_garkot_modal("gurun")
			return
		"DUTY_POLICE_TOGGLE":
			var pol_res: Dictionary = RoleplayManager.toggle_duty("police")
			if not bool(pol_res.get("ok", false)):
				title = "PEKERJAAN TERKUNCI"
				clean_msg = str(pol_res.get("error", "Anda masih aktif pada pekerjaan lain."))
			elif bool(pol_res.get("on_duty", false)):
				title = "ON DUTY — POLRES NUSANTARA"
				clean_msg = "Seragam Polisi lengkap, Rompi Taktis, & Topi dinas telah dikenakan!\nMobil Patroli Polisi siap di depan Polres. Pilih tugas Patroli, Tilang, atau Kejar Kriminal di ruang Briefing."
			else:
				title = "OFF DUTY — POLRES NUSANTARA"
				clean_msg = "Anda kini berstatus Off Duty. Seragam polisi dilepas dan pakaian Anda kembali seperti setelan awal karakter."
		"DUTY_NURSE_TOGGLE":
			var nurse_res: Dictionary = RoleplayManager.toggle_duty("medical")
			if not bool(nurse_res.get("ok", false)):
				title = "PEKERJAAN TERKUNCI"
				clean_msg = str(nurse_res.get("error", "Anda masih aktif pada pekerjaan lain."))
			elif bool(nurse_res.get("on_duty", false)):
				title = "ON DUTY — PERAWAT RS NUSANTARA"
				clean_msg = "Seragam Perawat Medis, Stetoskop, & Topi Perawat telah dikenakan!\nAnda aktif bertugas sebagai Perawat RS Nusantara (1 karakter hanya bisa memegang 1 pekerjaan)."
			else:
				title = "OFF DUTY — PERAWAT RS NUSANTARA"
				clean_msg = "Anda kini berstatus Off Duty. Seragam perawat dilepas dan pakaian Anda kembali seperti setelan awal karakter."
		"HOSPITAL_HEAL":
			if _player != null:
				_player.heal_health(100.0)
				_player.add_armor(100.0)
				_player.refill_oxygen_full()
			clean_msg = "Darah (HP), Armor, & stamina Anda telah dipulihkan 100% di Rumah Sakit!\nMasuklah ke ruang loker di dalam RS jika ingin On Duty sebagai Perawat."
		"RESTO_EAT":
			if _debit_cash(25000):
				if _player != null:
					_player.add_hunger(55.0)
					_player.add_thirst(35.0)
				clean_msg = "Hidangan hangat Nusantara dinikmati! Lapar +55 & Haus +35 (tidak menambah darah; biaya Rp 25.000)."
			else:
				title = "SALDO TIDAK CUKUP"
				clean_msg = "Uang tunai Anda kurang dari Rp 25.000 untuk memesan makanan."
		"GAS_REFUEL":
			var near_v := _find_nearest_vehicle(14.0)
			if near_v == null:
				title = "TIDAK ADA KENDARAAN"
				clean_msg = "Parkirkan kendaraan Anda di dekat pompa SPBU (maks 14m) terlebih dahulu."
			elif near_v.get_fuel() >= 99.5:
				title = "TANGKI SUDAH PENUH"
				clean_msg = "Bahan bakar kendaraan Anda sudah penuh 100%."
			elif _debit_cash(40000):
				near_v.refuel_full()
				clean_msg = "BBM kendaraan berhasil diisi penuh 100%! (Biaya Rp 40.000)."
			else:
				title = "SALDO TIDAK CUKUP"
				clean_msg = "Uang tunai Anda kurang dari Rp 40.000 untuk mengisi BBM penuh."
		"POLICE_TASK_PATROL", "POLICE_TASK_TICKET", "POLICE_TASK_ARREST":
			var kind := "patrol"
			if rp_act == "POLICE_TASK_TICKET":
				kind = "ticket"
			elif rp_act == "POLICE_TASK_ARREST":
				kind = "arrest"
			var task_res: Dictionary = RoleplayManager.start_police_task(kind)
			if not bool(task_res.get("ok", false)):
				title = "PEKERJAAN TERKUNCI"
				clean_msg = str(task_res.get("error", "Tidak dapat mengambil tugas polisi."))
			else:
				clean_msg += "\n\nSeragam Polisi otomatis dikenakan & lokasi sasaran sudah ditandai pada Radar/Peta!"
		"POLICE_COMPLETE_TICKET", "POLICE_COMPLETE_ARREST":
			RoleplayManager.complete_active_mission()
			return
		"JOB_POLICE", "JOB_MEDICAL", "JOB_MECHANIC", "JOB_BUS", "JOB_SWEEPER", "JOB_GARBAGE":
			var jid := "police"
			if rp_act == "JOB_MEDICAL":
				jid = "medical"
			elif rp_act == "JOB_MECHANIC":
				jid = "mechanic"
			elif rp_act == "JOB_BUS":
				jid = "bus"
			elif rp_act == "JOB_SWEEPER":
				jid = "sweeper"
			elif rp_act == "JOB_GARBAGE":
				jid = "garbage"
			var jres: Dictionary = RoleplayManager.start_job(jid)
			if not bool(jres.get("ok", false)):
				title = "PEKERJAAN TERKUNCI"
				clean_msg = str(jres.get("error", "Tidak dapat memulai pekerjaan ini."))
			elif jid == "medical" and _player != null:
				_player.heal_health(100.0)

	_close_overlays()
	dim_overlay.visible = true
	info_title_lbl.text = title
	info_body_lbl.text = clean_msg
	_bring_overlay_to_front(info_popup)
	info_popup.visible = true

func _reset_sprint_hold() -> void:
	_sprint_on = false
	if btn_sprint != null:
		btn_sprint.release_hold()
	if _player != null:
		_player.toggle_sprint(false)

func _on_vehicle_entered(veh: NusantaraVehicle) -> void:
	_active_vehicle = veh
	_cam_finger_index = -1
	_cam_mouse_down = false
	_reset_sprint_hold()
	touch_layer.visible = false
	quick_inv_badge.visible = false
	driving_hud.visible = true
	driving_hud.bind_vehicle(veh)
	if status_rings_bar != null:
		status_rings_bar.offset_top = -302.0
		status_rings_bar.offset_bottom = -236.0
	state_lbl.text = "Mengemudi: " + veh.get_display_name()

func _on_exit_vehicle_requested() -> void:
	if _active_vehicle != null and is_instance_valid(_active_vehicle) and _player != null:
		_player.begin_exit_vehicle(_active_vehicle)

func _on_vehicle_exited() -> void:
	_active_vehicle = null
	_cam_finger_index = -1
	_cam_mouse_down = false
	_reset_sprint_hold()
	driving_hud.bind_vehicle(null)
	driving_hud.visible = false
	touch_layer.visible = true
	quick_inv_badge.visible = false
	if status_rings_bar != null:
		status_rings_bar.offset_top = -90.0
		status_rings_bar.offset_bottom = -24.0

func _open_pause() -> void:
	_open_map_hub()

func _close_overlays() -> void:
	dim_overlay.visible = false
	pause_modal.visible = false
	if _map_hub_modal != null:
		_map_hub_modal.visible = false
	if _chat_open:
		_set_chat_open(false)
	settings_panel.visible = false
	roleplay_panel.visible = false
	inventory_wheel.visible = false
	world_map_overlay.visible = false
	info_popup.visible = false
	if _smartphone_ui != null:
		_smartphone_ui.visible = false
	if _wardrobe_panel != null:
		_wardrobe_panel.visible = false
	if _gun_shop_modal != null:
		_gun_shop_modal.visible = false
	if _insurance_modal != null:
		_insurance_modal.visible = false
	if _garkot_modal != null:
		_garkot_modal.visible = false
	if _ktp_modal != null:
		_ktp_modal.visible = false
	if _item_shop_modal != null:
		_item_shop_modal.visible = false
	if _identity_card_hud != null:
		_identity_card_hud.visible = false
	if _sim_polisi_modal != null:
		_sim_polisi_modal.visible = false
	if _clothing_shop_modal != null and _clothing_shop_modal.visible:
		_clothing_shop_modal.close_shop(true)
	if _bus_terminal_modal != null:
		_bus_terminal_modal.visible = false
	if _sweeper_depot_modal != null:
		_sweeper_depot_modal.visible = false

func _set_shop_hud_hidden(hidden: bool) -> void:
	_hud_shop_hidden = hidden
	var in_veh := (_active_vehicle != null and is_instance_valid(_active_vehicle))
	top_bar.visible = false
	clock_badge.visible = false
	minimap_box.visible = not hidden
	if _compass_bar != null:
		_compass_bar.visible = not hidden
	if _top_right_hud != null:
		_top_right_hud.visible = not hidden
	if btn_chat != null:
		btn_chat.visible = not hidden
	if btn_inventory != null:
		btn_inventory.visible = not hidden
	if status_rings_bar != null:
		status_rings_bar.visible = not hidden
	touch_layer.visible = (not hidden) and (not in_veh)
	if _hud_doc_row != null:
		_hud_doc_row.visible = (not hidden) and RoleplayManager.has_sim()
	_refresh_fps_badge(true)

func _on_graphics_settings_changed(_preset_q: int) -> void:
	_refresh_fps_badge(true)

func _refresh_fps_badge(force_update: bool) -> void:
	var show_fps := SettingsManager.show_fps_counter and not _hud_shop_hidden
	if _fps_badge_panel != null:
		_fps_badge_panel.visible = show_fps
	if fps_lbl != null:
		fps_lbl.visible = show_fps
		if show_fps:
			var cur_fps := Engine.get_frames_per_second()
			if force_update or cur_fps != _last_fps_shown:
				_last_fps_shown = cur_fps
				fps_lbl.text = "%d FPS" % cur_fps
				var fps_col := Color(0.18, 0.94, 0.56) if cur_fps >= 50 else (Color(0.98, 0.78, 0.22) if cur_fps >= 28 else Color(0.98, 0.34, 0.34))
				fps_lbl.add_theme_color_override("font_color", fps_col)

func _on_android_back() -> void:
	if _fainted_ui_active:
		if inventory_wheel.visible:
			inventory_wheel.close_wheel()
		return
	if _hud_editor_active:
		_close_hud_editor(true)
	elif settings_panel.visible:
		settings_panel.visible = false
		_open_map_hub()
	elif _smartphone_ui != null and _smartphone_ui.visible:
		_smartphone_ui.close_phone()
	elif _clothing_shop_modal != null and _clothing_shop_modal.visible:
		_clothing_shop_modal.close_shop(true)
	elif (_map_hub_modal != null and _map_hub_modal.visible) or (_identity_card_hud != null and _identity_card_hud.visible) or (_sim_polisi_modal != null and _sim_polisi_modal.visible) or (_gun_shop_modal != null and _gun_shop_modal.visible) or (_insurance_modal != null and _insurance_modal.visible) or (_garkot_modal != null and _garkot_modal.visible) or (_ktp_modal != null and _ktp_modal.visible) or (_item_shop_modal != null and _item_shop_modal.visible) or (_bus_terminal_modal != null and _bus_terminal_modal.visible) or (_sweeper_depot_modal != null and _sweeper_depot_modal.visible):
		_close_overlays()
	elif world_map_overlay.visible:
		world_map_overlay.close_map()
	elif inventory_wheel.visible:
		inventory_wheel.close_wheel()
	elif roleplay_panel.visible or pause_modal.visible or info_popup.visible:
		_close_overlays()
	else:
		_open_map_hub()

func _build_combat_and_phone_ui() -> void:
	# 1. Smartphone Overlay (strictly hidden until launched via Inventory -> HP Nusantara Smart)
	_smartphone_ui = NusantaraSmartphoneUI.new()
	_smartphone_ui.open_bank_requested.connect(func() -> void:
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(1)
	)
	_smartphone_ui.open_jobs_requested.connect(func() -> void:
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(0)
	)
	_smartphone_ui.open_garage_requested.connect(func() -> void:
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(3)
	)
	_smartphone_ui.open_ktp_requested.connect(func() -> void:
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(5)
	)
	_smartphone_ui.open_ktp_card_requested.connect(_open_my_ktp_card)
	_smartphone_ui.open_sim_card_requested.connect(_open_my_sim_card)
	_smartphone_ui.open_sim_desk_requested.connect(_open_sim_polisi_modal)
	_smartphone_ui.open_admin_requested.connect(func() -> void:
		if GameManager.is_admin_session():
			_close_overlays()
			dim_overlay.visible = true
			_bring_overlay_to_front(roleplay_panel)
			roleplay_panel.open_panel(6)
	)
	_smartphone_ui.gps_gun_shop_requested.connect(func() -> void:
		_gps_active = true
		_gps_target = Vector3(2908.0, 0.0, 32.0)
		_gps_label = "Toko Senjata Gurun"
		_gps_poi_id = "toko_senjata_gurun"
		_show_toast("GPS dipasang ke: Toko Senjata Gurun (Kota Oasis)")
	)
	_smartphone_ui.emergency_call_requested.connect(func(service: String) -> void:
		_show_toast("Menghubungi layanan: " + service)
	)
	add_child(_smartphone_ui)

	# 1b. Ruang Ganti Toko Pakaian (hanya terbuka melalui marker OPEN_FITTING_ROOM di dalam butik)
	var cs_scene := load("res://scenes/ui/character_select_panel.tscn") as PackedScene
	if cs_scene != null:
		_wardrobe_panel = cs_scene.instantiate() as NusantaraCharacterSelectPanel
		_wardrobe_panel.visible = false
		_wardrobe_panel.closed.connect(func() -> void:
			_close_overlays()
			_show_toast("Penampilan disimpan di Ruang Ganti Toko Pakaian!")
		)
		add_child(_wardrobe_panel)

	# Tombol cepat LEMARI di HUD disembunyikan: ganti rambut/pakaian wajib di Toko Pakaian
	_btn_wardrobe = Button.new()
	_btn_wardrobe.name = "BtnWardrobe"
	_btn_wardrobe.visible = false
	_btn_wardrobe.disabled = true
	$TouchLayer.add_child(_btn_wardrobe)

	# 2. Combat Action Buttons inside ActionCluster (Pukul + Tembak + Reload saat Pistol aktif)
	var action_cluster := $TouchLayer/ActionCluster
	_btn_punch = Button.new()
	_btn_punch.name = "BtnPunch"
	_btn_punch.custom_minimum_size = Vector2(146, 146)
	HudIconDrawer.apply_to_button(_btn_punch, "punch", Color(0.98, 0.96, 0.94, 0.96), 0.66, true, Color(0.96, 0.48, 0.16, 1.0), false)
	_btn_punch.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_punch()
	)
	action_cluster.add_child(_btn_punch)
	MultiTouchButtonHelper.attach(_btn_punch)

	_btn_shoot = Button.new()
	_btn_shoot.name = "BtnShoot"
	_btn_shoot.custom_minimum_size = Vector2(146, 146)
	_btn_shoot.visible = false
	HudIconDrawer.apply_to_button(_btn_shoot, "shoot", Color(1.0, 0.94, 0.94, 0.98), 0.68, true, Color(0.94, 0.28, 0.28, 1.0), true)
	_btn_shoot.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_shoot()
	)
	action_cluster.add_child(_btn_shoot)
	MultiTouchButtonHelper.attach(_btn_shoot)

	_btn_reload = Button.new()
	_btn_reload.name = "BtnReload"
	_btn_reload.custom_minimum_size = Vector2(146, 146)
	_btn_reload.visible = false
	HudIconDrawer.apply_to_button(_btn_reload, "reload", Color(0.96, 0.98, 1.0, 0.96), 0.64, true, Color(0.24, 0.72, 1.0, 1.0), false)
	_btn_reload.pressed.connect(func() -> void:
		if _player != null:
			_player.reload_pistol()
	)
	action_cluster.add_child(_btn_reload)
	MultiTouchButtonHelper.attach(_btn_reload)

	_ammo_badge = Label.new()
	_ammo_badge.name = "AmmoBadge"
	_ammo_badge.text = "9mm: 0/0"
	_ammo_badge.visible = false
	_ammo_badge.add_theme_font_size_override("font_size", 20)
	_ammo_badge.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	_ammo_badge.anchors_preset = Control.PRESET_BOTTOM_RIGHT
	_ammo_badge.anchor_left = 1.0
	_ammo_badge.anchor_top = 1.0
	_ammo_badge.anchor_right = 1.0
	_ammo_badge.anchor_bottom = 1.0
	_ammo_badge.offset_left = -188.0
	_ammo_badge.offset_top = -556.0
	_ammo_badge.offset_right = -30.0
	_ammo_badge.offset_bottom = -520.0
	_ammo_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	$TouchLayer.add_child(_ammo_badge)

	# 3. Illegal Gun Shop Modal (Toko Senjata Gurun)
	_gun_shop_modal = PanelContainer.new()
	_gun_shop_modal.name = "GunShopModal"
	_gun_shop_modal.visible = false
	_gun_shop_modal.custom_minimum_size = Vector2(460, 380)
	_gun_shop_modal.anchors_preset = Control.PRESET_CENTER
	_gun_shop_modal.anchor_left = 0.5
	_gun_shop_modal.anchor_top = 0.5
	_gun_shop_modal.anchor_right = 0.5
	_gun_shop_modal.anchor_bottom = 0.5
	_gun_shop_modal.offset_left = -230.0
	_gun_shop_modal.offset_top = -195.0
	_gun_shop_modal.offset_right = 230.0
	_gun_shop_modal.offset_bottom = 195.0
	_gun_shop_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, Color(0.94, 0.28, 0.20), 18, 2))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	_gun_shop_modal.add_child(mv)

	var title := Label.new()
	title.text = "TOKO SENJATA GURUN — PASAR GELAP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.30))
	mv.add_child(title)

	var sub := Label.new()
	sub.text = "Penjual: \"Bawa tunai pas, jangan tanya asal barangnya.\""
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	mv.add_child(sub)

	for item_v: Dictionary in InventoryManager.GUN_SHOP_ITEMS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := Label.new()
		name_l.text = "%s  (%s)" % [str(item_v["name"]), GameManager.format_rupiah(int(item_v["price"]))]
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
		info_v.add_child(name_l)
		var desc_l := Label.new()
		desc_l.text = str(item_v["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 12)
		desc_l.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
		info_v.add_child(desc_l)
		row.add_child(info_v)

		var buy_btn := Button.new()
		buy_btn.text = "BELI"
		buy_btn.custom_minimum_size = Vector2(84, 42)
		UIThemeHelper.style_button(buy_btn, true)
		var captured_item := item_v
		buy_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_buy_gun_shop_item(captured_item)
		)
		row.add_child(buy_btn)
		mv.add_child(row)

	var close_btn := Button.new()
	close_btn.text = "TUTUP TOKO"
	UIThemeHelper.style_button(close_btn, false, true)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	mv.add_child(close_btn)
	add_child(_gun_shop_modal)

	# 3b. Kantor Asuransi Kendaraan Modal (Kota Hutan & Kota Gurun)
	_insurance_modal = PanelContainer.new()
	_insurance_modal.name = "InsuranceModal"
	_insurance_modal.visible = false
	_insurance_modal.custom_minimum_size = Vector2(540, 420)
	_insurance_modal.anchors_preset = Control.PRESET_CENTER
	_insurance_modal.anchor_left = 0.5
	_insurance_modal.anchor_top = 0.5
	_insurance_modal.anchor_right = 0.5
	_insurance_modal.anchor_bottom = 0.5
	_insurance_modal.offset_left = -270.0
	_insurance_modal.offset_top = -215.0
	_insurance_modal.offset_right = 270.0
	_insurance_modal.offset_bottom = 215.0
	_insurance_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, Color(0.18, 0.72, 0.96), 18, 2))

	var ins_v := VBoxContainer.new()
	ins_v.add_theme_constant_override("separation", 10)
	_insurance_modal.add_child(ins_v)

	_insurance_title_lbl = Label.new()
	_insurance_title_lbl.text = "ASURANSI KENDARAAN NUSANTARA"
	_insurance_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insurance_title_lbl.add_theme_font_size_override("font_size", 19)
	_insurance_title_lbl.add_theme_color_override("font_color", Color(0.36, 0.84, 1.0))
	ins_v.add_child(_insurance_title_lbl)

	var ins_sub := Label.new()
	ins_sub.text = "Kendaraan meledak atau masuk air masuk ke sini. Klaim berbayar dibatasi maks. 3x per kendaraan."
	ins_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ins_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ins_sub.add_theme_font_size_override("font_size", 12)
	ins_sub.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94))
	ins_v.add_child(ins_sub)

	var ins_scroll := ScrollContainer.new()
	ins_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ins_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScrollHelper.attach(ins_scroll, false)
	ins_v.add_child(ins_scroll)

	_insurance_list_box = VBoxContainer.new()
	_insurance_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insurance_list_box.add_theme_constant_override("separation", 8)
	ins_scroll.add_child(_insurance_list_box)

	_insurance_feedback_lbl = Label.new()
	_insurance_feedback_lbl.text = ""
	_insurance_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_insurance_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insurance_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_insurance_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	ins_v.add_child(_insurance_feedback_lbl)

	var ins_close := Button.new()
	ins_close.text = "TUTUP ASURANSI"
	UIThemeHelper.style_button(ins_close, false, true)
	ins_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	ins_v.add_child(ins_close)
	add_child(_insurance_modal)

	# 3c. Tombol Klakson / Garkot saat jalan kaki di area Garasi Kota + Tabel Kendaraan Tersimpan
	_garkot_foot_audio = AudioStreamPlayer.new()
	_garkot_foot_audio.name = "GarkotHornSFX"
	_garkot_foot_audio.volume_db = -8.0
	var horn_res := ResourceLoader.load("res://assets/audio/vehicles/horn_car.wav")
	if horn_res is AudioStream:
		_garkot_foot_audio.stream = horn_res
	add_child(_garkot_foot_audio)

	_btn_horn_foot = Button.new()
	_btn_horn_foot.name = "BtnGarasiKota"
	_btn_horn_foot.visible = false
	_btn_horn_foot.text = "GARASI KOTA"
	_btn_horn_foot.custom_minimum_size = Vector2(224.0, 60.0)
	_btn_horn_foot.anchor_left = 0.5
	_btn_horn_foot.anchor_right = 0.5
	_btn_horn_foot.anchor_top = 1.0
	_btn_horn_foot.anchor_bottom = 1.0
	# Posisikan tepat DI ATAS BtnInteract (-182..-102) agar tidak pernah bertumpuk di layar sentuh!
	_btn_horn_foot.offset_left = -112.0
	_btn_horn_foot.offset_right = 112.0
	_btn_horn_foot.offset_top = -256.0
	_btn_horn_foot.offset_bottom = -196.0
	_btn_horn_foot.tooltip_text = "Buka Garasi Kota [H]"
	_btn_horn_foot.add_theme_font_size_override("font_size", 18)
	var gk_btn_sb := UIThemeHelper.make_panel_style(Color(0.05, 0.24, 0.16, 0.96), Color(0.16, 0.90, 0.56, 1.0), 14, 2)
	gk_btn_sb.content_margin_left = 18
	gk_btn_sb.content_margin_right = 18
	gk_btn_sb.content_margin_top = 10
	gk_btn_sb.content_margin_bottom = 10
	var gk_btn_hov := UIThemeHelper.make_panel_style(Color(0.08, 0.36, 0.24, 0.98), UIThemeHelper.COL_GOLD, 14, 2)
	gk_btn_hov.content_margin_left = 18
	gk_btn_hov.content_margin_right = 18
	gk_btn_hov.content_margin_top = 10
	gk_btn_hov.content_margin_bottom = 10
	_btn_horn_foot.add_theme_stylebox_override("normal", gk_btn_sb)
	_btn_horn_foot.add_theme_stylebox_override("hover", gk_btn_hov)
	_btn_horn_foot.add_theme_stylebox_override("pressed", gk_btn_hov)
	_btn_horn_foot.add_theme_color_override("font_color", Color(0.88, 1.0, 0.94, 1.0))
	_btn_horn_foot.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		var target_key := _current_foot_garkot_key
		if target_key.is_empty() and _player != null and is_instance_valid(_player):
			target_key = NusantaraWorldRegions.find_garkot_at(_player.global_position)
		if target_key.is_empty():
			_show_toast("Dekati area Garasi Kota untuk membuka garasi.")
			return
		_current_foot_garkot_key = target_key
		_open_garkot_modal(target_key)
	)
	$TouchLayer.add_child(_btn_horn_foot)
	MultiTouchButtonHelper.attach(_btn_horn_foot)

	_garkot_modal = PanelContainer.new()
	_garkot_modal.name = "GarkotModal"
	_garkot_modal.visible = false
	_garkot_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_garkot_modal.custom_minimum_size = Vector2(760, 480)
	_garkot_modal.anchors_preset = Control.PRESET_CENTER
	_garkot_modal.anchor_left = 0.5
	_garkot_modal.anchor_top = 0.5
	_garkot_modal.anchor_right = 0.5
	_garkot_modal.anchor_bottom = 0.5
	_garkot_modal.offset_left = -380.0
	_garkot_modal.offset_top = -245.0
	_garkot_modal.offset_right = 380.0
	_garkot_modal.offset_bottom = 245.0
	var gk_sb := StyleBoxFlat.new()
	gk_sb.bg_color = Color(0.11, 0.12, 0.16, 0.96)
	gk_sb.border_color = Color(0.32, 0.35, 0.44, 0.85)
	gk_sb.set_border_width_all(1)
	gk_sb.set_corner_radius_all(14)
	gk_sb.content_margin_left = 20
	gk_sb.content_margin_right = 20
	gk_sb.content_margin_top = 16
	gk_sb.content_margin_bottom = 16
	_garkot_modal.add_theme_stylebox_override("panel", gk_sb)

	var gk_v := VBoxContainer.new()
	gk_v.add_theme_constant_override("separation", 10)
	_garkot_modal.add_child(gk_v)

	# Header: judul GARASI + saldo TUNAI/BANK + tombol tutup X
	var gk_hdr := HBoxContainer.new()
	gk_hdr.add_theme_constant_override("separation", 10)
	gk_v.add_child(gk_hdr)

	var gk_title_col := VBoxContainer.new()
	gk_title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gk_title_col.add_theme_constant_override("separation", 2)
	gk_hdr.add_child(gk_title_col)

	_garkot_title_lbl = Label.new()
	_garkot_title_lbl.text = "GARASI: GARKOT PUSAT KOTA"
	_garkot_title_lbl.add_theme_font_size_override("font_size", 22)
	_garkot_title_lbl.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 1.0))
	gk_title_col.add_child(_garkot_title_lbl)

	_garkot_money_lbl = Label.new()
	_garkot_money_lbl.text = "TUNAI: RP 0 • BANK: RP 0"
	_garkot_money_lbl.add_theme_font_size_override("font_size", 13)
	_garkot_money_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 1.0))
	gk_title_col.add_child(_garkot_money_lbl)

	var gk_x := Button.new()
	gk_x.text = "X"
	gk_x.custom_minimum_size = Vector2(40, 40)
	var x_sb := StyleBoxFlat.new()
	x_sb.bg_color = Color(0.18, 0.20, 0.26, 0.95)
	x_sb.border_color = Color(0.42, 0.46, 0.56, 0.75)
	x_sb.set_border_width_all(1)
	x_sb.set_corner_radius_all(999)
	gk_x.add_theme_stylebox_override("normal", x_sb)
	gk_x.add_theme_stylebox_override("hover", x_sb)
	gk_x.add_theme_stylebox_override("pressed", x_sb)
	gk_x.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 1.0))
	gk_x.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	gk_hdr.add_child(gk_x)

	# Tombol lebar penuh: SIMPAN KENDARAAN TERDEKAT KE ...
	_garkot_store_btn = Button.new()
	_garkot_store_btn.text = "SIMPAN KENDARAAN TERDEKAT KE GARKOT"
	_garkot_store_btn.custom_minimum_size = Vector2(0, 44)
	_garkot_store_btn.add_theme_font_size_override("font_size", 14)
	var st_sb := StyleBoxFlat.new()
	st_sb.bg_color = Color(0.56, 0.58, 0.66, 0.85)
	st_sb.border_color = Color(0.84, 0.86, 0.94, 0.85)
	st_sb.set_border_width_all(1)
	st_sb.set_corner_radius_all(10)
	var st_hover := st_sb.duplicate() as StyleBoxFlat
	st_hover.bg_color = Color(0.64, 0.66, 0.74, 0.95)
	_garkot_store_btn.add_theme_stylebox_override("normal", st_sb)
	_garkot_store_btn.add_theme_stylebox_override("hover", st_hover)
	_garkot_store_btn.add_theme_stylebox_override("pressed", st_hover)
	_garkot_store_btn.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
	_garkot_store_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_handle_garkot_store_nearest()
	)
	gk_v.add_child(_garkot_store_btn)

	# 3 Tab Pill: GARASI SAYA (0), GARASI LAIN (0), ASURANSI (0)
	var gk_tabs := HBoxContainer.new()
	gk_tabs.add_theme_constant_override("separation", 10)
	gk_v.add_child(gk_tabs)

	_garkot_tab_saya = _make_garkot_tab_btn("GARASI SAYA (0)", "saya")
	gk_tabs.add_child(_garkot_tab_saya)
	_garkot_tab_lain = _make_garkot_tab_btn("GARASI LAIN (0)", "lain")
	gk_tabs.add_child(_garkot_tab_lain)
	_garkot_tab_asuransi = _make_garkot_tab_btn("ASURANSI (0)", "asuransi")
	gk_tabs.add_child(_garkot_tab_asuransi)

	var gk_scroll := ScrollContainer.new()
	gk_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gk_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScrollHelper.attach(gk_scroll, false)
	gk_v.add_child(gk_scroll)

	_garkot_list_box = VBoxContainer.new()
	_garkot_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_garkot_list_box.add_theme_constant_override("separation", 10)
	gk_scroll.add_child(_garkot_list_box)

	_garkot_feedback_lbl = Label.new()
	_garkot_feedback_lbl.text = ""
	_garkot_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garkot_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_garkot_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	gk_v.add_child(_garkot_feedback_lbl)
	add_child(_garkot_modal)

	# 4. Kartu Identitas Resmi HUD (e-KTP & SIM) + Tombol Akses Cepat KTP/SIM di HUD kiri
	_identity_card_hud = NusantaraIdentityCardHUD.new()
	_identity_card_hud.closed.connect(_close_overlays)
	_identity_card_hud.share_requested.connect(_on_identity_share_requested)
	add_child(_identity_card_hud)

	_hud_doc_row = HBoxContainer.new()
	_hud_doc_row.name = "HudDocButtons"
	_hud_doc_row.add_theme_constant_override("separation", 6)
	_hud_doc_row.position = Vector2(clock_badge.position.x, minimap_box.position.y + minimap_box.size.y + 52.0)

	_btn_hud_ktp = Button.new()
	_btn_hud_ktp.name = "BtnHudKTP"
	_btn_hud_ktp.custom_minimum_size = Vector2(72, 72)
	HudIconDrawer.apply_to_button(_btn_hud_ktp, "ktp", Color(0.96, 0.98, 1.0, 0.96), 0.68, false, Color(0.24, 0.72, 1.0, 1.0), false)
	_btn_hud_ktp.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_my_ktp_card()
	)
	_hud_doc_row.add_child(_btn_hud_ktp)
	MultiTouchButtonHelper.attach(_btn_hud_ktp)

	_btn_hud_sim = Button.new()
	_btn_hud_sim.name = "BtnHudSIM"
	_btn_hud_sim.custom_minimum_size = Vector2(72, 72)
	HudIconDrawer.apply_to_button(_btn_hud_sim, "sim", Color(0.98, 0.90, 0.56, 0.98), 0.68, false, Color(0.96, 0.62, 0.04, 1.0), false)
	_btn_hud_sim.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_open_my_sim_card()
	)
	_hud_doc_row.add_child(_btn_hud_sim)
	MultiTouchButtonHelper.attach(_btn_hud_sim)

	$TouchLayer.add_child(_hud_doc_row)
	_refresh_doc_hud_buttons()
	_sync_doc_hud_row_pos.call_deferred()

	# 5. Kartu Countdown Side Job Bus 30 detik (tampil di atas tengah saat bertugas bus)
	_build_bus_countdown_card()
	if not RoleplayManager.bus_job_state.is_empty():
		_on_bus_job_updated(RoleplayManager.bus_job_state)

	# 6. Kartu Status Side Job Sweeper (tanpa halte & tanpa hitung mundur)
	_build_sweeper_status_card()
	if not RoleplayManager.sweeper_job_state.is_empty():
		_on_sweeper_job_updated(RoleplayManager.sweeper_job_state)

	# 7. Efek Sakit, Layar Full-Blur Pingsan, & Transisi Memudar Spawn/RS
	_build_medical_status_overlays()

func _build_medical_status_overlays() -> void:
	# A. Vignette merah lembut berdenyut saat karakter sakit (lapar/haus habis)
	_sickness_overlay = ColorRect.new()
	_sickness_overlay.name = "SicknessOverlay"
	_sickness_overlay.visible = false
	_sickness_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sickness_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sick_shader := Shader.new()
	sick_shader.code = """
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 1.0) = 0.6;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.18, 1.05));
	float edge = smoothstep(0.32, 0.78, d);
	COLOR = vec4(0.68, 0.06, 0.06, edge * 0.44 * intensity);
}
"""
	var sick_mat := ShaderMaterial.new()
	sick_mat.shader = sick_shader
	_sickness_overlay.material = sick_mat
	add_child(_sickness_overlay)

	_sickness_badge = PanelContainer.new()
	_sickness_badge.name = "SicknessBadge"
	_sickness_badge.visible = false
	_sickness_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sickness_badge.anchor_left = 0.5
	_sickness_badge.anchor_right = 0.5
	_sickness_badge.anchor_top = 0.0
	_sickness_badge.anchor_bottom = 0.0
	_sickness_badge.offset_left = -180.0
	_sickness_badge.offset_right = 180.0
	_sickness_badge.offset_top = 112.0
	_sickness_badge.offset_bottom = 148.0
	var sick_sb := UIThemeHelper.make_panel_style(Color(0.24, 0.04, 0.04, 0.88), Color(0.95, 0.25, 0.22), 10, 1)
	sick_sb.content_margin_left = 12
	sick_sb.content_margin_right = 12
	sick_sb.content_margin_top = 5
	sick_sb.content_margin_bottom = 5
	_sickness_badge.add_theme_stylebox_override("panel", sick_sb)
	_sickness_badge_lbl = Label.new()
	_sickness_badge_lbl.text = "SAKIT: Kelaparan"
	_sickness_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sickness_badge_lbl.add_theme_font_size_override("font_size", 14)
	_sickness_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.68))
	_sickness_badge.add_child(_sickness_badge_lbl)
	add_child(_sickness_badge)

	# B. Full-screen Gaussian Blur Overlay saat pingsan (memblokir semua sentuhan di belakangnya)
	_fainted_blur_rect = ColorRect.new()
	_fainted_blur_rect.name = "FaintedBlurOverlay"
	_fainted_blur_rect.visible = false
	_fainted_blur_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_fainted_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var blur_shader := Shader.new()
	blur_shader.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 5.0) = 3.4;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (blur_amount * 2.6);
	vec2 px2 = px * 2.2;
	vec4 col = vec4(0.0);
	col += textureLod(screen_tex, SCREEN_UV, blur_amount) * 0.18;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px.x, 0.0), blur_amount) * 0.09;
	col += textureLod(screen_tex, SCREEN_UV - vec2(px.x, 0.0), blur_amount) * 0.09;
	col += textureLod(screen_tex, SCREEN_UV + vec2(0.0, px.y), blur_amount) * 0.09;
	col += textureLod(screen_tex, SCREEN_UV - vec2(0.0, px.y), blur_amount) * 0.09;
	col += textureLod(screen_tex, SCREEN_UV + px, blur_amount) * 0.055;
	col += textureLod(screen_tex, SCREEN_UV - px, blur_amount) * 0.055;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px.x, -px.y), blur_amount) * 0.055;
	col += textureLod(screen_tex, SCREEN_UV + vec2(-px.x, px.y), blur_amount) * 0.055;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px2.x, 0.0), blur_amount) * 0.06;
	col += textureLod(screen_tex, SCREEN_UV - vec2(px2.x, 0.0), blur_amount) * 0.06;
	col += textureLod(screen_tex, SCREEN_UV + vec2(0.0, px2.y), blur_amount) * 0.06;
	col += textureLod(screen_tex, SCREEN_UV - vec2(0.0, px2.y), blur_amount) * 0.06;
	float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	vec3 desaturated = mix(col.rgb, vec3(luma), 0.55);
	vec2 uv = UV - vec2(0.5);
	float vig = smoothstep(0.22, 0.85, length(uv * vec2(1.15, 1.05)));
	vec3 final_rgb = mix(desaturated * 0.62, vec3(0.09, 0.02, 0.02), vig * 0.72);
	COLOR = vec4(final_rgb, 1.0);
}
"""
	var blur_mat := ShaderMaterial.new()
	blur_mat.shader = blur_shader
	_fainted_blur_rect.material = blur_mat
	add_child(_fainted_blur_rect)

	_fainted_panel = PanelContainer.new()
	_fainted_panel.name = "FaintedPanel"
	_fainted_panel.visible = false
	_fainted_panel.anchor_left = 0.5
	_fainted_panel.anchor_right = 0.5
	_fainted_panel.anchor_top = 0.5
	_fainted_panel.anchor_bottom = 0.5
	_fainted_panel.offset_left = -290.0
	_fainted_panel.offset_right = 290.0
	_fainted_panel.offset_top = -185.0
	_fainted_panel.offset_bottom = 185.0
	var f_sb := UIThemeHelper.make_panel_style(Color(0.05, 0.05, 0.08, 0.86), Color(0.92, 0.24, 0.22, 0.90), 20, 2)
	f_sb.content_margin_left = 26
	f_sb.content_margin_right = 26
	f_sb.content_margin_top = 22
	f_sb.content_margin_bottom = 22
	_fainted_panel.add_theme_stylebox_override("panel", f_sb)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 10)
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	_fainted_panel.add_child(fv)

	var f_title := Label.new()
	f_title.text = "ANDA PINGSAN"
	f_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_title.add_theme_font_size_override("font_size", 34)
	f_title.add_theme_color_override("font_color", Color(1.0, 0.34, 0.30))
	fv.add_child(f_title)

	_fainted_reason_lbl = Label.new()
	_fainted_reason_lbl.text = "Kehabisan darah"
	_fainted_reason_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fainted_reason_lbl.add_theme_font_size_override("font_size", 16)
	_fainted_reason_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.92))
	fv.add_child(_fainted_reason_lbl)

	_fainted_waiting_lbl = Label.new()
	_fainted_waiting_lbl.text = "Menunggu perawat..."
	_fainted_waiting_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fainted_waiting_lbl.add_theme_font_size_override("font_size", 15)
	_fainted_waiting_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	fv.add_child(_fainted_waiting_lbl)

	_fainted_timer_lbl = Label.new()
	_fainted_timer_lbl.text = "05:00"
	_fainted_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fainted_timer_lbl.add_theme_font_size_override("font_size", 46)
	_fainted_timer_lbl.add_theme_color_override("font_color", Color.WHITE)
	fv.add_child(_fainted_timer_lbl)

	_fainted_status_lbl = Label.new()
	_fainted_status_lbl.text = "Tidak ada perawat on duty — otomatis spawn ke RS Nusantara"
	_fainted_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fainted_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fainted_status_lbl.add_theme_font_size_override("font_size", 14)
	_fainted_status_lbl.add_theme_color_override("font_color", Color(0.80, 0.84, 0.90))
	fv.add_child(_fainted_status_lbl)

	_fainted_signal_btn = Button.new()
	_fainted_signal_btn.text = "KIRIM SINYAL KE PERAWAT"
	_fainted_signal_btn.custom_minimum_size = Vector2(0, 62)
	_fainted_signal_btn.add_theme_font_size_override("font_size", 19)
	UIThemeHelper.style_button(_fainted_signal_btn, true)
	MultiTouchButtonHelper.attach(_fainted_signal_btn)
	_fainted_signal_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _player == null or not _player.is_fainted:
			return
		var n_cnt := _player.send_nurse_distress_signal()
		_fainted_last_cd_sec = -1
		if n_cnt > 0:
			_show_toast("Sinyal darurat terkirim ke %d perawat/dokter on duty!" % n_cnt)
		else:
			_show_toast("Tidak ada perawat on duty — menunggu timer 5 menit ke RS Nusantara.")
	)
	fv.add_child(_fainted_signal_btn)

	var lock_hint := Label.new()
	lock_hint.text = "Semua gerak & penggunaan item dikunci selama pingsan."
	lock_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_hint.add_theme_font_size_override("font_size", 12)
	lock_hint.add_theme_color_override("font_color", Color(0.72, 0.72, 0.78))
	fv.add_child(lock_hint)

	add_child(_fainted_panel)

	# Pastikan toast tetap terlihat jelas di atas overlay pingsan & inventori bila pemain mencoba makan/minum
	if inventory_wheel != null:
		move_child(inventory_wheel, get_child_count() - 1)
	if item_toast != null:
		move_child(item_toast, get_child_count() - 1)

	# C. Layar fade-in lembut setiap login / spawn ulang ke RS Nusantara
	_spawn_fade_rect = ColorRect.new()
	_spawn_fade_rect.name = "SpawnFadeOverlay"
	_spawn_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_spawn_fade_rect.visible = false
	_spawn_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spawn_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_spawn_fade_rect)

func _trigger_screen_spawn_fade(start_alpha: float = 0.85, duration: float = 1.25) -> void:
	if _spawn_fade_rect == null:
		return
	if _spawn_fade_tween != null and _spawn_fade_tween.is_valid():
		_spawn_fade_tween.kill()
	_spawn_fade_rect.visible = true
	_spawn_fade_rect.color = Color(0.0, 0.0, 0.0, clampf(start_alpha, 0.0, 1.0))
	_spawn_fade_tween = create_tween()
	_spawn_fade_tween.set_trans(Tween.TRANS_SINE)
	_spawn_fade_tween.set_ease(Tween.EASE_OUT)
	_spawn_fade_tween.tween_property(_spawn_fade_rect, "color:a", 0.0, duration)
	_spawn_fade_tween.finished.connect(func() -> void:
		if _spawn_fade_rect != null:
			_spawn_fade_rect.visible = false
	)

func _on_player_sickness_changed(is_sick: bool, reason: String) -> void:
	_is_sick_ui = is_sick
	if _sickness_overlay != null:
		_sickness_overlay.visible = is_sick and not _fainted_ui_active
	if _sickness_badge != null:
		_sickness_badge.visible = is_sick and not _fainted_ui_active
	if _sickness_badge_lbl != null and is_sick:
		_sickness_badge_lbl.text = reason

func _on_player_fainted_started(reason: String, wait_seconds: float, has_nurse: bool) -> void:
	_close_overlays()
	_reset_sprint_hold()
	_cam_finger_index = -1
	_cam_mouse_down = false
	_fainted_ui_active = true
	_fainted_has_nurse = has_nurse
	_fainted_pulse_t = 0.0
	_fainted_last_cd_sec = -1
	touch_layer.visible = false
	driving_hud.visible = false
	if _sickness_overlay != null:
		_sickness_overlay.visible = false
	if _sickness_badge != null:
		_sickness_badge.visible = false
	if _fainted_blur_rect != null:
		if _fainted_blur_rect.get_parent() == self:
			move_child(_fainted_blur_rect, get_child_count() - 1)
		_fainted_blur_rect.visible = true
	if _fainted_panel != null:
		if _fainted_panel.get_parent() == self:
			move_child(_fainted_panel, get_child_count() - 1)
		_fainted_panel.visible = true
	if _fainted_reason_lbl != null:
		_fainted_reason_lbl.text = reason
	if _fainted_signal_btn != null:
		_fainted_signal_btn.disabled = false
		_fainted_signal_btn.text = "KIRIM SINYAL KE PERAWAT"
	_on_player_fainted_updated(wait_seconds, has_nurse, false)

func _on_player_fainted_updated(remaining_sec: float, has_nurse: bool, signal_sent: bool) -> void:
	if not _fainted_ui_active:
		return
	_fainted_has_nurse = has_nurse
	var secs := maxi(0, ceili(remaining_sec))
	var mm := secs / 60
	var ss := secs % 60
	if _fainted_timer_lbl != null:
		_fainted_timer_lbl.visible = true
		_fainted_timer_lbl.text = "%02d:%02d" % [mm, ss]
	if _fainted_waiting_lbl != null:
		_fainted_waiting_lbl.text = "Menunggu perawat..."
	if _fainted_status_lbl != null:
		if has_nurse:
			_fainted_status_lbl.text = "Perawat/dokter sedang on duty — sinyal terkirim, menunggu pertolongan." if signal_sent else "Ada perawat/dokter on duty! Tekan tombol di bawah untuk kirim sinyal."
		else:
			_fainted_status_lbl.text = "Tidak ada perawat/dokter on duty — otomatis spawn ke RS Nusantara dalam %02d:%02d." % [mm, ss]

func _on_player_revived(at_hospital: bool, healer_name: String) -> void:
	_fainted_ui_active = false
	if _fainted_blur_rect != null:
		_fainted_blur_rect.visible = false
	if _fainted_panel != null:
		_fainted_panel.visible = false
	var in_veh := (_active_vehicle != null and is_instance_valid(_active_vehicle))
	touch_layer.visible = not in_veh
	_reset_sprint_hold()
	if at_hospital:
		_trigger_screen_spawn_fade(0.90, 1.40)
		_show_toast("Tidak ada perawat yang mengobati — Anda langsung dipindahkan ke RS Nusantara.")
	else:
		_trigger_screen_spawn_fade(0.45, 0.70)
		_show_toast("Anda berhasil diselamatkan oleh Perawat %s!" % healer_name)

func _on_medical_distress_received(_sender_id: int, sender_name: String, pos: Vector3, reason: String) -> void:
	if not RoleplayManager.is_medical_on_duty():
		return
	_gps_active = true
	_gps_target = pos
	_gps_label = "Pasien Pingsan: " + sender_name
	_gps_poi_id = ""
	chat_log.append_text("[color=#ff5a5a][DARURAT MEDIS][/color] %s pingsan (%s)! GPS otomatis diarahkan ke lokasi pasien.\n" % [sender_name, reason])
	_show_toast("DARURAT MEDIS! %s pingsan — GPS terpasang ke lokasi pasien." % sender_name)

func _on_weapon_state_changed(equipped_id: String, mag_ammo: int, reserve_ammo: int) -> void:
	var has_pistol := (equipped_id == "pistol_9mm")
	if _btn_shoot != null:
		_btn_shoot.visible = has_pistol
	if _btn_reload != null:
		_btn_reload.visible = has_pistol
	var y_shift := -166.0 if has_pistol else 0.0
	if btn_mic != null:
		btn_mic.offset_top = -484.0 + y_shift
		btn_mic.offset_bottom = -362.0 + y_shift
	if btn_radio != null:
		btn_radio.offset_top = -484.0 + y_shift
		btn_radio.offset_bottom = -362.0 + y_shift
	if water_controls != null:
		water_controls.offset_top = -632.0 + y_shift
		water_controls.offset_bottom = -504.0 + y_shift
	if _ammo_badge != null:
		_ammo_badge.visible = has_pistol
		_ammo_badge.text = "9mm: %d / %d" % [mag_ammo, reserve_ammo]

func _open_gun_shop_modal() -> void:
	_close_overlays()
	dim_overlay.visible = true
	if _gun_shop_modal != null:
		_bring_overlay_to_front(_gun_shop_modal)
		_gun_shop_modal.visible = true

func _buy_gun_shop_item(item_def: Dictionary) -> void:
	var price := int(item_def["price"])
	var item_id := str(item_def["id"])
	var qty := int(item_def.get("qty", 1))
	var bonus_ammo := int(item_def.get("bonus_ammo", 0))
	if not _debit_cash(price):
		_show_toast("Uang tunai kurang! Butuh " + GameManager.format_rupiah(price))
		return
	InventoryManager.add_item(item_id, qty)
	if bonus_ammo > 0:
		InventoryManager.add_item("ammo_9mm", bonus_ammo)
	if item_id == "pistol_9mm":
		InventoryManager.equip_item("pistol_9mm")
		if _player != null:
			_player.reload_pistol()
	_show_toast("Berhasil membeli: %s!" % str(item_def["name"]))

# ===================== MODAL GARKOT (GARASI KOTA) =====================

func _play_foot_garkot_horn() -> void:
	if _garkot_foot_audio != null and _garkot_foot_audio.stream != null:
		_garkot_foot_audio.play()
	else:
		AudioManager.play_ui_click()

func _on_driving_horn_pressed() -> void:
	if _active_vehicle == null or not is_instance_valid(_active_vehicle) or _runtime == null:
		return
	var gk_key: String = NusantaraWorldRegions.find_garkot_at(_active_vehicle.global_position)
	if gk_key.is_empty():
		return
	var res: Dictionary = _runtime.try_store_vehicle_in_garkot(_active_vehicle, gk_key)
	if bool(res.get("ok", false)):
		_show_toast("%s [%s] tersimpan di %s!" % [str(res.get("name", "Kendaraan")), str(res.get("plate", "")), str(res.get("depot_name", "Garkot"))])
	else:
		_show_toast(str(res.get("error", "Kendaraan tidak dapat disimpan di Garkot.")))

func _make_garkot_tab_btn(txt: String, tab_key: String) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(148, 36)
	btn.add_theme_font_size_override("font_size", 13)
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_garkot_active_tab = tab_key
		_rebuild_garkot_table()
	)
	return btn

func _style_garkot_tab(btn: Button, active: bool, is_insurance: bool) -> void:
	if btn == null:
		return
	var sb := StyleBoxFlat.new()
	if active and is_insurance:
		sb.bg_color = Color(0.88, 0.14, 0.16, 1.0)
		sb.border_color = Color(0.98, 0.94, 0.94, 0.95)
	elif active:
		sb.bg_color = Color(0.24, 0.42, 0.58, 0.96)
		sb.border_color = Color(0.74, 0.90, 1.0, 0.95)
	else:
		sb.bg_color = Color(0.20, 0.22, 0.28, 0.90)
		sb.border_color = Color(0.68, 0.72, 0.80, 0.82)
	sb.set_border_width_all(2 if active else 1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))

func _open_garkot_modal(garkot_key: String) -> void:
	_active_garkot_key = garkot_key if NusantaraWorldRegions.GARKOT_LOTS.has(garkot_key) else "pusat"
	_close_overlays()
	dim_overlay.visible = true
	var gname := _safe_get_garkot_name(_active_garkot_key).to_upper()
	if _garkot_title_lbl != null:
		_garkot_title_lbl.text = "GARASI: %s" % gname
	if _garkot_store_btn != null:
		_garkot_store_btn.text = "SIMPAN KENDARAAN TERDEKAT KE %s" % gname
	if _garkot_feedback_lbl != null:
		if not RoleplayManager.has_method("get_garkot_summary_list"):
			_garkot_feedback_lbl.text = "Tutup penuh & buka ulang aplikasi agar data garasi terbaru aktif."
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.32))
		else:
			_garkot_feedback_lbl.text = ""
	# Pilih tab default otomatis berdasarkan isi kendaraan
	var items := _safe_get_garkot_summary_list()
	var c_saya := 0
	var c_ins := 0
	for it: Dictionary in items:
		if bool(it.get("in_insurance", false)):
			c_ins += 1
		elif bool(it.get("in_garkot", false)) and str(it.get("depot_key", "")) == _active_garkot_key:
			c_saya += 1
	if c_saya == 0 and c_ins > 0:
		_garkot_active_tab = "asuransi"
	else:
		_garkot_active_tab = "saya"
	_rebuild_garkot_table()
	if _garkot_modal != null:
		_bring_overlay_to_front(_garkot_modal)
		_garkot_modal.visible = true

func _handle_garkot_store_nearest() -> void:
	if _runtime == null or not _runtime.has_method("try_store_nearest_owned_vehicle"):
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = "Fitur simpan kendaraan memerlukan restart penuh aplikasi."
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36))
		return
	var res: Dictionary = _runtime.call("try_store_nearest_owned_vehicle", _active_garkot_key) as Dictionary
	if bool(res.get("ok", false)):
		_garkot_active_tab = "saya"
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = "%s [%s] berhasil disimpan ke %s." % [str(res.get("name", "Kendaraan")), str(res.get("plate", "")), str(res.get("depot_name", "Garkot"))]
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.68))
		_rebuild_garkot_table()
	else:
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = str(res.get("error", "Tidak ada kendaraan pribadi di dekat sini."))
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36))

func _on_garkot_storage_changed() -> void:
	if _garkot_modal != null and _garkot_modal.visible:
		_rebuild_garkot_table()

func _rebuild_garkot_table() -> void:
	if _garkot_list_box == null:
		return
	for ch: Node in _garkot_list_box.get_children():
		ch.queue_free()

	if _garkot_money_lbl != null:
		var cash_v := GameManager.current_profile.cash if GameManager.current_profile != null else 0
		var bank_v := GameManager.current_profile.bank_balance if GameManager.current_profile != null else 0
		_garkot_money_lbl.text = ("TUNAI: %s • BANK: %s" % [GameManager.format_rupiah(cash_v), GameManager.format_rupiah(bank_v)]).to_upper()

	var items := _safe_get_garkot_summary_list()
	var list_saya: Array[Dictionary] = []
	var list_lain: Array[Dictionary] = []
	var list_ins: Array[Dictionary] = []
	for entry: Dictionary in items:
		if bool(entry.get("in_insurance", false)):
			list_ins.append(entry)
		elif bool(entry.get("in_garkot", false)):
			if str(entry.get("depot_key", "")) == _active_garkot_key:
				list_saya.append(entry)
			else:
				list_lain.append(entry)

	if _garkot_tab_saya != null:
		_garkot_tab_saya.text = "GARASI SAYA (%d)" % list_saya.size()
		_style_garkot_tab(_garkot_tab_saya, _garkot_active_tab == "saya", false)
	if _garkot_tab_lain != null:
		_garkot_tab_lain.text = "GARASI LAIN (%d)" % list_lain.size()
		_style_garkot_tab(_garkot_tab_lain, _garkot_active_tab == "lain", false)
	if _garkot_tab_asuransi != null:
		_garkot_tab_asuransi.text = "ASURANSI (%d)" % list_ins.size()
		_style_garkot_tab(_garkot_tab_asuransi, _garkot_active_tab == "asuransi", true)

	var active_list: Array[Dictionary] = list_saya
	if _garkot_active_tab == "lain":
		active_list = list_lain
	elif _garkot_active_tab == "asuransi":
		active_list = list_ins

	if active_list.is_empty():
		var empty_l := Label.new()
		if _garkot_active_tab == "saya":
			empty_l.text = "Belum ada kendaraan tersimpan di garasi ini."
		elif _garkot_active_tab == "lain":
			empty_l.text = "Tidak ada kendaraan tersimpan di garasi kota lainnya."
		else:
			empty_l.text = "Tidak ada kendaraan yang sedang berada di asuransi."
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_font_size_override("font_size", 14)
		empty_l.add_theme_color_override("font_color", Color(0.74, 0.78, 0.86))
		_garkot_list_box.add_child(empty_l)
		return

	for entry: Dictionary in active_list:
		var vt := int(entry["type"])
		var v_name := str(entry["name"])
		var v_plate := str(entry["plate"]).replace(" ", "")
		var in_ins := bool(entry.get("in_insurance", false))
		var expired := bool(entry.get("expired", false))
		var loc_txt := str(entry.get("depot_name", "Garasi"))
		var hp_val := int(entry.get("hp", 100))
		var fuel_val := int(entry.get("fuel", 100))
		var fee_val := int(entry.get("fee", 0))
		var ins_dep_key := str(entry.get("ins_depot_key", "hutan"))

		var row_card := PanelContainer.new()
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.14, 0.16, 0.21, 0.96)
		card_sb.border_color = Color(0.30, 0.34, 0.42, 0.78)
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(12)
		card_sb.content_margin_left = 18
		card_sb.content_margin_right = 18
		card_sb.content_margin_top = 12
		card_sb.content_margin_bottom = 14
		row_card.add_theme_stylebox_override("panel", card_sb)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		row_card.add_child(cv)

		# Baris atas: Nama kendaraan + Badge Plat oval
		var top_r := HBoxContainer.new()
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER
		top_r.add_theme_constant_override("separation", 10)
		cv.add_child(top_r)

		var name_l := Label.new()
		name_l.text = v_name
		name_l.add_theme_font_size_override("font_size", 18)
		name_l.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
		top_r.add_child(name_l)

		var plate_pill := PanelContainer.new()
		var pp_sb := StyleBoxFlat.new()
		pp_sb.bg_color = Color(0.24, 0.26, 0.32, 0.90)
		pp_sb.border_color = Color(0.86, 0.88, 0.94, 0.85)
		pp_sb.set_border_width_all(1)
		pp_sb.set_corner_radius_all(999)
		pp_sb.content_margin_left = 10
		pp_sb.content_margin_right = 10
		pp_sb.content_margin_top = 1
		pp_sb.content_margin_bottom = 1
		plate_pill.add_theme_stylebox_override("panel", pp_sb)
		var plate_l := Label.new()
		plate_l.text = v_plate
		plate_l.add_theme_font_size_override("font_size", 12)
		plate_l.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0, 1.0))
		plate_pill.add_child(plate_l)
		top_r.add_child(plate_pill)

		# Baris info: BBM XX% • Mesin YY% • Status
		var meta_l := Label.new()
		meta_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta_l.add_theme_font_size_override("font_size", 13)
		meta_l.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 1.0))
		if in_ins:
			meta_l.text = "BBM %d%% • Mesin %d%% • Asuransi / Sitaan (%s)" % [fuel_val, hp_val, loc_txt]
		else:
			meta_l.text = "BBM %d%% • Mesin %d%% • %s" % [fuel_val, hp_val, loc_txt]
		cv.add_child(meta_l)

		# Baris tombol aksi pill kuning/emas di tengah (sesuai foto referensi)
		var btn_row := HBoxContainer.new()
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(btn_row)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(210, 38)
		act_btn.add_theme_font_size_override("font_size", 13)
		var act_sb := StyleBoxFlat.new()
		act_sb.set_corner_radius_all(999)
		act_sb.content_margin_left = 18
		act_sb.content_margin_right = 18

		if _garkot_active_tab == "saya":
			act_btn.text = "KELUARKAN KENDARAAN"
			act_sb.bg_color = Color(0.16, 0.78, 0.50, 1.0)
			act_sb.border_color = Color(0.86, 1.0, 0.92, 0.85)
			act_sb.set_border_width_all(1)
			act_btn.add_theme_color_override("font_color", Color(0.05, 0.14, 0.10, 1.0))
			act_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				_handle_garkot_retrieve(vt)
			)
		elif _garkot_active_tab == "lain":
			act_btn.text = "DI %s" % loc_txt.to_upper()
			act_btn.disabled = true
			act_sb.bg_color = Color(0.26, 0.30, 0.38, 0.85)
			act_sb.border_color = Color(0.55, 0.60, 0.70, 0.70)
			act_sb.set_border_width_all(1)
			act_btn.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92, 1.0))
		else:
			if expired:
				act_btn.text = "HANGUS (3/3)"
				act_btn.disabled = true
				act_sb.bg_color = Color(0.36, 0.18, 0.18, 0.90)
				act_sb.border_color = Color(0.88, 0.34, 0.34, 0.80)
				act_sb.set_border_width_all(1)
				act_btn.add_theme_color_override("font_color", Color(1.0, 0.82, 0.82, 1.0))
			else:
				act_btn.text = ("TEBUS %s" % GameManager.format_rupiah(fee_val)).to_upper()
				act_sb.bg_color = Color(0.96, 0.72, 0.18, 1.0)
				act_sb.border_color = Color(1.0, 0.92, 0.68, 0.95)
				act_sb.set_border_width_all(1)
				act_btn.add_theme_color_override("font_color", Color(0.18, 0.12, 0.02, 1.0))
				act_btn.pressed.connect(func() -> void:
					AudioManager.play_ui_click()
					_handle_garkot_claim_insurance(vt, ins_dep_key)
				)
		act_btn.add_theme_stylebox_override("normal", act_sb)
		act_btn.add_theme_stylebox_override("hover", act_sb)
		act_btn.add_theme_stylebox_override("pressed", act_sb)
		act_btn.add_theme_stylebox_override("disabled", act_sb)
		btn_row.add_child(act_btn)
		_garkot_list_box.add_child(row_card)

func _handle_garkot_claim_insurance(v_type: int, depot_key: String) -> void:
	if not RoleplayManager.has_method("claim_insured_vehicle"):
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = "Tutup penuh & buka ulang aplikasi untuk menebus asuransi."
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.40))
		return
	var res: Dictionary = RoleplayManager.call("claim_insured_vehicle", v_type, depot_key) as Dictionary
	if not bool(res.get("ok", false)):
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = str(res.get("error", "Gagal menebus kendaraan dari asuransi."))
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.40))
		return
	_close_overlays()
	_show_toast("%s berhasil ditebus (%s)! Silakan ambil di %s." % [str(res.get("name", "Kendaraan")), GameManager.format_rupiah(int(res.get("fee", 0))), str(res.get("depot_name", "Asuransi"))])

func _handle_garkot_retrieve(v_type: int) -> void:
	if not RoleplayManager.has_method("retrieve_vehicle_from_garkot"):
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = "Tutup penuh & buka ulang aplikasi untuk mengeluarkan kendaraan."
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.40))
		return
	var res: Dictionary = RoleplayManager.call("retrieve_vehicle_from_garkot", v_type) as Dictionary
	if not bool(res.get("ok", false)):
		if _garkot_feedback_lbl != null:
			_garkot_feedback_lbl.text = str(res.get("error", "Gagal mengeluarkan kendaraan."))
			_garkot_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.40))
		return
	_close_overlays()
	_show_toast("%s [%s] dikeluarkan tepat di depan Anda!" % [str(res.get("name", "Kendaraan")), str(res.get("plate", ""))])

# ===================== MODAL ASURANSI KENDARAAN =====================

func _open_insurance_modal(depot_key: String) -> void:
	_active_insurance_depot = depot_key if (depot_key == "hutan" or depot_key == "gurun") else "hutan"
	_close_overlays()
	dim_overlay.visible = true
	if _insurance_title_lbl != null:
		_insurance_title_lbl.text = RoleplayManager.get_insurance_depot_name(_active_insurance_depot).to_upper()
	if _insurance_feedback_lbl != null:
		_insurance_feedback_lbl.text = ""
	_rebuild_insurance_list()
	if _insurance_modal != null:
		_bring_overlay_to_front(_insurance_modal)
		_insurance_modal.visible = true

func _on_vehicle_insurance_changed() -> void:
	if _insurance_modal != null and _insurance_modal.visible:
		_rebuild_insurance_list()

func _rebuild_insurance_list() -> void:
	if _insurance_list_box == null:
		return
	for ch: Node in _insurance_list_box.get_children():
		ch.queue_free()
	var items := RoleplayManager.get_insurance_summary_list()
	if items.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Belum ada kendaraan pribadi terdaftar. Beli kendaraan di Dealer terlebih dahulu."
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_font_size_override("font_size", 13)
		empty_l.add_theme_color_override("font_color", Color(0.75, 0.80, 0.88))
		_insurance_list_box.add_child(empty_l)
		return
	for entry: Dictionary in items:
		var vt := int(entry["type"])
		var v_name := str(entry["name"])
		var v_plate := str(entry["plate"])
		var in_ins := bool(entry["in_insurance"])
		var expired := bool(entry["expired"])
		var used := int(entry["claims_used"])
		var rem := int(entry["claims_remaining"])
		var fee := int(entry["fee"])
		var reason := str(entry["reason"])
		var depot_name := str(entry["depot_name"])

		var card := PanelContainer.new()
		var border_col := Color(0.24, 0.34, 0.46)
		if expired:
			border_col = Color(0.92, 0.28, 0.24)
		elif in_ins:
			border_col = Color(0.22, 0.78, 0.98)
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.08, 0.12, 0.18, 0.92), border_col, 10, 1))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title_l := Label.new()
		title_l.text = "%s  [%s]" % [v_name, v_plate]
		title_l.add_theme_font_size_override("font_size", 15)
		title_l.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
		info_v.add_child(title_l)

		var status_l := Label.new()
		status_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_l.add_theme_font_size_override("font_size", 12)
		if expired:
			status_l.text = "HANGUS (%s) • Kuota klaim %d/%d habis — Beli ulang di Dealer" % [reason.capitalize(), used, RoleplayManager.MAX_INSURANCE_CLAIMS]
			status_l.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
		elif in_ins:
			status_l.text = "%s di %s • Klaim: %d/%d • Biaya: %s" % [reason.capitalize(), depot_name, used, RoleplayManager.MAX_INSURANCE_CLAIMS, GameManager.format_rupiah(fee)]
			status_l.add_theme_color_override("font_color", Color(0.46, 0.88, 1.0))
		else:
			status_l.text = "Aman • Sisa Kuota Klaim: %d/%d (Biaya klaim: %s)" % [rem, RoleplayManager.MAX_INSURANCE_CLAIMS, GameManager.format_rupiah(fee)]
			status_l.add_theme_color_override("font_color", Color(0.56, 0.90, 0.68))
		info_v.add_child(status_l)
		row.add_child(info_v)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(138, 42)
		if expired:
			act_btn.text = "HANGUS (3/3)"
			act_btn.disabled = true
			UIThemeHelper.style_button(act_btn, false, true)
		elif in_ins:
			act_btn.text = "KLAIM & AMBIL"
			UIThemeHelper.style_button(act_btn, true)
			act_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				_handle_claim_vehicle(vt)
			)
		else:
			act_btn.text = "AMAN"
			act_btn.disabled = true
			UIThemeHelper.style_button(act_btn, false)
		row.add_child(act_btn)
		_insurance_list_box.add_child(card)

func _handle_claim_vehicle(v_type: int) -> void:
	if not RoleplayManager.has_method("claim_insured_vehicle"):
		if _insurance_feedback_lbl != null:
			_insurance_feedback_lbl.text = "Tutup penuh & buka ulang aplikasi untuk klaim asuransi."
		return
	var res: Dictionary = RoleplayManager.call("claim_insured_vehicle", v_type, _active_insurance_depot) as Dictionary
	if not bool(res.get("ok", false)):
		if _insurance_feedback_lbl != null:
			_insurance_feedback_lbl.text = str(res.get("error", "Klaim gagal."))
		return
	var v_name := str(res.get("name", "Kendaraan"))
	var depot_name := str(res.get("depot_name", "Kantor Asuransi"))
	var fee_txt := GameManager.format_rupiah(int(res.get("fee", 0)))
	var used := int(res.get("used", 0))
	var rem := int(res.get("remaining", 0))
	_close_overlays()
	dim_overlay.visible = true
	info_title_lbl.text = "KLAIM ASURANSI BERHASIL"
	info_body_lbl.text = "%s berhasil diklaim di %s!\n\nBiaya Klaim: %s\nKlaim Terpakai: %d / %d (Sisa %d)\n\nKendaraan telah diperbaiki 100% (HP & BBM penuh) dan menunggu di AREA KLAIM depan kantor asuransi." % [v_name, depot_name, fee_txt, used, RoleplayManager.MAX_INSURANCE_CLAIMS, rem]
	_bring_overlay_to_front(info_popup)
	info_popup.visible = true

# ===================== MODAL KTP BALAIKOTA & TOKO ITEM =====================

func _open_ktp_modal() -> void:
	_close_overlays()
	if _ktp_modal == null:
		_build_ktp_modal()
	if RoleplayManager.has_ktp():
		_open_my_ktp_card()
		return
	_ktp_feedback_lbl.text = ""
	dim_overlay.visible = true
	_bring_overlay_to_front(_ktp_modal)
	_ktp_modal.visible = true

func _build_ktp_modal() -> void:
	_ktp_modal = PanelContainer.new()
	_ktp_modal.name = "KtpBalaikotaModal"
	_ktp_modal.visible = false
	_ktp_modal.custom_minimum_size = Vector2(480, 400)
	_ktp_modal.anchors_preset = Control.PRESET_CENTER
	_ktp_modal.anchor_left = 0.5
	_ktp_modal.anchor_top = 0.5
	_ktp_modal.anchor_right = 0.5
	_ktp_modal.anchor_bottom = 0.5
	_ktp_modal.offset_left = -240.0
	_ktp_modal.offset_top = -200.0
	_ktp_modal.offset_right = 240.0
	_ktp_modal.offset_bottom = 200.0
	_ktp_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	_ktp_modal.add_child(mv)

	var t := Label.new()
	t.text = "BALAIKOTA — PEMBUATAN KTP WARGA BARU"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	mv.add_child(t)

	var sub := Label.new()
	sub.text = "Isi biodata warga untuk menerbitkan NIK & KTP aktif (Biaya: Rp 25.000)."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	mv.add_child(sub)

	_ktp_birth_place_in = LineEdit.new()
	_ktp_birth_place_in.placeholder_text = "Tempat Lahir (mis: Jakarta)"
	UIThemeHelper.style_input(_ktp_birth_place_in)
	mv.add_child(_ktp_birth_place_in)

	_ktp_birth_date_in = LineEdit.new()
	_ktp_birth_date_in.placeholder_text = "Tanggal Lahir (mis: 17-08-2000)"
	UIThemeHelper.style_input(_ktp_birth_date_in)
	mv.add_child(_ktp_birth_date_in)

	_ktp_address_in = LineEdit.new()
	_ktp_address_in.placeholder_text = "Alamat Domisili (mis: Jl. Merdeka No. 12)"
	UIThemeHelper.style_input(_ktp_address_in)
	mv.add_child(_ktp_address_in)

	_ktp_feedback_lbl = Label.new()
	_ktp_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ktp_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ktp_feedback_lbl.add_theme_font_size_override("font_size", 13)
	mv.add_child(_ktp_feedback_lbl)

	var submit_btn := Button.new()
	submit_btn.text = "TERBITKAN KTP (Rp 25.000)"
	submit_btn.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(submit_btn, true)
	submit_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		var res := RoleplayManager.issue_ktp(_ktp_birth_place_in.text, _ktp_birth_date_in.text, _ktp_address_in.text)
		if bool(res["ok"]):
			_refresh_doc_hud_buttons()
			_open_my_ktp_card()
			_show_toast("KTP Resmi Terbit! NIK: " + str(res.get("nik", "")))
		else:
			_ktp_feedback_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
			_ktp_feedback_lbl.text = str(res["error"])
	)
	mv.add_child(submit_btn)

	var close_btn := Button.new()
	close_btn.text = "TUTUP"
	UIThemeHelper.style_button(close_btn, false)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	mv.add_child(close_btn)
	add_child(_ktp_modal)

func _open_item_shop_modal(shop_title: String = "TOKO ITEM NUSANTARA") -> void:
	_close_overlays()
	if _item_shop_modal == null:
		_build_item_shop_modal()
	var title_node := _item_shop_modal.find_child("ShopTitleLabel", true, false) as Label
	if title_node != null:
		title_node.text = shop_title.to_upper()
	_refresh_profile_bar()
	_shop_feedback_lbl.text = ""
	dim_overlay.visible = true
	_bring_overlay_to_front(_item_shop_modal)
	_item_shop_modal.visible = true

func _build_item_shop_modal() -> void:
	_item_shop_modal = PanelContainer.new()
	_item_shop_modal.name = "ItemShopModal"
	_item_shop_modal.visible = false
	_item_shop_modal.custom_minimum_size = Vector2(540, 440)
	_item_shop_modal.anchors_preset = Control.PRESET_CENTER
	_item_shop_modal.anchor_left = 0.5
	_item_shop_modal.anchor_top = 0.5
	_item_shop_modal.anchor_right = 0.5
	_item_shop_modal.anchor_bottom = 0.5
	_item_shop_modal.offset_left = -270.0
	_item_shop_modal.offset_top = -220.0
	_item_shop_modal.offset_right = 270.0
	_item_shop_modal.offset_bottom = 220.0
	_item_shop_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_EMERALD, 18, 2))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_item_shop_modal.add_child(mv)

	var t := Label.new()
	t.name = "ShopTitleLabel"
	t.text = "TOKO ITEM NUSANTARA"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
	mv.add_child(t)

	_shop_cash_lbl = Label.new()
	_shop_cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_cash_lbl.add_theme_font_size_override("font_size", 14)
	_shop_cash_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	mv.add_child(_shop_cash_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(scroll)
	TouchScrollHelper.attach(scroll, false)

	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 8)
	scroll.add_child(list_v)

	for item_id: String in ["water", "nasi_padang", "jerrycan", "cigarette", "toolkit", "bandage", "medkit", "armor_vest"]:
		var item_data: Dictionary = {}
		for s: Dictionary in InventoryManager.SHOP_ITEMS:
			if str(s["id"]) == item_id:
				item_data = s
				break
		if item_data.is_empty():
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := Label.new()
		nl.text = "%s (%s)" % [str(item_data["name"]), GameManager.format_rupiah(int(item_data["price"]))]
		nl.add_theme_font_size_override("font_size", 15)
		nl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_PRIMARY)
		info_v.add_child(nl)
		var dl := Label.new()
		dl.text = str(item_data["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		info_v.add_child(dl)
		row.add_child(info_v)

		var captured_id := item_id
		var captured_name := str(item_data["name"])
		var b_buy := Button.new()
		b_buy.text = "BELI"
		b_buy.custom_minimum_size = Vector2(92, 42)
		UIThemeHelper.style_button(b_buy, true)
		b_buy.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			var res := RoleplayManager.buy_shop_item(captured_id)
			if bool(res["ok"]):
				_shop_feedback_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
				_shop_feedback_lbl.text = "Berhasil membeli 1x %s!" % captured_name
				_refresh_profile_bar()
			else:
				_shop_feedback_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
				_shop_feedback_lbl.text = str(res["error"])
		)
		row.add_child(b_buy)
		list_v.add_child(row)

	_shop_feedback_lbl = Label.new()
	_shop_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_feedback_lbl.add_theme_font_size_override("font_size", 13)
	mv.add_child(_shop_feedback_lbl)

	var close_btn := Button.new()
	close_btn.text = "TUTUP TOKO"
	UIThemeHelper.style_button(close_btn, false, true)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	mv.add_child(close_btn)
	add_child(_item_shop_modal)

# ===================== MODAL TOKO PAKAIAN & AKSESORIS =====================

const CLOTHING_CATEGORIES: Array = [
	{"id": "rambut", "label": "RAMBUT"},
	{"id": "baju", "label": "BAJU"},
	{"id": "celana", "label": "CELANA"},
	{"id": "sepatu", "label": "SEPATU"},
	{"id": "kacamata", "label": "KACAMATA"},
	{"id": "topi", "label": "TOPI"},
	{"id": "tas", "label": "TAS"},
]

func _open_clothing_shop_modal() -> void:
	_close_overlays()
	if _clothing_shop_modal == null:
		_clothing_shop_modal = NusantaraClothingShopUI.new()
		_clothing_shop_modal.closed.connect(func() -> void:
			_set_shop_hud_hidden(false)
			_refresh_profile_bar()
		)
		add_child(_clothing_shop_modal)
	_reset_sprint_hold()
	dim_overlay.visible = false
	_set_shop_hud_hidden(true)
	_clothing_shop_modal.open_shop(_player)

# ===================== HANDLER PERINTAH ADMIN =====================

func _on_admin_command_requested(cmd: String, payload: Dictionary) -> void:
	if not GameManager.is_admin_session():
		_show_toast("Akses ditolak. Hanya Admin.")
		return
	match cmd:
		"HEAL_FULL":
			if _player != null:
				_player.heal_health(100.0)
				_player.add_armor(100.0)
				_player.refill_oxygen_full()
			_show_toast("[ADMIN] HP, Armor, & O2 dipulihkan 100%.")
		"REPAIR_REFUEL_NEAREST":
			var v := _find_nearest_vehicle(20.0)
			if v != null:
				v.repair_vehicle()
				v.refuel_full()
				_show_toast("[ADMIN] Kendaraan terdekat diperbaiki & BBM 100%!")
			else:
				_show_toast("[ADMIN] Tidak ada kendaraan dalam radius 20m.")
		"SET_WEATHER":
			if _env_ctrl != null:
				_env_ctrl.set_weather(int(payload.get("weather", 0)), true)
				_show_toast("[ADMIN] Cuaca manual diaktifkan (gunakan Sync Realtime untuk cuaca asli).")
		"SET_TIME":
			if _env_ctrl != null:
				_env_ctrl.set_time_hour(float(payload.get("hour", 9.5)), true)
				_show_toast("[ADMIN] Waktu manual diaktifkan (gunakan Sync Realtime untuk jam WIB asli).")
		"RESET_REALTIME":
			if _env_ctrl != null and _env_ctrl.has_method("set_realtime_mode"):
				_env_ctrl.call("set_realtime_mode", true)
				_show_toast("[ADMIN] Kembali ke jam WIB & cuaca asli Indonesia!")
			else:
				_show_toast("[ADMIN] Mode realtime belum tersedia di versi ini.")
		"TELEPORT_REGION":
			if _open_world != null:
				var label_r := _open_world.teleport_to_region(str(payload.get("region", "city")))
				_show_toast("[ADMIN] Teleport ke " + label_r)
		"TELEPORT_POS":
			var pos_v: Variant = payload.get("pos", Vector3.ZERO)
			var yaw_d: float = float(payload.get("yaw", 0.0))
			var lbl_p: String = str(payload.get("label", "Tujuan"))
			if _player != null and pos_v is Vector3:
				if _player.has_method("teleport_to"):
					_player.teleport_to(pos_v as Vector3, deg_to_rad(yaw_d))
				else:
					_player.global_position = pos_v as Vector3
				_show_toast("[ADMIN] Teleport ke " + lbl_p)

# ===================== HUD KARTU KTP / SIM & LOKET SIM POLRES =====================

func _sync_doc_hud_row_pos() -> void:
	if _hud_doc_row != null and clock_badge != null:
		clock_badge.position.y = minimap_box.position.y + minimap_box.size.y + 6.0
		_hud_doc_row.position = Vector2(clock_badge.position.x, clock_badge.position.y + clock_badge.size.y + 6.0)

func _refresh_doc_hud_buttons() -> void:
	if _hud_doc_row == null:
		return
	var show_sim := RoleplayManager.has_sim()
	if _btn_hud_ktp != null:
		_btn_hud_ktp.visible = false
	if _btn_hud_sim != null:
		_btn_hud_sim.visible = show_sim
	_hud_doc_row.visible = show_sim
	_sync_doc_hud_row_pos()

func _open_my_ktp_card() -> void:
	var data := RoleplayManager.build_ktp_card_data()
	if data.is_empty():
		_show_toast("Anda belum memiliki KTP. Buat KTP di Balaikota Nusantara!")
		return
	_close_overlays()
	dim_overlay.visible = true
	if _identity_card_hud != null:
		_bring_overlay_to_front(_identity_card_hud)
		_identity_card_hud.show_ktp(data)

func _open_my_sim_card() -> void:
	var data := RoleplayManager.build_sim_card_data()
	if data.is_empty():
		_show_toast("Anda belum memiliki SIM. Ajukan SIM di Kantor Polisi!")
		return
	_close_overlays()
	dim_overlay.visible = true
	if _identity_card_hud != null:
		_bring_overlay_to_front(_identity_card_hud)
		_identity_card_hud.show_sim(data)

func _open_shared_document_card(entry: Dictionary) -> void:
	var kind := str(entry.get("doc_kind", "ktp"))
	var vis := str(entry.get("visibility", "ALL"))
	var sender := str(entry.get("sender_name", "Warga"))
	var data: Dictionary = entry.get("doc_data", {}) as Dictionary
	if vis == "POLICE_ONLY" and not RoleplayManager.is_police_officer():
		_show_toast("Akses ditolak. SIM hanya dapat dilihat oleh Anggota Polisi!")
		return
	_close_overlays()
	dim_overlay.visible = true
	if _identity_card_hud != null:
		_bring_overlay_to_front(_identity_card_hud)
		if kind == "sim":
			_identity_card_hud.show_sim(data, sender)
		else:
			_identity_card_hud.show_ktp(data, sender)

func _on_identity_share_requested(doc_kind: String) -> void:
	if doc_kind == "ktp":
		var res := RoleplayManager.share_ktp_to_all()
		if bool(res["ok"]):
			_identity_card_hud.set_feedback("KTP Anda berhasil ditunjukkan kepada SEMUA warga!", true)
			_show_toast("KTP dibagikan kepada semua warga kota.")
		else:
			_identity_card_hud.set_feedback(str(res["error"]), false)
	elif doc_kind == "sim":
		var res := RoleplayManager.share_sim_to_police()
		if bool(res["ok"]):
			_identity_card_hud.set_feedback("SIM berhasil ditunjukkan KHUSUS kepada Anggota Polisi.", true)
			_show_toast("SIM hanya dibagikan kepada Anggota Polisi.")
		else:
			_identity_card_hud.set_feedback(str(res["error"]), false)

func _on_document_shared(doc_kind: String, doc_data: Dictionary, visibility: String, sender_name: String) -> void:
	if visibility == "POLICE_ONLY" and not RoleplayManager.is_police_officer():
		return
	if doc_kind == "ktp":
		chat_log.append_text("[color=#5ad2f5][e-KTP][/color] %s menunjukkan KTP (NIK: %s • %s) ke semua warga. [Tab STAT/KTP untuk lihat kartu]\n" % [
			sender_name,
			str(doc_data.get("nik", "-")),
			str(doc_data.get("job", "Warga Sipil")),
		])
		_show_toast("%s menunjukkan e-KTP kepada semua warga." % sender_name)
	else:
		chat_log.append_text("[color=#f6c445][SIM • KHUSUS POLISI][/color] %s menunjukkan %s (No: %s). [Tab STAT/KTP untuk lihat kartu]\n" % [
			sender_name,
			str(doc_data.get("sim_types", "SIM")),
			str(doc_data.get("sim_number", "-")),
		])
		_show_toast("%s memperlihatkan SIM kepada Anda (Polisi)." % sender_name)

func _open_sim_polisi_modal() -> void:
	_close_overlays()
	if _sim_polisi_modal == null:
		_build_sim_polisi_modal()
	if _sim_modal_feedback != null:
		_sim_modal_feedback.text = ""
	_refresh_sim_polisi_modal()
	dim_overlay.visible = true
	_bring_overlay_to_front(_sim_polisi_modal)
	_sim_polisi_modal.visible = true

func _build_sim_polisi_modal() -> void:
	_sim_polisi_modal = PanelContainer.new()
	_sim_polisi_modal.name = "SimPolisiModal"
	_sim_polisi_modal.visible = false
	_sim_polisi_modal.custom_minimum_size = Vector2(600, 460)
	_sim_polisi_modal.anchors_preset = Control.PRESET_CENTER
	_sim_polisi_modal.anchor_left = 0.5
	_sim_polisi_modal.anchor_top = 0.5
	_sim_polisi_modal.anchor_right = 0.5
	_sim_polisi_modal.anchor_bottom = 0.5
	_sim_polisi_modal.offset_left = -300.0
	_sim_polisi_modal.offset_top = -230.0
	_sim_polisi_modal.offset_right = 300.0
	_sim_polisi_modal.offset_bottom = 230.0
	_sim_polisi_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, Color(0.28, 0.72, 0.98), 18, 2))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_sim_polisi_modal.add_child(mv)

	var title := Label.new()
	title.text = "LOKET SIM SATLANTAS — KANTOR POLISI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	mv.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(scroll)
	TouchScrollHelper.attach(scroll, false)

	_sim_modal_content = VBoxContainer.new()
	_sim_modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sim_modal_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_sim_modal_content)

	_sim_modal_feedback = Label.new()
	_sim_modal_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sim_modal_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sim_modal_feedback.add_theme_font_size_override("font_size", 13)
	mv.add_child(_sim_modal_feedback)

	var close_btn := Button.new()
	close_btn.text = "TUTUP"
	UIThemeHelper.style_button(close_btn, false, true)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	mv.add_child(close_btn)
	add_child(_sim_polisi_modal)

func _refresh_sim_polisi_modal() -> void:
	if _sim_modal_content == null:
		return
	for c: Node in _sim_modal_content.get_children():
		c.queue_free()

	var p := GameManager.current_profile
	var is_pol := RoleplayManager.is_police_officer()

	# Bagian 1: Layanan SIM untuk Warga
	var sec1 := Label.new()
	sec1.text = "STATUS SIM ANDA"
	sec1.add_theme_font_size_override("font_size", 15)
	sec1.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
	_sim_modal_content.add_child(sec1)

	if p == null or not p.has_ktp:
		var warn := Label.new()
		warn.text = "Anda belum memiliki KTP. Wajib membuat KTP di Balaikota Nusantara sebelum mengajukan SIM."
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.add_theme_font_size_override("font_size", 13)
		warn.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		_sim_modal_content.add_child(warn)
	elif p.has_sim:
		var info := Label.new()
		info.text = "SIM Aktif: %s (%s)\nBerlaku s/d: %s • Penerbit: %s" % [p.sim_number, p.sim_types, p.sim_expires_at, p.sim_issued_by]
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size", 13)
		info.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_PRIMARY)
		_sim_modal_content.add_child(info)
		var btn_view_sim := Button.new()
		btn_view_sim.text = "LIHAT KARTU SIM SAYA"
		btn_view_sim.custom_minimum_size = Vector2(0, 42)
		UIThemeHelper.style_button(btn_view_sim, true)
		btn_view_sim.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_open_my_sim_card()
		)
		_sim_modal_content.add_child(btn_view_sim)
	else:
		var type_row := HBoxContainer.new()
		type_row.add_theme_constant_override("separation", 6)
		for idx: int in range(RoleplayManager.SIM_TYPES.size()):
			var lbl_t := RoleplayManager.SIM_TYPES[idx]
			var bt := Button.new()
			bt.text = lbl_t.split(" (")[0]
			bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bt.custom_minimum_size = Vector2(0, 38)
			UIThemeHelper.style_button(bt, idx == _sim_selected_type_idx)
			var cap_i := idx
			bt.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				_sim_selected_type_idx = cap_i
				_refresh_sim_polisi_modal()
			)
			type_row.add_child(bt)
		_sim_modal_content.add_child(type_row)

		var req_btn := Button.new()
		req_btn.text = "MENUNGGU PENERBITAN POLISI (%s)" % p.sim_pending_types if p.sim_pending else ("AJUKAN " + RoleplayManager.SIM_TYPES[_sim_selected_type_idx])
		req_btn.custom_minimum_size = Vector2(0, 44)
		req_btn.disabled = p.sim_pending
		UIThemeHelper.style_button(req_btn, not p.sim_pending)
		req_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			var r := RoleplayManager.request_sim(RoleplayManager.SIM_TYPES[_sim_selected_type_idx])
			_sim_modal_feedback.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD if bool(r["ok"]) else UIThemeHelper.COL_DANGER)
			_sim_modal_feedback.text = "Pengajuan SIM terkirim! Tunggu Anggota Polisi menerbitkan SIM di loket ini." if bool(r["ok"]) else str(r["error"])
			_refresh_sim_polisi_modal()
		)
		_sim_modal_content.add_child(req_btn)

	# Bagian 2: Panel Penerbitan SIM — STRICT hanya untuk Anggota Polisi!
	var sec2 := Label.new()
	sec2.text = "PANEL PENERBITAN SIM (KHUSUS ANGGOTA POLISI)"
	sec2.add_theme_font_size_override("font_size", 15)
	sec2.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	_sim_modal_content.add_child(sec2)

	if not is_pol:
		var lock_lbl := Label.new()
		lock_lbl.text = "Terkunci: Hanya Anggota Polisi yang dapat menerbitkan atau mencabut SIM warga."
		lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock_lbl.add_theme_font_size_override("font_size", 13)
		lock_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		_sim_modal_content.add_child(lock_lbl)
		return

	var records := GameManager.get_local_citizen_records()
	for rec: Dictionary in records:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CARD, UIThemeHelper.COL_BORDER, 10, 1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var uname := str(rec["username"])
		var cname := str(rec["character_name"])
		var has_k := bool(rec["has_ktp"])
		var has_s := bool(rec["has_sim"])
		var pend_s := bool(rec["sim_pending"])
		var pend_t := str(rec["sim_pending_types"])

		var nm := Label.new()
		nm.text = "%s (%s)%s" % [cname, uname, " [ANDA]" if bool(rec["is_current"]) else ""]
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_PRIMARY)
		info_v.add_child(nm)

		var st := Label.new()
		if not has_k:
			st.text = "Belum punya KTP (Tidak dapat diterbitkan SIM)"
			st.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		elif has_s:
			st.text = "SIM AKTIF: %s (%s)" % [str(rec["sim_number"]), str(rec["sim_types"])]
			st.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
		elif pend_s:
			st.text = "MENGAJUKAN: %s" % pend_t
			st.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
		else:
			st.text = "KTP Aktif • Belum punya SIM"
			st.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		st.add_theme_font_size_override("font_size", 12)
		info_v.add_child(st)
		row.add_child(info_v)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(132, 40)
		var captured_u := uname
		var issue_type := pend_t if (pend_s and not pend_t.is_empty()) else RoleplayManager.SIM_TYPES[_sim_selected_type_idx]
		if has_s:
			act_btn.text = "CABUT SIM"
			UIThemeHelper.style_button(act_btn, false, true)
			act_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				var rr := RoleplayManager.police_revoke_sim_for_username(captured_u)
				_sim_modal_feedback.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD if bool(rr["ok"]) else UIThemeHelper.COL_DANGER)
				_sim_modal_feedback.text = "SIM milik %s telah dicabut." % cname if bool(rr["ok"]) else str(rr["error"])
				_refresh_doc_hud_buttons()
				_refresh_sim_polisi_modal()
			)
		else:
			act_btn.text = "TERBITKAN SIM"
			act_btn.disabled = not has_k
			UIThemeHelper.style_button(act_btn, has_k)
			act_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				var ri := RoleplayManager.police_issue_sim_to_username(captured_u, issue_type)
				_sim_modal_feedback.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD if bool(ri["ok"]) else UIThemeHelper.COL_DANGER)
				_sim_modal_feedback.text = "SIM %s diterbitkan untuk %s!" % [str(ri.get("sim_number", "")), cname] if bool(ri["ok"]) else str(ri["error"])
				_refresh_doc_hud_buttons()
				_refresh_sim_polisi_modal()
			)
		row.add_child(act_btn)
		_sim_modal_content.add_child(card)

# ===================== TERMINAL BUS: PILIHAN RUTE & COUNTDOWN 30 DETIK =====================

func _build_bus_countdown_card() -> void:
	_bus_countdown_card = PanelContainer.new()
	_bus_countdown_card.name = "BusCountdownCard"
	_bus_countdown_card.visible = false
	_bus_countdown_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bus_countdown_card.anchors_preset = Control.PRESET_TOP_WIDE
	_bus_countdown_card.anchor_left = 0.5
	_bus_countdown_card.anchor_right = 0.5
	_bus_countdown_card.anchor_top = 0.0
	_bus_countdown_card.anchor_bottom = 0.0
	_bus_countdown_card.offset_left = -210.0
	_bus_countdown_card.offset_right = 210.0
	_bus_countdown_card.offset_top = 112.0
	_bus_countdown_card.offset_bottom = 222.0
	var sb := UIThemeHelper.make_panel_style(Color(0.04, 0.07, 0.12, 0.92), Color(0.98, 0.78, 0.16), 14, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_bus_countdown_card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bus_countdown_card.add_child(v)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bus_cd_title_lbl = Label.new()
	_bus_cd_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bus_cd_title_lbl.add_theme_font_size_override("font_size", 13)
	_bus_cd_title_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	top_row.add_child(_bus_cd_title_lbl)

	_bus_cd_timer_lbl = Label.new()
	_bus_cd_timer_lbl.add_theme_font_size_override("font_size", 16)
	_bus_cd_timer_lbl.add_theme_color_override("font_color", Color.WHITE)
	top_row.add_child(_bus_cd_timer_lbl)
	v.add_child(top_row)

	_bus_cd_stop_lbl = Label.new()
	_bus_cd_stop_lbl.add_theme_font_size_override("font_size", 14)
	_bus_cd_stop_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	v.add_child(_bus_cd_stop_lbl)

	_bus_cd_bar = ProgressBar.new()
	_bus_cd_bar.min_value = 0.0
	_bus_cd_bar.max_value = NusantaraMapData.BUS_STOP_DURATION_SEC
	_bus_cd_bar.value = NusantaraMapData.BUS_STOP_DURATION_SEC
	_bus_cd_bar.show_percentage = false
	_bus_cd_bar.custom_minimum_size = Vector2(0, 10)
	_bus_cd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_bus_cd_bar)

	_bus_cd_hint_lbl = Label.new()
	_bus_cd_hint_lbl.add_theme_font_size_override("font_size", 11)
	_bus_cd_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	_bus_cd_hint_lbl.text = "Keluar bus = gagal & bus kembali ke terminal"
	v.add_child(_bus_cd_hint_lbl)

	add_child(_bus_countdown_card)

func _on_bus_job_updated(state: Dictionary) -> void:
	if _bus_countdown_card == null:
		return
	if state.is_empty():
		_bus_countdown_card.visible = false
		return

	var status := str(state.get("status", ""))
	var r_short := str(state.get("short_name", "Rute Bus"))
	var r_col_v: Variant = state.get("color", Color(0.98, 0.78, 0.16))
	var r_col: Color = r_col_v as Color if r_col_v is Color else Color(0.98, 0.78, 0.16)
	var border_col := r_col

	if _sweeper_status_card != null:
		_sweeper_status_card.visible = false
	_bus_countdown_card.visible = true
	if status == "pending_pickup":
		var bay_n := int(state.get("bay", 1))
		_bus_cd_title_lbl.text = "%s • PENUGASAN BUS" % r_short.to_upper()
		_bus_cd_title_lbl.add_theme_color_override("font_color", r_col)
		_bus_cd_timer_lbl.text = "HALTE %d" % bay_n
		_bus_cd_stop_lbl.text = str(state.get("current_label", "Ambil bus di Parkiran Khusus"))
		_bus_cd_bar.visible = false
		_bus_cd_hint_lbl.text = "Naiki salah satu dari 3 bus yang parkir di Halte Terminal %d" % bay_n
		_bus_cd_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.95))
	else:
		var stop_idx := int(state.get("stop_index", 0)) + 1
		var total_s := int(state.get("total_stops", 7))
		var cd := float(state.get("countdown", NusantaraMapData.BUS_STOP_DURATION_SEC))
		var waiting := bool(state.get("waiting_at_stop", false))
		var warned := bool(state.get("left_zone_warning", false))
		var stop_lbl := str(state.get("current_label", "Halte Tujuan"))

		_bus_cd_title_lbl.text = "%s • HALTE %d/%d" % [r_short.to_upper(), stop_idx, total_s]
		_bus_cd_stop_lbl.text = stop_lbl
		_bus_cd_bar.visible = true
		_bus_cd_bar.value = clampf(cd, 0.0, NusantaraMapData.BUS_STOP_DURATION_SEC)
		_bus_cd_timer_lbl.text = "%02d dtk" % ceili(cd)

		if warned:
			border_col = UIThemeHelper.COL_DANGER
			_bus_cd_title_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
			_bus_cd_hint_lbl.text = "KEMBALI KE ZONA HALTE! Berhenti sampai hitungan selesai."
			_bus_cd_hint_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		elif waiting:
			border_col = UIThemeHelper.COL_EMERALD
			_bus_cd_title_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
			_bus_cd_hint_lbl.text = "BERHENTI DI HALTE — Tunggu penumpang naik/turun..."
			_bus_cd_hint_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
		else:
			_bus_cd_title_lbl.add_theme_color_override("font_color", r_col)
			_bus_cd_hint_lbl.text = "Berhenti 30 dtk di halte  •  Keluar bus = GAGAL & bus kembali"
			_bus_cd_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))

	var sb := UIThemeHelper.make_panel_style(Color(0.04, 0.07, 0.12, 0.92), border_col, 14, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_bus_countdown_card.add_theme_stylebox_override("panel", sb)

func _on_bus_job_failed(reason: String) -> void:
	if _bus_countdown_card != null:
		_bus_countdown_card.visible = false
	_show_toast("Side Job Bus Gagal!")
	_close_overlays()
	dim_overlay.visible = true
	info_title_lbl.text = "SIDE JOB BUS GAGAL"
	info_body_lbl.text = reason if not reason.is_empty() else "Anda keluar dari bus sebelum rute selesai. Bus telah dikembalikan ke terminal."
	_bring_overlay_to_front(info_popup)
	info_popup.visible = true

func _open_bus_terminal_modal() -> void:
	_close_overlays()
	if _bus_terminal_modal == null:
		_build_bus_terminal_modal()
	if _bus_modal_feedback != null:
		_bus_modal_feedback.text = ""
	_refresh_bus_terminal_modal()
	dim_overlay.visible = true
	_bring_overlay_to_front(_bus_terminal_modal)
	_bus_terminal_modal.visible = true

func _build_bus_terminal_modal() -> void:
	_bus_terminal_modal = PanelContainer.new()
	_bus_terminal_modal.name = "BusTerminalModal"
	_bus_terminal_modal.visible = false
	_bus_terminal_modal.custom_minimum_size = Vector2(620, 470)
	_bus_terminal_modal.anchors_preset = Control.PRESET_CENTER
	_bus_terminal_modal.anchor_left = 0.5
	_bus_terminal_modal.anchor_top = 0.5
	_bus_terminal_modal.anchor_right = 0.5
	_bus_terminal_modal.anchor_bottom = 0.5
	_bus_terminal_modal.offset_left = -310.0
	_bus_terminal_modal.offset_top = -235.0
	_bus_terminal_modal.offset_right = 310.0
	_bus_terminal_modal.offset_bottom = 235.0
	_bus_terminal_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, Color(0.98, 0.78, 0.16), 18, 2))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_bus_terminal_modal.add_child(mv)

	var title := Label.new()
	title.text = "TERMINAL BUS UTAMA NUSANTARA — PILIH RUTE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	mv.add_child(title)

	var sub := Label.new()
	sub.text = "Ambil bus di Parkiran Khusus Terminal (3 halte, 3 bus/halte). Setiap halte berhenti 30 dtk. Keluar bus = gagal!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94))
	mv.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(scroll)
	TouchScrollHelper.attach(scroll, false)

	_bus_modal_content = VBoxContainer.new()
	_bus_modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bus_modal_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_bus_modal_content)

	_bus_modal_feedback = Label.new()
	_bus_modal_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bus_modal_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bus_modal_feedback.add_theme_font_size_override("font_size", 13)
	mv.add_child(_bus_modal_feedback)

	var close_btn := Button.new()
	close_btn.text = "TUTUP"
	UIThemeHelper.style_button(close_btn, false, true)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	mv.add_child(close_btn)
	add_child(_bus_terminal_modal)

func _refresh_bus_terminal_modal() -> void:
	if _bus_modal_content == null:
		return
	for c: Node in _bus_modal_content.get_children():
		c.queue_free()

	var chk: Dictionary = RoleplayManager.can_take_job("bus")
	var can_take := bool(chk.get("ok", false))
	if not can_take:
		var warn := Label.new()
		warn.text = str(chk.get("error", "Belum dapat mengambil side job bus."))
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn.add_theme_font_size_override("font_size", 13)
		warn.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		_bus_modal_content.add_child(warn)

	for r_data: Dictionary in NusantaraMapData.BUS_ROUTES:
		var rid := str(r_data["id"])
		var bay_n := int(r_data["bay"])
		var r_col: Color = r_data["color"] as Color
		var stops_arr: Array = r_data["stops"] as Array
		var reward := int(r_data["reward"])

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CARD, r_col, 12, 2))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)

		var nm := Label.new()
		nm.text = "%s  (Halte Terminal %d)" % [str(r_data["name"]), bay_n]
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", r_col)
		info_v.add_child(nm)

		var stop_names: Array[String] = []
		for s_item: Variant in stops_arr:
			stop_names.append(str((s_item as Dictionary)["label"]).replace("Halte ", ""))
		var desc := Label.new()
		desc.text = "%d Halte + kembali ke Terminal %d  •  Upah: %s\nJalur: %s" % [stops_arr.size(), bay_n, GameManager.format_rupiah(reward), " → ".join(stop_names)]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		info_v.add_child(desc)
		row.add_child(info_v)

		var pick_btn := Button.new()
		pick_btn.text = "PILIH RUTE"
		pick_btn.custom_minimum_size = Vector2(118, 46)
		pick_btn.disabled = not can_take
		UIThemeHelper.style_button(pick_btn, can_take)
		var cap_rid := rid
		var cap_bay_pos: Vector3 = r_data["bay_center"] as Vector3
		var cap_bay := bay_n
		pick_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			var res: Dictionary = RoleplayManager.prepare_bus_route_pickup(cap_rid)
			if bool(res.get("ok", false)):
				_gps_active = true
				_gps_target = cap_bay_pos
				_gps_label = "Halte Terminal %d" % cap_bay
				_gps_poi_id = "terminal_bus"
				_close_overlays()
				_show_toast("Ambil salah satu bus di Parkiran Halte Terminal %d!" % cap_bay)
			else:
				_bus_modal_feedback.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
				_bus_modal_feedback.text = str(res.get("error", "Gagal memilih rute bus."))
		)
		row.add_child(pick_btn)
		_bus_modal_content.add_child(card)

# ===================== DEPO SWEEPER: PILIHAN RUTE (TANPA HALTE & TANPA TIMER) =====================

func _build_sweeper_status_card() -> void:
	_sweeper_status_card = PanelContainer.new()
	_sweeper_status_card.name = "SweeperStatusCard"
	_sweeper_status_card.visible = false
	_sweeper_status_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sweeper_status_card.anchors_preset = Control.PRESET_TOP_WIDE
	_sweeper_status_card.anchor_left = 0.5
	_sweeper_status_card.anchor_right = 0.5
	_sweeper_status_card.anchor_top = 0.0
	_sweeper_status_card.anchor_bottom = 0.0
	_sweeper_status_card.offset_left = -210.0
	_sweeper_status_card.offset_right = 210.0
	_sweeper_status_card.offset_top = 112.0
	_sweeper_status_card.offset_bottom = 214.0
	var sb := UIThemeHelper.make_panel_style(Color(0.04, 0.09, 0.08, 0.92), Color(0.14, 0.88, 0.56), 14, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_sweeper_status_card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sweeper_status_card.add_child(v)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sweeper_st_title_lbl = Label.new()
	_sweeper_st_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sweeper_st_title_lbl.add_theme_font_size_override("font_size", 13)
	_sweeper_st_title_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
	top_row.add_child(_sweeper_st_title_lbl)

	_sweeper_st_badge_lbl = Label.new()
	_sweeper_st_badge_lbl.add_theme_font_size_override("font_size", 14)
	_sweeper_st_badge_lbl.add_theme_color_override("font_color", Color.WHITE)
	top_row.add_child(_sweeper_st_badge_lbl)
	v.add_child(top_row)

	_sweeper_st_point_lbl = Label.new()
	_sweeper_st_point_lbl.add_theme_font_size_override("font_size", 14)
	_sweeper_st_point_lbl.add_theme_color_override("font_color", Color(0.95, 0.99, 0.97))
	v.add_child(_sweeper_st_point_lbl)

	_sweeper_st_bar = ProgressBar.new()
	_sweeper_st_bar.min_value = 0.0
	_sweeper_st_bar.max_value = 1.0
	_sweeper_st_bar.value = 0.0
	_sweeper_st_bar.show_percentage = false
	_sweeper_st_bar.custom_minimum_size = Vector2(0, 8)
	_sweeper_st_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_sweeper_st_bar)

	_sweeper_st_hint_lbl = Label.new()
	_sweeper_st_hint_lbl.add_theme_font_size_override("font_size", 11)
	_sweeper_st_hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.84))
	_sweeper_st_hint_lbl.text = "Langsung lewati titik jalan (tanpa tunggu) • Keluar = gagal"
	v.add_child(_sweeper_st_hint_lbl)

	add_child(_sweeper_status_card)

func _on_sweeper_job_updated(state: Dictionary) -> void:
	if _sweeper_status_card == null:
		return
	if state.is_empty():
		_sweeper_status_card.visible = false
		return

	var status := str(state.get("status", ""))
	var r_short := str(state.get("short_name", "Rute Sweeper"))
	var r_col_v: Variant = state.get("color", Color(0.14, 0.88, 0.56))
	var r_col: Color = r_col_v as Color if r_col_v is Color else Color(0.14, 0.88, 0.56)

	if _bus_countdown_card != null:
		_bus_countdown_card.visible = false
	_sweeper_status_card.visible = true
	if status == "pending_pickup":
		var bay_n := int(state.get("bay", 1))
		_sweeper_st_title_lbl.text = "%s • PENUGASAN SWEEPER" % r_short.to_upper()
		_sweeper_st_title_lbl.add_theme_color_override("font_color", r_col)
		_sweeper_st_badge_lbl.text = "JALUR %d" % bay_n
		_sweeper_st_point_lbl.text = str(state.get("current_label", "Ambil Sweeper di Parkiran Khusus"))
		_sweeper_st_bar.visible = false
		_sweeper_st_hint_lbl.text = "Naiki salah satu dari 3 kendaraan Sweeper di Parkiran Jalur %d" % bay_n
	else:
		var stop_idx := int(state.get("stop_index", 0))
		var total_s := maxi(1, int(state.get("total_stops", 7)))
		var point_lbl := str(state.get("current_label", "Titik Jalan"))
		_sweeper_st_title_lbl.text = "%s • TITIK %d/%d" % [r_short.to_upper(), stop_idx + 1, total_s]
		_sweeper_st_title_lbl.add_theme_color_override("font_color", r_col)
		_sweeper_st_badge_lbl.text = "SELESAI %d/%d" % [stop_idx, total_s]
		_sweeper_st_point_lbl.text = point_lbl
		_sweeper_st_bar.visible = true
		_sweeper_st_bar.max_value = float(total_s)
		_sweeper_st_bar.value = float(stop_idx)
		_sweeper_st_hint_lbl.text = "Langsung lewati titik jalan (tanpa halte/timer) • Keluar = GAGAL"

	var sb := UIThemeHelper.make_panel_style(Color(0.04, 0.09, 0.08, 0.92), r_col, 14, 2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_sweeper_status_card.add_theme_stylebox_override("panel", sb)

func _on_sweeper_job_failed(reason: String) -> void:
	if _sweeper_status_card != null:
		_sweeper_status_card.visible = false
	_show_toast("Side Job Sweeper Gagal!")
	_close_overlays()
	dim_overlay.visible = true
	info_title_lbl.text = "SIDE JOB SWEEPER GAGAL"
	info_body_lbl.text = reason if not reason.is_empty() else "Anda keluar dari kendaraan Sweeper sebelum rute selesai. Kendaraan telah dikembalikan ke depo."
	_bring_overlay_to_front(info_popup)
	info_popup.visible = true

func _open_sweeper_depot_modal() -> void:
	_close_overlays()
	if _sweeper_depot_modal == null:
		_build_sweeper_depot_modal()
	if _sweeper_modal_feedback != null:
		_sweeper_modal_feedback.text = ""
	_refresh_sweeper_depot_modal()
	dim_overlay.visible = true
	_bring_overlay_to_front(_sweeper_depot_modal)
	_sweeper_depot_modal.visible = true

func _build_sweeper_depot_modal() -> void:
	_sweeper_depot_modal = PanelContainer.new()
	_sweeper_depot_modal.name = "SweeperDepotModal"
	_sweeper_depot_modal.visible = false
	_sweeper_depot_modal.custom_minimum_size = Vector2(620, 470)
	_sweeper_depot_modal.anchors_preset = Control.PRESET_CENTER
	_sweeper_depot_modal.anchor_left = 0.5
	_sweeper_depot_modal.anchor_top = 0.5
	_sweeper_depot_modal.anchor_right = 0.5
	_sweeper_depot_modal.anchor_bottom = 0.5
	_sweeper_depot_modal.offset_left = -310.0
	_sweeper_depot_modal.offset_top = -235.0
	_sweeper_depot_modal.offset_right = 310.0
	_sweeper_depot_modal.offset_bottom = 235.0
	_sweeper_depot_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, Color(0.14, 0.88, 0.56), 18, 2))

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_sweeper_depot_modal.add_child(mv)

	var title := Label.new()
	title.text = "DEPO SWEEPER UTAMA NUSANTARA — PILIH RUTE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
	mv.add_child(title)

	var sub := Label.new()
	sub.text = "Ambil kendaraan di Parkiran Khusus Sweeper (3 jalur, 3 unit/jalur). Tanpa halte & tanpa hitung mundur — keluar kendaraan = gagal!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.80, 0.90, 0.86))
	mv.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(scroll)
	TouchScrollHelper.attach(scroll, false)

	_sweeper_modal_content = VBoxContainer.new()
	_sweeper_modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sweeper_modal_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_sweeper_modal_content)

	_sweeper_modal_feedback = Label.new()
	_sweeper_modal_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sweeper_modal_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sweeper_modal_feedback.add_theme_font_size_override("font_size", 13)
	mv.add_child(_sweeper_modal_feedback)

	var close_btn := Button.new()
	close_btn.text = "TUTUP"
	UIThemeHelper.style_button(close_btn, false, true)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	mv.add_child(close_btn)
	add_child(_sweeper_depot_modal)

func _refresh_sweeper_depot_modal() -> void:
	if _sweeper_modal_content == null:
		return
	for c: Node in _sweeper_modal_content.get_children():
		c.queue_free()

	var chk: Dictionary = RoleplayManager.can_take_job("sweeper")
	var can_take := bool(chk.get("ok", false))
	if not can_take:
		var warn := Label.new()
		warn.text = str(chk.get("error", "Belum dapat mengambil side job sweeper."))
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		warn.add_theme_font_size_override("font_size", 13)
		warn.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		_sweeper_modal_content.add_child(warn)

	for r_data: Dictionary in NusantaraMapData.SWEEPER_ROUTES:
		var rid := str(r_data["id"])
		var bay_n := int(r_data["bay"])
		var r_col: Color = r_data["color"] as Color
		var stops_arr: Array = r_data["stops"] as Array
		var reward := int(r_data["reward"])

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CARD, r_col, 12, 2))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)

		var nm := Label.new()
		nm.text = "%s  (Jalur Parkir %d)" % [str(r_data["name"]), bay_n]
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", r_col)
		info_v.add_child(nm)

		var stop_names: Array[String] = []
		for s_item: Variant in stops_arr:
			stop_names.append(str((s_item as Dictionary)["label"]).replace("Jl. ", ""))
		var desc := Label.new()
		desc.text = "%d Titik Jalan + kembali ke Depo %d  •  Upah: %s\nJalur: %s" % [stops_arr.size(), bay_n, GameManager.format_rupiah(reward), " → ".join(stop_names)]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		info_v.add_child(desc)
		row.add_child(info_v)

		var pick_btn := Button.new()
		pick_btn.text = "PILIH RUTE"
		pick_btn.custom_minimum_size = Vector2(118, 46)
		pick_btn.disabled = not can_take
		UIThemeHelper.style_button(pick_btn, can_take)
		var cap_rid := rid
		var cap_bay_pos: Vector3 = r_data["bay_center"] as Vector3
		var cap_bay := bay_n
		pick_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			var res: Dictionary = RoleplayManager.prepare_sweeper_route_pickup(cap_rid)
			if bool(res.get("ok", false)):
				_gps_active = true
				_gps_target = cap_bay_pos
				_gps_label = "Parkiran Sweeper %d" % cap_bay
				_gps_poi_id = "depo_sweeper"
				_close_overlays()
				_show_toast("Ambil salah satu Sweeper di Parkiran Jalur %d!" % cap_bay)
			else:
				_sweeper_modal_feedback.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
				_sweeper_modal_feedback.text = str(res.get("error", "Gagal memilih rute sweeper."))
		)
		row.add_child(pick_btn)
		_sweeper_modal_content.add_child(card)

# ==============================================================================
# HUD ATAS MODERN (KOMPAS GPS, INFO KANAN ATAS, TOMBOL FLOATING & MENU MAPS)
# ==============================================================================

func _make_outlined_label(txt: String, font_sz: int, col: Color, align_h: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = align_h
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.94))
	lbl.add_theme_constant_override("outline_size", 5)
	return lbl

func _make_stat_row(text_val: String, text_col: Color, icon_glyph: String, icon_col: Color, text_font_sz: int = 21) -> Array:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := _make_outlined_label(text_val, text_font_sz, text_col, HORIZONTAL_ALIGNMENT_RIGHT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(30, 30)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(icon_col.r, icon_col.g, icon_col.b, 0.28)
	bsb.border_color = icon_col
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(7)
	badge.add_theme_stylebox_override("panel", bsb)
	var ic := Label.new()
	ic.text = icon_glyph
	ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ic.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ic.add_theme_font_size_override("font_size", 17)
	ic.add_theme_color_override("font_color", icon_col)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(ic)
	row.add_child(badge)
	return [row, lbl]

func _setup_modern_top_hud() -> void:
	# 0. Tombol transparan di atas MinimapControl (bukan langsung di PanelContainer agar anchor full-rect aktif 100%)
	if minimap_box != null and _minimap_tap_btn == null:
		minimap_box.mouse_filter = Control.MOUSE_FILTER_STOP
		var tap_parent: Control = minimap_box.get_node_or_null("Margin/VBox/MinimapControl") as Control
		if tap_parent == null:
			tap_parent = minimap_box
		_minimap_tap_btn = Button.new()
		_minimap_tap_btn.name = "MinimapTapOverlay"
		_minimap_tap_btn.flat = true
		_minimap_tap_btn.focus_mode = Control.FOCUS_NONE
		_minimap_tap_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_minimap_tap_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var empty_sb := StyleBoxEmpty.new()
		_minimap_tap_btn.add_theme_stylebox_override("normal", empty_sb)
		_minimap_tap_btn.add_theme_stylebox_override("hover", empty_sb)
		_minimap_tap_btn.add_theme_stylebox_override("pressed", empty_sb)
		_minimap_tap_btn.add_theme_stylebox_override("focus", empty_sb)
		_minimap_tap_btn.add_theme_stylebox_override("disabled", empty_sb)
		tap_parent.add_child(_minimap_tap_btn)
		MultiTouchButtonHelper.attach(_minimap_tap_btn)
		_minimap_tap_btn.pressed.connect(_request_open_map_hub)

	# 1. Lepaskan tombol Pesan (Chat) & Inventory dari TopBar menjadi tombol floating mandiri
	# Pastikan diletakkan di BAWAH DimOverlay agar tidak menutupi layar Pengaturan/Peta/Inventory!
	var under_idx := dim_overlay.get_index() if dim_overlay != null else -1
	if btn_chat != null:
		if btn_chat.get_parent() != self:
			btn_chat.get_parent().remove_child(btn_chat)
			add_child(btn_chat)
		if under_idx >= 0:
			move_child(btn_chat, clampi(dim_overlay.get_index(), 0, get_child_count() - 1))
		btn_chat.anchor_left = 0.0
		btn_chat.anchor_top = 0.0
		btn_chat.anchor_right = 0.0
		btn_chat.anchor_bottom = 0.0
		btn_chat.offset_left = 18.0
		btn_chat.offset_top = 248.0
		btn_chat.offset_right = 82.0
		btn_chat.offset_bottom = 312.0
		btn_chat.custom_minimum_size = Vector2(64, 64)
		btn_chat.visible = true
		btn_chat.tooltip_text = "Pesan / Chat RP"
	if btn_inventory != null:
		if btn_inventory.get_parent() != self:
			btn_inventory.get_parent().remove_child(btn_inventory)
			add_child(btn_inventory)
		if under_idx >= 0:
			move_child(btn_inventory, clampi(dim_overlay.get_index(), 0, get_child_count() - 1))
		btn_inventory.anchor_left = 0.0
		btn_inventory.anchor_top = 0.0
		btn_inventory.anchor_right = 0.0
		btn_inventory.anchor_bottom = 0.0
		btn_inventory.offset_left = 92.0
		btn_inventory.offset_top = 248.0
		btn_inventory.offset_right = 146.0
		btn_inventory.offset_bottom = 302.0
		btn_inventory.custom_minimum_size = Vector2(54, 54)
		btn_inventory.visible = true
		btn_inventory.tooltip_text = "Inventory"

	# 1b. Lepaskan indikator FPS dari TopBar (yang disembunyikan) ke badge floating mandiri
	if fps_lbl != null and _fps_badge_panel == null:
		_fps_badge_panel = PanelContainer.new()
		_fps_badge_panel.name = "FpsBadgeFloating"
		_fps_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fps_sb := StyleBoxFlat.new()
		fps_sb.bg_color = Color(0.05, 0.08, 0.12, 0.76)
		fps_sb.border_color = Color(1.0, 1.0, 1.0, 0.22)
		fps_sb.set_border_width_all(1)
		fps_sb.set_corner_radius_all(8)
		fps_sb.content_margin_left = 10
		fps_sb.content_margin_right = 10
		fps_sb.content_margin_top = 4
		fps_sb.content_margin_bottom = 4
		_fps_badge_panel.add_theme_stylebox_override("panel", fps_sb)
		_fps_badge_panel.anchor_left = 0.0
		_fps_badge_panel.anchor_top = 0.0
		_fps_badge_panel.anchor_right = 0.0
		_fps_badge_panel.anchor_bottom = 0.0
		_fps_badge_panel.offset_left = 158.0
		_fps_badge_panel.offset_top = 256.0
		_fps_badge_panel.offset_right = 258.0
		_fps_badge_panel.offset_bottom = 294.0
		add_child(_fps_badge_panel)
		if under_idx >= 0:
			move_child(_fps_badge_panel, clampi(dim_overlay.get_index(), 0, get_child_count() - 1))
		if fps_lbl.get_parent() != null:
			fps_lbl.get_parent().remove_child(fps_lbl)
		fps_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fps_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fps_lbl.add_theme_font_size_override("font_size", 17)
		fps_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		fps_lbl.add_theme_constant_override("outline_size", 2)
		_fps_badge_panel.add_child(fps_lbl)
		_refresh_fps_badge(true)

	# 2. Kompas GPS horizontal di tengah atas (diperbesar agar jelas & mudah dibaca)
	if _compass_bar == null:
		_compass_bar = Control.new()
		_compass_bar.name = "CompassBar"
		_compass_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_compass_bar.anchor_left = 0.5
		_compass_bar.anchor_right = 0.5
		_compass_bar.anchor_top = 0.0
		_compass_bar.anchor_bottom = 0.0
		_compass_bar.offset_left = -300.0
		_compass_bar.offset_right = 300.0
		_compass_bar.offset_top = 10.0
		_compass_bar.offset_bottom = 94.0
		_compass_bar.draw.connect(_on_compass_draw)
		add_child(_compass_bar)
		if under_idx >= 0:
			move_child(_compass_bar, clampi(dim_overlay.get_index(), 0, get_child_count() - 1))

	# 3. Klaster Info Pojok Kanan Atas (diperbesar secara keseluruhan)
	if _top_right_hud == null:
		_top_right_hud = VBoxContainer.new()
		_top_right_hud.name = "TopRightHud"
		_top_right_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top_right_hud.anchor_left = 1.0
		_top_right_hud.anchor_right = 1.0
		_top_right_hud.anchor_top = 0.0
		_top_right_hud.anchor_bottom = 0.0
		_top_right_hud.offset_left = -460.0
		_top_right_hud.offset_right = -16.0
		_top_right_hud.offset_top = 12.0
		_top_right_hud.offset_bottom = 368.0
		_top_right_hud.add_theme_constant_override("separation", 6)

		var row_top := HBoxContainer.new()
		row_top.alignment = BoxContainer.ALIGNMENT_END
		row_top.add_theme_constant_override("separation", 10)
		row_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top_right_hud.add_child(row_top)

		_tr_status_lbl = _make_outlined_label("MEMERIKSA...", 16, Color(0.98, 0.78, 0.24, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
		row_top.add_child(_tr_status_lbl)

		_tr_signal_ctrl = Control.new()
		_tr_signal_ctrl.custom_minimum_size = Vector2(34, 22)
		_tr_signal_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_tr_signal_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tr_signal_ctrl.draw.connect(_on_signal_bars_draw)
		row_top.add_child(_tr_signal_ctrl)

		_tr_ping_lbl = _make_outlined_label("--ms", 17, Color(0.32, 0.96, 0.62, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
		row_top.add_child(_tr_ping_lbl)

		var id_circle := PanelContainer.new()
		id_circle.custom_minimum_size = Vector2(62, 48)
		id_circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var id_sb := StyleBoxFlat.new()
		id_sb.bg_color = Color(0.05, 0.22, 0.14, 0.92)
		id_sb.border_color = Color(0.18, 0.94, 0.56, 1.0)
		id_sb.set_border_width_all(3)
		id_sb.set_corner_radius_all(999)
		id_sb.content_margin_left = 10
		id_sb.content_margin_right = 10
		id_sb.content_margin_top = 3
		id_sb.content_margin_bottom = 3
		id_circle.add_theme_stylebox_override("panel", id_sb)
		_tr_id_lbl = _make_outlined_label("100", 22, Color(0.96, 1.0, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
		id_circle.add_child(_tr_id_lbl)
		row_top.add_child(id_circle)

		var brand_badge := PanelContainer.new()
		brand_badge.custom_minimum_size = Vector2(54, 36)
		brand_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		brand_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var br_sb := StyleBoxFlat.new()
		br_sb.bg_color = Color(0.10, 0.10, 0.14, 0.90)
		br_sb.border_color = Color(0.96, 0.68, 0.18, 0.95)
		br_sb.set_border_width_all(2)
		br_sb.set_corner_radius_all(8)
		brand_badge.add_theme_stylebox_override("panel", br_sb)
		var br_lbl := _make_outlined_label("NL", 16, UIThemeHelper.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		brand_badge.add_child(br_lbl)
		row_top.add_child(brand_badge)

		var r_dt := _make_stat_row("01/01/2027 • 12:00 WIB", Color(0.96, 0.98, 1.0, 1.0), "◷", Color(0.96, 0.30, 0.32), 20)
		_top_right_hud.add_child(r_dt[0])
		_tr_datetime_lbl = r_dt[1] as Label

		var r_wt := _make_stat_row("SIANG • CERAH", Color(0.98, 0.88, 0.46, 1.0), "☀", Color(0.98, 0.72, 0.22), 19)
		_top_right_hud.add_child(r_wt[0])
		_tr_weather_lbl = r_wt[1] as Label

		var r_pl := _make_stat_row("1/128 Players", Color(0.96, 0.98, 1.0, 1.0), "●", Color(0.96, 0.30, 0.32), 21)
		_top_right_hud.add_child(r_pl[0])
		_tr_players_lbl = r_pl[1] as Label

		var r_cash := _make_stat_row("Rp 0", Color(0.96, 0.99, 0.97, 1.0), "$", Color(0.24, 0.94, 0.62), 22)
		_top_right_hud.add_child(r_cash[0])
		_tr_cash_lbl = r_cash[1] as Label

		var r_bank := _make_stat_row("Rp 0", Color(0.76, 0.92, 1.0, 1.0), "B", Color(0.26, 0.72, 0.98), 20)
		_top_right_hud.add_child(r_bank[0])
		_tr_bank_lbl = r_bank[1] as Label

		var r_dirty := _make_stat_row("Rp 0", Color(1.0, 0.28, 0.28, 1.0), "!", Color(0.98, 0.22, 0.24), 21)
		_top_right_hud.add_child(r_dirty[0])
		_tr_dirty_lbl = r_dirty[1] as Label

		var r_job := _make_stat_row("Warga Baru", Color(0.98, 0.86, 0.44, 1.0), "■", Color(0.98, 0.68, 0.16), 21)
		_top_right_hud.add_child(r_job[0])
		_tr_job_lbl = r_job[1] as Label

		var r_fam := _make_stat_row("Non-Family", Color(0.92, 0.94, 0.98, 1.0), "♦", Color(0.96, 0.30, 0.32), 21)
		_top_right_hud.add_child(r_fam[0])
		_tr_family_lbl = r_fam[1] as Label

		add_child(_top_right_hud)
		if under_idx >= 0:
			move_child(_top_right_hud, clampi(dim_overlay.get_index(), 0, get_child_count() - 1))

func _on_compass_draw() -> void:
	if _compass_bar == null:
		return
	var w := _compass_bar.size.x
	var cx := w * 0.5
	var deg_f := fposmod(rad_to_deg(_compass_yaw_rad), 360.0)
	var heading_deg := fposmod(360.0 - deg_f, 360.0)
	var px_per_deg := 3.4
	var span_deg := 82.0
	var font := ThemeDB.fallback_font
	var font_sz := 19

	_compass_bar.draw_rect(Rect2(12, 6, w - 24, 38), Color(0.03, 0.05, 0.08, 0.48))
	var cardinals: Dictionary = {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	var start_d := floori((heading_deg - span_deg) / 15.0) * 15
	var end_d := ceili((heading_deg + span_deg) / 15.0) * 15
	for d: int in range(start_d, end_d + 1, 15):
		var diff := float(d) - heading_deg
		var x := cx + diff * px_per_deg
		if x < 24.0 or x > w - 24.0:
			continue
		var norm_d := posmod(d, 360)
		var alpha := clampf(1.0 - absf(diff) / span_deg, 0.0, 1.0)
		var is_major := cardinals.has(norm_d)
		if is_major:
			var label_txt: String = str(cardinals[norm_d])
			var t_col := Color(0.98, 0.98, 1.0, alpha * 0.98)
			if norm_d == 0:
				t_col = Color(1.0, 0.42, 0.40, alpha)
			var tw := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
			_compass_bar.draw_string(font, Vector2(x - tw * 0.5, 31), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, t_col)
		else:
			_compass_bar.draw_line(Vector2(x, 26), Vector2(x, 39), Color(0.92, 0.95, 1.0, alpha * 0.62), 2.2)

	if _gps_active and _player != null:
		var gp := _gps_target - _player.global_position
		if Vector2(gp.x, gp.z).length_squared() > 4.0:
			var gps_bearing := fposmod(rad_to_deg(atan2(gp.x, -gp.z)), 360.0)
			var g_diff := wrapf(gps_bearing - heading_deg, -180.0, 180.0)
			var gx := clampf(cx + g_diff * px_per_deg, 26.0, w - 26.0)
			var pts_out := PackedVector2Array([Vector2(gx, 0), Vector2(gx + 10, 10), Vector2(gx, 20), Vector2(gx - 10, 10)])
			_compass_bar.draw_colored_polygon(pts_out, Color(0.02, 0.08, 0.06, 0.88))
			var pts := PackedVector2Array([Vector2(gx, 2), Vector2(gx + 8, 10), Vector2(gx, 18), Vector2(gx - 8, 10)])
			_compass_bar.draw_colored_polygon(pts, Color(0.24, 0.96, 0.62, 1.0))

	_compass_bar.draw_line(Vector2(cx, 36), Vector2(cx, 49), Color(1.0, 1.0, 1.0, 1.0), 3.5)
	var pill_rect := Rect2(cx - 42, 49, 84, 30)
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.05, 0.07, 0.11, 0.90)
	pill_sb.border_color = Color(1.0, 1.0, 1.0, 0.34)
	pill_sb.set_border_width_all(2)
	pill_sb.set_corner_radius_all(8)
	_compass_bar.draw_style_box(pill_sb, pill_rect)
	var deg_txt := "%d°" % posmod(roundi(heading_deg), 360)
	var dtw := font.get_string_size(deg_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_compass_bar.draw_string(font, Vector2(cx - dtw * 0.5, 70), deg_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.98, 0.99, 1.0, 1.0))

func _on_signal_bars_draw() -> void:
	if _tr_signal_ctrl == null:
		return
	var ping_ms: int = _safe_get_ping_ms()
	var is_on := _safe_is_internet_online() or ping_ms > 0
	var active_bars := 0
	var bar_col := Color(0.64, 0.70, 0.80, 0.9)
	if is_on:
		if ping_ms <= 0:
			active_bars = 2
			bar_col = Color(0.98, 0.78, 0.24, 1.0)
		elif ping_ms <= 80:
			active_bars = 4
			bar_col = Color(0.20, 0.92, 0.56, 1.0)
		elif ping_ms <= 160:
			active_bars = 3
			bar_col = Color(0.98, 0.74, 0.18, 1.0)
		elif ping_ms <= 260:
			active_bars = 2
			bar_col = Color(0.98, 0.52, 0.18, 1.0)
		else:
			active_bars = 1
			bar_col = Color(0.96, 0.30, 0.32, 1.0)
	for i: int in range(4):
		var bh := 6.0 + float(i) * 4.5
		var bx := float(i) * 8.5
		var by := 20.0 - bh
		var c := bar_col if i < active_bars else Color(0.32, 0.36, 0.44, 0.55)
		_tr_signal_ctrl.draw_rect(Rect2(bx, by, 5.5, bh), c)

func _on_top_hud_network_changed() -> void:
	_refresh_top_right_hud(true)

func _refresh_top_right_hud(force_all: bool) -> void:
	if _top_right_hud == null:
		return
	var ping_ms := _safe_get_ping_ms()
	var is_net_on := _safe_is_internet_online() or ping_ms > 0
	var is_mp_on := _safe_is_mp_online()
	if _tr_status_lbl != null:
		if is_mp_on:
			_tr_status_lbl.text = "MP ONLINE"
			_tr_status_lbl.add_theme_color_override("font_color", Color(0.24, 0.96, 0.62, 1.0))
		elif is_net_on:
			_tr_status_lbl.text = "NET OK • MP OFF"
			_tr_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.24, 1.0))
		else:
			_tr_status_lbl.text = "OFFLINE"
			_tr_status_lbl.add_theme_color_override("font_color", Color(0.96, 0.32, 0.32, 1.0))

	if force_all or ping_ms != _tr_last_ping:
		_tr_last_ping = ping_ms
		if _tr_ping_lbl != null:
			_tr_ping_lbl.text = "--ms" if ping_ms <= 0 else "%dms" % ping_ms
			var pcol := Color(0.64, 0.70, 0.80, 1.0) if ping_ms <= 0 else (Color(0.22, 0.94, 0.58, 1.0) if ping_ms <= 80 else (Color(0.98, 0.74, 0.18, 1.0) if ping_ms <= 160 else Color(0.96, 0.34, 0.34, 1.0)))
			_tr_ping_lbl.add_theme_color_override("font_color", pcol)
		if _tr_signal_ctrl != null:
			_tr_signal_ctrl.queue_redraw()

	var dt := _get_indonesia_dt_safe()
	var wshort := ["MIN", "SEN", "SEL", "RAB", "KAM", "JUM", "SAB"]
	var wd_s: String = str(wshort[posmod(int(dt.get("weekday", 1)), wshort.size())])
	var hh_show: int = int(dt.get("hour", 12))
	var mm_show: int = int(dt.get("minute", 0))
	if _env_ctrl != null and _env_ctrl.has_method("is_manual_override_active") and bool(_env_ctrl.call("is_manual_override_active")):
		var ov_total := floori(_env_ctrl.current_hour * 60.0)
		hh_show = posmod(ov_total / 60, 24)
		mm_show = posmod(ov_total, 60)
	var clock_key := "%s, %02d/%02d/%04d • %02d:%02d WIB" % [wd_s, int(dt.get("day", 1)), int(dt.get("month", 1)), int(dt.get("year", 2027)), hh_show, mm_show]
	if force_all or clock_key != _tr_last_clock_key:
		_tr_last_clock_key = clock_key
		if _tr_datetime_lbl != null:
			_tr_datetime_lbl.text = clock_key

	if _tr_weather_lbl != null:
		var stage_txt: String = _env_ctrl.get_time_stage_label() if _env_ctrl != null else "Siang"
		var w_lbl: String = _env_ctrl.get_weather_label() if _env_ctrl != null else "Cerah"
		var w_sum: String = _get_weather_summary_safe(w_lbl)
		var wt_key := "%s • %s" % [stage_txt.to_upper(), w_sum]
		if force_all or wt_key != _tr_last_weather_key:
			_tr_last_weather_key = wt_key
			_tr_weather_lbl.text = wt_key
			var wt_col := Color(0.98, 0.88, 0.46, 1.0)
			if stage_txt == "Malam":
				wt_col = Color(0.62, 0.80, 1.0, 1.0)
			elif stage_txt == "Sore" or stage_txt == "Senja" or stage_txt == "Fajar":
				wt_col = Color(1.0, 0.68, 0.42, 1.0)
			if w_lbl.contains("Hujan") or w_lbl.contains("Badai") or w_lbl.contains("Gerimis"):
				wt_col = Color(0.56, 0.84, 1.0, 1.0)
			_tr_weather_lbl.add_theme_color_override("font_color", wt_col)

	var local_id := _safe_get_local_player_id()
	if force_all or local_id != _tr_last_id:
		_tr_last_id = local_id
		if _tr_id_lbl != null:
			_tr_id_lbl.text = "%d" % local_id

	var players_key := "%d/%d Players" % [_safe_get_online_player_count(), _safe_get_max_players()]
	if force_all or players_key != _tr_last_players_key:
		_tr_last_players_key = players_key
		if _tr_players_lbl != null:
			_tr_players_lbl.text = players_key

	var has_prof := (GameManager != null and GameManager.current_profile != null)
	var cash_val: int = maxi(0, GameManager.current_profile.cash) if has_prof else 0
	var bank_val: int = maxi(0, GameManager.current_profile.bank_balance) if has_prof else 0
	var dirty_val: int = maxi(0, _safe_get_dirty_money()) if has_prof else 0
	var job_val: String = GameManager.current_profile.job_title if has_prof else "Warga Baru"
	var fam_val: String = _safe_get_family_name() if has_prof else "Non-Family"
	var prof_changed := (has_prof != _tr_last_has_profile)
	_tr_last_has_profile = has_prof

	if force_all or prof_changed or cash_val != _tr_last_cash:
		_tr_last_cash = cash_val
		if _tr_cash_lbl != null:
			_tr_cash_lbl.text = GameManager.format_rupiah(cash_val)
	if force_all or prof_changed or bank_val != _tr_last_bank:
		_tr_last_bank = bank_val
		if _tr_bank_lbl != null:
			_tr_bank_lbl.text = GameManager.format_rupiah(bank_val)
	if force_all or prof_changed or dirty_val != _tr_last_dirty:
		_tr_last_dirty = dirty_val
		if _tr_dirty_lbl != null:
			_tr_dirty_lbl.text = GameManager.format_rupiah(dirty_val)
	if force_all or prof_changed or job_val != _tr_last_job:
		_tr_last_job = job_val
		if _tr_job_lbl != null:
			_tr_job_lbl.text = job_val
	if force_all or prof_changed or fam_val != _tr_last_family:
		_tr_last_family = fam_val
		if _tr_family_lbl != null:
			_tr_family_lbl.text = fam_val

# ==============================================================================
# HUB MENU MAPS (BUKA PETA / ROLEPLAY / PENGATURAN / LOGOUT)
# ==============================================================================

func _build_map_hub_modal() -> void:
	if _map_hub_modal != null:
		return
	_map_hub_modal = PanelContainer.new()
	_map_hub_modal.name = "MapHubModal"
	_map_hub_modal.visible = false
	_map_hub_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_hub_modal.custom_minimum_size = Vector2(420, 390)
	_map_hub_modal.anchor_left = 0.5
	_map_hub_modal.anchor_top = 0.5
	_map_hub_modal.anchor_right = 0.5
	_map_hub_modal.anchor_bottom = 0.5
	_map_hub_modal.offset_left = -210.0
	_map_hub_modal.offset_top = -195.0
	_map_hub_modal.offset_right = 210.0
	_map_hub_modal.offset_bottom = 195.0
	_map_hub_modal.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	add_child(_map_hub_modal)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	_map_hub_modal.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	var title := Label.new()
	title.text = "MENU PETA & PENGATURAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	v.add_child(title)

	_map_hub_sub_lbl = Label.new()
	_map_hub_sub_lbl.text = "ID: 100 • Pilih menu yang ingin dibuka"
	_map_hub_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_hub_sub_lbl.add_theme_font_size_override("font_size", 13)
	_map_hub_sub_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	v.add_child(_map_hub_sub_lbl)

	var b_open_map := Button.new()
	b_open_map.text = "BUKA PETA / GPS"
	b_open_map.custom_minimum_size = Vector2(0, 50)
	UIThemeHelper.style_button(b_open_map, true)
	b_open_map.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
		if _player != null:
			_player.set_move_input(Vector2.ZERO)
		_sync_world_map_state()
		_bring_overlay_to_front(world_map_overlay)
		world_map_overlay.open_map()
	)
	v.add_child(b_open_map)

	var b_rp := Button.new()
	b_rp.text = "MENU ROLEPLAY"
	b_rp.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(b_rp, false)
	b_rp.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
		dim_overlay.visible = true
		_bring_overlay_to_front(roleplay_panel)
		roleplay_panel.open_panel(0)
	)
	v.add_child(b_rp)

	var b_settings := Button.new()
	b_settings.text = "PENGATURAN (GRAFIS & KONTROL)"
	b_settings.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(b_settings, false)
	b_settings.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_map_hub_modal.visible = false
		dim_overlay.visible = true
		_bring_overlay_to_front(settings_panel)
		settings_panel.open_panel()
	)
	v.add_child(b_settings)

	var b_logout := Button.new()
	b_logout.text = "KELUAR / LOGOUT"
	b_logout.custom_minimum_size = Vector2(0, 48)
	UIThemeHelper.style_button(b_logout, false, true)
	b_logout.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_save_logout_checkpoint()
		if _env_ctrl != null:
			_env_ctrl.save_world_time()
		NetworkManager.disconnect_session()
		GameManager.load_scene_async(GameManager.MAIN_MENU_SCENE_PATH, "Kembali ke Lobi 3D Nusantara...")
	)
	v.add_child(b_logout)

	var b_close := Button.new()
	b_close.text = "TUTUP"
	b_close.custom_minimum_size = Vector2(0, 42)
	UIThemeHelper.style_button(b_close, false)
	b_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_overlays()
	)
	v.add_child(b_close)

func _save_logout_checkpoint() -> void:
	if _runtime != null and is_instance_valid(_runtime) and _runtime.has_method("is_checkpoint_restored"):
		if not bool(_runtime.call("is_checkpoint_restored")):
			return
	if _runtime != null and is_instance_valid(_runtime) and _runtime.has_method("_save_current_checkpoint"):
		_runtime.call("_save_current_checkpoint", false)
		return
	if _player != null and is_instance_valid(_player):
		var veh := _player.get_current_vehicle() if _player.has_method("get_current_vehicle") else null
		var save_pos: Vector3 = veh.global_position if (veh != null and is_instance_valid(veh)) else _player.global_position
		var save_yaw: float = veh.global_rotation.y if (veh != null and is_instance_valid(veh)) else (_player.visual_root.rotation.y if _player.visual_root != null else _player.rotation.y)
		if GameManager.has_method("save_checkpoint"):
			GameManager.save_checkpoint(save_pos, save_yaw, false)

func _open_map_hub() -> void:
	if _map_hub_modal == null:
		_build_map_hub_modal()
	_reset_sprint_hold()
	_close_overlays()
	if _player != null:
		_player.set_move_input(Vector2.ZERO)
	if _map_hub_sub_lbl != null:
		var nm := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
		_map_hub_sub_lbl.text = "%s  •  ID #%d  •  %s" % [nm, _safe_get_local_player_id(), _safe_get_family_name()]
	if dim_overlay != null:
		dim_overlay.visible = true
	if _map_hub_modal != null:
		_bring_overlay_to_front(_map_hub_modal)
		_map_hub_modal.visible = true

# ==============================================================================
# EDITOR TATA LETAK, UKURAN & OPACITY KONTROL HUD
# ==============================================================================

func _init_hud_layout_system() -> void:
	_register_hud_control("joystick", joystick, "Joystick Gerak", "foot")
	_register_hud_control("btn_interact", btn_interact, "Tombol Interaksi", "foot")
	_register_hud_control("action_cluster", get_node_or_null("TouchLayer/ActionCluster") as Control, "Lari/Lompat/Pukul", "foot")
	_register_hud_control("btn_mic", btn_mic, "Tombol Mic", "foot")
	_register_hud_control("btn_radio", btn_radio, "Tombol Radio", "foot")
	_register_hud_control("btn_chat", btn_chat, "Tombol Pesan", "foot")
	_register_hud_control("btn_inventory", btn_inventory, "Tombol Inventory", "foot")
	_register_hud_control("water_controls", water_controls, "Kontrol Renang", "foot")
	_register_hud_control("btn_horn_foot", _btn_horn_foot, "Tombol Garasi Kota", "foot")
	_register_hud_control("quick_inv_badge", quick_inv_badge, "Tas Cepat", "foot")
	_register_hud_control("minimap_box", minimap_box, "Minimap / Maps", "foot")
	_register_hud_control("compass_bar", _compass_bar, "Kompas GPS", "foot")
	_register_hud_control("top_right_hud", _top_right_hud, "Info Atas Kanan", "foot")
	_register_hud_control("status_rings_bar", status_rings_bar, "Bar Status & Mic", "foot")

	_register_hud_control("drv_steer_left", driving_hud.get_node_or_null("SteerLeftBtn") as Control, "Belok Kiri", "drive")
	_register_hud_control("drv_steer_right", driving_hud.get_node_or_null("SteerRightBtn") as Control, "Belok Kanan", "drive")
	_register_hud_control("drv_brake", driving_hud.get_node_or_null("BrakeBtn") as Control, "Pedal Rem", "drive")
	_register_hud_control("drv_gas", driving_hud.get_node_or_null("GasBtn") as Control, "Pedal Gas", "drive")
	_register_hud_control("drv_speedo", driving_hud.get_node_or_null("SpeedoPanel") as Control, "Speedometer", "drive")
	_register_hud_control("drv_top_actions", driving_hud.get_node_or_null("TopActions") as Control, "Lampu/Kamera/Keluar", "drive")
	_register_hud_control("drv_sub_actions", driving_hud.get_node_or_null("SubActions") as Control, "Sein/Hazard/Pintu", "drive")

	_apply_all_hud_layouts()
	_build_hud_editor_overlay()

func _register_hud_control(ctrl_id: String, node: Control, label_txt: String, mode_key: String) -> void:
	if node == null:
		return
	_hud_editor_entries[ctrl_id] = {
		"node": node,
		"label": label_txt,
		"mode": mode_key,
		"base_offsets": Vector4(node.offset_left, node.offset_top, node.offset_right, node.offset_bottom),
		"base_scale": node.scale,
	}

func _apply_all_hud_layouts() -> void:
	for ctrl_id_v: Variant in _hud_editor_entries.keys():
		_apply_single_hud_layout(str(ctrl_id_v))

func _apply_single_hud_layout(ctrl_id: String) -> void:
	if not _hud_editor_entries.has(ctrl_id):
		return
	var entry: Dictionary = _hud_editor_entries[ctrl_id] as Dictionary
	var node: Control = entry["node"] as Control
	if node == null or not is_instance_valid(node):
		return
	var bo: Vector4 = entry["base_offsets"] as Vector4
	var bs: Vector2 = entry["base_scale"] as Vector2
	var lay: Dictionary = SettingsManager.get_control_layout(ctrl_id)
	var dx: float = float(lay.get("dx", 0.0))
	var dy: float = float(lay.get("dy", 0.0))
	var sc: float = clampf(float(lay.get("scale", 1.0)), 0.55, 1.85)
	var op: float = clampf(float(lay.get("opacity", 1.0)), 0.25, 1.0)
	node.offset_left = bo.x + dx
	node.offset_top = bo.y + dy
	node.offset_right = bo.z + dx
	node.offset_bottom = bo.w + dy
	node.pivot_offset = node.size * 0.5
	node.scale = bs * sc
	node.modulate.a = op

func _build_hud_editor_overlay() -> void:
	if _hud_editor_overlay != null:
		return
	_hud_editor_overlay = Control.new()
	_hud_editor_overlay.name = "HudEditorOverlay"
	_hud_editor_overlay.visible = false
	_hud_editor_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_editor_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_hud_editor_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.04, 0.08, 0.36)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_editor_overlay.add_child(bg)

	var bar := PanelContainer.new()
	bar.name = "EditorToolbar"
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = -460.0
	bar.offset_right = 460.0
	bar.offset_top = 12.0
	bar.offset_bottom = 162.0
	bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 14, 2))
	_hud_editor_overlay.add_child(bar)

	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 14)
	bm.add_theme_constant_override("margin_right", 14)
	bm.add_theme_constant_override("margin_top", 8)
	bm.add_theme_constant_override("margin_bottom", 8)
	bar.add_child(bm)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	bm.add_child(bv)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	bv.add_child(row1)

	_hud_editor_btn_foot = Button.new()
	_hud_editor_btn_foot.text = "ON FOOT"
	_hud_editor_btn_foot.custom_minimum_size = Vector2(118, 38)
	_hud_editor_btn_foot.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_hud_editor_mode("foot")
	)
	row1.add_child(_hud_editor_btn_foot)

	_hud_editor_btn_drive = Button.new()
	_hud_editor_btn_drive.text = "MENGEMUDI"
	_hud_editor_btn_drive.custom_minimum_size = Vector2(132, 38)
	_hud_editor_btn_drive.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_hud_editor_mode("drive")
	)
	row1.add_child(_hud_editor_btn_drive)

	_hud_editor_sel_lbl = Label.new()
	_hud_editor_sel_lbl.text = "Ketuk & geser kontrol untuk atur posisi"
	_hud_editor_sel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_editor_sel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_editor_sel_lbl.add_theme_font_size_override("font_size", 15)
	_hud_editor_sel_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	row1.add_child(_hud_editor_sel_lbl)

	var btn_reset := Button.new()
	btn_reset.text = "RESET"
	btn_reset.custom_minimum_size = Vector2(92, 38)
	UIThemeHelper.style_button(btn_reset, false, true)
	btn_reset.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		SettingsManager.reset_all_control_layouts(false)
		_refresh_hud_editor_handles()
		_sync_hud_editor_scale_ui()
		_show_toast("Semua posisi, ukuran & opacity kontrol dikembalikan ke awal.")
	)
	row1.add_child(btn_reset)

	var btn_save := Button.new()
	btn_save.text = "SIMPAN & SELESAI"
	btn_save.custom_minimum_size = Vector2(168, 38)
	UIThemeHelper.style_button(btn_save, true)
	btn_save.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_close_hud_editor(true)
	)
	row1.add_child(btn_save)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	bv.add_child(row2)

	var size_hdr := Label.new()
	size_hdr.text = "UKURAN:"
	size_hdr.custom_minimum_size = Vector2(78, 0)
	size_hdr.add_theme_font_size_override("font_size", 14)
	size_hdr.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	row2.add_child(size_hdr)

	var btn_dec := Button.new()
	btn_dec.text = "-"
	btn_dec.custom_minimum_size = Vector2(44, 32)
	UIThemeHelper.style_button(btn_dec, false)
	btn_dec.pressed.connect(func() -> void: _nudge_selected_hud_scale(-0.05))
	row2.add_child(btn_dec)

	_hud_editor_scale_slider = HSlider.new()
	_hud_editor_scale_slider.min_value = 0.55
	_hud_editor_scale_slider.max_value = 1.85
	_hud_editor_scale_slider.step = 0.05
	_hud_editor_scale_slider.value = 1.0
	_hud_editor_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_editor_scale_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_editor_scale_slider.value_changed.connect(func(v: float) -> void:
		if _hud_editor_selected_id.is_empty():
			return
		var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
		SettingsManager.set_control_layout(_hud_editor_selected_id, float(lay["dx"]), float(lay["dy"]), v, false, float(lay.get("opacity", 1.0)))
		_sync_hud_editor_scale_ui()
		_refresh_hud_editor_handles()
	)
	row2.add_child(_hud_editor_scale_slider)

	var btn_inc := Button.new()
	btn_inc.text = "+"
	btn_inc.custom_minimum_size = Vector2(44, 32)
	UIThemeHelper.style_button(btn_inc, false)
	btn_inc.pressed.connect(func() -> void: _nudge_selected_hud_scale(0.05))
	row2.add_child(btn_inc)

	_hud_editor_scale_val = Label.new()
	_hud_editor_scale_val.text = "100%"
	_hud_editor_scale_val.custom_minimum_size = Vector2(62, 0)
	_hud_editor_scale_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_editor_scale_val.add_theme_font_size_override("font_size", 15)
	_hud_editor_scale_val.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
	row2.add_child(_hud_editor_scale_val)

	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	bv.add_child(row3)

	var op_hdr := Label.new()
	op_hdr.text = "OPACITY:"
	op_hdr.custom_minimum_size = Vector2(78, 0)
	op_hdr.add_theme_font_size_override("font_size", 14)
	op_hdr.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	row3.add_child(op_hdr)

	var btn_op_dec := Button.new()
	btn_op_dec.text = "-"
	btn_op_dec.custom_minimum_size = Vector2(44, 32)
	UIThemeHelper.style_button(btn_op_dec, false)
	btn_op_dec.pressed.connect(func() -> void: _nudge_selected_hud_opacity(-0.05))
	row3.add_child(btn_op_dec)

	_hud_editor_opacity_slider = HSlider.new()
	_hud_editor_opacity_slider.min_value = 0.25
	_hud_editor_opacity_slider.max_value = 1.0
	_hud_editor_opacity_slider.step = 0.05
	_hud_editor_opacity_slider.value = 1.0
	_hud_editor_opacity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_editor_opacity_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_editor_opacity_slider.value_changed.connect(func(v: float) -> void:
		if _hud_editor_selected_id.is_empty():
			return
		var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
		SettingsManager.set_control_layout(_hud_editor_selected_id, float(lay["dx"]), float(lay["dy"]), float(lay["scale"]), false, v)
		_sync_hud_editor_scale_ui()
		_refresh_hud_editor_handles()
	)
	row3.add_child(_hud_editor_opacity_slider)

	var btn_op_inc := Button.new()
	btn_op_inc.text = "+"
	btn_op_inc.custom_minimum_size = Vector2(44, 32)
	UIThemeHelper.style_button(btn_op_inc, false)
	btn_op_inc.pressed.connect(func() -> void: _nudge_selected_hud_opacity(0.05))
	row3.add_child(btn_op_inc)

	_hud_editor_opacity_val = Label.new()
	_hud_editor_opacity_val.text = "100%"
	_hud_editor_opacity_val.custom_minimum_size = Vector2(62, 0)
	_hud_editor_opacity_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_editor_opacity_val.add_theme_font_size_override("font_size", 15)
	_hud_editor_opacity_val.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	row3.add_child(_hud_editor_opacity_val)

	for ctrl_id_v: Variant in _hud_editor_entries.keys():
		var cid := str(ctrl_id_v)
		var entry: Dictionary = _hud_editor_entries[cid] as Dictionary
		var handle := Panel.new()
		handle.name = "Handle_" + cid
		handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.name = "Lbl"
		lbl.text = str(entry["label"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.96))
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
		lbl.add_theme_constant_override("outline_size", 4)
		handle.add_child(lbl)
		_hud_editor_overlay.add_child(handle)
		_hud_editor_overlay.move_child(handle, 1)
		_hud_editor_handles[cid] = handle

func _open_hud_editor() -> void:
	if _hud_editor_overlay == null:
		_init_hud_layout_system()
	if _hud_editor_overlay == null:
		return
	_close_overlays()
	_hud_editor_saved_vis = {
		"touch_layer": touch_layer.visible,
		"driving_hud": driving_hud.visible,
		"minimap_box": minimap_box.visible,
		"compass_bar": _compass_bar.visible if _compass_bar != null else true,
		"top_right_hud": _top_right_hud.visible if _top_right_hud != null else true,
		"btn_chat": btn_chat.visible if btn_chat != null else true,
		"btn_inventory": btn_inventory.visible if btn_inventory != null else true,
		"status_rings_bar": status_rings_bar.visible if status_rings_bar != null else true,
		"btn_interact": btn_interact.visible,
		"water_controls": water_controls.visible,
		"btn_horn_foot": _btn_horn_foot.visible if _btn_horn_foot != null else false,
		"quick_inv_badge": quick_inv_badge.visible,
	}
	_hud_editor_active = true
	if _hud_editor_overlay.get_parent() == self:
		move_child(_hud_editor_overlay, get_child_count() - 1)
	_hud_editor_dragging = false
	_hud_editor_drag_touch_idx = -1
	_hud_editor_selected_id = ""
	_hud_editor_overlay.visible = true
	var start_mode := "drive" if bool(_hud_editor_saved_vis["driving_hud"]) else "foot"
	_set_hud_editor_mode(start_mode)

func _close_hud_editor(save_changes: bool) -> void:
	if save_changes:
		SettingsManager.save_settings()
		_show_toast("Posisi, ukuran & opacity kontrol HUD berhasil disimpan!")
	_hud_editor_active = false
	_hud_editor_dragging = false
	_hud_editor_drag_touch_idx = -1
	if _hud_editor_overlay != null:
		_hud_editor_overlay.visible = false
	if not _hud_editor_saved_vis.is_empty():
		touch_layer.visible = bool(_hud_editor_saved_vis.get("touch_layer", true))
		driving_hud.visible = bool(_hud_editor_saved_vis.get("driving_hud", false))
		minimap_box.visible = bool(_hud_editor_saved_vis.get("minimap_box", true))
		if _compass_bar != null:
			_compass_bar.visible = bool(_hud_editor_saved_vis.get("compass_bar", true))
		if _top_right_hud != null:
			_top_right_hud.visible = bool(_hud_editor_saved_vis.get("top_right_hud", true))
		if btn_chat != null:
			btn_chat.visible = bool(_hud_editor_saved_vis.get("btn_chat", true))
		if btn_inventory != null:
			btn_inventory.visible = bool(_hud_editor_saved_vis.get("btn_inventory", true))
		if status_rings_bar != null:
			status_rings_bar.visible = bool(_hud_editor_saved_vis.get("status_rings_bar", true))
		btn_interact.visible = bool(_hud_editor_saved_vis.get("btn_interact", false))
		water_controls.visible = bool(_hud_editor_saved_vis.get("water_controls", false))
		if _btn_horn_foot != null:
			_btn_horn_foot.visible = bool(_hud_editor_saved_vis.get("btn_horn_foot", false))
		quick_inv_badge.visible = false
	_apply_all_hud_layouts()

func _set_hud_editor_mode(mode_key: String) -> void:
	_hud_editor_mode = mode_key
	var is_foot := (mode_key == "foot")
	touch_layer.visible = is_foot
	driving_hud.visible = not is_foot
	minimap_box.visible = true
	if _compass_bar != null:
		_compass_bar.visible = true
	if _top_right_hud != null:
		_top_right_hud.visible = true
	if btn_chat != null:
		btn_chat.visible = true
	if btn_inventory != null:
		btn_inventory.visible = true
	if status_rings_bar != null:
		status_rings_bar.visible = true
	if is_foot:
		btn_interact.visible = true
		water_controls.visible = true
		if _btn_horn_foot != null:
			_btn_horn_foot.visible = true
		quick_inv_badge.visible = false
	UIThemeHelper.style_button(_hud_editor_btn_foot, is_foot)
	UIThemeHelper.style_button(_hud_editor_btn_drive, not is_foot)
	_hud_editor_selected_id = ""
	call_deferred("_refresh_hud_editor_handles")
	_sync_hud_editor_scale_ui()

func _nudge_selected_hud_scale(delta_s: float) -> void:
	if _hud_editor_selected_id.is_empty():
		return
	var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
	var ns := clampf(float(lay["scale"]) + delta_s, 0.55, 1.85)
	SettingsManager.set_control_layout(_hud_editor_selected_id, float(lay["dx"]), float(lay["dy"]), ns, false, float(lay.get("opacity", 1.0)))
	_sync_hud_editor_scale_ui()
	_refresh_hud_editor_handles()

func _nudge_selected_hud_opacity(delta_o: float) -> void:
	if _hud_editor_selected_id.is_empty():
		return
	var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
	var no := clampf(float(lay.get("opacity", 1.0)) + delta_o, 0.25, 1.0)
	SettingsManager.set_control_layout(_hud_editor_selected_id, float(lay["dx"]), float(lay["dy"]), float(lay["scale"]), false, no)
	_sync_hud_editor_scale_ui()
	_refresh_hud_editor_handles()

func _sync_hud_editor_scale_ui() -> void:
	if _hud_editor_selected_id.is_empty() or not _hud_editor_entries.has(_hud_editor_selected_id):
		if _hud_editor_sel_lbl != null:
			_hud_editor_sel_lbl.text = "Ketuk & geser kontrol untuk atur posisi"
		if _hud_editor_scale_slider != null:
			_hud_editor_scale_slider.set_value_no_signal(1.0)
			_hud_editor_scale_slider.editable = false
		if _hud_editor_scale_val != null:
			_hud_editor_scale_val.text = "--%"
		if _hud_editor_opacity_slider != null:
			_hud_editor_opacity_slider.set_value_no_signal(1.0)
			_hud_editor_opacity_slider.editable = false
		if _hud_editor_opacity_val != null:
			_hud_editor_opacity_val.text = "--%"
		return
	var entry: Dictionary = _hud_editor_entries[_hud_editor_selected_id] as Dictionary
	var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
	var sc := float(lay["scale"])
	var op := float(lay.get("opacity", 1.0))
	if _hud_editor_sel_lbl != null:
		_hud_editor_sel_lbl.text = "Terpilih: %s" % str(entry["label"])
	if _hud_editor_scale_slider != null:
		_hud_editor_scale_slider.editable = true
		_hud_editor_scale_slider.set_value_no_signal(sc)
	if _hud_editor_scale_val != null:
		_hud_editor_scale_val.text = "%d%%" % roundi(sc * 100.0)
	if _hud_editor_opacity_slider != null:
		_hud_editor_opacity_slider.editable = true
		_hud_editor_opacity_slider.set_value_no_signal(op)
	if _hud_editor_opacity_val != null:
		_hud_editor_opacity_val.text = "%d%%" % roundi(op * 100.0)

func _refresh_hud_editor_handles() -> void:
	for ctrl_id_v: Variant in _hud_editor_entries.keys():
		var cid := str(ctrl_id_v)
		if not _hud_editor_handles.has(cid):
			continue
		var entry: Dictionary = _hud_editor_entries[cid] as Dictionary
		var node: Control = entry["node"] as Control
		var handle: Panel = _hud_editor_handles[cid] as Panel
		var active_mode := (str(entry["mode"]) == _hud_editor_mode)
		handle.visible = active_mode and node != null and is_instance_valid(node)
		if not handle.visible:
			continue
		var grect := node.get_global_rect()
		handle.position = grect.position
		handle.size = grect.size.max(Vector2(44, 44))
		var is_sel := (cid == _hud_editor_selected_id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.96, 0.72, 0.14, 0.28) if is_sel else Color(0.14, 0.72, 0.96, 0.16)
		sb.border_color = UIThemeHelper.COL_GOLD if is_sel else Color(0.45, 0.85, 1.0, 0.85)
		sb.set_border_width_all(3 if is_sel else 2)
		sb.set_corner_radius_all(10)
		handle.add_theme_stylebox_override("panel", sb)

func _pick_hud_handle_at(pt: Vector2) -> String:
	var best_id := ""
	var best_area := INF
	for ctrl_id_v: Variant in _hud_editor_entries.keys():
		var cid := str(ctrl_id_v)
		var entry: Dictionary = _hud_editor_entries[cid] as Dictionary
		if str(entry["mode"]) != _hud_editor_mode:
			continue
		var handle: Panel = _hud_editor_handles.get(cid, null) as Panel
		if handle == null or not handle.visible:
			continue
		var r := Rect2(handle.position, handle.size)
		if r.has_point(pt):
			var area := r.size.x * r.size.y
			if area < best_area:
				best_area = area
				best_id = cid
	return best_id

func _handle_hud_editor_input(event: InputEvent) -> void:
	if _hud_editor_overlay == null:
		return
	var tb := _hud_editor_overlay.get_node_or_null("EditorToolbar") as Control
	var tb_rect := tb.get_global_rect() if tb != null else Rect2()

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			if tb_rect.has_point(st.position):
				return
			var picked := _pick_hud_handle_at(st.position)
			if not picked.is_empty():
				_hud_editor_selected_id = picked
				var lay: Dictionary = SettingsManager.get_control_layout(picked)
				_hud_editor_drag_start_pos = st.position
				_hud_editor_drag_start_dxy = Vector2(float(lay["dx"]), float(lay["dy"]))
				_hud_editor_dragging = true
				_hud_editor_drag_touch_idx = st.index
				_sync_hud_editor_scale_ui()
				_refresh_hud_editor_handles()
				get_viewport().set_input_as_handled()
		elif st.index == _hud_editor_drag_touch_idx:
			_hud_editor_dragging = false
			_hud_editor_drag_touch_idx = -1
	elif event is InputEventScreenDrag and _hud_editor_dragging:
		var sd := event as InputEventScreenDrag
		if sd.index == _hud_editor_drag_touch_idx and not _hud_editor_selected_id.is_empty():
			var d := sd.position - _hud_editor_drag_start_pos
			var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
			SettingsManager.set_control_layout(_hud_editor_selected_id, _hud_editor_drag_start_dxy.x + d.x, _hud_editor_drag_start_dxy.y + d.y, float(lay["scale"]), false, float(lay.get("opacity", 1.0)))
			_refresh_hud_editor_handles()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1 or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if tb_rect.has_point(mb.position):
				return
			var picked := _pick_hud_handle_at(mb.position)
			if not picked.is_empty():
				_hud_editor_selected_id = picked
				var lay: Dictionary = SettingsManager.get_control_layout(picked)
				_hud_editor_drag_start_pos = mb.position
				_hud_editor_drag_start_dxy = Vector2(float(lay["dx"]), float(lay["dy"]))
				_hud_editor_dragging = true
				_sync_hud_editor_scale_ui()
				_refresh_hud_editor_handles()
				get_viewport().set_input_as_handled()
		else:
			_hud_editor_dragging = false
	elif event is InputEventMouseMotion and _hud_editor_dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == -1 or _hud_editor_selected_id.is_empty():
			return
		var d := mm.position - _hud_editor_drag_start_pos
		var lay: Dictionary = SettingsManager.get_control_layout(_hud_editor_selected_id)
		SettingsManager.set_control_layout(_hud_editor_selected_id, _hud_editor_drag_start_dxy.x + d.x, _hud_editor_drag_start_dxy.y + d.y, float(lay["scale"]), false, float(lay.get("opacity", 1.0)))
		_refresh_hud_editor_handles()
		get_viewport().set_input_as_handled()
