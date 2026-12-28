class_name TouchScrollHelper
extends Node

## Memperbaiki bug gulir (scroll) pada Android & desktop untuk semua ScrollContainer.
## - Drag > threshold memindahkan scroll_vertical / scroll_horizontal 1:1 dengan jari.
## - Melepas jari setelah drag menambahkan efek inersia halus & memblokir klik tombol yang tidak sengaja.
## - Tap singkat (< threshold) tetap meneruskan klik ke Button di dalam ScrollContainer.

const DRAG_THRESHOLD_PX := 28.0
const FRICTION := 5.5

var scroll: ScrollContainer = null
var horizontal: bool = false

var _active_finger: int = -1
var _mouse_down: bool = false
var _start_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _vel: float = 0.0
var _last_drag_msec: int = 0
var _block_click_until_msec: int = 0

static func attach(target: ScrollContainer, allow_horizontal: bool = false) -> TouchScrollHelper:
	if target == null:
		return null
	for child: Node in target.get_children():
		if child is TouchScrollHelper:
			return child as TouchScrollHelper
	var helper := TouchScrollHelper.new()
	helper.name = "TouchScrollHelper"
	helper.scroll = target
	helper.horizontal = allow_horizontal
	target.follow_focus = false
	if allow_horizontal:
		target.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	else:
		target.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	target.add_child(helper)
	return helper

func _ready() -> void:
	set_process(true)
	set_process_input(true)

func _is_inside_scroll(pos: Vector2) -> bool:
	if scroll == null or not is_instance_valid(scroll) or not scroll.is_inside_tree():
		return false
	if not scroll.visible or not scroll.is_visible_in_tree():
		return false
	return scroll.get_global_rect().has_point(pos)

func _can_scroll() -> bool:
	if scroll == null or not is_instance_valid(scroll):
		return false
	if horizontal:
		var hbar := scroll.get_h_scroll_bar()
		return hbar != null and hbar.max_value > hbar.page + 2.0
	var vbar := scroll.get_v_scroll_bar()
	return vbar != null and vbar.max_value > vbar.page + 2.0

func _mark_handled() -> void:
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()

func _input(event: InputEvent) -> void:
	if scroll == null or not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
		_active_finger = -1
		_mouse_down = false
		_dragging = false
		_vel = 0.0
		_block_click_until_msec = 0
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_block_click_until_msec = 0
			if _active_finger == -1 and _is_inside_scroll(st.position):
				_active_finger = st.index
				_start_pos = st.position
				_last_pos = st.position
				_dragging = false
				_vel = 0.0
				_last_drag_msec = Time.get_ticks_msec()
		elif st.index == _active_finger:
			var was_dragging := _dragging
			_active_finger = -1
			_dragging = false
			if was_dragging:
				_block_click_until_msec = Time.get_ticks_msec() + 140
				_mark_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _active_finger:
			_handle_drag(sd.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _block_click_until_msec > 0:
				if Time.get_ticks_msec() <= _block_click_until_msec:
					_block_click_until_msec = 0
					_mark_handled()
				else:
					_block_click_until_msec = 0
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and _is_inside_scroll(mb.position):
			if _can_scroll():
				_apply_delta(84.0)
				_mark_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and _is_inside_scroll(mb.position):
			if _can_scroll():
				_apply_delta(-84.0)
				_mark_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_block_click_until_msec = 0
				if _is_inside_scroll(mb.position):
					_mouse_down = true
					_start_pos = mb.position
					_last_pos = mb.position
					_dragging = false
					_vel = 0.0
					_last_drag_msec = Time.get_ticks_msec()
			elif _mouse_down:
				var was_dragging := _dragging
				_mouse_down = false
				_dragging = false
				if was_dragging:
					_mark_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == -1:
			return
		if _mouse_down:
			_handle_drag(mm.position)

func _handle_drag(cur_pos: Vector2) -> void:
	if not _can_scroll():
		return
	var total := cur_pos - _start_pos
	if not _dragging:
		var main_dist: float = absf(total.x) if horizontal else absf(total.y)
		var cross_dist: float = absf(total.y) if horizontal else absf(total.x)
		if main_dist >= DRAG_THRESHOLD_PX and main_dist >= cross_dist * 1.15:
			_dragging = true
			_last_pos = cur_pos
			_release_focus_in_scroll()
		else:
			return

	var delta_vec := cur_pos - _last_pos
	_last_pos = cur_pos
	var delta_px: float = delta_vec.x if horizontal else delta_vec.y
	var now_ms := Time.get_ticks_msec()
	var dt := maxf(0.008, float(now_ms - _last_drag_msec) / 1000.0)
	_last_drag_msec = now_ms

	_apply_delta(delta_px)
	_vel = clampf(lerpf(_vel, delta_px / dt, 0.55), -2600.0, 2600.0)
	_mark_handled()

func _apply_delta(delta_px: float) -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	if horizontal:
		var bar := scroll.get_h_scroll_bar()
		var max_v: float = maxf(0.0, bar.max_value - bar.page) if bar != null else 0.0
		scroll.scroll_horizontal = int(clampf(float(scroll.scroll_horizontal) - delta_px, 0.0, max_v))
	else:
		var bar := scroll.get_v_scroll_bar()
		var max_v: float = maxf(0.0, bar.max_value - bar.page) if bar != null else 0.0
		scroll.scroll_vertical = int(clampf(float(scroll.scroll_vertical) - delta_px, 0.0, max_v))

func _release_focus_in_scroll() -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var f := vp.gui_get_focus_owner()
	if f != null and scroll.is_ancestor_of(f):
		f.release_focus()

func _process(delta: float) -> void:
	if _dragging or _active_finger != -1 or _mouse_down:
		return
	if absf(_vel) < 8.0:
		_vel = 0.0
		return
	_apply_delta(_vel * delta)
	_vel *= exp(-FRICTION * delta)
