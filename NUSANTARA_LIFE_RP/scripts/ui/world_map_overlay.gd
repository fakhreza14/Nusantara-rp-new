class_name NusantaraWorldMapOverlay
extends Control

## Peta Kota Layar Penuh Interaktif (Android Touch + Desktop Mouse):
## - Mendukung geser bebas (1 jari / mouse drag), pinch-to-zoom 2 jari, scroll wheel, & tombol +/-
## - Menampilkan seluruh 5 distrik, jalan raya, bangunan, garis pantai, pemain lain, Misi & GPS
## - Dilengkapi filter kategori (Semua, Layanan Kota, Pekerjaan, Kota & Rumah),
##   kartu keterangan detail (RS, Polisi, Bank, Pekerjaan), dan tombol Pasang/Hapus GPS.

signal closed
signal menu_requested
signal gps_waypoint_changed(active: bool, target_pos: Vector3, label: String)
signal fast_travel_requested(region_id: String)

const MIN_SPAN_M := 140.0
const MAX_SPAN_M := 11500.0
const DEFAULT_SPAN_M := 950.0
const WORLD_MIN := Vector2(-5000.0, -5000.0)
const WORLD_MAX := Vector2(5000.0, 5000.0)

@onready var backdrop: ColorRect = $Backdrop
@onready var frame_panel: PanelContainer = $FramePanel
@onready var title_lbl: Label = $FramePanel/Margin/RootVBox/HeaderRow/TitleCol/TitleLabel
@onready var gps_status_lbl: Label = $FramePanel/Margin/RootVBox/HeaderRow/TitleCol/GpsStatusLabel
@onready var btn_clear_top_gps: Button = $FramePanel/Margin/RootVBox/HeaderRow/BtnClearTopGps
@onready var btn_close: Button = $FramePanel/Margin/RootVBox/HeaderRow/BtnClose

@onready var map_panel: PanelContainer = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel
@onready var map_canvas: Control = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/MapCanvas
@onready var legend_card: PanelContainer = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/LegendOverlay/LegendCard
@onready var legend_lbl: Label = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/LegendOverlay/LegendCard/LegendMargin/LegendLabel
@onready var btn_zoom_in: Button = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/MapControls/BtnZoomIn
@onready var btn_zoom_out: Button = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/MapControls/BtnZoomOut
@onready var btn_focus_player: Button = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/MapControls/BtnFocusPlayer
@onready var btn_fit_city: Button = $FramePanel/Margin/RootVBox/BodyHBox/MapPanel/MapControls/BtnFitCity

@onready var sidebar_panel: PanelContainer = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel
@onready var btn_f_all: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/FilterRow/BtnFilterAll
@onready var btn_f_service: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/FilterRow/BtnFilterService
@onready var btn_f_job: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/FilterRow/BtnFilterJob
@onready var btn_f_bus: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/FilterRow/BtnFilterBus
@onready var btn_f_city: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/FilterRow/BtnFilterCity

@onready var poi_list_vbox: VBoxContainer = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/PoiScroll/PoiListVBox
@onready var detail_card: PanelContainer = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard
@onready var detail_title: Label = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard/DetailMargin/DetailVBox/DetailTitle
@onready var detail_meta: Label = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard/DetailMargin/DetailVBox/DetailMeta
@onready var detail_desc: Label = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard/DetailMargin/DetailVBox/DetailDesc
@onready var detail_hint: Label = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard/DetailMargin/DetailVBox/DetailHint
@onready var btn_focus_poi: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard/DetailMargin/DetailVBox/DetailBtns/BtnFocusPoi
@onready var btn_toggle_gps: Button = $FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/DetailCard/DetailMargin/DetailVBox/DetailBtns/BtnToggleGps

var _player_pos: Vector3 = Vector3.ZERO
var _player_yaw: float = 0.0
var _mission_active: bool = false
var _mission_target: Vector3 = Vector3.ZERO
var _mission_title: String = ""
var _remote_positions: Array[Vector3] = []

var _gps_active: bool = false
var _gps_target: Vector3 = Vector3.ZERO
var _gps_poi_id: String = ""
var _gps_label: String = ""

var _view_center: Vector2 = Vector2.ZERO
var _target_center: Vector2 = Vector2.ZERO
var _animating_pan: bool = false
var _follow_player: bool = true
var _meters_visible: float = DEFAULT_SPAN_M
var _active_filter: String = "all"
var _selected_poi_id: String = "rs_nusantara"

var _touches: Dictionary = {}
var _drag_started_single: bool = false
var _drag_distance_px: float = 0.0
var _pinch_prev_dist: float = 0.0
var _mouse_dragging: bool = false
var _mouse_drag_dist: float = 0.0
var _pulse_time: float = 0.0
var _poi_buttons: Dictionary = {}

func _ready() -> void:
	frame_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_BG_DARK, UIThemeHelper.COL_GOLD, 16, 2))
	map_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.06, 0.09, 0.09, 0.96), UIThemeHelper.COL_BORDER, 12, 1))
	sidebar_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_BORDER, 12, 1))
	detail_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.08, 0.13, 0.95), UIThemeHelper.COL_GOLD, 10, 1))
	legend_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.04, 0.06, 0.10, 0.88), UIThemeHelper.COL_BORDER, 8, 1))

	_style_compact_button(btn_clear_top_gps, false, true)
	_style_compact_button(btn_close, false, true)
	_style_compact_button(btn_zoom_in, false, false)
	_style_compact_button(btn_zoom_out, false, false)
	_style_compact_button(btn_focus_player, true, false)
	_style_compact_button(btn_fit_city, false, false)
	_style_compact_button(btn_focus_poi, false, false)
	_style_compact_button(btn_toggle_gps, true, false)

	map_canvas.draw.connect(_on_map_draw)
	map_canvas.gui_input.connect(_on_map_gui_input)
	backdrop.gui_input.connect(_on_backdrop_input)
	var poi_scroll := get_node_or_null("FramePanel/Margin/RootVBox/BodyHBox/SidebarPanel/SideMargin/SideVBox/PoiScroll") as ScrollContainer
	if poi_scroll != null:
		TouchScrollHelper.attach(poi_scroll, false)

	var header_row := get_node_or_null("FramePanel/Margin/RootVBox/HeaderRow") as HBoxContainer
	if header_row != null and header_row.get_node_or_null("BtnBackMenu") == null:
		var btn_menu := Button.new()
		btn_menu.name = "BtnBackMenu"
		btn_menu.text = "← MENU"
		btn_menu.custom_minimum_size = Vector2(104.0, 42.0)
		_style_compact_button(btn_menu, false, false)
		btn_menu.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			visible = false
			_touches.clear()
			_mouse_dragging = false
			emit_signal("menu_requested")
		)
		header_row.add_child(btn_menu)
		if btn_close != null and btn_close.get_parent() == header_row:
			header_row.move_child(btn_menu, btn_close.get_index())
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_map()
	)
	btn_clear_top_gps.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		clear_gps()
	)
	btn_zoom_in.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_apply_zoom(0.75, map_canvas.size * 0.5)
	)
	btn_zoom_out.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_apply_zoom(1.33, map_canvas.size * 0.5)
	)
	btn_focus_player.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_follow_player = true
		_refresh_follow_button()
		_focus_on_world(Vector2(_player_pos.x, _player_pos.z), DEFAULT_SPAN_M)
	)
	btn_fit_city.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_follow_player = false
		_refresh_follow_button()
		_focus_on_world(Vector2(0.0, -400.0), 10600.0)
	)

	btn_f_all.pressed.connect(func() -> void: _set_filter("all"))
	btn_f_service.pressed.connect(func() -> void: _set_filter("service"))
	btn_f_job.pressed.connect(func() -> void: _set_filter("job"))
	btn_f_bus.pressed.connect(func() -> void: _set_filter("bus"))
	btn_f_city.pressed.connect(func() -> void: _set_filter("commercial"))

	btn_focus_poi.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		var poi := NusantaraMapData.find_poi(_selected_poi_id)
		if not poi.is_empty():
			_follow_player = false
			_refresh_follow_button()
			var p3: Vector3 = poi["pos"] as Vector3
			_focus_on_world(Vector2(p3.x, p3.z), minf(_meters_visible, 360.0))
	)
	btn_toggle_gps.pressed.connect(_on_toggle_gps_pressed)

	# Tombol Perjalanan Cepat (Fast Travel) 4 Wilayah Utama
	var side_vbox: Node = sidebar_panel.get_node_or_null("SideMargin/SideVBox")
	if side_vbox != null:
		var ft_lbl := Label.new()
		ft_lbl.text = "PERJALANAN CEPAT (10 KM)"
		ft_lbl.add_theme_font_size_override("font_size", 11)
		ft_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
		side_vbox.add_child(ft_lbl)
		var ft_grid := GridContainer.new()
		ft_grid.columns = 2
		ft_grid.add_theme_constant_override("h_separation", 6)
		ft_grid.add_theme_constant_override("v_separation", 6)
		var regions: Array[Dictionary] = [
			{"id": "city", "label": "Kota Besar"},
			{"id": "forest", "label": "Hutan"},
			{"id": "desert", "label": "Gurun"},
			{"id": "mountain", "label": "Gunung"},
		]
		for rg: Dictionary in regions:
			var rid: String = str(rg["id"])
			var fb := Button.new()
			fb.text = str(rg["label"])
			fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_compact_button(fb, rid == "city", false)
			fb.custom_minimum_size.y = 36.0
			fb.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				emit_signal("fast_travel_requested", rid)
				close_map()
			)
			ft_grid.add_child(fb)
		side_vbox.add_child(ft_grid)

	_rebuild_poi_list()
	_refresh_filter_buttons()
	_refresh_detail_card()
	_refresh_gps_header()

func get_gps_poi_id() -> String:
	return _gps_poi_id

func _refresh_follow_button() -> void:
	if btn_focus_player != null:
		btn_focus_player.text = "IKUTI: ON" if _follow_player else "IKUTI ANDA"

func open_map() -> void:
	_touches.clear()
	_mouse_dragging = false
	_animating_pan = false
	_follow_player = true
	_meters_visible = DEFAULT_SPAN_M
	_view_center = _clamp_world_center(Vector2(_player_pos.x, _player_pos.z))
	_target_center = _view_center
	if not _gps_poi_id.is_empty():
		_selected_poi_id = _gps_poi_id
	_refresh_follow_button()
	_rebuild_poi_list()
	_refresh_detail_card()
	_refresh_gps_header()
	visible = true
	map_canvas.queue_redraw()

func close_map() -> void:
	visible = false
	_touches.clear()
	_mouse_dragging = false
	emit_signal("closed")

func update_live_state(
	pos: Vector3,
	yaw_rad: float,
	mission_on: bool,
	mission_pos: Vector3,
	mission_name: String,
	remote_nodes: Array[Vector3],
	gps_on: bool,
	gps_pos: Vector3,
	gps_name: String,
	gps_id: String
) -> void:
	_player_pos = pos
	_player_yaw = yaw_rad
	_mission_active = mission_on
	_mission_target = mission_pos
	_mission_title = mission_name
	_remote_positions = remote_nodes
	_gps_active = gps_on
	_gps_target = gps_pos
	_gps_label = gps_name
	_gps_poi_id = gps_id
	if _follow_player and not _mouse_dragging and _touches.is_empty():
		_target_center = _clamp_world_center(Vector2(pos.x, pos.z))
		if not _animating_pan:
			_view_center = _target_center
	if visible:
		_refresh_poi_distances()
		_refresh_detail_card()
		_refresh_gps_header()
		map_canvas.queue_redraw()

func clear_gps() -> void:
	_gps_active = false
	_gps_target = Vector3.ZERO
	_gps_poi_id = ""
	_gps_label = ""
	emit_signal("gps_waypoint_changed", false, Vector3.ZERO, "")
	_refresh_gps_header()
	_refresh_detail_card()
	_rebuild_poi_list()
	map_canvas.queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	if _animating_pan:
		_view_center = _view_center.lerp(_target_center, clampf(delta * 10.0, 0.0, 1.0))
		if _view_center.distance_to(_target_center) < 0.6:
			_view_center = _target_center
			_animating_pan = false
	elif _follow_player and not _mouse_dragging and _touches.is_empty():
		var dest := _clamp_world_center(Vector2(_player_pos.x, _player_pos.z))
		_view_center = _view_center.lerp(dest, clampf(delta * 12.0, 0.0, 1.0))
	map_canvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_M:
				close_map()
				get_viewport().set_input_as_handled()

func _set_filter(filter_key: String) -> void:
	AudioManager.play_ui_click()
	_active_filter = filter_key
	_refresh_filter_buttons()
	_rebuild_poi_list()
	var current := NusantaraMapData.find_poi(_selected_poi_id)
	if current.is_empty() or not NusantaraMapData.poi_matches_filter(current, _active_filter):
		for p: Dictionary in NusantaraMapData.POIS:
			if NusantaraMapData.poi_matches_filter(p, _active_filter):
				_selected_poi_id = str(p["id"])
				break
	_refresh_detail_card()
	map_canvas.queue_redraw()

func _style_compact_button(btn: Button, primary: bool, danger: bool) -> void:
	UIThemeHelper.style_button(btn, primary, danger)
	btn.custom_minimum_size.y = 42.0
	for st_name: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBox = btn.get_theme_stylebox(st_name)
		if sb is StyleBoxFlat:
			var sbf := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			sbf.content_margin_top = 6
			sbf.content_margin_bottom = 6
			sbf.content_margin_left = 10
			sbf.content_margin_right = 10
			btn.add_theme_stylebox_override(st_name, sbf)

func _refresh_filter_buttons() -> void:
	_style_compact_button(btn_f_all, _active_filter == "all", false)
	_style_compact_button(btn_f_service, _active_filter == "service", false)
	_style_compact_button(btn_f_job, _active_filter == "job", false)
	_style_compact_button(btn_f_bus, _active_filter == "bus", false)
	_style_compact_button(btn_f_city, _active_filter == "commercial", false)

func _rebuild_poi_list() -> void:
	for child in poi_list_vbox.get_children():
		child.queue_free()
	_poi_buttons.clear()

	for poi: Dictionary in NusantaraMapData.POIS:
		if not NusantaraMapData.poi_matches_filter(poi, _active_filter):
			continue
		var pid := str(poi["id"])
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.add_theme_font_size_override("font_size", 13)
		var p3: Vector3 = poi["pos"] as Vector3
		var dist_m := roundi(Vector2(_player_pos.x - p3.x, _player_pos.z - p3.z).length())
		var gps_mark := " [GPS]" if (_gps_active and _gps_poi_id == pid) else ""
		btn.text = "[%s] %s (%dm)%s" % [str(poi["tag"]), str(poi["name"]), dist_m, gps_mark]
		var is_sel := (pid == _selected_poi_id)
		_style_compact_button(btn, is_sel, false)
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_select_poi(pid, true)
		)
		poi_list_vbox.add_child(btn)
		_poi_buttons[pid] = btn

func _refresh_poi_distances() -> void:
	for poi: Dictionary in NusantaraMapData.POIS:
		var pid := str(poi["id"])
		if not _poi_buttons.has(pid):
			continue
		var btn := _poi_buttons[pid] as Button
		if not is_instance_valid(btn):
			continue
		var p3: Vector3 = poi["pos"] as Vector3
		var dist_m := roundi(Vector2(_player_pos.x - p3.x, _player_pos.z - p3.z).length())
		var gps_mark := " [GPS]" if (_gps_active and _gps_poi_id == pid) else ""
		btn.text = "[%s] %s (%dm)%s" % [str(poi["tag"]), str(poi["name"]), dist_m, gps_mark]

func _select_poi(poi_id: String, center_camera: bool) -> void:
	_selected_poi_id = poi_id
	_rebuild_poi_list()
	_refresh_detail_card()
	if center_camera:
		var poi := NusantaraMapData.find_poi(poi_id)
		if not poi.is_empty():
			_follow_player = false
			_refresh_follow_button()
			var p3: Vector3 = poi["pos"] as Vector3
			_focus_on_world(Vector2(p3.x, p3.z), minf(_meters_visible, 260.0))
	map_canvas.queue_redraw()

func _refresh_detail_card() -> void:
	var poi := NusantaraMapData.find_poi(_selected_poi_id)
	if poi.is_empty():
		detail_title.text = "PILIH TITIK LOKASI"
		detail_meta.text = "Ketuk peta atau daftar di atas"
		detail_desc.text = "Pilih Rumah Sakit, Kantor Polisi, Bank, atau Lokasi Pekerjaan untuk melihat detail dan memasang rute GPS."
		detail_hint.text = ""
		btn_focus_poi.disabled = true
		btn_toggle_gps.disabled = true
		return

	btn_focus_poi.disabled = false
	btn_toggle_gps.disabled = false
	var p3: Vector3 = poi["pos"] as Vector3
	var dist_m := roundi(Vector2(_player_pos.x - p3.x, _player_pos.z - p3.z).length())
	var col: Color = poi["col"] as Color

	detail_title.text = "[%s] %s" % [str(poi["tag"]), str(poi["name"]).to_upper()]
	detail_title.add_theme_color_override("font_color", col)
	detail_meta.text = "%s • Jarak %d meter" % [str(poi["district"]), dist_m]
	detail_desc.text = str(poi["desc"])
	detail_hint.text = str(poi["rp_hint"])

	var is_gps_here := _gps_active and _gps_poi_id == _selected_poi_id
	if is_gps_here:
		btn_toggle_gps.text = "HAPUS GPS"
		_style_compact_button(btn_toggle_gps, false, true)
	else:
		btn_toggle_gps.text = "PASANG GPS KE SINI"
		_style_compact_button(btn_toggle_gps, true, false)

func _on_toggle_gps_pressed() -> void:
	AudioManager.play_ui_click()
	var poi := NusantaraMapData.find_poi(_selected_poi_id)
	if poi.is_empty():
		return
	if _gps_active and _gps_poi_id == _selected_poi_id:
		clear_gps()
		return
	var p3: Vector3 = poi["pos"] as Vector3
	_gps_active = true
	_gps_target = p3
	_gps_poi_id = _selected_poi_id
	_gps_label = str(poi["short"])
	emit_signal("gps_waypoint_changed", true, _gps_target, _gps_label)
	_refresh_gps_header()
	_refresh_detail_card()
	_rebuild_poi_list()
	map_canvas.queue_redraw()

func _refresh_gps_header() -> void:
	btn_clear_top_gps.visible = _gps_active
	if _gps_active:
		var dist_m := roundi(Vector2(_player_pos.x - _gps_target.x, _player_pos.z - _gps_target.z).length())
		gps_status_lbl.text = "GPS Aktif: %s (%dm)  •  Geser dengan 1 jari, cubit untuk zoom" % [_gps_label, dist_m]
		gps_status_lbl.add_theme_color_override("font_color", Color(0.22, 0.90, 0.98))
	else:
		gps_status_lbl.text = "Geser 1 jari untuk lihat kota, cubit 2 jari untuk zoom, ketuk titik untuk GPS"
		gps_status_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.88))

func _focus_on_world(world_xz: Vector2, target_span: float) -> void:
	_target_center = _clamp_world_center(world_xz)
	_animating_pan = true
	_meters_visible = clampf(target_span, MIN_SPAN_M, MAX_SPAN_M)
	map_canvas.queue_redraw()

func _clamp_world_center(pt: Vector2) -> Vector2:
	return Vector2(
		clampf(pt.x, WORLD_MIN.x, WORLD_MAX.x),
		clampf(pt.y, WORLD_MIN.y, WORLD_MAX.y)
	)

func _world_to_canvas(wx: float, wz: float) -> Vector2:
	var scale_px := map_canvas.size.x / maxf(_meters_visible, 1.0)
	var half := map_canvas.size * 0.5
	return Vector2(
		half.x + (wx - _view_center.x) * scale_px,
		half.y + (wz - _view_center.y) * scale_px
	)

func _canvas_to_world(screen_pt: Vector2) -> Vector2:
	var scale_px := map_canvas.size.x / maxf(_meters_visible, 1.0)
	var half := map_canvas.size * 0.5
	return Vector2(
		_view_center.x + (screen_pt.x - half.x) / maxf(scale_px, 0.001),
		_view_center.y + (screen_pt.y - half.y) / maxf(scale_px, 0.001)
	)

func _rect_to_canvas(r: Rect2) -> Rect2:
	var tl := _world_to_canvas(r.position.x, r.position.y)
	var br := _world_to_canvas(r.position.x + r.size.x, r.position.y + r.size.y)
	return Rect2(tl, br - tl)

func _apply_zoom(factor: float, anchor_px: Vector2) -> void:
	_animating_pan = false
	var before_world := _canvas_to_world(anchor_px)
	_meters_visible = clampf(_meters_visible * factor, MIN_SPAN_M, MAX_SPAN_M)
	var scale_px := map_canvas.size.x / maxf(_meters_visible, 1.0)
	var half := map_canvas.size * 0.5
	var new_center := Vector2(
		before_world.x - (anchor_px.x - half.x) / maxf(scale_px, 0.001),
		before_world.y - (anchor_px.y - half.y) / maxf(scale_px, 0.001)
	)
	_view_center = _clamp_world_center(new_center)
	map_canvas.queue_redraw()

func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			close_map()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		close_map()

func _on_map_gui_input(event: InputEvent) -> void:
	var px_per_m := map_canvas.size.x / maxf(_meters_visible, 1.0)

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			_animating_pan = false
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_drag_started_single = true
				_drag_distance_px = 0.0
				_pinch_prev_dist = 0.0
			else:
				_drag_started_single = false
				var keys := _touches.keys()
				var p0: Vector2 = _touches[keys[0]] as Vector2
				var p1: Vector2 = _touches[keys[1]] as Vector2
				_pinch_prev_dist = p0.distance_to(p1)
			map_canvas.accept_event()
		else:
			var was_tap := (not st.canceled) and _drag_started_single and _drag_distance_px < 26.0 and _touches.size() <= 1
			_touches.erase(st.index)
			_pinch_prev_dist = 0.0
			if was_tap:
				_try_tap_poi(st.position)
			map_canvas.accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if not _touches.has(sd.index):
			return
		_animating_pan = false
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			_drag_distance_px += sd.relative.length()
			if _drag_distance_px > 10.0 and _follow_player:
				_follow_player = false
				_refresh_follow_button()
			_view_center = _clamp_world_center(_view_center - sd.relative / maxf(px_per_m, 0.001))
			map_canvas.queue_redraw()
		elif _touches.size() >= 2:
			_drag_started_single = false
			var keys := _touches.keys()
			var p0: Vector2 = _touches[keys[0]] as Vector2
			var p1: Vector2 = _touches[keys[1]] as Vector2
			var d_now := p0.distance_to(p1)
			if _pinch_prev_dist > 10.0 and d_now > 10.0:
				_apply_zoom(_pinch_prev_dist / d_now, (p0 + p1) * 0.5)
			_pinch_prev_dist = d_now
		map_canvas.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_apply_zoom(0.84, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_apply_zoom(1.18, mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_animating_pan = false
				_mouse_dragging = true
				_mouse_drag_dist = 0.0
			else:
				var was_click := _mouse_dragging and _mouse_drag_dist < 10.0
				_mouse_dragging = false
				if was_click:
					_try_tap_poi(mb.position)
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == -1:
			return
		_mouse_drag_dist += mm.relative.length()
		if _mouse_drag_dist > 6.0 and _follow_player:
			_follow_player = false
			_refresh_follow_button()
		_view_center = _clamp_world_center(_view_center - mm.relative / maxf(px_per_m, 0.001))
		map_canvas.queue_redraw()

func _try_tap_poi(tap_pos: Vector2) -> void:
	var best_id := ""
	var best_d := 28.0
	for poi: Dictionary in NusantaraMapData.POIS:
		var pid := str(poi["id"])
		if not NusantaraMapData.poi_matches_filter(poi, _active_filter) and pid != _selected_poi_id:
			continue
		var p3: Vector3 = poi["pos"] as Vector3
		var sp := _world_to_canvas(p3.x, p3.z)
		var d := sp.distance_to(tap_pos)
		if d < best_d:
			best_d = d
			best_id = pid
	if not best_id.is_empty():
		AudioManager.play_ui_click()
		_select_poi(best_id, false)

func _on_map_draw() -> void:
	var w := map_canvas.size.x
	var h := map_canvas.size.y
	if w <= 4.0 or h <= 4.0:
		return
	var font := ThemeDB.fallback_font

	# Latar daratan & 3 Bioma Utama (Hutan Barat, Kota Besar Tengah, Gurun Timur, Pegunungan Utara)
	map_canvas.draw_rect(Rect2(0, 0, w, h), Color(0.10, 0.14, 0.12, 1.0))
	var forest_rx := _world_to_canvas(-1600.0, 0.0).x
	if forest_rx > 0.0:
		map_canvas.draw_rect(Rect2(0.0, 0.0, minf(w, forest_rx), h), Color(0.07, 0.18, 0.09, 1.0))
	var desert_lx := _world_to_canvas(1600.0, 0.0).x
	if desert_lx < w:
		map_canvas.draw_rect(Rect2(maxf(0.0, desert_lx), 0.0, w - maxf(0.0, desert_lx), h), Color(0.36, 0.28, 0.16, 1.0))
	var mtn_bot := _world_to_canvas(0.0, -1400.0).y
	if mtn_bot > 0.0:
		map_canvas.draw_rect(Rect2(0.0, 0.0, w, minf(h, mtn_bot)), Color(0.18, 0.23, 0.28, 0.90))

	# Grid koordinat adaptif sesuai zoom
	var step: float = 100.0 if _meters_visible < 1200.0 else (500.0 if _meters_visible < 4200.0 else 1000.0)
	var gx := -5000.0
	while gx <= 5000.0:
		var sx := _world_to_canvas(gx, 0.0).x
		if sx >= 0.0 and sx <= w:
			map_canvas.draw_line(Vector2(sx, 0.0), Vector2(sx, h), Color(0.24, 0.30, 0.28, 0.28), 1.0)
		gx += step
	var gz := -5000.0
	while gz <= 5000.0:
		var sy := _world_to_canvas(0.0, gz).y
		if sy >= 0.0 and sy <= h:
			map_canvas.draw_line(Vector2(0.0, sy), Vector2(w, sy), Color(0.24, 0.30, 0.28, 0.28), 1.0)
		gz += step

	# Teluk pantai selatan (x -420..+420, z 148..445)
	var bay_tl := _world_to_canvas(-420.0, 148.0)
	var bay_br := _world_to_canvas(420.0, 445.0)
	var bay_rect := Rect2(bay_tl, bay_br - bay_tl)
	if bay_rect.intersects(Rect2(Vector2.ZERO, map_canvas.size)):
		map_canvas.draw_rect(bay_rect, Color(0.56, 0.50, 0.34, 0.94))
		var sea_tl := _world_to_canvas(-420.0, 162.0)
		map_canvas.draw_rect(Rect2(sea_tl, bay_br - sea_tl), Color(0.06, 0.25, 0.44, 0.98))

	# Danau & Lagoon
	var px_per_m := w / maxf(_meters_visible, 1.0)
	for lk: Dictionary in NusantaraMapData.LAKES:
		var lpos: Vector2 = lk["pos"] as Vector2
		var lr: float = maxf(4.0, float(lk["r"]) * px_per_m)
		var lmp := _world_to_canvas(lpos.x, lpos.y)
		if Rect2(Vector2(-lr, -lr), map_canvas.size + Vector2(lr * 2.0, lr * 2.0)).has_point(lmp):
			map_canvas.draw_circle(lmp, lr, lk["col"] as Color)

	# Segitiga Puncak Gunung
	for pk: Vector2 in NusantaraMapData.PEAKS:
		var pmp := _world_to_canvas(pk.x, pk.y)
		if Rect2(Vector2(-16, -16), map_canvas.size + Vector2(32, 32)).has_point(pmp):
			map_canvas.draw_colored_polygon(PackedVector2Array([pmp + Vector2(0, -7), pmp + Vector2(7, 5), pmp + Vector2(-7, 5)]), Color(0.80, 0.88, 0.95, 0.90))

	# Zona khusus
	for z_item in NusantaraMapData.ZONES:
		var zr: Rect2 = _rect_to_canvas(z_item["rect"] as Rect2)
		if zr.intersects(Rect2(Vector2.ZERO, map_canvas.size)):
			map_canvas.draw_rect(zr, z_item["col"] as Color)

	# Jalan raya 9,8 km
	for r_item in NusantaraMapData.ROADS:
		var rr: Rect2 = _rect_to_canvas(r_item["rect"] as Rect2)
		rr.size.x = maxf(rr.size.x, 1.6)
		rr.size.y = maxf(rr.size.y, 1.6)
		if rr.intersects(Rect2(Vector2.ZERO, map_canvas.size)):
			map_canvas.draw_rect(rr, r_item["col"] as Color)

	# Garis marka tengah kuning sepanjang tol 9,8 km
	var ns_top := _world_to_canvas(0.0, -4900.0)
	var ns_bot := _world_to_canvas(0.0, 157.0)
	map_canvas.draw_line(ns_top, ns_bot, Color(0.88, 0.72, 0.20, 0.55), 1.2)
	var ew_l := _world_to_canvas(-4900.0, -20.0)
	var ew_r := _world_to_canvas(4900.0, -20.0)
	map_canvas.draw_line(ew_l, ew_r, Color(0.88, 0.72, 0.20, 0.55), 1.2)

	# Bangunan 5 Distrik
	for b in NusantaraMapData.BUILDINGS:
		var mr: Rect2 = _rect_to_canvas(b["rect"] as Rect2)
		if mr.intersects(Rect2(Vector2.ZERO, map_canvas.size)):
			map_canvas.draw_rect(mr, b["col"] as Color, true)
			map_canvas.draw_rect(mr, Color(0.04, 0.06, 0.08, 0.65), false, 1.0)

	# Watermark nama 5 Distrik
	if font != null:
		for d_item in NusantaraMapData.DISTRICTS:
			var d_world: Vector2 = d_item["pos"] as Vector2
			var dp := _world_to_canvas(d_world.x, d_world.y)
			if Rect2(Vector2(-80, -20), map_canvas.size + Vector2(160, 40)).has_point(dp):
				var d_col: Color = d_item["col"] as Color
				map_canvas.draw_string(font, dp + Vector2(-70.0, 0.0), str(d_item["name"]), HORIZONTAL_ALIGNMENT_CENTER, 140.0, 13, d_col)

	# 3 Skema Rute Bus TransNusantara (R1 Emas 6 Halte, R2 Biru 8 Halte, R3 Oranye 10 Halte — mengikuti jalan & persimpangan)
	var active_bus_route_id: String = str(RoleplayManager.bus_job_state.get("route_id", ""))
	var bus_job_on: bool = not RoleplayManager.bus_job_state.is_empty()
	var active_bus_stop_idx: int = int(RoleplayManager.bus_job_state.get("stop_index", 0))
	for r_data: Dictionary in NusantaraMapData.BUS_ROUTES:
		var rid := str(r_data["id"])
		var is_focus_route: bool = (bus_job_on and rid == active_bus_route_id) or (_active_filter == "bus")
		var r_col: Color = r_data["color"] as Color
		r_col.a = 0.94 if is_focus_route else 0.34
		var lw: float = 4.0 if (bus_job_on and rid == active_bus_route_id) else (3.0 if is_focus_route else 1.8)
		var pts_r := PackedVector2Array()
		var path_arr: Variant = r_data.get("path", [])
		var stops_arr: Array = r_data["stops"] as Array
		var ret_p: Vector3 = r_data["return_pos"] as Vector3
		if path_arr is Array and (path_arr as Array).size() >= 2:
			for wp_v: Variant in (path_arr as Array):
				var wp := wp_v as Vector3
				pts_r.append(_world_to_canvas(wp.x, wp.z))
		else:
			var bay_c: Vector3 = r_data["bay_center"] as Vector3
			pts_r.append(_world_to_canvas(bay_c.x, bay_c.z))
			for s_item: Variant in stops_arr:
				var sd := s_item as Dictionary
				var sp3: Vector3 = sd["pos"] as Vector3
				pts_r.append(_world_to_canvas(sp3.x, sp3.z))
			pts_r.append(_world_to_canvas(ret_p.x, ret_p.z))
		if pts_r.size() >= 2:
			if bus_job_on and rid == active_bus_route_id:
				map_canvas.draw_polyline(pts_r, Color(0.03, 0.05, 0.08, 0.65), lw + 3.0, true)
			map_canvas.draw_polyline(pts_r, r_col, lw, true)
		if bus_job_on and rid == active_bus_route_id:
			for si: int in range(stops_arr.size()):
				var sd_i := stops_arr[si] as Dictionary
				var s_pt := _world_to_canvas((sd_i["pos"] as Vector3).x, (sd_i["pos"] as Vector3).z)
				var is_next := (si == active_bus_stop_idx)
				if is_next:
					var pulse_r := 15.0 + sin(_pulse_time * 6.0) * 3.0
					map_canvas.draw_arc(s_pt, pulse_r, 0.0, TAU, 28, r_col, 2.8, true)
				if font != null and (_meters_visible <= 2600.0 or is_next):
					map_canvas.draw_circle(s_pt, 7.5 if is_next else 6.0, Color(0.04, 0.06, 0.10, 0.92))
					map_canvas.draw_circle(s_pt, 5.5 if is_next else 4.2, r_col)
					map_canvas.draw_string(font, Vector2(s_pt.x - 8.0, s_pt.y + 3.5), str(si + 1), HORIZONTAL_ALIGNMENT_CENTER, 16.0, 9, Color(0.04, 0.06, 0.10))
			if active_bus_stop_idx >= stops_arr.size():
				var ret_pt := _world_to_canvas(ret_p.x, ret_p.z)
				var pulse_end := 15.0 + sin(_pulse_time * 6.0) * 3.0
				map_canvas.draw_arc(ret_pt, pulse_end, 0.0, TAU, 28, r_col, 2.8, true)
				map_canvas.draw_circle(ret_pt, 7.5, Color(0.04, 0.06, 0.10, 0.92))
				map_canvas.draw_circle(ret_pt, 5.5, r_col)
				if font != null:
					map_canvas.draw_string(font, ret_pt + Vector2(10.0, 4.0), "AKHIR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, r_col)

	# 3 Skema Rute Sweeper Jalan (Jalur Terpisah dari Bus, Acak Tiap Shift, Tanpa Halte & Tanpa Hitung Mundur)
	var active_sw_route_id: String = str(RoleplayManager.sweeper_job_state.get("route_id", ""))
	var sw_job_on: bool = not RoleplayManager.sweeper_job_state.is_empty()
	var active_sw_stop_idx: int = int(RoleplayManager.sweeper_job_state.get("stop_index", 0))
	for sw_data: Dictionary in NusantaraMapData.SWEEPER_ROUTES:
		var srid := str(sw_data["id"])
		var is_focus_sw: bool = (sw_job_on and srid == active_sw_route_id) or (_active_filter == "job")
		var sw_col: Color = sw_data["color"] as Color
		sw_col.a = 0.94 if is_focus_sw else 0.28
		var slw: float = 4.0 if (sw_job_on and srid == active_sw_route_id) else (2.6 if is_focus_sw else 1.5)
		var pts_sw := PackedVector2Array()
		var sw_path_arr: Variant = sw_data.get("path", [])
		var sret_p: Vector3 = sw_data["return_pos"] as Vector3
		var sw_stops: Array = sw_data["stops"] as Array
		if sw_job_on and srid == active_sw_route_id:
			var active_stops_v: Variant = RoleplayManager.sweeper_job_state.get("stops", [])
			if active_stops_v is Array and not (active_stops_v as Array).is_empty():
				sw_stops = active_stops_v as Array
		if sw_path_arr is Array and (sw_path_arr as Array).size() >= 2:
			for sw_wp_v: Variant in (sw_path_arr as Array):
				var sw_wp := sw_wp_v as Vector3
				pts_sw.append(_world_to_canvas(sw_wp.x, sw_wp.z))
		else:
			var sbay_c: Vector3 = sw_data["bay_center"] as Vector3
			pts_sw.append(_world_to_canvas(sbay_c.x, sbay_c.z))
			for s_item: Variant in sw_stops:
				var sd := s_item as Dictionary
				var sp3: Vector3 = sd["pos"] as Vector3
				pts_sw.append(_world_to_canvas(sp3.x, sp3.z))
			pts_sw.append(_world_to_canvas(sret_p.x, sret_p.z))
		if pts_sw.size() >= 2:
			if sw_job_on and srid == active_sw_route_id:
				map_canvas.draw_polyline(pts_sw, Color(0.03, 0.06, 0.05, 0.65), slw + 3.0, true)
			map_canvas.draw_polyline(pts_sw, sw_col, slw, true)
		if sw_job_on and srid == active_sw_route_id:
			for si: int in range(sw_stops.size()):
				var sd_i := sw_stops[si] as Dictionary
				var s_pt := _world_to_canvas((sd_i["pos"] as Vector3).x, (sd_i["pos"] as Vector3).z)
				var is_next := (si == active_sw_stop_idx)
				if is_next:
					var pulse_r := 15.0 + sin(_pulse_time * 6.0) * 3.0
					map_canvas.draw_arc(s_pt, pulse_r, 0.0, TAU, 28, sw_col, 2.8, true)
				if font != null and (_meters_visible <= 2600.0 or is_next):
					map_canvas.draw_circle(s_pt, 7.5 if is_next else 6.0, Color(0.04, 0.07, 0.06, 0.92))
					map_canvas.draw_circle(s_pt, 5.5 if is_next else 4.2, sw_col)
					map_canvas.draw_string(font, Vector2(s_pt.x - 8.0, s_pt.y + 3.5), str(si + 1), HORIZONTAL_ALIGNMENT_CENTER, 16.0, 9, Color(0.03, 0.06, 0.05))
			if active_sw_stop_idx >= sw_stops.size():
				var sret_pt := _world_to_canvas(sret_p.x, sret_p.z)
				var spulse_end := 15.0 + sin(_pulse_time * 6.0) * 3.0
				map_canvas.draw_arc(sret_pt, spulse_end, 0.0, TAU, 28, sw_col, 2.8, true)
				map_canvas.draw_circle(sret_pt, 7.5, Color(0.04, 0.07, 0.06, 0.92))
				map_canvas.draw_circle(sret_pt, 5.5, sw_col)
				if font != null:
					map_canvas.draw_string(font, sret_pt + Vector2(10.0, 4.0), "AKHIR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, sw_col)

	var player_pt := _world_to_canvas(_player_pos.x, _player_pos.z)

	# Rute GPS Pilihan Pemain (Cyan Terang)
	if _gps_active:
		var g_pt := _world_to_canvas(_gps_target.x, _gps_target.z)
		map_canvas.draw_line(player_pt, g_pt, Color(0.04, 0.24, 0.34, 0.65), 6.0, true)
		map_canvas.draw_line(player_pt, g_pt, Color(0.18, 0.88, 0.98, 0.95), 3.0, true)
		var ring_r := 14.0 + sin(_pulse_time * 5.0) * 3.0
		map_canvas.draw_arc(g_pt, ring_r, 0.0, TAU, 28, Color(0.18, 0.88, 0.98, 0.95), 2.5, true)

	# Rute Misi Roleplay Aktif (Hijau Zamrud)
	if _mission_active:
		var m_pt := _world_to_canvas(_mission_target.x, _mission_target.z)
		map_canvas.draw_line(player_pt, m_pt, Color(0.08, 0.90, 0.54, 0.90), 2.8, true)
		map_canvas.draw_circle(m_pt, 9.0, Color(0.04, 0.14, 0.10, 0.9))
		map_canvas.draw_circle(m_pt, 6.5, Color(0.08, 0.90, 0.54, 1.0))
		if font != null:
			map_canvas.draw_string(font, m_pt + Vector2(10.0, 4.0), "MISI", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.24, 0.96, 0.64))

	# Titik Lokasi (POI): RS, Polres, Bank, Terminal Bus, Halte, Pekerjaan, Komersial
	var show_labels := _meters_visible <= 1600.0
	for poi: Dictionary in NusantaraMapData.POIS:
		var pid := str(poi["id"])
		var tag_txt := str(poi["tag"])
		var is_halte := pid.begins_with("halte_")
		var p3: Vector3 = poi["pos"] as Vector3
		var mp := _world_to_canvas(p3.x, p3.z)
		if not Rect2(Vector2(-30, -30), map_canvas.size + Vector2(60, 60)).has_point(mp):
			continue
		var matches := NusantaraMapData.poi_matches_filter(poi, _active_filter)
		var is_sel := (pid == _selected_poi_id)
		var col: Color = poi["col"] as Color
		if not matches and not is_sel:
			col.a = 0.24 if is_halte else 0.28

		var r_badge := 12.0 if is_sel else ((10.5 if tag_txt.length() >= 2 else 9.5) if matches else 6.8)
		if is_halte and not is_sel and _active_filter != "bus":
			r_badge = 7.8 if matches else 5.5
		if is_sel:
			var sel_r := 15.5 + sin(_pulse_time * 5.5) * 2.5
			map_canvas.draw_arc(mp, sel_r, 0.0, TAU, 28, Color(0.98, 0.78, 0.22, 0.95), 2.5, true)

		map_canvas.draw_circle(mp, r_badge + 2.0, Color(0.04, 0.06, 0.09, 0.92 if matches else 0.45))
		map_canvas.draw_circle(mp, r_badge, col)
		if font != null:
			var tag_fsize := 10 if (tag_txt.length() >= 2 or not matches or (is_halte and not is_sel and _active_filter != "bus")) else 11
			var box_w := r_badge * 2.4
			map_canvas.draw_string(font, Vector2(mp.x - box_w * 0.5, mp.y + 4.0), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, tag_fsize, Color.WHITE)
			var allow_pill := is_sel or (show_labels and matches and (not is_halte or _meters_visible <= 1100.0 or _active_filter == "bus"))
			if allow_pill:
				var short_txt := str(poi["short"])
				var tw := maxf(54.0, float(short_txt.length()) * 7.0 + 10.0)
				var pill := Rect2(mp.x + r_badge + 4.0, mp.y - 9.0, tw, 18.0)
				map_canvas.draw_rect(pill, Color(0.05, 0.07, 0.11, 0.86), true)
				map_canvas.draw_rect(pill, col if is_sel else Color(0.28, 0.36, 0.48, 0.75), false, 1.0)
				map_canvas.draw_string(font, Vector2(pill.position.x + 5.0, pill.position.y + 13.0), short_txt, HORIZONTAL_ALIGNMENT_LEFT, tw - 6.0, 11, Color(0.96, 0.98, 1.0))

	# Pemain lain (Multiplayer)
	for rp: Vector3 in _remote_positions:
		var rmp := _world_to_canvas(rp.x, rp.z)
		if Rect2(Vector2.ZERO, map_canvas.size).has_point(rmp):
			map_canvas.draw_circle(rmp, 6.0, Color(0.20, 0.85, 1.0))
			if font != null:
				map_canvas.draw_string(font, rmp + Vector2(8.0, 4.0), "WARGA", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.90, 1.0))

	# Panah Pemain Utama + Label ANDA
	var fwd := Vector2(-sin(_player_yaw), -cos(_player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([
		player_pt + fwd * 12.0,
		player_pt - fwd * 7.0 + right * 7.5,
		player_pt - fwd * 3.5,
		player_pt - fwd * 7.0 - right * 7.5,
	])
	map_canvas.draw_colored_polygon(pts, Color(0.98, 0.74, 0.14))
	var closed_pts := pts.duplicate()
	closed_pts.append(pts[0])
	map_canvas.draw_polyline(closed_pts, Color(0.05, 0.07, 0.10), 2.0)
	if font != null:
		map_canvas.draw_string(font, player_pt + Vector2(-18.0, -14.0), "ANDA", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 11, Color(0.98, 0.84, 0.34))
		# Kompas Utara (U)
		map_canvas.draw_circle(Vector2(28.0, 28.0), 15.0, Color(0.05, 0.07, 0.11, 0.88))
		map_canvas.draw_arc(Vector2(28.0, 28.0), 15.0, 0.0, TAU, 24, Color(0.96, 0.62, 0.04, 0.85), 1.5)
		map_canvas.draw_string(font, Vector2(23.5, 33.0), "U", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.96, 0.62, 0.04))
