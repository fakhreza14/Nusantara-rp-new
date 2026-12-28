extends CanvasLayer

## Overlay Reconnect Online-Only (Global CanvasLayer layer 140).
## Menempel pada autoload NetworkManager sehingga tetap tampil dan berfungsi
## di semua scene (Boot, Loading, Lobi, & Gameplay) tanpa memutus/keluar dari game.
## - Tidak menyediakan tombol offline.
## - Otomatis mencoba menghubungkan ulang sampai sinyal kembali.

const COL_BACKDROP := Color(0.02, 0.04, 0.08, 0.84)
const COL_CARD := Color(0.05, 0.08, 0.13, 0.96)
const COL_CYAN := Color(0.22, 0.78, 1.00, 1.0)
const COL_AMBER := Color(0.96, 0.66, 0.14, 1.0)
const COL_EMERALD := Color(0.09, 0.84, 0.56, 1.0)
const COL_RED := Color(0.95, 0.34, 0.36, 1.0)
const COL_TEXT := Color(0.96, 0.98, 1.00, 1.0)
const COL_MUTED := Color(0.70, 0.78, 0.88, 1.0)

var _root: Control
var _card: PanelContainer
var _ring: Control
var _title_lbl: Label
var _sub_lbl: Label
var _meta_lbl: Label
var _btn_retry: Button
var _foot_lbl: Label

var _want_visible: bool = false
var _is_recovered: bool = false
var _spin_angle: float = 0.0
var _pulse_time: float = 0.0
var _fade_alpha: float = 0.0

func _ready() -> void:
	layer = 140
	name = "ConnectionOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	if NetworkManager != null:
		NetworkManager.reconnect_state_changed.connect(_on_reconnect_state_changed)

func _exit_tree() -> void:
	if NetworkManager != null and NetworkManager.reconnect_state_changed.is_connected(_on_reconnect_state_changed):
		NetworkManager.reconnect_state_changed.disconnect(_on_reconnect_state_changed)

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "ReconnectRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = COL_BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(620.0, 0.0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_CARD
	sb.border_color = Color(0.95, 0.34, 0.36, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 30
	sb.content_margin_bottom = 28
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 24
	_card.add_theme_stylebox_override("panel", sb)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	_card.add_child(vb)

	var ring_holder := CenterContainer.new()
	vb.add_child(ring_holder)

	_ring = _ReconnectRingDrawer.new()
	_ring.custom_minimum_size = Vector2(116.0, 116.0)
	ring_holder.add_child(_ring)

	_title_lbl = Label.new()
	_title_lbl.text = "KONEKSI INTERNET DIPERLUKAN"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", COL_TEXT)
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "Menghubungkan ulang otomatis tanpa keluar dari game..."
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.custom_minimum_size = Vector2(540.0, 0.0)
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", COL_MUTED)
	vb.add_child(_sub_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.text = "Percobaan ke-1 • Menghubungkan..."
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.add_theme_font_size_override("font_size", 16)
	_meta_lbl.add_theme_color_override("font_color", COL_AMBER)
	vb.add_child(_meta_lbl)

	_btn_retry = Button.new()
	_btn_retry.text = "COBA HUBUNGKAN SEKARANG"
	_btn_retry.custom_minimum_size = Vector2(400.0, 66.0)
	_btn_retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_retry.add_theme_font_size_override("font_size", 19)
	_btn_retry.focus_mode = Control.FOCUS_NONE
	_style_button(_btn_retry, COL_CYAN, Color(0.02, 0.07, 0.14, 1.0))
	_btn_retry.pressed.connect(func() -> void:
		if NetworkManager != null:
			NetworkManager.retry_reconnect_now()
	)
	vb.add_child(_btn_retry)

	_foot_lbl = Label.new()
	_foot_lbl.text = "Mode khusus online • Game ini tidak mendukung mode offline"
	_foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_foot_lbl.add_theme_font_size_override("font_size", 14)
	_foot_lbl.add_theme_color_override("font_color", Color(0.56, 0.65, 0.76, 0.90))
	vb.add_child(_foot_lbl)

func _style_button(btn: Button, bg: Color, fg: Color) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = bg
	n.set_corner_radius_all(14)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = bg.lightened(0.12)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = bg.darkened(0.14)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)

func _on_reconnect_state_changed(is_blocking: bool, title: String, subtitle: String, attempt: int, retry_sec: float, recovered: bool) -> void:
	_want_visible = is_blocking
	_is_recovered = recovered
	_title_lbl.text = title
	_sub_lbl.text = subtitle

	var card_sb := _card.get_theme_stylebox("panel") as StyleBoxFlat
	if recovered:
		_meta_lbl.text = "Sinyal pulih • Kembali bermain"
		_meta_lbl.add_theme_color_override("font_color", COL_EMERALD)
		_btn_retry.visible = false
		if card_sb != null:
			card_sb.border_color = Color(0.09, 0.84, 0.56, 0.75)
	else:
		var cd := int(ceilf(maxf(0.0, retry_sec)))
		if cd > 0:
			_meta_lbl.text = "Percobaan ke-%d  •  Auto-reconnect dalam %d dtk" % [maxi(1, attempt), cd]
		else:
			_meta_lbl.text = "Percobaan ke-%d  •  Menghubungkan ke server..." % maxi(1, attempt)
		_meta_lbl.add_theme_color_override("font_color", COL_AMBER)
		_btn_retry.visible = true
		if card_sb != null:
			card_sb.border_color = Color(0.95, 0.34, 0.36, 0.60)

func _process(delta: float) -> void:
	_pulse_time += delta
	_spin_angle = fmod(_spin_angle + delta * 4.2, TAU)

	var target_a := 1.0 if _want_visible else 0.0
	_fade_alpha = move_toward(_fade_alpha, target_a, delta * 5.8)
	_root.visible = (_fade_alpha > 0.01)
	if not _root.visible:
		return
	_root.modulate.a = _fade_alpha

	var d := _ring as _ReconnectRingDrawer
	d.recovered = _is_recovered
	d.spin_angle = _spin_angle
	d.pulse_time = _pulse_time
	d.queue_redraw()


class _ReconnectRingDrawer extends Control:
	var recovered: bool = false
	var spin_angle: float = 0.0
	var pulse_time: float = 0.0

	func _draw() -> void:
		var c := size * 0.5
		var outer_r := minf(size.x, size.y) * 0.5 - 4.0
		var ring_r := outer_r - 8.0
		var ring_w := 7.0

		draw_circle(c, outer_r, Color(0.03, 0.06, 0.11, 0.92))
		draw_arc(c, ring_r, 0.0, TAU, 56, Color(0.22, 0.28, 0.38, 0.55), ring_w, true)

		if recovered:
			var glow := 0.24 + 0.14 * sin(pulse_time * 6.0)
			draw_arc(c, ring_r, 0.0, TAU, 56, Color(COL_EMERALD.r, COL_EMERALD.g, COL_EMERALD.b, glow), ring_w + 6.0, true)
			draw_arc(c, ring_r, 0.0, TAU, 56, COL_EMERALD, ring_w, true)
			var pts := PackedVector2Array([
				c + Vector2(-outer_r * 0.28, outer_r * 0.02),
				c + Vector2(-outer_r * 0.06, outer_r * 0.24),
				c + Vector2(outer_r * 0.30, -outer_r * 0.22),
			])
			draw_polyline(pts, COL_EMERALD, 6.0, true)
			return

		# Animated dual-arc reconnect spinner
		var accent := COL_RED.lerp(COL_AMBER, 0.5 + 0.5 * sin(pulse_time * 3.0))
		draw_arc(c, ring_r, spin_angle, spin_angle + PI * 0.78, 36, accent, ring_w, true)
		var tip := c + Vector2(cos(spin_angle + PI * 0.78), sin(spin_angle + PI * 0.78)) * ring_r
		draw_circle(tip, ring_w * 0.62, Color(1.0, 0.92, 0.85, 1.0))

		# Stylized Wi-Fi / Signal waves in center
		var base := c + Vector2(0.0, outer_r * 0.18)
		var wave_alpha_1 := 0.35 + 0.65 * maxf(0.0, sin(pulse_time * 5.0))
		var wave_alpha_2 := 0.35 + 0.65 * maxf(0.0, sin(pulse_time * 5.0 - 0.9))
		draw_circle(base, 4.5, accent)
		draw_arc(base, 14.0, -PI * 0.78, -PI * 0.22, 18, Color(accent.r, accent.g, accent.b, wave_alpha_1), 3.6, true)
		draw_arc(base, 25.0, -PI * 0.78, -PI * 0.22, 22, Color(accent.r, accent.g, accent.b, wave_alpha_2), 3.6, true)
