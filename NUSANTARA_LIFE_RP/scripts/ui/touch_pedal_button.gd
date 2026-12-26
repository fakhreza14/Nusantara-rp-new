class_name NusantaraTouchPadButton
extends PanelContainer

## Tombol Pedal / Kemudi Multi-Touch sejati untuk Android.
## Melacak indeks jari masing-masing sehingga Gas + Belok Kiri/Kanan dapat ditekan bersamaan!

signal hold_changed(is_held: bool)

@export var label_text: String = "GAS"
@export var accent_color: Color = Color(0.96, 0.62, 0.04, 1.0)
@export var font_size: int = 24

var is_held: bool = false
var _finger_index: int = -1
var _mouse_held: bool = false
var _label: Label = null
var _style_normal: StyleBoxFlat
var _style_pressed: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_style_normal = UIThemeHelper.make_panel_style(Color(0.07, 0.10, 0.16, 0.32), Color(accent_color.r, accent_color.g, accent_color.b, 0.48), 18, 2)
	_style_normal.shadow_color = Color(0, 0, 0, 0.18)
	_style_normal.shadow_size = 5
	_style_pressed = UIThemeHelper.make_panel_style(Color(accent_color.r, accent_color.g, accent_color.b, 0.62), Color(1, 1, 1, 0.78), 18, 2)
	_style_pressed.shadow_color = Color(0, 0, 0, 0.24)
	_style_pressed.shadow_size = 6

	_label = Label.new()
	_label.text = label_text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 0.90))
	add_child(_label)
	_refresh_visual()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release_hold()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_hold()

func set_label(new_text: String) -> void:
	label_text = new_text
	if _label != null:
		_label.text = new_text

func release_hold() -> void:
	_finger_index = -1
	_mouse_held = false
	_set_held(false)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _finger_index == -1:
			_finger_index = st.index
			_set_held(true)
			accept_event()
		elif not st.pressed and st.index == _finger_index:
			_finger_index = -1
			_set_held(false)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_held = mb.pressed
			_set_held(_mouse_held)
			accept_event()

func _input(event: InputEvent) -> void:
	if _finger_index != -1 and event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _finger_index:
			_finger_index = -1
			_set_held(false)
	elif _mouse_held and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device != -1 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_mouse_held = false
			_set_held(false)

func _set_held(held: bool) -> void:
	if is_held == held:
		return
	is_held = held
	_refresh_visual()
	emit_signal("hold_changed", is_held)

func _refresh_visual() -> void:
	if _style_pressed == null or _style_normal == null:
		return
	add_theme_stylebox_override("panel", _style_pressed if is_held else _style_normal)
	if _label != null:
		_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.98) if is_held else Color(0.97, 0.98, 1.0, 0.90))
