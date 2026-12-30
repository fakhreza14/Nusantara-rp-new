class_name HudIconDrawer
extends Control

## Helper & Control untuk menggambar seluruh ikon HUD game secara vektor tajam
## (anti-pecah di semua resolusi Android) tanpa bergantung pada file PNG eksternal.

@export var icon_kind: String = "menu":
	set(v):
		icon_kind = v
		queue_redraw()
@export var icon_color: Color = Color(0.96, 0.98, 1.0, 0.96):
	set(v):
		icon_color = v
		queue_redraw()
@export var icon_scale: float = 0.66:
	set(v):
		icon_scale = v
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var s := minf(size.x, size.y) * icon_scale
	draw_icon(self, icon_kind, size * 0.5, s, icon_color)

## Pasang badge ikon ke Button standar (hapus teks lama, jadikan tombol ikon bersih)
static func apply_to_button(btn: Button, kind: String, col: Color = Color(0.96, 0.98, 1.0, 0.96), scale_ratio: float = 0.66, circular: bool = true, accent: Color = Color(0.96, 0.62, 0.04, 1.0), active: bool = false) -> HudIconDrawer:
	if btn == null:
		return null
	btn.text = ""
	btn.tooltip_text = kind.capitalize()
	style_glass_button(btn, circular, accent, active)
	var existing := btn.get_node_or_null("HudIcon") as HudIconDrawer
	if existing != null:
		existing.icon_kind = kind
		existing.icon_color = col
		existing.icon_scale = scale_ratio
		return existing
	var ico := HudIconDrawer.new()
	ico.name = "HudIcon"
	ico.icon_kind = kind
	ico.icon_color = col
	ico.icon_scale = scale_ratio
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(ico)
	return ico

static func style_glass_button(btn: Button, circular: bool = true, accent: Color = Color(0.96, 0.62, 0.04, 1.0), active: bool = false) -> void:
	if btn == null:
		return
	var r := int(round(minf(btn.custom_minimum_size.x, btn.custom_minimum_size.y) * 0.5)) if circular else 14
	if r < 10:
		r = 28 if circular else 12
	var bg_norm := Color(accent.r, accent.g, accent.b, 0.42) if active else Color(0.05, 0.08, 0.14, 0.46)
	var bdr_norm := Color(accent.r, accent.g, accent.b, 0.95) if active else Color(1.0, 1.0, 1.0, 0.24)
	var bg_hov := Color(accent.r, accent.g, accent.b, 0.56) if active else Color(0.10, 0.15, 0.24, 0.60)
	var bg_prs := Color(accent.r, accent.g, accent.b, 0.72)

	var sb_n := _make_sb(bg_norm, bdr_norm, r, 2)
	var sb_h := _make_sb(bg_hov, Color(accent.r, accent.g, accent.b, 0.85), r, 2)
	var sb_p := _make_sb(bg_prs, Color(1.0, 1.0, 1.0, 0.88), r, 3)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_n)
	btn.add_theme_stylebox_override("disabled", _make_sb(Color(0.04, 0.06, 0.10, 0.26), Color(1.0, 1.0, 1.0, 0.08), r, 1))

static func _make_sb(bg: Color, bdr: Color, radius: int, bw: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	sb.shadow_size = 6
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

static func _draw_closed(canvas: CanvasItem, pts: PackedVector2Array, col: Color, width: float) -> void:
	if pts.size() < 2:
		return
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, col, width, true)

static func draw_icon(canvas: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	if s <= 2.0:
		return
	var w := maxf(2.2, s * 0.10)
	var shadow := Color(0.0, 0.0, 0.0, col.a * 0.36)
	var sc := c + Vector2(0.0, maxf(1.5, s * 0.04))

	# Bayangan tipis untuk keterbacaan di atas latar terang siang hari
	if col.a > 0.25:
		_draw_shape(canvas, kind, sc, s, w, shadow)
	_draw_shape(canvas, kind, c, s, w, col)

static func _draw_shape(canvas: CanvasItem, kind: String, c: Vector2, s: float, w: float, col: Color) -> void:
	match kind:
		"sprint":
			# Siluet pelari + 2 garis kecepatan di belakang
			canvas.draw_circle(c + Vector2(s*0.16, -s*0.30), s*0.11, col)
			canvas.draw_line(c + Vector2(s*0.10, -s*0.17), c + Vector2(-s*0.04, s*0.06), col, w * 1.35, true)
			# Lengan
			canvas.draw_line(c + Vector2(s*0.06, -s*0.10), c + Vector2(s*0.26, -s*0.04), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(s*0.26, -s*0.04), c + Vector2(s*0.32, -s*0.14), col, w * 0.9, true)
			canvas.draw_line(c + Vector2(s*0.06, -s*0.10), c + Vector2(-s*0.14, -s*0.06), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(-s*0.14, -s*0.06), c + Vector2(-s*0.20, s*0.06), col, w * 0.9, true)
			# Kaki
			canvas.draw_line(c + Vector2(-s*0.04, s*0.06), c + Vector2(s*0.18, s*0.16), col, w * 1.15, true)
			canvas.draw_line(c + Vector2(s*0.18, s*0.16), c + Vector2(s*0.12, s*0.36), col, w * 1.1, true)
			canvas.draw_line(c + Vector2(-s*0.04, s*0.06), c + Vector2(-s*0.20, s*0.20), col, w * 1.15, true)
			canvas.draw_line(c + Vector2(-s*0.20, s*0.20), c + Vector2(-s*0.34, s*0.26), col, w * 1.1, true)
			# Speed lines
			canvas.draw_line(c + Vector2(-s*0.42, -s*0.16), c + Vector2(-s*0.22, -s*0.16), col, w * 0.72, true)
			canvas.draw_line(c + Vector2(-s*0.46, 0.0), c + Vector2(-s*0.28, 0.0), col, w * 0.72, true)

		"jump":
			# Orang melompat + panah ke atas
			canvas.draw_circle(c + Vector2(s*0.04, -s*0.28), s*0.10, col)
			canvas.draw_line(c + Vector2(s*0.02, -s*0.15), c + Vector2(-s*0.02, s*0.08), col, w * 1.3, true)
			canvas.draw_line(c + Vector2(0.0, -s*0.09), c + Vector2(s*0.22, -s*0.24), col, w * 0.98, true)
			canvas.draw_line(c + Vector2(0.0, -s*0.09), c + Vector2(-s*0.20, -s*0.20), col, w * 0.98, true)
			canvas.draw_line(c + Vector2(-s*0.02, s*0.08), c + Vector2(s*0.18, s*0.20), col, w * 1.1, true)
			canvas.draw_line(c + Vector2(s*0.18, s*0.20), c + Vector2(s*0.08, s*0.34), col, w * 1.05, true)
			canvas.draw_line(c + Vector2(-s*0.02, s*0.08), c + Vector2(-s*0.22, s*0.26), col, w * 1.1, true)
			# Chevron naik
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.34, s*0.06),
				c + Vector2(-s*0.26, -s*0.04),
				c + Vector2(-s*0.18, s*0.06),
			]), col, w * 0.78, true)

		"crouch":
			# Siluet jongkok merunduk + chevron turun
			canvas.draw_circle(c + Vector2(s*0.12, -s*0.12), s*0.10, col)
			canvas.draw_line(c + Vector2(s*0.06, -s*0.01), c + Vector2(-s*0.10, s*0.14), col, w * 1.3, true)
			canvas.draw_line(c + Vector2(s*0.03, s*0.04), c + Vector2(s*0.22, s*0.14), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(-s*0.10, s*0.14), c + Vector2(s*0.08, s*0.22), col, w * 1.12, true)
			canvas.draw_line(c + Vector2(s*0.08, s*0.22), c + Vector2(-s*0.04, s*0.35), col, w * 1.08, true)
			canvas.draw_line(c + Vector2(-s*0.10, s*0.14), c + Vector2(-s*0.22, s*0.32), col, w * 1.1, true)
			# Garis lantai + chevron turun
			canvas.draw_line(c + Vector2(-s*0.34, s*0.38), c + Vector2(s*0.34, s*0.38), col, w * 0.72, true)
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.24, -s*0.26),
				c + Vector2(-s*0.14, -s*0.16),
				c + Vector2(-s*0.04, -s*0.26),
			]), col, w * 0.78, true)

		"punch":
			# Kepalan tinju tegas
			var palm := PackedVector2Array([
				c + Vector2(-s*0.28, -s*0.08),
				c + Vector2(s*0.26, -s*0.08),
				c + Vector2(s*0.30, s*0.10),
				c + Vector2(s*0.18, s*0.24),
				c + Vector2(-s*0.18, s*0.24),
				c + Vector2(-s*0.28, s*0.12),
			])
			canvas.draw_colored_polygon(palm, col)
			# Jari-jari di atas
			for i in range(4):
				var fx := -s*0.21 + float(i) * s*0.135
				canvas.draw_rect(Rect2(c.x + fx, c.y - s*0.24, s*0.11, s*0.19), col, true)
				canvas.draw_line(c + Vector2(fx, -s*0.08), c + Vector2(fx, -s*0.22), Color(0, 0, 0, col.a * 0.28), maxf(1.2, w * 0.42), true)
			# Pergelangan
			canvas.draw_rect(Rect2(c.x - s*0.16, c.y + s*0.22, s*0.32, s*0.14), col, true)

		"shoot":
			# Crosshair / bidikan presisi
			canvas.draw_arc(c, s*0.28, 0.0, TAU, 28, col, w * 1.0, true)
			canvas.draw_circle(c, s*0.055, col)
			canvas.draw_line(c + Vector2(0, -s*0.42), c + Vector2(0, -s*0.16), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(0, s*0.16), c + Vector2(0, s*0.42), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(-s*0.42, 0), c + Vector2(-s*0.16, 0), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(s*0.16, 0), c + Vector2(s*0.42, 0), col, w * 1.0, true)

		"reload":
			# Panah melingkar reload
			canvas.draw_arc(c, s*0.28, 0.35, TAU - 0.85, 24, col, w * 1.05, true)
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(s*0.12, -s*0.36),
				c + Vector2(s*0.36, -s*0.16),
				c + Vector2(s*0.08, -s*0.12),
			]), col)

		"mic":
			# Mikrofon kapsul + dudukan U + kaki
			var cap_w := s * 0.24
			var cap_h := s * 0.34
			canvas.draw_circle(c + Vector2(0, -s*0.22), cap_w * 0.5, col)
			canvas.draw_rect(Rect2(c.x - cap_w*0.5, c.y - s*0.22, cap_w, cap_h*0.65), col, true)
			canvas.draw_circle(c + Vector2(0, -s*0.01), cap_w * 0.5, col)
			canvas.draw_arc(c + Vector2(0, -s*0.02), s*0.24, 0.05, PI - 0.05, 18, col, w * 1.0, true)
			canvas.draw_line(c + Vector2(0, s*0.22), c + Vector2(0, s*0.38), col, w * 1.05, true)
			canvas.draw_line(c + Vector2(-s*0.18, s*0.38), c + Vector2(s*0.18, s*0.38), col, w * 1.1, true)

		"radio":
			# Pemancar radio / HT + gelombang kiri & kanan
			canvas.draw_circle(c + Vector2(0.0, -s*0.04), s*0.11, col)
			canvas.draw_line(c + Vector2(0.0, s*0.06), c + Vector2(0.0, s*0.38), col, w * 1.05, true)
			canvas.draw_line(c + Vector2(-s*0.16, s*0.38), c + Vector2(s*0.16, s*0.38), col, w * 1.05, true)
			canvas.draw_arc(c + Vector2(0.0, -s*0.04), s*0.24, -0.78, 0.78, 12, col, w * 0.95, true)
			canvas.draw_arc(c + Vector2(0.0, -s*0.04), s*0.24, PI - 0.78, PI + 0.78, 12, col, w * 0.95, true)
			canvas.draw_arc(c + Vector2(0.0, -s*0.04), s*0.38, -0.72, 0.72, 14, col, w * 0.85, true)
			canvas.draw_arc(c + Vector2(0.0, -s*0.04), s*0.38, PI - 0.72, PI + 0.72, 14, col, w * 0.85, true)

		"swim_up":
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.26, s*0.02),
				c + Vector2(0.0, -s*0.26),
				c + Vector2(s*0.26, s*0.02),
			]), col, w * 1.25, true)
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.24, s*0.26),
				c + Vector2(0.0, s*0.02),
				c + Vector2(s*0.24, s*0.26),
			]), col, w * 1.05, true)

		"dive_down":
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.26, -s*0.02),
				c + Vector2(0.0, s*0.26),
				c + Vector2(s*0.26, -s*0.02),
			]), col, w * 1.25, true)
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.24, -s*0.26),
				c + Vector2(0.0, -s*0.02),
				c + Vector2(s*0.24, -s*0.26),
			]), col, w * 1.05, true)

		"chat":
			var bub := PackedVector2Array([
				c + Vector2(-s*0.34, -s*0.26),
				c + Vector2(s*0.34, -s*0.26),
				c + Vector2(s*0.34, s*0.14),
				c + Vector2(-s*0.04, s*0.14),
				c + Vector2(-s*0.26, s*0.32),
				c + Vector2(-s*0.20, s*0.14),
				c + Vector2(-s*0.34, s*0.14),
			])
			_draw_closed(canvas, bub, col, w * 0.95)
			canvas.draw_circle(c + Vector2(-s*0.15, -s*0.06), s*0.045, col)
			canvas.draw_circle(c + Vector2(0.0, -s*0.06), s*0.045, col)
			canvas.draw_circle(c + Vector2(s*0.15, -s*0.06), s*0.045, col)

		"bag":
			canvas.draw_rect(Rect2(c.x - s*0.28, c.y - s*0.12, s*0.56, s*0.44), col, true)
			canvas.draw_arc(c + Vector2(0, -s*0.12), s*0.16, PI, TAU, 16, col, w * 1.1, true)
			canvas.draw_rect(Rect2(c.x - s*0.14, c.y + s*0.04, s*0.28, s*0.14), Color(0, 0, 0, col.a * 0.30), true)

		"roleplay":
			# Lencana / bintang / koper RP
			canvas.draw_rect(Rect2(c.x - s*0.34, c.y - s*0.14, s*0.68, s*0.44), col, false, w * 0.95)
			canvas.draw_arc(c + Vector2(0, -s*0.14), s*0.13, PI, TAU, 14, col, w * 0.95, true)
			canvas.draw_line(c + Vector2(-s*0.34, s*0.06), c + Vector2(s*0.34, s*0.06), col, w * 0.85, true)
			canvas.draw_rect(Rect2(c.x - s*0.06, c.y + s*0.01, s*0.12, s*0.11), col, true)

		"menu":
			for oy: float in [-s*0.22, 0.0, s*0.22]:
				canvas.draw_line(c + Vector2(-s*0.30, oy), c + Vector2(s*0.30, oy), col, w * 1.15, true)

		"ktp":
			canvas.draw_rect(Rect2(c.x - s*0.34, c.y - s*0.22, s*0.68, s*0.44), col, false, w * 0.95)
			canvas.draw_circle(c + Vector2(-s*0.15, -s*0.04), s*0.08, col)
			canvas.draw_line(c + Vector2(s*0.02, -s*0.08), c + Vector2(s*0.24, -s*0.08), col, w * 0.85, true)
			canvas.draw_line(c + Vector2(s*0.02, s*0.06), c + Vector2(s*0.20, s*0.06), col, w * 0.85, true)

		"sim":
			canvas.draw_arc(c, s*0.28, 0.0, TAU, 24, col, w * 0.95, true)
			canvas.draw_circle(c, s*0.07, col)
			canvas.draw_line(c + Vector2(-s*0.26, 0.0), c + Vector2(s*0.26, 0.0), col, w * 0.9, true)
			canvas.draw_line(c + Vector2(0.0, 0.0), c + Vector2(0.0, s*0.26), col, w * 0.9, true)

		"steer_left":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-s*0.30, 0.0),
				c + Vector2(s*0.18, -s*0.30),
				c + Vector2(s*0.06, 0.0),
				c + Vector2(s*0.18, s*0.30),
			]), col)

		"steer_right":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(s*0.30, 0.0),
				c + Vector2(-s*0.18, -s*0.30),
				c + Vector2(-s*0.06, 0.0),
				c + Vector2(-s*0.18, s*0.30),
			]), col)

		"gas":
			# Pedal gas + bar kecepatan naik
			canvas.draw_rect(Rect2(c.x - s*0.22, c.y - s*0.34, s*0.44, s*0.68), col, false, w * 1.0)
			for oy: float in [-s*0.16, 0.0, s*0.16]:
				canvas.draw_line(c + Vector2(-s*0.12, oy), c + Vector2(s*0.12, oy), col, w * 1.15, true)

		"brake":
			# Pedal rem / stop
			canvas.draw_rect(Rect2(c.x - s*0.28, c.y - s*0.22, s*0.56, s*0.44), col, false, w * 1.05)
			canvas.draw_rect(Rect2(c.x - s*0.14, c.y - s*0.10, s*0.28, s*0.20), col, true)

		"lights":
			# Lampu depan mobil + sinar
			canvas.draw_arc(c + Vector2(s*0.04, 0.0), s*0.24, -PI * 0.5, PI * 0.5, 16, col, w * 1.1, true)
			canvas.draw_line(c + Vector2(s*0.04, -s*0.24), c + Vector2(s*0.04, s*0.24), col, w * 1.05, true)
			canvas.draw_line(c + Vector2(-s*0.08, -s*0.14), c + Vector2(-s*0.34, -s*0.22), col, w * 0.9, true)
			canvas.draw_line(c + Vector2(-s*0.08, 0.0), c + Vector2(-s*0.36, 0.0), col, w * 0.9, true)
			canvas.draw_line(c + Vector2(-s*0.08, s*0.14), c + Vector2(-s*0.34, s*0.22), col, w * 0.9, true)

		"camera":
			canvas.draw_rect(Rect2(c.x - s*0.34, c.y - s*0.18, s*0.68, s*0.42), col, false, w * 0.95)
			canvas.draw_rect(Rect2(c.x - s*0.14, c.y - s*0.28, s*0.28, s*0.12), col, true)
			canvas.draw_arc(c + Vector2(0, s*0.03), s*0.12, 0.0, TAU, 16, col, w * 0.95, true)

		"exit":
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(-s*0.04, -s*0.32),
				c + Vector2(-s*0.30, -s*0.32),
				c + Vector2(-s*0.30, s*0.32),
				c + Vector2(-s*0.04, s*0.32),
			]), col, w * 1.0, true)
			canvas.draw_line(c + Vector2(-s*0.08, 0.0), c + Vector2(s*0.32, 0.0), col, w * 1.05, true)
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(s*0.16, -s*0.16),
				c + Vector2(s*0.34, 0.0),
				c + Vector2(s*0.16, s*0.16),
			]), col, w * 1.05, true)

		"turn_left":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-s*0.34, 0.0),
				c + Vector2(-s*0.04, -s*0.26),
				c + Vector2(-s*0.04, -s*0.10),
				c + Vector2(s*0.32, -s*0.10),
				c + Vector2(s*0.32, s*0.10),
				c + Vector2(-s*0.04, s*0.10),
				c + Vector2(-s*0.04, s*0.26),
			]), col)

		"turn_right":
			canvas.draw_colored_polygon(PackedVector2Array([
				c + Vector2(s*0.34, 0.0),
				c + Vector2(s*0.04, -s*0.26),
				c + Vector2(s*0.04, -s*0.10),
				c + Vector2(-s*0.32, -s*0.10),
				c + Vector2(-s*0.32, s*0.10),
				c + Vector2(s*0.04, s*0.10),
				c + Vector2(s*0.04, s*0.26),
			]), col)

		"hazard":
			var tri := PackedVector2Array([
				c + Vector2(0.0, -s*0.32),
				c + Vector2(s*0.34, s*0.26),
				c + Vector2(-s*0.34, s*0.26),
			])
			_draw_closed(canvas, tri, col, w * 1.05)
			canvas.draw_line(c + Vector2(0.0, -s*0.12), c + Vector2(0.0, s*0.08), col, w * 1.1, true)
			canvas.draw_circle(c + Vector2(0.0, s*0.17), s*0.045, col)

		"doors":
			var dpts := PackedVector2Array([
				c + Vector2(-s*0.28, -s*0.02),
				c + Vector2(-s*0.04, -s*0.28),
				c + Vector2(s*0.28, -s*0.28),
				c + Vector2(s*0.28, s*0.30),
				c + Vector2(-s*0.28, s*0.30),
			])
			_draw_closed(canvas, dpts, col, w * 1.0)
			canvas.draw_line(c + Vector2(-s*0.26, s*0.0), c + Vector2(s*0.26, s*0.0), col, w * 0.85, true)
			canvas.draw_line(c + Vector2(s*0.08, s*0.12), c + Vector2(s*0.20, s*0.12), col, w * 1.0, true)

		"trunk":
			canvas.draw_rect(Rect2(c.x - s*0.30, c.y + s*0.02, s*0.60, s*0.26), col, false, w * 1.0)
			canvas.draw_line(c + Vector2(-s*0.24, s*0.02), c + Vector2(s*0.08, -s*0.28), col, w * 1.1, true)
			canvas.draw_circle(c + Vector2(-s*0.18, s*0.30), s*0.07, col)
			canvas.draw_circle(c + Vector2(s*0.18, s*0.30), s*0.07, col)

		"fuel":
			canvas.draw_rect(Rect2(c.x - s*0.24, c.y - s*0.28, s*0.38, s*0.60), col, false, w * 1.0)
			canvas.draw_rect(Rect2(c.x - s*0.15, c.y - s*0.19, s*0.20, s*0.18), col, true)
			canvas.draw_polyline(PackedVector2Array([
				c + Vector2(s*0.14, -s*0.10),
				c + Vector2(s*0.28, -s*0.10),
				c + Vector2(s*0.28, s*0.22),
				c + Vector2(s*0.20, s*0.28),
			]), col, w * 0.9, true)

		"horn":
			# Corong klakson + gelombang suara
			var bell := PackedVector2Array([
				c + Vector2(-s*0.34, -s*0.10),
				c + Vector2(-s*0.14, -s*0.10),
				c + Vector2(s*0.12, -s*0.28),
				c + Vector2(s*0.12, s*0.28),
				c + Vector2(-s*0.14, s*0.10),
				c + Vector2(-s*0.34, s*0.10),
			])
			canvas.draw_colored_polygon(bell, col)
			canvas.draw_arc(c + Vector2(s*0.10, 0.0), s*0.16, -0.78, 0.78, 12, col, w * 0.95, true)
			canvas.draw_arc(c + Vector2(s*0.10, 0.0), s*0.29, -0.72, 0.72, 14, col, w * 0.85, true)

