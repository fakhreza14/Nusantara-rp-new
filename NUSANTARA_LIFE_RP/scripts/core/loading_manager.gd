extends Control

## Loading Screen deterministik untuk Android & Windows (Godot 4.3).
## Menggunakan transisi main-thread yang aman setelah layar loading dirender beberapa frame
## agar bebas deadlock / macet di Android, serta kompatibel dengan update OTA langsung.

@onready var progress_bar: ProgressBar = $BottomPanel/VBox/ProgressBar
@onready var percent_label: Label = $BottomPanel/VBox/HeaderRow/PercentLabel
@onready var status_label: Label = $BottomPanel/VBox/HeaderRow/StatusLabel
@onready var tip_label: Label = $BottomPanel/VBox/TipLabel
@onready var panel_bg: PanelContainer = $BottomPanel

const FALLBACK_LOADING_SCENE := "res://scenes/boot/loading_screen.tscn"
const FALLBACK_MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const FALLBACK_WORLD_SCENE := "res://scenes/world/nusantara_world.tscn"

const TIPS: Array[String] = [
	"Tips: Gunakan joystick kiri untuk berjalan/berlari dan geser layar kanan untuk kamera.",
	"Tips: Nusantara Life RP mendukung mode LOW, MEDIUM, HIGH, dan ULTRA untuk Android.",
	"Tips: Pastikan koneksi internet tetap aktif selama bermain di mode online.",
]

var _target_scene: String = ""
var _frames_waited: int = 0
var _done: bool = false
var _failed: bool = false
var _error_row: HBoxContainer = null

func _ready() -> void:
	var tree := get_tree()
	if tree != null:
		tree.paused = false
	panel_bg.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 18, 2))
	_target_scene = str(GameManager.next_scene_path).strip_edges()
	if _target_scene.is_empty() or not ResourceLoader.exists(_target_scene):
		push_error("LoadingManager: scene tujuan tidak ditemukan '%s'" % _target_scene)
		_show_load_error("Scene tujuan tidak ditemukan: %s" % _target_scene)
		return

	if not str(GameManager.loading_tip_override).is_empty():
		tip_label.text = str(GameManager.loading_tip_override)
	else:
		tip_label.text = TIPS[randi() % TIPS.size()]

	progress_bar.value = 18.0
	percent_label.text = "18%"
	status_label.text = "Memuat dunia Nusantara Life RP..." if _target_scene == FALLBACK_WORLD_SCENE else "Memuat lobi Nusantara Life RP..."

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
		status_label.text = "Membuka dunia virtual..." if _target_scene == FALLBACK_WORLD_SCENE else "Membuka lobi..."
	elif _frames_waited >= 3:
		_enter_target_scene()

func _enter_target_scene() -> void:
	if _done or _failed:
		return
	_done = true
	var tree := get_tree()
	if tree == null:
		_done = false
		return
	tree.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if _target_scene == FALLBACK_WORLD_SCENE:
		GameManager.current_state = GameManager.GameState.IN_WORLD
	else:
		GameManager.current_state = GameManager.GameState.MAIN_MENU

	var packed: PackedScene = ResourceLoader.load(_target_scene, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if packed != null:
		var pk_err: Error = tree.change_scene_to_packed(packed)
		if pk_err == OK:
			return
		push_warning("LoadingManager: change_scene_to_packed gagal (%d), mencoba change_scene_to_file..." % pk_err)

	var ch_err: Error = tree.change_scene_to_file(_target_scene)
	if ch_err != OK:
		push_error("LoadingManager: gagal membuka scene '%s' (err %d)" % [_target_scene, ch_err])
		GameManager.current_state = GameManager.GameState.MAIN_MENU
		_done = false
		_show_load_error("Gagal membuka dunia virtual (kode error %d)." % ch_err)

func _show_load_error(message: String) -> void:
	_failed = true
	status_label.text = message
	status_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56, 1.0))
	tip_label.text = "Tekan Coba Lagi atau Kembali ke Lobi."
	if _error_row != null:
		_error_row.visible = true
		return
	var vbox: VBoxContainer = $BottomPanel/VBox
	_error_row = HBoxContainer.new()
	_error_row.add_theme_constant_override("separation", 14)

	var btn_retry := Button.new()
	btn_retry.text = "COBA LAGI"
	btn_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_retry.custom_minimum_size = Vector2(0, 56)
	btn_retry.focus_mode = Control.FOCUS_NONE
	UIThemeHelper.style_button(btn_retry, true)
	btn_retry.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		get_tree().change_scene_to_file(FALLBACK_LOADING_SCENE)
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
		get_tree().change_scene_to_file(FALLBACK_MAIN_MENU_SCENE)
	)

	_error_row.add_child(btn_retry)
	_error_row.add_child(btn_back)
	vbox.add_child(_error_row)
