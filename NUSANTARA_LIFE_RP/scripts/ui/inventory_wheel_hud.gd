class_name NusantaraInventoryWheelHUD
extends Control

## HUD Inventori Roda Gaya GTA V:
## - 8 Sektor Radial Interaktif (Sentuh, Geser, Mouse, atau Tombol 1-8 / Tab)
## - Info Item & Stat Bar tersegmentasi gaya GTA V di bagian tengah roda
## - Navigasi sub-item (< / >) dalam kategori yang sama (misal Air <-> Nasi Padang)
## - Strip Status Tunai/Bank/Perlengkapan Aktif di sudut kanan atas.

signal closed
signal item_activated(item_id: String)
signal open_shop_requested

@onready var backdrop: ColorRect = $Backdrop
@onready var top_strip: PanelContainer = $TopRightStrip
@onready var strip_name_lbl: Label = $TopRightStrip/VBox/NameLabel
@onready var strip_cash_lbl: Label = $TopRightStrip/VBox/CashLabel
@onready var strip_bank_lbl: Label = $TopRightStrip/VBox/BankLabel
@onready var strip_eq_lbl: Label = $TopRightStrip/VBox/EquippedLabel

@onready var wheel_canvas: Control = $CenterAnchor/WheelCanvas
@onready var center_title: Label = $CenterAnchor/WheelCanvas/CenterInfo/TitleLabel
@onready var center_meta: Label = $CenterAnchor/WheelCanvas/CenterInfo/MetaLabel
@onready var center_desc: Label = $CenterAnchor/WheelCanvas/CenterInfo/DescLabel
@onready var stats_draw: Control = $CenterAnchor/WheelCanvas/CenterInfo/StatsCanvas

@onready var btn_prev_sub: Button = $BottomDock/BtnPrevSub
@onready var btn_use_equip: Button = $BottomDock/BtnUseEquip
@onready var btn_next_sub: Button = $BottomDock/BtnNextSub
@onready var btn_shop: Button = $BottomDock/BtnShop
@onready var btn_close: Button = $BottomDock/BtnClose

var _selected_sector: int = 0
var _sub_indices: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var _dragging_wheel: bool = false
var _last_tap_sector: int = -1
var _last_tap_msec: int = 0
var _open_anim: float = 0.0

const INNER_R := 124.0
const OUTER_R := 264.0
const MID_R := 196.0

func _ready() -> void:
	top_strip.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.04, 0.06, 0.09, 0.88), UIThemeHelper.COL_GOLD, 12, 2))
	UIThemeHelper.style_button(btn_prev_sub, false)
	UIThemeHelper.style_button(btn_use_equip, true)
	UIThemeHelper.style_button(btn_next_sub, false)
	UIThemeHelper.style_button(btn_shop, false)
	UIThemeHelper.style_button(btn_close, false, true)

	wheel_canvas.draw.connect(_on_wheel_draw)
	stats_draw.draw.connect(_on_stats_draw)
	wheel_canvas.gui_input.connect(_on_wheel_gui_input)
	backdrop.gui_input.connect(_on_backdrop_input)

	btn_prev_sub.pressed.connect(func() -> void: _cycle_sub_item(-1))
	btn_next_sub.pressed.connect(func() -> void: _cycle_sub_item(1))
	btn_use_equip.pressed.connect(_activate_selected_item)
	btn_shop.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_wheel()
		emit_signal("open_shop_requested")
	)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_wheel()
	)

	InventoryManager.inventory_changed.connect(_refresh_if_visible)
	InventoryManager.equipped_changed.connect(_on_equipped_changed)
	RoleplayManager.economy_updated.connect(_refresh_if_visible)

func _exit_tree() -> void:
	if InventoryManager.inventory_changed.is_connected(_refresh_if_visible):
		InventoryManager.inventory_changed.disconnect(_refresh_if_visible)
	if InventoryManager.equipped_changed.is_connected(_on_equipped_changed):
		InventoryManager.equipped_changed.disconnect(_on_equipped_changed)
	if RoleplayManager.economy_updated.is_connected(_refresh_if_visible):
		RoleplayManager.economy_updated.disconnect(_refresh_if_visible)

func _on_equipped_changed(_id: String) -> void:
	_refresh_if_visible()

func open_wheel() -> void:
	_open_anim = 0.0
	_select_sector_for_item(InventoryManager.equipped_item_id)
	_refresh_view()
	visible = true

func close_wheel() -> void:
	visible = false
	_dragging_wheel = false
	emit_signal("closed")

func _process(delta: float) -> void:
	if not visible:
		return
	if _open_anim < 1.0:
		_open_anim = minf(1.0, _open_anim + delta * 6.5)
		var s := lerpf(0.88, 1.0, smoothstep(0.0, 1.0, _open_anim))
		wheel_canvas.scale = Vector2(s, s)
		wheel_canvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_TAB or ke.keycode == KEY_I:
				close_wheel()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_LEFT or ke.keycode == KEY_Q:
				_cycle_sub_item(-1)
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_RIGHT or ke.keycode == KEY_E:
				_cycle_sub_item(1)
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE:
				_activate_selected_item()
				get_viewport().set_input_as_handled()
			elif ke.keycode >= KEY_1 and ke.keycode <= KEY_8:
				_selected_sector = int(ke.keycode - KEY_1)
				_refresh_view()
				get_viewport().set_input_as_handled()

func _refresh_if_visible() -> void:
	if visible:
		_refresh_view()

func _select_sector_for_item(item_id: String) -> void:
	for s_i in range(InventoryManager.WHEEL_SECTORS.size()):
		var sec_items := InventoryManager.get_sector_items(s_i)
		var found_idx := sec_items.find(item_id)
		if found_idx >= 0:
			_selected_sector = s_i
			_sub_indices[s_i] = found_idx
			return
	_selected_sector = 0

func _get_selected_item_id() -> String:
	var sec_items := InventoryManager.get_sector_items(_selected_sector)
	if sec_items.is_empty():
		return "unarmed"
	var sub_i := clampi(_sub_indices[_selected_sector], 0, sec_items.size() - 1)
	return sec_items[sub_i]

func _cycle_sub_item(step: int) -> void:
	AudioManager.play_ui_click()
	var sec_items := InventoryManager.get_sector_items(_selected_sector)
	if sec_items.size() <= 1:
		return
	var cur: int = _sub_indices[_selected_sector]
	_sub_indices[_selected_sector] = posmod(cur + step, sec_items.size())
	_refresh_view()

func _activate_selected_item() -> void:
	var item_id := _get_selected_item_id()
	var qty := InventoryManager.get_item_qty(item_id)
	if qty <= 0:
		AudioManager.play_ui_click()
		center_meta.text = "STOK HABIS • BELI DI TOKO"
		center_meta.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)
		return
	AudioManager.play_ui_click()
	emit_signal("item_activated", item_id)
	close_wheel()

func _refresh_view() -> void:
	var p := GameManager.current_profile
	if p != null:
		strip_name_lbl.text = "%s • %s (Lv.%d)" % [p.character_name.to_upper(), p.job_title.to_upper(), p.level]
		strip_cash_lbl.text = "TUNAI   " + GameManager.format_rupiah(p.cash)
		strip_bank_lbl.text = "BANK    " + GameManager.format_rupiah(p.bank_balance)
	else:
		strip_name_lbl.text = "WARGA NUSANTARA"
		strip_cash_lbl.text = "TUNAI   Rp 500.000"
		strip_bank_lbl.text = "BANK    Rp 1.000.000"

	var eq_def := InventoryManager.get_equipped_def()
	strip_eq_lbl.text = "TERPASANG: %s  |  TAS: %d ITEM" % [str(eq_def["short"]), InventoryManager.get_total_item_count()]

	var sec: Dictionary = InventoryManager.WHEEL_SECTORS[_selected_sector]
	var sec_items := InventoryManager.get_sector_items(_selected_sector)
	var item_id := _get_selected_item_id()
	var def := InventoryManager.get_item_def(item_id)
	var qty := InventoryManager.get_item_qty(item_id)
	var is_cons := bool(def.get("consumable", false))

	center_title.text = str(def["name"]).to_upper()
	var sub_tag := "(%d/%d)" % [_sub_indices[_selected_sector] + 1, sec_items.size()] if sec_items.size() > 1 else ""
	if qty > 0:
		var qty_txt := "TERSEDIA" if bool(def.get("always_available", false)) else ("STOK: x%d" % qty)
		center_meta.text = "%s %s • %s" % [str(sec["title"]), sub_tag, qty_txt]
		center_meta.add_theme_color_override("font_color", sec["accent"] as Color)
	else:
		center_meta.text = "%s %s • KOSONG (BELI DI TOKO)" % [str(sec["title"]), sub_tag]
		center_meta.add_theme_color_override("font_color", UIThemeHelper.COL_DANGER)

	center_desc.text = str(def["desc"])

	btn_prev_sub.visible = (sec_items.size() > 1)
	btn_next_sub.visible = (sec_items.size() > 1)
	if qty <= 0:
		btn_use_equip.text = "STOK KOSONG"
		btn_use_equip.disabled = true
	else:
		btn_use_equip.disabled = false
		btn_use_equip.text = "PAKAI ITEM" if is_cons else ("BUKA / GUNAKAN" if (item_id == "smartphone" or item_id == "citizen_card") else "LENGKAPI")

	wheel_canvas.queue_redraw()
	stats_draw.queue_redraw()

func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			close_wheel()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		close_wheel()

func _on_wheel_gui_input(event: InputEvent) -> void:
	var local_pos := Vector2.ZERO
	var is_press := false
	var is_release := false
	var is_drag := false

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		local_pos = st.position
		is_press = st.pressed
		is_release = not st.pressed
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		local_pos = sd.position
		is_drag = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1 or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		local_pos = mb.position
		is_press = mb.pressed
		is_release = not mb.pressed
	elif event is InputEventMouseMotion and _dragging_wheel:
		var mm := event as InputEventMouseMotion
		if mm.device == -1:
			return
		local_pos = mm.position
		is_drag = true
	else:
		return

	var center := wheel_canvas.size * 0.5
	var delta_v := local_pos - center
	var dist := delta_v.length()

	if is_press:
		if dist < INNER_R - 8.0:
			# Tap tengah langsung aktifkan item terpilih
			_activate_selected_item()
			return
		if dist > OUTER_R + 24.0:
			close_wheel()
			return
		_dragging_wheel = true
		var hit_sec := _angle_to_sector(delta_v)
		var now_ms := Time.get_ticks_msec()
		if hit_sec == _last_tap_sector and (now_ms - _last_tap_msec) < 340:
			_selected_sector = hit_sec
			_activate_selected_item()
			return
		_last_tap_sector = hit_sec
		_last_tap_msec = now_ms
		if hit_sec != _selected_sector:
			AudioManager.play_ui_click()
			_selected_sector = hit_sec
			_refresh_view()
	elif is_drag and _dragging_wheel and dist >= 44.0:
		var drag_sec := _angle_to_sector(delta_v)
		if drag_sec != _selected_sector:
			_selected_sector = drag_sec
			_refresh_view()
	elif is_release:
		_dragging_wheel = false

func _angle_to_sector(v: Vector2) -> int:
	# Sektor 0 berada di atas (-PI/2), bertambah searah jarum jam
	var ang := atan2(v.y, v.x) + PI * 0.5 + (TAU / 16.0)
	var wrapped := fposmod(ang, TAU)
	return clampi(int(floor(wrapped / (TAU / 8.0))), 0, 7)

func _on_stats_draw() -> void:
	var item_id := _get_selected_item_id()
	var def := InventoryManager.get_item_def(item_id)
	var s1_lbl := str(def.get("stat1_label", "EFEK"))
	var s1_val := float(def.get("stat1", 50))
	var s2_lbl := str(def.get("stat2_label", "DAYA"))
	var s2_val := float(def.get("stat2", 50))
	var sec: Dictionary = InventoryManager.WHEEL_SECTORS[_selected_sector]
	var accent: Color = sec["accent"] as Color

	var font := ThemeDB.fallback_font
	var w := stats_draw.size.x
	var rows := [[s1_lbl, s1_val], [s2_lbl, s2_val]]
	for r_i in range(2):
		var y := 4.0 + float(r_i) * 20.0
		var lbl := str(rows[r_i][0])
		var val := clampf(float(rows[r_i][1]) / 100.0, 0.0, 1.0)
		stats_draw.draw_string(font, Vector2(0.0, y + 11.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, 82.0, 11, Color(0.84, 0.89, 0.96, 0.95))

		var bar_x := 82.0
		var seg_cnt := 5
		var seg_gap := 3.0
		var bar_w := maxf(40.0, w - bar_x - 4.0)
		var seg_w := (bar_w - float(seg_cnt - 1) * seg_gap) / float(seg_cnt)
		var filled_f := val * float(seg_cnt)
		for si in range(seg_cnt):
			var sx := bar_x + float(si) * (seg_w + seg_gap)
			var rect := Rect2(sx, y + 2.0, seg_w, 8.0)
			stats_draw.draw_rect(rect, Color(0.16, 0.20, 0.27, 0.92), true)
			var fill_ratio := clampf(filled_f - float(si), 0.0, 1.0)
			if fill_ratio > 0.01:
				var f_rect := Rect2(sx, y + 2.0, seg_w * fill_ratio, 8.0)
				stats_draw.draw_rect(f_rect, accent, true)

func _on_wheel_draw() -> void:
	var c := wheel_canvas.size * 0.5
	var font := ThemeDB.fallback_font
	var sector_span := TAU / 8.0
	var gap := deg_to_rad(2.2)

	# Lingkaran pusat hub gelap gaya GTA V
	wheel_canvas.draw_circle(c, INNER_R - 6.0, Color(0.04, 0.055, 0.085, 0.92))
	wheel_canvas.draw_arc(c, INNER_R - 6.0, 0.0, TAU, 56, Color(0.28, 0.35, 0.48, 0.72), 2.0, true)

	for i in range(8):
		var sec: Dictionary = InventoryManager.WHEEL_SECTORS[i]
		var accent: Color = sec["accent"] as Color
		var is_sel := (i == _selected_sector)
		var a_center := -PI * 0.5 + float(i) * sector_span
		var a0 := a_center - sector_span * 0.5 + gap
		var a1 := a_center + sector_span * 0.5 - gap

		var r_in := INNER_R + (0.0 if is_sel else 2.0)
		var r_out := OUTER_R + (10.0 if is_sel else 0.0)

		var sec_items := InventoryManager.get_sector_items(i)
		if sec_items.is_empty():
			continue
		var sub_i := clampi(_sub_indices[i], 0, sec_items.size() - 1)
		var item_id: String = sec_items[sub_i]
		var def := InventoryManager.get_item_def(item_id)
		var qty := InventoryManager.get_item_qty(item_id)
		var is_equipped := (item_id == InventoryManager.equipped_item_id)

		var fill_col := Color(0.06, 0.08, 0.13, 0.84)
		var border_col := Color(0.25, 0.33, 0.46, 0.65)
		if is_sel:
			fill_col = Color(accent.r * 0.32 + 0.08, accent.g * 0.32 + 0.08, accent.b * 0.32 + 0.10, 0.95)
			border_col = accent
		elif is_equipped:
			fill_col = Color(0.09, 0.15, 0.22, 0.88)
			border_col = Color(accent.r, accent.g, accent.b, 0.80)

		_draw_sector_poly(c, r_in, r_out, a0, a1, fill_col, border_col, 3.0 if is_sel else 1.5)
		if is_sel:
			wheel_canvas.draw_arc(c, r_out - 3.0, a0, a1, 18, Color(1.0, 1.0, 1.0, 0.65), 2.5, true)

		var mid_pos := c + Vector2(cos(a_center), sin(a_center)) * (MID_R + (4.0 if is_sel else 0.0))
		var icon_col := Color(0.98, 0.99, 1.0, 1.0) if qty > 0 else Color(0.45, 0.50, 0.58, 0.65)
		if is_sel and qty > 0:
			icon_col = Color(1.0, 0.96, 0.84, 1.0)

		_draw_sector_icon(mid_pos + Vector2(0.0, -10.0), str(def.get("icon", sec["icon"])), icon_col, accent if is_sel else Color(0.65, 0.75, 0.90))

		var short_lbl := str(def.get("short", sec["title"]))
		wheel_canvas.draw_string(font, mid_pos + Vector2(-46.0, 22.0), short_lbl, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 12, icon_col)

		if not bool(def.get("always_available", false)):
			var q_str := "x%d" % qty if qty > 0 else "0"
			var q_col := accent if qty > 0 else Color(0.75, 0.30, 0.32, 0.8)
			wheel_canvas.draw_string(font, mid_pos + Vector2(-34.0, 37.0), q_str, HORIZONTAL_ALIGNMENT_CENTER, 68.0, 11, q_col)
		elif is_equipped:
			wheel_canvas.draw_string(font, mid_pos + Vector2(-34.0, 37.0), "AKTIF", HORIZONTAL_ALIGNMENT_CENTER, 68.0, 10, accent)

		# Indikator titik sub-item gaya GTA V jika sektor punya > 1 barang
		if sec_items.size() > 1:
			for di in range(sec_items.size()):
				var dot_x := mid_pos.x + (float(di) - float(sec_items.size() - 1) * 0.5) * 11.0
				var dot_col := accent if di == sub_i else Color(0.45, 0.52, 0.62, 0.7)
				wheel_canvas.draw_circle(Vector2(dot_x, mid_pos.y - 34.0), 3.2 if di == sub_i else 2.2, dot_col)

func _draw_sector_poly(center: Vector2, r_in: float, r_out: float, a0: float, a1: float, fill_col: Color, border_col: Color, border_w: float) -> void:
	var steps := 14
	var pts := PackedVector2Array()
	for s_i in range(steps + 1):
		var a := lerpf(a0, a1, float(s_i) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * r_out)
	for s_i in range(steps, -1, -1):
		var a := lerpf(a0, a1, float(s_i) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * r_in)
	wheel_canvas.draw_colored_polygon(pts, fill_col)
	var outline := pts.duplicate()
	outline.append(pts[0])
	wheel_canvas.draw_polyline(outline, border_col, border_w, true)

func _draw_sector_icon(pos: Vector2, kind: String, col: Color, accent: Color) -> void:
	match kind:
		"fist":
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-11, -7), Vector2(22, 16)), col, true)
			for fx: float in [-8.0, -3.0, 2.0, 7.0]:
				wheel_canvas.draw_rect(Rect2(pos + Vector2(fx - 2.0, -13), Vector2(4, 7)), col, true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-14, -1), Vector2(5, 9)), accent, true)
		"food":
			# Botol & mangkuk hidangan
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-13, -11), Vector2(9, 20)), col, true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-11, -16), Vector2(5, 5)), accent, true)
			wheel_canvas.draw_arc(pos + Vector2(6, 2), 10.0, 0.0, PI, 12, col, 4.0, true)
			wheel_canvas.draw_line(pos + Vector2(-4, 2), pos + Vector2(16, 2), accent, 3.0, true)
		"med":
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-14, -11), Vector2(28, 22)), Color(0.14, 0.22, 0.20, 0.9), true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-14, -11), Vector2(28, 22)), col, false, 2.0)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-3.5, -8), Vector2(7, 16)), accent, true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-8, -3.5), Vector2(16, 7)), accent, true)
		"armor":
			var pts := PackedVector2Array([
				pos + Vector2(-12, -13), pos + Vector2(12, -13),
				pos + Vector2(13, 1), pos + Vector2(0, 14), pos + Vector2(-13, 1)
			])
			wheel_canvas.draw_colored_polygon(pts, col)
			wheel_canvas.draw_line(pos + Vector2(0, -10), pos + Vector2(0, 10), accent, 3.0, true)
			wheel_canvas.draw_line(pos + Vector2(-8, -2), pos + Vector2(8, -2), accent, 2.5, true)
		"tool":
			wheel_canvas.draw_line(pos + Vector2(-11, 11), pos + Vector2(9, -9), col, 5.0, true)
			wheel_canvas.draw_circle(pos + Vector2(10, -10), 6.5, accent)
			wheel_canvas.draw_circle(pos + Vector2(10, -10), 2.5, Color(0.06, 0.08, 0.12))
			wheel_canvas.draw_circle(pos + Vector2(-11, 11), 4.0, col)
		"melee":
			wheel_canvas.draw_line(pos + Vector2(-13, 11), pos + Vector2(12, -12), col, 6.0, true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(5, -15), Vector2(11, 8)), accent, true)
		"phone":
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-9, -15), Vector2(18, 30)), col, true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-6.5, -10), Vector2(13, 20)), accent, true)
			wheel_canvas.draw_circle(pos + Vector2(0, 12.5), 1.6, Color(0.08, 0.10, 0.15))
		"key":
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-15, -10), Vector2(20, 14)), col, true)
			wheel_canvas.draw_rect(Rect2(pos + Vector2(-12, -6), Vector2(6, 6)), accent, true)
			wheel_canvas.draw_circle(pos + Vector2(10, 5), 5.0, accent)
			wheel_canvas.draw_line(pos + Vector2(10, 10), pos + Vector2(10, 17), accent, 2.5, true)
