class_name NusantaraLoginPanel
extends PanelContainer

## Panel Login, Register, dan Guest Account (Penyimpanan lokal Android pra-Phase 6).

signal closed

@onready var title_label: Label = $Margin/VBox/TitleLabel
@onready var sub_label: Label = $Margin/VBox/SubLabel
@onready var btn_mode_login: Button = $Margin/VBox/ModeTabs/BtnModeLogin
@onready var btn_mode_register: Button = $Margin/VBox/ModeTabs/BtnModeRegister
@onready var username_input: LineEdit = $Margin/VBox/UsernameInput
@onready var char_name_input: LineEdit = $Margin/VBox/CharNameInput
@onready var password_input: LineEdit = $Margin/VBox/PasswordInput
@onready var feedback_label: Label = $Margin/VBox/FeedbackLabel
@onready var btn_submit: Button = $Margin/VBox/BtnSubmit
@onready var btn_guest: Button = $Margin/VBox/BtnGuest
@onready var btn_close: Button = $Margin/VBox/BtnClose

var _is_register_mode: bool = false

func _ready() -> void:
	add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	UIThemeHelper.style_input(username_input)
	UIThemeHelper.style_input(char_name_input)
	UIThemeHelper.style_input(password_input)
	UIThemeHelper.style_button(btn_submit, true)
	UIThemeHelper.style_button(btn_guest, false)
	UIThemeHelper.style_button(btn_close, false)

	btn_mode_login.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_mode(false)
	)
	btn_mode_register.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_set_mode(true)
	)
	btn_submit.pressed.connect(_on_submit_pressed)
	btn_guest.pressed.connect(_on_guest_pressed)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		emit_signal("closed")
	)

	_set_mode(false)

func open_panel() -> void:
	feedback_label.text = ""
	password_input.text = ""
	visible = true

func _set_mode(register_mode: bool) -> void:
	_is_register_mode = register_mode
	char_name_input.visible = register_mode
	feedback_label.text = ""

	if register_mode:
		title_label.text = "DAFTAR AKUN WARGA BARU"
		sub_label.text = "Akun disimpan aman di perangkat Android (siap sinkronisasi Cloud Phase 6)."
		btn_submit.text = "DAFTAR & MASUK LOBI"
		UIThemeHelper.style_button(btn_mode_login, false)
		UIThemeHelper.style_button(btn_mode_register, true)
	else:
		title_label.text = "MASUK AKUN NUSANTARA"
		sub_label.text = "Gunakan akun warga, akun Admin, atau masuk sebagai Tamu (Guest)."
		btn_submit.text = "MASUK SEKARANG"
		UIThemeHelper.style_button(btn_mode_login, true)
		UIThemeHelper.style_button(btn_mode_register, false)

func _on_submit_pressed() -> void:
	AudioManager.play_ui_click()
	var res: Dictionary
	if _is_register_mode:
		res = GameManager.register_local_account(username_input.text, password_input.text, char_name_input.text)
	else:
		res = GameManager.login_local_account(username_input.text, password_input.text)

	if res["ok"]:
		feedback_label.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
		feedback_label.text = "Berhasil masuk!"
		visible = false
		emit_signal("closed")
	else:
		feedback_label.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		feedback_label.text = str(res["error"])

func _on_guest_pressed() -> void:
	AudioManager.play_ui_click()
	GameManager.login_as_guest()
	visible = false
	emit_signal("closed")
