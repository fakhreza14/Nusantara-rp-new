extends Control

## Boot Screen: Memeriksa inisialisasi engine, menerapkan preset grafis Android,
## lalu mengarahkan ke Loading Screen menuju Main Menu.

@onready var logo_box: VBoxContainer = $CenterContainer/LogoBox
@onready var status_label: Label = $BottomMargin/StatusLabel
@onready var version_label: Label = $TopRightMargin/VersionLabel

var _elapsed: float = 0.0
var _transition_started: bool = false

func _ready() -> void:
	GameManager.current_state = GameManager.GameState.BOOT
	logo_box.modulate.a = 0.0
	version_label.text = "v8.0 • Android Native (%s)" % OS.get_name()
	status_label.text = "Menginisialisasi Nusantara Engine..."

	var tween := create_tween()
	tween.tween_property(logo_box, "modulate:a", 1.0, 0.75).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	if _transition_started:
		return
	_elapsed += delta

	if _elapsed > 0.6 and _elapsed < 1.3:
		status_label.text = "Memuat konfigurasi grafis & audio Android..."
	elif _elapsed >= 1.3 and _elapsed < 1.9:
		status_label.text = "Menyiapkan antarmuka lobi..."
	elif _elapsed >= 1.9:
		_transition_started = true
		_go_to_loading()

func _go_to_loading() -> void:
	var tween := create_tween()
	tween.tween_property(logo_box, "modulate:a", 0.0, 0.35)
	tween.finished.connect(func() -> void:
		GameManager.load_scene_async(
			GameManager.MAIN_MENU_SCENE_PATH,
			"Tips: Gunakan preset MEDIUM atau LOW pada HP dengan RAM 4GB agar suhu tetap stabil."
		)
	)
