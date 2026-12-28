extends CanvasLayer

## Notifikasi & Loading Bar Melingkar bergaya GTA V untuk Pembaruan Otomatis (OTA).
## Menempel di autoload UpdateManager sehingga tetap tampil dan berjalan mulus
## di Lobi, Loading, Gameplay, Berkendara, maupun saat berpindah scene.
##
## Posisi: kiri-tengah tepat di bawah Minimap/Jam (x=24, y=438 pada 1920x1080)
## sehingga tidak bertabrakan dengan joystick, tombol aksi, maupun panel chat.

const BADGE_SIZE := 94.0
const BADGE_POS := Vector2(24.0, 438.0)
const CARD_WIDTH := 406.0
const TOAST_DURATION_SEC := 4.8
const ERROR_HIDE_DELAY_SEC := 8.0

const COL_BG := Color(0.05, 0.07, 0.11, 0.90)
const COL_BG_CARD := Color(0.06, 0.08, 0.13, 0.94)
const COL_TRACK := Color(0.22, 0.28, 0.38, 0.72)
const COL_CYAN := Color(0.22, 0.78, 1.00, 1.0)
const COL_AMBER := Color(0.96, 0.66, 0.14, 1.0)
const COL_EMERALD := Color(0.09, 0.84, 0.56, 1.0)
const COL_RED := Color(0.95, 0.33, 0.35, 1.0)
const COL_TEXT := Color(0.95, 0.97, 1.00, 1.0)
const COL_MUTED := Color(0.68, 0.76, 0.86, 1.0)

var _root: Control
var _ring_btn: Control
var _ring_drawer: Control
var _toast_panel: PanelContainer
var _toast_accent: ColorRect
var _toast_title: Label
var _toast_sub: Label
var _card_panel: PanelContainer
var _card_title: Label
var _card_ver: Label
var _card_notes: Label
var _card_bar: ProgressBar
var _card_meta: Label
var _btn_primary: Button
var _btn_secondary: Button

var _expanded: bool = false
var _toast_timer: float = 0.0
var _error_hide_timer: float = 0.0
var _last_error_text: String = ""
var _shown_half_toast: bool = false
var _display_pct: float = 0.0
var _target_pct: float = 0.0
var _spin_angle: float = 0.0
var _pulse_time: float = 0.0
var _fade_alpha: float = 0.0

func _ready() -> void:
	layer = 120
	name = "UpdateBadgeHUD"
	_build_ui()
	_connect_signals()
	_sync_initial_state()

func _exit_tree() -> void:
	_disconnect_signals()

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "UpdateBadgeRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- Circular GTA V Update Ring Badge ---
	_ring_btn = Control.new()
	_ring_btn.name = "CircularBadge"
	_ring_btn.position = BADGE_POS
	_ring_btn.size = Vector2(BADGE_SIZE, BADGE_SIZE)
	_ring_btn.pivot_offset = Vector2(BADGE_SIZE * 0.5, BADGE_SIZE * 0.5)
	_ring_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_ring_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ring_btn.gui_input.connect(_on_badge_gui_input)
	_root.add_child(_ring_btn)

	_ring_drawer = _CircularProgressDrawer.new()
	_ring_drawer.name = "RingDrawer"
	_ring_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring_btn.add_child(_ring_drawer)

	# --- Compact GTA V Side Toast Pill ---
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "UpdateToast"
	_toast_panel.position = BADGE_POS + Vector2(BADGE_SIZE + 12.0, 12.0)
	_toast_panel.custom_minimum_size = Vector2(280.0, 70.0)
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_toast_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_toast_panel.visible = false
	_toast_panel.gui_input.connect(_on_badge_gui_input)
	var toast_sb := StyleBoxFlat.new()
	toast_sb.bg_color = COL_BG_CARD
	toast_sb.border_color = Color(0.28, 0.36, 0.48, 0.55)
	toast_sb.set_border_width_all(1)
	toast_sb.set_corner_radius_all(14)
	toast_sb.content_margin_left = 0
	toast_sb.content_margin_right = 16
	toast_sb.content_margin_top = 8
	toast_sb.content_margin_bottom = 8
	toast_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	toast_sb.shadow_size = 10
	_toast_panel.add_theme_stylebox_override("panel", toast_sb)
	_root.add_child(_toast_panel)

	var toast_hbox := HBoxContainer.new()
	toast_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_hbox.add_theme_constant_override("separation", 12)
	_toast_panel.add_child(toast_hbox)

	_toast_accent = ColorRect.new()
	_toast_accent.custom_minimum_size = Vector2(5.0, 0.0)
	_toast_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_accent.color = COL_CYAN
	toast_hbox.add_child(_toast_accent)

	var toast_vbox := VBoxContainer.new()
	toast_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_vbox.add_theme_constant_override("separation", 2)
	toast_hbox.add_child(toast_vbox)

	_toast_title = Label.new()
	_toast_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_title.add_theme_font_size_override("font_size", 16)
	_toast_title.add_theme_color_override("font_color", COL_TEXT)
	_toast_title.text = "UPDATE OTOMATIS"
	toast_vbox.add_child(_toast_title)

	_toast_sub = Label.new()
	_toast_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_sub.add_theme_font_size_override("font_size", 13)
	_toast_sub.add_theme_color_override("font_color", COL_MUTED)
	_toast_sub.text = "Mengunduh pembaruan..."
	toast_vbox.add_child(_toast_sub)

	# --- Expandable Detail Card ---
	_card_panel = PanelContainer.new()
	_card_panel.name = "UpdateDetailCard"
	_card_panel.position = BADGE_POS + Vector2(BADGE_SIZE + 14.0, -18.0)
	_card_panel.custom_minimum_size = Vector2(CARD_WIDTH, 0.0)
	_card_panel.size = Vector2(CARD_WIDTH, 220.0)
	_card_panel.visible = false
	_card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = COL_BG_CARD
	card_sb.border_color = Color(0.22, 0.78, 1.00, 0.45)
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(18)
	card_sb.content_margin_left = 18
	card_sb.content_margin_right = 18
	card_sb.content_margin_top = 16
	card_sb.content_margin_bottom = 16
	card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	card_sb.shadow_size = 18
	_card_panel.add_theme_stylebox_override("panel", card_sb)
	_root.add_child(_card_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	_card_panel.add_child(cv)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	cv.add_child(header)

	_card_title = Label.new()
	_card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_title.add_theme_font_size_override("font_size", 19)
	_card_title.add_theme_color_override("font_color", COL_TEXT)
	_card_title.text = "PEMBARUAN GAME"
	header.add_child(_card_title)

	_card_ver = Label.new()
	_card_ver.add_theme_font_size_override("font_size", 15)
	_card_ver.add_theme_color_override("font_color", COL_CYAN)
	_card_ver.text = "v-"
	header.add_child(_card_ver)

	_card_notes = Label.new()
	_card_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_notes.custom_minimum_size = Vector2(CARD_WIDTH - 36.0, 0.0)
	_card_notes.add_theme_font_size_override("font_size", 14)
	_card_notes.add_theme_color_override("font_color", COL_MUTED)
	_card_notes.text = "Mengunduh pembaruan di latar belakang..."
	cv.add_child(_card_notes)

	_card_bar = ProgressBar.new()
	_card_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_card_bar.show_percentage = false
	_card_bar.max_value = 100.0
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.14, 0.19, 0.27, 1.0)
	bar_bg.set_corner_radius_all(6)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = COL_CYAN
	bar_fill.set_corner_radius_all(6)
	_card_bar.add_theme_stylebox_override("background", bar_bg)
	_card_bar.add_theme_stylebox_override("fill", bar_fill)
	cv.add_child(_card_bar)

	_card_meta = Label.new()
	_card_meta.add_theme_font_size_override("font_size", 14)
	_card_meta.add_theme_color_override("font_color", COL_TEXT)
	_card_meta.text = "0%"
	cv.add_child(_card_meta)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	cv.add_child(btn_row)

	_btn_primary = Button.new()
	_btn_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_primary.custom_minimum_size = Vector2(0.0, 56.0)
	_btn_primary.add_theme_font_size_override("font_size", 15)
	_btn_primary.text = "MUAT ULANG"
	_btn_primary.pressed.connect(_on_primary_pressed)
	_style_button(_btn_primary, COL_EMERALD, Color(0.03, 0.12, 0.08, 1.0))
	btn_row.add_child(_btn_primary)

	_btn_secondary = Button.new()
	_btn_secondary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_secondary.custom_minimum_size = Vector2(0.0, 56.0)
	_btn_secondary.add_theme_font_size_override("font_size", 15)
	_btn_secondary.text = "SEMBUNYIKAN"
	_btn_secondary.pressed.connect(_on_secondary_pressed)
	_style_button(_btn_secondary, Color(0.18, 0.24, 0.34, 1.0), COL_TEXT)
	btn_row.add_child(_btn_secondary)

func _style_button(btn: Button, bg: Color, fg: Color) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = bg
	n.set_corner_radius_all(12)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = bg.lightened(0.12)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = bg.darkened(0.15)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)

func _connect_signals() -> void:
	if UpdateManager == null:
		return
	UpdateManager.update_state_changed.connect(_on_state_changed)
	UpdateManager.update_progress_changed.connect(_on_progress_changed)
	UpdateManager.background_download_started.connect(_on_bg_download_started)
	UpdateManager.update_ready_to_restart.connect(_on_ready_to_restart)
	UpdateManager.update_failed_bg.connect(_on_failed_bg)

func _disconnect_signals() -> void:
	if UpdateManager == null:
		return
	if UpdateManager.update_state_changed.is_connected(_on_state_changed):
		UpdateManager.update_state_changed.disconnect(_on_state_changed)
	if UpdateManager.update_progress_changed.is_connected(_on_progress_changed):
		UpdateManager.update_progress_changed.disconnect(_on_progress_changed)
	if UpdateManager.background_download_started.is_connected(_on_bg_download_started):
		UpdateManager.background_download_started.disconnect(_on_bg_download_started)
	if UpdateManager.update_ready_to_restart.is_connected(_on_ready_to_restart):
		UpdateManager.update_ready_to_restart.disconnect(_on_ready_to_restart)
	if UpdateManager.update_failed_bg.is_connected(_on_failed_bg):
		UpdateManager.update_failed_bg.disconnect(_on_failed_bg)

func _sync_initial_state() -> void:
	if UpdateManager == null:
		return
	_target_pct = UpdateManager.last_progress_pct
	_display_pct = _target_pct
	_refresh_card_content()

func _should_display() -> bool:
	if GameManager == null or UpdateManager == null:
		return false
	if GameManager.current_state == GameManager.GameState.BOOT:
		return false
	var st := UpdateManager.update_state
	if st == UpdateManager.UpdateState.DOWNLOADING:
		return true
	if st == UpdateManager.UpdateState.APPLYING:
		return true
	if st == UpdateManager.UpdateState.READY_TO_APPLY:
		return true
	if st == UpdateManager.UpdateState.CHECKING and not UpdateManager.is_last_check_silent():
		return true
	if _error_hide_timer > 0.0:
		return true
	return false

func _process(delta: float) -> void:
	_pulse_time += delta
	_spin_angle = fmod(_spin_angle + delta * 3.8, TAU)

	if _toast_timer > 0.0:
		_toast_timer -= delta
	if _error_hide_timer > 0.0:
		_error_hide_timer -= delta

	var want_show := _should_display()
	var target_alpha := 1.0 if want_show else 0.0
	_fade_alpha = move_toward(_fade_alpha, target_alpha, delta * 5.0)
	_root.visible = (_fade_alpha > 0.01)
	if not _root.visible:
		_expanded = false
		_card_panel.visible = false
		_toast_panel.visible = false
		return

	_root.modulate.a = _fade_alpha
	_display_pct = lerpf(_display_pct, _target_pct, clampf(delta * 8.0, 0.0, 1.0))

	# Gentle scale pop when ready to apply
	if UpdateManager.update_state == UpdateManager.UpdateState.READY_TO_APPLY:
		var pulse := 1.0 + sin(_pulse_time * 4.5) * 0.045
		_ring_btn.scale = Vector2(pulse, pulse)
	else:
		_ring_btn.scale = _ring_btn.scale.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))

	var mode := _get_visual_mode()
	var drawer := _ring_drawer as _CircularProgressDrawer
	drawer.mode = mode
	drawer.progress_01 = clampf(_display_pct / 100.0, 0.0, 1.0)
	drawer.spin_angle = _spin_angle
	drawer.pulse_time = _pulse_time
	drawer.has_total = UpdateManager.last_total_bytes > 0
	drawer.queue_redraw()

	_card_panel.visible = _expanded
	_toast_panel.visible = (not _expanded) and (_toast_timer > 0.0)
	if _expanded:
		_refresh_card_content()

func _get_visual_mode() -> String:
	var st := UpdateManager.update_state
	if st == UpdateManager.UpdateState.READY_TO_APPLY:
		return "ready"
	if st == UpdateManager.UpdateState.APPLYING:
		return "applying"
	if st == UpdateManager.UpdateState.DOWNLOADING:
		return "downloading"
	if st == UpdateManager.UpdateState.CHECKING:
		return "checking"
	if _error_hide_timer > 0.0:
		return "error"
	return "idle"

func _show_toast(title: String, sub: String, accent: Color, duration: float = TOAST_DURATION_SEC) -> void:
	_toast_title.text = title
	_toast_sub.text = sub
	_toast_accent.color = accent
	_toast_timer = duration

func _on_state_changed(state: int, _is_bg: bool) -> void:
	if state == UpdateManager.UpdateState.APPLYING:
		_target_pct = 99.0
		_show_toast("MEMASANG UPDATE", "Memverifikasi paket pembaruan...", COL_AMBER, 4.0)
	elif state == UpdateManager.UpdateState.DOWNLOADING:
		_error_hide_timer = 0.0
	_refresh_card_content()

func _on_bg_download_started(remote_ver: String, total_bytes: int) -> void:
	_error_hide_timer = 0.0
	_shown_half_toast = false
	_target_pct = 0.0
	_display_pct = 0.0
	var size_txt := (" • %s" % UpdateManager.format_bytes(total_bytes)) if total_bytes > 0 else ""
	_show_toast("UPDATE v%s TERSEDIA" % remote_ver, "Mengunduh otomatis di latar belakang%s" % size_txt, COL_CYAN, 5.2)
	_refresh_card_content()

func _on_progress_changed(progress_pct: float, _dl: int, _total: int) -> void:
	_target_pct = clampf(progress_pct, 0.0, 100.0)
	if not _shown_half_toast and _target_pct >= 50.0 and _target_pct < 99.0:
		_shown_half_toast = true
		_show_toast("UPDATE %d%%" % int(round(_target_pct)), "Lanjut bermain, unduhan tetap berjalan", COL_CYAN, 3.4)

func _on_ready_to_restart(new_version: String, _notes: String) -> void:
	_target_pct = 100.0
	_display_pct = 100.0
	_error_hide_timer = 0.0
	_show_toast("UPDATE v%s SIAP!" % new_version, "Ketuk ikon lingkaran untuk muat ulang", COL_EMERALD, 9.0)
	_refresh_card_content()

func _on_failed_bg(reason: String) -> void:
	_last_error_text = reason
	_error_hide_timer = ERROR_HIDE_DELAY_SEC
	_show_toast("UPDATE TERTUNDA", "Koneksi terputus • akan dicoba lagi", COL_RED, 4.5)
	_refresh_card_content()

func _refresh_card_content() -> void:
	var mode := _get_visual_mode()
	var ver_str := UpdateManager.remote_version if not UpdateManager.remote_version.is_empty() else UpdateManager.current_version
	_card_ver.text = "v%s" % ver_str

	var fill_sb := _card_bar.get_theme_stylebox("fill") as StyleBoxFlat
	var card_sb := _card_panel.get_theme_stylebox("panel") as StyleBoxFlat

	if mode == "ready":
		_card_title.text = "PEMBARUAN SIAP"
		_card_notes.text = UpdateManager.last_notes if not UpdateManager.last_notes.is_empty() else "Paket pembaruan berhasil diunduh dan siap digunakan."
		_card_bar.value = 100.0
		_card_meta.text = "100% • Siap dimuat ulang"
		if fill_sb != null:
			fill_sb.bg_color = COL_EMERALD
		if card_sb != null:
			card_sb.border_color = Color(0.09, 0.84, 0.56, 0.65)
		_card_ver.add_theme_color_override("font_color", COL_EMERALD)
		_btn_primary.visible = true
		_btn_primary.text = "MUAT ULANG"
		_style_button(_btn_primary, COL_EMERALD, Color(0.03, 0.12, 0.08, 1.0))
		_btn_secondary.text = "NANTI"
	elif mode == "applying":
		_card_title.text = "MEMASANG UPDATE"
		_card_notes.text = "Memverifikasi dan menyimpan file pembaruan..."
		_card_bar.value = 99.0
		_card_meta.text = "99% • Mohon tunggu sebentar"
		if fill_sb != null:
			fill_sb.bg_color = COL_AMBER
		if card_sb != null:
			card_sb.border_color = Color(0.96, 0.66, 0.14, 0.55)
		_card_ver.add_theme_color_override("font_color", COL_AMBER)
		_btn_primary.visible = false
		_btn_secondary.text = "SEMBUNYIKAN"
	elif mode == "error":
		_card_title.text = "UNDUHAN TERTUNDA"
		_card_notes.text = "Gagal menyelesaikan unduhan (%s). Permainan tetap bisa dilanjutkan." % _last_error_text
		_card_bar.value = _display_pct
		_card_meta.text = "Menunggu koneksi stabil..."
		if fill_sb != null:
			fill_sb.bg_color = COL_RED
		if card_sb != null:
			card_sb.border_color = Color(0.95, 0.33, 0.35, 0.55)
		_card_ver.add_theme_color_override("font_color", COL_RED)
		_btn_primary.visible = true
		_btn_primary.text = "COBA LAGI"
		_style_button(_btn_primary, COL_CYAN, Color(0.03, 0.08, 0.14, 1.0))
		_btn_secondary.text = "TUTUP"
	else:
		_card_title.text = "MENGUNDUH UPDATE"
		_card_notes.text = UpdateManager.last_notes if not UpdateManager.last_notes.is_empty() else "Pembaruan diunduh otomatis saat Anda tetap bermain."
		_card_bar.value = _display_pct
		var dl_txt := UpdateManager.format_bytes(UpdateManager.last_downloaded_bytes)
		if UpdateManager.last_total_bytes > 0:
			var spd := ""
			if UpdateManager.download_speed_bps > 1024.0:
				spd = " • %s/d" % UpdateManager.format_bytes(int(UpdateManager.download_speed_bps))
			_card_meta.text = "%d%% • %s / %s%s" % [
				int(round(_target_pct)),
				dl_txt,
				UpdateManager.format_bytes(UpdateManager.last_total_bytes),
				spd,
			]
		else:
			_card_meta.text = "Mengunduh... %s" % dl_txt
		if fill_sb != null:
			fill_sb.bg_color = COL_CYAN
		if card_sb != null:
			card_sb.border_color = Color(0.22, 0.78, 1.00, 0.50)
		_card_ver.add_theme_color_override("font_color", COL_CYAN)
		_btn_primary.visible = false
		_btn_secondary.text = "SEMBUNYIKAN"

func _on_badge_gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tapped = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			tapped = true
	if tapped:
		_expanded = not _expanded
		if _expanded:
			_toast_timer = 0.0
			_refresh_card_content()
		accept_event_safe()

func accept_event_safe() -> void:
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()

func _on_primary_pressed() -> void:
	var mode := _get_visual_mode()
	if mode == "ready":
		_expanded = false
		UpdateManager.restart_to_apply()
	elif mode == "error":
		_error_hide_timer = 0.0
		_expanded = false
		UpdateManager.check_and_update(true)

func _on_secondary_pressed() -> void:
	_expanded = false
	if _get_visual_mode() == "error":
		_error_hide_timer = 0.0


class _CircularProgressDrawer extends Control:
	var mode: String = "downloading"
	var progress_01: float = 0.0
	var spin_angle: float = 0.0
	var pulse_time: float = 0.0
	var has_total: bool = true

	func _draw() -> void:
		var c := size * 0.5
		var outer_r := minf(size.x, size.y) * 0.5 - 3.0
		var ring_r := outer_r - 7.5
		var ring_w := 7.5

		# Soft drop shadow
		draw_circle(c + Vector2(0.0, 4.0), outer_r, Color(0.0, 0.0, 0.0, 0.42))
		# Dark frosted circular backdrop
		draw_circle(c, outer_r, COL_BG)
		# Crisp hairline rim
		draw_arc(c, outer_r - 0.5, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.14), 1.5, true)
		# Background ring track
		draw_arc(c, ring_r, 0.0, TAU, 64, COL_TRACK, ring_w, true)

		var start_a := -PI * 0.5
		var accent := COL_CYAN
		if mode == "ready":
			accent = COL_EMERALD
			var glow_a := 0.24 + 0.14 * sin(pulse_time * 4.5)
			draw_arc(c, ring_r, 0.0, TAU, 64, Color(COL_EMERALD.r, COL_EMERALD.g, COL_EMERALD.b, glow_a), ring_w + 6.0, true)
			draw_arc(c, ring_r, 0.0, TAU, 64, COL_EMERALD, ring_w, true)
			_draw_check_icon(c, outer_r * 0.34, COL_EMERALD)
			# Notification dot on top-right edge
			var dot_p := c + Vector2(outer_r * 0.72, -outer_r * 0.72)
			draw_circle(dot_p, 8.5, Color(0.05, 0.07, 0.11, 1.0))
			draw_circle(dot_p, 6.0, COL_AMBER)
		elif mode == "applying":
			accent = COL_AMBER
			draw_arc(c, ring_r, 0.0, TAU, 64, Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.35), ring_w + 4.0, true)
			draw_arc(c, ring_r, spin_angle, spin_angle + TAU * 0.65, 48, COL_AMBER, ring_w, true)
			_draw_center_text(c, "99%", COL_AMBER, 18)
		elif mode == "error":
			accent = COL_RED
			draw_arc(c, ring_r, start_a, start_a + TAU * maxf(0.18, progress_01), 48, COL_RED, ring_w, true)
			_draw_center_text(c, "!", COL_RED, 28)
		elif mode == "checking" or not has_total:
			accent = COL_CYAN
			# Classic GTA V indeterminate spinning arc
			draw_arc(c, ring_r, spin_angle, spin_angle + PI * 0.72, 40, COL_CYAN, ring_w, true)
			var head_p := c + Vector2(cos(spin_angle + PI * 0.72), sin(spin_angle + PI * 0.72)) * ring_r
			draw_circle(head_p, ring_w * 0.62, Color(0.75, 0.94, 1.0, 1.0))
			var bounce := sin(pulse_time * 5.0) * 2.5
			_draw_download_arrow(c + Vector2(0.0, bounce), 13.0, COL_CYAN)
		else:
			# Smooth clockwise GTA V progress arc transitioning cyan -> emerald
			accent = COL_CYAN.lerp(COL_EMERALD, progress_01)
			var sweep := TAU * maxf(0.015, progress_01)
			var end_a := start_a + sweep
			draw_arc(c, ring_r, start_a, end_a, maxi(12, int(sweep * 14.0)), Color(accent.r, accent.g, accent.b, 0.25), ring_w + 5.0, true)
			draw_arc(c, ring_r, start_a, end_a, maxi(12, int(sweep * 14.0)), accent, ring_w, true)
			# Glowing arc tip dot
			var tip := c + Vector2(cos(end_a), sin(end_a)) * ring_r
			draw_circle(tip, ring_w * 0.64, Color(0.88, 0.98, 1.0, 1.0))
			# Subtle animated download arrow above percentage
			var bounce2 := sin(pulse_time * 4.5) * 1.6
			_draw_download_arrow(c + Vector2(0.0, -15.0 + bounce2), 8.0, accent)
			var pct_str := "%d%%" % int(round(progress_01 * 100.0))
			_draw_center_text(c + Vector2(0.0, 10.0), pct_str, COL_TEXT, 19)

	func _draw_download_arrow(center: Vector2, r: float, col: Color) -> void:
		# Shaft
		draw_line(center + Vector2(0.0, -r), center + Vector2(0.0, r * 0.45), col, 3.0, true)
		# Arrow head
		var head := PackedVector2Array([
			center + Vector2(-r * 0.65, -r * 0.05),
			center + Vector2(0.0, r * 0.65),
			center + Vector2(r * 0.65, -r * 0.05),
		])
		draw_polyline(head, col, 3.0, true)
		# Bottom tray bar
		draw_line(center + Vector2(-r * 0.72, r * 0.92), center + Vector2(r * 0.72, r * 0.92), col, 2.6, true)

	func _draw_check_icon(center: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array([
			center + Vector2(-r * 0.85, r * 0.05),
			center + Vector2(-r * 0.18, r * 0.72),
			center + Vector2(r * 0.92, -r * 0.62),
		])
		draw_polyline(pts, col, 5.5, true)

	func _draw_center_text(center: Vector2, txt: String, col: Color, fsize: int) -> void:
		var font := ThemeDB.fallback_font
		if font == null:
			return
		var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var baseline := Vector2(center.x - sz.x * 0.5, center.y + sz.y * 0.28)
		draw_string(font, baseline, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
