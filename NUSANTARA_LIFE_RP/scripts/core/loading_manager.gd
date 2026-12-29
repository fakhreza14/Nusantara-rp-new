extends Control

## Loading Screen deterministik untuk Android & Windows (Godot 4.3).
## Menggunakan transisi main-thread yang aman setelah layar loading dirender beberapa frame
## agar bebas deadlock / macet ResourceLoader.load_threaded_request di Android.

const DiagLog := preload("res://scripts/core/diag_log.gd")

@onready var progress_bar: ProgressBar = $BottomPanel/VBox/ProgressBar
@onready var percent_label: Label = $BottomPanel/VBox/HeaderRow/PercentLabel
@onready var status_label: Label = $BottomPanel/VBox/HeaderRow/StatusLabel
@onready var tip_label: Label = $BottomPanel/VBox/TipLabel
@onready var panel_bg: PanelContainer = $BottomPanel

const TIPS := [
	"Tips: Gunakan joystick kiri untuk berjalan/berlari dan geser layar kanan untuk kamera.",
	"Tips: Nusantara Life RP mendukung mode LOW, MEDIUM, HIGH, dan ULTRA untuk Android.",
	"Tips: Pastikan koneksi internet tetap aktif selama bermain di mode online.",
]

var _target_scene: String = ""
var _frames_waited: int = 0
var _done: bool = false
var _failed: bool = false
var _error_row: HBoxContainer = null
var _log_box: TextEdit = null

func _ready() -> void:
	var tree := get_tree()
	if tree != null:
		tree.paused = false
	panel_bg.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 18, 2))
	_target_scene = GameManager.next_scene_path.strip_edges()
	DiagLog.info("Loading", "Loading screen siap. Target: '%s' (ada=%s)" % [_target_scene, str(ResourceLoader.exists(_target_scene))])
	if _target_scene.is_empty() or not ResourceLoader.exists(_target_scene):
		DiagLog.error("Loading", "Scene tujuan tidak ditemukan: '%s'" % _target_scene)
		_show_load_error("Scene tujuan tidak ditemukan: %s" % _target_scene)
		return

	if not GameManager.loading_tip_override.is_empty():
		tip_label.text = GameManager.loading_tip_override
	else:
		tip_label.text = TIPS[randi() % TIPS.size()]

	progress_bar.value = 18.0
	percent_label.text = "18%"
	status_label.text = "Memuat dunia Nusantara Life RP..." if _target_scene == GameManager.WORLD_SCENE_PATH else "Memuat lobi Nusantara Life RP..."

func _process(_delta: float) -> void:
	if _done or _failed:
		return
	_frames_waited += 1
	if _frames_waited == 1:
		progress_bar.value = 48.0
		percent_label.text = "48%"
		status_label.text = "Menyiapkan aset & peta..."
	elif _frames_waited == 2:
		progress_bar.value = 82.0
		percent_label.text = "82%"
		status_label.text = "Membuka dunia virtual..." if _target_scene == GameManager.WORLD_SCENE_PATH else "Membuka lobi..."
	elif _frames_waited >= 3:
		_enter_target_scene()

func _enter_target_scene() -> void:
	if _done or _failed:
		return
	_done = true
	var tree := get_tree()
	if tree == null:
		DiagLog.error("Loading", "get_tree() null saat _enter_target_scene.")
		_done = false
		return
	tree.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if _target_scene == GameManager.WORLD_SCENE_PATH:
		GameManager.current_state = GameManager.GameState.IN_WORLD
	else:
		GameManager.current_state = GameManager.GameState.MAIN_MENU

	DiagLog.info("Loading", "Memuat PackedScene '%s'..." % _target_scene)
	var packed: PackedScene = ResourceLoader.load(_target_scene, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if packed != null:
		var pk_err: Error = tree.change_scene_to_packed(packed)
		if pk_err == OK:
			DiagLog.info("Loading", "change_scene_to_packed OK menuju '%s'." % _target_scene)
			return
		DiagLog.warn("Loading", "change_scene_to_packed gagal (err %d), mencoba change_scene_to_file..." % pk_err)
	else:
		DiagLog.warn("Loading", "ResourceLoader.load mengembalikan null untuk '%s', mencoba change_scene_to_file..." % _target_scene)

	var ch_err: Error = tree.change_scene_to_file(_target_scene)
	if ch_err != OK:
		DiagLog.error("Loading", "change_scene_to_file gagal '%s' (err %d)." % [_target_scene, ch_err])
		GameManager.current_state = GameManager.GameState.MAIN_MENU
		_done = false
		_show_load_error("Gagal membuka dunia virtual (kode error %d)." % ch_err)
	else:
		DiagLog.info("Loading", "change_scene_to_file OK menuju '%s'." % _target_scene)

func _show_load_error(message: String) -> void:
	_failed = true
	status_label.text = message
	status_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56, 1.0))
	tip_label.text = "Tekan Lihat Log untuk membaca error Godot, lalu Coba Lagi atau Kembali ke Lobi."
	if _error_row != null:
		_error_row.visible = true
		return
	var vbox: VBoxContainer = $BottomPanel/VBox
	_error_row = HBoxContainer.new()
	_error_row.add_theme_constant_override("separation", 14)

	var btn_log := Button.new()
	btn_log.text = "LIHAT LOG"
	btn_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_log.custom_minimum_size = Vector2(0, 56)
	btn_log.focus_mode = Control.FOCUS_NONE
	UIThemeHelper.style_button(btn_log, false)
	btn_log.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_toggle_error_log()
	)

	var btn_retry := Button.new()
	btn_retry.text = "COBA LAGI"
	btn_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_retry.custom_minimum_size = Vector2(0, 56)
	btn_retry.focus_mode = Control.FOCUS_NONE
	UIThemeHelper.style_button(btn_retry, true)
	btn_retry.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		get_tree().change_scene_to_file(GameManager.LOADING_SCENE_PATH)
	)

	var btn_back := Button.new()
	btn_back.text = "KEMBALI KE LOBI"
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_back.custom_minimum_size = Vector2(0, 56)
	btn_back.focus_mode = Control.FOCUS_NONE
	UIThemeHelper.style_button(btn_back, false)
	btn_back.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		GameManager.current_state = GameManager.GameState.MAIN_MENU
		get_tree().change_scene_to_file(GameManager.MAIN_MENU_SCENE_PATH)
	)

	_error_row.add_child(btn_log)
	_error_row.add_child(btn_retry)
	_error_row.add_child(btn_back)
	vbox.add_child(_error_row)

func _toggle_error_log() -> void:
	if _log_box == null:
		_log_box = TextEdit.new()
		_log_box.editable = false
		_log_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		_log_box.custom_minimum_size = Vector2(0, 320)
		_log_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_log_box.offset_left = 80.0
		_log_box.offset_right = -80.0
		_log_box.offset_top = 48.0
		_log_box.offset_bottom = 420.0
		_log_box.add_theme_font_size_override("font_size", 15)
		_log_box.add_theme_color_override("font_readonly_color", Color(0.92, 0.96, 1.0, 1.0))
		_log_box.add_theme_color_override("background_color", Color(0.03, 0.05, 0.08, 0.96))
		add_child(_log_box)
		_log_box.visible = false
	_log_box.visible = not _log_box.visible
	if _log_box.visible:
		_log_box.text = "=== JEJAK TRANSISI ===\n%s\n\n=== GODOT.LOG ===\n%s" % [
			DiagLog.get_lines_text(),
			DiagLog.read_godot_log_tail(60),
		]
