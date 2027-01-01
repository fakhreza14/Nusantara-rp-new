extends Control

## Boot Screen: Memeriksa inisialisasi engine, menjalankan cek pembaruan OTA otomatis
## sebelum masuk ke lobi. Jika ada update baru, mengunduh & memasang patch .pck terlebih dahulu.
## Jika tidak ada update (atau offline), langsung lanjut ke Loading Screen menuju Lobi.

@onready var logo_box: VBoxContainer = $CenterContainer/LogoBox
@onready var status_label: Label = $BottomMargin/VBox/StatusLabel
@onready var version_label: Label = $TopRightMargin/VersionLabel
@onready var update_bar_row: HBoxContainer = $BottomMargin/VBox/UpdateBarRow
@onready var update_progress: ProgressBar = $BottomMargin/VBox/UpdateBarRow/UpdateProgress
@onready var update_percent: Label = $BottomMargin/VBox/UpdateBarRow/UpdatePercent

const MIN_SPLASH_SEC := 1.6
const POST_UPDATE_DELAY_SEC := 0.65
const CHECK_FAILSAFE_SEC := 10.0

var _elapsed: float = 0.0
var _update_done: bool = false
var _did_update: bool = false
var _bg_download_active: bool = false
var _bg_download_ver: String = ""
var _ready_to_transition: bool = false
var _post_delay_timer: float = 0.0
var _transition_started: bool = false
var _waiting_online: bool = false

func _ready() -> void:
	GameManager.current_state = GameManager.GameState.BOOT
	logo_box.modulate.a = 0.0
	update_bar_row.visible = false
	update_progress.value = 0.0
	update_percent.text = "0%"
	version_label.text = "%s • %s" % [UpdateManager.get_version_label(), OS.get_name()]
	status_label.text = "Memeriksa pembaruan aplikasi..."

	var tween := create_tween()
	tween.tween_property(logo_box, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)

	UpdateManager.update_status_changed.connect(_on_update_status_changed)
	UpdateManager.update_progress_changed.connect(_on_update_progress_changed)
	UpdateManager.update_finished.connect(_on_update_finished)
	UpdateManager.background_download_started.connect(_on_bg_download_started)
	NetworkManager.connection_state_changed.connect(_on_network_connection_changed)
	if not UpdateManager.is_busy():
		UpdateManager.check_and_update(false)
	else:
		status_label.text = "Melanjutkan pemeriksaan pembaruan..."

func _exit_tree() -> void:
	if UpdateManager.update_status_changed.is_connected(_on_update_status_changed):
		UpdateManager.update_status_changed.disconnect(_on_update_status_changed)
	if UpdateManager.update_progress_changed.is_connected(_on_update_progress_changed):
		UpdateManager.update_progress_changed.disconnect(_on_update_progress_changed)
	if UpdateManager.update_finished.is_connected(_on_update_finished):
		UpdateManager.update_finished.disconnect(_on_update_finished)
	if UpdateManager.background_download_started.is_connected(_on_bg_download_started):
		UpdateManager.background_download_started.disconnect(_on_bg_download_started)
	if NetworkManager.connection_state_changed.is_connected(_on_network_connection_changed):
		NetworkManager.connection_state_changed.disconnect(_on_network_connection_changed)

func _on_network_connection_changed(is_online_now: bool, _status_text: String) -> void:
	if is_online_now and _waiting_online:
		_waiting_online = false
		status_label.text = "Terhubung! Menyiapkan Nusantara Life RP..."
	elif not is_online_now and _ready_to_transition:
		_waiting_online = true
		status_label.text = "Tidak ada koneksi internet. Auto-reconnect berjalan..."
		update_bar_row.visible = false

func _on_update_status_changed(text: String, progress_pct: float, show_bar: bool) -> void:
	status_label.text = text
	update_bar_row.visible = show_bar
	if show_bar:
		update_progress.value = clampf(progress_pct, 0.0, 100.0)
		update_percent.text = "%d%%" % int(round(clampf(progress_pct, 0.0, 100.0)))

func _on_update_progress_changed(progress_pct: float, _downloaded: int, _total: int) -> void:
	update_bar_row.visible = true
	var p := clampf(progress_pct, 0.0, 100.0)
	update_progress.value = p
	update_percent.text = "%d%%" % int(round(p))

func _on_bg_download_started(remote_ver: String, _total_bytes: int) -> void:
	_bg_download_active = true
	_bg_download_ver = remote_ver
	status_label.text = "Update v%s sedang diunduh di latar belakang..." % remote_ver
	_ready_to_transition = true
	_post_delay_timer = 0.25

func _on_update_finished(did_update: bool, _reason: String) -> void:
	_update_done = true
	_did_update = did_update
	version_label.text = "%s • %s" % [UpdateManager.get_version_label(), OS.get_name()]
	if did_update:
		_post_delay_timer = POST_UPDATE_DELAY_SEC
		_ready_to_transition = true
	else:
		_ready_to_transition = true
		_post_delay_timer = 0.0

func _process(delta: float) -> void:
	if _transition_started:
		return
	_elapsed += delta

	# Failsafe hanya jika pemeriksaan manifest macet (tidak memotong saat unduhan aktif)
	if not _update_done and UpdateManager.update_state != UpdateManager.UpdateState.DOWNLOADING and UpdateManager.update_state != UpdateManager.UpdateState.APPLYING:
		if _elapsed >= CHECK_FAILSAFE_SEC:
			_update_done = true
			_ready_to_transition = true
			_post_delay_timer = 0.0

	if _ready_to_transition:
		if not NetworkManager.is_online_ready():
			var is_initial_check := (NetworkManager.connection_phase == NetworkManager.ConnectionPhase.CHECKING_INITIAL)
			if not _waiting_online:
				_waiting_online = true
				update_bar_row.visible = false
				if is_initial_check:
					status_label.text = "Memeriksa koneksi internet server..."
				else:
					status_label.text = "Tidak ada koneksi internet. Auto-reconnect berjalan..."
					NetworkManager.retry_reconnect_now()
			elif not is_initial_check and status_label.text == "Memeriksa koneksi internet server...":
				status_label.text = "Tidak ada koneksi internet. Auto-reconnect berjalan..."
			return
		elif _waiting_online:
			_waiting_online = false
			status_label.text = "Terhubung! Menyiapkan Nusantara Life RP..."

		if _post_delay_timer > 0.0:
			_post_delay_timer -= delta
			return
		if _elapsed >= MIN_SPLASH_SEC:
			_transition_started = true
			_go_to_loading()

func _go_to_loading() -> void:
	var auto_enter := false
	if GameManager != null and GameManager.has_method("consume_auto_enter_world_after_update"):
		auto_enter = bool(GameManager.call("consume_auto_enter_world_after_update"))
	else:
		var cfg := ConfigFile.new()
		if cfg.load("user://player_profile.cfg") == OK:
			auto_enter = bool(cfg.get_value("session", "auto_enter_world_after_update", false))
			if auto_enter:
				cfg.set_value("session", "auto_enter_world_after_update", false)
				cfg.save("user://player_profile.cfg")
	if auto_enter:
		if GameManager != null and GameManager.has_method("ensure_session_loaded_for_update"):
			GameManager.call("ensure_session_loaded_for_update")
		elif GameManager != null and GameManager.has_method("_load_last_session"):
			GameManager.call("_load_last_session")
	var resume_world := auto_enter and GameManager != null and GameManager.is_logged_in and GameManager.current_profile != null
	var target_scene := GameManager.WORLD_SCENE_PATH if resume_world else GameManager.MAIN_MENU_SCENE_PATH
	if not ResourceLoader.exists(target_scene):
		resume_world = false
		target_scene = GameManager.MAIN_MENU_SCENE_PATH
	var tween := create_tween()
	tween.tween_property(logo_box, "modulate:a", 0.0, 0.35)
	tween.finished.connect(func() -> void:
		if not is_inside_tree():
			return
		var tip := "Tips: Gunakan preset MEDIUM atau LOW pada HP dengan RAM 4GB agar suhu tetap stabil."
		if resume_world:
			tip = "Pembaruan selesai! Mengembalikan karakter ke koordinat terakhir..."
		elif _bg_download_active:
			tip = "Update v%s sedang diunduh otomatis di latar belakang. Kamu bisa tetap bermain!" % _bg_download_ver
		elif _did_update:
			tip = "Pembaruan %s berhasil dipasang! Selamat bermain di Nusantara Life RP." % UpdateManager.get_version_label()
		GameManager.load_scene_async(target_scene, tip)
	)
