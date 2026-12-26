class_name InteractableObject
extends Area3D

## Komponen interaksi dunia untuk bangku (Sit), papan informasi, pintu, dan titik kerja (Phase 7).

enum InteractType {
	INFO,
	SIT_BENCH,
	CLIMB_LADDER,
	ENTER_VEHICLE,
}

@export var interact_type: InteractType = InteractType.INFO
@export var prompt_label: String = "Interaksi"
@export var info_title: String = "Info Kota"
@export_multiline var info_message: String = ""
@export var seat_offset: Vector3 = Vector3(0, 0.48, 0.05)
@export var seat_exit_offset: Vector3 = Vector3(0, 0.1, 0.85)
@export var climb_facing_dir: Vector3 = Vector3(0, 0, -1)
var target_vehicle: Node = null

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = true
	monitorable = true
	if interact_type == InteractType.CLIMB_LADDER:
		add_to_group("climbable")
	else:
		add_to_group("interactable")

func get_seat_global_transform() -> Transform3D:
	var t := global_transform
	t.origin = global_transform * seat_offset
	return t

func get_seat_exit_position() -> Vector3:
	return global_transform * seat_exit_offset
