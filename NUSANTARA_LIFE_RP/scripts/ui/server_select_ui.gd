class_name NusantaraServerSelectPanel
extends PanelContainer

## Panel Pemilihan Server Regional Nusantara Life RP.

signal closed

@onready var btn_close: Button = $Margin/VBox/HeaderRow/BtnClose
@onready var server_list_box: VBoxContainer = $Margin/VBox/ScrollContainer/ServerList

func _ready() -> void:
	add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(UIThemeHelper.COL_PANEL, UIThemeHelper.COL_GOLD, 18, 2))
	UIThemeHelper.style_button(btn_close, false)
	TouchScrollHelper.attach($Margin/VBox/ScrollContainer as ScrollContainer, false)
	btn_close.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		emit_signal("closed")
	)

func open_panel() -> void:
	_populate_servers()
	visible = true

func _populate_servers() -> void:
	for child in server_list_box.get_children():
		child.queue_free()

	var current_id := str(GameManager.selected_server.get("id", "id_jkt_01"))
	for srv: Dictionary in ServerConfig.get_server_list():
		var card := PanelContainer.new()
		var is_selected := str(srv["id"]) == current_id
		card.add_theme_stylebox_override(
			"panel",
			UIThemeHelper.make_panel_style(
				UIThemeHelper.COL_CARD,
				UIThemeHelper.COL_GOLD if is_selected else UIThemeHelper.COL_BORDER,
				14,
				2
			)
		)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_col)

		var name_lbl := Label.new()
		name_lbl.text = str(srv["name"])
		name_lbl.add_theme_font_size_override("font_size", 22)
		name_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_GOLD if is_selected else UIThemeHelper.COL_TEXT_PRIMARY)
		info_col.add_child(name_lbl)

		var meta_lbl := Label.new()
		meta_lbl.text = "%s  •  %s  •  Kapasitas %d Pemain" % [srv["region"], srv["mode"], int(srv["capacity"])]
		meta_lbl.add_theme_font_size_override("font_size", 16)
		meta_lbl.add_theme_color_override("font_color", UIThemeHelper.COL_TEXT_MUTED)
		info_col.add_child(meta_lbl)

		var status_lbl := Label.new()
		status_lbl.text = "Status: %s" % srv["status"]
		status_lbl.add_theme_font_size_override("font_size", 15)
		status_lbl.add_theme_color_override("font_color", Color(0.95, 0.72, 0.32))
		info_col.add_child(status_lbl)

		var pick_btn := Button.new()
		pick_btn.text = "TERPILIH" if is_selected else "PILIH SERVER"
		pick_btn.custom_minimum_size = Vector2(180, 56)
		pick_btn.add_theme_font_size_override("font_size", 18)
		UIThemeHelper.style_button(pick_btn, is_selected)

		var captured_srv: Dictionary = srv
		pick_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			GameManager.select_server(captured_srv)
			_populate_servers()
		)
		row.add_child(pick_btn)
		server_list_box.add_child(card)
