class_name MultiTouchButtonHelper
extends Node

## Mengubah BaseButton / Button standar Godot menjadi tombol Multi-Touch sejati di Android.
## Di Godot 4.3 dengan emulate_mouse_from_touch=true, Button biasa hanya membaca 1 jari
## (jari #0). Helper ini melacak indeks jari (st.index) secara mandiri sehingga LOMPAT,
## JONGKOK, PUKUL, TEMBAK, RELOAD, INTERAKSI, TAS, dll. dapat ditekan bersamaan sambil
## menahan Joystick, Sprint, Mic, atau memutar kamera!

const RELEASE_PAD_PX := 26.0

var btn: BaseButton = null
var _active_finger: int = -1
var _mouse_down: bool = false
var _mouse_emulated: bool = false
var _last_touch_msec: int = -1000
var _last_touch_frame: int = -1
var _last_fire_msec: int = -1000
var _press_origin: Vector2 = Vector2.ZERO
var _base_modulate: Color = Color.WHITE

static func attach(target: BaseButton) -> MultiTouchButtonHelper:
	if target == null:
		return null
	for c: Node in target.get_children():
		if c is MultiTouchButtonHelper:
			return c as MultiTouchButtonHelper
	var h := MultiTouchButtonHelper.new()
	h.name = "MultiTouchButtonHelper"
	h.btn = target
	h._base_modulate = target.modulate
	# Matikan pemrosesan mouse sintetis tunggal bawaan BaseButton (cegah double-fire & kunci 1 jari)
	target.button_mask = 0
	target.focus_mode = Control.FOCUS_NONE
	target.add_child(h)
	target.gui_input.connect(h._on_gui_input)
	return h

func _ready() -> void:
	set_process_input(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_cancel_press()

func _is_usable() -> bool:
	return btn != null and is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled

func _is_near_button(global_pos: Vector2) -> bool:
	if btn == null or not is_instance_valid(btn):
		return false
	var inv := btn.get_global_transform_with_canvas().affine_inverse()
	var local_pos := inv * global_pos
	return Rect2(Vector2.ZERO, btn.size).grow(RELEASE_PAD_PX).has_point(local_pos)

func _set_visual_pressed(is_down: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var cur_a := btn.modulate.a
	if is_down:
		btn.modulate = Color(0.80, 0.90, 1.0, cur_a)
	else:
		btn.modulate = Color(_base_modulate.r, _base_modulate.g, _base_modulate.b, cur_a)

func _cancel_press() -> void:
	_active_finger = -1
	_mouse_down = false
	_mouse_emulated = false
	_set_visual_pressed(false)

func _fire_pressed() -> void:
	if btn != null and is_instance_valid(btn) and not btn.disabled:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_fire_msec < 80:
			return
		_last_fire_msec = now_ms
		btn.emit_signal("pressed")

func _on_gui_input(event: InputEvent) -> void:
	if not _is_usable():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _active_finger == -1:
			_active_finger = st.index
			_last_touch_msec = Time.get_ticks_msec()
			_last_touch_frame = Engine.get_process_frames()
			_press_origin = st.position
			_set_visual_pressed(true)
			btn.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
			return
		if mb.device == -1:
			# Cegah double-fire hanya jika tombol INI benar-benar baru menerima InputEventScreenTouch.
			var same_frame_touch := (_last_touch_frame == Engine.get_process_frames())
			if _active_finger != -1 or same_frame_touch or (Time.get_ticks_msec() - _last_touch_msec) < 180:
				btn.accept_event()
				return
			_mouse_down = true
			_mouse_emulated = true
			_press_origin = mb.position
			_set_visual_pressed(true)
			btn.accept_event()
		elif _active_finger == -1:
			_mouse_down = true
			_mouse_emulated = false
			_press_origin = mb.position
			_set_visual_pressed(true)
			btn.accept_event()

func _input(event: InputEvent) -> void:
	if _active_finger == -1 and not _mouse_down:
		return
	if btn == null or not is_instance_valid(btn) or not btn.is_visible_in_tree():
		_cancel_press()
		return

	if _active_finger != -1 and event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.index == _active_finger and (not st.pressed or st.canceled):
			var fire := (not st.canceled) and _is_near_button(st.position)
			_cancel_press()
			if fire:
				_fire_pressed()
	elif _mouse_down and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var match_dev := (_mouse_emulated and mb.device == -1) or (not _mouse_emulated and mb.device != -1)
		if match_dev and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var fire := _is_near_button(mb.position)
			_cancel_press()
			if fire:
				_fire_pressed()
