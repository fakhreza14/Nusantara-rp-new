class_name NusantaraIdentityCardHUD
extends PanelContainer

## HUD Kartu Identitas Resmi (e-KTP & SIM Satlantas) dengan tata letak seragam:
## - e-KTP: Dapat dilihat & ditunjukkan kepada SEMUA warga.
## - SIM: Hanya diterbitkan oleh Anggota Polisi & hanya dapat dibagikan kepada Anggota Polisi.

signal closed
signal share_requested(doc_kind: String)

var _doc_kind: String = "ktp"
var _is_shared_preview: bool = false

var _header_bar: PanelContainer
var _header_title: Label
var _header_sub: Label
var _visibility_badge: PanelContainer
var _visibility_lbl: Label
var _id_number_lbl: Label
var _fields_box: VBoxContainer
var _avatar_box: PanelContainer
var _avatar_initials: Label
var _avatar_role_lbl: Label
var _footer_issuer_lbl: Label
var _footer_valid_lbl: Label
var _feedback_lbl: Label
var _btn_share: Button
var _btn_close: Button

func _init() -> void:
	name = "IdentityCardHUD"
	visible = false
	custom_minimum_size = Vector2(580, 356)
	anchors_preset = Control.PRESET_CENTER
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	offset_left = -290.0
	offset_top = -178.0
	offset_right = 290.0
	offset_bottom = 178.0

	_build_ui()

func _build_ui() -> void:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	add_child(outer)

	# 1. Header Resmi Kartu
	_header_bar = PanelContainer.new()
	outer.add_child(_header_bar)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 1)
	_header_bar.add_child(hv)

	_header_title = Label.new()
	_header_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_title.add_theme_font_size_override("font_size", 18)
	_header_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	hv.add_child(_header_title)

	_header_sub = Label.new()
	_header_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_sub.add_theme_font_size_override("font_size", 12)
	_header_sub.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	hv.add_child(_header_sub)

	# 2. Badge Hak Lihat (Semua Warga vs Khusus Polisi) + Nomor ID/NIK
	var top_meta := HBoxContainer.new()
	top_meta.add_theme_constant_override("separation", 10)
	outer.add_child(top_meta)

	_id_number_lbl = Label.new()
	_id_number_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_id_number_lbl.add_theme_font_size_override("font_size", 17)
	_id_number_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.36))
	top_meta.add_child(_id_number_lbl)

	_visibility_badge = PanelContainer.new()
	top_meta.add_child(_visibility_badge)
	_visibility_lbl = Label.new()
	_visibility_lbl.add_theme_font_size_override("font_size", 11)
	_visibility_badge.add_child(_visibility_lbl)

	# 3. Isi Kartu (Kolom Biodata + Bingkai Foto Karakter)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	outer.add_child(body)

	_fields_box = VBoxContainer.new()
	_fields_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fields_box.add_theme_constant_override("separation", 4)
	body.add_child(_fields_box)

	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(126, 0)
	right_col.add_theme_constant_override("separation", 6)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(right_col)

	_avatar_box = PanelContainer.new()
	_avatar_box.custom_minimum_size = Vector2(108, 124)
	_avatar_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right_col.add_child(_avatar_box)

	var av_v := VBoxContainer.new()
	av_v.alignment = BoxContainer.ALIGNMENT_CENTER
	_avatar_box.add_child(av_v)

	_avatar_initials = Label.new()
	_avatar_initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avatar_initials.add_theme_font_size_override("font_size", 34)
	_avatar_initials.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	av_v.add_child(_avatar_initials)

	_avatar_role_lbl = Label.new()
	_avatar_role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avatar_role_lbl.add_theme_font_size_override("font_size", 10)
	_avatar_role_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	av_v.add_child(_avatar_role_lbl)

	var foot_v := VBoxContainer.new()
	foot_v.add_theme_constant_override("separation", 1)
	right_col.add_child(foot_v)

	_footer_issuer_lbl = Label.new()
	_footer_issuer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_issuer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_issuer_lbl.add_theme_font_size_override("font_size", 11)
	_footer_issuer_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	foot_v.add_child(_footer_issuer_lbl)

	_footer_valid_lbl = Label.new()
	_footer_valid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_valid_lbl.add_theme_font_size_override("font_size", 11)
	_footer_valid_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.36))
	foot_v.add_child(_footer_valid_lbl)

	# 4. Feedback & Tombol Aksi
	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 12)
	outer.add_child(_feedback_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	outer.add_child(btn_row)

	_btn_share = Button.new()
	_btn_share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_share.custom_minimum_size = Vector2(0, 44)
	_btn_share.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		emit_signal("share_requested", _doc_kind)
	)
	btn_row.add_child(_btn_share)

	_btn_close = Button.new()
	_btn_close.text = "TUTUP"
	_btn_close.custom_minimum_size = Vector2(130, 44)
	UIThemeHelper.style_button(_btn_close, false, true)
	_btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		close_card()
	)
	btn_row.add_child(_btn_close)

func show_ktp(data: Dictionary, shared_by: String = "") -> void:
	_doc_kind = "ktp"
	_is_shared_preview = not shared_by.is_empty()
	_apply_theme(false)
	_header_title.text = "REPUBLIK NUSANTARA • e-KTP"
	_header_sub.text = ("KTP DIBAGIKAN OLEH: " + shared_by.to_upper()) if _is_shared_preview else "KARTU TANDA PENDUDUK RESMI WARGA"
	_id_number_lbl.text = "NIK: " + str(data.get("nik", "-"))
	_visibility_lbl.text = "AKSES: SEMUA WARGA"

	_clear_fields()
	_add_field("Nama", str(data.get("name", "-")))
	_add_field("Tempat/Tgl Lahir", "%s, %s" % [str(data.get("birth_place", "-")), str(data.get("birth_date", "-"))])
	_add_field("Jenis Kelamin", str(data.get("gender", "Pria")))
	_add_field("Alamat", str(data.get("address", "-")))
	_add_field("Pekerjaan", str(data.get("job", "Warga Sipil")))
	_add_field("Status", str(data.get("status", "WARGA NEGARA NUSANTARA")))

	_avatar_initials.text = _get_initials(str(data.get("name", "WN")))
	_avatar_role_lbl.text = "FOTO e-KTP"
	_footer_issuer_lbl.text = "Penerbit:\n" + str(data.get("issued_by", "Balaikota Nusantara"))
	_footer_valid_lbl.text = "Berlaku: " + str(data.get("validity", "SEUMUR HIDUP"))

	_feedback_lbl.text = "KTP ini dapat dilihat dan ditunjukkan kepada seluruh warga kota."
	_feedback_lbl.add_theme_color_override("font_color", Color(0.54, 0.90, 0.78))
	_btn_share.visible = not _is_shared_preview
	_btn_share.text = "TUNJUKKAN KTP KE SEMUA WARGA"
	UIThemeHelper.style_button(_btn_share, true)
	visible = true

func show_sim(data: Dictionary, shared_by: String = "") -> void:
	_doc_kind = "sim"
	_is_shared_preview = not shared_by.is_empty()
	_apply_theme(true)
	_header_title.text = "SATLANTAS POLRES • SURAT IZIN MENGEMUDI"
	_header_sub.text = ("SIM DIPERLIHATKAN OLEH: " + shared_by.to_upper()) if _is_shared_preview else "DOKUMEN LISENSI MENGEMUDI RESMI"
	_id_number_lbl.text = "NO: " + str(data.get("sim_number", "-"))
	_visibility_lbl.text = "KHUSUS ANGGOTA POLISI"

	_clear_fields()
	_add_field("Golongan", str(data.get("sim_types", "SIM A")))
	_add_field("Nama", str(data.get("name", "-")))
	_add_field("Tempat/Tgl Lahir", "%s, %s" % [str(data.get("birth_place", "-")), str(data.get("birth_date", "-"))])
	_add_field("Alamat", str(data.get("address", "-")))
	_add_field("Petugas Penerbit", str(data.get("issued_by", "Satlantas Polres Nusantara")))
	_add_field("Status", str(data.get("status", "AKTIF — RESMI POLRES")))

	_avatar_initials.text = _get_initials(str(data.get("name", "SM")))
	_avatar_role_lbl.text = str(data.get("sim_types", "SIM")).split(" ")[0] + " • POLRES"
	_footer_issuer_lbl.text = "Terbit: " + str(data.get("issued_at", "-"))
	_footer_valid_lbl.text = "Berlaku s/d: " + str(data.get("validity", "-"))

	_feedback_lbl.text = "Privasi: SIM ini hanya dapat dibagikan & dilihat oleh Anggota Polisi."
	_feedback_lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.36))
	_btn_share.visible = not _is_shared_preview
	_btn_share.text = "TUNJUKKAN SIM KE POLISI"
	UIThemeHelper.style_button(_btn_share, true)
	visible = true

func set_feedback(msg: String, is_ok: bool) -> void:
	_feedback_lbl.text = msg
	_feedback_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD if is_ok else UIThemeHelper.COL_DANGER)

func close_card() -> void:
	visible = false
	emit_signal("closed")

func _apply_theme(is_sim: bool) -> void:
	var card_bg := Color(0.08, 0.11, 0.19, 0.98) if is_sim else Color(0.06, 0.16, 0.25, 0.98)
	var border_col := Color(0.96, 0.76, 0.22) if is_sim else Color(0.28, 0.78, 0.96)
	var outer_sb := UIThemeHelper.make_panel_style(card_bg, border_col, 16, 3)
	outer_sb.content_margin_left = 18
	outer_sb.content_margin_right = 18
	outer_sb.content_margin_top = 14
	outer_sb.content_margin_bottom = 14
	add_theme_stylebox_override("panel", outer_sb)

	var hdr_sb := StyleBoxFlat.new()
	hdr_sb.bg_color = Color(0.14, 0.22, 0.38, 1.0) if is_sim else Color(0.08, 0.36, 0.56, 1.0)
	hdr_sb.border_color = border_col
	hdr_sb.border_width_bottom = 2
	hdr_sb.set_corner_radius_all(10)
	hdr_sb.content_margin_top = 6
	hdr_sb.content_margin_bottom = 6
	_header_bar.add_theme_stylebox_override("panel", hdr_sb)

	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color(0.56, 0.16, 0.16, 0.92) if is_sim else Color(0.08, 0.42, 0.32, 0.92)
	badge_sb.border_color = border_col
	badge_sb.set_border_width_all(1)
	badge_sb.set_corner_radius_all(6)
	badge_sb.content_margin_left = 8
	badge_sb.content_margin_right = 8
	badge_sb.content_margin_top = 3
	badge_sb.content_margin_bottom = 3
	_visibility_badge.add_theme_stylebox_override("panel", badge_sb)
	_visibility_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80) if is_sim else Color(0.84, 1.0, 0.92))

	var av_sb := StyleBoxFlat.new()
	av_sb.bg_color = Color(0.16, 0.28, 0.48, 1.0) if is_sim else Color(0.68, 0.16, 0.18, 0.90)
	av_sb.border_color = border_col
	av_sb.set_border_width_all(2)
	av_sb.set_corner_radius_all(8)
	_avatar_box.add_theme_stylebox_override("panel", av_sb)

func _clear_fields() -> void:
	for c: Node in _fields_box.get_children():
		c.queue_free()

func _add_field(label_txt: String, value_txt: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(138, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.70, 0.82, 0.94))
	row.add_child(lbl)

	var sep := Label.new()
	sep.text = ":"
	sep.add_theme_font_size_override("font_size", 13)
	sep.add_theme_color_override("font_color", Color(0.70, 0.82, 0.94))
	row.add_child(sep)

	var val := Label.new()
	val.text = value_txt if not value_txt.strip_edges().is_empty() else "-"
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	val.add_theme_font_size_override("font_size", 13)
	val.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	row.add_child(val)
	_fields_box.add_child(row)

func _get_initials(full_name: String) -> String:
	var parts := full_name.strip_edges().split(" ", false)
	if parts.is_empty():
		return "WN"
	if parts.size() == 1:
		return parts[0].substr(0, 2).to_upper()
	return (parts[0].substr(0, 1) + parts[1].substr(0, 1)).to_upper()
