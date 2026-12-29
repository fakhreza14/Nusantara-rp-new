extends Control

## Loading Screen asinkron menggunakan ResourceLoader.load_threaded_request (Godot 4.3).
## Diperkeras agar tidak pernah deadlock, tidak menabrak thread aktif dengan change_scene_to_file,
## dan menampilkan pesan error jelas + tombol pulih jika scene dunia gagal dimuat.

@onready var progress_bar: ProgressBar = $BottomPanel/VBox/ProgressBar
@onready var percent_label: Label = $BottomPanel/VBox/HeaderRow/PercentLabel
@onready var status_label: Label = $BottomPanel/VBox/HeaderRow/StatusLabel
@onready var tip_label: Label = $BottomPanel/VBox/TipLabel
@onready var panel_bg: PanelContainer = $BottomPanel

const TIPS := [
	"Tips: Gunakan joystick kiri untuk berjalan/berlari dan geser layar kanan untuk kamera.",
	"Tips: Nusantara Life RP mendukung mode LOW, MEDIUM, HIGH, dan ULTRA untuk Android.",
	"Tips: Masuk sebagai Guest untuk langsung mencoba kota & interaksi roleplay.",
	"Tips: Pastikan koneksi internet tetap aktif selama bermain di mode online.",
]

const WAIT_NOTICE_SEC := 10.0

var _target_scene: String = ""
var _progress: Array = []
var _visual_progress: float = 0.0
var _done: bool = false
var _threaded_active: bool = false
var _load_elapsed: float = 0.0
var _failed: bool = false
var _error_row: HBoxContainer = null

func _ready() -> void:
	var tree := get_tree()
	if tree != null:
		tree.paused = false
	panel_bg.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 18, 2))
	_target_scene = GameManager.next_scene_path
	if _target_scene.is_empty() or not ResourceLoader.exists(_target_scene):
		_show_load_error("Scene tujuan tidak ditemukan: %s" % _target_scene)
		return

	if not GameManager.loading_tip_override.is_empty():
		tip_label.text = GameManager.loading_tip_override
	else:
		tip_label.text = TIPS[randi() % TIPS.size()]

	progress_bar.value = 0.0
	percent_label.text = "0%"
	status_label.text = "Memuat dunia Nusantara Life RP..." if _target_scene == GameManager.WORLD_SCENE_PATH else "Memuat lobi Nusantara Life RP..."

	# Lobi 2D ringan tidak perlu threaded load — langsung buka agar instan
	if _target_scene == GameManager.MAIN_MENU_SCENE_PATH:
		progress_bar.value = 100.0
		percent_label.text = "100%"
		status_label.text = "Membuka lobi..."
		call_deferred("_finish_to_scene", null, false)
		return

	# Cek apakah scene sudah selesai dimuat atau sedang dalam proses threaded dari permintaan sebelumnya
	var existing_status := ResourceLoader.load_threaded_get_status(_target_scene, _progress)
	if existing_status == ResourceLoader.THREAD_LOAD_LOADED:
		_threaded_active = true
		return
	if existing_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_threaded_active = true
		return

	var err := ResourceLoader.load_threaded_request(_target_scene, "PackedScene", false, ResourceLoader.CACHE_MODE_REUSE)
	if err == OK:
		_threaded_active = true
	else:
		push_warning("LoadingManager: load_threaded_request gagal (%d), memuat scene langsung." % err)
		status_label.text = "Memuat scene secara langsung..."
		_threaded_active = false
		call_deferred("_load_sync_fallback")

func _load_sync_fallback() -> void:
	if _done or _failed:
		return
	_visual_progress = 60.0
	progress_bar.value = 60.0
	percent_label.text = "60%"
	var res: Resource = ResourceLoader.load(_target_scene, "PackedScene", ResourceLoader.CACHE_MODE_REUSE)
	var packed := res as PackedScene
	if packed == null:
		_show_load_error("Gagal memuat file scene (%s)." % _target_scene)
		return
	_visual_progress = 100.0
	progress_bar.value = 100.0
	percent_label.text = "100%"
	status_label.text = "Siap! Memasuki kota..."
	_finish_to_scene(packed, false)

func _finish_to_scene(packed: PackedScene = null, from_threaded: bool = true) -> void:
	if _done or _failed:
		return
	_done = true
	var tree := get_tree()
	if tree == null:
		_done = false
		return
	tree.paused = false
	if _target_scene == GameManager.WORLD_SCENE_PATH:
		GameManager.current_state = GameManager.GameState.IN_WORLD
	else:
		GameManager.current_state = GameManager.GameState.MAIN_MENU

	var ch_err: Error = ERR_CANT_OPEN
	if packed != null:
		ch_err = tree.change_scene_to_packed(packed)
		if ch_err != OK and not from_threaded:
			push_warning("LoadingManager: change_scene_to_packed gagal (%d), fallback change_scene_to_file." % ch_err)
			ch_err = tree.change_scene_to_file(_target_scene)
	elif not from_threaded:
		ch_err = tree.change_scene_to_file(_target_scene)

	if ch_err != OK:
		push_error("LoadingManager: gagal masuk scene '%s' (err %d)" % [_target_scene, ch_err])
		GameManager.current_state = GameManager.GameState.MAIN_MENU
		_done = false
		_show_load_error("Gagal masuk ke kota (kode error %d)." % ch_err)

func _show_load_error(message: String) -> void:
	_failed = true
	_threaded_active = false
	status_label.text = message
	status_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56, 1.0))
	tip_label.text = "Periksa output error di Godot Editor jika masalah berlanjut, lalu coba masuk kembali."
	if _error_row != null:
		_error_row.visible = true
		return
	var vbox: VBoxContainer = $BottomPanel/VBox
	_error_row = HBoxContainer.new()
	_error_row.add_theme_constant_override("separation", 14)

	var btn_retry := Button.new()
	btn_retry.text = "COBA LAGI"
	btn_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_retry.custom_minimum_size = Vector2(0, 48)
	btn_retry.focus_mode = Control.FOCUS_NONE
	UIThemeHelper.style_button(btn_retry, true)
	btn_retry.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		get_tree().change_scene_to_file(GameManager.LOADING_SCENE_PATH)
	)

	var btn_back := Button.new()
	btn_back.text = "KEMBALI KE LOBI"
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_back.custom_minimum_size = Vector2(0, 48)
	btn_back.focus_mode = Control.FOCUS_NONE
	UIThemeHelper.style_button(btn_back, false)
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		GameManager.current_state = GameManager.GameState.MAIN_MENU
		get_tree().change_scene_to_file(GameManager.MAIN_MENU_SCENE_PATH)
	)

	_error_row.add_child(btn_retry)
	_error_row.add_child(btn_back)
	vbox.add_child(_error_row)

func _process(delta: float) -> void:
	if _done or _failed or not _threaded_active or _target_scene == GameManager.MAIN_MENU_SCENE_PATH:
		return

	_load_elapsed += delta
	var status := ResourceLoader.load_threaded_get_status(_target_scene, _progress)
	var real_pct := 0.0
	if _progress.size() > 0:
		real_pct = float(_progress[0]) * 100.0

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		real_pct = 100.0
	elif status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and _load_elapsed >= WAIT_NOTICE_SEC:
		status_label.text = "Menyiapkan aset kota besar, mohon tunggu sebentar..."

	_visual_progress = move_toward(_visual_progress, maxf(real_pct, 15.0), delta * 150.0)
	progress_bar.value = _visual_progress
	percent_label.text = "%d%%" % int(round(_visual_progress))

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(_target_scene) as PackedScene
		_threaded_active = false
		if packed == null:
			_show_load_error("Scene dunia gagal dirakit (PackedScene kosong).")
			return
		progress_bar.value = 100.0
		percent_label.text = "100%"
		status_label.text = "Siap! Memasuki kota..."
		_finish_to_scene(packed, true)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_warning("LoadingManager: threaded load gagal (status %d), mencoba load sinkron." % status)
		_threaded_active = false
		call_deferred("_load_sync_fallback")
