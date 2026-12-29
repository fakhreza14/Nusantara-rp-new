extends Control

## Loading Screen asinkron menggunakan ResourceLoader.load_threaded_request (Godot 4).

@onready var progress_bar: ProgressBar = $BottomPanel/VBox/ProgressBar
@onready var percent_label: Label = $BottomPanel/VBox/HeaderRow/PercentLabel
@onready var status_label: Label = $BottomPanel/VBox/HeaderRow/StatusLabel
@onready var tip_label: Label = $BottomPanel/VBox/TipLabel
@onready var panel_bg: PanelContainer = $BottomPanel

const TIPS := [
	"Tips: Geser karakter 3D di lobi untuk melihat detail pakaian dari segala arah.",
	"Tips: Nusantara Life RP mendukung mode LOW, MEDIUM, HIGH, dan ULTRA untuk Android.",
	"Tips: Masuk sebagai Guest untuk mencoba sistem lobi tanpa registrasi.",
	"Tips: Simpan proyek di penyimpanan internal agar mudah diedit di Godot Android Editor.",
]

const STALL_TIMEOUT_SEC := 14.0

var _target_scene: String = ""
var _progress: Array = []
var _visual_progress: float = 0.0
var _done: bool = false
var _stall_timer: float = 0.0
var _last_real_pct: float = -1.0

func _ready() -> void:
	panel_bg.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_BORDER, 18, 2))
	_target_scene = GameManager.next_scene_path
	if _target_scene.is_empty() or not ResourceLoader.exists(_target_scene):
		_target_scene = GameManager.MAIN_MENU_SCENE_PATH

	if not GameManager.loading_tip_override.is_empty():
		tip_label.text = GameManager.loading_tip_override
	else:
		tip_label.text = TIPS[randi() % TIPS.size()]

	progress_bar.value = 0.0
	percent_label.text = "0%"
	status_label.text = "Memuat dunia Nusantara Life RP..." if _target_scene == GameManager.WORLD_SCENE_PATH else "Memuat aset lobi 3D..."

	var err := ResourceLoader.load_threaded_request(_target_scene, "PackedScene", false, ResourceLoader.CACHE_MODE_REUSE)
	if err != OK:
		status_label.text = "Memuat scene secara langsung..."
		_finish_to_scene(null)

func _finish_to_scene(packed: PackedScene = null) -> void:
	if _done:
		return
	_done = true
	if _target_scene == GameManager.WORLD_SCENE_PATH:
		GameManager.current_state = GameManager.GameState.IN_WORLD
	else:
		GameManager.current_state = GameManager.GameState.MAIN_MENU
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(_target_scene)

func _process(delta: float) -> void:
	if _done:
		return

	var status := ResourceLoader.load_threaded_get_status(_target_scene, _progress)
	var real_pct := 0.0
	if _progress.size() > 0:
		real_pct = float(_progress[0]) * 100.0

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		real_pct = 100.0
		_stall_timer = 0.0
	elif real_pct > _last_real_pct + 0.1:
		_last_real_pct = real_pct
		_stall_timer = 0.0
	else:
		_stall_timer += delta

	_visual_progress = move_toward(_visual_progress, maxf(real_pct, 15.0), delta * 140.0)
	progress_bar.value = _visual_progress
	percent_label.text = "%d%%" % int(round(_visual_progress))

	if status == ResourceLoader.THREAD_LOAD_LOADED and _visual_progress >= 99.5:
		status_label.text = "Siap!"
		var packed := ResourceLoader.load_threaded_get(_target_scene) as PackedScene
		_finish_to_scene(packed)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		status_label.text = "Terjadi kesalahan pemuatan asinkron. Memuat langsung..."
		_finish_to_scene(null)
	elif _stall_timer >= STALL_TIMEOUT_SEC:
		status_label.text = "Melanjutkan pemuatan scene..."
		_finish_to_scene(null)
