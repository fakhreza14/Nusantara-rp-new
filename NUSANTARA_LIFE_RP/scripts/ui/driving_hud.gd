class_name NusantaraDrivingHUD
extends Control

## HUD Mengemudi Android: Pedal Gas & Rem/Mundur multi-touch, Tombol Kemudi Kiri/Kanan,
## Speedometer KM/H, Indikator Gigi, RPM bar, Kondisi Mesin, Lampu, Sein/Hazard,
## Pintu & Bagasi Interaktif, Kamera Luar/Kabin, dan Keluar Kendaraan.

signal exit_requested
signal refuel_requested

@onready var steer_left_btn: NusantaraTouchPadButton = $SteerLeftBtn
@onready var steer_right_btn: NusantaraTouchPadButton = $SteerRightBtn
@onready var brake_btn: NusantaraTouchPadButton = $BrakeBtn
@onready var gas_btn: NusantaraTouchPadButton = $GasBtn

@onready var cam_zone: Control = $DriveCameraSwipeZone

@onready var speedo_panel: PanelContainer = $SpeedoPanel
@onready var vehicle_name_lbl: Label = $SpeedoPanel/VBox/VehicleNameLabel
@onready var speed_lbl: Label = $SpeedoPanel/VBox/MetricsRow/SpeedLabel
@onready var gear_lbl: Label = $SpeedoPanel/VBox/MetricsRow/GearLabel
@onready var rpm_bar: ProgressBar = $SpeedoPanel/VBox/RpmBar
@onready var cond_lbl: Label = $SpeedoPanel/VBox/VehConditionLabel

@onready var btn_lights: Button = $TopActions/BtnLights
@onready var btn_cam: Button = $TopActions/BtnCamera
@onready var btn_exit_veh: Button = $TopActions/BtnExitVehicle

@onready var btn_turn_left: Button = $SubActions/BtnTurnLeft
@onready var btn_hazard: Button = $SubActions/BtnHazard
@onready var btn_turn_right: Button = $SubActions/BtnTurnRight
@onready var btn_doors: Button = $SubActions/BtnDoors
@onready var btn_trunk: Button = $SubActions/BtnTrunk

var _vehicle: NusantaraVehicle = null
var _cam_finger_idx: int = -1
var _cam_mouse_down: bool = false
var _fuel_lbl: Label = null
var _btn_refuel_spbu: Button = null
var _last_fuel_pct: int = -1
var _last_hp_bucket: int = -1

func _ready() -> void:
	speedo_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(Color(0.05, 0.07, 0.11, 0.62), UIThemeHelper.COL_GOLD_SOFT, 16, 2))
	UIThemeHelper.style_touch_button(btn_lights, true)
	UIThemeHelper.style_touch_button(btn_cam, false)
	UIThemeHelper.style_touch_button(btn_exit_veh, false, true)

	UIThemeHelper.style_touch_button(btn_turn_left, false)
	UIThemeHelper.style_touch_button(btn_hazard, false)
	UIThemeHelper.style_touch_button(btn_turn_right, false)
	UIThemeHelper.style_touch_button(btn_doors, false)
	UIThemeHelper.style_touch_button(btn_trunk, false)

	cam_zone.gui_input.connect(_on_cam_zone_input)
	btn_lights.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			var on := _vehicle.toggle_headlights()
			UIThemeHelper.style_touch_button(btn_lights, on)
	)
	btn_cam.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			var mode := _vehicle.toggle_camera_mode()
			_sync_camera_button(mode)
	)
	btn_exit_veh.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		emit_signal("exit_requested")
	)

	btn_turn_left.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			_vehicle.toggle_turn_left()
	)
	btn_hazard.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			_vehicle.toggle_hazard()
	)
	btn_turn_right.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			_vehicle.toggle_turn_right()
	)
	btn_doors.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			_vehicle.toggle_doors()
	)
	btn_trunk.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if _vehicle != null:
			_vehicle.toggle_trunk()
	)

	# Indikator BBM & Tombol Isi BBM SPBU (dibuat dinamis agar .tscn tetap stabil)
	var vbox: Node = speedo_panel.get_node_or_null("VBox")
	if vbox != null:
		_fuel_lbl = Label.new()
		_fuel_lbl.name = "FuelLabel"
		_fuel_lbl.text = "BBM: 100%"
		_fuel_lbl.add_theme_font_size_override("font_size", 13)
		_fuel_lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.24, 1.0))
		vbox.add_child(_fuel_lbl)

	var sub_actions: Node = get_node_or_null("SubActions")
	if sub_actions != null:
		_btn_refuel_spbu = Button.new()
		_btn_refuel_spbu.name = "BtnRefuelSPBU"
		_btn_refuel_spbu.text = "ISI BBM (40K)"
		_btn_refuel_spbu.custom_minimum_size = Vector2(118.0, 38.0)
		_btn_refuel_spbu.visible = false
		UIThemeHelper.style_touch_button(_btn_refuel_spbu, true)
		_btn_refuel_spbu.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			emit_signal("refuel_requested")
		)
		sub_actions.add_child(_btn_refuel_spbu)

func set_near_spbu(is_near: bool) -> void:
	if _btn_refuel_spbu != null:
		_btn_refuel_spbu.visible = is_near

func _exit_tree() -> void:
	if _vehicle != null and is_instance_valid(_vehicle):
		if _vehicle.telemetry_updated.is_connected(_on_telemetry_updated):
			_vehicle.telemetry_updated.disconnect(_on_telemetry_updated)
		if _vehicle.vehicle_status_updated.is_connected(_on_vehicle_status_updated):
			_vehicle.vehicle_status_updated.disconnect(_on_vehicle_status_updated)

func bind_vehicle(veh: NusantaraVehicle) -> void:
	if _vehicle != null and is_instance_valid(_vehicle):
		if _vehicle.telemetry_updated.is_connected(_on_telemetry_updated):
			_vehicle.telemetry_updated.disconnect(_on_telemetry_updated)
		if _vehicle.vehicle_status_updated.is_connected(_on_vehicle_status_updated):
			_vehicle.vehicle_status_updated.disconnect(_on_vehicle_status_updated)

	_cam_finger_idx = -1
	_cam_mouse_down = false
	_last_fuel_pct = -1
	_last_hp_bucket = -1
	_vehicle = veh
	if _vehicle != null:
		vehicle_name_lbl.text = _vehicle.get_display_name()
		speed_lbl.text = "0 KM/H"
		gear_lbl.text = "N"
		rpm_bar.value = 15.0
		var cam_mode := _vehicle.vehicle_camera.mode if _vehicle.vehicle_camera != null else NusantaraVehicleCamera.CamMode.CHASE
		_sync_camera_button(cam_mode)
		UIThemeHelper.style_touch_button(btn_lights, true)
		btn_doors.visible = _vehicle.has_doors()
		btn_trunk.visible = _vehicle.has_trunk()
		_vehicle.telemetry_updated.connect(_on_telemetry_updated)
		_vehicle.vehicle_status_updated.connect(_on_vehicle_status_updated)
		_on_vehicle_status_updated(_vehicle.get_health(), _vehicle.get_turn_signal(), false, _vehicle.is_doors_open(), _vehicle.is_trunk_open())

func _sync_camera_button(mode: int) -> void:
	var in_cabin := (mode == NusantaraVehicleCamera.CamMode.INTERIOR)
	btn_cam.text = "KAMERA KABIN" if in_cabin else "KAMERA LUAR"
	UIThemeHelper.style_touch_button(btn_cam, in_cabin)

func _physics_process(_delta: float) -> void:
	if not visible or _vehicle == null:
		return
	var throttle := 1.0 if gas_btn.is_held else 0.0
	var brake_val := 1.0 if brake_btn.is_held else 0.0
	var steer := 0.0
	if steer_left_btn.is_held:
		steer += 1.0
	if steer_right_btn.is_held:
		steer -= 1.0

	# Dukungan keyboard cadangan untuk pengujian emulator
	if Input.is_action_pressed("ui_up"):
		throttle = 1.0
	if Input.is_action_pressed("ui_down"):
		brake_val = 1.0
	if Input.is_action_pressed("ui_left"):
		steer += 1.0
	if Input.is_action_pressed("ui_right"):
		steer -= 1.0

	_vehicle.set_drive_inputs(throttle, brake_val, clampf(steer, -1.0, 1.0))
	if _fuel_lbl != null:
		var f_pct := roundi(_vehicle.get_fuel())
		if f_pct != _last_fuel_pct:
			_last_fuel_pct = f_pct
			if f_pct <= 0:
				_fuel_lbl.text = "BBM HABIS! (Ke SPBU)"
				_fuel_lbl.add_theme_color_override("font_color", Color(0.96, 0.28, 0.26, 1.0))
			elif f_pct < 20:
				_fuel_lbl.text = "BBM: %d%% (Rendah)" % f_pct
				_fuel_lbl.add_theme_color_override("font_color", Color(0.98, 0.56, 0.16, 1.0))
			else:
				_fuel_lbl.text = "BBM: %d%%" % f_pct
				_fuel_lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.24, 1.0))

func _on_telemetry_updated(speed_kmh: int, gear_label: String, rpm_norm: float) -> void:
	speed_lbl.text = "%d KM/H" % speed_kmh
	gear_lbl.text = gear_label
	rpm_bar.value = rpm_norm * 100.0

func _on_vehicle_status_updated(veh_hp: float, signal_mode: int, blink_on: bool, doors_open: bool, trunk_open: bool) -> void:
	var hp_i := roundi(veh_hp)
	cond_lbl.text = "Kondisi Mesin: %d%%" % hp_i
	var hp_bucket := 0 if veh_hp < 35.0 else (1 if veh_hp < 65.0 else 2)
	if hp_bucket != _last_hp_bucket:
		_last_hp_bucket = hp_bucket
		if hp_bucket == 0:
			cond_lbl.add_theme_color_override("font_color", Color(0.95, 0.30, 0.28, 1.0))
		elif hp_bucket == 1:
			cond_lbl.add_theme_color_override("font_color", Color(0.96, 0.72, 0.16, 1.0))
		else:
			cond_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 0.72, 1.0))

	var l_lit := blink_on and (signal_mode == NusantaraVehicle.TurnSignal.LEFT or signal_mode == NusantaraVehicle.TurnSignal.HAZARD)
	var r_lit := blink_on and (signal_mode == NusantaraVehicle.TurnSignal.RIGHT or signal_mode == NusantaraVehicle.TurnSignal.HAZARD)
	var h_lit := blink_on and (signal_mode == NusantaraVehicle.TurnSignal.HAZARD)
	UIThemeHelper.style_touch_button(btn_turn_left, l_lit)
	UIThemeHelper.style_touch_button(btn_turn_right, r_lit)
	UIThemeHelper.style_touch_button(btn_hazard, h_lit, signal_mode == NusantaraVehicle.TurnSignal.HAZARD and not h_lit)

	btn_doors.text = "TUTUP PINTU" if doors_open else "PINTU"
	UIThemeHelper.style_touch_button(btn_doors, doors_open)
	btn_trunk.text = "TUTUP BGS" if trunk_open else "BAGASI"
	UIThemeHelper.style_touch_button(btn_trunk, trunk_open)

func _on_cam_zone_input(event: InputEvent) -> void:
	if _vehicle == null:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _cam_finger_idx == -1:
			_cam_finger_idx = st.index
		elif not st.pressed and st.index == _cam_finger_idx:
			_cam_finger_idx = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _cam_finger_idx:
			_vehicle.add_camera_look(sd.relative)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == -1:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_cam_mouse_down = mb.pressed
	elif event is InputEventMouseMotion and _cam_mouse_down:
		var mm := event as InputEventMouseMotion
		if mm.device == -1:
			return
		_vehicle.add_camera_look(mm.relative)
