class_name NusantaraStatusRing
extends Control

## Indikator status melingkar bergaya RP modern untuk HUD kiri bawah:
## mendukung ikon vektor tajam (darah, armor, lapar, haus, O2, mic, radio),
## progress arc halus dengan ujung membulat, dan interaksi sentuh opsional.

signal ring_pressed()
signal ring_hold_changed(is_held: bool)

@export var icon_kind: String = "heart":
	set(v):
		icon_kind = v
		queue_redraw()

@export var accent_color: Color = Color(0.95, 0.25, 0.36, 1.0):
	set(v):
		accent_color = v
		queue_redraw()

@export var value: float = 100.0:
	set(v):
		var nv := clampf(v, 0.0, 100.0)
		if absf(nv - value) > 0.01:
			value = nv
			set_process(true)
			queue_redraw()

@export var interactive: bool = false:
	set(v):
		interactive = v
		mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE

@export var hold_mode: bool = false
@export var active_state: bool = false:
	set(v):
		if active_state != v:
			active_state = v
			queue_redraw()

@export var speaking_state: bool = false:
	set(v):
		if speaking_state != v:
			speaking_state = v
			set_process(v or _should_pulse())
			queue_redraw()

@export var pulse_low: bool = true

var _display_value: float = 100.0
var _pulse_t: float = 0.0
var _pressed: bool = false
var _finger_idx: int = -1

func _ready() -> void:
	_display_value = value
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	set_process(false)
	queue_redraw()

func set_value_immediate(v: float) -> void:
	var nv := clampf(v, 0.0, 100.0)
	value = nv
	_display_value = nv
	queue_redraw()

func _should_pulse() -> bool:
	return pulse_low and (icon_kind in ["heart", "food", "water", "oxygen"]) and value > 0.0 and value <= 25.0

func _process(delta: float) -> void:
	var need_redraw := false
	var diff := value - _display_value
	if absf(diff) > 0.15:
		_display_value += diff * clampf(delta * 10.0, 0.0, 1.0)
		need_redraw = true
	else:
		_display_value = value

	if speaking_state or _should_pulse():
		_pulse_t += delta
		need_redraw = true
	elif absf(diff) <= 0.15:
		_pulse_t = 0.0
		set_process(false)

	if need_redraw:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _finger_idx == -1:
			_finger_idx = te.index
			_set_pressed(true)
			accept_event()
		elif (not te.pressed) and te.index == _finger_idx:
			_finger_idx = -1
			_set_pressed(false)
			ring_pressed.emit()
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _finger_idx == -1:
				_set_pressed(true)
				accept_event()
			elif (not mb.pressed) and _pressed:
				_set_pressed(false)
				ring_pressed.emit()
				accept_event()

func _set_pressed(p: bool) -> void:
	if _pressed == p:
		return
	_pressed = p
	if hold_mode:
		ring_hold_changed.emit(p)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		if _pressed:
			_finger_idx = -1
			_set_pressed(false)

func _draw() -> void:
	var c := size * 0.5
	var min_dim := minf(size.x, size.y)
	if min_dim <= 8.0:
		return

	var outer_r := min_dim * 0.48
	var ring_w := maxf(3.8, min_dim * 0.095)
	var arc_r := outer_r - ring_w * 0.65

	var pulse_boost := 0.0
	if _should_pulse():
		pulse_boost = 0.5 + 0.5 * sin(_pulse_t * 6.5)
	elif speaking_state:
		pulse_boost = 0.5 + 0.5 * sin(_pulse_t * 10.0)

	# Latar lingkaran gelap solid lembut seperti referensi HUD RP
	var bg_col := Color(0.055, 0.068, 0.095, 0.90)
	if _pressed:
		bg_col = Color(0.11, 0.14, 0.20, 0.96)
	elif active_state and (icon_kind == "radio" or icon_kind == "mic"):
		bg_col = Color(accent_color.r * 0.20, accent_color.g * 0.20, accent_color.b * 0.20, 0.94)
	draw_circle(c, outer_r, bg_col)

	# Border halus bagian luar
	var rim_col := Color(0.24, 0.27, 0.34, 0.62)
	if speaking_state:
		rim_col = Color(accent_color.r, accent_color.g, accent_color.b, 0.55 + 0.35 * pulse_boost)
	elif _should_pulse():
		rim_col = Color(accent_color.r, accent_color.g, accent_color.b, 0.45 + 0.45 * pulse_boost)
	draw_arc(c, outer_r, 0.0, TAU, 48, rim_col, 1.5, true)

	# Track abu gelap di bawah progress arc
	var track_col := Color(0.18, 0.21, 0.28, 0.92)
	draw_arc(c, arc_r, 0.0, TAU, 48, track_col, ring_w, true)

	# Progress arc melingkar (mulai dari jam 12 searah jarum jam)
	var frac := clampf(_display_value / 100.0, 0.0, 1.0)
	var draw_col := accent_color
	if _should_pulse():
		draw_col = accent_color.lerp(Color(1.0, 0.9, 0.9, 1.0), 0.25 * pulse_boost)
	if frac > 0.005:
		var start_ang := -PI * 0.5
		var end_ang := start_ang + TAU * frac
		var segs := maxi(10, int(48.0 * frac))
		draw_arc(c, arc_r, start_ang, end_ang, segs, draw_col, ring_w, true)
		var cap_r := ring_w * 0.5
		draw_circle(c + Vector2(cos(start_ang), sin(start_ang)) * arc_r, cap_r, draw_col)
		draw_circle(c + Vector2(cos(end_ang), sin(end_ang)) * arc_r, cap_r, draw_col)

	# Ikon vektor tengah
	var icon_col := accent_color
	if icon_kind == "mic":
		icon_col = Color(0.96, 0.98, 1.0, 0.96) if (active_state or speaking_state) else Color(0.76, 0.82, 0.90, 0.88)
	elif icon_kind == "radio":
		icon_col = accent_color if active_state else Color(accent_color.r, accent_color.g, accent_color.b, 0.72)
	elif frac <= 0.01:
		icon_col = Color(accent_color.r, accent_color.g, accent_color.b, 0.45)

	var s := min_dim * 0.23
	match icon_kind:
		"heart":
			_draw_heart(c, s, icon_col)
		"shield":
			_draw_shield(c, s, icon_col)
		"food":
			_draw_food(c, s, icon_col)
		"water":
			_draw_water(c, s, icon_col)
		"oxygen":
			_draw_oxygen(c, s, icon_col)
		"mic":
			_draw_mic_wave(c, s, icon_col, speaking_state)
		"radio":
			_draw_radio(c, s, icon_col)

func _draw_heart(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0.0, s * 0.88),
		c + Vector2(-s * 0.92, -s * 0.02),
		c + Vector2(-s * 0.96, -s * 0.48),
		c + Vector2(-s * 0.56, -s * 0.86),
		c + Vector2(-s * 0.14, -s * 0.72),
		c + Vector2(0.0, -s * 0.44),
		c + Vector2(s * 0.14, -s * 0.72),
		c + Vector2(s * 0.56, -s * 0.86),
		c + Vector2(s * 0.96, -s * 0.48),
		c + Vector2(s * 0.92, -s * 0.02),
	])
	draw_colored_polygon(pts, col)

func _draw_shield(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0.0, -s * 0.95),
		c + Vector2(s * 0.78, -s * 0.60),
		c + Vector2(s * 0.72, s * 0.12),
		c + Vector2(s * 0.40, s * 0.62),
		c + Vector2(0.0, s * 0.94),
		c + Vector2(-s * 0.40, s * 0.62),
		c + Vector2(-s * 0.72, s * 0.12),
		c + Vector2(-s * 0.78, -s * 0.60),
	])
	draw_colored_polygon(pts, col)

func _draw_food(c: Vector2, s: float, col: Color) -> void:
	var lw := maxf(1.8, s * 0.18)
	# Garpu di kiri
	var fx := c.x - s * 0.36
	draw_line(Vector2(fx, c.y + s * 0.88), Vector2(fx, c.y - s * 0.14), col, lw, true)
	draw_line(Vector2(fx - s * 0.22, c.y - s * 0.84), Vector2(fx - s * 0.22, c.y - s * 0.20), col, lw * 0.85, true)
	draw_line(Vector2(fx, c.y - s * 0.84), Vector2(fx, c.y - s * 0.18), col, lw * 0.85, true)
	draw_line(Vector2(fx + s * 0.22, c.y - s * 0.84), Vector2(fx + s * 0.22, c.y - s * 0.20), col, lw * 0.85, true)
	draw_line(Vector2(fx - s * 0.22, c.y - s * 0.20), Vector2(fx + s * 0.22, c.y - s * 0.20), col, lw * 0.85, true)
	# Pisau di kanan
	var kx := c.x + s * 0.36
	draw_line(Vector2(kx, c.y + s * 0.88), Vector2(kx, c.y - s * 0.84), col, lw, true)
	var blade := PackedVector2Array([
		Vector2(kx, c.y - s * 0.86),
		Vector2(kx + s * 0.26, c.y - s * 0.38),
		Vector2(kx + s * 0.26, c.y + s * 0.10),
		Vector2(kx, c.y + s * 0.14),
	])
	draw_colored_polygon(blade, col)

func _draw_water(c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0.0, -s * 0.96),
		c + Vector2(s * 0.44, -s * 0.20),
		c + Vector2(s * 0.66, s * 0.26),
		c + Vector2(s * 0.50, s * 0.72),
		c + Vector2(0.0, s * 0.92),
		c + Vector2(-s * 0.50, s * 0.72),
		c + Vector2(-s * 0.66, s * 0.26),
		c + Vector2(-s * 0.44, -s * 0.20),
	])
	draw_colored_polygon(pts, col)

func _draw_oxygen(c: Vector2, s: float, col: Color) -> void:
	var lw := maxf(1.8, s * 0.18)
	draw_arc(c + Vector2(-s * 0.16, s * 0.12), s * 0.56, 0.0, TAU, 24, col, lw, true)
	draw_circle(c + Vector2(s * 0.48, -s * 0.44), s * 0.26, col)
	draw_circle(c + Vector2(-s * 0.32, -s * 0.04), s * 0.12, Color(1, 1, 1, 0.72))

func _draw_mic_wave(c: Vector2, s: float, col: Color, anim: bool) -> void:
	# 5 batang equalizer/gelombang suara bersih seperti ikon paling kanan pada referensi
	var heights := [0.34, 0.68, 0.98, 0.68, 0.34]
	var step := s * 0.40
	var bw := maxf(2.0, s * 0.20)
	for i in range(5):
		var h: float = float(heights[i])
		if anim:
			h = clampf(h * (0.65 + 0.52 * absf(sin(_pulse_t * 11.0 + float(i) * 1.15))), 0.24, 1.05)
		var x := c.x + (float(i) - 2.0) * step
		var half_h := s * h * 0.88
		draw_line(Vector2(x, c.y - half_h), Vector2(x, c.y + half_h), col, bw, true)
		draw_circle(Vector2(x, c.y - half_h), bw * 0.5, col)
		draw_circle(Vector2(x, c.y + half_h), bw * 0.5, col)

func _draw_radio(c: Vector2, s: float, col: Color) -> void:
	var lw := maxf(1.8, s * 0.17)
	# Titik pusat pemancar + 2 gelombang radio kiri/kanan + antena bawah
	draw_circle(c + Vector2(0.0, -s * 0.08), s * 0.22, col)
	draw_line(c + Vector2(0.0, s * 0.12), c + Vector2(0.0, s * 0.86), col, lw, true)
	draw_line(c + Vector2(-s * 0.30, s * 0.86), c + Vector2(s * 0.30, s * 0.86), col, lw, true)
	draw_arc(c + Vector2(0.0, -s * 0.08), s * 0.52, -0.78, 0.78, 12, col, lw, true)
	draw_arc(c + Vector2(0.0, -s * 0.08), s * 0.52, PI - 0.78, PI + 0.78, 12, col, lw, true)
	draw_arc(c + Vector2(0.0, -s * 0.08), s * 0.86, -0.72, 0.72, 14, col, lw * 0.85, true)
	draw_arc(c + Vector2(0.0, -s * 0.08), s * 0.86, PI - 0.72, PI + 0.72, 14, col, lw * 0.85, true)
