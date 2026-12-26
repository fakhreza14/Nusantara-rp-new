class_name UIThemeHelper
extends RefCounted

## Utilitas tema UI konsisten untuk resolusi layar HP Android (high-contrast, touch-friendly).

const COL_BG_DARK := Color(0.047, 0.067, 0.106, 0.92)
const COL_PANEL := Color(0.075, 0.106, 0.165, 0.94)
const COL_CARD := Color(0.102, 0.145, 0.220, 0.90)
const COL_GOLD := Color(0.961, 0.620, 0.043, 1.0)
const COL_GOLD_SOFT := Color(0.961, 0.620, 0.043, 0.28)
const COL_EMERALD := Color(0.063, 0.725, 0.506, 1.0)
const COL_BORDER := Color(0.24, 0.31, 0.43, 0.7)
const COL_TEXT_PRIMARY := Color(0.96, 0.97, 0.99, 1.0)
const COL_TEXT_MUTED := Color(0.64, 0.70, 0.80, 1.0)
const COL_DANGER := Color(0.88, 0.24, 0.28, 1.0)

static func make_panel_style(bg_color: Color = COL_PANEL, border_color: Color = COL_BORDER, radius: int = 16, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0, 0, 0, 0.38)
	sb.shadow_size = 10
	return sb

static func style_button(btn: Button, primary: bool = false, danger: bool = false) -> void:
	var normal_bg := Color(0.118, 0.165, 0.247, 0.95)
	var hover_bg := Color(0.165, 0.227, 0.333, 1.0)
	var pressed_bg := Color(0.086, 0.122, 0.184, 1.0)
	var border := COL_BORDER
	var text_col := COL_TEXT_PRIMARY

	if primary:
		normal_bg = Color(0.91, 0.56, 0.04, 1.0)
		hover_bg = Color(0.98, 0.65, 0.10, 1.0)
		pressed_bg = Color(0.75, 0.44, 0.02, 1.0)
		border = Color(1.0, 0.82, 0.4, 0.9)
		text_col = Color(0.05, 0.06, 0.09, 1.0)
	elif danger:
		normal_bg = Color(0.55, 0.14, 0.18, 0.95)
		hover_bg = Color(0.72, 0.19, 0.24, 1.0)
		pressed_bg = Color(0.42, 0.10, 0.14, 1.0)
		border = COL_DANGER

	var sb_n := make_panel_style(normal_bg, border, 12, 2)
	sb_n.content_margin_top = 12
	sb_n.content_margin_bottom = 12
	sb_n.content_margin_left = 18
	sb_n.content_margin_right = 18

	var sb_h: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = hover_bg

	var sb_p: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = pressed_bg

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 56.0)

static func style_touch_button(btn: Button, primary: bool = false, danger: bool = false) -> void:
	var normal_bg := Color(0.08, 0.12, 0.19, 0.34)
	var hover_bg := Color(0.14, 0.20, 0.30, 0.48)
	var pressed_bg := Color(0.96, 0.62, 0.04, 0.62)
	var border := Color(0.75, 0.85, 0.98, 0.44)
	var text_col := Color(0.97, 0.98, 1.0, 0.92)

	if primary:
		normal_bg = Color(0.92, 0.58, 0.05, 0.42)
		hover_bg = Color(0.98, 0.65, 0.10, 0.56)
		pressed_bg = Color(0.98, 0.65, 0.10, 0.72)
		border = Color(1.0, 0.84, 0.42, 0.58)
		text_col = Color(1.0, 0.97, 0.90, 0.95)
	elif danger:
		normal_bg = Color(0.62, 0.16, 0.20, 0.38)
		hover_bg = Color(0.78, 0.22, 0.27, 0.54)
		pressed_bg = Color(0.88, 0.24, 0.28, 0.70)
		border = Color(0.95, 0.42, 0.45, 0.55)

	var sb_n := make_panel_style(normal_bg, border, 16, 2)
	sb_n.content_margin_top = 12
	sb_n.content_margin_bottom = 12
	sb_n.content_margin_left = 18
	sb_n.content_margin_right = 18
	sb_n.shadow_color = Color(0, 0, 0, 0.20)
	sb_n.shadow_size = 5

	var sb_h: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = hover_bg

	var sb_p: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = pressed_bg
	sb_p.border_color = Color(1, 1, 1, 0.75)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 62.0)

static func style_input(line_edit: LineEdit) -> void:
	var sb := make_panel_style(Color(0.055, 0.078, 0.125, 0.98), COL_BORDER, 10, 2)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	var sb_f: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	sb_f.border_color = COL_GOLD
	line_edit.add_theme_stylebox_override("normal", sb)
	line_edit.add_theme_stylebox_override("focus", sb_f)
	line_edit.add_theme_color_override("font_color", COL_TEXT_PRIMARY)
	line_edit.custom_minimum_size.y = 54.0
