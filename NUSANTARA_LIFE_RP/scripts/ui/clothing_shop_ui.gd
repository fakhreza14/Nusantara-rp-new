class_name NusantaraClothingShopUI
extends Control

## UI Toko Pakaian gaya FiveM (LOJA DE ROUPAS):
## - Kiri  : Panel kaca blur (shader frosted glass) berisi rel ikon kategori, grid 4 kolom bernomor, slider Warna/Tekstur, dan tombol Simpan.
## - Kanan : Transparan menghadap karakter 3D yang digeser halus ke kanan layar oleh ThirdPersonCamera.
## - Mengambang di atas scene: Putar Karakter, tombol tutup X, 3 preset fokus kamera (Kepala/Badan/Sepatu), serta bar Zoom & Tinggi.

signal closed

const SKY := Color(0.18, 0.62, 0.96, 1.0)
const SKY_GLOW := Color(0.32, 0.76, 1.0, 0.96)
const GLASS_DARK := Color(0.03, 0.05, 0.09, 0.56)
const GLASS_CARD := Color(0.05, 0.08, 0.13, 0.74)
const GLASS_CARD_SEL := Color(0.09, 0.21, 0.35, 0.88)
const BORDER_SUBTLE := Color(1.0, 1.0, 1.0, 0.12)
const EMERALD := Color(0.18, 0.86, 0.56, 1.0)
const BLUR_SHADER_PATH := "res://assets/shaders/clothing_glass_blur.gdshader"

const CATEGORIES: Array[Dictionary] = [
	{"id": "rambut", "label": "Rambut", "style_cat": "hair_style", "color_cat": "hair_color", "icon": "hair"},
	{"id": "baju", "label": "Baju", "style_cat": "shirt_style", "color_cat": "shirt_color", "icon": "shirt"},
	{"id": "celana", "label": "Celana", "style_cat": "pants_style", "color_cat": "pants_color", "icon": "pants"},
	{"id": "sepatu", "label": "Sepatu", "style_cat": "shoe_style", "color_cat": "shoe_color", "icon": "shoes"},
	{"id": "kacamata", "label": "Kacamata", "style_cat": "glasses", "color_cat": "", "icon": "glasses"},
	{"id": "topi", "label": "Topi", "style_cat": "hat", "color_cat": "", "icon": "hat"},
	{"id": "tas", "label": "Tas", "style_cat": "bag", "color_cat": "", "icon": "bag"},
]

var _player_ref: PlayerController = null
var _draft_profile: PlayerProfile = null
var _saved_snapshot: Dictionary = {}
var _active_cat_idx: int = 1 # Mulai dari kategori Baju agar langsung terasa seperti toko pakaian
var _search_text: String = ""

var _rotate_deg: float = 0.0
var _zoom_norm: float = 0.32
var _height_norm: float = 0.62
var _updating_sliders: bool = false

var _drag_finger: int = -1
var _drag_mouse: bool = false
var _last_drag_x: float = 0.0

var _blur_shader: Shader = null
var _left_rail_box: VBoxContainer = null
var _cat_title_lbl: Label = null
var _subtitle_lbl: Label = null
var _search_input: LineEdit = null
var _grid: GridContainer = null
var _grid_scroll: ScrollContainer = null
var _color_section: VBoxContainer = null
var _color_count_lbl: Label = null
var _color_slider: HSlider = null
var _color_swatches: HBoxContainer = null
var _btn_save: Button = null
var _feedback_lbl: Label = null

var _rot_slider: HSlider = null
var _zoom_slider: HSlider = null
var _zoom_pct_lbl: Label = null
var _height_slider: HSlider = null
var _height_pct_lbl: Label = null
var _drag_zone: Control = null

class _ShopIcon extends Control:
	var kind: String = "shirt"
	var col: Color = Color.WHITE
	var fill_col: Color = Color.TRANSPARENT

	func _init(p_kind: String = "shirt", p_col: Color = Color.WHITE, p_fill: Color = Color.TRANSPARENT) -> void:
		kind = p_kind
		col = p_col
		fill_col = p_fill
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size * 0.5
		var w := maxf(1.5, s * 0.08)
		var tint := fill_col if fill_col.a > 0.01 else col
		match kind:
			"hair":
				draw_arc(c + Vector2(0, -s*0.02), s*0.24, PI * 0.9, TAU + 0.35, 18, tint, w * 1.4, true)
				draw_circle(c + Vector2(0, s*0.05), s*0.18, Color(tint.r, tint.g, tint.b, 0.25))
				draw_arc(c + Vector2(0, s*0.06), s*0.18, 0.15, PI - 0.15, 14, col, w, true)
			"shirt":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.14, -s*0.28),
					c + Vector2(-s*0.36, -s*0.11),
					c + Vector2(-s*0.25, s*0.06),
					c + Vector2(-s*0.18, 0.0),
					c + Vector2(-s*0.18, s*0.29),
					c + Vector2(s*0.18, s*0.29),
					c + Vector2(s*0.18, 0.0),
					c + Vector2(s*0.25, s*0.06),
					c + Vector2(s*0.36, -s*0.11),
					c + Vector2(s*0.14, -s*0.28),
					c + Vector2(0.0, -s*0.19),
				])
				draw_colored_polygon(pts, tint)
				var s_closed := pts.duplicate()
				s_closed.append(pts[0])
				draw_polyline(s_closed, col, maxf(1.2, w * 0.45), true)
			"pants":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.21, -s*0.29),
					c + Vector2(s*0.21, -s*0.29),
					c + Vector2(s*0.25, s*0.30),
					c + Vector2(s*0.06, s*0.30),
					c + Vector2(0.0, -s*0.03),
					c + Vector2(-s*0.06, s*0.30),
					c + Vector2(-s*0.25, s*0.30),
				])
				draw_colored_polygon(pts, tint)
				var p_closed := pts.duplicate()
				p_closed.append(pts[0])
				draw_polyline(p_closed, col, maxf(1.2, w * 0.45), true)
			"shoes":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.30, s*0.18),
					c + Vector2(s*0.32, s*0.18),
					c + Vector2(s*0.32, s*0.04),
					c + Vector2(s*0.12, -s*0.01),
					c + Vector2(-s*0.04, -s*0.20),
					c + Vector2(-s*0.24, -s*0.13),
					c + Vector2(-s*0.30, s*0.05),
				])
				draw_colored_polygon(pts, tint)
				var sh_closed := pts.duplicate()
				sh_closed.append(pts[0])
				draw_polyline(sh_closed, col, maxf(1.2, w * 0.45), true)
			"glasses":
				draw_arc(c + Vector2(-s*0.17, 0), s*0.12, 0, TAU, 16, col, w, true)
				draw_arc(c + Vector2(s*0.17, 0), s*0.12, 0, TAU, 16, col, w, true)
				draw_line(c + Vector2(-s*0.05, 0), c + Vector2(s*0.05, 0), col, w, true)
			"hat":
				draw_rect(Rect2(c.x - s*0.34, c.y + s*0.04, s*0.68, s*0.11), tint, true)
				var crown := PackedVector2Array([
					c + Vector2(-s*0.23, s*0.04),
					c + Vector2(-s*0.15, -s*0.23),
					c + Vector2(s*0.15, -s*0.23),
					c + Vector2(s*0.23, s*0.04),
				])
				draw_colored_polygon(crown, tint)
			"bag":
				draw_rect(Rect2(c.x - s*0.22, c.y - s*0.16, s*0.44, s*0.44), tint, true)
				draw_arc(c + Vector2(0, -s*0.16), s*0.12, PI, TAU, 14, col, w, true)
				draw_rect(Rect2(c.x - s*0.13, c.y + s*0.02, s*0.26, s*0.14), Color(col.r, col.g, col.b, 0.35), true)
			"none":
				draw_arc(c, s*0.24, 0, TAU, 20, Color(col.r, col.g, col.b, 0.55), w, true)
				draw_line(c + Vector2(-s*0.16, s*0.16), c + Vector2(s*0.16, -s*0.16), Color(0.95, 0.38, 0.40, 0.8), w, true)
			"search":
				draw_arc(c + Vector2(-s*0.06, -s*0.06), s*0.20, 0, TAU, 18, col, w, true)
				draw_line(c + Vector2(s*0.09, s*0.09), c + Vector2(s*0.26, s*0.26), col, w * 1.15, true)
			"rotate":
				draw_arc(c, s*0.24, 0.4, TAU - 0.5, 18, col, w, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(s*0.28, -s*0.18),
					c + Vector2(s*0.16, -s*0.04),
					c + Vector2(s*0.30, 0.0),
				]), col)
			"head_focus":
				draw_circle(c + Vector2(0, -s*0.04), s*0.22, col)
				draw_rect(Rect2(c.x - s*0.14, c.y - s*0.08, s*0.08, s*0.05), GLASS_CARD, true)
				draw_rect(Rect2(c.x + s*0.06, c.y - s*0.08, s*0.08, s*0.05), GLASS_CARD, true)
			"body_focus":
				draw_circle(c + Vector2(0, -s*0.23), s*0.10, col)
				draw_line(c + Vector2(0, -s*0.10), c + Vector2(0, s*0.14), col, w * 1.6, true)
				draw_line(c + Vector2(-s*0.22, -s*0.02), c + Vector2(s*0.22, -s*0.02), col, w * 1.3, true)
				draw_line(c + Vector2(0, s*0.14), c + Vector2(-s*0.14, s*0.30), col, w * 1.2, true)
				draw_line(c + Vector2(0, s*0.14), c + Vector2(s*0.14, s*0.30), col, w * 1.2, true)
			"feet_focus":
				var shoe := PackedVector2Array([
					c + Vector2(-s*0.28, s*0.16),
					c + Vector2(s*0.30, s*0.16),
					c + Vector2(s*0.28, s*0.03),
					c + Vector2(s*0.08, -s*0.02),
					c + Vector2(-s*0.08, -s*0.20),
					c + Vector2(-s*0.26, -s*0.10),
				])
				draw_colored_polygon(shoe, col)
			"check":
				draw_polyline(PackedVector2Array([
					c + Vector2(-s*0.24, s*0.02),
					c + Vector2(-s*0.05, s*0.20),
					c + Vector2(s*0.26, -s*0.18),
				]), col, w * 1.3, true)
			"reset":
				draw_arc(c, s*0.22, -0.4, PI * 1.45, 16, col, w, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-s*0.24, -s*0.04),
					c + Vector2(-s*0.08, -s*0.16),
					c + Vector2(-s*0.06, s*0.02),
				]), col)

func _init() -> void:
	name = "ClothingShopUI"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	if ResourceLoader.exists(BLUR_SHADER_PATH):
		var sh: Resource = load(BLUR_SHADER_PATH)
		if sh is Shader:
			_blur_shader = sh as Shader
	_build_ui()

func _make_style(bg: Color, bdr: Color, radius: int = 8, bw: int = 1, pad: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb

func _style_sky_slider(sl: HSlider) -> void:
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(1.0, 1.0, 1.0, 0.26)
	rail.set_corner_radius_all(6)
	rail.content_margin_top = 6
	rail.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = SKY
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	sl.add_theme_stylebox_override("slider", rail)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)

	var dot_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d := Vector2(float(x) - 15.5, float(y) - 15.5).length()
			if d <= 14.4:
				var a := clampf(15.2 - d, 0.0, 1.0)
				dot_img.set_pixel(x, y, Color(SKY_GLOW.r, SKY_GLOW.g, SKY_GLOW.b, a))
	var dot_tex := ImageTexture.create_from_image(dot_img)
	sl.add_theme_icon_override("grabber", dot_tex)
	sl.add_theme_icon_override("grabber_highlight", dot_tex)
	sl.focus_mode = Control.FOCUS_NONE

func _make_blur_rect(blur_lod: float, tint: Color, fade: float) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = tint
	if _blur_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = _blur_shader
		mat.set_shader_parameter("blur_lod", blur_lod)
		mat.set_shader_parameter("tint_color", tint)
		mat.set_shader_parameter("vignette_fade", fade)
		rect.material = mat
	return rect

func _make_badge(kind: String, bg: Color, sz: int = 34) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(sz, sz)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := Panel.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _make_style(bg, Color(1, 1, 1, 0.22), 7, 1, 2))
	wrap.add_child(p)
	var ico := _ShopIcon.new(kind, Color.WHITE, Color.WHITE)
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(ico)
	return wrap

func _build_ui() -> void:
	# 1. Backdrop blur lembut di sisi kiri scene agar karakter di kanan tetap tajam
	var ambient_blur := _make_blur_rect(2.4, Color(0.02, 0.04, 0.07, 0.42), 0.92)
	add_child(ambient_blur)

	# 2. Zona drag kanan untuk memutar karakter langsung dengan sentuhan jari
	_drag_zone = Control.new()
	_drag_zone.name = "CharacterDragZone"
	_drag_zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drag_zone.offset_left = 846.0
	_drag_zone.mouse_filter = Control.MOUSE_FILTER_PASS
	_drag_zone.gui_input.connect(_on_drag_zone_input)
	add_child(_drag_zone)

	# 3. Panel Kiri — Library Toko Pakaian (Kaca Blur Translucent, skala besar Android 1920x1080)
	var left_wrap := Control.new()
	left_wrap.name = "LeftLibraryWrap"
	left_wrap.anchor_left = 0.0
	left_wrap.anchor_top = 0.0
	left_wrap.anchor_right = 0.0
	left_wrap.anchor_bottom = 1.0
	left_wrap.offset_left = 18.0
	left_wrap.offset_top = 16.0
	left_wrap.offset_right = 838.0
	left_wrap.offset_bottom = -16.0
	add_child(left_wrap)

	var panel_blur := _make_blur_rect(3.4, Color(0.03, 0.05, 0.09, 0.62), 0.0)
	left_wrap.add_child(panel_blur)

	var left_panel := PanelContainer.new()
	left_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.06, 0.11, 0.36), BORDER_SUBTLE, 16, 1, 16))
	left_wrap.add_child(left_panel)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 12)
	left_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hdr.add_child(_make_badge("shirt", SKY, 68))
	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	var title_lbl := Label.new()
	title_lbl.text = "TOKO PAKAIAN"
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
	title_v.add_child(title_lbl)
	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "Gender: Pria"
	_subtitle_lbl.add_theme_font_size_override("font_size", 18)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
	title_v.add_child(_subtitle_lbl)
	hdr.add_child(title_v)
	root_v.add_child(hdr)

	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.10)
	sep.custom_minimum_size = Vector2(0, 1)
	root_v.add_child(sep)

	# Main split: Rail ikon kategori kiri + Grid 4 kolom kanan
	var body_h := HBoxContainer.new()
	body_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 14)
	root_v.add_child(body_h)

	var rail_panel := PanelContainer.new()
	rail_panel.custom_minimum_size = Vector2(102, 0)
	rail_panel.add_theme_stylebox_override("panel", _make_style(Color(0.03, 0.05, 0.09, 0.56), Color(1, 1, 1, 0.09), 14, 1, 8))
	var rail_v := VBoxContainer.new()
	rail_v.add_theme_constant_override("separation", 8)
	rail_v.alignment = BoxContainer.ALIGNMENT_CENTER
	var btn_up := Button.new()
	btn_up.text = "^"
	btn_up.custom_minimum_size = Vector2(78, 48)
	btn_up.add_theme_font_size_override("font_size", 24)
	btn_up.focus_mode = Control.FOCUS_NONE
	btn_up.add_theme_stylebox_override("normal", _make_style(Color.TRANSPARENT, Color.TRANSPARENT, 6, 0, 0))
	btn_up.pressed.connect(func() -> void: _step_category(-1))
	MultiTouchButtonHelper.attach(btn_up)
	rail_v.add_child(btn_up)
	_left_rail_box = VBoxContainer.new()
	_left_rail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_rail_box.add_theme_constant_override("separation", 10)
	_left_rail_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rail_v.add_child(_left_rail_box)
	var btn_dn := Button.new()
	btn_dn.text = "v"
	btn_dn.custom_minimum_size = Vector2(78, 48)
	btn_dn.add_theme_font_size_override("font_size", 24)
	btn_dn.focus_mode = Control.FOCUS_NONE
	btn_dn.add_theme_stylebox_override("normal", _make_style(Color.TRANSPARENT, Color.TRANSPARENT, 6, 0, 0))
	btn_dn.pressed.connect(func() -> void: _step_category(1))
	MultiTouchButtonHelper.attach(btn_dn)
	rail_v.add_child(btn_dn)
	rail_panel.add_child(rail_v)
	body_h.add_child(rail_panel)

	var lib_v := VBoxContainer.new()
	lib_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lib_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lib_v.add_theme_constant_override("separation", 12)
	body_h.add_child(lib_v)

	# Category header + search toggle
	var cat_hdr := HBoxContainer.new()
	cat_hdr.add_theme_constant_override("separation", 10)
	_cat_title_lbl = Label.new()
	_cat_title_lbl.text = "Baju"
	_cat_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cat_title_lbl.add_theme_font_size_override("font_size", 27)
	_cat_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	cat_hdr.add_child(_cat_title_lbl)

	var btn_search := Button.new()
	btn_search.custom_minimum_size = Vector2(66, 66)
	btn_search.focus_mode = Control.FOCUS_NONE
	btn_search.add_theme_stylebox_override("normal", _make_style(GLASS_CARD, BORDER_SUBTLE, 11, 1, 5))
	var s_ico := _ShopIcon.new("search", Color(0.88, 0.94, 1.0))
	s_ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	s_ico.offset_left = 9
	s_ico.offset_top = 9
	s_ico.offset_right = -9
	s_ico.offset_bottom = -9
	btn_search.add_child(s_ico)
	btn_search.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_search_input.visible = not _search_input.visible
		if _search_input.visible:
			_search_input.grab_focus()
		else:
			_search_input.text = ""
			_search_text = ""
			_rebuild_grid()
	)
	MultiTouchButtonHelper.attach(btn_search)
	cat_hdr.add_child(btn_search)
	lib_v.add_child(cat_hdr)

	_search_input = LineEdit.new()
	_search_input.visible = false
	_search_input.placeholder_text = "Cari model pakaian..."
	_search_input.clear_button_enabled = true
	_search_input.custom_minimum_size = Vector2(0, 56)
	_search_input.add_theme_font_size_override("font_size", 21)
	_search_input.add_theme_stylebox_override("normal", _make_style(Color(0.03, 0.06, 0.11, 0.90), SKY, 10, 1, 10))
	_search_input.text_changed.connect(func(t: String) -> void:
		_search_text = t.strip_edges().to_lower()
		_rebuild_grid()
	)
	lib_v.add_child(_search_input)

	# Grid 4 kolom dengan TouchScrollHelper
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lib_v.add_child(_grid_scroll)
	TouchScrollHelper.attach(_grid_scroll, false)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid_scroll.add_child(_grid)

	# Bagian Warna / Tekstur (persis "Textura" di bawah grid)
	_color_section = VBoxContainer.new()
	_color_section.add_theme_constant_override("separation", 6)
	var col_hdr := HBoxContainer.new()
	var col_lbl := Label.new()
	col_lbl.text = "Tekstur / Warna"
	col_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_lbl.add_theme_font_size_override("font_size", 20)
	col_lbl.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	col_hdr.add_child(col_lbl)
	_color_count_lbl = Label.new()
	_color_count_lbl.text = "1 / 1"
	_color_count_lbl.add_theme_font_size_override("font_size", 18)
	_color_count_lbl.add_theme_color_override("font_color", Color(0.72, 0.82, 0.92))
	col_hdr.add_child(_color_count_lbl)
	_color_section.add_child(col_hdr)

	_color_swatches = HBoxContainer.new()
	_color_swatches.add_theme_constant_override("separation", 8)
	_color_section.add_child(_color_swatches)

	_color_slider = HSlider.new()
	_color_slider.step = 1.0
	_color_slider.min_value = 0.0
	_color_slider.max_value = 1.0
	_color_slider.custom_minimum_size = Vector2(0, 44)
	_style_sky_slider(_color_slider)
	_color_slider.value_changed.connect(_on_color_slider_changed)
	_color_section.add_child(_color_slider)
	lib_v.add_child(_color_section)

	_feedback_lbl = Label.new()
	_feedback_lbl.text = ""
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 18)
	_feedback_lbl.add_theme_color_override("font_color", EMERALD)
	root_v.add_child(_feedback_lbl)

	# Tombol Simpan / Beli & Simpan (Full-width Biru Langit)
	_btn_save = Button.new()
	_btn_save.text = "Simpan"
	_btn_save.custom_minimum_size = Vector2(0, 76)
	_btn_save.focus_mode = Control.FOCUS_NONE
	_btn_save.add_theme_font_size_override("font_size", 25)
	_btn_save.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.52, 0.88, 0.94), SKY_GLOW, 12, 1, 12))
	_btn_save.add_theme_stylebox_override("hover", _make_style(Color(0.20, 0.60, 0.96, 0.98), SKY_GLOW, 12, 2, 12))
	_btn_save.add_theme_stylebox_override("pressed", _make_style(Color(0.10, 0.42, 0.74, 0.98), SKY_GLOW, 12, 2, 12))
	_btn_save.add_theme_color_override("font_color", Color.WHITE)
	_btn_save.pressed.connect(_on_save_pressed)
	MultiTouchButtonHelper.attach(_btn_save)
	root_v.add_child(_btn_save)

	# 4. Top-Right: Pill "PUTAR KARAKTER" + Tombol Tutup X
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 1.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = -640.0
	top_bar.offset_right = -20.0
	top_bar.offset_top = 18.0
	top_bar.offset_bottom = 96.0
	top_bar.add_theme_constant_override("separation", 14)
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	add_child(top_bar)

	var rot_pill := PanelContainer.new()
	rot_pill.add_theme_stylebox_override("panel", _make_style(GLASS_DARK, BORDER_SUBTLE, 14, 1, 12))
	var rot_h := HBoxContainer.new()
	rot_h.add_theme_constant_override("separation", 12)
	var rot_lbl := Label.new()
	rot_lbl.text = "PUTAR KARAKTER"
	rot_lbl.add_theme_font_size_override("font_size", 18)
	rot_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	rot_h.add_child(rot_lbl)
	var rot_ico := _ShopIcon.new("rotate", SKY_GLOW)
	rot_ico.custom_minimum_size = Vector2(32, 32)
	rot_h.add_child(rot_ico)
	_rot_slider = HSlider.new()
	_rot_slider.min_value = -180.0
	_rot_slider.max_value = 180.0
	_rot_slider.value = 0.0
	_rot_slider.step = 1.0
	_rot_slider.custom_minimum_size = Vector2(210, 44)
	_style_sky_slider(_rot_slider)
	_rot_slider.value_changed.connect(func(v: float) -> void:
		if _updating_sliders:
			return
		_rotate_deg = v
		_push_camera_params()
	)
	rot_h.add_child(_rot_slider)
	rot_pill.add_child(rot_h)
	top_bar.add_child(rot_pill)

	var btn_close := Button.new()
	btn_close.text = "X"
	btn_close.custom_minimum_size = Vector2(76, 76)
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.add_theme_font_size_override("font_size", 28)
	btn_close.add_theme_stylebox_override("normal", _make_style(Color(0.32, 0.10, 0.12, 0.82), Color(0.96, 0.36, 0.36, 0.72), 14, 1, 4))
	btn_close.add_theme_stylebox_override("hover", _make_style(Color(0.55, 0.14, 0.16, 0.94), Color(1.0, 0.48, 0.48, 0.92), 14, 2, 4))
	btn_close.add_theme_color_override("font_color", Color(1.0, 0.90, 0.90))
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_shop(true)
	)
	MultiTouchButtonHelper.attach(btn_close)
	top_bar.add_child(btn_close)

	# 5. Right-Edge: 3 tombol fokus kamera (Kepala, Badan, Sepatu)
	var focus_rail := VBoxContainer.new()
	focus_rail.anchor_left = 1.0
	focus_rail.anchor_right = 1.0
	focus_rail.anchor_top = 0.5
	focus_rail.anchor_bottom = 0.5
	focus_rail.offset_left = -98.0
	focus_rail.offset_right = -20.0
	focus_rail.offset_top = -132.0
	focus_rail.offset_bottom = 132.0
	focus_rail.add_theme_constant_override("separation", 14)
	add_child(focus_rail)

	var presets := [
		{"icon": "head_focus", "zoom": 0.86, "height": 0.92, "tip": "Fokus Kepala"},
		{"icon": "body_focus", "zoom": 0.34, "height": 0.62, "tip": "Fokus Badan"},
		{"icon": "feet_focus", "zoom": 0.72, "height": 0.12, "tip": "Fokus Sepatu"},
	]
	for pd: Dictionary in presets:
		var fb := Button.new()
		fb.custom_minimum_size = Vector2(78, 78)
		fb.focus_mode = Control.FOCUS_NONE
		fb.tooltip_text = str(pd["tip"])
		fb.add_theme_stylebox_override("normal", _make_style(GLASS_DARK, BORDER_SUBTLE, 14, 1, 6))
		fb.add_theme_stylebox_override("hover", _make_style(GLASS_CARD_SEL, SKY_GLOW, 14, 2, 6))
		var fico := _ShopIcon.new(str(pd["icon"]), Color(0.94, 0.97, 1.0))
		fico.set_anchors_preset(Control.PRESET_FULL_RECT)
		fico.offset_left = 10
		fico.offset_top = 10
		fico.offset_right = -10
		fico.offset_bottom = -10
		fb.add_child(fico)
		var cz := float(pd["zoom"])
		var ch := float(pd["height"])
		fb.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_set_camera_preset(cz, ch)
		)
		MultiTouchButtonHelper.attach(fb)
		focus_rail.add_child(fb)

	# 6. Bottom-Right: Pill "KAMERA" + Reset + Zoom + Tinggi
	var cam_pill := PanelContainer.new()
	cam_pill.anchor_left = 1.0
	cam_pill.anchor_right = 1.0
	cam_pill.anchor_top = 1.0
	cam_pill.anchor_bottom = 1.0
	cam_pill.offset_left = -880.0
	cam_pill.offset_right = -20.0
	cam_pill.offset_top = -94.0
	cam_pill.offset_bottom = -18.0
	cam_pill.add_theme_stylebox_override("panel", _make_style(GLASS_DARK, BORDER_SUBTLE, 14, 1, 12))
	add_child(cam_pill)

	var cam_h := HBoxContainer.new()
	cam_h.add_theme_constant_override("separation", 12)
	cam_h.alignment = BoxContainer.ALIGNMENT_CENTER
	cam_pill.add_child(cam_h)

	var cam_lbl := Label.new()
	cam_lbl.text = "KAMERA"
	cam_lbl.add_theme_font_size_override("font_size", 18)
	cam_lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
	cam_h.add_child(cam_lbl)

	var btn_rst := Button.new()
	btn_rst.custom_minimum_size = Vector2(52, 52)
	btn_rst.focus_mode = Control.FOCUS_NONE
	btn_rst.add_theme_stylebox_override("normal", _make_style(Color.TRANSPARENT, Color.TRANSPARENT, 8, 0, 0))
	var rico := _ShopIcon.new("reset", SKY_GLOW)
	rico.set_anchors_preset(Control.PRESET_FULL_RECT)
	rico.offset_left = 6
	rico.offset_top = 6
	rico.offset_right = -6
	rico.offset_bottom = -6
	btn_rst.add_child(rico)
	btn_rst.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_rotate_deg = 0.0
		_set_camera_preset(0.32, 0.62)
	)
	MultiTouchButtonHelper.attach(btn_rst)
	cam_h.add_child(btn_rst)

	var z_lbl := Label.new()
	z_lbl.text = "Zoom"
	z_lbl.add_theme_font_size_override("font_size", 18)
	z_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	cam_h.add_child(z_lbl)

	_zoom_slider = HSlider.new()
	_zoom_slider.min_value = 0.0
	_zoom_slider.max_value = 100.0
	_zoom_slider.value = 32.0
	_zoom_slider.step = 1.0
	_zoom_slider.custom_minimum_size = Vector2(168, 44)
	_style_sky_slider(_zoom_slider)
	_zoom_slider.value_changed.connect(func(v: float) -> void:
		if _updating_sliders:
			return
		_zoom_norm = v / 100.0
		_zoom_pct_lbl.text = "%d%%" % roundi(v)
		_push_camera_params()
	)
	cam_h.add_child(_zoom_slider)

	_zoom_pct_lbl = Label.new()
	_zoom_pct_lbl.text = "32%"
	_zoom_pct_lbl.custom_minimum_size = Vector2(58, 0)
	_zoom_pct_lbl.add_theme_font_size_override("font_size", 18)
	_zoom_pct_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	cam_h.add_child(_zoom_pct_lbl)

	var h_lbl := Label.new()
	h_lbl.text = "Tinggi"
	h_lbl.add_theme_font_size_override("font_size", 18)
	h_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	cam_h.add_child(h_lbl)

	_height_slider = HSlider.new()
	_height_slider.min_value = 0.0
	_height_slider.max_value = 100.0
	_height_slider.value = 62.0
	_height_slider.step = 1.0
	_height_slider.custom_minimum_size = Vector2(168, 44)
	_style_sky_slider(_height_slider)
	_height_slider.value_changed.connect(func(v: float) -> void:
		if _updating_sliders:
			return
		_height_norm = v / 100.0
		_height_pct_lbl.text = "%d%%" % roundi(v)
		_push_camera_params()
	)
	cam_h.add_child(_height_slider)

	_height_pct_lbl = Label.new()
	_height_pct_lbl.text = "62%"
	_height_pct_lbl.custom_minimum_size = Vector2(58, 0)
	_height_pct_lbl.add_theme_font_size_override("font_size", 18)
	_height_pct_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	cam_h.add_child(_height_pct_lbl)

func open_shop(player: PlayerController) -> void:
	_player_ref = player
	var p := GameManager.current_profile
	if p == null:
		return
	_saved_snapshot = p.to_dict()
	_draft_profile = p.duplicate_profile()
	_active_cat_idx = 1
	_search_text = ""
	if _search_input != null:
		_search_input.text = ""
		_search_input.visible = false
	_feedback_lbl.text = ""
	_rotate_deg = 0.0
	_zoom_norm = 0.32
	_height_norm = 0.62
	_sync_camera_sliders()
	if _player_ref != null and _player_ref.camera_rig != null:
		var char_yaw := _player_ref.visual_root.global_rotation.y if _player_ref.visual_root != null else 0.0
		_player_ref.camera_rig.set_clothing_shop_mode(true, char_yaw)
		_push_camera_params()
	_refresh_all()
	visible = true

func close_shop(revert_unsaved: bool = true) -> void:
	if not visible:
		return
	visible = false
	if _player_ref != null and _player_ref.camera_rig != null:
		_player_ref.camera_rig.set_clothing_shop_mode(false)
	if revert_unsaved and _player_ref != null and _player_ref.visual_root != null and GameManager.current_profile != null:
		_player_ref.visual_root.apply_profile(GameManager.current_profile)
	_drag_finger = -1
	_drag_mouse = false
	emit_signal("closed")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_drag_finger = -1
		_drag_mouse = false

func _on_drag_zone_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled and _drag_finger == -1:
			_drag_finger = st.index
			_last_drag_x = st.position.x
			_drag_zone.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			_drag_zone.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _drag_finger == -1:
			_drag_mouse = true
			_last_drag_x = mb.position.x
			_drag_zone.accept_event()

func _input(event: InputEvent) -> void:
	if not visible:
		_drag_finger = -1
		_drag_mouse = false
		return
	if _drag_finger != -1:
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if (not st.pressed or st.canceled) and st.index == _drag_finger:
				_drag_finger = -1
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.index == _drag_finger:
				var dx := sd.position.x - _last_drag_x
				_last_drag_x = sd.position.x
				_rotate_deg = wrapf(_rotate_deg - dx * 0.40, -180.0, 180.0)
				_sync_camera_sliders()
				_push_camera_params()
	if _drag_mouse:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device != -1 and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_drag_mouse = false
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != -1:
				var dx := mm.position.x - _last_drag_x
				_last_drag_x = mm.position.x
				_rotate_deg = wrapf(_rotate_deg - dx * 0.40, -180.0, 180.0)
				_sync_camera_sliders()
				_push_camera_params()

func _set_camera_preset(z_norm: float, h_norm: float) -> void:
	_zoom_norm = clampf(z_norm, 0.0, 1.0)
	_height_norm = clampf(h_norm, 0.0, 1.0)
	_sync_camera_sliders()
	_push_camera_params()

func _sync_camera_sliders() -> void:
	_updating_sliders = true
	if _rot_slider != null:
		_rot_slider.value = _rotate_deg
	if _zoom_slider != null:
		_zoom_slider.value = _zoom_norm * 100.0
	if _zoom_pct_lbl != null:
		_zoom_pct_lbl.text = "%d%%" % roundi(_zoom_norm * 100.0)
	if _height_slider != null:
		_height_slider.value = _height_norm * 100.0
	if _height_pct_lbl != null:
		_height_pct_lbl.text = "%d%%" % roundi(_height_norm * 100.0)
	_updating_sliders = false

func _push_camera_params() -> void:
	if _player_ref != null and _player_ref.camera_rig != null:
		_player_ref.camera_rig.set_shop_camera_params(_zoom_norm, _height_norm, _rotate_deg)

func _step_category(delta_i: int) -> void:
	AudioManager.play_ui_click()
	_active_cat_idx = posmod(_active_cat_idx + delta_i, CATEGORIES.size())
	_feedback_lbl.text = ""
	_refresh_all()

func _get_cat_info() -> Dictionary:
	return CATEGORIES[clampi(_active_cat_idx, 0, CATEGORIES.size() - 1)]

func _get_items_for_style(style_cat: String) -> Array:
	var gender := _draft_profile.gender if _draft_profile != null else "Pria"
	match style_cat:
		"hair_style":
			return WardrobeCatalog.get_hair_styles_for_gender(gender)
		"shirt_style":
			return WardrobeCatalog.SHIRT_STYLES
		"pants_style":
			return WardrobeCatalog.PANTS_STYLES
		"shoe_style":
			return WardrobeCatalog.SHOE_STYLES
		"glasses":
			return WardrobeCatalog.GLASSES_STYLES
		"hat":
			return WardrobeCatalog.HAT_STYLES
		"bag":
			return WardrobeCatalog.BAG_STYLES
	return []

func _get_palette_for_color(color_cat: String) -> Array:
	match color_cat:
		"hair_color":
			return WardrobeCatalog.HAIR_COLORS
		"shirt_color":
			return WardrobeCatalog.SHIRT_COLORS
		"pants_color":
			return WardrobeCatalog.PANTS_COLORS
		"shoe_color":
			return WardrobeCatalog.SHOE_COLORS
	return []

func _get_profile_val(prof: PlayerProfile, cat: String) -> int:
	if prof == null:
		return 0
	match cat:
		"hair_style": return prof.hair_style_index
		"hair_color": return prof.hair_color_index
		"shirt_style": return prof.shirt_style_index
		"shirt_color": return prof.shirt_color_index
		"pants_style": return prof.pants_style_index
		"pants_color": return prof.pants_color_index
		"shoe_style": return prof.shoe_style_index
		"shoe_color": return prof.shoe_color_index
		"glasses": return prof.glasses_index
		"hat": return prof.hat_index
		"bag": return prof.bag_index
	return 0

func _set_profile_val(prof: PlayerProfile, cat: String, val: int) -> void:
	if prof == null:
		return
	match cat:
		"hair_style": prof.hair_style_index = val
		"hair_color": prof.hair_color_index = val
		"shirt_style": prof.shirt_style_index = val
		"shirt_color": prof.shirt_color_index = val
		"pants_style": prof.pants_style_index = val
		"pants_color": prof.pants_color_index = val
		"shoe_style": prof.shoe_style_index = val
		"shoe_color": prof.shoe_color_index = val
		"glasses": prof.glasses_index = val
		"hat": prof.hat_index = val
		"bag": prof.bag_index = val

func _apply_live_preview() -> void:
	if _player_ref != null and _player_ref.visual_root != null and _draft_profile != null:
		_player_ref.visual_root.apply_profile(_draft_profile)

func _refresh_all() -> void:
	var p := GameManager.current_profile
	var gender := p.gender if p != null else "Pria"
	var cash_s := GameManager.format_rupiah(p.cash) if p != null else "Rp 0"
	_subtitle_lbl.text = "Gender: %s  •  Tunai: %s" % [gender, cash_s]

	var cat := _get_cat_info()
	_cat_title_lbl.text = str(cat["label"])
	_rebuild_rail()
	_rebuild_grid()
	_rebuild_color_section()
	_refresh_save_button()

func _rebuild_rail() -> void:
	for c: Node in _left_rail_box.get_children():
		c.queue_free()
	for i in range(CATEGORIES.size()):
		var cd := CATEGORIES[i]
		var active := (i == _active_cat_idx)
		var b := Button.new()
		b.custom_minimum_size = Vector2(78, 78)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = str(cd["label"])
		b.add_theme_stylebox_override("normal", _make_style(SKY if active else Color.TRANSPARENT, SKY_GLOW if active else Color.TRANSPARENT, 13, 2 if active else 0, 7))
		b.add_theme_stylebox_override("hover", _make_style(SKY if active else GLASS_CARD, SKY_GLOW, 13, 2, 7))
		var ico := _ShopIcon.new(str(cd["icon"]), Color.WHITE if active else Color(0.78, 0.86, 0.94, 0.86), Color.WHITE if active else Color(0.78, 0.86, 0.94, 0.76))
		ico.set_anchors_preset(Control.PRESET_FULL_RECT)
		ico.offset_left = 10
		ico.offset_top = 10
		ico.offset_right = -10
		ico.offset_bottom = -10
		b.add_child(ico)
		var cap_i := i
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_active_cat_idx = cap_i
			_feedback_lbl.text = ""
			match str(cd["id"]):
				"rambut", "kacamata", "topi":
					_set_camera_preset(0.84, 0.92)
				"celana":
					_set_camera_preset(0.38, 0.34)
				"sepatu":
					_set_camera_preset(0.72, 0.12)
				_:
					_set_camera_preset(0.32, 0.62)
			call_deferred("_refresh_all")
		)
		MultiTouchButtonHelper.attach(b)
		_left_rail_box.add_child(b)

func _rebuild_grid() -> void:
	for c: Node in _grid.get_children():
		c.queue_free()
	var cat := _get_cat_info()
	var style_cat := str(cat["style_cat"])
	var color_cat := str(cat["color_cat"])
	var icon_kind := str(cat["icon"])
	var items := _get_items_for_style(style_cat)
	var cur_idx := _get_profile_val(_draft_profile, style_cat)
	var palette := _get_palette_for_color(color_cat)
	var active_col := Color(0.84, 0.90, 0.98)
	if not palette.is_empty():
		active_col = WardrobeCatalog.get_color(palette, _get_profile_val(_draft_profile, color_cat), active_col)

	for i in range(items.size()):
		var entry: Dictionary = items[i]
		var item_name := str(entry.get("name", "?"))
		var item_id := str(entry.get("id", ""))
		if not _search_text.is_empty() and not item_name.to_lower().contains(_search_text):
			continue
		var owned := RoleplayManager.owns_wardrobe_item(style_cat, i)
		var price := WardrobeCatalog.get_price(style_cat, i)
		var is_sel := (i == cur_idx)

		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 164)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_NONE
		card.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.text = ""
		var bg := GLASS_CARD_SEL if is_sel else GLASS_CARD
		var bdr := SKY_GLOW if is_sel else (Color(0.20, 0.86, 0.56, 0.58) if owned else BORDER_SUBTLE)
		card.add_theme_stylebox_override("normal", _make_style(bg, bdr, 12, 3 if is_sel else 1, 5))
		card.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.08), SKY_GLOW, 12, 3 if is_sel else 2, 5))

		var idx_lbl := Label.new()
		idx_lbl.text = str(i + 1)
		idx_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		idx_lbl.offset_left = -46
		idx_lbl.offset_right = -8
		idx_lbl.offset_top = 6
		idx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		idx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		idx_lbl.add_theme_font_size_override("font_size", 17)
		idx_lbl.add_theme_color_override("font_color", SKY_GLOW if is_sel else Color(0.72, 0.82, 0.92, 0.86))
		card.add_child(idx_lbl)

		var ico_k := "none" if item_id == "none" else icon_kind
		var ico_fill := Color(0.78, 0.86, 0.96, 0.88) if palette.is_empty() else active_col
		var ico := _ShopIcon.new(ico_k, Color(0.96, 0.98, 1.0, 0.92), ico_fill)
		ico.set_anchors_preset(Control.PRESET_CENTER)
		ico.offset_left = -40
		ico.offset_top = -50
		ico.offset_right = 40
		ico.offset_bottom = 30
		card.add_child(ico)

		var name_lbl := Label.new()
		name_lbl.text = item_name
		name_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_lbl.offset_left = 6
		name_lbl.offset_right = -6
		name_lbl.offset_top = -48
		name_lbl.offset_bottom = -24
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
		card.add_child(name_lbl)

		var price_lbl := Label.new()
		price_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		price_lbl.offset_left = 6
		price_lbl.offset_right = -6
		price_lbl.offset_top = -24
		price_lbl.offset_bottom = -5
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price_lbl.add_theme_font_size_override("font_size", 15)
		if owned:
			price_lbl.text = "DIMILIKI"
			price_lbl.add_theme_color_override("font_color", EMERALD)
		elif price <= 0:
			price_lbl.text = "GRATIS"
			price_lbl.add_theme_color_override("font_color", EMERALD)
		else:
			price_lbl.text = "Rp %dK" % int(round(float(price) / 1000.0))
			price_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.24))
		card.add_child(price_lbl)

		var cap_i := i
		card.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_set_profile_val(_draft_profile, style_cat, cap_i)
			_apply_live_preview()
			_feedback_lbl.text = ""
			call_deferred("_rebuild_grid")
			call_deferred("_refresh_save_button")
		)
		_grid.add_child(card)

func _rebuild_color_section() -> void:
	for c: Node in _color_swatches.get_children():
		c.queue_free()
	var cat := _get_cat_info()
	var color_cat := str(cat["color_cat"])
	var palette := _get_palette_for_color(color_cat)
	if palette.is_empty():
		_color_section.visible = false
		return
	_color_section.visible = true
	var cur_col := clampi(_get_profile_val(_draft_profile, color_cat), 0, palette.size() - 1)
	_updating_sliders = true
	_color_slider.min_value = 0.0
	_color_slider.max_value = float(maxi(1, palette.size() - 1))
	_color_slider.value = float(cur_col)
	_updating_sliders = false
	_color_count_lbl.text = "%d / %d" % [cur_col + 1, palette.size()]

	for i in range(palette.size()):
		var entry: Dictionary = palette[i]
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(38, 38)
		sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw.focus_mode = Control.FOCUS_NONE
		var swatch_col: Color = entry.get("color", Color.WHITE)
		sw.add_theme_stylebox_override("normal", _make_style(swatch_col, SKY_GLOW if i == cur_col else Color(1, 1, 1, 0.28), 7, 3 if i == cur_col else 1, 0))
		var cap_ci := i
		sw.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_set_profile_val(_draft_profile, color_cat, cap_ci)
			_apply_live_preview()
			call_deferred("_rebuild_color_section")
			call_deferred("_rebuild_grid")
			call_deferred("_refresh_save_button")
		)
		MultiTouchButtonHelper.attach(sw)
		_color_swatches.add_child(sw)

func _on_color_slider_changed(v: float) -> void:
	if _updating_sliders:
		return
	var cat := _get_cat_info()
	var color_cat := str(cat["color_cat"])
	if color_cat.is_empty():
		return
	var palette := _get_palette_for_color(color_cat)
	if palette.is_empty():
		return
	var idx := clampi(roundi(v), 0, palette.size() - 1)
	_set_profile_val(_draft_profile, color_cat, idx)
	_apply_live_preview()
	_color_count_lbl.text = "%d / %d" % [idx + 1, palette.size()]
	_rebuild_grid()
	_refresh_save_button()

func _collect_pending_purchases() -> Array[Dictionary]:
	var all_cats: Array[String] = [
		"hair_style", "hair_color",
		"shirt_style", "shirt_color",
		"pants_style", "pants_color",
		"shoe_style", "shoe_color",
		"glasses", "hat", "bag",
	]
	var out: Array[Dictionary] = []
	var real_p := GameManager.current_profile
	if real_p == null or _draft_profile == null:
		return out
	for c_key: String in all_cats:
		var draft_v := _get_profile_val(_draft_profile, c_key)
		var real_v := _get_profile_val(real_p, c_key)
		if draft_v != real_v:
			var owned := RoleplayManager.owns_wardrobe_item(c_key, draft_v)
			var price := 0 if owned else WardrobeCatalog.get_price(c_key, draft_v)
			out.append({"cat": c_key, "idx": draft_v, "owned": owned, "price": price})
	return out

func _refresh_save_button() -> void:
	var pending := _collect_pending_purchases()
	var total_cost := 0
	for it: Dictionary in pending:
		if not bool(it["owned"]):
			total_cost += int(it["price"])
	if total_cost > 0:
		_btn_save.text = "Beli & Simpan  •  %s" % GameManager.format_rupiah(total_cost)
	else:
		_btn_save.text = "Simpan"

func _on_save_pressed() -> void:
	AudioManager.play_ui_click()
	var pending := _collect_pending_purchases()
	if pending.is_empty():
		_feedback_lbl.add_theme_color_override("font_color", EMERALD)
		_feedback_lbl.text = "Penampilan sudah tersimpan."
		return

	var real_p := GameManager.current_profile
	if real_p == null:
		_feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.36, 0.36))
		_feedback_lbl.text = "Profil karakter belum aktif."
		return
	var total_cost := 0
	for it: Dictionary in pending:
		if not bool(it["owned"]):
			total_cost += int(it["price"])
	if total_cost > 0 and (real_p.cash + real_p.bank_balance) < total_cost:
		_feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.36, 0.36))
		_feedback_lbl.text = "Saldo kurang (%s)!" % GameManager.format_rupiah(total_cost)
		return

	var ok_all := true
	for it: Dictionary in pending:
		var ck := str(it["cat"])
		var ci := int(it["idx"])
		var res := RoleplayManager.buy_wardrobe_item(ck, ci, true) if not bool(it["owned"]) else RoleplayManager.equip_owned_wardrobe_item(ck, ci, true)
		if not bool(res.get("ok", false)):
			ok_all = false
			_feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.36, 0.36))
			_feedback_lbl.text = str(res.get("error", "Gagal menyimpan."))
			break
	if ok_all:
		if GameManager.current_profile != null:
			_draft_profile = GameManager.current_profile.duplicate_profile()
		_feedback_lbl.add_theme_color_override("font_color", EMERALD)
		_feedback_lbl.text = "Berhasil disimpan!" if total_cost == 0 else "Pembelian & penampilan tersimpan!"
		_refresh_all()
