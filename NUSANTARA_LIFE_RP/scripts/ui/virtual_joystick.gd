class_name NusantaraJoystick
extends Control

## Virtual Joystick Fleksibel (Floating) Multi-Touch untuk HP Android.
## Titik pusat muncul mengikuti sentuhan pertama di area kiri layar tanpa bentrok
## dengan tombol Lari/Lompat maupun geser kamera di sisi kanan layar.

signal joystick_moved(output: Vector2)

@export var max_radius: float = 98.0
@export var deadzone: float = 0.12

var _finger_index: int = -1
var _mouse_active: bool = false
var _origin: Vector2 = Vector2.ZERO
var _rest_origin: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _output: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_recalc_rest_origin()
	resized.connect(_recalc_rest_origin)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_reset_stick()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_stick()

func _recalc_rest_origin() -> void:
	var pad_x := clampf(max_radius + 42.0, 96.0, maxf(96.0, size.x * 0.50))
	var pad_y := clampf(size.y - max_radius - 42.0, minf(size.y * 0.55, maxf(96.0, size.y - 96.0)), maxf(96.0, size.y - 96.0))
	_rest_origin = Vector2(pad_x, pad_y)
	if _finger_index == -1 and not _mouse_active:
		_origin = _rest_origin
	queue_redraw()

func _clamp_origin(pos: Vector2) -> Vector2:
	var margin := clampf(max_radius * 0.65, 48.0, 80.0)
	var max_x := maxf(margin, size.x - margin)
	var max_y := maxf(margin, size.y - margin)
	return Vector2(clampf(pos.x, margin, max_x), clampf(pos.y, margin, max_y))

func get_output() -> Vector2:
	return _output

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _finger_index == -1:
			_finger_index = st.index
			_origin = _clamp_origin(st.position)
			_update_stick(st.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _finger_index == -1:
			_mouse_active = true
			_origin = _clamp_origin(mb.position)
			_update_stick(mb.position)
			accept_event()

func _input(event: InputEvent) -> void:
	# Semua perpindahan & pelepasan jari aktif diproses di SATU jalur (_input)
	# agar tidak double-fire saat jari bergerak atau keluar dari area Control.
	if _finger_index != -1:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if not st.pressed and st.index == _finger_index:
				_reset_stick()
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.index == _finger_index:
				var local_pos := get_global_transform_with_canvas().affine_inverse() * sd.position
				_update_stick(local_pos)
	elif _mouse_active:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device != -1 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_reset_stick()
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != -1:
				var local_m := get_global_transform_with_canvas().affine_inverse() * mm.position
				_update_stick(local_m)

func _update_stick(local_pos: Vector2) -> void:
	var delta := local_pos - _origin
	var dist := delta.length()
	if dist > max_radius:
		delta = delta.normalized() * max_radius

	_knob_offset = delta
	var norm := delta / maxf(max_radius, 1.0)
	var norm_len := norm.length()
	if norm_len < deadzone:
		_output = Vector2.ZERO
	else:
		var scaled := clampf((norm_len - deadzone) / maxf(1.0 - deadzone, 0.001), 0.0, 1.0)
		_output = norm.normalized() * scaled

	emit_signal("joystick_moved", _output)
	queue_redraw()

func _reset_stick() -> void:
	if _finger_index == -1 and not _mouse_active and _output == Vector2.ZERO and _knob_offset == Vector2.ZERO:
		return
	_finger_index = -1
	_mouse_active = false
	_origin = _rest_origin
	_knob_offset = Vector2.ZERO
	_output = Vector2.ZERO
	emit_signal("joystick_moved", _output)
	queue_redraw()

func _draw() -> void:
	var active := (_finger_index != -1 or _mouse_active)
	var draw_center := _origin if active else _rest_origin
	var bg_alpha := 0.28 if active else 0.14
	var ring_alpha := 0.56 if active else 0.26
	var inner_alpha := 0.16 if active else 0.07

	# Lingkaran dasar semi-transparan mengikuti posisi sentuh saat aktif
	draw_circle(draw_center, max_radius, Color(0.06, 0.09, 0.15, bg_alpha))
	draw_arc(draw_center, max_radius, 0.0, TAU, 48, Color(0.96, 0.62, 0.04, ring_alpha), 2.5, true)
	draw_arc(draw_center, max_radius * 0.52, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, inner_alpha), 1.5, true)

	# Knob tengah
	var knob_pos := draw_center + _knob_offset
	var knob_col := Color(0.96, 0.62, 0.04, 0.78) if active else Color(0.92, 0.95, 0.99, 0.34)
	draw_circle(knob_pos, 38.0 if active else 34.0, knob_col)
	draw_arc(knob_pos, 38.0 if active else 34.0, 0.0, TAU, 32, Color(0.05, 0.07, 0.11, 0.52 if active else 0.32), 2.0, true)
