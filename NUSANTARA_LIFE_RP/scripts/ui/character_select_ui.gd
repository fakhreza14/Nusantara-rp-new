class_name NusantaraCharacterSelectPanel
extends PanelContainer

## Panel Multi-Slot Karakter & Lemari Kustomisasi Modular 7 Kategori:
## - Lobby Kamar Cermin: kelola hingga 4 slot karakter (+ Buat Baru, Pilih, Hapus dgn konfirmasi)
##   dan ganti Profil, Rambut (+Warna), Baju (+Warna), Celana (+Warna), Sepatu (+Warna),
##   Kacamata, Topi, & Tas secara real-time dengan fokus kamera otomatis.
## - In-Game Lemari (`open_wardrobe_mode()`): ganti seluruh penampilan gratis kapan saja di kota.

signal closed
signal focus_requested(zone: String)
signal draft_preview_requested(profile: PlayerProfile)

@onready var title_label: Label = $Margin/VBox/HeaderRow/TitleLabel
@onready var btn_close: Button = $Margin/VBox/HeaderRow/BtnClose
@onready var options_vbox: VBoxContainer = $Margin/VBox/ScrollContainer/OptionsVBox
@onready var name_input: LineEdit = $Margin/VBox/ScrollContainer/OptionsVBox/NameInput
@onready var btn_pria: Button = $Margin/VBox/ScrollContainer/OptionsVBox/GenderRow/BtnPria
@onready var btn_wanita: Button = $Margin/VBox/ScrollContainer/OptionsVBox/GenderRow/BtnWanita
@onready var skin_buttons_box: HBoxContainer = $Margin/VBox/ScrollContainer/OptionsVBox/SkinButtons
@onready var shirt_buttons_box: HBoxContainer = $Margin/VBox/ScrollContainer/OptionsVBox/ShirtButtons
@onready var pants_buttons_box: HBoxContainer = $Margin/VBox/ScrollContainer/OptionsVBox/PantsButtons
@onready var hair_buttons_box: HBoxContainer = $Margin/VBox/ScrollContainer/OptionsVBox/HairButtons
@onready var btn_save: Button = $Margin/VBox/BtnSave

const TABS: Array = [
	{"id": "profil", "label": "Profil", "focus": "full"},
	{"id": "rambut", "label": "Rambut", "focus": "head"},
	{"id": "baju", "label": "Baju", "focus": "torso"},
	{"id": "celana", "label": "Celana", "focus": "feet"},
	{"id": "sepatu", "label": "Sepatu", "focus": "feet"},
	{"id": "kacamata", "label": "Kacamata", "focus": "head"},
	{"id": "topi", "label": "Topi", "focus": "head"},
	{"id": "tas", "label": "Tas", "focus": "back"},
]

var _wardrobe_mode: bool = false
var _draft_mode: bool = false
var _draft_name: String = ""
var _draft_gender: String = "Pria"
var _draft_skin_idx: int = 1
var _draft_profile: PlayerProfile = null
var _active_tab: String = "profil"
var _confirm_delete_slot: int = -1

var _gender: String = "Pria"
var _skin_idx: int = 1
var _hair_style_idx: int = 0
var _hair_color_idx: int = 0
var _shirt_style_idx: int = 0
var _shirt_color_idx: int = 0
var _pants_style_idx: int = 0
var _pants_color_idx: int = 0
var _shoe_style_idx: int = 0
var _shoe_color_idx: int = 0
var _glasses_idx: int = 0
var _hat_idx: int = 0
var _bag_idx: int = 0

var _slot_bar_wrap: VBoxContainer = null
var _slot_row: HBoxContainer = null
var _delete_confirm_row: HBoxContainer = null
var _delete_confirm_lbl: Label = null
var _tab_row: HBoxContainer = null
var _tab_scroll: ScrollContainer = null
var _legacy_scroll: ScrollContainer = null
var _content_box: VBoxContainer = null
var _name_edit_dyn: LineEdit = null
var _status_lbl: Label = null
var _wardrobe_split: HBoxContainer = null
var _wardrobe_cat_list: VBoxContainer = null
var _wardrobe_right_title: Label = null
var _wardrobe_table_rows: VBoxContainer = null

func _ready() -> void:
	add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	UIThemeHelper.style_button(btn_close, false)
	UIThemeHelper.style_button(btn_save, true)
	btn_save.text = "SIMPAN PENAMPILAN"

	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_confirm_delete_slot = -1
		_draft_mode = false
		_draft_profile = null
		emit_signal("focus_requested", "full")
		visible = false
		emit_signal("closed")
	)
	btn_save.pressed.connect(_on_save_pressed)

	# Sembunyikan node legacy di ScrollContainer dan bangun antarmuka modular 8-tab + slot bar
	for ch: Node in options_vbox.get_children():
		if ch is CanvasItem:
			(ch as CanvasItem).visible = false

	_build_modular_ui()

func _build_modular_ui() -> void:
	var vbox: VBoxContainer = $Margin/VBox

	# 1. Slot Manager Bar (khusus mode lobi kamar cermin)
	_slot_bar_wrap = VBoxContainer.new()
	_slot_bar_wrap.add_theme_constant_override("separation", 6)
	var slot_title := Label.new()
	slot_title.text = "SLOT KARAKTER (MAKS %d)" % WardrobeCatalog.MAX_CHARACTER_SLOTS
	slot_title.add_theme_font_size_override("font_size", 14)
	slot_title.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	_slot_bar_wrap.add_child(slot_title)

	var slot_scroll := ScrollContainer.new()
	slot_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slot_scroll.custom_minimum_size = Vector2(0, 48)
	_slot_row = HBoxContainer.new()
	_slot_row.add_theme_constant_override("separation", 8)
	slot_scroll.add_child(_slot_row)
	TouchScrollHelper.attach(slot_scroll, true)
	_slot_bar_wrap.add_child(slot_scroll)

	_delete_confirm_row = HBoxContainer.new()
	_delete_confirm_row.visible = false
	_delete_confirm_row.add_theme_constant_override("separation", 8)
	_delete_confirm_lbl = Label.new()
	_delete_confirm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_delete_confirm_lbl.add_theme_font_size_override("font_size", 14)
	_delete_confirm_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.50))
	var btn_yes_del := Button.new()
	btn_yes_del.text = "YA, HAPUS"
	UIThemeHelper.style_button(btn_yes_del, false, true)
	btn_yes_del.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _confirm_delete_slot >= 0:
			var ok := GameManager.delete_character_slot(_confirm_delete_slot)
			_confirm_delete_slot = -1
			_load_from_current_profile()
			_rebuild_slot_bar()
			_rebuild_tab_content()
			_set_status("Slot karakter dihapus." if ok else "Minimal harus tersisa 1 karakter.")
	)
	var btn_no_del := Button.new()
	btn_no_del.text = "BATAL"
	UIThemeHelper.style_button(btn_no_del, false)
	btn_no_del.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_confirm_delete_slot = -1
		_delete_confirm_row.visible = false
	)
	_delete_confirm_row.add_child(_delete_confirm_lbl)
	_delete_confirm_row.add_child(btn_yes_del)
	_delete_confirm_row.add_child(btn_no_del)
	_slot_bar_wrap.add_child(_delete_confirm_row)

	vbox.add_child(_slot_bar_wrap)
	vbox.move_child(_slot_bar_wrap, 1)

	# 2. Bar Tab Kategori (khusus mode lobi kamar cermin)
	_tab_scroll = ScrollContainer.new()
	_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_scroll.custom_minimum_size = Vector2(0, 46)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 6)
	_tab_scroll.add_child(_tab_row)
	TouchScrollHelper.attach(_tab_scroll, true)
	vbox.add_child(_tab_scroll)
	vbox.move_child(_tab_scroll, 2)

	# 3. Konten Dinamis Lobi di dalam OptionsVBox
	_legacy_scroll = $Margin/VBox/ScrollContainer
	TouchScrollHelper.attach(_legacy_scroll, false)
	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	options_vbox.add_child(_content_box)

	# 3b. Layout Split Khusus Lemari In-Game (Katalog kiri menurun, Tabel item dimiliki kanan)
	_wardrobe_split = HBoxContainer.new()
	_wardrobe_split.visible = false
	_wardrobe_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wardrobe_split.add_theme_constant_override("separation", 14)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(220, 0)
	left_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.06, 0.08, 0.13, 0.90), UIThemeHelper.COL_BORDER, 12, 1))
	var left_margin := MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 10)
	left_margin.add_theme_constant_override("margin_right", 10)
	left_margin.add_theme_constant_override("margin_top", 10)
	left_margin.add_theme_constant_override("margin_bottom", 10)
	left_panel.add_child(left_margin)
	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 8)
	left_margin.add_child(left_v)

	var left_hdr := Label.new()
	left_hdr.text = "KATALOG"
	left_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_hdr.add_theme_font_size_override("font_size", 15)
	left_hdr.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	left_v.add_child(left_hdr)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_v.add_child(left_scroll)
	TouchScrollHelper.attach(left_scroll, false)

	_wardrobe_cat_list = VBoxContainer.new()
	_wardrobe_cat_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wardrobe_cat_list.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_wardrobe_cat_list)

	var left_note := Label.new()
	left_note.text = "Ganti koleksi yang sudah dibeli di sini. Beli item baru di Kasir Toko Pakaian."
	left_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_note.add_theme_font_size_override("font_size", 12)
	left_note.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	left_v.add_child(left_note)
	_wardrobe_split.add_child(left_panel)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.06, 0.08, 0.13, 0.90), UIThemeHelper.COL_BORDER, 12, 1))
	var right_margin := MarginContainer.new()
	right_margin.add_theme_constant_override("margin_left", 12)
	right_margin.add_theme_constant_override("margin_right", 12)
	right_margin.add_theme_constant_override("margin_top", 10)
	right_margin.add_theme_constant_override("margin_bottom", 10)
	right_panel.add_child(right_margin)
	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 8)
	right_margin.add_child(right_v)

	_wardrobe_right_title = Label.new()
	_wardrobe_right_title.text = "KOLEKSI DIMILIKI"
	_wardrobe_right_title.add_theme_font_size_override("font_size", 16)
	_wardrobe_right_title.add_theme_color_override("font_color", UIThemeHelper.COL_EMERALD)
	right_v.add_child(_wardrobe_right_title)

	var tbl_hdr_panel := PanelContainer.new()
	tbl_hdr_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.11, 0.15, 0.23, 0.95), UIThemeHelper.COL_BORDER, 8, 1))
	var tbl_hdr := HBoxContainer.new()
	tbl_hdr.add_theme_constant_override("separation", 8)
	var h_item := Label.new()
	h_item.text = "ITEM / MODEL"
	h_item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_item.add_theme_font_size_override("font_size", 13)
	h_item.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	var h_kind := Label.new()
	h_kind.text = "JENIS"
	h_kind.custom_minimum_size = Vector2(96, 0)
	h_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_kind.add_theme_font_size_override("font_size", 13)
	h_kind.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	var h_status := Label.new()
	h_status.text = "STATUS"
	h_status.custom_minimum_size = Vector2(118, 0)
	h_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_status.add_theme_font_size_override("font_size", 13)
	h_status.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	tbl_hdr.add_child(h_item)
	tbl_hdr.add_child(h_kind)
	tbl_hdr.add_child(h_status)
	tbl_hdr_panel.add_child(tbl_hdr)
	right_v.add_child(tbl_hdr_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_v.add_child(right_scroll)
	TouchScrollHelper.attach(right_scroll, false)

	_wardrobe_table_rows = VBoxContainer.new()
	_wardrobe_table_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wardrobe_table_rows.add_theme_constant_override("separation", 6)
	right_scroll.add_child(_wardrobe_table_rows)

	_wardrobe_split.add_child(right_panel)
	vbox.add_child(_wardrobe_split)
	vbox.move_child(_wardrobe_split, vbox.get_child_count() - 2)

	# 4. Status Toast Ringkas
	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.68))
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.text = ""
	vbox.add_child(_status_lbl)
	vbox.move_child(_status_lbl, vbox.get_child_count() - 2)

func open_panel() -> void:
	_wardrobe_mode = false
	_draft_mode = false
	_draft_profile = null
	custom_minimum_size = Vector2(720, 580)
	offset_left = -360.0
	offset_top = -290.0
	offset_right = 360.0
	offset_bottom = 290.0
	title_label.text = "PILIH & BUAT KARAKTER"
	_slot_bar_wrap.visible = true
	if _tab_scroll != null:
		_tab_scroll.visible = false
	if _legacy_scroll != null:
		_legacy_scroll.visible = true
	if _wardrobe_split != null:
		_wardrobe_split.visible = false
	_confirm_delete_slot = -1
	_active_tab = "profil"
	_load_from_current_profile()
	_rebuild_slot_bar()
	_rebuild_tab_content()
	_set_status("")
	btn_save.text = "TUTUP"
	emit_signal("focus_requested", "full")
	visible = true

func open_wardrobe_mode() -> void:
	_wardrobe_mode = true
	_draft_mode = false
	_draft_profile = null
	custom_minimum_size = Vector2(920, 560)
	offset_left = -460.0
	offset_top = -280.0
	offset_right = 460.0
	offset_bottom = 280.0
	title_label.text = "RUANG GANTI — TOKO PAKAIAN"
	_slot_bar_wrap.visible = false
	if _tab_scroll != null:
		_tab_scroll.visible = false
	if _legacy_scroll != null:
		_legacy_scroll.visible = false
	if _wardrobe_split != null:
		_wardrobe_split.visible = true
	_confirm_delete_slot = -1
	_active_tab = "rambut"
	_load_from_current_profile()
	WardrobeCatalog.ensure_default_owned(GameManager.current_profile)
	_rebuild_wardrobe_catalog()
	_rebuild_wardrobe_table()
	btn_save.text = "SELESAI"
	_set_status("Pilih koleksi yang sudah dimiliki untuk langsung dipakai.")
	visible = true

func _load_from_current_profile() -> void:
	if GameManager.current_profile == null:
		GameManager.login_as_guest()
	var p := GameManager.current_profile
	_gender = p.gender
	_skin_idx = p.skin_tone_index
	_hair_style_idx = p.hair_style_index
	_hair_color_idx = p.hair_color_index
	_shirt_style_idx = p.shirt_style_index
	_shirt_color_idx = p.shirt_color_index
	_pants_style_idx = p.pants_style_index
	_pants_color_idx = p.pants_color_index
	_shoe_style_idx = p.shoe_style_index
	_shoe_color_idx = p.shoe_color_index
	_glasses_idx = p.glasses_index
	_hat_idx = p.hat_index
	_bag_idx = p.bag_index

func _set_status(msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg

func _rebuild_slot_bar() -> void:
	if _slot_row == null:
		return
	for c: Node in _slot_row.get_children():
		c.queue_free()
	var slots := GameManager.get_character_slots()
	var active_idx := GameManager.active_slot_index
	for i in range(slots.size()):
		var p: PlayerProfile = slots[i]
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, p.character_name.left(12)]
		b.custom_minimum_size = Vector2(138, 42)
		b.add_theme_font_size_override("font_size", 14)
		UIThemeHelper.style_button(b, i == active_idx)
		var idx_cap := i
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_confirm_delete_slot = -1
			_delete_confirm_row.visible = false
			_draft_mode = false
			_draft_profile = null
			GameManager.switch_character_slot(idx_cap)
			_load_from_current_profile()
			_rebuild_slot_bar()
			_rebuild_tab_content()
			btn_save.text = "TUTUP"
			var switched_name: String = GameManager.current_profile.character_name if GameManager.current_profile != null else ("Slot %d" % (idx_cap + 1))
			_set_status("Berpindah ke Slot %d: %s" % [idx_cap + 1, switched_name])
		)
		_slot_row.add_child(b)

	if slots.size() < WardrobeCatalog.MAX_CHARACTER_SLOTS:
		var b_add := Button.new()
		b_add.text = "+ BUAT BARU"
		b_add.custom_minimum_size = Vector2(126, 42)
		b_add.add_theme_font_size_override("font_size", 14)
		UIThemeHelper.style_button(b_add, _draft_mode)
		b_add.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_start_draft_creation()
		)
		_slot_row.add_child(b_add)

	if slots.size() > 1 and not _draft_mode:
		var b_del := Button.new()
		b_del.text = "HAPUS"
		b_del.custom_minimum_size = Vector2(88, 42)
		b_del.add_theme_font_size_override("font_size", 14)
		UIThemeHelper.style_button(b_del, false, true)
		b_del.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_confirm_delete_slot = GameManager.active_slot_index
			var del_name: String = GameManager.current_profile.character_name if GameManager.current_profile != null else ("Slot %d" % (_confirm_delete_slot + 1))
			_delete_confirm_lbl.text = "Hapus '%s'?" % del_name
			_delete_confirm_row.visible = true
		)
		_slot_row.add_child(b_del)
	else:
		_delete_confirm_row.visible = false

func _start_draft_creation() -> void:
	var next_num := GameManager.get_character_slots().size() + 1
	_draft_mode = true
	_draft_name = "Warga %d" % next_num
	_draft_gender = "Pria"
	_draft_skin_idx = 1
	_confirm_delete_slot = -1
	_delete_confirm_row.visible = false
	btn_save.text = "BUAT & KUNCI KARAKTER"
	_rebuild_draft_preview()
	_rebuild_slot_bar()
	_rebuild_tab_content()
	_set_status("Pilih gender & warna kulit. Setelan awal otomatis terpasang & dikunci.")

func _rebuild_draft_preview() -> void:
	_draft_profile = PlayerProfile.new()
	_draft_profile.character_name = _draft_name if _draft_name.strip_edges() != "" else "Warga Baru"
	_draft_profile.gender = _draft_gender
	_draft_profile.skin_tone_index = _draft_skin_idx
	WardrobeCatalog.apply_starter_outfit_for_gender(_draft_profile, _draft_gender)
	_draft_profile.appearance_locked = true
	emit_signal("draft_preview_requested", _draft_profile)

func _rebuild_tabs() -> void:
	for c: Node in _tab_row.get_children():
		c.queue_free()
	for t: Dictionary in TABS:
		var tid := str(t["id"])
		if _wardrobe_mode and tid == "profil":
			continue
		var b := Button.new()
		b.text = str(t["label"])
		b.custom_minimum_size = Vector2(92, 40)
		b.add_theme_font_size_override("font_size", 15)
		UIThemeHelper.style_button(b, tid == _active_tab)
		var focus_zone := str(t["focus"])
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_active_tab = tid
			_rebuild_tabs()
			_rebuild_tab_content()
			emit_signal("focus_requested", focus_zone)
		)
		_tab_row.add_child(b)

func _rebuild_tab_content() -> void:
	for c: Node in _content_box.get_children():
		c.queue_free()
	_name_edit_dyn = null

	if _draft_mode:
		_build_draft_creation_content()
	else:
		_build_locked_profile_card()

func _build_locked_profile_card() -> void:
	var p := GameManager.current_profile
	if p == null:
		return
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.08, 0.11, 0.17, 0.90), UIThemeHelper.COL_GOLD_SOFT, 14, 1))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)

	var badge := Label.new()
	badge.text = "STATUS: PENAMPILAN TERKUNCI" if p.appearance_locked else "STATUS: AKTIF"
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD)
	v.add_child(badge)

	var nm := Label.new()
	nm.text = p.character_name
	nm.add_theme_font_size_override("font_size", 22)
	nm.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_PRIMARY)
	v.add_child(nm)

	var hair_list := WardrobeCatalog.get_hair_styles_for_gender(p.gender)
	var hair_name := str(hair_list[clampi(p.hair_style_index, 0, hair_list.size() - 1)].get("name", "-"))
	var shirt_name := str(WardrobeCatalog.SHIRT_STYLES[clampi(p.shirt_style_index, 0, WardrobeCatalog.SHIRT_STYLES.size() - 1)].get("name", "-"))
	var pants_name := str(WardrobeCatalog.PANTS_STYLES[clampi(p.pants_style_index, 0, WardrobeCatalog.PANTS_STYLES.size() - 1)].get("name", "-"))
	var shoe_name := str(WardrobeCatalog.SHOE_STYLES[clampi(p.shoe_style_index, 0, WardrobeCatalog.SHOE_STYLES.size() - 1)].get("name", "-"))
	var skin_name := str(WardrobeCatalog.SKIN_TONES[clampi(p.skin_tone_index, 0, WardrobeCatalog.SKIN_TONES.size() - 1)].get("name", "-"))

	var info := Label.new()
	info.text = "Gender: %s  •  Kulit: %s\nRambut: %s\nBaju: %s\nCelana: %s\nSepatu: %s" % [p.gender, skin_name, hair_name, shirt_name, pants_name, shoe_name]
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95))
	v.add_child(info)
	_content_box.add_child(card)

	var note_panel := PanelContainer.new()
	note_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.06, 0.10, 0.14, 0.86), UIThemeHelper.COL_BORDER, 12, 1))
	var nm_pad := MarginContainer.new()
	nm_pad.add_theme_constant_override("margin_left", 14)
	nm_pad.add_theme_constant_override("margin_right", 14)
	nm_pad.add_theme_constant_override("margin_top", 12)
	nm_pad.add_theme_constant_override("margin_bottom", 12)
	note_panel.add_child(nm_pad)
	var note := Label.new()
	note.text = "Setelan awal dipilih sekali saat pembuatan karakter. Untuk membeli atau mengganti rambut, baju, celana, sepatu, dan aksesori, silakan masuk ke Toko Pakaian Nusantara (ikon PK) di dalam kota."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
	nm_pad.add_child(note)
	_content_box.add_child(note_panel)

func _build_draft_creation_content() -> void:
	_add_section_label("Nama Karakter Baru")
	_name_edit_dyn = LineEdit.new()
	_name_edit_dyn.text = _draft_name
	_name_edit_dyn.placeholder_text = "Contoh: Raka Pratama"
	_name_edit_dyn.max_length = 20
	_name_edit_dyn.add_theme_font_size_override("font_size", 18)
	UIThemeHelper.style_input(_name_edit_dyn)
	_name_edit_dyn.text_changed.connect(func(txt: String) -> void:
		_draft_name = txt
	)
	_content_box.add_child(_name_edit_dyn)

	_add_section_label("Pilih Karakter Base (Sekali Pilih)")
	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 10)
	for g_lbl: String in ["Pria", "Wanita"]:
		var bg := Button.new()
		bg.text = g_lbl.to_upper()
		bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bg.custom_minimum_size = Vector2(0, 48)
		UIThemeHelper.style_button(bg, _draft_gender == g_lbl)
		var gl := g_lbl
		bg.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_draft_gender = gl
			_rebuild_draft_preview()
			_rebuild_tab_content()
		)
		g_row.add_child(bg)
	_content_box.add_child(g_row)

	_add_color_swatches("Warna Kulit", WardrobeCatalog.SKIN_TONES, _draft_skin_idx, func(idx: int) -> void:
		_draft_skin_idx = idx
		_rebuild_draft_preview()
		_rebuild_tab_content()
	)

	var starter_info := PanelContainer.new()
	starter_info.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.08, 0.12, 0.16, 0.90), UIThemeHelper.COL_GOLD_SOFT, 12, 1))
	var sp := MarginContainer.new()
	sp.add_theme_constant_override("margin_left", 14)
	sp.add_theme_constant_override("margin_right", 14)
	sp.add_theme_constant_override("margin_top", 10)
	sp.add_theme_constant_override("margin_bottom", 10)
	starter_info.add_child(sp)
	var sl := Label.new()
	if _draft_gender == "Wanita":
		sl.text = "Setelan Awal Otomatis (Wanita): Rambut Bob/Sebahu, Baju Batik/Kasual, Celana Panjang, & Sepatu Kasual. Setelah dibuat, penampilan langsung terkunci dan hanya bisa diganti di Toko Pakaian in-game."
	else:
		sl.text = "Setelan Awal Otomatis (Pria): Rambut Pendek Rapi, Baju Batik/Kasual, Celana Panjang, & Sepatu Kasual. Setelah dibuat, penampilan langsung terkunci dan hanya bisa diganti di Toko Pakaian in-game."
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.add_theme_font_size_override("font_size", 13)
	sl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.76))
	sp.add_child(sl)
	_content_box.add_child(starter_info)

	var cancel_btn := Button.new()
	cancel_btn.text = "BATAL BUAT KARAKTER"
	cancel_btn.custom_minimum_size = Vector2(0, 42)
	UIThemeHelper.style_button(cancel_btn, false)
	cancel_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		_draft_mode = false
		_draft_profile = null
		emit_signal("draft_preview_requested", GameManager.current_profile)
		btn_save.text = "TUTUP"
		_rebuild_slot_bar()
		_rebuild_tab_content()
		_set_status("Pembuatan karakter dibatalkan.")
	)
	_content_box.add_child(cancel_btn)

func _add_section_label(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.87, 0.92))
	_content_box.add_child(lbl)

func _add_style_grid(title: String, items: Array, active_idx: int, on_pick: Callable) -> void:
	_add_section_label(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for i in range(items.size()):
		var b := Button.new()
		b.text = str(items[i].get("name", "?"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 15)
		UIThemeHelper.style_button(b, i == active_idx)
		var idx_cap := i
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			on_pick.call(idx_cap)
		)
		grid.add_child(b)
	_content_box.add_child(grid)

func _add_color_swatches(title: String, palette: Array, active_idx: int, on_pick: Callable) -> void:
	_add_section_label(title)
	var row := GridContainer.new()
	row.columns = 3
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	for i in range(palette.size()):
		var entry: Dictionary = palette[i]
		var col: Color = entry.get("color", Color.WHITE)
		var b := Button.new()
		b.text = str(entry.get("name", "?"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_size_override("font_size", 14)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.darkened(0.10)
		sb.corner_radius_top_left = 10
		sb.corner_radius_top_right = 10
		sb.corner_radius_bottom_left = 10
		sb.corner_radius_bottom_right = 10
		sb.border_width_left = 3 if i == active_idx else 1
		sb.border_width_right = 3 if i == active_idx else 1
		sb.border_width_top = 3 if i == active_idx else 1
		sb.border_width_bottom = 3 if i == active_idx else 1
		sb.border_color = UIThemeHelper.COL_GOLD if i == active_idx else Color(1, 1, 1, 0.25)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		var lum := col.r * 0.299 + col.g * 0.587 + col.b * 0.114
		b.add_theme_color_override("font_color", Color(0.08, 0.08, 0.09) if lum > 0.62 else Color(0.96, 0.96, 0.96))
		var idx_cap := i
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			on_pick.call(idx_cap)
		)
		row.add_child(b)
	_content_box.add_child(row)

func _equip_in_fitting_room(category: String, idx: int) -> bool:
	var res := RoleplayManager.equip_owned_wardrobe_item(category, idx, true)
	var ok := bool(res.get("ok", false))
	if ok:
		_load_from_current_profile()
		_set_status("Penampilan diperbarui!")
	else:
		_set_status(str(res.get("error", "Gagal mengganti penampilan.")))
	return ok

func _rebuild_wardrobe_catalog() -> void:
	if _wardrobe_cat_list == null:
		return
	for c: Node in _wardrobe_cat_list.get_children():
		c.queue_free()
	for t: Dictionary in TABS:
		var tid := str(t["id"])
		if tid == "profil":
			continue
		var b := Button.new()
		b.text = str(t["label"]).to_upper()
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 14)
		UIThemeHelper.style_button(b, tid == _active_tab)
		var focus_zone := str(t["focus"])
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_active_tab = tid
			_rebuild_wardrobe_catalog()
			_rebuild_wardrobe_table()
			emit_signal("focus_requested", focus_zone)
		)
		_wardrobe_cat_list.add_child(b)

func _rebuild_wardrobe_table() -> void:
	if _wardrobe_table_rows == null:
		return
	for c: Node in _wardrobe_table_rows.get_children():
		c.queue_free()
	var cat_title := _active_tab.to_upper()
	if _wardrobe_right_title != null:
		_wardrobe_right_title.text = "KOLEKSI %s YANG DIMILIKI" % cat_title

	var owned_count := 0
	var total_extra := 0
	match _active_tab:
		"rambut":
			var hair_items := WardrobeCatalog.get_hair_styles_for_gender(_gender)
			owned_count += _append_owned_rows("hair_style", "Model", hair_items, _hair_style_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("hair_style", idx)
				_rebuild_wardrobe_table()
			)
			owned_count += _append_owned_rows("hair_color", "Warna", WardrobeCatalog.HAIR_COLORS, _hair_color_idx, true, func(idx: int) -> void:
				_equip_in_fitting_room("hair_color", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = (hair_items.size() - 1) + (WardrobeCatalog.HAIR_COLORS.size() - 1)
		"baju":
			owned_count += _append_owned_rows("shirt_style", "Model", WardrobeCatalog.SHIRT_STYLES, _shirt_style_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("shirt_style", idx)
				_rebuild_wardrobe_table()
			)
			owned_count += _append_owned_rows("shirt_color", "Warna", WardrobeCatalog.SHIRT_COLORS, _shirt_color_idx, true, func(idx: int) -> void:
				_equip_in_fitting_room("shirt_color", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = (WardrobeCatalog.SHIRT_STYLES.size() - 1) + (WardrobeCatalog.SHIRT_COLORS.size() - 1)
		"celana":
			owned_count += _append_owned_rows("pants_style", "Model", WardrobeCatalog.PANTS_STYLES, _pants_style_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("pants_style", idx)
				_rebuild_wardrobe_table()
			)
			owned_count += _append_owned_rows("pants_color", "Warna", WardrobeCatalog.PANTS_COLORS, _pants_color_idx, true, func(idx: int) -> void:
				_equip_in_fitting_room("pants_color", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = (WardrobeCatalog.PANTS_STYLES.size() - 1) + (WardrobeCatalog.PANTS_COLORS.size() - 1)
		"sepatu":
			owned_count += _append_owned_rows("shoe_style", "Model", WardrobeCatalog.SHOE_STYLES, _shoe_style_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("shoe_style", idx)
				_rebuild_wardrobe_table()
			)
			owned_count += _append_owned_rows("shoe_color", "Warna", WardrobeCatalog.SHOE_COLORS, _shoe_color_idx, true, func(idx: int) -> void:
				_equip_in_fitting_room("shoe_color", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = (WardrobeCatalog.SHOE_STYLES.size() - 1) + (WardrobeCatalog.SHOE_COLORS.size() - 1)
		"kacamata":
			owned_count += _append_owned_rows("glasses", "Aksesori", WardrobeCatalog.GLASSES_STYLES, _glasses_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("glasses", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = WardrobeCatalog.GLASSES_STYLES.size() - 1
		"topi":
			owned_count += _append_owned_rows("hat", "Aksesori", WardrobeCatalog.HAT_STYLES, _hat_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("hat", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = WardrobeCatalog.HAT_STYLES.size() - 1
		"tas":
			owned_count += _append_owned_rows("bag", "Aksesori", WardrobeCatalog.BAG_STYLES, _bag_idx, false, func(idx: int) -> void:
				_equip_in_fitting_room("bag", idx)
				_rebuild_wardrobe_table()
			)
			total_extra = WardrobeCatalog.BAG_STYLES.size() - 1

	var base_default_count := 2 if _active_tab in ["rambut", "baju", "celana", "sepatu"] else 1
	if owned_count <= base_default_count and total_extra > 0:
		var hint := Label.new()
		hint.text = "Belum ada item tambahan di kategori ini. Kunjungi Toko Pakaian & Aksesoris untuk membeli koleksi baru."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		_wardrobe_table_rows.add_child(hint)

func _append_owned_rows(category: String, kind_label: String, items: Array, active_idx: int, is_color: bool, on_pick: Callable) -> int:
	var added := 0
	var prof := GameManager.current_profile
	for i in range(items.size()):
		if not WardrobeCatalog.is_owned(prof, category, i):
			continue
		added += 1
		var entry: Dictionary = items[i]
		var is_active := (i == active_idx)
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(
			Color(0.11, 0.16, 0.24, 0.92) if is_active else Color(0.08, 0.11, 0.17, 0.85),
			UIThemeHelper.COL_GOLD if is_active else Color(1, 1, 1, 0.12),
			8,
			2 if is_active else 1
		))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var name_box := HBoxContainer.new()
		name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_box.add_theme_constant_override("separation", 8)
		if is_color:
			var swatch := ColorRect.new()
			swatch.color = entry.get("color", Color.WHITE)
			swatch.custom_minimum_size = Vector2(22, 22)
			swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			name_box.add_child(swatch)
		var lbl_name := Label.new()
		lbl_name.text = str(entry.get("name", "?"))
		lbl_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_name.add_theme_font_size_override("font_size", 14)
		lbl_name.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD if is_active else UIThemeHelper.COL_TEXT_PRIMARY)
		name_box.add_child(lbl_name)
		row.add_child(name_box)

		var lbl_kind := Label.new()
		lbl_kind.text = kind_label
		lbl_kind.custom_minimum_size = Vector2(96, 0)
		lbl_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_kind.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_kind.add_theme_font_size_override("font_size", 13)
		lbl_kind.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		row.add_child(lbl_kind)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(118, 36)
		act_btn.add_theme_font_size_override("font_size", 13)
		if is_active:
			act_btn.text = "DIPAKAI"
			act_btn.disabled = true
			UIThemeHelper.style_button(act_btn, true)
		else:
			act_btn.text = "PAKAI"
			UIThemeHelper.style_button(act_btn, false)
			var idx_cap := i
			act_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_click()
				on_pick.call(idx_cap)
			)
		row.add_child(act_btn)
		row_panel.add_child(row)
		_wardrobe_table_rows.add_child(row_panel)
	return added

func _on_save_pressed() -> void:
	AudioManager.play_ui_click()
	if _draft_mode:
		var clean_name := _draft_name.strip_edges()
		if clean_name.length() < 2:
			clean_name = "Warga %d" % (GameManager.get_character_slots().size() + 1)
		if GameManager.create_character_slot(clean_name, _draft_gender, _draft_skin_idx):
			_draft_mode = false
			_draft_profile = null
			_load_from_current_profile()
			_rebuild_slot_bar()
			_rebuild_tab_content()
			btn_save.text = "TUTUP"
			_set_status("Karakter '%s' dibuat & penampilan terkunci! Ganti gaya di Toko Pakaian." % clean_name)
		else:
			_set_status("Slot karakter sudah penuh.")
		return
	emit_signal("focus_requested", "full")
	visible = false
	emit_signal("closed")
