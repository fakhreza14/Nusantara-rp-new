class_name AutoSlidingDoor
extends Node3D

## Pintu kaca ganda berengsel dua arah untuk Toko Pakaian Nusantara:
## - Mendeteksi karakter pemain pada collision_layer = 2 (bug lama hanya memantau layer 1).
## - Karakter dari luar (+Z): otomatis mengayun ke LUAR (+90°/-90° menghadap +Z).
## - Karakter dari dalam / terdorong (Z <= 0): langsung mengayun ke DALAM (menghadap -Z).
## - Melepas benturan daun pintu saat mulai membuka agar karakter tidak pernah tersangkut.
## - `_process` otomatis dimatikan ketika pintu sudah tertutup rapat & diam.

@export var max_swing_deg: float = 90.0
@export var swing_speed: float = 4.2
@export var close_delay: float = 0.6

var _left_hinge: Node3D = null
var _right_hinge: Node3D = null
var _leaf_bodies: Array[CollisionObject3D] = []
var _angle: float = 0.0        # -1.0 = terbuka ke dalam (-Z), 0.0 = tertutup, +1.0 = terbuka ke luar (+Z)
var _target_angle: float = 0.0
var _occupants: int = 0
var _close_timer: float = 0.0
var _collision_active: bool = true

func setup(
	left_hinge: Node3D,
	right_hinge: Node3D,
	trigger_size: Vector3 = Vector3(4.6, 3.2, 5.4),
	leaf_bodies: Array[CollisionObject3D] = []
) -> void:
	_left_hinge = left_hinge
	_right_hinge = right_hinge
	_leaf_bodies = leaf_bodies

	var area := Area3D.new()
	area.name = "DoorTriggerArea"
	area.collision_layer = 0
	area.collision_mask = 2 # PlayerCharacter berada di collision_layer = 2
	area.monitoring = true
	area.monitorable = false
	area.position = Vector3(0.0, trigger_size.y * 0.5, 0.0)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = trigger_size
	cs.shape = box
	area.add_child(cs)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)
	_set_leaf_collision(true)
	set_process(false)

func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		_occupants += 1
		_close_timer = 0.0
		if _occupants == 1 or is_zero_approx(_target_angle):
			var local_pos := to_local(body.global_position)
			# Z > 0 = datang dari luar toko (ayun ke luar); Z <= 0 = dari dalam / mendorong (ayun ke dalam)
			_target_angle = 1.0 if local_pos.z > 0.0 else -1.0
		set_process(true)

func _on_body_exited(body: Node3D) -> void:
	if body is CharacterBody3D:
		_occupants = maxi(0, _occupants - 1)
		if _occupants == 0:
			_close_timer = close_delay
			set_process(true)

func _set_leaf_collision(enabled: bool) -> void:
	if _collision_active == enabled:
		return
	_collision_active = enabled
	for sb: CollisionObject3D in _leaf_bodies:
		if is_instance_valid(sb):
			sb.collision_layer = 1 if enabled else 0

func _process(delta: float) -> void:
	if _occupants == 0 and _close_timer > 0.0:
		_close_timer = maxf(0.0, _close_timer - delta)
		if _close_timer <= 0.0:
			_target_angle = 0.0

	_angle = move_toward(_angle, _target_angle, delta * swing_speed)
	var s := signf(_angle)
	var a := absf(_angle)
	var eased := s * (a * a * (3.0 - 2.0 * a))
	var rad := deg_to_rad(max_swing_deg) * eased

	# Poros kiri di x = -1.58 (daun mengarah ke +X): rotasi -rad mengayun ke luar (+Z), +rad ke dalam (-Z)
	if _left_hinge != null:
		_left_hinge.rotation.y = -rad
	# Poros kanan di x = +1.58 (daun mengarah ke -X): rotasi +rad mengayun ke luar (+Z), -rad ke dalam (-Z)
	if _right_hinge != null:
		_right_hinge.rotation.y = rad

	if a > 0.12:
		_set_leaf_collision(false)
	elif a <= 0.02 and is_zero_approx(_target_angle):
		_set_leaf_collision(true)

	if _occupants == 0 and _close_timer <= 0.0 and is_equal_approx(_angle, _target_angle):
		if is_zero_approx(_target_angle):
			_set_leaf_collision(true)
		set_process(false)
