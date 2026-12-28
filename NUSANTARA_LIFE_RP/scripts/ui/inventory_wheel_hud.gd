class_name NusantaraInventoryWheelHUD
extends Control

## UI Inventory 3-Kolom Gaya FiveM (Translucent Dark Glass, skala 1920x1080 Android):
## - Kiri  : YOUR INVENTORY (Fast Slots 1-5, Grid 5 kolom dengan foto item, Pockets)
## - Tengah: YOUR CLOTHES (transparan menghadap karakter 3D, rel slot pakaian kiri & kanan + status)
## - Kanan : DROP (Grid 5 kolom item di tanah untuk Buang / Ambil)
## Diperbaiki agar stabil di Godot 4.3 Android dengan TouchScrollHelper anti salah-telan tap.

signal closed
signal item_activated(item_id: String)
signal open_shop_requested

const SKY := Color(0.18, 0.62, 0.96, 1.0)
const SKY_GLOW := Color(0.32, 0.74, 1.0, 0.95)
const GLASS_PANEL := Color(0.04, 0.06, 0.10, 0.60)
const GLASS_SLOT := Color(0.05, 0.08, 0.13, 0.74)
const GLASS_SLOT_EMPTY := Color(0.04, 0.07, 0.11, 0.46)
const GLASS_SLOT_SEL := Color(0.09, 0.22, 0.36, 0.90)
const BORDER_SUBTLE := Color(1.0, 1.0, 1.0, 0.12)
const BORDER_EMPTY := Color(1.0, 1.0, 1.0, 0.07)
const EMERALD := Color(0.18, 0.86, 0.56, 1.0)
const MIN_GRID_SLOTS := 20

@onready var left_panel: PanelContainer = $MainMargin/ColumnsHBox/LeftPanel
@onready var inv_badge: Control = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvHeader/InvBadge
@onready var inv_weight_lbl: Label = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvHeader/InvWeightLabel
@onready var btn_inv_search: Button = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvHeader/BtnInvSearch
@onready var inv_weight_bar: ProgressBar = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvWeightBar
@onready var inv_search_input: LineEdit = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvSearchInput
@onready var fast_slots_row: HBoxContainer = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/FastSlotsRow
@onready var inv_scroll: ScrollContainer = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvScroll
@onready var inv_grid: GridContainer = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/InvScroll/InvGrid
@onready var action_strip: PanelContainer = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip
@onready var sel_icon: TextureRect = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/SelIcon
@onready var sel_name: Label = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/SelInfo/SelName
@onready var sel_meta: Label = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/SelInfo/SelMeta
@onready var btn_use_equip: Button = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/BtnUseEquip
@onready var btn_fast: Button = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/BtnFast
@onready var btn_transfer: Button = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/BtnTransfer
@onready var btn_shop: Button = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/ActionStrip/ActionHBox/BtnShop
@onready var pocket_badge: Control = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/PocketsHeader/PocketBadge
@onready var pocket_cash_lbl: Label = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/PocketsHeader/PocketCashLabel
@onready var pockets_row: HBoxContainer = $MainMargin/ColumnsHBox/LeftPanel/LeftVBox/PocketsRow

@onready var clothes_badge: Control = $MainMargin/ColumnsHBox/CenterPanel/CenterVBox/ClothesHeader/ClothesBadge
@onready var left_rail: VBoxContainer = $MainMargin/ColumnsHBox/CenterPanel/CenterVBox/ClothesBody/LeftRail
@onready var right_rail: VBoxContainer = $MainMargin/ColumnsHBox/CenterPanel/CenterVBox/ClothesBody/RightRail
@onready var status_row: HBoxContainer = $MainMargin/ColumnsHBox/CenterPanel/CenterVBox/StatusRow

@onready var right_panel: PanelContainer = $MainMargin/ColumnsHBox/RightPanel
@onready var drop_badge: Control = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropHeader/DropBadge
@onready var drop_weight_lbl: Label = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropHeader/DropWeightLabel
@onready var btn_drop_search: Button = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropHeader/BtnDropSearch
@onready var btn_close: Button = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropHeader/BtnClose
@onready var drop_weight_bar: ProgressBar = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropWeightBar
@onready var drop_search_input: LineEdit = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropSearchInput
@onready var drop_hint_lbl: Label = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropHintRow/DropHintLabel
@onready var drop_scroll: ScrollContainer = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropScroll
@onready var drop_grid: GridContainer = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropScroll/DropGrid
@onready var drop_footer: Label = $MainMargin/ColumnsHBox/RightPanel/RightVBox/DropFooter

var _selected_id: String = ""
var _selected_source: String = "inv" # "inv" | "drop"
var _inv_filter: String = ""
var _drop_filter: String = ""
var _fast_cursor: int = 0
var _player_ref: Node = null
var _refresh_queued: bool = false

class _VectorIcon extends Control:
	var icon_kind: String = "bag"
	var icon_color: Color = Color.WHITE

	func _init(kind: String = "bag", col: Color = Color.WHITE) -> void:
		icon_kind = kind
		icon_color = col
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size * 0.5
		var w := maxf(2.0, s * 0.085)
		match icon_kind:
			"bag":
				draw_rect(Rect2(c.x - s*0.26, c.y - s*0.12, s*0.52, s*0.42), icon_color, true)
				draw_arc(Vector2(c.x, c.y - s*0.12), s*0.15, PI, TAU, 16, icon_color, w * 1.1, true)
			"box":
				var pts := PackedVector2Array([
					c + Vector2(0, -s*0.30),
					c + Vector2(s*0.28, -s*0.14),
					c + Vector2(s*0.28, s*0.16),
					c + Vector2(0, s*0.32),
					c + Vector2(-s*0.28, s*0.16),
					c + Vector2(-s*0.28, -s*0.14),
				])
				var closed_pts := pts.duplicate()
				closed_pts.append(pts[0])
				draw_polyline(closed_pts, icon_color, w, true)
				draw_line(c + Vector2(-s*0.28, -s*0.14), c + Vector2(0, 0), icon_color, w, true)
				draw_line(c + Vector2(s*0.28, -s*0.14), c + Vector2(0, 0), icon_color, w, true)
				draw_line(c + Vector2(0, 0), c + Vector2(0, s*0.32), icon_color, w, true)
			"pocket":
				var p := PackedVector2Array([
					c + Vector2(-s*0.30, -s*0.28),
					c + Vector2(s*0.30, -s*0.28),
					c + Vector2(s*0.30, s*0.10),
					c + Vector2(0, s*0.34),
					c + Vector2(-s*0.30, s*0.10),
				])
				draw_colored_polygon(p, icon_color)
			"search":
				draw_arc(c + Vector2(-s*0.07, -s*0.07), s*0.20, 0.0, TAU, 20, icon_color, w, true)
				draw_line(c + Vector2(s*0.08, s*0.08), c + Vector2(s*0.26, s*0.26), icon_color, w * 1.15, true)
			"hat":
				draw_rect(Rect2(c.x - s*0.34, c.y + s*0.04, s*0.68, s*0.11), icon_color, true)
				var crown := PackedVector2Array([
					c + Vector2(-s*0.22, s*0.04),
					c + Vector2(-s*0.15, -s*0.22),
					c + Vector2(s*0.15, -s*0.22),
					c + Vector2(s*0.22, s*0.04),
				])
				draw_colored_polygon(crown, icon_color)
			"shirt":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.14, -s*0.26),
					c + Vector2(-s*0.34, -s*0.10),
					c + Vector2(-s*0.24, s*0.06),
					c + Vector2(-s*0.17, 0.0),
					c + Vector2(-s*0.17, s*0.28),
					c + Vector2(s*0.17, s*0.28),
					c + Vector2(s*0.17, 0.0),
					c + Vector2(s*0.24, s*0.06),
					c + Vector2(s*0.34, -s*0.10),
					c + Vector2(s*0.14, -s*0.26),
					c + Vector2(0.0, -s*0.18),
				])
				draw_colored_polygon(pts, icon_color)
			"vest":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.20, -s*0.26),
					c + Vector2(-s*0.08, -s*0.26),
					c + Vector2(0.0, -s*0.06),
					c + Vector2(s*0.08, -s*0.26),
					c + Vector2(s*0.20, -s*0.26),
					c + Vector2(s*0.24, s*0.26),
					c + Vector2(-s*0.24, s*0.26),
				])
				draw_colored_polygon(pts, icon_color)
			"pants":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.20, -s*0.28),
					c + Vector2(s*0.20, -s*0.28),
					c + Vector2(s*0.24, s*0.30),
					c + Vector2(s*0.06, s*0.30),
					c + Vector2(0.0, -s*0.02),
					c + Vector2(-s*0.06, s*0.30),
					c + Vector2(-s*0.24, s*0.30),
				])
				draw_colored_polygon(pts, icon_color)
			"shoes":
				var pts := PackedVector2Array([
					c + Vector2(-s*0.30, s*0.18),
					c + Vector2(s*0.32, s*0.18),
					c + Vector2(s*0.32, s*0.05),
					c + Vector2(s*0.12, 0.0),
					c + Vector2(-s*0.04, -s*0.20),
					c + Vector2(-s*0.24, -s*0.14),
					c + Vector2(-s*0.30, s*0.04),
				])
				draw_colored_polygon(pts, icon_color)
			"hanger":
				draw_arc(c + Vector2(0, -s*0.18), s*0.08, PI * 0.9, TAU + 0.25, 14, icon_color, w, true)
				var tri := PackedVector2Array([
					c + Vector2(0, -s*0.10),
					c + Vector2(s*0.30, s*0.18),
					c + Vector2(-s*0.30, s*0.18),
					c + Vector2(0, -s*0.10),
				])
				draw_polyline(tri, icon_color, w, true)
			"mask":
				draw_circle(c, s*0.24, icon_color)
				var eye := Color(0.06, 0.09, 0.14, 0.95)
				draw_rect(Rect2(c.x - s*0.13, c.y - s*0.07, s*0.09, s*0.06), eye, true)
				draw_rect(Rect2(c.x + s*0.04, c.y - s*0.07, s*0.09, s*0.06), eye, true)
				draw_line(c + Vector2(-s*0.08, s*0.10), c + Vector2(s*0.08, s*0.10), eye, w * 0.9, true)
			"glasses":
				draw_arc(c + Vector2(-s*0.16, 0), s*0.11, 0, TAU, 16, icon_color, w, true)
				draw_arc(c + Vector2(s*0.16, 0), s*0.11, 0, TAU, 16, icon_color, w, true)
				draw_line(c + Vector2(-s*0.05, 0), c + Vector2(s*0.05, 0), icon_color, w, true)
			"id":
				draw_rect(Rect2(c.x - s*0.28, c.y - s*0.19, s*0.56, s*0.38), icon_color, false, w)
				draw_circle(c + Vector2(-s*0.12, -s*0.03), s*0.06, icon_color)
				draw_line(c + Vector2(s*0.02, -s*0.05), c + Vector2(s*0.20, -s*0.05), icon_color, w * 0.85, true)
				draw_line(c + Vector2(s*0.02, s*0.06), c + Vector2(s*0.17, s*0.06), icon_color, w * 0.85, true)
			"phone":
				draw_rect(Rect2(c.x - s*0.16, c.y - s*0.28, s*0.32, s*0.56), icon_color, false, w)
				draw_circle(c + Vector2(0, s*0.18), s*0.035, icon_color)
			"gun":
				draw_rect(Rect2(c.x - s*0.26, c.y - s*0.14, s*0.52, s*0.14), icon_color, true)
				draw_rect(Rect2(c.x - s*0.20, c.y, s*0.14, s*0.22), icon_color, true)
			"lock":
				draw_rect(Rect2(c.x - s*0.16, c.y - s*0.02, s*0.32, s*0.26), icon_color, true)
				draw_arc(c + Vector2(0, -s*0.04), s*0.11, PI, TAU, 14, icon_color, w, true)
			"heart":
				draw_circle(c + Vector2(-s*0.11, -s*0.06), s*0.12, icon_color)
				draw_circle(c + Vector2(s*0.11, -s*0.06), s*0.12, icon_color)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-s*0.22, -s*0.01),
					c + Vector2(s*0.22, -s*0.01),
					c + Vector2(0, s*0.26),
				]), icon_color)
			"shield":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -s*0.26),
					c + Vector2(s*0.22, -s*0.14),
					c + Vector2(s*0.18, s*0.08),
					c + Vector2(0, s*0.26),
					c + Vector2(-s*0.18, s*0.08),
					c + Vector2(-s*0.22, -s*0.14),
				]), icon_color)
			"drop":
				draw_circle(c + Vector2(0, s*0.08), s*0.15, icon_color)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -s*0.24),
					c + Vector2(s*0.14, s*0.04),
					c + Vector2(-s*0.14, s*0.04),
				]), icon_color)
			"food":
				# Bowl + warm steam lines for hunger icon
				draw_arc(c + Vector2(0, s*0.04), s*0.22, 0.0, PI, 16, icon_color, w * 1.15, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-s*0.23, s*0.03),
					c + Vector2(s*0.23, s*0.03),
					c + Vector2(s*0.15, s*0.22),
					c + Vector2(-s*0.15, s*0.22),
				]), icon_color)
				draw_line(c + Vector2(-s*0.09, -s*0.06), c + Vector2(-s*0.09, -s*0.21), icon_color, w * 0.8, true)
				draw_line(c + Vector2(s*0.0, -s*0.08), c + Vector2(s*0.0, -s*0.25), icon_color, w * 0.8, true)
				draw_line(c + Vector2(s*0.09, -s*0.06), c + Vector2(s*0.09, -s*0.21), icon_color, w * 0.8, true)

func _ready() -> void:
	visible = false
	_apply_chrome_styles()
	_mount_header_badges()
	_attach_touch_scrollers()
	_connect_signals()
	if InventoryManager != null:
		if not InventoryManager.inventory_changed.is_connected(_on_inventory_changed):
			InventoryManager.inventory_changed.connect(_on_inventory_changed)
		if not InventoryManager.equipped_changed.is_connected(_on_equipped_changed):
			InventoryManager.equipped_changed.connect(_on_equipped_changed)

func _exit_tree() -> void:
	if InventoryManager != null:
		if InventoryManager.inventory_changed.is_connected(_on_inventory_changed):
			InventoryManager.inventory_changed.disconnect(_on_inventory_changed)
		if InventoryManager.equipped_changed.is_connected(_on_equipped_changed):
			InventoryManager.equipped_changed.disconnect(_on_equipped_changed)

func _make_glass_style(bg: Color, border: Color, radius: int = 10, border_w: int = 1, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb

func _make_bar_style(bg: Color, radius: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	return sb

func _style_mini_btn(btn: Button, primary: bool = false, danger: bool = false) -> void:
	var bg: Color = Color(0.14, 0.50, 0.86, 0.92) if primary else (Color(0.55, 0.16, 0.20, 0.88) if danger else Color(0.08, 0.12, 0.18, 0.88))
	var bdr: Color = SKY_GLOW if primary else (Color(0.95, 0.36, 0.36, 0.75) if danger else BORDER_SUBTLE)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_glass_style(bg, bdr, 8, 1, 6))
	btn.add_theme_stylebox_override("hover", _make_glass_style(bg.lightened(0.12), SKY_GLOW, 8, 2, 6))
	btn.add_theme_stylebox_override("pressed", _make_glass_style(bg.darkened(0.12), SKY_GLOW, 8, 2, 6))
	btn.add_theme_stylebox_override("disabled", _make_glass_style(Color(0.05, 0.08, 0.12, 0.48), BORDER_EMPTY, 8, 1, 6))
	btn.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.60))

func _apply_chrome_styles() -> void:
	left_panel.add_theme_stylebox_override("panel", _make_glass_style(GLASS_PANEL, BORDER_SUBTLE, 14, 1, 14))
	right_panel.add_theme_stylebox_override("panel", _make_glass_style(GLASS_PANEL, BORDER_SUBTLE, 14, 1, 14))
	action_strip.add_theme_stylebox_override("panel", _make_glass_style(Color(0.05, 0.08, 0.14, 0.86), BORDER_SUBTLE, 10, 1, 8))

	var bar_bg := _make_bar_style(Color(1.0, 1.0, 1.0, 0.12), 4)
	var bar_fill := _make_bar_style(SKY, 4)
	inv_weight_bar.add_theme_stylebox_override("background", bar_bg)
	inv_weight_bar.add_theme_stylebox_override("fill", bar_fill)
	inv_weight_bar.max_value = InventoryManager.MAX_WEIGHT_KG
	drop_weight_bar.add_theme_stylebox_override("background", bar_bg)
	drop_weight_bar.add_theme_stylebox_override("fill", bar_fill)
	drop_weight_bar.max_value = InventoryManager.MAX_WEIGHT_KG

	_style_mini_btn(btn_inv_search, false)
	_style_mini_btn(btn_drop_search, false)
	_style_mini_btn(btn_close, false, true)
	_style_mini_btn(btn_use_equip, true)
	_style_mini_btn(btn_fast, false)
	_style_mini_btn(btn_transfer, false)
	_style_mini_btn(btn_shop, false)

	var inp_sb := _make_glass_style(Color(0.04, 0.07, 0.12, 0.92), SKY, 8, 1, 8)
	inv_search_input.add_theme_stylebox_override("normal", inp_sb)
	inv_search_input.add_theme_stylebox_override("focus", inp_sb)
	drop_search_input.add_theme_stylebox_override("normal", inp_sb)
	drop_search_input.add_theme_stylebox_override("focus", inp_sb)

func _build_badge(host: Control, kind: String, bg_col: Color, icon_col: Color, radius: int = 10) -> void:
	for c: Node in host.get_children():
		c.queue_free()
	var box := Panel.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _make_glass_style(bg_col, Color(1, 1, 1, 0.20), radius, 1, 4))
	host.add_child(box)
	var ico := _VectorIcon.new(kind, icon_col)
	ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 4
	ico.offset_top = 4
	ico.offset_right = -4
	ico.offset_bottom = -4
	host.add_child(ico)

func _mount_header_badges() -> void:
	_build_badge(inv_badge, "bag", SKY, Color.WHITE, 10)
	_build_badge(clothes_badge, "shirt", SKY, Color.WHITE, 10)
	_build_badge(drop_badge, "box", SKY, Color.WHITE, 10)
	_build_badge(pocket_badge, "pocket", SKY, Color.WHITE, 6)

	var s_ico1 := _VectorIcon.new("search", Color(0.88, 0.94, 1.0))
	s_ico1.set_anchors_preset(Control.PRESET_FULL_RECT)
	s_ico1.offset_left = 8
	s_ico1.offset_top = 8
	s_ico1.offset_right = -8
	s_ico1.offset_bottom = -8
	btn_inv_search.add_child(s_ico1)

	var s_ico2 := _VectorIcon.new("search", Color(0.88, 0.94, 1.0))
	s_ico2.set_anchors_preset(Control.PRESET_FULL_RECT)
	s_ico2.offset_left = 8
	s_ico2.offset_top = 8
	s_ico2.offset_right = -8
	s_ico2.offset_bottom = -8
	btn_drop_search.add_child(s_ico2)

func _attach_touch_scrollers() -> void:
	TouchScrollHelper.attach(inv_scroll, false)
	TouchScrollHelper.attach(drop_scroll, false)

func _connect_signals() -> void:
	btn_close.pressed.connect(_on_close_pressed)
	btn_inv_search.pressed.connect(_on_inv_search_toggle)
	inv_search_input.text_changed.connect(_on_inv_search_changed)
	btn_drop_search.pressed.connect(_on_drop_search_toggle)
	drop_search_input.text_changed.connect(_on_drop_search_changed)
	btn_use_equip.pressed.connect(_on_use_pressed)
	btn_fast.pressed.connect(_on_fast_assign_pressed)
	btn_transfer.pressed.connect(_on_transfer_pressed)
	btn_shop.pressed.connect(_on_shop_pressed)
	for b: BaseButton in [btn_close, btn_inv_search, btn_drop_search, btn_use_equip, btn_fast, btn_transfer, btn_shop]:
		MultiTouchButtonHelper.attach(b)

func _on_close_pressed() -> void:
	AudioManager.play_ui_click()
	close_wheel()

func _on_inv_search_toggle() -> void:
	AudioManager.play_ui_click()
	inv_search_input.visible = not inv_search_input.visible
	if inv_search_input.visible:
		inv_search_input.grab_focus()
	else:
		inv_search_input.text = ""
		_inv_filter = ""
		_rebuild_inv_grid()

func _on_inv_search_changed(t: String) -> void:
	_inv_filter = t.strip_edges().to_lower()
	_rebuild_inv_grid()

func _on_drop_search_toggle() -> void:
	AudioManager.play_ui_click()
	drop_search_input.visible = not drop_search_input.visible
	if drop_search_input.visible:
		drop_search_input.grab_focus()
	else:
		drop_search_input.text = ""
		_drop_filter = ""
		_rebuild_drop_grid()

func _on_drop_search_changed(t: String) -> void:
	_drop_filter = t.strip_edges().to_lower()
	_rebuild_drop_grid()

func _on_shop_pressed() -> void:
	AudioManager.play_ui_click()
	close_wheel()
	emit_signal("open_shop_requested")

func open_wheel() -> void:
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		_player_ref = tree.current_scene.find_child("PlayerCharacter", true, false)

	_ensure_valid_selection()
	_refresh_all()
	visible = true

func close_wheel() -> void:
	visible = false
	emit_signal("closed")

func _ensure_valid_selection() -> void:
	var has_sel := false
	if not _selected_id.is_empty():
		if _selected_source == "drop":
			has_sel = InventoryManager.get_drop_qty(_selected_id) > 0
		elif _selected_source == "worn":
			has_sel = not _find_worn_item(_selected_id).is_empty()
		else:
			has_sel = InventoryManager.get_item_qty(_selected_id) > 0
	if not has_sel:
		var carried := InventoryManager.get_carried_item_ids()
		if not carried.is_empty():
			_selected_id = carried[0]
			_selected_source = "inv"
		else:
			var worn := _get_worn_character_items()
			if not worn.is_empty():
				_selected_id = str(worn[0]["id"])
				_selected_source = "worn"
			else:
				var dropped := InventoryManager.get_drop_item_ids()
				if not dropped.is_empty():
					_selected_id = dropped[0]
					_selected_source = "drop"
				else:
					_selected_id = ""
					_selected_source = "inv"

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_wheel()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()

func _on_inventory_changed() -> void:
	if visible:
		_queue_refresh()

func _on_equipped_changed(_item_id: String) -> void:
	if visible:
		_queue_refresh()

func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_run_queued_refresh")

func _run_queued_refresh() -> void:
	_refresh_queued = false
	if visible and is_inside_tree():
		_refresh_all()

func _read_player_float(prop_name: String, fallback: float) -> float:
	if _player_ref != null and is_instance_valid(_player_ref) and prop_name in _player_ref:
		var v: Variant = _player_ref.get(prop_name)
		if v != null:
			return float(v)
	return fallback

func _refresh_all() -> void:
	if inv_weight_lbl == null or not is_inside_tree():
		return
	_ensure_valid_selection()

	var inv_w := InventoryManager.get_total_weight()
	var drop_w := InventoryManager.get_drop_weight()
	inv_weight_lbl.text = "%.2f / %.0f KG" % [inv_w, InventoryManager.MAX_WEIGHT_KG]
	inv_weight_bar.value = clampf(inv_w, 0.0, InventoryManager.MAX_WEIGHT_KG)
	drop_weight_lbl.text = "%.2f / %.0f KG" % [drop_w, InventoryManager.MAX_WEIGHT_KG]
	drop_weight_bar.value = clampf(drop_w, 0.0, InventoryManager.MAX_WEIGHT_KG)

	var p := GameManager.current_profile
	var cash_str: String = "Rp 0"
	var bank_str: String = "Rp 0"
	if p != null:
		cash_str = GameManager.format_rupiah(p.cash)
		bank_str = GameManager.format_rupiah(p.bank_balance)
	pocket_cash_lbl.text = cash_str
	var eq_def := InventoryManager.get_equipped_def()
	drop_footer.text = "Bank: %s  •  Terpasang: %s" % [bank_str, str(eq_def.get("short", "Tangan"))]

	_rebuild_fast_slots()
	_rebuild_inv_grid()
	_rebuild_pockets_row()
	_rebuild_drop_grid()
	_rebuild_clothes_rails()
	_rebuild_status_chips()
	_refresh_action_strip()

func _create_item_slot(item_id: String, qty: int, source: String, slot_num: int = -1, min_sz: Vector2 = Vector2(0, 148)) -> Button:
	var is_empty := item_id.is_empty() or qty <= 0
	var is_sel := (not is_empty) and (_selected_id == item_id) and (_selected_source == source)
	var is_eq := (not is_empty) and (source != "drop") and (InventoryManager.equipped_item_id == item_id)

	var btn := Button.new()
	btn.custom_minimum_size = min_sz
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	btn.text = ""
	btn.mouse_filter = Control.MOUSE_FILTER_PASS

	var bg: Color = GLASS_SLOT_EMPTY if is_empty else (GLASS_SLOT_SEL if is_sel else GLASS_SLOT)
	var bdr: Color = BORDER_EMPTY if is_empty else (SKY_GLOW if is_sel else (EMERALD if is_eq else BORDER_SUBTLE))
	var bw: int = 3 if is_sel else (2 if is_eq else 1)
	btn.add_theme_stylebox_override("normal", _make_glass_style(bg, bdr, 10, bw, 4))
	btn.add_theme_stylebox_override("hover", _make_glass_style(bg.lightened(0.08), SKY_GLOW if not is_empty else BORDER_SUBTLE, 10, bw, 4))
	btn.add_theme_stylebox_override("pressed", _make_glass_style(GLASS_SLOT_SEL, SKY_GLOW, 10, 3, 4))

	if is_empty:
		if slot_num > 0:
			var lock_ico := _VectorIcon.new("lock", Color(0.50, 0.60, 0.72, 0.42))
			lock_ico.set_anchors_preset(Control.PRESET_CENTER)
			lock_ico.offset_left = -20
			lock_ico.offset_top = -20
			lock_ico.offset_right = 20
			lock_ico.offset_bottom = 20
			btn.add_child(lock_ico)

			var num_lbl := Label.new()
			num_lbl.text = str(slot_num)
			num_lbl.position = Vector2(8, 4)
			num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			num_lbl.add_theme_font_size_override("font_size", 17)
			num_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.90, 0.72))
			btn.add_child(num_lbl)
		return btn

	var def := InventoryManager.get_item_def(item_id)
	var tex := InventoryManager.get_item_texture(item_id)
	var item_w := InventoryManager.get_item_weight(item_id) * float(qty)

	# Foto item di tengah slot (besar & jelas)
	if tex != null:
		var icon_rect := TextureRect.new()
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 8
		icon_rect.offset_top = 24
		icon_rect.offset_right = -8
		icon_rect.offset_bottom = -28
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.texture = tex
		btn.add_child(icon_rect)
	else:
		var fb_ico := _VectorIcon.new("box", Color(0.84, 0.92, 1.0, 0.85))
		fb_ico.set_anchors_preset(Control.PRESET_CENTER)
		fb_ico.offset_left = -28
		fb_ico.offset_top = -28
		fb_ico.offset_right = 28
		fb_ico.offset_bottom = 28
		btn.add_child(fb_ico)

	# Top-left: bobot / nomor fast slot
	var tl_lbl := Label.new()
	tl_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_lbl.offset_left = 7
	tl_lbl.offset_top = 4
	tl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_lbl.add_theme_font_size_override("font_size", 15)
	if slot_num > 0:
		tl_lbl.text = str(slot_num)
		tl_lbl.add_theme_color_override("font_color", SKY_GLOW)
	else:
		tl_lbl.text = ("%.2f" % item_w) if item_w > 0.0 else "FREE"
		tl_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94, 0.88))
	btn.add_child(tl_lbl)

	# Top-right: jumlah stack
	var tr_lbl := Label.new()
	tr_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_lbl.offset_left = -56
	tr_lbl.offset_right = -7
	tr_lbl.offset_top = 4
	tr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_lbl.add_theme_font_size_override("font_size", 16)
	tr_lbl.text = "%dx" % qty
	tr_lbl.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0, 0.96))
	btn.add_child(tr_lbl)

	# Bottom strip: nama item singkat
	var bot_lbl := Label.new()
	bot_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_lbl.offset_left = 5
	bot_lbl.offset_right = -5
	bot_lbl.offset_top = -27
	bot_lbl.offset_bottom = -4
	bot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_lbl.add_theme_font_size_override("font_size", 16)
	bot_lbl.text = str(def.get("short", item_id))
	bot_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 0.96))
	btn.add_child(bot_lbl)

	if is_eq:
		var dot := ColorRect.new()
		dot.color = EMERALD
		dot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		dot.offset_left = 6
		dot.offset_top = -34
		dot.offset_right = 15
		dot.offset_bottom = -25
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(dot)

	var cap_id := item_id
	var cap_src := source
	btn.pressed.connect(func() -> void:
		_on_item_slot_pressed(cap_id, cap_src)
	)
	return btn

func _on_item_slot_pressed(item_id: String, source: String) -> void:
	AudioManager.play_ui_click()
	if source == "fast":
		_selected_id = item_id
		_selected_source = "inv"
		emit_signal("item_activated", item_id)
		_queue_refresh()
	elif _selected_id == item_id and _selected_source == source:
		# Tap dua kali item terpilih: langsung pakai / ambil
		if source == "drop":
			InventoryManager.pickup_drop_item(item_id, 1)
		else:
			emit_signal("item_activated", item_id)
		_queue_refresh()
	else:
		_selected_id = item_id
		_selected_source = source
		_queue_refresh()

func _rebuild_fast_slots() -> void:
	for c: Node in fast_slots_row.get_children():
		c.queue_free()
	for i in range(InventoryManager.FAST_SLOT_COUNT):
		var fid := InventoryManager.get_fast_slot(i)
		var qty: int = 0
		if not fid.is_empty():
			qty = InventoryManager.get_item_qty(fid)
		var slot := _create_item_slot(fid, qty, "fast", i + 1, Vector2(0, 112))
		fast_slots_row.add_child(slot)

func _get_palette_name(palette: Array, idx: int) -> String:
	if palette.is_empty():
		return ""
	var entry: Dictionary = palette[clampi(idx, 0, palette.size() - 1)]
	return str(entry.get("name", ""))

func _get_style_name(styles: Array, idx: int, fallback: String) -> String:
	if styles.is_empty():
		return fallback
	var entry: Dictionary = styles[clampi(idx, 0, styles.size() - 1)]
	return str(entry.get("name", fallback))

func _get_worn_character_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := GameManager.current_profile
	if p == null:
		return out
	var shirt_nm := _get_style_name(WardrobeCatalog.SHIRT_STYLES, p.shirt_style_index, "Baju")
	var shirt_col_nm := _get_palette_name(WardrobeCatalog.SHIRT_COLORS, p.shirt_color_index)
	out.append({"id": "worn_shirt", "icon": "shirt", "short": shirt_nm, "name": shirt_nm, "cat": "Pakaian Karakter", "meta": "Dipakai • Warna %s" % shirt_col_nm, "slot": "shirt"})

	var pants_nm := _get_style_name(WardrobeCatalog.PANTS_STYLES, p.pants_style_index, "Celana")
	var pants_col_nm := _get_palette_name(WardrobeCatalog.PANTS_COLORS, p.pants_color_index)
	out.append({"id": "worn_pants", "icon": "pants", "short": pants_nm, "name": pants_nm, "cat": "Pakaian Karakter", "meta": "Dipakai • Warna %s" % pants_col_nm, "slot": "pants"})

	var shoe_nm := _get_style_name(WardrobeCatalog.SHOE_STYLES, p.shoe_style_index, "Sepatu")
	var shoe_col_nm := _get_palette_name(WardrobeCatalog.SHOE_COLORS, p.shoe_color_index)
	out.append({"id": "worn_shoes", "icon": "shoes", "short": shoe_nm, "name": shoe_nm, "cat": "Pakaian Karakter", "meta": "Dipakai • Warna %s" % shoe_col_nm, "slot": "shoes"})

	if p.hat_index > 0:
		var hat_nm := _get_style_name(WardrobeCatalog.HAT_STYLES, p.hat_index, "Topi")
		out.append({"id": "worn_hat", "icon": "hat", "short": hat_nm, "name": hat_nm, "cat": "Aksesoris Karakter", "meta": "Dipakai di Kepala", "slot": "hat"})
	if p.glasses_index > 0:
		var gl_nm := _get_style_name(WardrobeCatalog.GLASSES_STYLES, p.glasses_index, "Kacamata")
		out.append({"id": "worn_glasses", "icon": "glasses", "short": gl_nm, "name": gl_nm, "cat": "Aksesoris Karakter", "meta": "Dipakai di Wajah", "slot": "glasses"})
	if p.bag_index > 0:
		var bag_nm := _get_style_name(WardrobeCatalog.BAG_STYLES, p.bag_index, "Tas")
		out.append({"id": "worn_bag", "icon": "bag", "short": bag_nm, "name": bag_nm, "cat": "Aksesoris Karakter", "meta": "Dipakai di Punggung", "slot": "bag"})
	return out

func _find_worn_item(worn_id: String) -> Dictionary:
	for w: Dictionary in _get_worn_character_items():
		if str(w["id"]) == worn_id:
			return w
	return {}

func _create_worn_item_slot(data: Dictionary, min_sz: Vector2 = Vector2(0, 148)) -> Button:
	var wid := str(data["id"])
	var is_sel := (_selected_id == wid and _selected_source == "worn")
	var btn := Button.new()
	btn.custom_minimum_size = min_sz
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	btn.text = ""
	btn.mouse_filter = Control.MOUSE_FILTER_PASS

	var bg: Color = GLASS_SLOT_SEL if is_sel else Color(0.05, 0.14, 0.18, 0.78)
	var bdr: Color = SKY_GLOW if is_sel else EMERALD
	btn.add_theme_stylebox_override("normal", _make_glass_style(bg, bdr, 10, 3 if is_sel else 2, 4))
	btn.add_theme_stylebox_override("hover", _make_glass_style(bg.lightened(0.08), SKY_GLOW, 10, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_glass_style(GLASS_SLOT_SEL, SKY_GLOW, 10, 3, 4))

	var ico := _VectorIcon.new(str(data["icon"]), Color(0.92, 0.99, 0.96, 0.95))
	ico.set_anchors_preset(Control.PRESET_CENTER)
	ico.offset_left = -30
	ico.offset_top = -36
	ico.offset_right = 30
	ico.offset_bottom = 24
	btn.add_child(ico)

	var tl_lbl := Label.new()
	tl_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_lbl.offset_left = 7
	tl_lbl.offset_top = 4
	tl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_lbl.add_theme_font_size_override("font_size", 13)
	tl_lbl.text = "BADAN"
	tl_lbl.add_theme_color_override("font_color", Color(0.68, 0.90, 0.84, 0.88))
	btn.add_child(tl_lbl)

	var tr_lbl := Label.new()
	tr_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_lbl.offset_left = -64
	tr_lbl.offset_right = -7
	tr_lbl.offset_top = 4
	tr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_lbl.add_theme_font_size_override("font_size", 13)
	tr_lbl.text = "PAKAI"
	tr_lbl.add_theme_color_override("font_color", EMERALD)
	btn.add_child(tr_lbl)

	var bot_lbl := Label.new()
	bot_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_lbl.offset_left = 5
	bot_lbl.offset_right = -5
	bot_lbl.offset_top = -27
	bot_lbl.offset_bottom = -4
	bot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_lbl.add_theme_font_size_override("font_size", 16)
	bot_lbl.text = str(data["short"])
	bot_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 0.96))
	btn.add_child(bot_lbl)

	var cap_id := wid
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _selected_id == cap_id and _selected_source == "worn":
			close_wheel()
			emit_signal("open_shop_requested")
		else:
			_selected_id = cap_id
			_selected_source = "worn"
			_queue_refresh()
	)
	return btn

func _rebuild_inv_grid() -> void:
	for c: Node in inv_grid.get_children():
		c.queue_free()
	var entries: Array[Dictionary] = []
	var carried := InventoryManager.get_carried_item_ids()
	# Pastikan item yang sedang dipegang karakter selalu ikut tampil di grid inventory
	var eq_id := InventoryManager.equipped_item_id
	if not eq_id.is_empty() and eq_id != "unarmed" and not carried.has(eq_id) and InventoryManager.ITEM_DEFS.has(eq_id):
		carried.insert(0, eq_id)
	for id_s: String in carried:
		if _inv_filter.is_empty():
			entries.append({"kind": "inv", "id": id_s})
		else:
			var def := InventoryManager.get_item_def(id_s)
			var hay := (str(def.get("name", "")) + " " + str(def.get("short", "")) + " " + id_s).to_lower()
			if hay.contains(_inv_filter):
				entries.append({"kind": "inv", "id": id_s})

	# Tampilkan juga seluruh pakaian/aksesoris yang sedang dipakai di tubuh karakter
	for w: Dictionary in _get_worn_character_items():
		if _inv_filter.is_empty():
			entries.append({"kind": "worn", "data": w})
		else:
			var hay_w := (str(w["name"]) + " " + str(w["cat"]) + " " + str(w["meta"]) + " pakaian pakai").to_lower()
			if hay_w.contains(_inv_filter):
				entries.append({"kind": "worn", "data": w})

	var total_cells := maxi(16, int(ceil(float(entries.size()) / 4.0)) * 4)
	for i in range(total_cells):
		if i < entries.size():
			var ent := entries[i]
			if str(ent["kind"]) == "worn":
				inv_grid.add_child(_create_worn_item_slot(ent["data"] as Dictionary, Vector2(0, 148)))
			else:
				var id_s := str(ent["id"])
				var q := maxi(1, InventoryManager.get_item_qty(id_s)) if id_s == eq_id else InventoryManager.get_item_qty(id_s)
				inv_grid.add_child(_create_item_slot(id_s, q, "inv", -1, Vector2(0, 148)))
		else:
			inv_grid.add_child(_create_item_slot("", 0, "inv", -1, Vector2(0, 148)))

func _rebuild_pockets_row() -> void:
	for c: Node in pockets_row.get_children():
		c.queue_free()
	var pocket_ids: Array[String] = ["citizen_card", "smartphone", "flashlight", "", ""]
	for i in range(InventoryManager.POCKET_SLOT_COUNT):
		var pid := pocket_ids[i]
		var qty: int = 0
		if not pid.is_empty():
			qty = InventoryManager.get_item_qty(pid)
		var show_id: String = pid if qty > 0 else ""
		var slot := _create_item_slot(show_id, qty, "inv", -1, Vector2(0, 102))
		pockets_row.add_child(slot)

func _rebuild_drop_grid() -> void:
	for c: Node in drop_grid.get_children():
		c.queue_free()
	var dropped := InventoryManager.get_drop_item_ids()
	var filtered: Array[String] = []
	for id_s: String in dropped:
		if _drop_filter.is_empty():
			filtered.append(id_s)
		else:
			var def := InventoryManager.get_item_def(id_s)
			var hay := (str(def.get("name", "")) + " " + str(def.get("short", "")) + " " + id_s).to_lower()
			if hay.contains(_drop_filter):
				filtered.append(id_s)
	if filtered.is_empty():
		drop_hint_lbl.text = "Kosong — pilih item di tas lalu tekan BUANG."
	else:
		drop_hint_lbl.text = "%d jenis item di tanah — tap lalu tekan AMBIL." % filtered.size()
	var total_cells := maxi(16, int(ceil(float(filtered.size()) / 4.0)) * 4)
	for i in range(total_cells):
		if i < filtered.size():
			var id_s := filtered[i]
			var q := InventoryManager.get_drop_qty(id_s)
			drop_grid.add_child(_create_item_slot(id_s, q, "drop", -1, Vector2(0, 148)))
		else:
			drop_grid.add_child(_create_item_slot("", 0, "drop", -1, Vector2(0, 148)))

func _create_clothes_slot(slot_key: String, icon_kind: String, top_tag: String, value_txt: String, active: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(118, 118)
	btn.focus_mode = Control.FOCUS_NONE
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	btn.text = ""
	var bg: Color = Color(0.06, 0.14, 0.24, 0.82) if active else Color(0.04, 0.07, 0.12, 0.68)
	var bdr: Color = SKY_GLOW if active else BORDER_SUBTLE
	btn.add_theme_stylebox_override("normal", _make_glass_style(bg, bdr, 12, 2 if active else 1, 5))
	btn.add_theme_stylebox_override("hover", _make_glass_style(bg.lightened(0.10), SKY_GLOW, 12, 2, 5))
	btn.add_theme_stylebox_override("pressed", _make_glass_style(GLASS_SLOT_SEL, SKY_GLOW, 12, 3, 5))

	var ico := _VectorIcon.new(icon_kind, Color(0.96, 0.98, 1.0, 0.96) if active else Color(0.78, 0.86, 0.94, 0.86))
	ico.set_anchors_preset(Control.PRESET_CENTER)
	ico.offset_left = -28
	ico.offset_top = -36
	ico.offset_right = 28
	ico.offset_bottom = 20
	btn.add_child(ico)

	var sub := Label.new()
	sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_left = 4
	sub.offset_right = -4
	sub.offset_top = -28
	sub.offset_bottom = -5
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_size_override("font_size", 14)
	sub.text = top_tag if value_txt.is_empty() else value_txt
	sub.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0, 0.94))
	btn.add_child(sub)

	var cap_key := slot_key
	btn.pressed.connect(func() -> void:
		_on_clothes_slot_tap(cap_key)
	)
	MultiTouchButtonHelper.attach(btn)
	return btn

func _on_clothes_slot_tap(slot_key: String) -> void:
	AudioManager.play_ui_click()
	match slot_key:
		"vest":
			if InventoryManager.get_item_qty("armor_vest") > 0:
				emit_signal("item_activated", "armor_vest")
				_queue_refresh()
		"wardrobe":
			close_wheel()
			emit_signal("open_shop_requested")
		"ktp":
			emit_signal("item_activated", "citizen_card")
		"phone":
			emit_signal("item_activated", "smartphone")
		"hand":
			_selected_id = InventoryManager.equipped_item_id
			_selected_source = "inv"
			_refresh_action_strip()
		"shirt", "pants", "shoes", "hat", "glasses", "bag":
			var wid := "worn_" + slot_key
			if not _find_worn_item(wid).is_empty():
				_selected_id = wid
				_selected_source = "worn"
				_queue_refresh()
			else:
				close_wheel()
				emit_signal("open_shop_requested")

func _rebuild_clothes_rails() -> void:
	for c: Node in left_rail.get_children():
		c.queue_free()
	for c: Node in right_rail.get_children():
		c.queue_free()

	var p := GameManager.current_profile
	var hat_idx: int = p.hat_index if p != null else 0
	var hat_txt: String = _get_style_name(WardrobeCatalog.HAT_STYLES, hat_idx, "Topi") if hat_idx > 0 else "Kosong"
	var shirt_txt: String = _get_style_name(WardrobeCatalog.SHIRT_STYLES, p.shirt_style_index, "Baju") if p != null else "Baju"
	var pants_txt: String = _get_style_name(WardrobeCatalog.PANTS_STYLES, p.pants_style_index, "Celana") if p != null else "Celana"
	var shoe_txt: String = _get_style_name(WardrobeCatalog.SHOE_STYLES, p.shoe_style_index, "Sepatu") if p != null else "Sepatu"
	var glasses_idx: int = p.glasses_index if p != null else 0
	var gl_txt: String = _get_style_name(WardrobeCatalog.GLASSES_STYLES, glasses_idx, "Kacamata") if glasses_idx > 0 else "Kosong"
	var bag_idx: int = p.bag_index if p != null else 0
	var armor_val: float = _read_player_float("armor", 0.0)
	var has_ktp: bool = RoleplayManager.has_ktp()
	var total_w: float = InventoryManager.get_total_weight()
	var eq_def := InventoryManager.get_equipped_def()

	var left_defs: Array[Dictionary] = [
		{"key": "hat", "icon": "hat", "lbl": "Topi", "val": hat_txt, "active": hat_idx > 0},
		{"key": "shirt", "icon": "shirt", "lbl": "Baju", "val": shirt_txt, "active": true},
		{"key": "vest", "icon": "vest", "lbl": "Rompi", "val": "%d%%" % roundi(armor_val), "active": armor_val > 1.0},
		{"key": "pants", "icon": "pants", "lbl": "Celana", "val": pants_txt, "active": true},
		{"key": "shoes", "icon": "shoes", "lbl": "Sepatu", "val": shoe_txt, "active": true},
		{"key": "wardrobe", "icon": "hanger", "lbl": "Lemari", "val": "Toko", "active": false},
	]
	var right_defs: Array[Dictionary] = [
		{"key": "mask", "icon": "mask", "lbl": "Masker", "val": "Kosong", "active": false},
		{"key": "glasses", "icon": "glasses", "lbl": "Kacamata", "val": gl_txt, "active": glasses_idx > 0},
		{"key": "bag", "icon": "bag", "lbl": "Tas", "val": _get_style_name(WardrobeCatalog.BAG_STYLES, bag_idx, "Tas") if bag_idx > 0 else ("%.1f KG" % total_w), "active": true},
		{"key": "ktp", "icon": "id", "lbl": "KTP", "val": "Aktif" if has_ktp else "Belum", "active": has_ktp},
		{"key": "phone", "icon": "phone", "lbl": "HP", "val": "Smart HP", "active": true},
		{"key": "hand", "icon": "gun", "lbl": "Tangan", "val": str(eq_def.get("short", "Tangan")), "active": InventoryManager.equipped_item_id != "unarmed"},
	]

	for d: Dictionary in left_defs:
		left_rail.add_child(_create_clothes_slot(str(d["key"]), str(d["icon"]), str(d["lbl"]), str(d["val"]), bool(d["active"])))
	for d: Dictionary in right_defs:
		right_rail.add_child(_create_clothes_slot(str(d["key"]), str(d["icon"]), str(d["lbl"]), str(d["val"]), bool(d["active"])))

func _make_status_chip(icon_kind: String, col: Color, pct: float) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(60, 68)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _make_glass_style(Color(0.04, 0.07, 0.12, 0.76), BORDER_SUBTLE, 11, 1, 6))

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	chip.add_child(v)

	var ico := _VectorIcon.new(icon_kind, col)
	ico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(ico)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.max_value = 100.0
	bar.value = clampf(pct, 0.0, 100.0)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _make_bar_style(Color(1, 1, 1, 0.14), 3))
	bar.add_theme_stylebox_override("fill", _make_bar_style(col, 3))
	v.add_child(bar)
	return chip

func _rebuild_status_chips() -> void:
	for c: Node in status_row.get_children():
		c.queue_free()
	var hp: float = _read_player_float("health", 100.0)
	var armor: float = _read_player_float("armor", 0.0)
	var hunger: float = _read_player_float("hunger", 100.0)
	var thirst: float = _read_player_float("thirst", 100.0)
	var oxy: float = _read_player_float("_oxygen", 100.0)
	status_row.add_child(_make_status_chip("heart", Color(0.95, 0.34, 0.38), hp))
	status_row.add_child(_make_status_chip("shield", SKY, armor))
	status_row.add_child(_make_status_chip("food", Color(0.96, 0.62, 0.08), hunger))
	status_row.add_child(_make_status_chip("drop", Color(0.22, 0.74, 0.97), thirst))
	status_row.add_child(_make_status_chip("drop", Color(0.24, 0.92, 0.82), oxy))

func _refresh_action_strip() -> void:
	if _selected_id.is_empty():
		sel_icon.texture = null
		sel_name.text = "Pilih barang"
		sel_meta.text = "Tap item di tas atau area drop"
		btn_use_equip.disabled = true
		btn_fast.disabled = true
		btn_transfer.disabled = true
		return

	if _selected_source == "worn":
		var w := _find_worn_item(_selected_id)
		sel_icon.texture = null
		if not w.is_empty():
			sel_name.text = "%s (Dipakai)" % str(w["name"])
			sel_meta.text = "%s  •  %s" % [str(w["cat"]), str(w["meta"])]
			btn_use_equip.text = "GANTI"
			btn_use_equip.disabled = false
		else:
			sel_name.text = "Pakaian"
			sel_meta.text = "Tidak ditemukan"
			btn_use_equip.disabled = true
		btn_fast.disabled = true
		btn_transfer.text = "BUANG"
		btn_transfer.disabled = true
		return

	var def := InventoryManager.get_item_def(_selected_id)
	var is_drop := (_selected_source == "drop")
	var q: int = InventoryManager.get_drop_qty(_selected_id) if is_drop else InventoryManager.get_item_qty(_selected_id)
	var w_kg := InventoryManager.get_item_weight(_selected_id)
	sel_icon.texture = InventoryManager.get_item_texture(_selected_id)
	sel_name.text = "%s (%dx)" % [str(def.get("name", _selected_id)), q]
	sel_meta.text = "%s  •  %.2f KG/pcs" % [str(def.get("category", "")), w_kg]

	if is_drop:
		btn_use_equip.text = "AMBIL"
		btn_use_equip.disabled = (q <= 0)
		btn_fast.disabled = true
		btn_transfer.text = "AMBIL 1"
		btn_transfer.disabled = (q <= 0)
	else:
		var is_cons := bool(def.get("consumable", false))
		var always := bool(def.get("always_available", false))
		btn_use_equip.text = "PAKAI" if is_cons else "LENGKAPI"
		btn_use_equip.disabled = (q <= 0)
		btn_fast.disabled = (q <= 0)
		btn_transfer.text = "BUANG"
		btn_transfer.disabled = always or (q <= 0)

func _on_use_pressed() -> void:
	if _selected_id.is_empty():
		return
	AudioManager.play_ui_click()
	if _selected_source == "worn":
		close_wheel()
		emit_signal("open_shop_requested")
		return
	if _selected_source == "drop":
		InventoryManager.pickup_drop_item(_selected_id, 1)
		if InventoryManager.get_drop_qty(_selected_id) <= 0:
			_selected_source = "inv"
		_queue_refresh()
		return
	emit_signal("item_activated", _selected_id)
	_queue_refresh()

func _on_fast_assign_pressed() -> void:
	if _selected_id.is_empty() or _selected_source != "inv":
		return
	AudioManager.play_ui_click()
	InventoryManager.set_fast_slot(_fast_cursor, _selected_id)
	_fast_cursor = (_fast_cursor + 1) % InventoryManager.FAST_SLOT_COUNT
	_queue_refresh()

func _on_transfer_pressed() -> void:
	if _selected_id.is_empty() or _selected_source == "worn":
		return
	AudioManager.play_ui_click()
	if _selected_source == "drop":
		InventoryManager.pickup_drop_item(_selected_id, 1)
		if InventoryManager.get_drop_qty(_selected_id) <= 0:
			_selected_source = "inv"
	else:
		var ok := InventoryManager.drop_item(_selected_id, 1)
		if ok and InventoryManager.get_item_qty(_selected_id) <= 0:
			_selected_source = "drop"
	_queue_refresh()
