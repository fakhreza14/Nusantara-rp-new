class_name NusantaraSmartphoneUI
extends PanelContainer

## UI Handphone / Smartphone RP in-game yang muncul ketika pemain memilih
## item "HP Nusantara Smart" di Inventory. Menyediakan akses Kunci Mobil Pribadi,
## KTP & Statistik Warga, Bank, Pekerjaan, Garasi, Pesan, Telepon, GPS, & Panel Admin (Khusus Admin).

signal closed
signal open_bank_requested
signal open_jobs_requested
signal open_garage_requested
signal open_ktp_requested
signal open_ktp_card_requested
signal open_sim_card_requested
signal open_sim_desk_requested
signal open_admin_requested
signal gps_gun_shop_requested
signal emergency_call_requested(service: String)

var _clock_lbl: Label
var _cash_lbl: Label
var _body_box: VBoxContainer
var _app_page: String = "home"

func _init() -> void:
	name = "SmartphoneOverlay"
	visible = false
	custom_minimum_size = Vector2(320, 580)
	anchors_preset = Control.PRESET_CENTER_RIGHT
	anchor_left = 1.0
	anchor_top = 0.5
	anchor_right = 1.0
	anchor_bottom = 0.5
	offset_left = -356.0
	offset_top = -290.0
	offset_right = -36.0
	offset_bottom = 290.0

	var shell := StyleBoxFlat.new()
	shell.bg_color = Color(0.05, 0.07, 0.11, 0.98)
	shell.border_color = Color(0.32, 0.39, 0.50, 0.95)
	shell.set_border_width_all(4)
	shell.set_corner_radius_all(28)
	shell.content_margin_left = 14
	shell.content_margin_right = 14
	shell.content_margin_top = 12
	shell.content_margin_bottom = 14
	add_theme_stylebox_override("panel", shell)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	add_child(root_v)

	# Notch & status bar
	var notch := ColorRect.new()
	notch.color = Color(0.01, 0.01, 0.02, 1.0)
	notch.custom_minimum_size = Vector2(110, 12)
	notch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root_v.add_child(notch)

	var status_row := HBoxContainer.new()
	root_v.add_child(status_row)
	_clock_lbl = Label.new()
	_clock_lbl.text = "12:00 WIB"
	_clock_lbl.add_theme_font_size_override("font_size", 14)
	_clock_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	_clock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(_clock_lbl)

	var sig_lbl := Label.new()
	sig_lbl.text = "4G • 96%"
	sig_lbl.add_theme_font_size_override("font_size", 12)
	sig_lbl.add_theme_color_override("font_color", Color(0.28, 0.90, 0.62))
	status_row.add_child(sig_lbl)

	# Dynamic app body with scroll safety
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)
	TouchScrollHelper.attach(scroll, false)

	_body_box = VBoxContainer.new()
	_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_body_box)

	# Bottom home bar (Simpan HP)
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	root_v.add_child(nav_row)

	var btn_home := Button.new()
	btn_home.text = "BERANDA"
	btn_home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(btn_home, false)
	btn_home.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_render_page("home")
	)
	nav_row.add_child(btn_home)

	var btn_close := Button.new()
	btn_close.text = "SIMPAN HP"
	btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_button(btn_close, false, true)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_phone()
	)
	nav_row.add_child(btn_close)

	_render_page("home")

func open_phone(time_text: String = "12:00 WIB") -> void:
	_clock_lbl.text = time_text
	visible = true
	_render_page("home")

func close_phone() -> void:
	visible = false
	emit_signal("closed")

func update_clock(time_text: String) -> void:
	if _clock_lbl != null:
		_clock_lbl.text = time_text

func _clear_body() -> void:
	for c: Node in _body_box.get_children():
		c.queue_free()

func _make_app_btn(label: String, accent: Color, on_press: Callable, btn_h: float = 46.0) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, btn_h)
	b.add_theme_font_size_override("font_size", 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.28, 0.94)
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		on_press.call()
	)
	return b

func _make_card(title_txt: String, body_txt: String, title_col: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.11, 0.14, 0.20, 0.94)
	csb.set_corner_radius_all(10)
	csb.content_margin_left = 10
	csb.content_margin_right = 10
	csb.content_margin_top = 8
	csb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", csb)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	card.add_child(cv)
	var sender := Label.new()
	sender.text = title_txt
	sender.add_theme_font_size_override("font_size", 13)
	sender.add_theme_color_override("font_color", title_col)
	cv.add_child(sender)
	var body := Label.new()
	body.text = body_txt
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 12)
	body.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
	cv.add_child(body)
	return card

func _render_page(page: String) -> void:
	_app_page = page
	_clear_body()

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)

	if page == "home":
		title.text = "NUSANTARA SMARTPHONE"
		_body_box.add_child(title)

		_cash_lbl = Label.new()
		_cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cash_lbl.add_theme_font_size_override("font_size", 15)
		_cash_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
		var cash_val: int = GameManager.current_profile.cash if GameManager.current_profile != null else 500000
		_cash_lbl.text = "Tunai: " + GameManager.format_rupiah(cash_val)
		_body_box.add_child(_cash_lbl)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		_body_box.add_child(grid)

		var b_keys := _make_app_btn("KUNCI MOBIL", Color(0.96, 0.62, 0.12), func() -> void:
			_render_page("car_keys")
		)
		b_keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_keys)

		var b_ktp := _make_app_btn("KTP / STAT", Color(0.24, 0.84, 0.72), func() -> void:
			_render_page("ktp")
		)
		b_ktp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_ktp)

		var b_bank := _make_app_btn("BANK / ATM", Color(0.96, 0.72, 0.14), func() -> void:
			close_phone()
			emit_signal("open_bank_requested")
		)
		b_bank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_bank)

		var b_job := _make_app_btn("PEKERJAAN", Color(0.14, 0.84, 0.56), func() -> void:
			close_phone()
			emit_signal("open_jobs_requested")
		)
		b_job.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_job)

		var b_gar := _make_app_btn("GARASI", Color(0.32, 0.68, 0.98), func() -> void:
			close_phone()
			emit_signal("open_garage_requested")
		)
		b_gar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_gar)

		var b_msg := _make_app_btn("PESAN", Color(0.76, 0.48, 0.98), func() -> void:
			_render_page("messages")
		)
		b_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_msg)

		var b_call := _make_app_btn("TELEPON", Color(0.24, 0.84, 0.42), func() -> void:
			_render_page("contacts")
		)
		b_call.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_call)

		var b_gps := _make_app_btn("GPS GURUN", Color(0.94, 0.34, 0.24), func() -> void:
			close_phone()
			emit_signal("gps_gun_shop_requested")
		)
		b_gps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b_gps)

		if GameManager.is_admin_session():
			_body_box.add_child(_make_app_btn("★ ADMIN PANEL NUSANTARA", Color(0.96, 0.26, 0.32), func() -> void:
				close_phone()
				emit_signal("open_admin_requested")
			, 48.0))

		var note := Label.new()
		note.text = "Tip: Kunci/buka mobil pribadi lewat KUNCI MOBIL atau Tab Garasi."
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 11)
		note.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
		_body_box.add_child(note)

	elif page == "car_keys":
		title.text = "REMOTE KUNCI MOBIL"
		_body_box.add_child(title)
		if RoleplayManager.owned_vehicles.is_empty():
			_body_box.add_child(_make_card(
				"Belum Ada Kendaraan Pribadi",
				"Semua kendaraan kota terkunci. Beli kendaraan di Dealer (Tab Garasi) setelah membuat KTP di Balaikota Nusantara.",
				UIThemeHelper.COL_GOLD
			))
			_body_box.add_child(_make_app_btn("BUKA DEALER / GARASI", Color(0.32, 0.68, 0.98), func() -> void:
				close_phone()
				emit_signal("open_garage_requested")
			))
		else:
			for v_type: int in RoleplayManager.owned_vehicles:
				var v_name := RoleplayManager.get_vehicle_name(v_type)
				var plate := RoleplayManager.get_owned_vehicle_plate(v_type)
				var locked := RoleplayManager.is_owned_vehicle_locked(v_type)
				var status_txt := "TERKUNCI (Aman)" if locked else "TERBUKA (Siap Naik)"
				var status_col := Color(0.96, 0.42, 0.34) if locked else Color(0.24, 0.90, 0.56)
				_body_box.add_child(_make_card("%s [%s]" % [v_name, plate], "Status: " + status_txt, status_col))
				var captured_vt := v_type
				var btn_lbl := "BUKA KUNCI MOBIL" if locked else "KUNCI MOBIL"
				var btn_col := Color(0.16, 0.82, 0.52) if locked else Color(0.94, 0.32, 0.28)
				_body_box.add_child(_make_app_btn(btn_lbl, btn_col, func() -> void:
					RoleplayManager.toggle_owned_vehicle_lock(captured_vt)
					_render_page("car_keys")
				, 42.0))

	elif page == "ktp":
		title.text = "KTP & STATISTIK WARGA"
		_body_box.add_child(title)
		var p := GameManager.current_profile
		if p == null:
			_body_box.add_child(_make_card("Profil Tidak Aktif", "Silakan login terlebih dahulu.", UIThemeHelper.COL_DANGER))
		elif p.has_ktp:
			var ktp_info := "Nama: %s\nNIK: %s\nTTL: %s, %s\nAlamat: %s\nProfesi: %s\nLevel: %d" % [
				p.character_name,
				p.ktp_nik,
				p.ktp_birth_place,
				p.ktp_birth_date,
				p.ktp_address,
				p.job_title,
				p.level,
			]
			_body_box.add_child(_make_card("KARTU TANDA PENDUDUK (AKTIF)", ktp_info, UIThemeHelper.COL_EMERALD))
			var jobs_txt := "Polisi: %s\nPerawat: %s\nMekanik: %s" % [
				"DISETUJUI" if RoleplayManager.is_job_approved("police") else ("MENUNGGU ADMIN" if RoleplayManager.is_job_pending("police") else "Belum Diajukan"),
				"DISETUJUI" if RoleplayManager.is_job_approved("medical") else ("MENUNGGU ADMIN" if RoleplayManager.is_job_pending("medical") else "Belum Diajukan"),
				"DISETUJUI" if RoleplayManager.is_job_approved("mechanic") else ("MENUNGGU ADMIN" if RoleplayManager.is_job_pending("mechanic") else "Belum Diajukan"),
			]
			_body_box.add_child(_make_card("IZIN PEKERJAAN UTAMA", jobs_txt, UIThemeHelper.COL_GOLD))
		else:
			_body_box.add_child(_make_card(
				"BELUM MEMILIKI KTP",
				"Status: Warga Baru\nDatangi Balaikota Nusantara (Downtown Utara) untuk mendaftarkan KTP warga (Rp 25.000) agar bisa bekerja & membeli kendaraan.",
				Color(0.98, 0.62, 0.24)
			))
		if p != null and p.has_ktp:
			_body_box.add_child(_make_app_btn("LIHAT KARTU e-KTP", Color(0.18, 0.78, 0.96), func() -> void:
				close_phone()
				emit_signal("open_ktp_card_requested")
			, 42.0))
		if p != null and p.has_sim:
			var sim_txt := "No. SIM: %s\nGolongan: %s\nBerlaku s/d: %s\nPenerbit: %s" % [
				p.sim_number, p.sim_types, p.sim_expires_at, p.sim_issued_by
			]
			_body_box.add_child(_make_card("SIM AKTIF (KHUSUS POLISI)", sim_txt, UIThemeHelper.COL_GOLD))
			_body_box.add_child(_make_app_btn("LIHAT KARTU SIM", Color(0.96, 0.72, 0.16), func() -> void:
				close_phone()
				emit_signal("open_sim_card_requested")
			, 42.0))
		elif p != null and p.sim_pending:
			_body_box.add_child(_make_card("PENGAJUAN SIM DIPROSES", "Golongan: %s\nMenunggu penerbitan oleh Anggota Polisi di Polres." % p.sim_pending_types, Color(0.98, 0.72, 0.28)))
		_body_box.add_child(_make_app_btn("LOKET SIM (KANTOR POLISI)", Color(0.28, 0.62, 0.98), func() -> void:
			close_phone()
			emit_signal("open_sim_desk_requested")
		, 42.0))
		_body_box.add_child(_make_app_btn("BUKA STAT / KTP LENGKAP", Color(0.24, 0.72, 0.96), func() -> void:
			close_phone()
			emit_signal("open_ktp_requested")
		, 42.0))

	elif page == "messages":
		title.text = "PESAN MASUK"
		_body_box.add_child(title)
		var msgs: Array[Array] = [
			["Balaikota Nusantara", "Warga baru wajib mengurus KTP di Balaikota (Downtown Utara) sebelum melamar kerja atau membeli kendaraan dealer."],
			["Kontak Misterius", "Cari bunker beton beratap seng di sisi timur Kota Oasis (Gurun). Bawa uang tunai kalau mau beli Pistol 9mm & amunisi."],
			["Info Toko Kota", "Minimarket kini tersedia di setiap daerah! Jual Air Mineral, Nasi Padang, Jerigen BBM, Rokok (+Armor), & Toolkit Mekanik."],
		]
		for m: Array in msgs:
			_body_box.add_child(_make_card(str(m[0]), str(m[1]), UIThemeHelper.COL_GOLD))
		_body_box.add_child(_make_app_btn("PASANG GPS TOKO SENJATA GURUN", Color(0.94, 0.34, 0.24), func() -> void:
			close_phone()
			emit_signal("gps_gun_shop_requested")
		))

	elif page == "contacts":
		title.text = "KONTAK DARURAT"
		_body_box.add_child(title)
		_body_box.add_child(_make_app_btn("POLISI (110)", Color(0.28, 0.62, 0.98), func() -> void:
			emit_signal("emergency_call_requested", "Polisi (110)")
		))
		_body_box.add_child(_make_app_btn("AMBULANS RS (118)", Color(0.94, 0.30, 0.32), func() -> void:
			emit_signal("emergency_call_requested", "Ambulans RS (118)")
		))
		_body_box.add_child(_make_app_btn("MEKANIK KOTA", Color(0.96, 0.62, 0.16), func() -> void:
			emit_signal("emergency_call_requested", "Mekanik Kota")
		))
