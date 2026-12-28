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
	return btn.get_global_rect().grow(RELEASE_PAD_PX).has_point(global_pos)

func _set_visual_pressed(is_down: bool) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if is_down:
		btn.modulate = Color(0.80, 0.90, 1.0, 1.0)
	else:
		btn.modulate = _base_modulate

func _cancel_press() -> void:
	_active_finger = -1
	_mouse_down = false
	_set_visual_pressed(false)

func _fire_pressed() -> void:
	if btn != null and is_instance_valid(btn) and not btn.disabled:
		btn.emit_signal("pressed")

func _on_gui_input(event: InputEvent) -> void:
	if not _is_usable():
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _active_finger == -1:
			_active_finger = st.index
			_press_origin = st.position
			_set_visual_pressed(true)
			btn.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			# Blokir mouse sintetis dari emulate_mouse_from_touch
			btn.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _active_finger == -1:
			_mouse_down = true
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
		if mb.device != -1 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var fire := _is_near_button(mb.position)
			_cancel_press()
			if fire:
				_fire_pressed()
