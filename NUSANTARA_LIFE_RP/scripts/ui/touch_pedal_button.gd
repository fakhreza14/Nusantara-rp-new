class_name NusantaraTouchPadButton
extends PanelContainer

## Tombol Pedal / Aksi Hold Multi-Touch sejati dengan ikon vektor modern.
## Melacak indeks jari masing-masing sehingga Joystick + Sprint + Mic + Gas + Belok dapat ditekan bersamaan!

signal hold_changed(is_held: bool)

@export var label_text: String = "GAS"
@export var icon_kind: String = ""
@export var circular: bool = true
@export var accent_color: Color = Color(0.18, 0.68, 0.98, 1.0)
@export var font_size: int = 20

var is_held: bool = false
var _icon_active: bool = false
var _icon_speaking: bool = false
var _range_dots: int = 0
var _finger_index: int = -1
var _mouse_held: bool = false
var _label: Label = null
var _icon_node: Control = null
var _dot_overlay: Control = null
var _style_normal: StyleBoxFlat
var _style_pressed: StyleBoxFlat

class _RangeDotsOverlay extends Control:
	var count: int = 0
	var active_col: Color = Color(0.24, 0.92, 0.62, 1.0)
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if count <= 0:
			return
		var total_w := float(count - 1) * 14.0
		var y := size.y - 16.0
		var start_x := size.x * 0.5 - total_w * 0.5
		for i in range(count):
			draw_circle(Vector2(start_x + float(i) * 14.0, y), 4.6, active_col)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rebuild_styles()

	_label = Label.new()
	_label.text = label_text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 0.92))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	var ico := HudIconDrawer.new()
	ico.name = "PadIcon"
	ico.icon_kind = icon_kind
	ico.icon_scale = 0.64
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_node = ico
	add_child(ico)

	var dots := _RangeDotsOverlay.new()
	dots.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dot_overlay = dots
	add_child(dots)

	_sync_mode()
	_refresh_visual()

func _rebuild_styles() -> void:
	var min_dim := minf(custom_minimum_size.x, custom_minimum_size.y)
	if min_dim <= 0.0:
		min_dim = 100.0
	var r := int(round(min_dim * 0.5)) if circular else 24
	_style_normal = UIThemeHelper.make_panel_style(Color(0.05, 0.08, 0.14, 0.46), Color(1.0, 1.0, 1.0, 0.24), r, 2)
	_style_normal.shadow_color = Color(0, 0, 0, 0.28)
	_style_normal.shadow_size = 6
	_style_pressed = UIThemeHelper.make_panel_style(Color(accent_color.r, accent_color.g, accent_color.b, 0.56), Color(1, 1, 1, 0.88), r, 3)
	_style_pressed.shadow_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	_style_pressed.shadow_size = 10

func _sync_mode() -> void:
	var use_icon := not icon_kind.is_empty()
	if _label != null:
		_label.visible = not use_icon
	if _icon_node != null:
		_icon_node.visible = use_icon
		(_icon_node as HudIconDrawer).icon_kind = icon_kind

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		release_hold()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_hold()

func set_label(new_text: String) -> void:
	label_text = new_text
	if _label != null:
		_label.text = new_text

func set_icon_kind(kind: String, is_circular: bool = true) -> void:
	icon_kind = kind
	circular = is_circular
	_rebuild_styles()
	_sync_mode()
	_refresh_visual()

func set_icon_active(active: bool, speaking: bool = false) -> void:
	_icon_active = active
	_icon_speaking = speaking
	_refresh_visual()

func set_range_dots(dots_count: int) -> void:
	_range_dots = clampi(dots_count, 0, 3)
	if _dot_overlay != null:
		var ov := _dot_overlay as _RangeDotsOverlay
		ov.count = _range_dots
		ov.active_col = Color(0.24, 0.96, 0.62, 1.0) if (_icon_active or is_held) else Color(0.95, 0.98, 1.0, 0.72)
		ov.queue_redraw()

func release_hold() -> void:
	_finger_index = -1
	_mouse_held = false
	_set_held(false)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled and _finger_index == -1:
			_finger_index = st.index
			_set_held(true)
			accept_event()
		elif (not st.pressed or st.canceled) and st.index == _finger_index:
			_finger_index = -1
			_set_held(false)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _finger_index == -1:
				_mouse_held = true
				_set_held(true)
				accept_event()
			elif not mb.pressed and _mouse_held:
				_mouse_held = false
				_set_held(false)
				accept_event()

func _input(event: InputEvent) -> void:
	if _finger_index != -1 and event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if (not st.pressed or st.canceled) and st.index == _finger_index:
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
	var lit := is_held or _icon_active
	add_theme_stylebox_override("panel", _style_pressed if lit else _style_normal)
	if _icon_node != null:
		var ico := _icon_node as HudIconDrawer
		if _icon_speaking:
			ico.icon_color = Color(0.55, 1.0, 0.78, 1.0)
		elif lit:
			ico.icon_color = Color(1.0, 1.0, 1.0, 1.0)
		else:
			ico.icon_color = Color(0.95, 0.98, 1.0, 0.92)
	if _label != null:
		_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.98) if lit else Color(0.97, 0.98, 1.0, 0.90))
	set_range_dots(_range_dots)
