class_name NusantaraRoleplayPanel
extends PanelContainer

## Panel Terpadu Roleplay:
## Tab 0: Pekerjaan (Utama butuh izin Admin + Side Job delay 3 menit)
## Tab 1: Bank / ATM
## Tab 2: Toko Item & Tas
## Tab 3: Garasi (Kunci/Buka mobil pribadi) & Rumah
## Tab 4: Multiplayer Client-Server
## Tab 5: Stat & KTP Warga (ditambah dinamis)
## Tab 6: Panel Admin Nusantara (khusus akun Admin, ditambah dinamis)

signal closed
signal item_used(item_id: String)
signal admin_command_requested(cmd: String, payload: Dictionary)
signal open_ktp_form_requested
signal view_ktp_card_requested
signal view_sim_card_requested
signal open_sim_desk_requested
signal view_shared_document_requested(entry: Dictionary)

@onready var btn_close: Button = $Margin/VBox/HeaderRow/BtnClose
@onready var balance_lbl: Label = $Margin/VBox/HeaderRow/BalanceLabel

@onready var tabs_row: HBoxContainer = $Margin/VBox/TabsRow
@onready var tab_jobs: Button = $Margin/VBox/TabsRow/BtnTabJobs
@onready var tab_bank: Button = $Margin/VBox/TabsRow/BtnTabBank
@onready var tab_shop: Button = $Margin/VBox/TabsRow/BtnTabShop
@onready var tab_assets: Button = $Margin/VBox/TabsRow/BtnTabAssets
@onready var tab_multi: Button = $Margin/VBox/TabsRow/BtnTabMulti

@onready var feedback_lbl: Label = $Margin/VBox/FeedbackLabel
@onready var content_box: VBoxContainer = $Margin/VBox/ScrollContainer/ContentList

var _tab_stat: Button = null
var _tab_admin: Button = null
var _active_tab: int = 0
var _ip_input: LineEdit = null
var _port_input: LineEdit = null
var _admin_pass_input: LineEdit = null
var _cooldown_tick: float = 0.0

func _ready() -> void:
	add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	UIThemeHelper.style_button(btn_close, false)
	TouchScrollHelper.attach($Margin/VBox/ScrollContainer as ScrollContainer, false)

	_build_extra_tabs()

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		emit_signal("closed")
	)

	tab_jobs.pressed.connect(func() -> void: _switch_tab(0))
	tab_bank.pressed.connect(func() -> void: _switch_tab(1))
	tab_shop.pressed.connect(func() -> void: _switch_tab(2))
	tab_assets.pressed.connect(func() -> void: _switch_tab(3))
	tab_multi.pressed.connect(func() -> void: _switch_tab(4))

	RoleplayManager.economy_updated.connect(_on_economy_updated)
	RoleplayManager.ktp_updated.connect(_on_ktp_updated)
	RoleplayManager.sim_updated.connect(_on_sim_updated)
	RoleplayManager.document_shared.connect(_on_document_shared)
	RoleplayManager.duty_changed.connect(_on_duty_changed)
	RoleplayManager.vehicle_lock_changed.connect(_on_vehicle_lock_changed)
	InventoryManager.inventory_changed.connect(_on_inventory_changed)
	NetworkManager.connection_state_changed.connect(_on_net_state_changed)
	GameManager.session_changed.connect(_on_session_changed)

func _build_extra_tabs() -> void:
	_tab_stat = Button.new()
	_tab_stat.name = "BtnTabStatKTP"
	_tab_stat.text = "STAT/KTP"
	_tab_stat.custom_minimum_size = Vector2(0, 44)
	_tab_stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_stat.pressed.connect(func() -> void: _switch_tab(5))
	tabs_row.add_child(_tab_stat)

	_tab_admin = Button.new()
	_tab_admin.name = "BtnTabAdmin"
	_tab_admin.text = "ADMIN"
	_tab_admin.custom_minimum_size = Vector2(0, 44)
	_tab_admin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_admin.visible = GameManager.is_admin_session()
	_tab_admin.pressed.connect(func() -> void: _switch_tab(6))
	tabs_row.add_child(_tab_admin)

func _exit_tree() -> void:
	if RoleplayManager.economy_updated.is_connected(_on_economy_updated):
		RoleplayManager.economy_updated.disconnect(_on_economy_updated)
	if RoleplayManager.ktp_updated.is_connected(_on_ktp_updated):
		RoleplayManager.ktp_updated.disconnect(_on_ktp_updated)
	if RoleplayManager.sim_updated.is_connected(_on_sim_updated):
		RoleplayManager.sim_updated.disconnect(_on_sim_updated)
	if RoleplayManager.document_shared.is_connected(_on_document_shared):
		RoleplayManager.document_shared.disconnect(_on_document_shared)
	if RoleplayManager.duty_changed.is_connected(_on_duty_changed):
		RoleplayManager.duty_changed.disconnect(_on_duty_changed)
	if RoleplayManager.vehicle_lock_changed.is_connected(_on_vehicle_lock_changed):
		RoleplayManager.vehicle_lock_changed.disconnect(_on_vehicle_lock_changed)
	if InventoryManager.inventory_changed.is_connected(_on_inventory_changed):
		InventoryManager.inventory_changed.disconnect(_on_inventory_changed)
	if NetworkManager.connection_state_changed.is_connected(_on_net_state_changed):
		NetworkManager.connection_state_changed.disconnect(_on_net_state_changed)
	if GameManager.session_changed.is_connected(_on_session_changed):
		GameManager.session_changed.disconnect(_on_session_changed)

func _process(delta: float) -> void:
	if not visible:
		return
	if _active_tab == 0 or _active_tab == 5:
		_cooldown_tick += delta
		if _cooldown_tick >= 1.0:
			_cooldown_tick = 0.0
			var has_active_cd := false
			for jid: String in RoleplayManager.SIDE_JOB_IDS:
				if RoleplayManager.get_side_job_cooldown_remaining(jid) > 0:
					has_active_cd = true
					break
			if has_active_cd:
				_rebuild_content()

func _on_session_changed(_ok: bool) -> void:
	if _tab_admin != null:
		_tab_admin.visible = GameManager.is_admin_session()
	if _active_tab == 6 and not GameManager.is_admin_session():
		_active_tab = 0
	if visible:
		_refresh_tabs()
		_rebuild_content()

func _on_economy_updated() -> void:
	_refresh_balance()

func _on_ktp_updated() -> void:
	_refresh_balance()
	if visible and (_active_tab == 0 or _active_tab == 5 or _active_tab == 6):
		_rebuild_content()

func _on_sim_updated() -> void:
	_refresh_balance()
	if visible and (_active_tab == 5 or _active_tab == 6):
		_rebuild_content()

func _on_document_shared(_doc_kind: String, _doc_data: Dictionary, _visibility: String, _sender_name: String) -> void:
	if visible and _active_tab == 5:
		_rebuild_content()

func _on_vehicle_lock_changed(_vt: int, _locked: bool) -> void:
	if visible and _active_tab == 3:
		_rebuild_content()

func _on_duty_changed(_jid: String, _on: bool, _uni: String) -> void:
	_refresh_balance()
	if visible and _active_tab == 0:
		_rebuild_content()

func _on_inventory_changed() -> void:
	if visible and _active_tab == 2:
		_rebuild_content()

func _on_net_state_changed(_ok: bool, _msg: String) -> void:
	if visible and _active_tab == 4:
		_rebuild_content()

func open_panel(initial_tab: int = 0) -> void:
	feedback_lbl.text = ""
	if initial_tab == 6 and not GameManager.is_admin_session():
		initial_tab = 0
	_active_tab = initial_tab
	if _tab_admin != null:
		_tab_admin.visible = GameManager.is_admin_session()
	_refresh_balance()
	_refresh_tabs()
	_rebuild_content()
	visible = true

func _switch_tab(idx: int) -> void:
	AudioManager.play_ui_click()
	if idx == 6 and not GameManager.is_admin_session():
		_set_feedback("Akses ditolak. Hanya akun Admin.", false)
		return
	_active_tab = idx
	feedback_lbl.text = ""
	_refresh_tabs()
	_rebuild_content()

func _refresh_tabs() -> void:
	UIThemeHelper.style_button(tab_jobs, _active_tab == 0)
	UIThemeHelper.style_button(tab_bank, _active_tab == 1)
	UIThemeHelper.style_button(tab_shop, _active_tab == 2)
	UIThemeHelper.style_button(tab_assets, _active_tab == 3)
	UIThemeHelper.style_button(tab_multi, _active_tab == 4)
	if _tab_stat != null:
		UIThemeHelper.style_button(_tab_stat, _active_tab == 5)
	if _tab_admin != null:
		_tab_admin.visible = GameManager.is_admin_session()
		UIThemeHelper.style_button(_tab_admin, _active_tab == 6, true)

func _refresh_balance() -> void:
	var p := GameManager.current_profile
	if p == null:
		balance_lbl.text = "Tunai: Rp 0 | Bank: Rp 0"
		return
	var ktp_tag := "KTP: AKTIF" if p.has_ktp else "KTP: BELUM ADA"
	var adm_tag := "  |  [ADMIN]" if GameManager.is_admin_session() else ""
	balance_lbl.text = "Tunai: %s  |  Bank: %s  |  %s  |  %s%s" % [
		GameManager.format_rupiah(p.cash),
		GameManager.format_rupiah(p.bank_balance),
		p.job_title,
		ktp_tag,
		adm_tag,
	]

func _set_feedback(msg: String, is_ok: bool) -> void:
	feedback_lbl.text = msg
	feedback_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD if is_ok else UIThemeHelper.COL_DANGER)

func _rebuild_content() -> void:
	for c: Node in content_box.get_children():
		c.queue_free()

	match _active_tab:
		0:
			_build_jobs_tab()
		1:
			_build_bank_tab()
		2:
			_build_shop_inventory_tab()
		3:
			_build_assets_tab()
		4:
			_build_multiplayer_tab()
		5:
			_build_stat_ktp_tab()
		6:
			_build_admin_tab()

func _add_section_header(text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", color)
	content_box.add_child(lbl)

func _add_card_row(title: String, subtitle: String, btn_text: String, btn_primary: bool, on_press: Callable, btn_disabled: bool = false) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CARD, UIThemeHelper.COL_BORDER, 14, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_PRIMARY)
	col.add_child(t)

	var sub := Label.new()
	sub.text = subtitle
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(sub)

	var b := Button.new()
	b.text = btn_text
	b.custom_minimum_size = Vector2(185, 50)
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = btn_disabled
	UIThemeHelper.style_button(b, btn_primary and not btn_disabled)
	b.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		on_press.call()
	)
	row.add_child(b)
	content_box.add_child(card)

func _add_dual_card_row(title: String, subtitle: String, btn1_text: String, btn1_primary: bool, on_press1: Callable, btn2_text: String, btn2_primary: bool, on_press2: Callable) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_CARD, UIThemeHelper.COL_BORDER, 14, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_PRIMARY)
	col.add_child(t)

	var sub := Label.new()
	sub.text = subtitle
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(sub)

	var b1 := Button.new()
	b1.text = btn1_text
	b1.custom_minimum_size = Vector2(138, 50)
	b1.add_theme_font_size_override("font_size", 14)
	UIThemeHelper.style_button(b1, btn1_primary)
	b1.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		on_press1.call()
	)
	row.add_child(b1)

	var b2 := Button.new()
	b2.text = btn2_text
	b2.custom_minimum_size = Vector2(138, 50)
	b2.add_theme_font_size_override("font_size", 14)
	UIThemeHelper.style_button(b2, btn2_primary)
	b2.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		on_press2.call()
	)
	row.add_child(b2)
	content_box.add_child(card)

# ===================== TAB 0: PEKERJAAN (MAIN & SIDE JOBS) =====================

func _build_jobs_tab() -> void:
	if not RoleplayManager.has_ktp():
		_add_card_row(
			"WAJIB KTP BALAIKOTA NUSANTARA",
			"Warga baru belum bisa melamar pekerjaan utama atau mengambil side job sebelum membuat KTP di Balaikota Nusantara (Downtown Utara).",
			"LIHAT STAT / KTP",
			true,
			func() -> void: _switch_tab(5)
		)

	if RoleplayManager.is_on_duty and not RoleplayManager.active_job_id.is_empty():
		var job_title := RoleplayManager.get_active_job_title()
		_add_card_row(
			"Status Dinas Aktif: " + job_title + " [ON DUTY]",
			"Aturan Kota: 1 karakter hanya boleh aktif pada 1 pekerjaan. Klik Off Duty untuk kembali memakai pakaian awal & melepas jabatan.",
			"OFF DUTY",
			false,
			func() -> void:
				RoleplayManager.off_duty()
				_set_feedback("Anda telah Off Duty dan kembali ke pakaian sipil awal.", true)
				_rebuild_content()
		)

	if RoleplayManager.is_on_duty and RoleplayManager.active_job_id == "police":
		_add_card_row(
			"Tugas Polisi 1: Patroli Keamanan Kota (Rp 95.000)",
			"Patroli rute distrik Downtown hingga Coastal dengan mobil dinas Polres.",
			"PATROLI",
			true,
			func() -> void:
				var r := RoleplayManager.start_police_task("patrol")
				_set_feedback("Misi Patroli Polisi aktif!" if bool(r["ok"]) else str(r["error"]), bool(r["ok"]))
				_rebuild_content()
		)
		_add_card_row(
			"Tugas Polisi 2: Razia & Tilang Pelanggar (Rp 125.000)",
			"Datangi kendaraan pelanggar berlampu hazard di jalan & terbitkan surat tilang.",
			"RAZIA TILANG",
			true,
			func() -> void:
				var r := RoleplayManager.start_police_task("ticket")
				_set_feedback("Target pelanggar lalin ditandai di peta!" if bool(r["ok"]) else str(r["error"]), bool(r["ok"]))
				_rebuild_content()
		)
		_add_card_row(
			"Tugas Polisi 3: Kejar & Tangkap Kriminal (Rp 165.000)",
			"Kejar dan tangkap tersangka kriminal di zona laporan kejahatan kota.",
			"KEJAR BURONAN",
			true,
			func() -> void:
				var r := RoleplayManager.start_police_task("arrest")
				_set_feedback("Pelaku kriminal terlacak! Segera kejar & tangkap!" if bool(r["ok"]) else str(r["error"]), bool(r["ok"]))
				_rebuild_content()
		)

	if not RoleplayManager.active_mission.is_empty():
		_add_card_row(
			"Misi Aktif: " + str(RoleplayManager.active_mission["title"]),
			"Hadiah: %s — Ikuti penanda arah di peta kota!" % GameManager.format_rupiah(int(RoleplayManager.active_mission["reward"])),
			"BATALKAN",
			false,
			func() -> void:
				RoleplayManager.active_mission.clear()
				RoleplayManager.emit_signal("mission_updated", false, "", Vector3.ZERO, 0)
				_rebuild_content()
		)

	_add_section_header("PEKERJAAN UTAMA (WAJIB PERSETUJUAN ADMIN)", UIThemeHelper.COL_GOLD)
	for job: Dictionary in RoleplayManager.JOBS:
		if str(job.get("category", "")) != "main":
			continue
		var j_id := str(job["id"])
		var reward_str: String = GameManager.format_rupiah(int(job["reward"]))
		var approved := RoleplayManager.is_job_approved(j_id)
		var pending := RoleplayManager.is_job_pending(j_id)
		var locked_by_other := RoleplayManager.is_on_duty and not RoleplayManager.active_job_id.is_empty() and RoleplayManager.active_job_id != j_id
		var is_this_active := RoleplayManager.is_on_duty and RoleplayManager.active_job_id == j_id
		if not approved:
			var status_txt := "Status: Menunggu Persetujuan Admin." if pending else "Status: Belum diizinkan Admin. Ajukan lamaran agar Admin menyetujui."
			var btn_lbl := "MENUNGGU ADMIN" if pending else "AJUKAN LAMARAN"
			_add_card_row(
				"%s (Gaji %s)" % [str(job["title"]), reward_str],
				str(job["desc"]) + "\n" + status_txt,
				btn_lbl,
				not pending and RoleplayManager.has_ktp(),
				func() -> void:
					var res := RoleplayManager.apply_for_main_job(j_id)
					var ok := bool(res["ok"])
					_set_feedback("Pengajuan %s terkirim! Login sebagai Admin untuk menyetujui." % str(job["title"]) if ok else str(res["error"]), ok)
					_rebuild_content(),
				pending or not RoleplayManager.has_ktp()
			)
		else:
			var btn_lbl := "TERKUNCI (1 JOB)" if locked_by_other else ("AMBIL MISI" if is_this_active else "ON DUTY & MISI")
			_add_card_row(
				"%s [DISETUJUI] (Gaji %s)" % [str(job["title"]), reward_str],
				str(job["desc"]),
				btn_lbl,
				not locked_by_other,
				func() -> void:
					var res := RoleplayManager.start_job(j_id)
					var ok := bool(res["ok"])
					_set_feedback("Dinas %s dimulai! Menuju titik tujuan..." % str(job["title"]) if ok else str(res["error"]), ok)
					_rebuild_content(),
				locked_by_other
			)

	_add_section_header("SIDE JOB HARIAN (JEDA 3 MENIT SETELAH SELESAI)", UIThemeHelper.COL_EMERALD)
	for job: Dictionary in RoleplayManager.JOBS:
		if str(job.get("category", "")) != "side":
			continue
		var j_id := str(job["id"])
		var reward_str: String = GameManager.format_rupiah(int(job["reward"]))
		var cd_left := RoleplayManager.get_side_job_cooldown_remaining(j_id)
		var locked_by_other := RoleplayManager.is_on_duty and not RoleplayManager.active_job_id.is_empty() and RoleplayManager.active_job_id != j_id
		var disabled := (cd_left > 0) or locked_by_other or (not RoleplayManager.has_ktp())
		var btn_lbl := "MULAI SIDE JOB"
		if not RoleplayManager.has_ktp():
			btn_lbl = "BUTUH KTP"
		elif cd_left > 0:
			btn_lbl = "JEDA " + RoleplayManager.format_cooldown(cd_left)
		elif locked_by_other:
			btn_lbl = "TERKUNCI (1 JOB)"
		elif RoleplayManager.is_on_duty and RoleplayManager.active_job_id == j_id:
			btn_lbl = "LANJUT MISI"
		var sub_txt := str(job["desc"])
		if cd_left > 0:
			sub_txt += "\nCooldown aktif: tunggu %s sebelum mengambil pekerjaan ini lagi." % RoleplayManager.format_cooldown(cd_left)
		_add_card_row(
			"%s (Upah %s)" % [str(job["title"]), reward_str],
			sub_txt,
			btn_lbl,
			not disabled,
			func() -> void:
				var res := RoleplayManager.start_job(j_id)
				var ok := bool(res["ok"])
				var ok_msg := "Side Job %s dimulai! Ikuti titik GPS hijau." % str(job["title"])
				if j_id == "bus":
					ok_msg = "Penugasan Bus aktif! Ambil unit di Parkiran Halte Terminal Bus Utama (Utara)."
				elif j_id == "sweeper":
					ok_msg = "Penugasan Sweeper aktif! Ambil unit di Parkiran Depo Sweeper Utama (Utara)."
				_set_feedback(ok_msg if ok else str(res["error"]), ok)
				_rebuild_content(),
			disabled
		)

# ===================== TAB 1: BANK =====================

func _build_bank_tab() -> void:
	for amt: int in [50000, 200000, 500000]:
		var captured: int = amt
		var fmt := GameManager.format_rupiah(captured)
		_add_card_row(
			"Setor Tunai ke Bank (%s)" % fmt,
			"Simpan uang tunai Anda dengan aman di Rekening Bank Nusantara.",
			"SETOR",
			true,
			func() -> void:
				var res := RoleplayManager.deposit_to_bank(captured)
				var ok := bool(res["ok"])
				_set_feedback("Berhasil setor %s." % fmt if ok else str(res["error"]), ok)
		)
		_add_card_row(
			"Tarik Tunai dari Bank (%s)" % fmt,
			"Ambil uang tunai untuk belanja atau transaksi langsung.",
			"TARIK",
			false,
			func() -> void:
				var res := RoleplayManager.withdraw_from_bank(captured)
				var ok := bool(res["ok"])
				_set_feedback("Berhasil tarik %s." % fmt if ok else str(res["error"]), ok)
		)

# ===================== TAB 2: TOKO & TAS =====================

func _build_shop_inventory_tab() -> void:
	_add_section_header("TOKO ITEM NUSANTARA (TERSEDIA DI SEMUA DAERAH)", UIThemeHelper.COL_EMERALD)
	for item: Dictionary in InventoryManager.SHOP_ITEMS:
		var item_id := str(item["id"])
		var owned_qty := InventoryManager.get_item_qty(item_id)
		var price_str: String = GameManager.format_rupiah(int(item["price"]))
		_add_card_row(
			"%s — %s (Dimiliki: %d)" % [str(item["name"]), price_str, owned_qty],
			str(item["desc"]),
			"BELI 1",
			true,
			func() -> void:
				var res := RoleplayManager.buy_shop_item(item_id)
				var ok := bool(res["ok"])
				_set_feedback("Membeli %s." % str(item["name"]) if ok else str(res["error"]), ok)
				_rebuild_content()
		)
		if owned_qty > 0:
			_add_card_row(
				"Gunakan %s (Sisa: %d)" % [str(item["name"]), owned_qty],
				"Pakai item langsung dari Tas Inventori Anda.",
				"PAKAI",
				false,
				func() -> void:
					emit_signal("item_used", item_id)
					if item_id != "toolkit" and item_id != "jerrycan":
						if InventoryManager.consume_item(item_id):
							_set_feedback("Menggunakan %s." % str(item["name"]), true)
					_rebuild_content()
			)

# ===================== TAB 3: GARASI (KUNCI/BUKA) & RUMAH =====================

func _build_assets_tab() -> void:
	_add_section_header("GARASI PRIBADI & DEALER (KUNCI / BUKA MOBIL)", UIThemeHelper.COL_GOLD)
	if not RoleplayManager.has_ktp():
		_add_card_row(
			"Syarat Pembelian Kendaraan",
			"Warga baru wajib membuat KTP di Balaikota Nusantara sebelum membeli kendaraan di Dealer.",
			"BUKA STAT / KTP",
			true,
			func() -> void: _switch_tab(5)
		)
	for v: Dictionary in RoleplayManager.VEHICLE_CATALOG:
		var v_type := int(v["type"])
		var owned := RoleplayManager.owned_vehicles.has(v_type)
		if owned:
			var plate := RoleplayManager.get_owned_vehicle_plate(v_type)
			var is_locked := RoleplayManager.is_owned_vehicle_locked(v_type)
			var in_ins := RoleplayManager.is_vehicle_in_insurance(v_type)
			var claims_used := RoleplayManager.get_insurance_claims_used(v_type)
			if in_ins:
				var dep_name := RoleplayManager.get_insurance_depot_name(RoleplayManager.get_vehicle_insurance_depot(v_type))
				var rsn := RoleplayManager.get_vehicle_insurance_reason(v_type)
				var fee_txt := GameManager.format_rupiah(RoleplayManager.get_insurance_fee(v_type))
				_add_card_row(
					"%s [%s] [DI ASURANSI %d/%d]" % [str(v["name"]), plate, claims_used, RoleplayManager.MAX_INSURANCE_CLAIMS],
					"Penyebab: %s • Datangi %s untuk klaim (Biaya %s)." % [rsn.capitalize(), dep_name, fee_txt],
					"DI ASURANSI",
					false,
					func() -> void:
						_set_feedback("Kendaraan sedang di %s! Datangi kantor asuransi di Kota Hutan / Kota Gurun." % dep_name, false),
					true
				)
			elif RoleplayManager.is_vehicle_in_garkot(v_type):
				var gk_name := RoleplayManager.get_garkot_name(RoleplayManager.get_vehicle_garkot_depot(v_type))
				var gk_hp := roundi(RoleplayManager.get_vehicle_garkot_hp(v_type))
				var gk_fuel := roundi(RoleplayManager.get_vehicle_garkot_fuel(v_type))
				_add_card_row(
					"%s [%s] [DI GARKOT]" % [str(v["name"]), plate],
					"Tersimpan di %s • HP %d%% • BBM %d%% • Klaim Asuransi: %d/%d" % [gk_name, gk_hp, gk_fuel, claims_used, RoleplayManager.MAX_INSURANCE_CLAIMS],
					"DI GARKOT",
					false,
					func() -> void:
						_set_feedback("Kendaraan tersimpan di %s! Datangi Garkot lalu tekan Klakson [H] untuk mengambil." % gk_name, false),
					true
				)
			else:
				var status_txt := "TERKUNCI — hanya bisa dibuka dari menu ini / Smartphone." if is_locked else "TERBUKA — siap dikendarai."
				_add_dual_card_row(
					"%s [%s] [MILIK ANDA]" % [str(v["name"]), plate],
					"Status: %s  •  Klaim Asuransi: %d/%d" % [status_txt, claims_used, RoleplayManager.MAX_INSURANCE_CLAIMS],
					"BUKA KUNCI" if is_locked else "KUNCI MOBIL",
					is_locked,
					func() -> void:
						var lres := RoleplayManager.toggle_owned_vehicle_lock(v_type)
						if bool(lres.get("ok", false)):
							var now_locked := bool(lres.get("locked", not is_locked))
							_set_feedback("%s sekarang %s." % [str(v["name"]), "TERKUNCI" if now_locked else "TERBUKA"], true)
						else:
							_set_feedback(str(lres.get("error", "Gagal mengubah kunci kendaraan.")), false)
						_rebuild_content(),
					"PANGGIL",
					true,
					func() -> void:
						var res := RoleplayManager.buy_or_spawn_vehicle(v_type)
						var ok := bool(res["ok"])
						_set_feedback("Kendaraan dikirim ke dekat Anda!" if ok else str(res["error"]), ok)
						if ok:
							visible = false
							emit_signal("closed")
				)
		else:
			var exp_note := "  [Asuransi Lama 3/3 Hangus — Beli Ulang]" if RoleplayManager.is_vehicle_insurance_expired(v_type) else ""
			_add_card_row(
				"%s — %s%s" % [str(v["name"]), GameManager.format_rupiah(int(v["price"])), exp_note],
				"Beli kendaraan permanen ke garasi pribadi (otomatis mendapat plat, kunci, & asuransi 3x klaim).",
				"BELI & NAIK",
				false,
				func() -> void:
					var res := RoleplayManager.buy_or_spawn_vehicle(v_type)
					var ok := bool(res["ok"])
					_set_feedback("Pembelian berhasil! Kendaraan dikirim." if ok else str(res["error"]), ok)
					if ok:
						visible = false
						emit_signal("closed"),
				not RoleplayManager.has_ktp()
			)

	_add_section_header("PROPERTI & RUMAH", UIThemeHelper.COL_EMERALD)
	for h: Dictionary in RoleplayManager.HOUSE_CATALOG:
		var h_id := str(h["id"])
		var owned := RoleplayManager.owned_houses.has(h_id)
		_add_card_row(
			str(h["name"]) + (" [DIMILIKI]" if owned else " — " + GameManager.format_rupiah(int(h["price"]))),
			"Properti pribadi dengan akses garasi di distrik terkait.",
			"SUDAH MILIK" if owned else "BELI RUMAH",
			not owned,
			func() -> void:
				var res := RoleplayManager.buy_house(h_id)
				var ok := bool(res["ok"])
				_set_feedback("Selamat! Properti %s kini milik Anda." % str(h["name"]) if ok else str(res["error"]), ok)
				_rebuild_content()
		)

# ===================== TAB 4: MULTIPLAYER =====================

func _build_multiplayer_tab() -> void:
	var status_lbl := Label.new()
	status_lbl.text = "Status Jaringan: " + NetworkManager.status_message + (" (%d pemain lain)" % NetworkManager.remote_players.size())
	status_lbl.add_theme_font_size_override("font_size", 18)
	status_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD if NetworkManager.is_online() else UIThemeHelper.COL_GOLD)
	content_box.add_child(status_lbl)

	var ip_row := HBoxContainer.new()
	ip_row.add_theme_constant_override("separation", 10)
	_ip_input = LineEdit.new()
	_ip_input.text = "127.0.0.1"
	_ip_input.placeholder_text = "IP Server (Hotspot/Cloud)"
	_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_input(_ip_input)
	ip_row.add_child(_ip_input)

	_port_input = LineEdit.new()
	_port_input.text = str(NetworkManager.DEFAULT_PORT)
	_port_input.custom_minimum_size = Vector2(130, 54)
	UIThemeHelper.style_input(_port_input)
	ip_row.add_child(_port_input)
	content_box.add_child(ip_row)

	_add_card_row(
		"Host Server dari HP Android (Wi-Fi / Hotspot)",
		"Jadikan HP ini sebagai Host Server otoritatif agar HP teman di Wi-Fi/Hotspot yang sama bisa bergabung.",
		"HOST SERVER",
		true,
		func() -> void:
			var port := int(_port_input.text) if _port_input.text.is_valid_int() else NetworkManager.DEFAULT_PORT
			var res := NetworkManager.host_server(port)
			var ok := bool(res["ok"])
			_set_feedback("Server aktif di port %d!" % port if ok else str(res["error"]), ok)
			_rebuild_content()
	)
	_add_card_row(
		"Gabung ke Server (IP & Port)",
		"Hubungkan ke IP HP Host atau server Cloud VPS Anda.",
		"GABUNG",
		false,
		func() -> void:
			var port := int(_port_input.text) if _port_input.text.is_valid_int() else NetworkManager.DEFAULT_PORT
			var res := NetworkManager.join_server(_ip_input.text, port)
			var ok := bool(res["ok"])
			_set_feedback("Menghubungkan ke server..." if ok else str(res["error"]), ok)
	)
	if NetworkManager.is_online() or NetworkManager.peer != null:
		_add_card_row(
			"Putuskan Koneksi Room / IP",
			"Keluar dari sesi room IP ini (koneksi online tetap aktif).",
			"PUTUS ROOM",
			false,
			func() -> void:
				NetworkManager.disconnect_session(true)
				_set_feedback("Keluar dari room IP. Status tetap online.", true)
				_rebuild_content()
		)

# ===================== TAB 5: STATISTIK & KTP WARGA =====================

func _build_stat_ktp_tab() -> void:
	var p := GameManager.current_profile
	if p == null:
		_add_card_row("Profil Belum Aktif", "Silakan login terlebih dahulu.", "TUTUP", false, func() -> void: visible = false)
		return

	_add_section_header("IDENTITAS & KTP WARGA NUSANTARA", UIThemeHelper.COL_GOLD)
	if p.has_ktp:
		var ktp_desc := "NIK: %s\nNama Lengkap: %s\nTempat / Tgl Lahir: %s, %s\nAlamat Domisili: %s\nAkses Lihat: Semua warga kota" % [
			p.ktp_nik, p.character_name, p.ktp_birth_place, p.ktp_birth_date, p.ktp_address
		]
		_add_dual_card_row(
			"KTP RESMI AKTIF",
			ktp_desc,
			"LIHAT KTP",
			true,
			func() -> void:
				visible = false
				emit_signal("view_ktp_card_requested"),
			"TUNJUKKAN",
			false,
			func() -> void:
				var sr := RoleplayManager.share_ktp_to_all()
				_set_feedback("KTP ditunjukkan kepada seluruh warga kota!" if bool(sr["ok"]) else str(sr["error"]), bool(sr["ok"]))
		)
	else:
		_add_card_row(
			"BELUM MEMILIKI KTP (WARGA BARU)",
			"Datangi gedung Balaikota Nusantara di Downtown Utara (sisi timur HighwayNS) untuk mendaftarkan KTP resmi (Biaya Rp 25.000).",
			"BUKA FORM KTP",
			true,
			func() -> void:
				visible = false
				emit_signal("open_ktp_form_requested")
		)

	_add_section_header("SURAT IZIN MENGEMUDI (SIM) — KHUSUS ANGGOTA POLISI", UIThemeHelper.COL_EMERALD)
	if p.has_sim:
		var sim_desc := "No. SIM: %s  |  Golongan: %s\nPenerbit: %s\nMasa Berlaku: %s\nPrivasi: Hanya dapat dibagikan kepada Anggota Polisi." % [
			p.sim_number, p.sim_types, p.sim_issued_by, p.sim_expires_at
		]
		_add_dual_card_row(
			"SIM RESMI AKTIF",
			sim_desc,
			"LIHAT SIM",
			true,
			func() -> void:
				visible = false
				emit_signal("view_sim_card_requested"),
			"TUNJUKKAN POLISI",
			false,
			func() -> void:
				var sr := RoleplayManager.share_sim_to_police()
				_set_feedback("SIM diperlihatkan khusus kepada Anggota Polisi!" if bool(sr["ok"]) else str(sr["error"]), bool(sr["ok"]))
		)
	elif p.sim_pending:
		_add_card_row(
			"PENGAJUAN SIM SEDANG DIPROSES",
			"Golongan diajukan: %s. Menunggu penerbitan oleh Anggota Polisi di Kantor Polisi (Polres)." % p.sim_pending_types,
			"BUKA LOKET SIM",
			true,
			func() -> void:
				visible = false
				emit_signal("open_sim_desk_requested")
		)
	else:
		_add_card_row(
			"BELUM MEMILIKI SIM",
			"SIM hanya dapat diterbitkan oleh Anggota Polisi di Kantor Polisi (Polres Nusantara).",
			"LOKET SIM POLISI",
			RoleplayManager.is_police_officer() or p.has_ktp,
			func() -> void:
				visible = false
				emit_signal("open_sim_desk_requested")
		)

	var visible_docs := RoleplayManager.get_visible_shared_documents()
	if not visible_docs.is_empty():
		_add_section_header("DOKUMEN YANG DIBAGIKAN KE ANDA", UIThemeHelper.COL_GOLD)
		for entry: Dictionary in visible_docs:
			var kind := str(entry.get("doc_kind", "ktp"))
			var sender := str(entry.get("sender_name", "Warga"))
			var title_d := ("e-KTP — " + sender) if kind == "ktp" else ("SIM (Khusus Polisi) — " + sender)
			var sub_d := "Dibagikan ke Semua Warga" if kind == "ktp" else "Hanya terlihat oleh Anggota Polisi"
			var captured_entry := entry
			_add_card_row(title_d, sub_d, "BUKA KARTU", kind == "sim", func() -> void:
				visible = false
				emit_signal("view_shared_document_requested", captured_entry)
			)

	_add_section_header("STATISTIK KARAKTER", UIThemeHelper.COL_EMERALD)
	var stat_txt := "Username: %s  |  Level: %d\nDarah (HP): %d%%  |  Armor (Darah Putih): %d%%\nTunai: %s  |  Bank: %s\nKendaraan Pribadi: %d unit  |  Properti: %d unit" % [
		p.username,
		p.level,
		roundi(p.health),
		roundi(p.armor),
		GameManager.format_rupiah(p.cash),
		GameManager.format_rupiah(p.bank_balance),
		RoleplayManager.owned_vehicles.size(),
		RoleplayManager.owned_houses.size(),
	]
	_add_card_row("Ringkasan Warga", stat_txt, "OK", false, func() -> void: pass, true)

	_add_section_header("STATUS IZIN PEKERJAAN UTAMA", UIThemeHelper.COL_GOLD)
	for jid: String in RoleplayManager.MAIN_JOB_IDS:
		var label_j := "Polisi Patroli" if jid == "police" else ("Perawat Medis" if jid == "medical" else "Mekanik Kota")
		var st := "DISETUJUI ADMIN" if RoleplayManager.is_job_approved(jid) else ("MENUNGGU PERSETUJUAN" if RoleplayManager.is_job_pending(jid) else "BELUM DIIZINKAN")
		_add_card_row(label_j, "Status: " + st, st, RoleplayManager.is_job_approved(jid), func() -> void: pass, true)

	_add_section_header("COOLDOWN SIDE JOB", UIThemeHelper.COL_EMERALD)
	for s_id: String in RoleplayManager.SIDE_JOB_IDS:
		var label_s := "Sopir Bus Kota" if s_id == "bus" else ("Petugas Sweeper" if s_id == "sweeper" else "Pengangkut Sampah")
		var cd := RoleplayManager.get_side_job_cooldown_remaining(s_id)
		var st_s := "SIAP BEKERJA" if cd == 0 else ("JEDA " + RoleplayManager.format_cooldown(cd))
		_add_card_row(label_s, "Delay setelah selesai: 3 menit", st_s, cd == 0, func() -> void: pass, true)

# ===================== TAB 6: PANEL ADMIN NUSANTARA =====================

func _build_admin_tab() -> void:
	if not GameManager.is_admin_session():
		_add_card_row("AKSES DITOLAK", "Hanya akun Admin khusus yang memiliki kendali ini.", "TUTUP", false, func() -> void: _switch_tab(0))
		return

	_add_section_header("★ KENDALI PENUH ADMIN NUSANTARA", Color(1.0, 0.42, 0.36))

	# 1. Persetujuan Pekerjaan Utama
	_add_section_header("1. PERSETUJUAN JOB UTAMA (POLISI, PERAWAT, MEKANIK)", UIThemeHelper.COL_GOLD)
	for jid: String in RoleplayManager.MAIN_JOB_IDS:
		var j_name := "Polisi Patroli" if jid == "police" else ("Perawat Medis" if jid == "medical" else "Mekanik Kota")
		var approved := RoleplayManager.is_job_approved(jid)
		var pending := RoleplayManager.is_job_pending(jid)
		var st := "DISETUJUI" if approved else ("PENDING" if pending else "TERKUNCI")
		var captured_j := jid
		_add_dual_card_row(
			j_name + " [" + st + "]",
			"Setujui atau cabut izin pekerjaan utama ini.",
			"SETUJUI",
			not approved,
			func() -> void:
				var r := RoleplayManager.admin_approve_job(captured_j)
				_set_feedback("Izin %s disetujui!" % j_name if bool(r["ok"]) else str(r["error"]), bool(r["ok"]))
				_rebuild_content(),
			"CABUT",
			false,
			func() -> void:
				var r := RoleplayManager.admin_revoke_job(captured_j)
				_set_feedback("Izin %s dicabut." % j_name if bool(r["ok"]) else str(r["error"]), bool(r["ok"]))
				_rebuild_content()
		)

	# 2. KTP & Cooldown Side Job
	_add_section_header("2. KTP & COOLDOWN SIDE JOB", UIThemeHelper.COL_EMERALD)
	_add_dual_card_row(
		"Status KTP Aktif",
		"Berikan KTP instan atau reset status KTP untuk pengujian warga baru.",
		"BERI KTP",
		true,
		func() -> void:
			RoleplayManager.admin_grant_ktp()
			_set_feedback("KTP diberikan oleh Admin.", true)
			_rebuild_content(),
		"RESET KTP",
		false,
		func() -> void:
			RoleplayManager.admin_reset_ktp()
			_set_feedback("KTP direset ke Warga Baru.", true)
			_rebuild_content()
	)
	_add_card_row(
		"Reset Semua Cooldown Side Job",
		"Hapus jeda 3 menit untuk Bus, Sweeper, dan Pengangkut Sampah.",
		"RESET COOLDOWN",
		true,
		func() -> void:
			RoleplayManager.admin_reset_side_job_cooldowns()
			_set_feedback("Semua cooldown side job telah direset!", true)
			_rebuild_content()
	)

	# 3. Ekonomi / Uang
	_add_section_header("3. KENDALI KEUANGAN", UIThemeHelper.COL_GOLD)
	_add_dual_card_row(
		"Tambah Saldo Tunai & Bank",
		"Berikan uang instan untuk operasional kota & pengujian.",
		"+Rp 1.000.000",
		true,
		func() -> void:
			RoleplayManager.admin_adjust_money(1000000, 0)
			_set_feedback("Tunai +Rp 1.000.000 ditambahkan.", true),
		"BANK +Rp 5JT",
		true,
		func() -> void:
			RoleplayManager.admin_adjust_money(0, 5000000)
			_set_feedback("Bank +Rp 5.000.000 ditambahkan.", true)
	)
	_add_card_row(
		"Reset Uang ke Default",
		"Kembalikan tunai Rp 500.000 & Bank Rp 2.500.000.",
		"RESET UANG",
		false,
		func() -> void:
			RoleplayManager.admin_reset_money()
			_set_feedback("Saldo direset ke default.", true)
	)

	# 4. Kendaraan & Kondisi Karakter
	_add_section_header("4. KENDALI KENDARAAN & KARAKTER", UIThemeHelper.COL_EMERALD)
	_add_dual_card_row(
		"Kunci / Buka Semua Kendaraan Kota",
		"Kendalikan kunci seluruh kendaraan di dunia (termasuk mobil resmi & dealer).",
		"BUKA SEMUA",
		true,
		func() -> void:
			RoleplayManager.admin_set_all_vehicles_locked(false)
			_set_feedback("Semua kendaraan dibuka oleh Admin.", true),
		"KUNCI SEMUA",
		false,
		func() -> void:
			RoleplayManager.admin_set_all_vehicles_locked(true)
			_set_feedback("Semua kendaraan dikunci oleh Admin.", true)
	)
	_add_dual_card_row(
		"Pulihkan Karakter & Kendaraan Terdekat",
		"HP/Armor/O2 penuh atau perbaiki mesin & BBM kendaraan terdekat 100%.",
		"HEAL FULL",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "HEAL_FULL", {})
			_set_feedback("HP, Armor, & O2 dipulihkan 100%.", true),
		"FIX & BBM 100%",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "REPAIR_REFUEL_NEAREST", {})
			_set_feedback("Perintah perbaikan & isi BBM dikirim.", true)
	)

	# 5. Berikan Item Toko
	_add_section_header("5. BERI ITEM TOKO (GRATIS)", UIThemeHelper.COL_GOLD)
	_add_dual_card_row(
		"Paket Konsumsi & Medis",
		"Tambahkan x5 Air Mineral, Nasi Padang, Rokok (+Armor) atau x3 Jerigen & Toolkit.",
		"+PAKET KONSUMSI",
		true,
		func() -> void:
			InventoryManager.add_item("water", 5)
			InventoryManager.add_item("nasi_padang", 5)
			InventoryManager.add_item("cigarette", 5)
			_set_feedback("Paket Air, Nasi Padang, & Rokok (x5) ditambahkan!", true),
		"+ALAT & BBM",
		true,
		func() -> void:
			InventoryManager.add_item("jerrycan", 3)
			InventoryManager.add_item("toolkit", 3)
			_set_feedback("Jerigen Minyak & Toolkit (x3) ditambahkan!", true)
	)

	# 6. Cuaca & Waktu Kota
	_add_section_header("6. KENDALI CUACA & WAKTU", UIThemeHelper.COL_EMERALD)
	_add_dual_card_row(
		"Ubah Cuaca Kota",
		"Atur cuaca secara langsung tanpa menunggu siklus.",
		"CERAH",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "SET_WEATHER", {"weather": 0})
			_set_feedback("Cuaca diubah ke Cerah.", true),
		"HUJAN BADAI",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "SET_WEATHER", {"weather": 3})
			_set_feedback("Cuaca diubah ke Hujan Badai.", true)
	)
	_add_dual_card_row(
		"Cuaca Tambahan",
		"Berawan atau Kabut tebal di seluruh wilayah.",
		"BERAWAN",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "SET_WEATHER", {"weather": 1})
			_set_feedback("Cuaca diubah ke Berawan.", true),
		"KABUT",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "SET_WEATHER", {"weather": 4})
			_set_feedback("Cuaca diubah ke Kabut.", true)
	)
	_add_dual_card_row(
		"Atur Waktu (Pagi / Siang)",
		"Loncat cepat jam dunia ke Pagi (08:00) atau Siang (12:30).",
		"PAGI 08:00",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "SET_TIME", {"hour": 8.0})
			_set_feedback("Waktu diubah ke 08:00 WIB.", true),
		"SIANG 12:30",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "SET_TIME", {"hour": 12.5})
			_set_feedback("Waktu diubah ke 12:30 WIB.", true)
	)
	_add_dual_card_row(
		"Atur Waktu (Sore / Malam)",
		"Loncat cepat jam dunia ke Sore (17:30) atau Malam (22:00).",
		"SORE 17:30",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "SET_TIME", {"hour": 17.5})
			_set_feedback("Waktu diubah ke 17:30 WIB.", true),
		"MALAM 22:00",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "SET_TIME", {"hour": 22.0})
			_set_feedback("Waktu diubah ke 22:00 WIB.", true)
	)
	_add_dual_card_row(
		"Mode Realtime Indonesia",
		"Kembalikan jam, tanggal, dan cuaca ke waktu & cuaca asli Indonesia (WIB).",
		"SYNC REALTIME",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "RESET_REALTIME", {})
			_set_feedback("Sinkronisasi jam WIB & cuaca asli Indonesia diaktifkan.", true),
		"CUACA ASLI",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "RESET_REALTIME", {})
			_set_feedback("Memuat ulang cuaca realtime Indonesia.", true)
	)

	# 7. Teleport Landmark Admin
	_add_section_header("7. TELEPORT ADMIN", UIThemeHelper.COL_GOLD)
	_add_dual_card_row(
		"Downtown & Balaikota",
		"Teleport instan ke Balaikota (KTP) atau Toko Senjata Gurun.",
		"BALAIKOTA KTP",
		true,
		func() -> void:
			emit_signal("admin_command_requested", "TELEPORT_POS", {"pos": Vector3(13.5, 0.5, -92.0), "yaw": -90.0, "label": "Balaikota Nusantara"})
			visible = false
			emit_signal("closed"),
		"GURUN / OASIS",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "TELEPORT_REGION", {"region": "desert"})
			visible = false
			emit_signal("closed")
	)
	_add_dual_card_row(
		"Desa Rimba & Pegunungan",
		"Teleport instan ke wilayah hutan barat atau gunung utara.",
		"DESA RIMBA",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "TELEPORT_REGION", {"region": "forest"})
			visible = false
			emit_signal("closed"),
		"PEGUNUNGAN",
		false,
		func() -> void:
			emit_signal("admin_command_requested", "TELEPORT_REGION", {"region": "mountain"})
			visible = false
			emit_signal("closed")
	)

	# 8. Ganti Password Admin
	_add_section_header("8. KEAMANAN AKUN ADMIN", Color(1.0, 0.42, 0.36))
	var pw_row := HBoxContainer.new()
	pw_row.add_theme_constant_override("separation", 10)
	_admin_pass_input = LineEdit.new()
	_admin_pass_input.secret = true
	_admin_pass_input.placeholder_text = "Password admin baru (min 6 karakter)"
	_admin_pass_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeHelper.style_input(_admin_pass_input)
	pw_row.add_child(_admin_pass_input)
	var pw_btn := Button.new()
	pw_btn.text = "SIMPAN PASSWORD"
	pw_btn.custom_minimum_size = Vector2(180, 52)
	UIThemeHelper.style_button(pw_btn, true)
	pw_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		var r := GameManager.change_admin_password(_admin_pass_input.text)
		_set_feedback("Password Admin berhasil diperbarui!" if bool(r["ok"]) else str(r["error"]), bool(r["ok"]))
		if bool(r["ok"]):
			_admin_pass_input.text = ""
	)
	pw_row.add_child(pw_btn)
	content_box.add_child(pw_row)
