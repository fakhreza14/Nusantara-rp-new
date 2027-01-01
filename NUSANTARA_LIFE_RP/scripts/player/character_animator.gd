class_name CharacterAnimator
extends Node3D

## Sistem Karakter Manusia 3D Realistis (17-Bone Skeleton3D + Anatomi SurfaceTool + Hook .GLB):
## - Mendukung pemuatan otomatis model .glb realistis jika tersedia di res://assets/models/characters/
## - Jika memakai generator internal: membangun tubuh manusia proporsional (17 tulang: Pinggul, Pinggang,
##   Dada, Leher, Kepala, Lengan Atas, Siku/Lengan Bawah, Tangan, Paha, Betis, Engkel/Kaki),
##   wajah terpahat (rahang, pipi, hidung, bibir, mata berlapis, alis, telinga), rambut 3D,
##   pakaian bertekstur kain & lipatan, serta sneakers berdetail.
## - Animasi skeletal dengan counter-twist bahu-pinggul, tekukan siku & pergelangan kaki natural, serta blending halus.

const EXTERNAL_MALE_GLB := "res://assets/models/characters/base_male.glb"
const EXTERNAL_FEMALE_GLB := "res://assets/models/characters/base_female.glb"

const SKIN_TONES: Array = [
	Color(0.91, 0.75, 0.64),
	Color(0.77, 0.56, 0.41),
	Color(0.62, 0.41, 0.28),
	Color(0.41, 0.26, 0.18),
]

const SHIRT_COLORS: Array = [
	Color(0.62, 0.39, 0.14),
	Color(0.13, 0.28, 0.48),
	Color(0.14, 0.36, 0.26),
	Color(0.54, 0.16, 0.18),
	Color(0.14, 0.15, 0.18),
]

const PANTS_COLORS: Array = [
	Color(0.12, 0.16, 0.22),
	Color(0.24, 0.22, 0.18),
	Color(0.08, 0.09, 0.11),
	Color(0.22, 0.30, 0.39),
]

const HAIR_COLORS: Array = [
	Color(0.06, 0.05, 0.05),
	Color(0.18, 0.12, 0.09),
	Color(0.36, 0.25, 0.15),
]

static var _shared_fabric_norm: NoiseTexture2D = null
static var _shared_skin_norm: NoiseTexture2D = null
static var _shared_leather_norm: NoiseTexture2D = null
static var _shared_shoe_mat: StandardMaterial3D = null
static var _shared_sole_mat: StandardMaterial3D = null
static var _shared_belt_mat: StandardMaterial3D = null
static var _shared_buckle_mat: StandardMaterial3D = null
static var _shared_eye_white_mat: StandardMaterial3D = null
static var _shared_iris_mat: StandardMaterial3D = null
static var _shared_pupil_mat: StandardMaterial3D = null

var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var state_machine: AnimationNodeStateMachinePlayback

var _skin_mat := StandardMaterial3D.new()
var _lip_mat := StandardMaterial3D.new()
var _shirt_mat := StandardMaterial3D.new()
var _shirt_trim_mat := StandardMaterial3D.new()
var _pants_mat := StandardMaterial3D.new()
var _hair_mat := StandardMaterial3D.new()
var _shoe_mat: StandardMaterial3D
var _sole_mat: StandardMaterial3D
var _belt_mat: StandardMaterial3D
var _buckle_mat: StandardMaterial3D
var _eye_white_mat: StandardMaterial3D
var _iris_mat: StandardMaterial3D
var _pupil_mat: StandardMaterial3D

var _current_anim: String = ""
var _current_sm_state: String = "idle"
var _using_external_glb: bool = false
var _ext_procedural_rig: bool = false
var _ext_anim_speed: float = 1.0
var _ext_phase: float = 0.0
var _ext_gait_phase: float = 0.0
var _ext_state_time: float = 0.0
var _ext_model_scale: float = 1.0
var _ext_skel_to_char_basis: Basis = Basis.IDENTITY
var _ext_bones: Dictionary = {}
var _ext_rest_rot: Dictionary = {}
var _ext_rest_pos: Dictionary = {}
var _ext_arm_drop_l: float = 0.0
var _ext_arm_drop_r: float = 0.0
var _ext_thigh_len: float = 0.44
var _ext_calf_len: float = 0.43
var _ext_torso_offset_char: Vector3 = Vector3.ZERO
var _ext_shirt_size: Vector3 = Vector3(0.56, 0.56, 0.32)
var _ext_cur_hip_y: float = 0.0
var _ext_cur_eulers: Dictionary = {}
var _ext_shirt_base_nodes: Array[Node3D] = []
var _ext_pants_base_nodes: Array[Node3D] = []
var _ext_extra_attachments: Array[Node] = []
var _ext_pose_g_basis: Dictionary = {}
var _ext_skin_mats: Array[StandardMaterial3D] = []
var _loaded_base_gender: String = ""
var _external_base_node: Node = null
var _is_female: bool = false
var _hair_style_nodes: Array[Node3D] = []
var _hair_long_back: MeshInstance3D = null
var _shirt_collar_nodes: Array[Node3D] = []
var _hoodie_nodes: Array[Node3D] = []
var _vest_nodes: Array[Node3D] = []
var _cargo_pocket_nodes: Array[Node3D] = []
var _shin_meshes: Array[MeshInstance3D] = []
var _shoe_style_nodes: Dictionary = {"sneakers": [], "boots": [], "loafers": [], "sandals": []}
var _glasses_nodes: Array[Node3D] = []
var _hat_nodes: Array[Node3D] = []
var _bag_nodes: Array[Node3D] = []
var _custom_glb_overrides: Dictionary = {}
var _torso_root: Node3D = null
var _chest_attach: Node3D = null
var _head_attach: Node3D = null
var _hips_attach: Node3D = null
var _foot_attach_l: BoneAttachment3D = null
var _foot_attach_r: BoneAttachment3D = null
var _police_gear_nodes: Array[Node3D] = []
var _nurse_gear_nodes: Array[Node3D] = []
var _active_uniform: String = ""
var _pistol_root: Node3D = null
var _muzzle_marker: Node3D = null
var _muzzle_flash_mesh: MeshInstance3D = null
var _muzzle_flash_timer: float = 0.0
var _look_pitch_rad: float = 0.0
var _blink_timer: float = 2.8
var _last_blink_closed: bool = false
var _eye_nodes: Array[Node3D] = []
var _spawn_fade_timer: float = 0.0
var _spawn_fade_duration: float = 1.4
var _spawn_fade_active: bool = false
var _spawn_fade_meshes: Array[GeometryInstance3D] = []
var _base_local_y_captured: bool = false
var _base_local_y: float = 0.0
var _faint_tilt_blend: float = 0.0

var _bone_hips: int = -1
var _bone_spine: int = -1
var _bone_chest: int = -1
var _neck_idx: int = -1
var _bone_head: int = -1
var _bone_arm_l: int = -1
var _bone_fore_l: int = -1
var _bone_arm_r: int = -1
var _bone_fore_r: int = -1
var _bone_thigh_l: int = -1
var _bone_shin_l: int = -1
var _bone_foot_l: int = -1
var _bone_thigh_r: int = -1
var _bone_shin_r: int = -1
var _bone_foot_r: int = -1

var _jump_phase_name: String = ""
var _jump_vert_vel: float = 0.0
var _jump_horiz_norm: float = 0.0
var _jump_side_input: float = 0.0
var _jump_impact_norm: float = 0.0
var _jump_ground_dist: float = 2.0
var _jump_is_vault: bool = false
var _jump_time: float = 0.0
var _proc_blend: float = 0.0
var _last_delta: float = 0.016
var _drive_steer: float = 0.0
var _drive_throttle: float = 0.0
var _drive_brake: float = 0.0
var _life_time: float = 0.0
var _look_pitch_smooth: float = 0.0
var _turn_lean: float = 0.0
var _turn_lean_target: float = 0.0
var _move_speed_norm: float = 0.0

var follow_global_profile: bool = true
var _npc_appearance_locked: bool = false
var _distant_lod: bool = false

func _ready() -> void:
	_ensure_shared_textures()
	_setup_materials()
	if not _try_load_external_character(GameManager.current_profile):
		_build_skeleton_and_meshes()
		_build_animations()
		_build_animation_tree()
	if follow_global_profile and not _npc_appearance_locked:
		apply_profile(GameManager.current_profile)
		if not GameManager.profile_updated.is_connected(apply_profile):
			GameManager.profile_updated.connect(apply_profile)
		if RoleplayManager.is_on_duty and not RoleplayManager.active_uniform.is_empty():
			set_duty_uniform(RoleplayManager.active_uniform)
		if not RoleplayManager.duty_changed.is_connected(_on_roleplay_duty_changed):
			RoleplayManager.duty_changed.connect(_on_roleplay_duty_changed)
	_life_time = float(absi(get_instance_id()) % 1000) * 0.063
	play_animation("idle")

func _exit_tree() -> void:
	if GameManager.profile_updated.is_connected(apply_profile):
		GameManager.profile_updated.disconnect(apply_profile)
	if RoleplayManager.duty_changed.is_connected(_on_roleplay_duty_changed):
		RoleplayManager.duty_changed.disconnect(_on_roleplay_duty_changed)

func _on_roleplay_duty_changed(_job_id: String, on_duty: bool, uniform_id: String) -> void:
	if follow_global_profile and not _npc_appearance_locked:
		set_duty_uniform(uniform_id if on_duty else "")

func set_npc_appearance(skin_idx: int, shirt_col: Color, pants_col: Color, hair_idx: int, hair_col: Color, is_fem: bool) -> void:
	follow_global_profile = false
	_npc_appearance_locked = true
	if GameManager.profile_updated.is_connected(apply_profile):
		GameManager.profile_updated.disconnect(apply_profile)
	var p := PlayerProfile.new()
	p.skin_tone_index = skin_idx
	p.hair_style_index = hair_idx
	p.gender = "Wanita" if is_fem else "Pria"
	apply_profile(p)
	_shirt_mat.albedo_color = shirt_col
	_shirt_trim_mat.albedo_color = shirt_col.darkened(0.28)
	_pants_mat.albedo_color = pants_col
	_hair_mat.albedo_color = hair_col

static func _ensure_shared_textures() -> void:
	if _shared_fabric_norm == null:
		var n_fab := FastNoiseLite.new()
		n_fab.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n_fab.frequency = 0.55
		n_fab.fractal_octaves = 3
		_shared_fabric_norm = NoiseTexture2D.new()
		_shared_fabric_norm.width = 128
		_shared_fabric_norm.height = 128
		_shared_fabric_norm.seamless = true
		_shared_fabric_norm.as_normal_map = true
		_shared_fabric_norm.bump_strength = 2.2
		_shared_fabric_norm.noise = n_fab

	if _shared_skin_norm == null:
		var n_skin := FastNoiseLite.new()
		n_skin.noise_type = FastNoiseLite.TYPE_CELLULAR
		n_skin.frequency = 0.85
		n_skin.fractal_octaves = 2
		_shared_skin_norm = NoiseTexture2D.new()
		_shared_skin_norm.width = 96
		_shared_skin_norm.height = 96
		_shared_skin_norm.seamless = true
		_shared_skin_norm.as_normal_map = true
		_shared_skin_norm.bump_strength = 0.65
		_shared_skin_norm.noise = n_skin

	if _shared_leather_norm == null:
		var n_lth := FastNoiseLite.new()
		n_lth.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n_lth.frequency = 0.42
		n_lth.fractal_octaves = 3
		_shared_leather_norm = NoiseTexture2D.new()
		_shared_leather_norm.width = 96
		_shared_leather_norm.height = 96
		_shared_leather_norm.seamless = true
		_shared_leather_norm.as_normal_map = true
		_shared_leather_norm.bump_strength = 1.6
		_shared_leather_norm.noise = n_lth

func _setup_materials() -> void:
	var use_norm := follow_global_profile and SettingsManager.quality_preset >= GraphicsPresets.Quality.MEDIUM
	_skin_mat.roughness = 0.49
	_skin_mat.metallic = 0.0
	_skin_mat.normal_enabled = use_norm
	_skin_mat.normal_texture = _shared_skin_norm
	_skin_mat.normal_scale = 0.45

	_lip_mat.roughness = 0.38
	_lip_mat.metallic = 0.0

	_shirt_mat.roughness = 0.84
	_shirt_mat.metallic = 0.02
	_shirt_mat.normal_enabled = use_norm
	_shirt_mat.normal_texture = _shared_fabric_norm
	_shirt_mat.normal_scale = 0.9

	_shirt_trim_mat.roughness = 0.72
	_shirt_trim_mat.metallic = 0.06
	_shirt_trim_mat.normal_enabled = use_norm
	_shirt_trim_mat.normal_texture = _shared_fabric_norm

	_pants_mat.roughness = 0.88
	_pants_mat.metallic = 0.02
	_pants_mat.normal_enabled = use_norm
	_pants_mat.normal_texture = _shared_fabric_norm
	_pants_mat.normal_scale = 1.05

	_hair_mat.roughness = 0.56
	_hair_mat.metallic = 0.08

	if _shared_shoe_mat == null:
		_shared_shoe_mat = StandardMaterial3D.new()
		_shared_shoe_mat.albedo_color = Color(0.11, 0.12, 0.14)
		_shared_shoe_mat.roughness = 0.46
		_shared_shoe_mat.normal_enabled = true
		_shared_shoe_mat.normal_texture = _shared_leather_norm

		_shared_sole_mat = StandardMaterial3D.new()
		_shared_sole_mat.albedo_color = Color(0.84, 0.84, 0.82)
		_shared_sole_mat.roughness = 0.70

		_shared_belt_mat = StandardMaterial3D.new()
		_shared_belt_mat.albedo_color = Color(0.14, 0.09, 0.06)
		_shared_belt_mat.roughness = 0.42
		_shared_belt_mat.normal_enabled = true
		_shared_belt_mat.normal_texture = _shared_leather_norm

		_shared_buckle_mat = StandardMaterial3D.new()
		_shared_buckle_mat.albedo_color = Color(0.76, 0.74, 0.70)
		_shared_buckle_mat.metallic = 0.88
		_shared_buckle_mat.roughness = 0.22

		_shared_eye_white_mat = StandardMaterial3D.new()
		_shared_eye_white_mat.albedo_color = Color(0.92, 0.91, 0.90)
		_shared_eye_white_mat.roughness = 0.18

		_shared_iris_mat = StandardMaterial3D.new()
		_shared_iris_mat.albedo_color = Color(0.24, 0.15, 0.09)
		_shared_iris_mat.roughness = 0.12

		_shared_pupil_mat = StandardMaterial3D.new()
		_shared_pupil_mat.albedo_color = Color(0.03, 0.03, 0.04)
		_shared_pupil_mat.roughness = 0.05

	if follow_global_profile:
		_shoe_mat = StandardMaterial3D.new()
		_shoe_mat.albedo_color = Color(0.11, 0.12, 0.14)
		_shoe_mat.roughness = 0.46
		_shoe_mat.normal_enabled = use_norm
		_shoe_mat.normal_texture = _shared_leather_norm
	else:
		_shoe_mat = _shared_shoe_mat
	_sole_mat = _shared_sole_mat
	_belt_mat = _shared_belt_mat
	_buckle_mat = _shared_buckle_mat
	_eye_white_mat = _shared_eye_white_mat
	_iris_mat = _shared_iris_mat
	_pupil_mat = _shared_pupil_mat

func _find_bone_any(skel: Skeleton3D, candidates: Array[String]) -> int:
	return _find_ext_bone(skel, candidates)

func _make_bone_attach(skel: Skeleton3D, attach_name: String, candidates: Array[String], fallback_parent: Node3D) -> Node3D:
	var b_idx := _find_bone_any(skel, candidates)
	if skel != null and b_idx >= 0:
		var ba := BoneAttachment3D.new()
		ba.name = attach_name
		ba.bone_name = skel.get_bone_name(b_idx)
		skel.add_child(ba)
		return ba
	return fallback_parent

func _clear_external_base() -> void:
	for cat: String in _custom_glb_overrides.keys():
		var old_mod: Node = _custom_glb_overrides[cat]
		if is_instance_valid(old_mod):
			old_mod.queue_free()
	_custom_glb_overrides.clear()
	if _external_base_node != null and is_instance_valid(_external_base_node):
		_external_base_node.queue_free()
	_external_base_node = null
	_ext_extra_attachments.clear()
	_ext_shirt_base_nodes.clear()
	_ext_pants_base_nodes.clear()
	_hair_style_nodes.clear()
	_hair_long_back = null
	_shirt_collar_nodes.clear()
	_hoodie_nodes.clear()
	_vest_nodes.clear()
	_cargo_pocket_nodes.clear()
	_shin_meshes.clear()
	_shoe_style_nodes = {"sneakers": [], "boots": [], "loafers": [], "sandals": []}
	_glasses_nodes.clear()
	_hat_nodes.clear()
	_bag_nodes.clear()
	_using_external_glb = false
	_ext_procedural_rig = false
	_ext_bones.clear()
	_ext_rest_rot.clear()
	_ext_rest_pos.clear()
	_ext_cur_eulers.clear()
	_ext_cur_hip_y = 0.0
	_ext_pose_g_basis.clear()
	_ext_skin_mats.clear()
	_loaded_base_gender = ""

func _strip_imported_extras(root: Node) -> void:
	var to_remove: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Light3D or cur is Camera3D:
			to_remove.append(cur)
			continue
		for ch: Node in cur.get_children():
			stack.append(ch)
	for n: Node in to_remove:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.queue_free()

func _compute_relative_aabb(root: Node3D, exclude_nodes: Array[Node] = []) -> AABB:
	var has_bounds := false
	var min_v := Vector3(1e9, 1e9, 1e9)
	var max_v := Vector3(-1e9, -1e9, -1e9)
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var pair: Array = stack.pop_back()
		var node: Node = pair[0]
		var xf: Transform3D = pair[1]
		if exclude_nodes.has(node):
			continue
		var cur_xf := xf
		if node is Node3D and node != root:
			cur_xf = xf * (node as Node3D).transform
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.visible and mi.mesh != null:
				var ab := mi.get_aabb()
				for cx: float in [ab.position.x, ab.end.x]:
					for cy: float in [ab.position.y, ab.end.y]:
						for cz: float in [ab.position.z, ab.end.z]:
							var p := cur_xf * Vector3(cx, cy, cz)
							min_v.x = minf(min_v.x, p.x)
							min_v.y = minf(min_v.y, p.y)
							min_v.z = minf(min_v.z, p.z)
							max_v.x = maxf(max_v.x, p.x)
							max_v.y = maxf(max_v.y, p.y)
							max_v.z = maxf(max_v.z, p.z)
							has_bounds = true
		for ch: Node in node.get_children():
			stack.append([ch, cur_xf])
	if not has_bounds:
		return AABB()
	return AABB(min_v, max_v - min_v)

func _find_ext_bone(skel: Skeleton3D, candidates: Array[String]) -> int:
	if skel == null:
		return -1
	var bcount := skel.get_bone_count()
	var skip_tokens: Array[String] = ["twist", "thumb", "index", "middle", "ring", "pinky", "breast"]
	for cname: String in candidates:
		var exact := skel.find_bone(cname)
		if exact >= 0:
			return exact
	for cname: String in candidates:
		var low_c := cname.to_lower()
		for i in range(bcount):
			var bname := skel.get_bone_name(i).to_lower()
			if bname == low_c or bname.begins_with(low_c + "_") or bname.begins_with(low_c + ".") or bname.begins_with(low_c + ":"):
				return i
	for cname: String in candidates:
		var low_c := cname.to_lower()
		for i in range(bcount):
			var bname := skel.get_bone_name(i).to_lower()
			var skip := false
			for st: String in skip_tokens:
				if st in bname:
					skip = true
					break
			if not skip and low_c in bname:
				return i
	return -1

func _compute_node_to_root_basis(node: Node, root: Node) -> Basis:
	var b := Basis.IDENTITY
	var cur: Node = node
	while cur != null and cur != root:
		if cur is Node3D:
			b = (cur as Node3D).transform.basis * b
		cur = cur.get_parent()
	return b.orthonormalized()

func _collect_ext_skin_materials(root: Node) -> void:
	_ext_skin_mats.clear()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				for s_i in range(mi.mesh.get_surface_count()):
					var mat := mi.get_active_material(s_i)
					if mat is StandardMaterial3D:
						var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.roughness = clampf(dup.roughness, 0.45, 0.72)
						mi.set_surface_override_material(s_i, dup)
						_ext_skin_mats.append(dup)
		for ch: Node in cur.get_children():
			stack.append(ch)

func _setup_ext_procedural_rig(inst: Node, skel: Skeleton3D, target_gender: String = "Pria") -> bool:
	_ext_procedural_rig = false
	_ext_bones.clear()
	_ext_rest_rot.clear()
	_ext_rest_pos.clear()
	_ext_pose_g_basis.clear()
	if skel == null:
		return false
	var bone_map := {
		"pelvis": ["Hips", "Pelvis", "pelvis", "mixamorig:Hips"],
		"spine01": ["spine01", "Spine", "mixamorig:Spine"],
		"spine02": ["spine02", "Spine1", "mixamorig:Spine1"],
		"spine03": ["spine03", "Chest", "UpperChest", "Spine2", "mixamorig:Spine2"],
		"neck": ["neck", "Neck", "mixamorig:Neck"],
		"head": ["head", "Head", "mixamorig:Head"],
		"upperarm_l": ["upperarm_L", "UpperArm_L", "LeftArm", "mixamorig:LeftArm"],
		"lowerarm_l": ["lowerarm_L", "Forearm_L", "LeftForeArm", "mixamorig:LeftForeArm"],
		"upperarm_r": ["upperarm_R", "UpperArm_R", "RightArm", "mixamorig:RightArm"],
		"lowerarm_r": ["lowerarm_R", "Forearm_R", "RightForeArm", "mixamorig:RightForeArm"],
		"thigh_l": ["thigh_L", "Thigh_L", "LeftUpLeg", "mixamorig:LeftUpLeg"],
		"calf_l": ["calf_L", "Shin_L", "LeftLeg", "mixamorig:LeftLeg"],
		"foot_l": ["foot_L", "Foot_L", "LeftFoot", "mixamorig:LeftFoot"],
		"thigh_r": ["thigh_R", "Thigh_R", "RightUpLeg", "mixamorig:RightUpLeg"],
		"calf_r": ["calf_R", "Shin_R", "RightLeg", "mixamorig:RightLeg"],
		"foot_r": ["foot_R", "Foot_R", "RightFoot", "mixamorig:RightFoot"],
	}
	var found_core := 0
	for key: String in bone_map.keys():
		var cands: Array[String] = []
		for v in bone_map[key]:
			cands.append(str(v))
		var idx := _find_ext_bone(skel, cands)
		_ext_bones[key] = idx
		if idx >= 0 and key in ["pelvis", "thigh_l", "thigh_r", "upperarm_l", "upperarm_r"]:
			found_core += 1
	if found_core < 4:
		return false
	for bi in range(skel.get_bone_count()):
		_ext_rest_rot[bi] = skel.get_bone_rest(bi).basis.orthonormalized().get_rotation_quaternion()
		_ext_rest_pos[bi] = skel.get_bone_rest(bi).origin
	skel.reset_bone_poses()

	# Pastikan karakter menghadap -Z (bukan +Z seperti hasil export MB-Lab/Sketchfab)
	_ext_skel_to_char_basis = _compute_node_to_root_basis(skel, self)
	if inst is Node3D:
		var inst3d := inst as Node3D
		var arm_l_i: int = int(_ext_bones.get("upperarm_l", -1))
		if arm_l_i >= 0:
			var arm_l_char := _ext_skel_to_char_basis * skel.get_bone_global_rest(arm_l_i).origin
			if arm_l_char.x > 0.05:
				inst3d.rotation.y += PI
				_ext_skel_to_char_basis = _compute_node_to_root_basis(skel, self)

	# Hitung sudut turun alami lengan agar keluar dari A-pose/T-pose secara otomatis
	# Beri ruang samping lebih lega pada karakter wanita agar tangan tidak menembus pinggul
	var is_fem_rig := (target_gender == "Wanita")
	var arm_clearance := 0.15 if is_fem_rig else 0.095
	_ext_arm_drop_l = 0.0
	_ext_arm_drop_r = 0.0
	var ul: int = int(_ext_bones.get("upperarm_l", -1))
	var ll: int = int(_ext_bones.get("lowerarm_l", -1))
	if ul >= 0 and ll >= 0:
		var dir_l := (_ext_skel_to_char_basis * (skel.get_bone_global_rest(ll).origin - skel.get_bone_global_rest(ul).origin)).normalized()
		_ext_arm_drop_l = clampf(atan2(-dir_l.x, maxf(-dir_l.y, 0.05)) - arm_clearance, 0.0, 1.35)
	var ur: int = int(_ext_bones.get("upperarm_r", -1))
	var lr: int = int(_ext_bones.get("lowerarm_r", -1))
	if ur >= 0 and lr >= 0:
		var dir_r := (_ext_skel_to_char_basis * (skel.get_bone_global_rest(lr).origin - skel.get_bone_global_rest(ur).origin)).normalized()
		_ext_arm_drop_r = clampf(atan2(dir_r.x, maxf(-dir_r.y, 0.05)) - arm_clearance, 0.0, 1.35)

	# Ukur panjang kaki asli (meter) agar crouch/jump/walk tidak menembus lantai
	_ext_thigh_len = 0.44
	_ext_calf_len = 0.43
	var th_i: int = int(_ext_bones.get("thigh_l", -1))
	var cf_i: int = int(_ext_bones.get("calf_l", -1))
	var ft_i: int = int(_ext_bones.get("foot_l", -1))
	if th_i >= 0 and cf_i >= 0:
		_ext_thigh_len = clampf((skel.get_bone_global_rest(cf_i).origin - skel.get_bone_global_rest(th_i).origin).length() * _ext_model_scale, 0.30, 0.65)
	if cf_i >= 0 and ft_i >= 0:
		_ext_calf_len = clampf((skel.get_bone_global_rest(ft_i).origin - skel.get_bone_global_rest(cf_i).origin).length() * _ext_model_scale, 0.30, 0.65)

	# Hitung pusat torso & ukuran baju presisi relatif terhadap spine03 dalam ruang karakter
	var pel_i: int = int(_ext_bones.get("pelvis", -1))
	var sp3_i: int = int(_ext_bones.get("spine03", -1))
	var nk_i: int = int(_ext_bones.get("neck", -1))
	var pel_c := (_ext_skel_to_char_basis * skel.get_bone_global_rest(pel_i).origin) * _ext_model_scale if pel_i >= 0 else Vector3(0, 0.90, 0)
	var sp3_c := (_ext_skel_to_char_basis * skel.get_bone_global_rest(sp3_i).origin) * _ext_model_scale if sp3_i >= 0 else Vector3(0, 1.25, 0)
	var nk_c := (_ext_skel_to_char_basis * skel.get_bone_global_rest(nk_i).origin) * _ext_model_scale if nk_i >= 0 else Vector3(0, 1.48, 0)
	var torso_mid_y := (pel_c.y + nk_c.y) * 0.5
	var chest_z_target := -0.044 if is_fem_rig else -0.024
	_ext_torso_offset_char = Vector3(0.0, torso_mid_y - sp3_c.y, chest_z_target - sp3_c.z)
	var sh_span := 0.56 if is_fem_rig else 0.62
	if ul >= 0 and ur >= 0:
		var ul_c := (_ext_skel_to_char_basis * skel.get_bone_global_rest(ul).origin) * _ext_model_scale
		var ur_c := (_ext_skel_to_char_basis * skel.get_bone_global_rest(ur).origin) * _ext_model_scale
		sh_span = clampf(absf(ur_c.x - ul_c.x) + 0.24, 0.52, 0.66)
	var t_h := clampf((nk_c.y - pel_c.y) * 0.96, 0.50, 0.62)
	var t_d := 0.40 if is_fem_rig else 0.34
	_ext_shirt_size = Vector3(sh_span, t_h, t_d)

	_ext_cur_eulers.clear()
	_ext_cur_hip_y = 0.0
	_ext_procedural_rig = true
	return true

func _make_ext_char_space_mount(skel: Skeleton3D, name_prefix: String, bone_candidates: Array[String], offset_char: Vector3 = Vector3.ZERO) -> Node3D:
	var b_idx := _find_ext_bone(skel, bone_candidates)
	if skel == null or b_idx < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.name = name_prefix
	ba.bone_name = skel.get_bone_name(b_idx)
	skel.add_child(ba)
	_ext_extra_attachments.append(ba)
	var mount := Node3D.new()
	mount.name = name_prefix + "_CharMount"
	var attach_char_b := (_ext_skel_to_char_basis * skel.get_bone_global_rest(b_idx).basis).orthonormalized()
	var inv_s := 1.0 / maxf(_ext_model_scale, 0.05)
	var inv_b := attach_char_b.inverse()
	mount.transform = Transform3D(inv_b * Basis.from_scale(Vector3.ONE * inv_s), inv_b * (offset_char * inv_s))
	ba.add_child(mount)
	return mount

func _build_ext_modular_wardrobe(skel: Skeleton3D, target_gender: String) -> void:
	if skel == null:
		return
	var is_fem := (target_gender == "Wanita")

	# 1. TORSO & BAJU MODULAR (mengikuti spine03, otomatis disembunyikan saat pakai Kaos Tie-Dye .glb)
	var torso_mount := _make_ext_char_space_mount(skel, "ExtTorsoChar", ["spine03", "Chest", "UpperChest", "Spine2", "spine02", "Spine"], _ext_torso_offset_char)
	if torso_mount != null:
		var t_h := _ext_shirt_size.y
		var chest_rx := 0.212 if is_fem else 0.230
		var waist_rx := 0.172 if is_fem else 0.190
		var chest_rz := 0.198 if is_fem else 0.168
		var waist_rz := 0.158 if is_fem else 0.148
		var shirt_loft := _make_elliptic_loft([
			{"y": -t_h * 0.51, "rx": waist_rx * 1.04, "rz": waist_rz * 1.04},
			{"y": -t_h * 0.10, "rx": waist_rx * 1.06, "rz": waist_rz * 1.12},
			{"y": t_h * 0.22, "rx": chest_rx, "rz": chest_rz},
			{"y": t_h * 0.44, "rx": chest_rx * 0.96, "rz": chest_rz * 0.86},
			{"y": t_h * 0.52, "rx": 0.104, "rz": 0.098},
		], 18)
		_ext_shirt_base_nodes.append(_add_child_mesh(torso_mount, shirt_loft, _shirt_mat, Vector3.ZERO))

		# Detail kerah kemeja batik / rompi
		var collar := _make_elliptic_loft([
			{"y": t_h * 0.47, "rx": 0.112, "rz": 0.106},
			{"y": t_h * 0.55, "rx": 0.094, "rz": 0.090},
		], 14)
		_shirt_collar_nodes.append(_add_child_mesh(torso_mount, collar, _shirt_trim_mat, Vector3.ZERO))
		var placket := BoxMesh.new()
		placket.size = Vector3(0.034, t_h * 0.80, 0.026)
		_shirt_collar_nodes.append(_add_child_mesh(torso_mount, placket, _shirt_trim_mat, Vector3(0, 0.02, -chest_rz + 0.004)))

		# Detail Jaket Hoodie
		var hood_m := SphereMesh.new()
		hood_m.radius = 0.132
		hood_m.height = 0.21
		var hood := _add_child_mesh(torso_mount, hood_m, _shirt_trim_mat, Vector3(0, t_h * 0.47, chest_rz * 0.62))
		hood.scale = Vector3(1.06, 0.86, 0.92)
		_hoodie_nodes.append(hood)
		var pouch := BoxMesh.new()
		pouch.size = Vector3(0.23, 0.125, 0.038)
		_hoodie_nodes.append(_add_child_mesh(torso_mount, pouch, _shirt_trim_mat, Vector3(0, -t_h * 0.20, -waist_rz - 0.004)))

		# Detail Rompi Casual
		var vest_l := BoxMesh.new()
		vest_l.size = Vector3(0.122, t_h * 0.86, chest_rz * 2.08)
		_vest_nodes.append(_add_child_mesh(torso_mount, vest_l, _shirt_trim_mat, Vector3(-0.110, -0.02, 0.0)))
		_vest_nodes.append(_add_child_mesh(torso_mount, vest_l, _shirt_trim_mat, Vector3(0.110, -0.02, 0.0)))

		# Tas (0=Ransel, 1=Selempang, 2=Duffle)
		var bp_box := BoxMesh.new()
		bp_box.size = Vector3(0.26, 0.34, 0.14)
		_bag_nodes.append(_add_child_mesh(torso_mount, bp_box, _belt_mat, Vector3(0, 0.0, chest_rz + 0.068)))
		var sl_box := BoxMesh.new()
		sl_box.size = Vector3(0.18, 0.16, 0.09)
		var sling_mi := _add_child_mesh(torso_mount, sl_box, _shirt_trim_mat, Vector3(0.185, -0.18, -0.035))
		sling_mi.rotation_degrees = Vector3(0, 0, -18)
		_bag_nodes.append(sling_mi)
		var df_m := CylinderMesh.new()
		df_m.top_radius = 0.10; df_m.bottom_radius = 0.10; df_m.height = 0.42
		var df_mi := _add_child_mesh(torso_mount, df_m, _pants_mat, Vector3(0, -0.06, chest_rz + 0.075))
		df_mi.rotation_degrees = Vector3(0, 0, 90)
		_bag_nodes.append(df_mi)

	# Lengan baju pendek terpasang langsung ke tulang upperarm_L / upperarm_R agar ikut bergerak mulus tanpa menembus kulit
	for sl_side: String in ["l", "r"]:
		var is_sl_l := (sl_side == "l")
		var ua_key := "upperarm_l" if is_sl_l else "upperarm_r"
		var la_key := "lowerarm_l" if is_sl_l else "lowerarm_r"
		var ua_cands: Array[String] = ["upperarm_L", "UpperArm_L", "LeftArm", "mixamorig:LeftArm"]
		if not is_sl_l:
			ua_cands = ["upperarm_R", "UpperArm_R", "RightArm", "mixamorig:RightArm"]
		var ua_bi: int = int(_ext_bones.get(ua_key, -1))
		var la_bi: int = int(_ext_bones.get(la_key, -1))
		var arm_vec := Vector3(-0.26 if is_sl_l else 0.26, -0.06, 0.0)
		if ua_bi >= 0 and la_bi >= 0:
			arm_vec = (_ext_skel_to_char_basis * (skel.get_bone_global_rest(la_bi).origin - skel.get_bone_global_rest(ua_bi).origin)) * _ext_model_scale
		var arm_len := maxf(arm_vec.length(), 0.22)
		var sl_len := clampf(arm_len * 0.62, 0.15, 0.21)
		var arm_dir := arm_vec.normalized()
		var sl_mount := _make_ext_char_space_mount(skel, "ExtSleeveChar_" + sl_side.to_upper(), ua_cands, arm_dir * (sl_len * 0.44))
		if sl_mount != null:
			var sl_seg := Node3D.new()
			sl_seg.quaternion = Quaternion(Vector3.DOWN, arm_dir)
			sl_mount.add_child(sl_seg)
			var sr_top := 0.082 if is_fem else 0.092
			var sr_bot := 0.072 if is_fem else 0.082
			var sl_loft := _make_elliptic_loft([
				{"y": -sl_len * 0.50, "rx": sr_bot, "rz": sr_bot * 1.03},
				{"y": 0.04, "rx": (sr_top + sr_bot) * 0.51, "rz": (sr_top + sr_bot) * 0.52},
				{"y": sl_len * 0.50, "rx": sr_top, "rz": sr_top * 1.04},
			], 14)
			var sl_mi := _add_child_mesh(sl_seg, sl_loft, _shirt_mat, Vector3.ZERO)
			_ext_shirt_base_nodes.append(sl_mi)
			var cap_m := SphereMesh.new()
			cap_m.radius = sr_top * 1.03
			cap_m.height = sr_top * 1.85
			var cap_mi := _add_child_mesh(sl_seg, cap_m, _shirt_mat, Vector3(0.0, sl_len * 0.44, 0.0))
			_ext_shirt_base_nodes.append(cap_mi)

	# 2. CELANA MODULAR (pinggul + paha + betis sejajar tulang asli agar tidak tembus kulit & rapat di lutut)
	var hips_mount := _make_ext_char_space_mount(skel, "ExtHipsChar", ["pelvis", "Hips", "Pelvis", "mixamorig:Hips"], Vector3(0, 0.012, -0.004 if is_fem else -0.016))
	if hips_mount != null:
		var hip_rx := 0.232 if is_fem else 0.226
		var hip_rz := 0.184 if is_fem else 0.172
		var pel_loft := _make_elliptic_loft([
			{"y": -0.16, "rx": hip_rx * 0.96, "rz": hip_rz * 0.96},
			{"y": -0.04, "rx": hip_rx, "rz": hip_rz},
			{"y": 0.06, "rx": hip_rx * 0.94, "rz": hip_rz * 0.94},
			{"y": 0.145, "rx": (0.182 if is_fem else 0.194), "rz": 0.152},
		], 16)
		_ext_pants_base_nodes.append(_add_child_mesh(hips_mount, pel_loft, _pants_mat, Vector3.ZERO))
		var belt_m := _make_elliptic_loft([
			{"y": 0.095, "rx": (0.188 if is_fem else 0.200), "rz": 0.158},
			{"y": 0.140, "rx": (0.185 if is_fem else 0.198), "rz": 0.155},
		], 14)
		_ext_pants_base_nodes.append(_add_child_mesh(hips_mount, belt_m, _belt_mat, Vector3.ZERO))

	for side_s: String in ["l", "r"]:
		var is_l := (side_s == "l")
		var th_cands: Array[String] = []
		var cf_cands: Array[String] = []
		if is_l:
			th_cands = ["thigh_L", "Thigh_L", "LeftUpLeg"]
			cf_cands = ["calf_L", "Shin_L", "LeftLeg"]
		else:
			th_cands = ["thigh_R", "Thigh_R", "RightUpLeg"]
			cf_cands = ["calf_R", "Shin_R", "RightLeg"]
		var th_key := "thigh_l" if is_l else "thigh_r"
		var cf_key := "calf_l" if is_l else "calf_r"
		var ft_key := "foot_l" if is_l else "foot_r"
		var th_bi: int = int(_ext_bones.get(th_key, -1))
		var cf_bi: int = int(_ext_bones.get(cf_key, -1))
		var ft_bi: int = int(_ext_bones.get(ft_key, -1))

		# Orientasi paha mengikuti vektor tulang asli (thigh -> calf) + overlap lutut
		var th_vec := Vector3(0.0, -_ext_thigh_len, 0.0)
		if th_bi >= 0 and cf_bi >= 0:
			th_vec = (_ext_skel_to_char_basis * (skel.get_bone_global_rest(cf_bi).origin - skel.get_bone_global_rest(th_bi).origin)) * _ext_model_scale
		var th_mount := _make_ext_char_space_mount(skel, "ExtThighChar_" + side_s.to_upper(), th_cands, th_vec * 0.5)
		if th_mount != null:
			var th_dir := th_vec.normalized()
			var th_q := Quaternion(Vector3.DOWN, th_dir)
			var th_seg := Node3D.new()
			th_seg.quaternion = th_q
			th_mount.add_child(th_seg)
			var th_len := maxf(th_vec.length(), _ext_thigh_len)
			var tr_top := 0.158 if is_fem else 0.166
			var tr_mid := 0.138 if is_fem else 0.144
			var tr_bot := 0.114 if is_fem else 0.118
			var t_loft := _make_elliptic_loft([
				{"y": -th_len * 0.56, "rx": tr_bot, "rz": tr_bot * 1.05},
				{"y": 0.0, "rx": tr_mid, "rz": tr_mid * 1.05},
				{"y": th_len * 0.56, "rx": tr_top, "rz": tr_top * 1.02},
			], 14)
			_ext_pants_base_nodes.append(_add_child_mesh(th_seg, t_loft, _pants_mat, Vector3.ZERO))
			var pkt := BoxMesh.new()
			pkt.size = Vector3(0.036, 0.11, 0.095)
			var px := -tr_mid * 0.96 if is_l else tr_mid * 0.96
			_cargo_pocket_nodes.append(_add_child_mesh(th_seg, pkt, _pants_mat, Vector3(px, -0.02, 0.0)))

		# Orientasi betis mengikuti vektor tulang asli (calf -> foot) + overlap lutut
		var cf_vec := Vector3(0.0, -_ext_calf_len, 0.0)
		if cf_bi >= 0 and ft_bi >= 0:
			cf_vec = (_ext_skel_to_char_basis * (skel.get_bone_global_rest(ft_bi).origin - skel.get_bone_global_rest(cf_bi).origin)) * _ext_model_scale
		var cf_mount := _make_ext_char_space_mount(skel, "ExtCalfChar_" + side_s.to_upper(), cf_cands, cf_vec * 0.5)
		if cf_mount != null:
			var cf_dir := cf_vec.normalized()
			var cf_q := Quaternion(Vector3.DOWN, cf_dir)
			var cf_seg := Node3D.new()
			cf_seg.quaternion = cf_q
			cf_mount.add_child(cf_seg)
			var cf_len := maxf(cf_vec.length(), _ext_calf_len)
			var c_loft := _make_elliptic_loft([
				{"y": -cf_len * 0.50, "rx": 0.086, "rz": 0.090},
				{"y": 0.04, "rx": 0.102, "rz": 0.106},
				{"y": cf_len * 0.56, "rx": 0.112, "rz": 0.116},
			], 14)
			var shin_mi := _add_child_mesh(cf_seg, c_loft, _pants_mat, Vector3.ZERO)
			_shin_meshes.append(shin_mi)

	# 3. SEPATU MODULAR (kiri & kanan; sol rata Y=0 untuk pria & wanita)
	for side_s: String in ["l", "r"]:
		var is_fl := (side_s == "l")
		var f_cands: Array[String] = []
		if is_fl:
			f_cands = ["foot_L", "Foot_L", "LeftFoot"]
		else:
			f_cands = ["foot_R", "Foot_R", "RightFoot"]
		var fb_i: int = int(_ext_bones.get("foot_l" if is_fl else "foot_r", -1))
		var ft_y := ((_ext_skel_to_char_basis * skel.get_bone_global_rest(fb_i).origin) * _ext_model_scale).y if fb_i >= 0 else 0.096
		var fm := _make_ext_char_space_mount(skel, "ExtFootChar_" + side_s.to_upper(), f_cands, Vector3(0, -ft_y + 0.048, -0.095))
		if fm == null:
			continue
		var snk := BoxMesh.new(); snk.size = Vector3(0.114, 0.088, 0.275)
		var bts := BoxMesh.new(); bts.size = Vector3(0.120, 0.165, 0.285)
		var lfr := BoxMesh.new(); lfr.size = Vector3(0.108, 0.068, 0.270)
		var sdl := BoxMesh.new(); sdl.size = Vector3(0.108, 0.028, 0.262)
		var sole := BoxMesh.new(); sole.size = Vector3(0.116, 0.024, 0.278)
		var snk_n := Node3D.new(); fm.add_child(snk_n)
		_add_child_mesh(snk_n, snk, _shoe_mat, Vector3.ZERO)
		_add_child_mesh(snk_n, sole, _sole_mat, Vector3(0, -0.036, 0))
		_shoe_style_nodes["sneakers"].append(snk_n)
		var bts_n := _add_child_mesh(fm, bts, _shoe_mat, Vector3(0, 0.038, 0))
		_shoe_style_nodes["boots"].append(bts_n)
		var lfr_n := _add_child_mesh(fm, lfr, _shoe_mat, Vector3(0, -0.012, 0))
		_shoe_style_nodes["loafers"].append(lfr_n)
		var sdl_n := _add_child_mesh(fm, sdl, _belt_mat, Vector3(0, -0.032, 0))
		_shoe_style_nodes["sandals"].append(sdl_n)

	# 4. RAMBUT, KACAMATA & TOPI MODULAR (mengikuti tulang kepala, pas di puncak tengkorak)
	var head_mount := _make_ext_char_space_mount(skel, "ExtHeadChar", ["head", "Head", "mixamorig:Head"], Vector3(0, -0.01, -0.008))
	if head_mount != null:
		var hr := 0.112 if is_fem else 0.118
		var cap_loft := _make_elliptic_loft([
			{"y": 0.06, "rx": hr * 1.04, "rz": hr * 1.12},
			{"y": 0.14, "rx": hr * 1.02, "rz": hr * 1.08},
			{"y": 0.19, "rx": hr * 0.72, "rz": hr * 0.78},
		], 14)
		for hs_i in range(5):
			var h_node := Node3D.new()
			head_mount.add_child(h_node)
			_add_child_mesh(h_node, cap_loft, _hair_mat, Vector3(0, 0.0, 0.018))
			if hs_i == 1:
				var qf := CapsuleMesh.new(); qf.radius = 0.044; qf.height = 0.13
				var qm := _add_child_mesh(h_node, qf, _hair_mat, Vector3(-0.02, 0.175, -0.04))
				qm.rotation_degrees = Vector3(20, 12, 84)
			elif hs_i == 2:
				var top_b := BoxMesh.new(); top_b.size = Vector3(0.14, 0.065, 0.18)
				_add_child_mesh(h_node, top_b, _hair_mat, Vector3(0, 0.175, -0.01))
			elif hs_i == 3:
				var tail := CapsuleMesh.new(); tail.radius = 0.046; tail.height = 0.20 if is_fem else 0.09
				_add_child_mesh(h_node, tail, _hair_mat, Vector3(0, 0.06 if is_fem else 0.16, 0.135 if is_fem else -0.02))
			elif hs_i == 4:
				var bun := SphereMesh.new(); bun.radius = 0.064; bun.height = 0.12
				_add_child_mesh(h_node, bun, _hair_mat, Vector3(0, 0.15 if is_fem else 0.175, 0.105 if is_fem else 0.0))
			_hair_style_nodes.append(h_node)
		var back_hair := BoxMesh.new()
		back_hair.size = Vector3(0.21, 0.28, 0.08)
		_hair_long_back = _add_child_mesh(head_mount, back_hair, _hair_mat, Vector3(0, -0.02, 0.10))

		# Kacamata (0=sunglasses, 1=square, 2=aviator)
		var gl_mat_dark := StandardMaterial3D.new()
		gl_mat_dark.albedo_color = Color(0.05, 0.05, 0.07)
		gl_mat_dark.roughness = 0.12; gl_mat_dark.metallic = 0.65
		for gi in range(3):
			var g_box := BoxMesh.new()
			g_box.size = Vector3(0.165, 0.042 if gi != 2 else 0.050, 0.028)
			_glasses_nodes.append(_add_child_mesh(head_mount, g_box, gl_mat_dark, Vector3(0, 0.082, -0.118)))

		# Topi (0=baseball, 1=beanie, 2=peci, 3=fedora)
		var h_cap := Node3D.new(); head_mount.add_child(h_cap)
		var cap_c := CylinderMesh.new(); cap_c.top_radius = 0.105; cap_c.bottom_radius = 0.118; cap_c.height = 0.10
		var brim := BoxMesh.new(); brim.size = Vector3(0.18, 0.018, 0.12)
		_add_child_mesh(h_cap, cap_c, _shirt_trim_mat, Vector3(0, 0.17, 0.01))
		_add_child_mesh(h_cap, brim, _shirt_trim_mat, Vector3(0, 0.13, -0.11))
		_hat_nodes.append(h_cap)
		var bn_c := SphereMesh.new(); bn_c.radius = 0.122; bn_c.height = 0.16
		_hat_nodes.append(_add_child_mesh(head_mount, bn_c, _pants_mat, Vector3(0, 0.155, 0.01)))
		var peci_b := BoxMesh.new(); peci_b.size = Vector3(0.165, 0.095, 0.215)
		_hat_nodes.append(_add_child_mesh(head_mount, peci_b, _belt_mat, Vector3(0, 0.175, 0.008)))
		var fed_n := Node3D.new(); head_mount.add_child(fed_n)
		var fed_br := CylinderMesh.new(); fed_br.top_radius = 0.19; fed_br.bottom_radius = 0.19; fed_br.height = 0.016
		_add_child_mesh(fed_n, fed_br, _belt_mat, Vector3(0, 0.14, 0.01))
		_add_child_mesh(fed_n, cap_c, _belt_mat, Vector3(0, 0.19, 0.01))
		_hat_nodes.append(fed_n)

func _try_load_external_character(profile: PlayerProfile) -> bool:
	if not follow_global_profile or _npc_appearance_locked:
		return false
	var target_gender := "Wanita" if (profile != null and profile.gender == "Wanita") else "Pria"
	var candidates: Array[String] = WardrobeCatalog.get_base_character_glb_paths(target_gender)
	var chosen_path := ""
	var packed: PackedScene = null
	var has_embedded_anims := false
	for p_cand: String in candidates:
		if not ResourceLoader.exists(p_cand):
			continue
		var loaded := load(p_cand) as PackedScene
		if loaded == null:
			continue
		var probe: Node = loaded.instantiate()
		if probe == null:
			continue
		var probe_ap := probe.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var probe_skel := probe.find_child("Skeleton3D", true, false) as Skeleton3D
		var ok_anim := (probe_ap != null and not probe_ap.get_animation_list().is_empty())
		var ok_skel := (probe_skel != null and probe_skel.get_bone_count() >= 10)
		probe.queue_free()
		if ok_anim or ok_skel:
			chosen_path = p_cand
			packed = loaded
			has_embedded_anims = ok_anim
			break
	if chosen_path.is_empty() or packed == null:
		return false
	var inst: Node = packed.instantiate()
	if inst == null:
		return false
	_strip_imported_extras(inst)
	_clear_external_base()
	_external_base_node = inst
	add_child(inst)
	_ext_model_scale = 1.0
	if inst is Node3D:
		var inst3d := inst as Node3D
		var target_h := 1.68 if target_gender == "Wanita" else 1.74
		var ab := _compute_relative_aabb(inst3d)
		if ab.size.y > 0.2 and (ab.size.y < 1.3 or ab.size.y > 1.92):
			_ext_model_scale = clampf(target_h / ab.size.y, 0.25, 4.0)
			inst3d.scale = Vector3.ONE * _ext_model_scale
			inst3d.position.y = -ab.position.y * _ext_model_scale
	skeleton = inst.find_child("Skeleton3D", true, false) as Skeleton3D
	anim_player = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_ext_procedural_rig = false
	if not has_embedded_anims:
		if not _setup_ext_procedural_rig(inst, skeleton, target_gender):
			push_warning("CharacterAnimator: rig tulang '%s' tidak lengkap; kembali ke karakter 17-bone bawaan." % chosen_path)
			_clear_external_base()
			return false
	else:
		_ext_skel_to_char_basis = _compute_node_to_root_basis(skeleton, self)
	_collect_ext_skin_materials(inst)
	var fallback_root: Node3D = inst as Node3D if inst is Node3D else self
	_head_attach = _make_bone_attach(skeleton, "ExtHeadAttach", ["Head", "mixamorig:Head", "head"], fallback_root)
	_torso_root = _make_bone_attach(skeleton, "ExtTorsoAttach", ["spine03", "Chest", "UpperChest", "Spine2", "Spine1", "spine02", "Spine", "mixamorig:Spine2", "mixamorig:Spine"], fallback_root)
	_hips_attach = _make_bone_attach(skeleton, "ExtHipsAttach", ["pelvis", "Hips", "Pelvis", "mixamorig:Hips", "hips"], fallback_root)
	var fl := _make_bone_attach(skeleton, "ExtFootL", ["foot_L", "Foot_L", "LeftFoot", "mixamorig:LeftFoot", "foot.l"], fallback_root)
	var fr := _make_bone_attach(skeleton, "ExtFootR", ["foot_R", "Foot_R", "RightFoot", "mixamorig:RightFoot", "foot.r"], fallback_root)
	_foot_attach_l = fl as BoneAttachment3D
	_foot_attach_r = fr as BoneAttachment3D
	_build_ext_modular_wardrobe(skeleton, target_gender)
	_using_external_glb = true
	_loaded_base_gender = target_gender
	return true

func apply_profile(profile: PlayerProfile) -> void:
	var skin_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.SKIN_TONES, 1)
	var shirt_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, 0)
	var pants_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.PANTS_COLORS, 0)
	var hair_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.HAIR_COLORS, 0)
	var shoe_col: Color = WardrobeCatalog.get_color(WardrobeCatalog.SHOE_COLORS, 0)
	var hair_idx: int = 0
	var shirt_style_idx: int = 0
	var pants_style_idx: int = 0
	var shoe_style_idx: int = 0
	var glasses_idx: int = 0
	var hat_idx: int = 0
	var bag_idx: int = 0
	_is_female = false

	var target_gender := "Wanita" if (profile != null and profile.gender == "Wanita") else "Pria"
	if _using_external_glb and _loaded_base_gender != target_gender:
		_try_load_external_character(profile)

	var gender_hair_list := WardrobeCatalog.get_hair_styles_for_gender(target_gender)
	if profile != null:
		skin_col = WardrobeCatalog.get_color(WardrobeCatalog.SKIN_TONES, profile.skin_tone_index)
		shirt_col = WardrobeCatalog.get_color(WardrobeCatalog.SHIRT_COLORS, profile.shirt_color_index)
		pants_col = WardrobeCatalog.get_color(WardrobeCatalog.PANTS_COLORS, profile.pants_color_index)
		hair_idx = clampi(profile.hair_style_index, 0, gender_hair_list.size() - 1)
		hair_col = WardrobeCatalog.get_color(WardrobeCatalog.HAIR_COLORS, profile.hair_color_index)
		shirt_style_idx = clampi(profile.shirt_style_index, 0, WardrobeCatalog.SHIRT_STYLES.size() - 1)
		pants_style_idx = clampi(profile.pants_style_index, 0, WardrobeCatalog.PANTS_STYLES.size() - 1)
		shoe_style_idx = clampi(profile.shoe_style_index, 0, WardrobeCatalog.SHOE_STYLES.size() - 1)
		shoe_col = WardrobeCatalog.get_color(WardrobeCatalog.SHOE_COLORS, profile.shoe_color_index)
		glasses_idx = clampi(profile.glasses_index, 0, WardrobeCatalog.GLASSES_STYLES.size() - 1)
		hat_idx = clampi(profile.hat_index, 0, WardrobeCatalog.HAT_STYLES.size() - 1)
		bag_idx = clampi(profile.bag_index, 0, WardrobeCatalog.BAG_STYLES.size() - 1)
		_is_female = (target_gender == "Wanita")

	_skin_mat.albedo_color = skin_col
	_lip_mat.albedo_color = skin_col.lerp(Color(0.56, 0.24, 0.22), 0.42)
	if _using_external_glb and not _ext_skin_mats.is_empty():
		for sm: StandardMaterial3D in _ext_skin_mats:
			if sm != null:
				sm.albedo_color = skin_col
	_shirt_mat.albedo_color = shirt_col
	_shirt_trim_mat.albedo_color = shirt_col.darkened(0.28)
	_pants_mat.albedo_color = pants_col
	_hair_mat.albedo_color = hair_col
	_shoe_mat.albedo_color = shoe_col
	_shoe_mat.roughness = 0.24 if shoe_style_idx == 2 else 0.48

	var wearing_hat: bool = (hat_idx > 0) or (not _active_uniform.is_empty())
	var hair_id := WardrobeCatalog.get_item_id(gender_hair_list, hair_idx)
	var has_hair_glb := _apply_modular_glb("hair", hair_id, _head_attach, target_gender)
	for i in range(_hair_style_nodes.size()):
		if has_hair_glb:
			_hair_style_nodes[i].visible = false
		elif wearing_hat:
			_hair_style_nodes[i].visible = (i == 0)
		else:
			_hair_style_nodes[i].visible = (i == hair_idx)
	if _hair_long_back != null:
		_hair_long_back.visible = _is_female and (not has_hair_glb) and (hair_idx != 3) and (hair_idx != 4)

	# Baju (0=kemeja batik, 1=kaos polos, 2=hoodie jacket, 3=rompi casual) + hook modular .glb
	var shirt_id := WardrobeCatalog.get_item_id(WardrobeCatalog.SHIRT_STYLES, shirt_style_idx)
	var has_shirt_glb := _apply_modular_glb("shirts", shirt_id, _torso_root, target_gender) if _active_uniform.is_empty() else false
	if not _active_uniform.is_empty():
		_clear_modular_glb("shirts")
	for n: Node3D in _ext_shirt_base_nodes:
		if is_instance_valid(n):
			n.visible = (not has_shirt_glb)
	var show_shirt_details := (not has_shirt_glb) and (shirt_style_idx == 0 or shirt_style_idx == 3)
	for n: Node3D in _shirt_collar_nodes:
		if is_instance_valid(n):
			n.visible = show_shirt_details
	for n: Node3D in _hoodie_nodes:
		if is_instance_valid(n):
			n.visible = (not has_shirt_glb) and (shirt_style_idx == 2) and _active_uniform.is_empty()
	for n: Node3D in _vest_nodes:
		if is_instance_valid(n):
			n.visible = (not has_shirt_glb) and (shirt_style_idx == 3) and _active_uniform.is_empty()

	# Celana (0=jeans, 1=pendek/shorts, 2=cargo, 3=formal) + hook modular .glb
	var pants_id := WardrobeCatalog.get_item_id(WardrobeCatalog.PANTS_STYLES, pants_style_idx)
	var has_pants_glb := _apply_modular_glb("pants", pants_id, _hips_attach, target_gender) if _active_uniform.is_empty() else false
	if not _active_uniform.is_empty():
		_clear_modular_glb("pants")
	for n: Node3D in _ext_pants_base_nodes:
		if is_instance_valid(n):
			n.visible = (not has_pants_glb)
	var is_shorts := (pants_style_idx == 1) and _active_uniform.is_empty()
	for sm: MeshInstance3D in _shin_meshes:
		if is_instance_valid(sm):
			sm.visible = (not has_pants_glb) and (not (_using_external_glb and is_shorts))
			sm.material_override = _skin_mat if is_shorts else _pants_mat
	for cn: Node3D in _cargo_pocket_nodes:
		if is_instance_valid(cn):
			cn.visible = (not has_pants_glb) and (pants_style_idx == 2) and _active_uniform.is_empty()

	# Sepatu (0=sneakers, 1=boots, 2=loafers, 3=sandals) + hook modular .glb
	var shoe_id := WardrobeCatalog.get_item_id(WardrobeCatalog.SHOE_STYLES, shoe_style_idx)
	var has_shoe_glb := _apply_modular_glb("shoes", shoe_id, _hips_attach if _using_external_glb else _foot_attach_l, target_gender)
	for key: String in _shoe_style_nodes.keys():
		var nodes: Array = _shoe_style_nodes[key]
		for nd: Node3D in nodes:
			if is_instance_valid(nd):
				nd.visible = (not has_shoe_glb) and (key == shoe_id)

	# Kacamata
	var glasses_id := WardrobeCatalog.get_item_id(WardrobeCatalog.GLASSES_STYLES, glasses_idx)
	var has_gl_glb := _apply_modular_glb("glasses", glasses_id, _head_attach, target_gender)
	for i in range(_glasses_nodes.size()):
		_glasses_nodes[i].visible = (not has_gl_glb) and (i == glasses_idx - 1)

	# Topi (disembunyikan bila seragam dinas aktif)
	var hat_id := WardrobeCatalog.get_item_id(WardrobeCatalog.HAT_STYLES, hat_idx)
	var has_hat_glb := _apply_modular_glb("hats", hat_id, _head_attach, target_gender) if _active_uniform.is_empty() else false
	if not _active_uniform.is_empty():
		_clear_modular_glb("hats")
	for i in range(_hat_nodes.size()):
		_hat_nodes[i].visible = _active_uniform.is_empty() and (not has_hat_glb) and (i == hat_idx - 1)

	# Tas
	var bag_id := WardrobeCatalog.get_item_id(WardrobeCatalog.BAG_STYLES, bag_idx)
	var has_bag_glb := _apply_modular_glb("bags", bag_id, _torso_root, target_gender)
	for i in range(_bag_nodes.size()):
		_bag_nodes[i].visible = (not has_bag_glb) and (i == bag_idx - 1)

	if _torso_root != null and not _using_external_glb:
		var base_scale := Vector3(0.96, 0.98, 0.92) if _is_female else Vector3.ONE
		if shirt_style_idx == 2 and _active_uniform.is_empty():
			base_scale *= Vector3(1.05, 1.01, 1.08)
		_torso_root.scale = base_scale
	if not _active_uniform.is_empty() and follow_global_profile and not _npc_appearance_locked:
		_apply_uniform_colors_and_gear(_active_uniform)

func _clear_modular_glb(category: String) -> void:
	if _custom_glb_overrides.has(category):
		var old_n: Node = _custom_glb_overrides[category]
		if is_instance_valid(old_n):
			old_n.queue_free()
		_custom_glb_overrides.erase(category)

func _fit_modular_glb_instance(category: String, inst: Node3D) -> Node3D:
	_strip_imported_extras(inst)
	# Kumpulkan semua MeshInstance3D dan sembunyikan patung/manekin jika ada mesh baju utama
	var all_meshes: Array[MeshInstance3D] = []
	var prop_meshes: Array[Node] = []
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			all_meshes.append(mi)
			var low := mi.name.to_lower()
			var p_low := mi.get_parent().name.to_lower() if mi.get_parent() != null else ""
			if ("patung" in low) or ("mannequin" in low) or ("stand" in low) or ("lambert9" in low) or ("patung" in p_low):
				prop_meshes.append(mi)
		for ch: Node in cur.get_children():
			stack.append(ch)
	if not prop_meshes.is_empty() and prop_meshes.size() < all_meshes.size():
		for pm: Node in prop_meshes:
			if pm is MeshInstance3D:
				(pm as MeshInstance3D).visible = false
	var ab := _compute_relative_aabb(inst, prop_meshes if (not prop_meshes.is_empty() and prop_meshes.size() < all_meshes.size()) else [])
	var pivot := Node3D.new()
	pivot.name = "ModularGLB_%s" % category
	pivot.add_child(inst)
	if ab.size.length() > 0.01:
		var center := ab.position + ab.size * 0.5
		if category == "shirts":
			# Sesuaikan skala & pusat agar baju .glb (baik yang sudah dinormalisasi 1.0m maupun mentah Sketchfab) pas di torso
			var rot_y := 0.0
			var span_w := ab.size.x
			var span_d := ab.size.z
			if ab.size.z > ab.size.x * 1.18:
				rot_y = PI * 0.5
				span_w = ab.size.z
				span_d = ab.size.x
			var target_sz := (_ext_shirt_size * Vector3(1.10, 1.05, 1.14)) if _using_external_glb else Vector3(0.58, 0.58, 0.36)
			var sx := clampf(target_sz.x / maxf(span_w, 0.001), 0.0001, 10.0)
			var sy := clampf(target_sz.y / maxf(ab.size.y, 0.001), 0.0001, 10.0)
			var sz := clampf(target_sz.z / maxf(span_d, 0.001), 0.0001, 10.0)
			var basis := Basis(Vector3.UP, rot_y) * Basis.from_scale(Vector3(sx, sy, sz) if rot_y == 0.0 else Vector3(sz, sy, sx))
			var local_center_y := 0.0 if _using_external_glb else 0.02
			inst.transform = Transform3D(basis, Vector3(0.0, local_center_y, 0.0) - (basis * center))
	return pivot

func _apply_modular_glb(category: String, item_id: String, parent: Node3D, gender: String = "Pria") -> bool:
	if parent == null:
		return false
	var key_path := WardrobeCatalog.resolve_modular_glb_path(category, item_id, gender)
	var existing_meta: String = ""
	if _custom_glb_overrides.has(category):
		var ex: Node = _custom_glb_overrides[category]
		if is_instance_valid(ex):
			existing_meta = str(ex.get_meta("glb_path", ""))
	if existing_meta == key_path and not key_path.is_empty():
		return true
	_clear_modular_glb(category)
	if key_path.is_empty() or not ResourceLoader.exists(key_path):
		return false
	var packed := load(key_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate()
	if inst == null:
		return false
	var holder: Node = inst
	if inst is Node3D:
		holder = _fit_modular_glb_instance(category, inst as Node3D)
		if _using_external_glb and _ext_model_scale > 0.01 and category == "shirts":
			var h3d := holder as Node3D
			var inv_s := 1.0 / _ext_model_scale
			var sp3_idx: int = int(_ext_bones.get("spine03", -1))
			if skeleton != null and sp3_idx >= 0:
				var attach_char_b := (_ext_skel_to_char_basis * skeleton.get_bone_global_rest(sp3_idx).basis).orthonormalized()
				var inv_b := attach_char_b.inverse()
				h3d.transform = Transform3D(inv_b * Basis.from_scale(Vector3.ONE * inv_s), inv_b * (_ext_torso_offset_char * inv_s))
			else:
				h3d.scale = Vector3.ONE * inv_s
	holder.set_meta("glb_path", key_path)
	parent.add_child(holder)
	_custom_glb_overrides[category] = holder
	return true

func set_duty_uniform(uniform_id: String) -> void:
	_active_uniform = uniform_id
	if uniform_id.is_empty():
		for pn: Node3D in _police_gear_nodes:
			if is_instance_valid(pn):
				pn.visible = false
		for nn: Node3D in _nurse_gear_nodes:
			if is_instance_valid(nn):
				nn.visible = false
		if follow_global_profile and not _npc_appearance_locked:
			apply_profile(GameManager.current_profile)
		return
	if follow_global_profile and not _npc_appearance_locked:
		apply_profile(GameManager.current_profile)
		return
	_apply_uniform_colors_and_gear(uniform_id)

func _apply_uniform_colors_and_gear(uniform_id: String) -> void:
	var is_pol := (uniform_id == "police")
	var is_nurse := (uniform_id == "nurse")
	for pn: Node3D in _police_gear_nodes:
		if is_instance_valid(pn):
			pn.visible = is_pol
	for nn: Node3D in _nurse_gear_nodes:
		if is_instance_valid(nn):
			nn.visible = is_nurse
	if not _hair_style_nodes.is_empty():
		# Saat memakai topi dinas (Polisi/Perawat), sembunyikan jambul rambut atas agar tidak tembus topi
		for i in range(_hair_style_nodes.size()):
			_hair_style_nodes[i].visible = (i == 0)

	if is_pol:
		_shirt_mat.albedo_color = Color(0.08, 0.14, 0.28)
		_shirt_trim_mat.albedo_color = Color(0.05, 0.09, 0.18)
		_pants_mat.albedo_color = Color(0.06, 0.08, 0.13)
	elif is_nurse:
		_shirt_mat.albedo_color = Color(0.93, 0.96, 0.98)
		_shirt_trim_mat.albedo_color = Color(0.12, 0.58, 0.64)
		_pants_mat.albedo_color = Color(0.11, 0.48, 0.54)

func set_look_pitch(pitch_rad: float) -> void:
	_look_pitch_rad = clampf(pitch_rad, -0.35, 0.35)

func set_jump_context(phase_name: String, vert_vel: float, horiz_norm: float, side_bias: float, impact_norm: float, ground_dist: float, is_vault: bool) -> void:
	if _jump_phase_name != phase_name:
		_jump_time = 0.0
	_jump_phase_name = phase_name
	_jump_vert_vel = vert_vel
	_jump_horiz_norm = clampf(horiz_norm, 0.0, 1.35)
	_jump_side_input = clampf(side_bias, -1.0, 1.0)
	_jump_impact_norm = clampf(impact_norm, 0.0, 1.0)
	_jump_ground_dist = ground_dist
	_jump_is_vault = is_vault

func set_driving_context(steer_norm: float, throttle: float, brake_val: float) -> void:
	_drive_steer = clampf(steer_norm, -1.0, 1.0)
	_drive_throttle = clampf(throttle, 0.0, 1.0)
	_drive_brake = clampf(brake_val, 0.0, 1.0)

func set_motion_context(speed_norm: float, turn_bias: float) -> void:
	_move_speed_norm = clampf(speed_norm, 0.0, 1.5)
	_turn_lean_target = clampf(turn_bias, -1.0, 1.0)

func clear_jump_context() -> void:
	_jump_phase_name = ""
	_jump_is_vault = false
	_jump_impact_norm = 0.0

func get_sync_anim_name() -> String:
	return _current_anim if not _current_anim.is_empty() else "idle"

func set_skeletal_lod(distant: bool) -> void:
	if _distant_lod == distant:
		return
	_distant_lod = distant
	if distant and _spawn_fade_active:
		_spawn_fade_active = false
		_spawn_fade_timer = 0.0
		for gi: GeometryInstance3D in _spawn_fade_meshes:
			if is_instance_valid(gi):
				gi.transparency = 0.0
		_spawn_fade_meshes.clear()
	if anim_tree != null and not _using_external_glb:
		anim_tree.active = not distant
		if not distant and state_machine != null and not _current_anim.is_empty():
			var sm_anim := "idle" if (_current_anim == "fainted" or (anim_player != null and not anim_player.has_animation(_current_anim))) else _current_anim
			state_machine.start(sm_anim)
			_current_sm_state = sm_anim

func _collect_fade_meshes(node: Node, out_arr: Array[GeometryInstance3D]) -> void:
	if node is GeometryInstance3D:
		out_arr.append(node as GeometryInstance3D)
	for ch: Node in node.get_children():
		_collect_fade_meshes(ch, out_arr)

func trigger_spawn_fade(duration: float = 1.4) -> void:
	_spawn_fade_meshes.clear()
	_collect_fade_meshes(self, _spawn_fade_meshes)
	_spawn_fade_duration = maxf(0.25, duration)
	_spawn_fade_timer = _spawn_fade_duration
	_spawn_fade_active = true
	for gi: GeometryInstance3D in _spawn_fade_meshes:
		if is_instance_valid(gi):
			gi.transparency = 1.0

func _update_spawn_fade(dt: float) -> void:
	if not _spawn_fade_active:
		return
	_spawn_fade_timer = maxf(0.0, _spawn_fade_timer - dt)
	var t := 1.0 - (_spawn_fade_timer / maxf(0.001, _spawn_fade_duration))
	# Smooth ease-out dissolve from invisible (1.0) to fully solid (0.0)
	var ease_t := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 2.4)
	var transp := clampf(1.0 - ease_t, 0.0, 1.0)
	for gi: GeometryInstance3D in _spawn_fade_meshes:
		if is_instance_valid(gi):
			gi.transparency = transp
	if _spawn_fade_timer <= 0.0:
		_spawn_fade_active = false
		_spawn_fade_meshes.clear()

func _update_faint_body_tilt(dt: float) -> void:
	if not _base_local_y_captured:
		_base_local_y_captured = true
		_base_local_y = position.y
	var want_faint := (_current_anim == "fainted")
	if want_faint or _faint_tilt_blend > 0.001:
		var target_b := 1.0 if want_faint else 0.0
		_faint_tilt_blend = move_toward(_faint_tilt_blend, target_b, dt * (2.8 if want_faint else 4.0))
		var e := _faint_tilt_blend * _faint_tilt_blend * (3.0 - 2.0 * _faint_tilt_blend)
		rotation.x = lerpf(0.0, -PI * 0.49, e)
		if want_faint:
			rotation.z = lerpf(rotation.z, 0.0, 1.0 - exp(-12.0 * dt))
		position.y = lerpf(_base_local_y, _base_local_y + 0.14, e)

func _process(delta: float) -> void:
	if _distant_lod:
		return
	_last_delta = clampf(delta, 0.001, 0.05)
	_update_spawn_fade(_last_delta)
	_update_faint_body_tilt(_last_delta)
	if _using_external_glb:
		if _ext_procedural_rig:
			_update_ext_procedural_rig(_last_delta)
		return
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= delta
		if _muzzle_flash_timer <= 0.0 and _muzzle_flash_mesh != null:
			_muzzle_flash_mesh.visible = false
	# Kedip mata alami tiap ~3-4 detik (hanya untuk karakter utama / dekat)
	if follow_global_profile and not _eye_nodes.is_empty():
		_blink_timer -= delta
		if _blink_timer <= 0.0:
			_blink_timer = randf_range(2.6, 4.8)
		var is_closed := _blink_timer < 0.11
		if is_closed != _last_blink_closed:
			_last_blink_closed = is_closed
			var blink_scale := 0.14 if is_closed else 1.0
			for eye_n in _eye_nodes:
				if is_instance_valid(eye_n):
					eye_n.scale.y = blink_scale

	# Procedural additive overlay hanya dijalankan dari _on_mixer_updated agar tidak menumpuk rotasi tulang tanpa batas
	if anim_tree == null or not anim_tree.active:
		return

func _on_mixer_updated() -> void:
	if _using_external_glb or _distant_lod:
		return
	_apply_procedural_overlay(_last_delta)

func _apply_procedural_overlay(dt: float) -> void:
	if skeleton == null:
		return
	_life_time += dt
	_look_pitch_smooth = lerpf(_look_pitch_smooth, _look_pitch_rad, 1.0 - exp(-9.0 * dt))
	_turn_lean = lerpf(_turn_lean, _turn_lean_target, 1.0 - exp(-10.0 * dt))

	if follow_global_profile and _neck_idx >= 0:
		_add_bone_rot_offset(_neck_idx, Vector3(_look_pitch_smooth * 0.45, 0.0, 0.0), 1.0)

	if _current_anim == "drive_car" or _current_anim == "ride_moto":
		_apply_driving_biomechanics()
	elif _current_anim.begins_with("jump") or _current_anim == "falling":
		_apply_jump_biomechanics(dt)
	else:
		_apply_living_ground_motion(dt)

func _apply_living_ground_motion(dt: float) -> void:
	# Smooth residual jump decay so landing returns cleanly without popping
	if _proc_blend > 0.002:
		_proc_blend = move_toward(_proc_blend, 0.0, dt * 10.0)

	# Continuous asymmetric breathing & micro-sway so character never freezes like a mannequin
	var breath := sin(_life_time * 1.95)
	var slow_sway := sin(_life_time * 0.72)
	var drift_y := sin(_life_time * 0.46) * cos(_life_time * 0.29)

	if _current_anim == "fainted":
		_add_bone_rot_offset(_bone_spine, Vector3(breath * 0.024, 0.0, 0.0), 1.0)
		_add_bone_rot_offset(_bone_chest, Vector3(breath * 0.032, 0.0, 0.0), 1.0)
		_add_bone_rot_offset(_bone_head, Vector3(0.08, 0.42, 0.16), 1.0)
		_add_bone_rot_offset(_bone_arm_l, Vector3(0.14, 0.0, 0.34), 1.0)
		_add_bone_rot_offset(_bone_arm_r, Vector3(0.08, 0.0, -0.42), 1.0)
		_add_bone_rot_offset(_bone_fore_l, Vector3(0.28, 0.0, 0.0), 1.0)
		_add_bone_rot_offset(_bone_fore_r, Vector3(0.18, 0.0, 0.0), 1.0)
		_add_bone_rot_offset(_bone_thigh_l, Vector3(0.16, 0.0, 0.08), 1.0)
		_add_bone_rot_offset(_bone_shin_l, Vector3(-0.28, 0.0, 0.0), 1.0)
		_add_bone_rot_offset(_bone_thigh_r, Vector3(0.04, 0.0, -0.06), 1.0)
		_add_bone_rot_offset(_bone_shin_r, Vector3(-0.08, 0.0, 0.0), 1.0)
	elif _current_anim == "idle" or _current_anim == "crouch_idle" or _current_anim == "sit":
		var is_crouch := _current_anim == "crouch_idle"
		var calm := 1.0 if _current_anim == "idle" else (0.78 if is_crouch else 0.55)
		_add_bone_rot_offset(_bone_spine, Vector3(breath * 0.022 * calm, slow_sway * 0.028 * calm, slow_sway * 0.015 * calm), 1.0)
		_add_bone_rot_offset(_bone_chest, Vector3(breath * 0.030 * calm, slow_sway * 0.022 * calm, -slow_sway * 0.016 * calm), 1.0)
		_add_bone_rot_offset(_bone_head, Vector3(-breath * 0.018 * calm + sin(_life_time * 0.62) * 0.020 * calm, drift_y * 0.16 * calm, -slow_sway * 0.020 * calm), 1.0)
		if _current_anim == "idle":
			_add_bone_rot_offset(_bone_arm_l, Vector3(breath * 0.016, 0.0, 0.018 + breath * 0.014), 1.0)
			_add_bone_rot_offset(_bone_arm_r, Vector3(-breath * 0.012, 0.0, -0.018 - breath * 0.014), 1.0)
			_add_bone_rot_offset(_bone_fore_l, Vector3(breath * 0.022 + slow_sway * 0.020, 0.0, 0.0), 1.0)
			_add_bone_rot_offset(_bone_fore_r, Vector3(-breath * 0.018 - slow_sway * 0.018, 0.0, 0.0), 1.0)
		elif is_crouch:
			# Subtle weight shift & knee breathing so crouched idle never feels frozen
			var shift := sin(_life_time * 0.85)
			_add_bone_rot_offset(_bone_hips, Vector3(breath * 0.015, shift * 0.035, shift * 0.022), 1.0)
			_add_bone_rot_offset(_bone_thigh_l, Vector3(breath * 0.020 + shift * 0.018, 0.0, 0.016), 1.0)
			_add_bone_rot_offset(_bone_shin_l, Vector3(-breath * 0.038 - shift * 0.026, 0.0, 0.0), 1.0)
			_add_bone_rot_offset(_bone_foot_l, Vector3(breath * 0.018 + shift * 0.008, 0.0, 0.0), 1.0)
			_add_bone_rot_offset(_bone_thigh_r, Vector3(breath * 0.018 - shift * 0.018, 0.0, -0.016), 1.0)
			_add_bone_rot_offset(_bone_shin_r, Vector3(-breath * 0.034 + shift * 0.026, 0.0, 0.0), 1.0)
			_add_bone_rot_offset(_bone_foot_r, Vector3(breath * 0.016 - shift * 0.008, 0.0, 0.0), 1.0)
			_add_bone_rot_offset(_bone_arm_l, Vector3(breath * 0.024 + shift * 0.020, 0.0, 0.020), 1.0)
			_add_bone_rot_offset(_bone_arm_r, Vector3(breath * 0.018 - shift * 0.016, 0.0, -0.020), 1.0)
			_add_bone_rot_offset(_bone_fore_l, Vector3(breath * 0.028 - shift * 0.020, 0.0, 0.0), 1.0)
			_add_bone_rot_offset(_bone_fore_r, Vector3(-breath * 0.020 + shift * 0.022, 0.0, 0.0), 1.0)
			_clamp_crouch_hips_to_ground()
	elif _current_anim == "walk" or _current_anim == "run" or _current_anim == "sprint" or _current_anim == "crouch_walk":
		# Dynamic torso bank & counter-head stabilization when turning sharply on foot
		var turn := _turn_lean
		var is_cw := _current_anim == "crouch_walk"
		var spd := maxf(_move_speed_norm, 0.45 if _current_anim != "walk" else 0.30)
		_add_bone_rot_offset(_bone_hips, Vector3(0.0, turn * 0.06 * spd, -turn * (0.08 if is_cw else 0.06) * spd), 1.0)
		_add_bone_rot_offset(_bone_spine, Vector3(breath * (0.022 if is_cw else 0.014), turn * 0.11 * spd, -turn * 0.09 * spd), 1.0)
		_add_bone_rot_offset(_bone_chest, Vector3(breath * (0.024 if is_cw else 0.018), turn * 0.13 * spd, -turn * 0.08 * spd), 1.0)
		_add_bone_rot_offset(_bone_head, Vector3(-breath * 0.016, turn * 0.18, turn * 0.06), 1.0)
		_add_bone_rot_offset(_bone_arm_l, Vector3(0.0, 0.0, maxf(0.0, turn) * 0.11), 1.0)
		_add_bone_rot_offset(_bone_arm_r, Vector3(0.0, 0.0, minf(0.0, turn) * 0.11), 1.0)
		if is_cw:
			_clamp_crouch_hips_to_ground()

func _clamp_crouch_hips_to_ground() -> void:
	if _bone_hips < 0 or _bone_thigh_l < 0 or _bone_shin_l < 0 or _bone_thigh_r < 0 or _bone_shin_r < 0:
		return
	var hip_rx := skeleton.get_bone_pose_rotation(_bone_hips).get_euler().x
	var th_lx := hip_rx + skeleton.get_bone_pose_rotation(_bone_thigh_l).get_euler().x
	var sh_lx := skeleton.get_bone_pose_rotation(_bone_shin_l).get_euler().x
	var th_rx := hip_rx + skeleton.get_bone_pose_rotation(_bone_thigh_r).get_euler().x
	var sh_rx := skeleton.get_bone_pose_rotation(_bone_shin_r).get_euler().x
	var h_l := 0.05 + 0.41 * cos(th_lx) + 0.41 * cos(th_lx + sh_lx)
	var h_r := 0.05 + 0.41 * cos(th_rx) + 0.41 * cos(th_rx + sh_rx)
	var min_hip_y := maxf(h_l, h_r) - 0.014
	var hp := skeleton.get_bone_pose_position(_bone_hips)
	if hp.y < min_hip_y:
		hp.y = lerpf(hp.y, min_hip_y, 0.85)
		skeleton.set_bone_pose_position(_bone_hips, hp)

func _add_bone_rot_offset(bone_idx: int, euler_offset: Vector3, weight: float) -> void:
	if bone_idx < 0 or weight <= 0.001:
		return
	var cur_rot := skeleton.get_bone_pose_rotation(bone_idx)
	var delta_q := Quaternion.from_euler(euler_offset * weight)
	skeleton.set_bone_pose_rotation(bone_idx, (cur_rot * delta_q).normalized())

func _apply_jump_biomechanics(delta: float) -> void:
	var in_jump_phase := _current_anim.begins_with("jump") or _current_anim == "falling"
	var target_w := 1.0 if in_jump_phase else 0.0
	_proc_blend = move_toward(_proc_blend, target_w, delta * (14.0 if target_w > 0.5 else 9.0))
	if _proc_blend <= 0.002:
		return
	_jump_time += delta

	var w := _proc_blend
	var v_norm := clampf(_jump_vert_vel / 6.5, -1.6, 1.2)
	var h_norm := _jump_horiz_norm
	var side := _jump_side_input

	match _current_anim:
		"jump_prep":
			# Perpindahan berat tubuh ke kaki penumpu & kompensasi arah lari/samping
			var depth := 0.25 + 0.35 * (1.0 - minf(h_norm, 1.0))
			_add_bone_rot_offset(_bone_hips, Vector3(0.0, side * -0.10, side * 0.06), w)
			_add_bone_rot_offset(_bone_spine, Vector3(-0.08 * depth, side * 0.08, side * 0.05), w)
			_add_bone_rot_offset(_bone_chest, Vector3(-0.05 * depth, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_head, Vector3(0.10 * depth, 0.0, -side * 0.06), w)
			# Pastikan kedua kaki tetap rata menapak tanpa tembus lantai saat hips turun
			var hp := skeleton.get_bone_pose_position(_bone_hips)
			var hip_rx := skeleton.get_bone_pose_rotation(_bone_hips).get_euler().x if _bone_hips >= 0 else 0.0
			var th_lx := hip_rx + (skeleton.get_bone_pose_rotation(_bone_thigh_l).get_euler().x if _bone_thigh_l >= 0 else 0.0)
			var sh_lx := skeleton.get_bone_pose_rotation(_bone_shin_l).get_euler().x if _bone_shin_l >= 0 else 0.0
			var th_rx := hip_rx + (skeleton.get_bone_pose_rotation(_bone_thigh_r).get_euler().x if _bone_thigh_r >= 0 else 0.0)
			var sh_rx := skeleton.get_bone_pose_rotation(_bone_shin_r).get_euler().x if _bone_shin_r >= 0 else 0.0
			var h_l := 0.05 + 0.41 * cos(th_lx) + 0.41 * cos(th_lx + sh_lx)
			var h_r := 0.05 + 0.41 * cos(th_rx) + 0.41 * cos(th_rx + sh_rx)
			var min_hip_y := maxf(h_l, h_r) + 0.055
			hp.y = maxf(hp.y, min_hip_y)
			skeleton.set_bone_pose_position(_bone_hips, hp)
		"jump_takeoff":
			# Momentum dorongan ke atas & ayunan bahu alami
			_add_bone_rot_offset(_bone_spine, Vector3(0.04 - 0.10 * h_norm, 0.0, side * 0.08), w)
			_add_bone_rot_offset(_bone_arm_l, Vector3(0.18 * h_norm, 0.0, 0.08), w)
			_add_bone_rot_offset(_bone_arm_r, Vector3(-0.14 * h_norm, 0.0, -0.08), w)
		"jump_airborne", "jump_run_air", "jump_vault":
			# Ayunan tangan penyeimbang dinamis di udara (tidak pernah menggantung kaku)
			var sway := sin(_jump_time * 7.2) * 0.14
			var sway2 := cos(_jump_time * 5.8) * 0.09
			var fall_prep := clampf(1.0 - (_jump_ground_dist / 1.45), 0.0, 1.0) if _jump_vert_vel < 0.5 else 0.0
			var arm_lift := clampf(v_norm * 0.22, -0.25, 0.28)
			_add_bone_rot_offset(_bone_hips, Vector3(-0.06 * fall_prep, sway * 0.35, side * 0.12), w)
			_add_bone_rot_offset(_bone_spine, Vector3(-0.08 * h_norm + sway2 * 0.4, sway * 0.45, side * 0.08), w)
			_add_bone_rot_offset(_bone_chest, Vector3(-0.05 + sway2 * 0.5, -sway * 0.55, 0.0), w)
			_add_bone_rot_offset(_bone_head, Vector3(0.12 * h_norm - 0.10 * fall_prep, -sway * 0.25, -side * 0.10), w)
			_add_bone_rot_offset(_bone_arm_l, Vector3(arm_lift + sway * 1.15, 0.0, 0.14 + absf(side) * 0.16), w)
			_add_bone_rot_offset(_bone_arm_r, Vector3(arm_lift - sway * 1.15, 0.0, -0.14 - absf(side) * 0.16), w)
			_add_bone_rot_offset(_bone_fore_l, Vector3(0.16 + sway2 * 0.6, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_fore_r, Vector3(0.16 - sway2 * 0.6, 0.0, 0.0), w)
			# Kaki bersiap menyentuh tanah jika jarak ke lantai dekat
			_add_bone_rot_offset(_bone_thigh_l, Vector3(-0.25 * fall_prep + sway * 0.28, 0.0, maxf(0.0, -side) * 0.18), w)
			_add_bone_rot_offset(_bone_thigh_r, Vector3(-0.18 * fall_prep - sway * 0.28, 0.0, -maxf(0.0, side) * 0.18), w)
			_add_bone_rot_offset(_bone_shin_l, Vector3(0.38 * fall_prep, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_shin_r, Vector3(0.32 * fall_prep, 0.0, 0.0), w)
		"falling":
			var wind := sin(_jump_time * 11.0) * 0.12
			var land_ready := clampf(1.0 - (_jump_ground_dist / 1.65), 0.0, 1.0)
			_add_bone_rot_offset(_bone_spine, Vector3(-0.10 + land_ready * -0.12, wind * 0.35, 0.0), w)
			_add_bone_rot_offset(_bone_head, Vector3(-0.18 * land_ready, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_arm_l, Vector3(wind * 0.85, 0.0, 0.22), w)
			_add_bone_rot_offset(_bone_arm_r, Vector3(-wind * 0.85, 0.0, -0.22), w)
			_add_bone_rot_offset(_bone_thigh_l, Vector3(0.16 * land_ready, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_shin_l, Vector3(-0.28 * land_ready, 0.0, 0.0), w)
		"jump_land":
			# Kompresi pendaratan proporsional dengan dampak benturan, kaki tetap di lantai tanpa tembus tanah
			var imp := clampf(_jump_impact_norm, 0.18, 1.0)
			_add_bone_rot_offset(_bone_spine, Vector3(-0.14 * imp, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_head, Vector3(0.18 * imp, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_thigh_l, Vector3(0.28 * imp, 0.0, 0.03), w)
			_add_bone_rot_offset(_bone_thigh_r, Vector3(0.28 * imp, 0.0, -0.03), w)
			_add_bone_rot_offset(_bone_shin_l, Vector3(-0.52 * imp, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_shin_r, Vector3(-0.52 * imp, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_foot_l, Vector3(0.24 * imp, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_foot_r, Vector3(0.24 * imp, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_arm_l, Vector3(0.24 * imp, 0.0, 0.16 * imp), w)
			_add_bone_rot_offset(_bone_arm_r, Vector3(0.24 * imp, 0.0, -0.16 * imp), w)
			var extra_drop := 0.10 * imp
			var hp := skeleton.get_bone_pose_position(_bone_hips)
			var hip_rx := skeleton.get_bone_pose_rotation(_bone_hips).get_euler().x if _bone_hips >= 0 else 0.0
			var th_lx := hip_rx + (skeleton.get_bone_pose_rotation(_bone_thigh_l).get_euler().x if _bone_thigh_l >= 0 else 0.0)
			var sh_lx := skeleton.get_bone_pose_rotation(_bone_shin_l).get_euler().x if _bone_shin_l >= 0 else 0.0
			var th_rx := hip_rx + (skeleton.get_bone_pose_rotation(_bone_thigh_r).get_euler().x if _bone_thigh_r >= 0 else 0.0)
			var sh_rx := skeleton.get_bone_pose_rotation(_bone_shin_r).get_euler().x if _bone_shin_r >= 0 else 0.0
			var h_l := 0.05 + 0.41 * cos(th_lx) + 0.41 * cos(th_lx + sh_lx)
			var h_r := 0.05 + 0.41 * cos(th_rx) + 0.41 * cos(th_rx + sh_rx)
			var min_hip_y := maxf(h_l, h_r) + 0.055
			hp.y = maxf(clampf(hp.y - extra_drop, 0.68, 0.89), min_hip_y)
			skeleton.set_bone_pose_position(_bone_hips, hp)
		"jump_recover":
			# Pengembalian postur halus menuju berdiri/berjalan
			var rec_t := clampf(_jump_time / 0.22, 0.0, 1.0)
			var ease_inv := 1.0 - rec_t
			_add_bone_rot_offset(_bone_spine, Vector3(-0.08 * ease_inv, 0.0, 0.0), w)
			_add_bone_rot_offset(_bone_head, Vector3(0.08 * ease_inv, 0.0, 0.0), w)

func _apply_driving_biomechanics() -> void:
	var s := _drive_steer
	var accel_lean := (_drive_throttle * 0.065) - (_drive_brake * 0.085)
	if _current_anim == "ride_moto":
		_add_bone_rot_offset(_bone_spine, Vector3(accel_lean * 0.85, s * 0.08, -s * 0.14), 1.0)
		_add_bone_rot_offset(_bone_chest, Vector3(accel_lean * 0.65, s * 0.06, -s * 0.10), 1.0)
		_add_bone_rot_offset(_bone_head, Vector3(-accel_lean * 0.55, s * 0.24, s * 0.12), 1.0)
		_add_bone_rot_offset(_bone_arm_l, Vector3(-s * 0.14, 0.0, 0.0), 1.0)
		_add_bone_rot_offset(_bone_arm_r, Vector3(s * 0.14, 0.0, 0.0), 1.0)
		return

	# Mobil: tangan kiri & kanan mengikuti putaran setir, kepala melirik belokan, kaki menekan pedal
	_add_bone_rot_offset(_bone_spine, Vector3(accel_lean, s * 0.04, -s * 0.04), 1.0)
	_add_bone_rot_offset(_bone_chest, Vector3(accel_lean * 0.7, s * 0.05, 0.0), 1.0)
	_add_bone_rot_offset(_bone_head, Vector3(-accel_lean * 0.6, s * 0.22, s * 0.04), 1.0)
	_add_bone_rot_offset(_bone_arm_l, Vector3(-s * 0.28, s * 0.14, -absf(s) * 0.06), 1.0)
	_add_bone_rot_offset(_bone_arm_r, Vector3(s * 0.28, s * 0.14, absf(s) * 0.06), 1.0)
	_add_bone_rot_offset(_bone_fore_l, Vector3(maxf(0.0, s) * 0.18 - maxf(0.0, -s) * 0.10, 0.0, 0.0), 1.0)
	_add_bone_rot_offset(_bone_fore_r, Vector3(maxf(0.0, -s) * 0.18 - maxf(0.0, s) * 0.10, 0.0, 0.0), 1.0)
	_add_bone_rot_offset(_bone_shin_r, Vector3(_drive_throttle * 0.14 - _drive_brake * 0.12, 0.0, 0.0), 1.0)
	_add_bone_rot_offset(_bone_foot_r, Vector3(-_drive_throttle * 0.24 + _drive_brake * 0.16, 0.0, 0.0), 1.0)

func _build_skeleton_and_meshes() -> void:
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	add_child(skeleton)

	# 17-Bone Hierarchical Human Skeleton
	_bone_hips = _add_bone("Hips", -1, Vector3(0, 0.94, 0))
	_bone_spine = _add_bone("Spine", _bone_hips, Vector3(0, 0.13, 0))
	_bone_chest = _add_bone("Chest", _bone_spine, Vector3(0, 0.21, 0))
	_neck_idx = _add_bone("Neck", _bone_chest, Vector3(0, 0.24, 0))
	_bone_head = _add_bone("Head", _neck_idx, Vector3(0, 0.10, 0))

	_bone_arm_l = _add_bone("UpperArm_L", _bone_chest, Vector3(-0.225, 0.18, 0))
	_bone_fore_l = _add_bone("Forearm_L", _bone_arm_l, Vector3(0, -0.26, 0))
	_add_bone("Hand_L", _bone_fore_l, Vector3(0, -0.24, 0))

	_bone_arm_r = _add_bone("UpperArm_R", _bone_chest, Vector3(0.225, 0.18, 0))
	_bone_fore_r = _add_bone("Forearm_R", _bone_arm_r, Vector3(0, -0.26, 0))
	_add_bone("Hand_R", _bone_fore_r, Vector3(0, -0.24, 0))

	_bone_thigh_l = _add_bone("Thigh_L", _bone_hips, Vector3(-0.105, -0.05, 0))
	_bone_shin_l = _add_bone("Shin_L", _bone_thigh_l, Vector3(0, -0.41, 0))
	_bone_foot_l = _add_bone("Foot_L", _bone_shin_l, Vector3(0, -0.41, 0))

	_bone_thigh_r = _add_bone("Thigh_R", _bone_hips, Vector3(0.105, -0.05, 0))
	_bone_shin_r = _add_bone("Shin_R", _bone_thigh_r, Vector3(0, -0.41, 0))
	_bone_foot_r = _add_bone("Foot_R", _bone_shin_r, Vector3(0, -0.41, 0))
	skeleton.reset_bone_poses()

	_build_hand_pistol_mesh()

	# 1. Pinggul, Celana Atas & Ikat Pinggang + Gesper Logam
	var pelvis_loft := _make_elliptic_loft([
		{"y": -0.09, "rx": 0.175, "rz": 0.125},
		{"y": 0.0, "rx": 0.185, "rz": 0.132},
		{"y": 0.09, "rx": 0.172, "rz": 0.122},
	], 14)
	_attach_mesh("Hips", pelvis_loft, _pants_mat, Vector3.ZERO)

	var belt_loft := _make_elliptic_loft([
		{"y": 0.06, "rx": 0.178, "rz": 0.128},
		{"y": 0.11, "rx": 0.176, "rz": 0.126},
	], 14)
	_attach_mesh("Hips", belt_loft, _belt_mat, Vector3.ZERO)
	var buckle := BoxMesh.new()
	buckle.size = Vector3(0.055, 0.044, 0.022)
	var buckle_mi := _attach_mesh("Hips", buckle, _buckle_mat, Vector3(0, 0.085, -0.126))
	_set_detail_cull(buckle_mi, 28.0)

	# 2. Pinggang & Dada Anatomis (dengan Kerah Jaket, Ritsleting, & Saku)
	var waist_loft := _make_elliptic_loft([
		{"y": -0.04, "rx": 0.168, "rz": 0.120},
		{"y": 0.10, "rx": 0.162, "rz": 0.118},
		{"y": 0.22, "rx": 0.182, "rz": 0.130},
	], 14)
	_attach_mesh("Spine", waist_loft, _shirt_mat, Vector3.ZERO)

	_torso_root = Node3D.new()
	_torso_root.name = "ChestVisualRoot"
	var chest_attach := BoneAttachment3D.new()
	chest_attach.bone_name = "Chest"
	skeleton.add_child(chest_attach)
	chest_attach.add_child(_torso_root)
	_chest_attach = _torso_root

	var hips_attach := BoneAttachment3D.new()
	hips_attach.bone_name = "Hips"
	skeleton.add_child(hips_attach)
	_hips_attach = Node3D.new()
	_hips_attach.name = "HipsGearRoot"
	hips_attach.add_child(_hips_attach)

	var chest_loft := _make_elliptic_loft([
		{"y": -0.02, "rx": 0.182, "rz": 0.132},
		{"y": 0.11, "rx": 0.215, "rz": 0.140},
		{"y": 0.20, "rx": 0.222, "rz": 0.125},
		{"y": 0.25, "rx": 0.115, "rz": 0.095},
	], 16)
	_add_child_mesh(_torso_root, chest_loft, _shirt_mat, Vector3.ZERO)

	_shirt_collar_nodes.clear()
	var collar_loft := _make_elliptic_loft([
		{"y": 0.22, "rx": 0.098, "rz": 0.092},
		{"y": 0.28, "rx": 0.082, "rz": 0.080},
	], 12)
	_shirt_collar_nodes.append(_add_child_mesh(_torso_root, collar_loft, _shirt_trim_mat, Vector3.ZERO))

	var placket := BoxMesh.new()
	placket.size = Vector3(0.032, 0.42, 0.026)
	var pl_mi := _add_child_mesh(_torso_root, placket, _shirt_trim_mat, Vector3(0, 0.04, -0.136))
	_set_detail_cull(pl_mi, 32.0)
	_shirt_collar_nodes.append(pl_mi)

	var pocket := BoxMesh.new()
	pocket.size = Vector3(0.08, 0.09, 0.02)
	var pk_mi := _add_child_mesh(_torso_root, pocket, _shirt_trim_mat, Vector3(-0.095, 0.09, -0.138))
	_set_detail_cull(pk_mi, 28.0)
	_shirt_collar_nodes.append(pk_mi)

	# Bahu bulat menyatu
	var shoulder_cap := SphereMesh.new()
	shoulder_cap.radius = 0.072
	shoulder_cap.height = 0.13
	_add_child_mesh(_torso_root, shoulder_cap, _shirt_mat, Vector3(-0.215, 0.18, 0))
	_add_child_mesh(_torso_root, shoulder_cap, _shirt_mat, Vector3(0.215, 0.18, 0))

	# 3. Leher & Kepala Terpahat + Fitur Wajah Lengkap
	var neck_loft := _make_elliptic_loft([
		{"y": -0.03, "rx": 0.068, "rz": 0.068},
		{"y": 0.11, "rx": 0.058, "rz": 0.060},
	], 12)
	_attach_mesh("Neck", neck_loft, _skin_mat, Vector3.ZERO)

	var head_attach := BoneAttachment3D.new()
	head_attach.bone_name = "Head"
	skeleton.add_child(head_attach)
	_head_attach = Node3D.new()
	_head_attach.name = "HeadGearRoot"
	head_attach.add_child(_head_attach)

	_build_duty_uniform_gear()

	var head_loft := _make_sculpted_head()
	_add_child_mesh(head_attach, head_loft, _skin_mat, Vector3.ZERO)

	# Hidung berbatang & ujung hidung
	var nose_bridge := BoxMesh.new()
	nose_bridge.size = Vector3(0.020, 0.046, 0.030)
	var n_b_mi := _add_child_mesh(head_attach, nose_bridge, _skin_mat, Vector3(0, 0.088, -0.112))
	n_b_mi.rotation_degrees = Vector3(-16, 0, 0)
	_set_detail_cull(n_b_mi, 34.0)
	var nose_tip := SphereMesh.new()
	nose_tip.radius = 0.015
	nose_tip.height = 0.026
	_set_detail_cull(_add_child_mesh(head_attach, nose_tip, _skin_mat, Vector3(0, 0.064, -0.125)), 34.0)

	# Bibir atas & bawah
	var mouth_mesh := CapsuleMesh.new()
	mouth_mesh.radius = 0.008
	mouth_mesh.height = 0.046
	var m_mi := _add_child_mesh(head_attach, mouth_mesh, _lip_mat, Vector3(0, 0.030, -0.114))
	m_mi.rotation_degrees = Vector3(0, 0, 90)
	_set_detail_cull(m_mi, 30.0)

	# Mata berlapis (sklera, iris cokelat, pupil) + alis + telinga
	var sclera_mesh := SphereMesh.new()
	sclera_mesh.radius = 0.018
	sclera_mesh.height = 0.026
	var iris_mesh := SphereMesh.new()
	iris_mesh.radius = 0.011
	iris_mesh.height = 0.018
	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.006
	pupil_mesh.height = 0.010
	var brow_mesh := BoxMesh.new()
	brow_mesh.size = Vector3(0.038, 0.010, 0.014)
	var ear_mesh := SphereMesh.new()
	ear_mesh.radius = 0.022
	ear_mesh.height = 0.052

	_eye_nodes.clear()
	for sx: float in [-1.0, 1.0]:
		var eye_pivot := Node3D.new()
		eye_pivot.position = Vector3(sx * 0.038, 0.105, -0.104)
		head_attach.add_child(eye_pivot)
		_set_detail_cull(_add_child_mesh(eye_pivot, sclera_mesh, _eye_white_mat, Vector3.ZERO), 30.0)
		_set_detail_cull(_add_child_mesh(eye_pivot, iris_mesh, _iris_mat, Vector3(0, 0, -0.010)), 24.0)
		_set_detail_cull(_add_child_mesh(eye_pivot, pupil_mesh, _pupil_mat, Vector3(0, 0, -0.014)), 20.0)
		_eye_nodes.append(eye_pivot)

		var b_mi := _add_child_mesh(head_attach, brow_mesh, _hair_mat, Vector3(sx * 0.038, 0.130, -0.108))
		b_mi.rotation_degrees = Vector3(0, 0, sx * -5.0)
		_set_detail_cull(b_mi, 30.0)
		var ear_mi := _add_child_mesh(head_attach, ear_mesh, _skin_mat, Vector3(sx * 0.106, 0.088, 0.004))
		ear_mi.scale = Vector3(0.42, 1.0, 0.72)
		_set_detail_cull(ear_mi, 34.0)

	# 3 Gaya Rambut 3D Berlapis
	_hair_style_nodes.clear()
	# Style 0: Cepak Rapi Urban
	var h0 := Node3D.new()
	head_attach.add_child(h0)
	var h0_top := _make_elliptic_loft([
		{"y": 0.11, "rx": 0.108, "rz": 0.118},
		{"y": 0.18, "rx": 0.102, "rz": 0.112},
		{"y": 0.22, "rx": 0.072, "rz": 0.082},
	], 14)
	_add_child_mesh(h0, h0_top, _hair_mat, Vector3(0, 0.005, 0.008))
	var h0_back := BoxMesh.new()
	h0_back.size = Vector3(0.185, 0.135, 0.105)
	_add_child_mesh(h0, h0_back, _hair_mat, Vector3(0, 0.105, 0.068))
	_hair_style_nodes.append(h0)

	# Style 1: Belah Samping Bervolume
	var h1 := Node3D.new()
	head_attach.add_child(h1)
	_add_child_mesh(h1, h0_top, _hair_mat, Vector3(0, 0.010, 0.006))
	var quiff := CapsuleMesh.new()
	quiff.radius = 0.048
	quiff.height = 0.14
	var q_mi := _add_child_mesh(h1, quiff, _hair_mat, Vector3(-0.025, 0.195, -0.055))
	q_mi.rotation_degrees = Vector3(12, 0, 74)
	_add_child_mesh(h1, h0_back, _hair_mat, Vector3(0, 0.105, 0.068))
	_hair_style_nodes.append(h1)

	# Style 2: Undercut Modern
	var h2 := Node3D.new()
	head_attach.add_child(h2)
	var h2_crest := BoxMesh.new()
	h2_crest.size = Vector3(0.115, 0.072, 0.195)
	_add_child_mesh(h2, h2_crest, _hair_mat, Vector3(0, 0.205, -0.005))
	_add_child_mesh(h2, h0_back, _hair_mat, Vector3(0, 0.115, 0.066))
	_hair_style_nodes.append(h2)

	# Style 3: Kuncir Belakang (Ponytail)
	var h3 := Node3D.new()
	head_attach.add_child(h3)
	_add_child_mesh(h3, h0_top, _hair_mat, Vector3(0, 0.005, 0.008))
	var pony := CapsuleMesh.new()
	pony.radius = 0.042
	pony.height = 0.22
	var pn_mi := _add_child_mesh(h3, pony, _hair_mat, Vector3(0, 0.075, 0.155))
	pn_mi.rotation_degrees = Vector3(28, 0, 0)
	_hair_style_nodes.append(h3)

	# Style 4: Keriting Fade
	var h4 := Node3D.new()
	head_attach.add_child(h4)
	var curl_m := SphereMesh.new()
	curl_m.radius = 0.056
	curl_m.height = 0.09
	for coff: Vector3 in [
		Vector3(0.0, 0.205, 0.0),
		Vector3(-0.052, 0.195, -0.02),
		Vector3(0.052, 0.195, -0.02),
		Vector3(-0.045, 0.19, 0.045),
		Vector3(0.045, 0.19, 0.045),
		Vector3(0.0, 0.19, -0.06),
	]:
		_add_child_mesh(h4, curl_m, _hair_mat, coff)
	_add_child_mesh(h4, h0_back, _hair_mat, Vector3(0, 0.11, 0.068))
	_hair_style_nodes.append(h4)

	var hair_female_mesh := BoxMesh.new()
	hair_female_mesh.size = Vector3(0.205, 0.24, 0.105)
	_hair_long_back = _add_child_mesh(head_attach, hair_female_mesh, _hair_mat, Vector3(0, 0.02, 0.074))
	_hair_long_back.visible = false

	if follow_global_profile:
		_build_modular_wardrobe_nodes()

	# 4. Lengan Atas (Lengan Baju), Lengan Bawah (Kulit + Jam Tangan), & Tangan Berbentuk
	var upper_arm_loft := _make_elliptic_loft([
		{"y": 0.03, "rx": 0.066, "rz": 0.066},
		{"y": -0.14, "rx": 0.058, "rz": 0.058},
		{"y": -0.26, "rx": 0.050, "rz": 0.050},
	], 10)
	_attach_mesh("UpperArm_L", upper_arm_loft, _shirt_mat, Vector3.ZERO)
	_attach_mesh("UpperArm_R", upper_arm_loft, _shirt_mat, Vector3.ZERO)

	var forearm_loft := _make_elliptic_loft([
		{"y": 0.02, "rx": 0.048, "rz": 0.048},
		{"y": -0.11, "rx": 0.044, "rz": 0.044},
		{"y": -0.24, "rx": 0.034, "rz": 0.030},
	], 10)
	_attach_mesh("Forearm_L", forearm_loft, _skin_mat, Vector3.ZERO)
	_attach_mesh("Forearm_R", forearm_loft, _skin_mat, Vector3.ZERO)

	var watch_mesh := CylinderMesh.new()
	watch_mesh.top_radius = 0.038
	watch_mesh.bottom_radius = 0.038
	watch_mesh.height = 0.024
	watch_mesh.radial_segments = 12
	_set_detail_cull(_attach_mesh("Forearm_L", watch_mesh, _buckle_mat, Vector3(0, -0.20, 0)), 26.0)

	var hand_palm := BoxMesh.new()
	hand_palm.size = Vector3(0.032, 0.095, 0.068)
	var thumb_mesh := CapsuleMesh.new()
	thumb_mesh.radius = 0.011
	thumb_mesh.height = 0.048
	for side_hand: String in ["Hand_L", "Hand_R"]:
		_attach_mesh(side_hand, hand_palm, _skin_mat, Vector3(0, -0.042, -0.006))
		var t_sx: float = 1.0 if side_hand == "Hand_L" else -1.0
		var t_mi: MeshInstance3D = _attach_mesh(side_hand, thumb_mesh, _skin_mat, Vector3(t_sx * 0.016, -0.026, -0.036))
		t_mi.rotation_degrees = Vector3(-35, 0, t_sx * 22)
		_set_detail_cull(t_mi, 24.0)

	# 5. Paha, Betis & Sepatu Sneakers Terpahat pada Engkel
	var thigh_loft := _make_elliptic_loft([
		{"y": 0.02, "rx": 0.092, "rz": 0.092},
		{"y": -0.20, "rx": 0.080, "rz": 0.082},
		{"y": -0.41, "rx": 0.064, "rz": 0.066},
	], 12)
	_attach_mesh("Thigh_L", thigh_loft, _pants_mat, Vector3.ZERO)
	_attach_mesh("Thigh_R", thigh_loft, _pants_mat, Vector3.ZERO)

	var shin_loft := _make_elliptic_loft([
		{"y": 0.02, "rx": 0.064, "rz": 0.066},
		{"y": -0.18, "rx": 0.062, "rz": 0.065},
		{"y": -0.40, "rx": 0.050, "rz": 0.052},
	], 12)
	_shin_meshes.clear()
	_shin_meshes.append(_attach_mesh("Shin_L", shin_loft, _pants_mat, Vector3.ZERO))
	_shin_meshes.append(_attach_mesh("Shin_R", shin_loft, _pants_mat, Vector3.ZERO))

	# Saku Cargo pada paha luar
	_cargo_pocket_nodes.clear()
	var c_pkt := BoxMesh.new()
	c_pkt.size = Vector3(0.036, 0.13, 0.11)
	var cp_l := _attach_mesh("Thigh_L", c_pkt, _pants_mat, Vector3(0.088, -0.22, 0.0))
	var cp_r := _attach_mesh("Thigh_R", c_pkt, _pants_mat, Vector3(-0.088, -0.22, 0.0))
	cp_l.visible = false
	cp_r.visible = false
	_cargo_pocket_nodes.append(cp_l)
	_cargo_pocket_nodes.append(cp_r)

	# 4 Gaya Sepatu: Sneakers, Boots, Pantofel/Loafers, Sandal Kasual
	_shoe_style_nodes = {"sneakers": [], "boots": [], "loafers": [], "sandals": []}
	var shoe_upper := _make_sculpted_shoe()
	var shoe_sole := BoxMesh.new()
	shoe_sole.size = Vector3(0.118, 0.026, 0.255)
	var boot_shaft := CylinderMesh.new()
	boot_shaft.top_radius = 0.062
	boot_shaft.bottom_radius = 0.066
	boot_shaft.height = 0.15
	boot_shaft.radial_segments = 10
	var sandal_sole := BoxMesh.new()
	sandal_sole.size = Vector3(0.112, 0.018, 0.245)
	var sandal_strap := BoxMesh.new()
	sandal_strap.size = Vector3(0.116, 0.022, 0.036)
	var loafer_body := BoxMesh.new()
	loafer_body.size = Vector3(0.106, 0.056, 0.238)
	var bare_foot := BoxMesh.new()
	bare_foot.size = Vector3(0.094, 0.044, 0.215)

	for side_foot: String in ["Foot_L", "Foot_R"]:
		var g_snk := Node3D.new()
		_add_child_mesh(g_snk, shoe_upper, _shoe_mat, Vector3.ZERO)
		_add_child_mesh(g_snk, shoe_sole, _sole_mat, Vector3(0, -0.057, -0.048))
		var ba_snk := BoneAttachment3D.new()
		ba_snk.bone_name = side_foot
		skeleton.add_child(ba_snk)
		ba_snk.add_child(g_snk)
		_shoe_style_nodes["sneakers"].append(g_snk)

		var g_boot := Node3D.new()
		_add_child_mesh(g_boot, shoe_upper, _shoe_mat, Vector3.ZERO)
		_add_child_mesh(g_boot, boot_shaft, _shoe_mat, Vector3(0, 0.065, -0.008))
		_add_child_mesh(g_boot, shoe_sole, _belt_mat, Vector3(0, -0.057, -0.048))
		g_boot.visible = false
		ba_snk.add_child(g_boot)
		_shoe_style_nodes["boots"].append(g_boot)

		var g_loafer := Node3D.new()
		_add_child_mesh(g_loafer, loafer_body, _shoe_mat, Vector3(0, -0.022, -0.045))
		_add_child_mesh(g_loafer, sandal_sole, _belt_mat, Vector3(0, -0.054, -0.048))
		g_loafer.visible = false
		ba_snk.add_child(g_loafer)
		_shoe_style_nodes["loafers"].append(g_loafer)

		var g_sand := Node3D.new()
		_add_child_mesh(g_sand, bare_foot, _skin_mat, Vector3(0, -0.026, -0.042))
		_add_child_mesh(g_sand, sandal_sole, _shoe_mat, Vector3(0, -0.056, -0.048))
		_add_child_mesh(g_sand, sandal_strap, _shoe_mat, Vector3(0, -0.008, -0.072))
		_add_child_mesh(g_sand, sandal_strap, _shoe_mat, Vector3(0, 0.002, -0.012))
		g_sand.visible = false
		ba_snk.add_child(g_sand)
		_shoe_style_nodes["sandals"].append(g_sand)

func _build_modular_wardrobe_nodes() -> void:
	_hoodie_nodes.clear()
	_vest_nodes.clear()
	_glasses_nodes.clear()
	_hat_nodes.clear()
	_bag_nodes.clear()

	# Hoodie (belakang leher + saku depan)
	if _torso_root != null:
		var hood_m := SphereMesh.new()
		hood_m.radius = 0.095
		hood_m.height = 0.13
		var hd := _add_child_mesh(_torso_root, hood_m, _shirt_mat, Vector3(0, 0.23, 0.095))
		hd.visible = false
		_hoodie_nodes.append(hd)
		var kang := BoxMesh.new()
		kang.size = Vector3(0.24, 0.11, 0.032)
		var kp := _add_child_mesh(_torso_root, kang, _shirt_trim_mat, Vector3(0, -0.01, -0.140))
		kp.visible = false
		_hoodie_nodes.append(kp)

		# Rompi Casual
		var vest_mat := StandardMaterial3D.new()
		vest_mat.albedo_color = Color(0.14, 0.16, 0.18)
		vest_mat.roughness = 0.78
		var vp_m := BoxMesh.new()
		vp_m.size = Vector3(0.16, 0.34, 0.028)
		var vp_l := _add_child_mesh(_torso_root, vp_m, vest_mat, Vector3(-0.095, 0.07, -0.135))
		var vp_r := _add_child_mesh(_torso_root, vp_m, vest_mat, Vector3(0.095, 0.07, -0.135))
		var vp_b_m := BoxMesh.new()
		vp_b_m.size = Vector3(0.36, 0.36, 0.032)
		var vp_b := _add_child_mesh(_torso_root, vp_b_m, vest_mat, Vector3(0, 0.07, 0.135))
		vp_l.visible = false
		vp_r.visible = false
		vp_b.visible = false
		_vest_nodes.append_array([vp_l, vp_r, vp_b])

		# 3 Model Tas (Ransel, Selempang, Duffle)
		var bag_dark := StandardMaterial3D.new()
		bag_dark.albedo_color = Color(0.14, 0.15, 0.17)
		bag_dark.roughness = 0.72
		var bag_olive := StandardMaterial3D.new()
		bag_olive.albedo_color = Color(0.24, 0.28, 0.20)
		bag_olive.roughness = 0.78
		var bag_tan := StandardMaterial3D.new()
		bag_tan.albedo_color = Color(0.42, 0.28, 0.16)
		bag_tan.roughness = 0.66

		var g_bp := Node3D.new()
		var bp_body := BoxMesh.new()
		bp_body.size = Vector3(0.28, 0.36, 0.15)
		_add_child_mesh(g_bp, bp_body, bag_olive, Vector3(0, 0.06, 0.21))
		var bp_pkt := BoxMesh.new()
		bp_pkt.size = Vector3(0.22, 0.16, 0.05)
		_add_child_mesh(g_bp, bp_pkt, bag_dark, Vector3(0, -0.02, 0.295))
		var bp_strap := BoxMesh.new()
		bp_strap.size = Vector3(0.038, 0.34, 0.022)
		_add_child_mesh(g_bp, bp_strap, bag_dark, Vector3(-0.11, 0.11, -0.14))
		_add_child_mesh(g_bp, bp_strap, bag_dark, Vector3(0.11, 0.11, -0.14))
		g_bp.visible = false
		_torso_root.add_child(g_bp)
		_bag_nodes.append(g_bp)

		var g_sl := Node3D.new()
		var sl_strap := BoxMesh.new()
		sl_strap.size = Vector3(0.032, 0.44, 0.024)
		var ss_mi := _add_child_mesh(g_sl, sl_strap, bag_dark, Vector3(0.0, 0.08, -0.142))
		ss_mi.rotation_degrees = Vector3(0, 0, -42)
		var sl_pouch := BoxMesh.new()
		sl_pouch.size = Vector3(0.18, 0.15, 0.085)
		_add_child_mesh(g_sl, sl_pouch, bag_tan, Vector3(0.18, -0.08, 0.06))
		g_sl.visible = false
		_torso_root.add_child(g_sl)
		_bag_nodes.append(g_sl)

		var g_df := Node3D.new()
		var df_cyl := CylinderMesh.new()
		df_cyl.top_radius = 0.088
		df_cyl.bottom_radius = 0.088
		df_cyl.height = 0.38
		df_cyl.radial_segments = 12
		var df_mi := _add_child_mesh(g_df, df_cyl, bag_dark, Vector3(0.0, 0.0, 0.21))
		df_mi.rotation_degrees = Vector3(0, 0, 90)
		var df_band := BoxMesh.new()
		df_band.size = Vector3(0.028, 0.185, 0.185)
		_add_child_mesh(g_df, df_band, bag_tan, Vector3(-0.10, 0.0, 0.21))
		_add_child_mesh(g_df, df_band, bag_tan, Vector3(0.10, 0.0, 0.21))
		var df_strap := BoxMesh.new()
		df_strap.size = Vector3(0.032, 0.32, 0.020)
		_add_child_mesh(g_df, df_strap, bag_dark, Vector3(-0.10, 0.12, -0.135))
		_add_child_mesh(g_df, df_strap, bag_dark, Vector3(0.10, 0.12, -0.135))
		g_df.visible = false
		_torso_root.add_child(g_df)
		_bag_nodes.append(g_df)

	# Kacamata & Topi terikat ke HeadGearRoot (_head_attach)
	if _head_attach != null:
		var dark_lens := StandardMaterial3D.new()
		dark_lens.albedo_color = Color(0.05, 0.05, 0.07)
		dark_lens.roughness = 0.08
		dark_lens.metallic = 0.72
		var clear_lens := StandardMaterial3D.new()
		clear_lens.albedo_color = Color(0.75, 0.86, 0.94, 0.35)
		clear_lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		clear_lens.roughness = 0.05
		var frame_blk := StandardMaterial3D.new()
		frame_blk.albedo_color = Color(0.08, 0.08, 0.09)
		frame_blk.metallic = 0.4
		frame_blk.roughness = 0.35
		var frame_gold := StandardMaterial3D.new()
		frame_gold.albedo_color = Color(0.84, 0.68, 0.26)
		frame_gold.metallic = 0.88
		frame_gold.roughness = 0.24

		var lens_box := BoxMesh.new()
		lens_box.size = Vector3(0.058, 0.034, 0.012)
		var bridge_m := BoxMesh.new()
		bridge_m.size = Vector3(0.032, 0.009, 0.012)
		var arm_m := BoxMesh.new()
		arm_m.size = Vector3(0.008, 0.008, 0.13)

		# 0: Sunglasses
		var g_sun := Node3D.new()
		_add_child_mesh(g_sun, lens_box, dark_lens, Vector3(-0.041, 0.106, -0.128))
		_add_child_mesh(g_sun, lens_box, dark_lens, Vector3(0.041, 0.106, -0.128))
		_add_child_mesh(g_sun, bridge_m, frame_blk, Vector3(0, 0.112, -0.128))
		_add_child_mesh(g_sun, arm_m, frame_blk, Vector3(-0.072, 0.108, -0.068))
		_add_child_mesh(g_sun, arm_m, frame_blk, Vector3(0.072, 0.108, -0.068))
		g_sun.visible = false
		_head_attach.add_child(g_sun)
		_glasses_nodes.append(g_sun)

		# 1: Kotak Baca
		var g_sq := Node3D.new()
		var sq_frame := BoxMesh.new()
		sq_frame.size = Vector3(0.064, 0.040, 0.010)
		_add_child_mesh(g_sq, sq_frame, frame_blk, Vector3(-0.041, 0.106, -0.127))
		_add_child_mesh(g_sq, sq_frame, frame_blk, Vector3(0.041, 0.106, -0.127))
		_add_child_mesh(g_sq, lens_box, clear_lens, Vector3(-0.041, 0.106, -0.130))
		_add_child_mesh(g_sq, lens_box, clear_lens, Vector3(0.041, 0.106, -0.130))
		_add_child_mesh(g_sq, bridge_m, frame_blk, Vector3(0, 0.112, -0.128))
		g_sq.visible = false
		_head_attach.add_child(g_sq)
		_glasses_nodes.append(g_sq)

		# 2: Aviator
		var g_av := Node3D.new()
		var av_lens := CylinderMesh.new()
		av_lens.top_radius = 0.028
		av_lens.bottom_radius = 0.028
		av_lens.height = 0.010
		av_lens.radial_segments = 12
		var avl := _add_child_mesh(g_av, av_lens, dark_lens, Vector3(-0.041, 0.104, -0.129))
		avl.rotation_degrees = Vector3(90, 0, 0)
		var avr := _add_child_mesh(g_av, av_lens, dark_lens, Vector3(0.041, 0.104, -0.129))
		avr.rotation_degrees = Vector3(90, 0, 0)
		_add_child_mesh(g_av, bridge_m, frame_gold, Vector3(0, 0.118, -0.129))
		_add_child_mesh(g_av, arm_m, frame_gold, Vector3(-0.072, 0.108, -0.068))
		_add_child_mesh(g_av, arm_m, frame_gold, Vector3(0.072, 0.108, -0.068))
		g_av.visible = false
		_head_attach.add_child(g_av)
		_glasses_nodes.append(g_av)

		# 4 Model Topi: Baseball Cap, Beanie/Kupluk, Peci, Fedora
		var cap_mat := StandardMaterial3D.new()
		cap_mat.albedo_color = Color(0.16, 0.22, 0.34)
		cap_mat.roughness = 0.78
		var beanie_mat := StandardMaterial3D.new()
		beanie_mat.albedo_color = Color(0.56, 0.18, 0.16)
		beanie_mat.roughness = 0.90
		var peci_mat := StandardMaterial3D.new()
		peci_mat.albedo_color = Color(0.06, 0.06, 0.07)
		peci_mat.roughness = 0.92
		var fedora_mat := StandardMaterial3D.new()
		fedora_mat.albedo_color = Color(0.28, 0.21, 0.15)
		fedora_mat.roughness = 0.80

		# Baseball Cap
		var g_cap := Node3D.new()
		var cap_crown := SphereMesh.new()
		cap_crown.radius = 0.128
		cap_crown.height = 0.175
		_add_child_mesh(g_cap, cap_crown, cap_mat, Vector3(0, 0.170, 0.014))
		var cap_band := CylinderMesh.new()
		cap_band.top_radius = 0.124
		cap_band.bottom_radius = 0.126
		cap_band.height = 0.048
		cap_band.radial_segments = 16
		_add_child_mesh(g_cap, cap_band, cap_mat, Vector3(0, 0.160, 0.016))
		var cap_visor := BoxMesh.new()
		cap_visor.size = Vector3(0.180, 0.014, 0.128)
		var cv_mi := _add_child_mesh(g_cap, cap_visor, cap_mat, Vector3(0, 0.148, -0.124))
		cv_mi.rotation_degrees = Vector3(10, 0, 0)
		g_cap.visible = false
		_head_attach.add_child(g_cap)
		_hat_nodes.append(g_cap)

		# Beanie / Kupluk
		var g_bn := Node3D.new()
		var bn_dome := SphereMesh.new()
		bn_dome.radius = 0.128
		bn_dome.height = 0.21
		_add_child_mesh(g_bn, bn_dome, beanie_mat, Vector3(0, 0.178, 0.016))
		var bn_cuff := CylinderMesh.new()
		bn_cuff.top_radius = 0.130
		bn_cuff.bottom_radius = 0.128
		bn_cuff.height = 0.050
		bn_cuff.radial_segments = 14
		_add_child_mesh(g_bn, bn_cuff, beanie_mat, Vector3(0, 0.158, 0.014))
		g_bn.visible = false
		_head_attach.add_child(g_bn)
		_hat_nodes.append(g_bn)

		# Peci Nusantara
		var g_pc := Node3D.new()
		var pc_body := BoxMesh.new()
		pc_body.size = Vector3(0.205, 0.095, 0.235)
		_add_child_mesh(g_pc, pc_body, peci_mat, Vector3(0, 0.195, 0.0))
		g_pc.visible = false
		_head_attach.add_child(g_pc)
		_hat_nodes.append(g_pc)

		# Fedora
		var g_fd := Node3D.new()
		var fd_brim := CylinderMesh.new()
		fd_brim.top_radius = 0.205
		fd_brim.bottom_radius = 0.215
		fd_brim.height = 0.014
		fd_brim.radial_segments = 16
		_add_child_mesh(g_fd, fd_brim, fedora_mat, Vector3(0, 0.165, 0.0))
		var fd_crown := CylinderMesh.new()
		fd_crown.top_radius = 0.100
		fd_crown.bottom_radius = 0.118
		fd_crown.height = 0.105
		fd_crown.radial_segments = 14
		_add_child_mesh(g_fd, fd_crown, fedora_mat, Vector3(0, 0.215, 0.0))
		var fd_band := CylinderMesh.new()
		fd_band.top_radius = 0.119
		fd_band.bottom_radius = 0.119
		fd_band.height = 0.022
		fd_band.radial_segments = 14
		_add_child_mesh(g_fd, fd_band, frame_blk, Vector3(0, 0.180, 0.0))
		g_fd.visible = false
		_head_attach.add_child(g_fd)
		_hat_nodes.append(g_fd)

func _build_duty_uniform_gear() -> void:
	_police_gear_nodes.clear()
	_nurse_gear_nodes.clear()

	# Material perlengkapan dinas Polisi & Perawat
	var vest_mat := StandardMaterial3D.new()
	vest_mat.albedo_color = Color(0.09, 0.11, 0.15)
	vest_mat.roughness = 0.72
	vest_mat.normal_enabled = true
	vest_mat.normal_texture = _shared_fabric_norm

	var belt_tac_mat := StandardMaterial3D.new()
	belt_tac_mat.albedo_color = Color(0.07, 0.08, 0.10)
	belt_tac_mat.roughness = 0.42
	belt_tac_mat.normal_enabled = true
	belt_tac_mat.normal_texture = _shared_leather_norm

	var pol_cap_mat := StandardMaterial3D.new()
	pol_cap_mat.albedo_color = Color(0.08, 0.14, 0.28)
	pol_cap_mat.roughness = 0.65

	var pol_visor_mat := StandardMaterial3D.new()
	pol_visor_mat.albedo_color = Color(0.04, 0.04, 0.05)
	pol_visor_mat.roughness = 0.16
	pol_visor_mat.metallic = 0.25

	var gold_badge_mat := StandardMaterial3D.new()
	gold_badge_mat.albedo_color = Color(0.94, 0.76, 0.20)
	gold_badge_mat.metallic = 0.88
	gold_badge_mat.roughness = 0.22

	var pol_patch_mat := StandardMaterial3D.new()
	pol_patch_mat.albedo_color = Color(0.18, 0.46, 0.88)
	pol_patch_mat.roughness = 0.55

	var nurse_cap_mat := StandardMaterial3D.new()
	nurse_cap_mat.albedo_color = Color(0.95, 0.97, 0.99)
	nurse_cap_mat.roughness = 0.62

	var red_cross_mat := StandardMaterial3D.new()
	red_cross_mat.albedo_color = Color(0.88, 0.16, 0.20)
	red_cross_mat.roughness = 0.35

	var steth_tube_mat := StandardMaterial3D.new()
	steth_tube_mat.albedo_color = Color(0.10, 0.14, 0.18)
	steth_tube_mat.roughness = 0.45

	# --- A. SERAGAM POLISI: Rompi Taktis, Lencana, Radio, Sabuk Taktis & Topi Dinas ---
	if _torso_root != null:
		var pol_chest := Node3D.new()
		pol_chest.name = "PoliceVestRoot"
		pol_chest.visible = false
		_torso_root.add_child(pol_chest)
		_police_gear_nodes.append(pol_chest)

		var v_front := BoxMesh.new(); v_front.size = Vector3(0.30, 0.27, 0.044)
		_add_child_mesh(pol_chest, v_front, vest_mat, Vector3(0, 0.085, -0.132))
		var v_back := BoxMesh.new(); v_back.size = Vector3(0.30, 0.27, 0.044)
		_add_child_mesh(pol_chest, v_back, vest_mat, Vector3(0, 0.085, 0.132))
		var v_strap := BoxMesh.new(); v_strap.size = Vector3(0.062, 0.046, 0.255)
		_add_child_mesh(pol_chest, v_strap, vest_mat, Vector3(-0.11, 0.208, 0))
		_add_child_mesh(pol_chest, v_strap, vest_mat, Vector3(0.11, 0.208, 0))
		var v_side := BoxMesh.new(); v_side.size = Vector3(0.036, 0.14, 0.24)
		_add_child_mesh(pol_chest, v_side, vest_mat, Vector3(-0.195, 0.055, 0))
		_add_child_mesh(pol_chest, v_side, vest_mat, Vector3(0.195, 0.055, 0))

		var pouch := BoxMesh.new(); pouch.size = Vector3(0.068, 0.088, 0.028)
		_add_child_mesh(pol_chest, pouch, belt_tac_mat, Vector3(-0.072, 0.015, -0.160))
		_add_child_mesh(pol_chest, pouch, belt_tac_mat, Vector3(0.072, 0.015, -0.160))
		var back_patch := BoxMesh.new(); back_patch.size = Vector3(0.20, 0.052, 0.012)
		_add_child_mesh(pol_chest, back_patch, pol_patch_mat, Vector3(0, 0.145, 0.156))

		var badge_m := CylinderMesh.new(); badge_m.top_radius = 0.028; badge_m.bottom_radius = 0.028; badge_m.height = 0.012; badge_m.radial_segments = 10
		var badge_mi := _add_child_mesh(pol_chest, badge_m, gold_badge_mat, Vector3(-0.082, 0.150, -0.156))
		badge_mi.rotation_degrees = Vector3(90, 0, 0)

		var radio_box := BoxMesh.new(); radio_box.size = Vector3(0.034, 0.068, 0.026)
		_add_child_mesh(pol_chest, radio_box, belt_tac_mat, Vector3(0.115, 0.175, -0.135))
		var radio_ant := CylinderMesh.new(); radio_ant.top_radius = 0.004; radio_ant.bottom_radius = 0.005; radio_ant.height = 0.085; radio_ant.radial_segments = 6
		_add_child_mesh(pol_chest, radio_ant, belt_tac_mat, Vector3(0.125, 0.242, -0.135))

	if _hips_attach != null:
		var pol_belt := Node3D.new()
		pol_belt.name = "PoliceBeltRoot"
		pol_belt.visible = false
		_hips_attach.add_child(pol_belt)
		_police_gear_nodes.append(pol_belt)

		var b_loft := _make_elliptic_loft([
			{"y": 0.052, "rx": 0.188, "rz": 0.136},
			{"y": 0.116, "rx": 0.186, "rz": 0.134},
		], 14)
		_add_child_mesh(pol_belt, b_loft, belt_tac_mat, Vector3.ZERO)
		var holster := BoxMesh.new(); holster.size = Vector3(0.042, 0.135, 0.075)
		_add_child_mesh(pol_belt, holster, belt_tac_mat, Vector3(0.194, 0.035, -0.015))
		var cuff_p := BoxMesh.new(); cuff_p.size = Vector3(0.038, 0.082, 0.068)
		_add_child_mesh(pol_belt, cuff_p, belt_tac_mat, Vector3(-0.192, 0.075, -0.015))

	if _head_attach != null:
		var pol_hat := Node3D.new()
		pol_hat.name = "PoliceCapRoot"
		pol_hat.visible = false
		_head_attach.add_child(pol_hat)
		_police_gear_nodes.append(pol_hat)

		var cap_crown := _make_elliptic_loft([
			{"y": 0.158, "rx": 0.112, "rz": 0.122},
			{"y": 0.192, "rx": 0.114, "rz": 0.124},
			{"y": 0.232, "rx": 0.126, "rz": 0.134},
			{"y": 0.244, "rx": 0.092, "rz": 0.100},
		], 16)
		_add_child_mesh(pol_hat, cap_crown, pol_cap_mat, Vector3(0, 0.0, 0.008))
		var gold_band := _make_elliptic_loft([
			{"y": 0.160, "rx": 0.115, "rz": 0.125},
			{"y": 0.180, "rx": 0.115, "rz": 0.125},
		], 16)
		_add_child_mesh(pol_hat, gold_band, gold_badge_mat, Vector3(0, 0.0, 0.008))
		var visor := BoxMesh.new(); visor.size = Vector3(0.175, 0.014, 0.095)
		var visor_mi := _add_child_mesh(pol_hat, visor, pol_visor_mat, Vector3(0, 0.150, -0.132))
		visor_mi.rotation_degrees = Vector3(16, 0, 0)
		var crest := CylinderMesh.new(); crest.top_radius = 0.022; crest.bottom_radius = 0.018; crest.height = 0.014; crest.radial_segments = 8
		var crest_mi := _add_child_mesh(pol_hat, crest, gold_badge_mat, Vector3(0, 0.205, -0.118))
		crest_mi.rotation_degrees = Vector3(76, 0, 0)

	# --- B. SERAGAM PERAWAT: ID Medis, Stetoskop, & Topi Medis Palang Merah ---
	if _torso_root != null:
		var nurse_chest := Node3D.new()
		nurse_chest.name = "NurseScrubGearRoot"
		nurse_chest.visible = false
		_torso_root.add_child(nurse_chest)
		_nurse_gear_nodes.append(nurse_chest)

		var id_card := BoxMesh.new(); id_card.size = Vector3(0.068, 0.078, 0.014)
		_add_child_mesh(nurse_chest, id_card, nurse_cap_mat, Vector3(-0.088, 0.110, -0.145))
		var cross_h := BoxMesh.new(); cross_h.size = Vector3(0.042, 0.014, 0.008)
		var cross_v := BoxMesh.new(); cross_v.size = Vector3(0.014, 0.042, 0.008)
		_add_child_mesh(nurse_chest, cross_h, red_cross_mat, Vector3(-0.088, 0.116, -0.152))
		_add_child_mesh(nurse_chest, cross_v, red_cross_mat, Vector3(-0.088, 0.116, -0.152))

		# Stetoskop 3D melingkari kerah & dada
		var steth_ring := TorusMesh.new(); steth_ring.inner_radius = 0.082; steth_ring.outer_radius = 0.098
		var steth_mi := _add_child_mesh(nurse_chest, steth_ring, steth_tube_mat, Vector3(0, 0.210, -0.010))
		steth_mi.rotation_degrees = Vector3(24, 0, 0)
		var tube_drop := CylinderMesh.new(); tube_drop.top_radius = 0.007; tube_drop.bottom_radius = 0.007; tube_drop.height = 0.15; tube_drop.radial_segments = 8
		var t_mi := _add_child_mesh(nurse_chest, tube_drop, steth_tube_mat, Vector3(0.048, 0.128, -0.142))
		t_mi.rotation_degrees = Vector3(-10, 0, -8)
		var bell := CylinderMesh.new(); bell.top_radius = 0.022; bell.bottom_radius = 0.022; bell.height = 0.012; bell.radial_segments = 12
		var bell_mi := _add_child_mesh(nurse_chest, bell, _buckle_mat, Vector3(0.056, 0.052, -0.148))
		bell_mi.rotation_degrees = Vector3(90, 0, 0)

	if _head_attach != null:
		var nurse_hat := Node3D.new()
		nurse_hat.name = "NurseCapRoot"
		nurse_hat.visible = false
		_head_attach.add_child(nurse_hat)
		_nurse_gear_nodes.append(nurse_hat)

		var ncap := BoxMesh.new(); ncap.size = Vector3(0.165, 0.072, 0.105)
		var ncap_mi := _add_child_mesh(nurse_hat, ncap, nurse_cap_mat, Vector3(0, 0.212, -0.008))
		ncap_mi.rotation_degrees = Vector3(12, 0, 0)
		var ncross_h := BoxMesh.new(); ncross_h.size = Vector3(0.044, 0.014, 0.010)
		var ncross_v := BoxMesh.new(); ncross_v.size = Vector3(0.014, 0.044, 0.010)
		_add_child_mesh(nurse_hat, ncross_h, red_cross_mat, Vector3(0, 0.214, -0.062))
		_add_child_mesh(nurse_hat, ncross_v, red_cross_mat, Vector3(0, 0.214, -0.062))

func _make_elliptic_loft(rings_data: Array, segs: int = 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for rd in rings_data:
		var d: Dictionary = rd
		var y: float = float(d["y"])
		var rx: float = float(d["rx"])
		var rz: float = float(d["rz"])
		var pts := PackedVector3Array()
		for i in range(segs):
			var ang: float = (float(i) / float(segs)) * TAU
			pts.append(Vector3(cos(ang) * rx, y, sin(ang) * rz))
		rings.append(pts)

	var r_count: int = rings.size()
	for r_i in range(r_count - 1):
		var r0: PackedVector3Array = rings[r_i]
		var r1: PackedVector3Array = rings[r_i + 1]
		var v0: float = float(r_i) / float(r_count - 1)
		var v1: float = float(r_i + 1) / float(r_count - 1)
		for i in range(segs):
			var inx: int = (i + 1) % segs
			var u0: float = float(i) / float(segs)
			var u1: float = float(i + 1) / float(segs)

			st.set_uv(Vector2(u0, v0))
			st.add_vertex(r0[i])
			st.set_uv(Vector2(u1, v0))
			st.add_vertex(r0[inx])
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(r1[i])

			st.set_uv(Vector2(u1, v0))
			st.add_vertex(r0[inx])
			st.set_uv(Vector2(u1, v1))
			st.add_vertex(r1[inx])
			st.set_uv(Vector2(u0, v1))
			st.add_vertex(r1[i])

	# Tutup bawah & atas
	var bot_r: PackedVector3Array = rings[0]
	var bot_c := Vector3(0, float(rings_data[0]["y"]), 0)
	for i in range(segs):
		var inx: int = (i + 1) % segs
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(bot_c)
		st.add_vertex(bot_r[inx])
		st.add_vertex(bot_r[i])

	var top_r: PackedVector3Array = rings[r_count - 1]
	var top_c := Vector3(0, float(rings_data[r_count - 1]["y"]), 0)
	for i in range(segs):
		var inx: int = (i + 1) % segs
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(top_c)
		st.add_vertex(top_r[i])
		st.add_vertex(top_r[inx])

	st.generate_normals()
	return st.commit()

func _make_sculpted_head() -> ArrayMesh:
	# Profil kepala berahang tegas & tulang pipi alami (-Z adalah arah wajah)
	return _make_elliptic_loft([
		{"y": -0.01, "rx": 0.056, "rz": 0.072},
		{"y": 0.025, "rx": 0.078, "rz": 0.104},
		{"y": 0.075, "rx": 0.098, "rz": 0.112},
		{"y": 0.125, "rx": 0.104, "rz": 0.116},
		{"y": 0.178, "rx": 0.096, "rz": 0.106},
		{"y": 0.215, "rx": 0.068, "rz": 0.076},
	], 16)

func _make_sculpted_shoe() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var secs := [
		{"z": 0.065, "yb": -0.057, "yt": 0.033, "w": 0.102},
		{"z": -0.020, "yb": -0.057, "yt": 0.038, "w": 0.112},
		{"z": -0.105, "yb": -0.057, "yt": 0.003, "w": 0.108},
		{"z": -0.165, "yb": -0.057, "yt": -0.020, "w": 0.084},
	]
	var rings: Array = []
	for sd in secs:
		var z: float = float(sd["z"])
		var yb: float = float(sd["yb"])
		var yt: float = float(sd["yt"])
		var hw: float = float(sd["w"]) * 0.5
		rings.append(PackedVector3Array([
			Vector3(-hw, yb, z),
			Vector3(-hw * 0.86, yt, z),
			Vector3(hw * 0.86, yt, z),
			Vector3(hw, yb, z),
		]))
	for i in range(rings.size() - 1):
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for k in range(4):
			var kn: int = (k + 1) % 4
			st.add_vertex(r0[k])
			st.add_vertex(r0[kn])
			st.add_vertex(r1[k])
			st.add_vertex(r0[kn])
			st.add_vertex(r1[kn])
			st.add_vertex(r1[k])
	for end_i: int in [0, rings.size() - 1]:
		var er: PackedVector3Array = rings[end_i]
		if end_i == 0:
			st.add_vertex(er[0])
			st.add_vertex(er[2])
			st.add_vertex(er[1])
			st.add_vertex(er[0])
			st.add_vertex(er[3])
			st.add_vertex(er[2])
		else:
			st.add_vertex(er[0])
			st.add_vertex(er[1])
			st.add_vertex(er[2])
			st.add_vertex(er[0])
			st.add_vertex(er[2])
			st.add_vertex(er[3])
	st.generate_normals()
	return st.commit()

func _add_bone(bone_name: String, parent_idx: int, rest_pos: Vector3) -> int:
	var idx := skeleton.add_bone(bone_name)
	if parent_idx >= 0:
		skeleton.set_bone_parent(idx, parent_idx)
	skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, rest_pos))
	return idx

func _attach_mesh(bone_name: String, mesh: Mesh, mat: Material, offset: Vector3) -> MeshInstance3D:
	var attach := BoneAttachment3D.new()
	attach.bone_name = bone_name
	skeleton.add_child(attach)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = offset
	attach.add_child(mi)
	return mi

func _add_child_mesh(parent_node: Node3D, mesh: Mesh, mat: Material, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = offset
	parent_node.add_child(mi)
	return mi

func _set_detail_cull(mi: MeshInstance3D, range_end: float) -> void:
	if mi != null:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = range_end * (0.55 if not follow_global_profile else 1.0)

func _build_animations() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	add_child(anim_player)
	anim_player.root_node = anim_player.get_path_to(self)

	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _make_idle_anim())
	lib.add_animation("walk", _make_locomotion_anim(0.84, 0.42, 0.36, 0.36, 0.04, 0.032))
	lib.add_animation("run", _make_locomotion_anim(0.56, 0.78, 0.68, 0.92, 0.14, 0.062))
	lib.add_animation("sprint", _make_locomotion_anim(0.42, 1.02, 0.92, 1.28, 0.24, 0.082))

	# Multi-Phase Realistic Human Jump & Variations
	lib.add_animation("jump_prep", _make_jump_prep_anim())
	lib.add_animation("jump_takeoff", _make_jump_takeoff_anim())
	lib.add_animation("jump_airborne", _make_jump_airborne_anim())
	lib.add_animation("jump_run_air", _make_jump_run_air_anim())
	lib.add_animation("jump_vault", _make_jump_vault_anim())
	lib.add_animation("falling", _make_falling_anim())
	lib.add_animation("jump_land", _make_jump_land_anim())
	lib.add_animation("jump_recover", _make_jump_recover_anim())
	lib.add_animation("jump", _make_jump_airborne_anim())

	lib.add_animation("crouch_idle", _make_crouch_idle_anim())
	lib.add_animation("crouch_walk", _make_crouch_walk_anim())
	lib.add_animation("climb", _make_climb_anim())
	lib.add_animation("sit", _make_sit_anim())
	lib.add_animation("ride_moto", _make_ride_moto_anim())
	lib.add_animation("drive_car", _make_drive_car_anim())
	lib.add_animation("enter_car_reach", _make_enter_car_reach_anim())
	lib.add_animation("enter_car_step", _make_enter_car_step_anim())
	lib.add_animation("exit_car_step", _make_exit_car_step_anim())
	lib.add_animation("mount_moto", _make_mount_moto_anim())
	lib.add_animation("dismount_moto", _make_dismount_moto_anim())
	lib.add_animation("swim", _make_swim_anim())
	lib.add_animation("tread_water", _make_tread_water_anim())
	# Combat combo, knockdown, stomp, & pistol animations
	lib.add_animation("punch_jab", _make_punch_jab_anim())
	lib.add_animation("punch_cross", _make_punch_cross_anim())
	lib.add_animation("punch_hook", _make_punch_hook_anim())
	lib.add_animation("stomp", _make_stomp_anim())
	lib.add_animation("knockdown", _make_knockdown_anim())
	lib.add_animation("getup", _make_getup_anim())
	lib.add_animation("pistol_idle", _make_pistol_idle_anim())
	lib.add_animation("pistol_shoot", _make_pistol_shoot_anim())
	anim_player.add_animation_library("", lib)

func _build_animation_tree() -> void:
	anim_tree = AnimationTree.new()
	anim_tree.name = "AnimationTree"
	# WAJIB add_child terlebih dahulu sebelum get_path_to agar AnimationTree terhubung ke SceneTree!
	add_child(anim_tree)
	anim_tree.root_node = anim_tree.get_path_to(self)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)

	var sm := AnimationNodeStateMachine.new()
	var anim_names: Array[String] = [
		"idle", "walk", "run", "sprint",
		"jump_prep", "jump_takeoff", "jump_airborne", "jump_run_air", "jump_vault",
		"falling", "jump_land", "jump_recover",
		"crouch_idle", "crouch_walk", "climb", "sit",
		"ride_moto", "drive_car",
		"enter_car_reach", "enter_car_step", "exit_car_step",
		"mount_moto", "dismount_moto",
		"swim", "tread_water",
		"punch_jab", "punch_cross", "punch_hook", "stomp",
		"knockdown", "getup", "pistol_idle", "pistol_shoot",
	]
	for a_name: String in anim_names:
		var node := AnimationNodeAnimation.new()
		node.animation = a_name
		sm.add_node(a_name, node)

	# Transisi State Machine yang halus antar pose
	_add_sm_transition(sm, "Start", "idle", 0.0)
	var pairs := [
		["idle", "walk", 0.14], ["walk", "idle", 0.16],
		["idle", "run", 0.14], ["run", "idle", 0.16],
		["idle", "sprint", 0.14], ["sprint", "idle", 0.16],
		["walk", "run", 0.14], ["run", "walk", 0.14],
		["walk", "sprint", 0.14], ["sprint", "walk", 0.14],
		["run", "sprint", 0.14], ["sprint", "run", 0.14],
		["idle", "jump_prep", 0.06], ["walk", "jump_prep", 0.06],
		["run", "jump_prep", 0.05], ["sprint", "jump_prep", 0.05],
		["crouch_idle", "jump_prep", 0.06], ["crouch_walk", "jump_prep", 0.06],
		["jump_land", "jump_prep", 0.06], ["jump_recover", "jump_prep", 0.06],
		["jump_prep", "idle", 0.12], ["jump_prep", "jump_takeoff", 0.04], ["jump_prep", "falling", 0.08],
		["jump_takeoff", "jump_airborne", 0.10],
		["jump_takeoff", "jump_run_air", 0.10],
		["jump_takeoff", "jump_vault", 0.08],
		["jump_takeoff", "jump_land", 0.08],
		["jump_takeoff", "falling", 0.10],
		["idle", "falling", 0.14], ["walk", "falling", 0.14],
		["run", "falling", 0.14], ["sprint", "falling", 0.14],
		["crouch_idle", "falling", 0.12], ["crouch_walk", "falling", 0.12],
		["jump_airborne", "falling", 0.16],
		["jump_run_air", "falling", 0.16],
		["jump_vault", "falling", 0.14],
		["jump_airborne", "jump_land", 0.08],
		["jump_run_air", "jump_land", 0.08],
		["jump_vault", "jump_land", 0.08],
		["falling", "jump_land", 0.07],
		["jump_land", "jump_recover", 0.10],
		["jump_land", "idle", 0.16],
		["jump_land", "falling", 0.10],
		["jump_recover", "idle", 0.18],
		["jump_recover", "walk", 0.14],
		["jump_recover", "run", 0.14],
		["jump_recover", "sprint", 0.14],
		["jump_recover", "crouch_walk", 0.14],
		["jump_recover", "falling", 0.12],
		["jump_airborne", "jump_run_air", 0.16], ["jump_run_air", "jump_airborne", 0.16],
		["jump_vault", "jump_airborne", 0.14], ["jump_vault", "jump_run_air", 0.14],
		["jump_land", "walk", 0.15],
		["jump_land", "run", 0.15],
		["jump_land", "sprint", 0.15],
		["jump_land", "crouch_idle", 0.14], ["jump_recover", "crouch_idle", 0.14],
		["idle", "jump_land", 0.08], ["walk", "jump_land", 0.08],
		["run", "jump_land", 0.08], ["sprint", "jump_land", 0.08],
		["falling", "jump_airborne", 0.14],
		["idle", "crouch_idle", 0.18], ["crouch_idle", "idle", 0.22],
		["walk", "crouch_idle", 0.19], ["run", "crouch_idle", 0.20], ["sprint", "crouch_idle", 0.18],
		["crouch_idle", "crouch_walk", 0.18], ["crouch_walk", "crouch_idle", 0.20],
		["walk", "crouch_walk", 0.18], ["crouch_walk", "walk", 0.22],
		["run", "crouch_walk", 0.20], ["crouch_walk", "run", 0.22],
		["sprint", "crouch_walk", 0.18], ["crouch_walk", "sprint", 0.18],
		["crouch_idle", "swim", 0.20], ["crouch_walk", "swim", 0.20],
		["crouch_idle", "tread_water", 0.20], ["crouch_walk", "tread_water", 0.20],
		["idle", "sit", 0.18], ["sit", "idle", 0.18], ["walk", "sit", 0.18], ["run", "sit", 0.18], ["sprint", "sit", 0.18],
		["crouch_idle", "sit", 0.18], ["crouch_walk", "sit", 0.18],
		["idle", "climb", 0.15], ["climb", "idle", 0.15],
		["walk", "climb", 0.15], ["run", "climb", 0.15], ["sprint", "climb", 0.15],
		["crouch_idle", "climb", 0.15], ["crouch_walk", "climb", 0.15],
		["climb", "jump_airborne", 0.12], ["climb", "jump_run_air", 0.12],
		["climb", "jump_takeoff", 0.08], ["climb", "falling", 0.12],
		["idle", "swim", 0.20], ["swim", "idle", 0.20],
		["walk", "swim", 0.20], ["run", "swim", 0.20], ["sprint", "swim", 0.20],
		["swim", "walk", 0.18], ["swim", "run", 0.18], ["swim", "sprint", 0.18],
		["swim", "jump_airborne", 0.16], ["swim", "falling", 0.16],
		["idle", "tread_water", 0.20], ["tread_water", "idle", 0.20],
		["walk", "tread_water", 0.20], ["run", "tread_water", 0.20], ["sprint", "tread_water", 0.20],
		["tread_water", "walk", 0.18], ["tread_water", "run", 0.18], ["tread_water", "sprint", 0.18],
		["swim", "tread_water", 0.18], ["tread_water", "swim", 0.18],
		["falling", "tread_water", 0.16], ["jump_airborne", "tread_water", 0.16], ["jump_run_air", "tread_water", 0.16],
		["falling", "swim", 0.16], ["jump_airborne", "swim", 0.16], ["jump_run_air", "swim", 0.16],
		["idle", "ride_moto", 0.15], ["ride_moto", "idle", 0.15], ["ride_moto", "falling", 0.12], ["ride_moto", "knockdown", 0.08],
		["idle", "drive_car", 0.15], ["drive_car", "idle", 0.15], ["drive_car", "falling", 0.12], ["drive_car", "knockdown", 0.08],
		["idle", "enter_car_reach", 0.10], ["walk", "enter_car_reach", 0.10],
		["run", "enter_car_reach", 0.10], ["sprint", "enter_car_reach", 0.10],
		["crouch_idle", "enter_car_reach", 0.10], ["crouch_walk", "enter_car_reach", 0.10],
		["enter_car_reach", "enter_car_step", 0.08], ["enter_car_reach", "idle", 0.12],
		["enter_car_step", "drive_car", 0.08], ["enter_car_step", "idle", 0.12],
		["drive_car", "exit_car_step", 0.08], ["idle", "exit_car_step", 0.08],
		["exit_car_step", "idle", 0.14], ["exit_car_step", "walk", 0.14],
		["exit_car_step", "run", 0.14], ["exit_car_step", "sprint", 0.14], ["exit_car_step", "crouch_idle", 0.14],
		["idle", "mount_moto", 0.10], ["walk", "mount_moto", 0.10], ["run", "mount_moto", 0.10], ["sprint", "mount_moto", 0.10],
		["crouch_idle", "mount_moto", 0.10], ["crouch_walk", "mount_moto", 0.10],
		["mount_moto", "ride_moto", 0.08], ["mount_moto", "idle", 0.12],
		["ride_moto", "dismount_moto", 0.08], ["idle", "dismount_moto", 0.08],
		["dismount_moto", "idle", 0.14], ["dismount_moto", "walk", 0.14],
		["dismount_moto", "run", 0.14], ["dismount_moto", "sprint", 0.14], ["dismount_moto", "crouch_idle", 0.14],
		# Transisi kombo pukul, injak, jatuh, bangun, & pistol
		["idle", "punch_jab", 0.05], ["walk", "punch_jab", 0.05], ["run", "punch_jab", 0.05], ["sprint", "punch_jab", 0.05], ["crouch_idle", "punch_jab", 0.06], ["crouch_walk", "punch_jab", 0.06],
		["punch_jab", "punch_cross", 0.05], ["punch_jab", "idle", 0.12], ["punch_jab", "walk", 0.12], ["punch_jab", "run", 0.12], ["punch_jab", "sprint", 0.12], ["punch_jab", "crouch_idle", 0.12], ["punch_jab", "jump_prep", 0.06], ["punch_jab", "knockdown", 0.06],
		["punch_cross", "punch_hook", 0.05], ["punch_cross", "idle", 0.12], ["punch_cross", "walk", 0.12], ["punch_cross", "run", 0.12], ["punch_cross", "sprint", 0.12], ["punch_cross", "crouch_idle", 0.12], ["punch_cross", "jump_prep", 0.06], ["punch_cross", "knockdown", 0.06],
		["punch_hook", "idle", 0.14], ["punch_hook", "walk", 0.14], ["punch_hook", "run", 0.14], ["punch_hook", "sprint", 0.14], ["punch_hook", "crouch_idle", 0.14], ["punch_hook", "jump_prep", 0.06], ["punch_hook", "knockdown", 0.06], ["punch_hook", "punch_jab", 0.06],
		["idle", "stomp", 0.06], ["walk", "stomp", 0.06], ["run", "stomp", 0.06], ["sprint", "stomp", 0.06], ["stomp", "idle", 0.14], ["stomp", "walk", 0.14], ["stomp", "run", 0.14], ["stomp", "sprint", 0.14],
		["idle", "knockdown", 0.06], ["walk", "knockdown", 0.06], ["run", "knockdown", 0.06], ["sprint", "knockdown", 0.06], ["crouch_idle", "knockdown", 0.06], ["crouch_walk", "knockdown", 0.06], ["pistol_idle", "knockdown", 0.06],
		["knockdown", "getup", 0.12], ["getup", "idle", 0.16],
		["idle", "pistol_idle", 0.10], ["walk", "pistol_idle", 0.10], ["run", "pistol_idle", 0.10], ["sprint", "pistol_idle", 0.10], ["crouch_idle", "pistol_idle", 0.10], ["crouch_walk", "pistol_idle", 0.10],
		["pistol_idle", "idle", 0.12], ["pistol_idle", "walk", 0.12], ["pistol_idle", "run", 0.12], ["pistol_idle", "sprint", 0.12], ["pistol_idle", "crouch_idle", 0.12], ["pistol_idle", "crouch_walk", 0.12], ["pistol_idle", "jump_prep", 0.06],
		["pistol_idle", "pistol_shoot", 0.03], ["idle", "pistol_shoot", 0.04], ["walk", "pistol_shoot", 0.04], ["run", "pistol_shoot", 0.04], ["sprint", "pistol_shoot", 0.04], ["crouch_idle", "pistol_shoot", 0.04], ["crouch_walk", "pistol_shoot", 0.04],
		["pistol_shoot", "pistol_idle", 0.08], ["pistol_shoot", "idle", 0.12], ["pistol_shoot", "walk", 0.12], ["pistol_shoot", "run", 0.12], ["pistol_shoot", "sprint", 0.12],
	]
	for p: Array in pairs:
		_add_sm_transition(sm, str(p[0]), str(p[1]), float(p[2]))

	# Wrapped TimeScale agar speed_scale jalan/lari/mendaki/berenang tetap akurat
	var bt := AnimationNodeBlendTree.new()
	var ts := AnimationNodeTimeScale.new()
	bt.add_node("state_machine", sm, Vector2(0, 0))
	bt.add_node("speed_scale", ts, Vector2(260, 0))
	bt.connect_node("speed_scale", 0, "state_machine")
	bt.connect_node("output", 0, "speed_scale")

	anim_tree.tree_root = bt
	anim_tree.active = true
	if anim_tree.has_signal("mixer_updated"):
		anim_tree.connect("mixer_updated", _on_mixer_updated)
	state_machine = anim_tree.get("parameters/state_machine/playback") as AnimationNodeStateMachinePlayback
	if state_machine != null:
		state_machine.start("idle")
		_current_sm_state = "idle"

func _add_sm_transition(sm: AnimationNodeStateMachine, from_st: String, to_st: String, xfade: float) -> void:
	var tr := AnimationNodeStateMachineTransition.new()
	tr.xfade_time = xfade
	sm.add_transition(from_st, to_st, tr)

func _get_ext_bone_char_basis(b_idx: int) -> Basis:
	if b_idx < 0:
		return _ext_skel_to_char_basis
	if _ext_pose_g_basis.has(b_idx):
		return _ext_pose_g_basis[b_idx]
	var p_idx := skeleton.get_bone_parent(b_idx)
	var p_basis := _get_ext_bone_char_basis(p_idx)
	var g_b := (p_basis * Basis(skeleton.get_bone_pose_rotation(b_idx))).orthonormalized()
	_ext_pose_g_basis[b_idx] = g_b
	return g_b

func _set_ext_bone_char_euler(key: String, euler_char: Vector3) -> void:
	var b_idx: int = int(_ext_bones.get(key, -1))
	if b_idx < 0 or skeleton == null:
		return
	var rest_rot: Quaternion = _ext_rest_rot.get(b_idx, Quaternion.IDENTITY)
	var p_idx := skeleton.get_bone_parent(b_idx)
	var p_basis := _get_ext_bone_char_basis(p_idx)
	var q_char_b := Basis.from_euler(euler_char)
	var delta_local_b := p_basis.inverse() * q_char_b * p_basis
	var final_local := (delta_local_b * Basis(rest_rot)).orthonormalized().get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(b_idx, final_local)
	_ext_pose_g_basis[b_idx] = (p_basis * Basis(final_local)).orthonormalized()

func _set_ext_pelvis_y_offset(dy_meters: float) -> void:
	var b_idx: int = int(_ext_bones.get("pelvis", -1))
	if b_idx < 0 or skeleton == null:
		return
	var rest_p: Vector3 = _ext_rest_pos.get(b_idx, Vector3.ZERO)
	var p_idx := skeleton.get_bone_parent(b_idx)
	var p_basis := _get_ext_bone_char_basis(p_idx)
	var inv_s := 1.0 / maxf(_ext_model_scale, 0.05)
	var local_delta := p_basis.inverse() * Vector3(0.0, dy_meters * inv_s, 0.0)
	skeleton.set_bone_pose_position(b_idx, rest_p + local_delta)

func _calc_ext_leg_drop(th_x: float, cf_x: float) -> float:
	var h_rest := _ext_thigh_len + _ext_calf_len
	var h_cur := _ext_thigh_len * cos(th_x) + _ext_calf_len * cos(th_x + cf_x)
	return clampf(h_cur - h_rest, -0.58, 0.05)

func _smooth_ext_euler(key: String, target: Vector3, blend: float) -> Vector3:
	var cur: Vector3 = _ext_cur_eulers.get(key, target)
	var next := cur.lerp(target, blend)
	_ext_cur_eulers[key] = next
	return next

func _update_ext_procedural_rig(dt: float) -> void:
	if skeleton == null:
		return
	_life_time = fmod(_life_time + dt, 36000.0)
	_ext_state_time += dt * maxf(_ext_anim_speed, 0.25)
	_look_pitch_smooth = lerpf(_look_pitch_smooth, _look_pitch_rad, 1.0 - exp(-9.0 * dt))
	_turn_lean = lerpf(_turn_lean, _turn_lean_target, 1.0 - exp(-10.0 * dt))
	_ext_pose_g_basis.clear()

	# Kembalikan semua pose ke rest agar rotasi tidak menumpuk
	for bi_k in _ext_rest_rot.keys():
		var bi: int = int(bi_k)
		skeleton.set_bone_pose_rotation(bi, _ext_rest_rot[bi])
		skeleton.set_bone_pose_position(bi, _ext_rest_pos[bi])

	var breath := sin(_life_time * 1.9)
	var st := _current_anim if not _current_anim.is_empty() else "idle"
	var drop_l := _ext_arm_drop_l
	var drop_r := _ext_arm_drop_r

	var hip_y := 0.0
	var pelvis_e := Vector3.ZERO
	var spine1_e := Vector3.ZERO
	var spine2_e := Vector3.ZERO
	var spine3_e := Vector3.ZERO
	var neck_e := Vector3(_look_pitch_smooth * 0.35, 0.0, 0.0)
	var head_e := Vector3(_look_pitch_smooth * 0.30, 0.0, 0.0)
	var uarm_l := Vector3(0.0, 0.0, drop_l)
	var uarm_r := Vector3(0.0, 0.0, -drop_r)
	var larm_l := Vector3(0.12, 0.0, 0.0)
	var larm_r := Vector3(0.12, 0.0, 0.0)
	var th_l := Vector3.ZERO
	var th_r := Vector3.ZERO
	var cf_l := Vector3.ZERO
	var cf_r := Vector3.ZERO
	var ft_l := Vector3.ZERO
	var ft_r := Vector3.ZERO
	var blend_rate := 12.0

	match st:
		"walk", "run", "sprint", "crouch_walk":
			var is_cw := (st == "crouch_walk")
			var is_run := (st == "run" or st == "sprint")
			var freq := 10.6 if st == "sprint" else (8.4 if is_run else (4.8 if is_cw else 5.8))
			_ext_gait_phase = fmod(_ext_gait_phase + dt * _ext_anim_speed * freq, TAU)
			var ph := _ext_gait_phase
			var s := sin(ph)
			var c := cos(ph)
			var s2 := sin(ph * 2.0)
			var c2 := cos(ph * 2.0 - 0.45)

			var leg_amp := 0.78 if st == "sprint" else (0.58 if is_run else (0.33 if is_cw else 0.42))
			var knee_swing_amp := 1.02 if st == "sprint" else (0.76 if is_run else (0.46 if is_cw else 0.56))
			var arm_amp := 0.66 if st == "sprint" else (0.48 if is_run else (0.18 if is_cw else 0.32))

			# Paha: dorongan belakang & ayunan depan halus
			th_l.x = (0.96 if is_cw else 0.02) + s * leg_amp
			th_r.x = (0.96 if is_cw else 0.02) - s * leg_amp

			# Lutut double-flexion: menyerap benturan setelah tumit mendarat + menekuk halus saat kaki mengayun maju
			var swing_l := maxf(0.0, -c)
			var swing_r := maxf(0.0, c)
			var impact_l := maxf(0.0, s) * maxf(0.0, c) * (0.32 if not is_cw else 0.14)
			var impact_r := maxf(0.0, -s) * maxf(0.0, -c) * (0.32 if not is_cw else 0.14)
			var knee_base := 1.48 if is_cw else 0.08
			cf_l.x = -knee_base - pow(swing_l, 0.88) * knee_swing_amp - impact_l
			cf_r.x = -knee_base - pow(swing_r, 0.88) * knee_swing_amp - impact_r

			# Figure-8 bobbing mulus (tidak tajam seperti absf(c) yang bikin langkah kaku)
			var drop_ground := maxf(_calc_ext_leg_drop(th_l.x, cf_l.x), _calc_ext_leg_drop(th_r.x, cf_r.x))
			var bounce_amp := 0.042 if st == "sprint" else (0.032 if is_run else (0.014 if is_cw else 0.022))
			hip_y = drop_ground + (0.5 + 0.5 * (-c2)) * bounce_amp

			# Pinggul memutar & miring alami + rantai tulang belakang counter-rotation
			var sway_twist := 0.12 if st == "walk" else (0.09 if is_cw else 0.13)
			var hip_roll := 0.052 if st == "walk" else (0.032 if is_cw else 0.028)
			pelvis_e = Vector3(
				(-0.08 if is_cw else (-0.06 if st == "sprint" else -0.025)),
				s * sway_twist,
				c * hip_roll - _turn_lean * 0.07
			)
			spine1_e = Vector3(
				-(0.28 if is_cw else (0.13 if st == "sprint" else (0.07 if is_run else 0.035))) + breath * 0.012,
				-s * (sway_twist * 0.55),
				-c * (hip_roll * 0.55) - _turn_lean * 0.05
			)
			spine2_e = Vector3(
				-(0.18 if is_cw else (0.09 if st == "sprint" else (0.04 if is_run else 0.020))) + breath * 0.010,
				-s * (sway_twist * 0.65),
				-c * (hip_roll * 0.35) - _turn_lean * 0.04
			)
			spine3_e = Vector3(
				-(0.10 if is_cw else (0.04 if st == "sprint" else 0.018)) + breath * 0.014,
				-s * (sway_twist * 0.85),
				-c * (hip_roll * 0.25) - _turn_lean * 0.04
			)
			head_e.x += (0.44 if is_cw else (0.16 if st == "sprint" else (0.09 if is_run else 0.03))) + s2 * 0.012
			head_e.y += _turn_lean * 0.16 - s * 0.045
			head_e.z += c * 0.014

			# Roll pergelangan kaki: tumit mendarat -> telapak rata -> ujung kaki mendorong
			var ank_amp := 0.22 if st == "walk" else (0.18 if is_cw else 0.28)
			ft_l.x = clampf(-(th_l.x + cf_l.x) * 0.82 + s * ank_amp - swing_l * 0.16, -0.58, 0.58)
			ft_r.x = clampf(-(th_r.x + cf_r.x) * 0.82 - s * ank_amp - swing_r * 0.16, -0.58, 0.58)

			# Ayunan lengan relaks dengan phase-lag siku agar tidak terasa seperti robot kaku
			var arm_clear := 0.065 if st == "walk" else 0.048
			uarm_l = Vector3(-s * arm_amp + (0.28 if is_cw else 0.04), s * 0.075, drop_l + arm_clear + absf(c) * 0.018)
			uarm_r = Vector3(s * arm_amp + (0.28 if is_cw else 0.04), s * 0.075, -drop_r - arm_clear - absf(c) * 0.018)
			var el_lag_l := 0.5 + 0.5 * sin(ph - 0.58)
			var el_lag_r := 0.5 + 0.5 * sin(ph + PI - 0.58)
			var el_base := 0.94 if st == "sprint" else (0.76 if is_run else (0.54 if is_cw else 0.24))
			var el_amp := 0.36 if is_run else (0.18 if is_cw else 0.26)
			larm_l.x = el_base + el_lag_l * el_amp
			larm_r.x = el_base + el_lag_r * el_amp
		"fainted":
			var weak_b := sin(_life_time * 1.15)
			hip_y = 0.0
			pelvis_e = Vector3(0.02, 0.04, 0.03)
			spine1_e = Vector3(weak_b * 0.022, 0.0, 0.0)
			spine2_e = Vector3(weak_b * 0.028, 0.02, 0.0)
			spine3_e = Vector3(weak_b * 0.030, 0.02, -0.02)
			neck_e = Vector3(0.05, 0.24, 0.10)
			head_e = Vector3(0.08, 0.42, 0.16)
			uarm_l = Vector3(0.18, 0.10, drop_l + 0.36)
			uarm_r = Vector3(0.10, -0.12, -drop_r - 0.46)
			larm_l = Vector3(0.32, 0.0, 0.0)
			larm_r = Vector3(0.20, 0.0, 0.0)
			th_l = Vector3(0.18, 0.06, 0.08)
			cf_l = Vector3(-0.34, 0.0, 0.0)
			ft_l = Vector3(0.18, 0.0, 0.0)
			th_r = Vector3(0.04, -0.04, -0.07)
			cf_r = Vector3(-0.08, 0.0, 0.0)
			ft_r = Vector3(0.12, 0.0, 0.0)
		"crouch_idle":
			th_l.x = 1.18
			th_r.x = 1.18
			cf_l.x = -1.78
			cf_r.x = -1.78
			ft_l.x = clampf(-(th_l.x + cf_l.x), -0.62, 0.62)
			ft_r.x = clampf(-(th_r.x + cf_r.x), -0.62, 0.62)
			hip_y = _calc_ext_leg_drop(th_l.x, cf_l.x) + breath * 0.010
			pelvis_e = Vector3(-0.10, sin(_life_time * 0.7) * 0.02, 0.0)
			spine1_e.x = -0.26 + breath * 0.018
			spine2_e.x = -0.20
			spine3_e.x = -0.12
			head_e.x += 0.44
			head_e.y += sin(_life_time * 0.55) * 0.06
			uarm_l = Vector3(0.36, 0.08, drop_l * 0.92)
			uarm_r = Vector3(0.36, -0.08, -drop_r * 0.92)
			larm_l.x = 0.58 + breath * 0.02
			larm_r.x = 0.58 - breath * 0.02
		"jump_prep":
			blend_rate = 20.0
			var jt := clampf(_ext_state_time / 0.12, 0.0, 1.0)
			th_l.x = lerpf(0.22, 0.62, jt)
			th_r.x = lerpf(0.20, 0.58, jt)
			cf_l.x = lerpf(-0.35, -1.08, jt)
			cf_r.x = lerpf(-0.32, -1.02, jt)
			ft_l.x = clampf(-(th_l.x + cf_l.x), -0.46, 0.46)
			ft_r.x = clampf(-(th_r.x + cf_r.x), -0.46, 0.46)
			hip_y = maxf(_calc_ext_leg_drop(th_l.x, cf_l.x), _calc_ext_leg_drop(th_r.x, cf_r.x))
			pelvis_e.x = -0.08 * jt
			spine1_e.x = -0.16 * jt
			spine2_e.x = -0.10 * jt
			head_e.x += 0.22 * jt
			uarm_l = Vector3(lerpf(-0.18, -0.68, jt), 0.0, drop_l * 0.84 + 0.08)
			uarm_r = Vector3(lerpf(-0.18, -0.68, jt), 0.0, -drop_r * 0.84 - 0.08)
			larm_l.x = 0.36
			larm_r.x = 0.36
		"jump_takeoff":
			blend_rate = 22.0
			var jt := clampf(_ext_state_time / 0.18, 0.0, 1.0)
			hip_y = 0.06 * jt
			pelvis_e.x = lerpf(-0.06, 0.04, jt)
			spine1_e.x = lerpf(-0.14, -0.04, jt)
			spine3_e.x = 0.05 * jt
			uarm_l = Vector3(lerpf(-0.35, 1.08, jt), 0.0, drop_l * 0.62 + 0.18)
			uarm_r = Vector3(lerpf(-0.28, 0.82, jt), 0.0, -drop_r * 0.62 - 0.18)
			larm_l.x = lerpf(0.45, 0.82, jt)
			larm_r.x = lerpf(0.42, 0.88, jt)
			th_l.x = lerpf(0.28, 0.68, jt)
			th_r.x = lerpf(0.10, -0.26, jt)
			cf_l.x = lerpf(-0.55, -0.92, jt)
			cf_r.x = lerpf(-0.20, -0.10, jt)
			ft_l.x = -0.22 * jt
			ft_r.x = -0.38 * jt
		"jump_airborne":
			blend_rate = 14.0
			var air_sw := sin(_life_time * 5.2)
			var air_c := cos(_life_time * 4.4)
			hip_y = 0.04 + air_sw * 0.015
			pelvis_e = Vector3(-0.02 + air_sw * 0.03, air_c * 0.04, _jump_side_input * 0.08)
			spine1_e = Vector3(-0.08 + air_c * 0.03, -air_c * 0.04, 0.0)
			uarm_l = Vector3(0.62 + air_sw * 0.22, 0.0, drop_l * 0.48 + 0.28)
			uarm_r = Vector3(0.62 - air_sw * 0.22, 0.0, -drop_r * 0.48 - 0.28)
			larm_l.x = 0.72 + air_c * 0.16
			larm_r.x = 0.72 - air_c * 0.16
			th_l.x = 0.52 + air_sw * 0.12
			th_r.x = 0.04 - air_sw * 0.14
			cf_l.x = -0.82 + air_sw * 0.12
			cf_r.x = -0.48 - air_sw * 0.12
			ft_l.x = -0.16
			ft_r.x = -0.22
		"jump_run_air":
			blend_rate = 15.0
			var air_sw := sin(_life_time * 5.6)
			hip_y = 0.04
			pelvis_e = Vector3(-0.04, -0.08 + air_sw * 0.06, _jump_side_input * 0.10)
			spine1_e = Vector3(-0.14, 0.08 - air_sw * 0.06, 0.0)
			spine2_e = Vector3(-0.08, 0.08, 0.0)
			head_e.x += 0.16
			uarm_l = Vector3(-0.26 + air_sw * 0.36, 0.0, drop_l * 0.58 + 0.18)
			uarm_r = Vector3(0.92 - air_sw * 0.36, 0.0, -drop_r * 0.58 - 0.18)
			larm_l.x = 0.96
			larm_r.x = 0.86
			th_l.x = 0.78 - air_sw * 0.20
			th_r.x = -0.40 + air_sw * 0.24
			cf_l.x = -1.04
			cf_r.x = -0.58
			ft_l.x = 0.06
			ft_r.x = -0.30
		"jump_vault":
			blend_rate = 20.0
			var vt := clampf(_ext_state_time / 0.42, 0.0, 1.0)
			hip_y = 0.08 * sin(vt * PI)
			spine1_e.x = -0.20
			spine2_e.x = -0.12
			head_e.x += 0.20
			uarm_l = Vector3(lerpf(0.85, 0.42, vt), 0.0, drop_l * 0.52 + 0.28)
			uarm_r = Vector3(lerpf(0.55, 0.42, vt), 0.0, -drop_r * 0.52 - 0.28)
			larm_l.x = 0.68
			larm_r.x = 0.68
			th_l.x = lerpf(1.08, 0.45, vt)
			th_r.x = lerpf(0.76, 0.32, vt)
			cf_l.x = lerpf(-1.40, -0.70, vt)
			cf_r.x = lerpf(-1.26, -0.60, vt)
		"falling":
			blend_rate = 14.0
			var wind := sin(_life_time * 10.5)
			var land_ready := clampf(1.0 - (_jump_ground_dist / 1.65), 0.0, 1.0)
			hip_y = 0.03
			spine1_e = Vector3(-0.10 - land_ready * 0.12, wind * 0.04, 0.0)
			head_e.x -= 0.16 * land_ready
			uarm_l = Vector3(0.78 + wind * 0.18, 0.0, drop_l * 0.25 + 0.58)
			uarm_r = Vector3(0.78 - wind * 0.18, 0.0, -drop_r * 0.25 - 0.58)
			larm_l.x = 0.72 + wind * 0.12
			larm_r.x = 0.72 - wind * 0.12
			th_l.x = 0.38 + land_ready * 0.16 + wind * 0.08
			th_r.x = 0.28 + land_ready * 0.14 - wind * 0.08
			cf_l.x = -0.58 - land_ready * 0.22
			cf_r.x = -0.52 - land_ready * 0.22
			ft_l.x = -0.18
			ft_r.x = -0.18
		"jump_land":
			blend_rate = 22.0
			var imp := clampf(_jump_impact_norm, 0.25, 1.0)
			var lt := clampf(_ext_state_time / 0.20, 0.0, 1.0)
			var comp := sin(minf(lt * 1.4, 1.0) * PI * 0.5)
			th_l.x = (0.34 + 0.36 * imp) * (0.65 + 0.35 * comp)
			th_r.x = (0.30 + 0.34 * imp) * (0.65 + 0.35 * comp)
			cf_l.x = -(0.54 + 0.64 * imp) * (0.65 + 0.35 * comp)
			cf_r.x = -(0.50 + 0.60 * imp) * (0.65 + 0.35 * comp)
			ft_l.x = clampf(-(th_l.x + cf_l.x), -0.45, 0.45)
			ft_r.x = clampf(-(th_r.x + cf_r.x), -0.45, 0.45)
			hip_y = maxf(_calc_ext_leg_drop(th_l.x, cf_l.x), _calc_ext_leg_drop(th_r.x, cf_r.x))
			pelvis_e.x = -0.08 * imp
			spine1_e.x = -0.22 * imp
			spine2_e.x = -0.14 * imp
			head_e.x += 0.20 * imp
			uarm_l = Vector3(0.45 * imp, 0.0, drop_l * 0.68 + 0.22 * imp)
			uarm_r = Vector3(0.45 * imp, 0.0, -drop_r * 0.68 - 0.22 * imp)
			larm_l.x = 0.68 * imp + 0.16
			larm_r.x = 0.68 * imp + 0.16
		"jump_recover":
			blend_rate = 14.0
			var rt := clampf(_ext_state_time / 0.22, 0.0, 1.0)
			var inv := 1.0 - rt
			th_l.x = 0.26 * inv
			th_r.x = 0.24 * inv
			cf_l.x = -0.44 * inv
			cf_r.x = -0.40 * inv
			ft_l.x = clampf(-(th_l.x + cf_l.x), -0.35, 0.35)
			ft_r.x = clampf(-(th_r.x + cf_r.x), -0.35, 0.35)
			hip_y = maxf(_calc_ext_leg_drop(th_l.x, cf_l.x), _calc_ext_leg_drop(th_r.x, cf_r.x))
			spine1_e.x = -0.12 * inv
			spine2_e.x = -0.06 * inv
			uarm_l = Vector3(0.22 * inv, 0.0, drop_l * (0.85 + 0.15 * rt))
			uarm_r = Vector3(0.22 * inv, 0.0, -drop_r * (0.85 + 0.15 * rt))
		"sit", "drive_car", "ride_moto":
			var is_drv := (st == "drive_car")
			var is_moto := (st == "ride_moto")
			th_l.x = 1.24 if is_drv else (1.02 if is_moto else 1.34)
			th_r.x = 1.24 if is_drv else (1.02 if is_moto else 1.34)
			cf_l.x = -1.12 if is_drv else (-1.18 if is_moto else -1.30)
			cf_r.x = -1.12 if is_drv else (-1.18 if is_moto else -1.30)
			ft_l.x = clampf(-(th_l.x + cf_l.x) * 0.6, -0.35, 0.35)
			ft_r.x = clampf(-(th_r.x + cf_r.x) * 0.6, -0.35, 0.35)
			hip_y = -0.30 if is_drv else (-0.24 if is_moto else -0.29)
			spine1_e.x = -0.12 if is_moto else (0.04 if is_drv else -0.03 + breath * 0.015)
			spine2_e.x = -0.06 if is_moto else breath * 0.012
			spine3_e.z = -_drive_steer * (0.12 if is_moto else 0.04)
			head_e.y += _drive_steer * 0.22
			if is_drv or is_moto:
				uarm_l = Vector3(0.92 - _drive_steer * 0.18, 0.0, drop_l * 0.80)
				uarm_r = Vector3(0.92 + _drive_steer * 0.18, 0.0, -drop_r * 0.80)
				larm_l.x = 0.42
				larm_r.x = 0.42
			else:
				uarm_l = Vector3(0.28, 0.0, drop_l * 0.92)
				uarm_r = Vector3(0.28, 0.0, -drop_r * 0.92)
				larm_l.x = 0.62
				larm_r.x = 0.62
		"enter_car_reach":
			blend_rate = 16.0
			var et := clampf(_ext_state_time / 0.54, 0.0, 1.0)
			var pull := sin(et * PI)
			pelvis_e.y = lerpf(0.10, -0.10, et)
			spine1_e = Vector3(-0.12 * pull, lerpf(0.14, -0.12, et), 0.0)
			spine2_e = Vector3(-0.08 * pull, lerpf(0.18, -0.14, et), 0.0)
			uarm_r = Vector3(lerpf(0.18, 1.24, minf(et * 2.0, 1.0)) - 0.52 * maxf(0.0, et - 0.45) * 1.8, -0.22 * pull, -drop_r * 0.80 - 0.16 * pull)
			larm_r.x = lerpf(0.22, 0.86, et)
			uarm_l = Vector3(0.24 + 0.24 * et, 0.0, drop_l * 0.88)
			larm_l.x = 0.42
			th_l.x = 0.18 * pull
			th_r.x = 0.14 * et
			cf_l.x = -0.22 * pull
			cf_r.x = -0.20 * et
			hip_y = maxf(_calc_ext_leg_drop(th_l.x, cf_l.x), _calc_ext_leg_drop(th_r.x, cf_r.x))
		"enter_car_step":
			blend_rate = 16.0
			var et := clampf(_ext_state_time / 0.64, 0.0, 1.0)
			var duck := sin(et * PI)
			hip_y = lerpf(-0.04, -0.30, smoothstep(0.0, 1.0, et))
			pelvis_e = Vector3(-0.06 * duck, lerpf(0.10, 0.0, et), 0.0)
			spine1_e = Vector3(-0.30 * duck + 0.04 * et, -0.12 * duck, 0.0)
			head_e.x += 0.22 * duck
			th_r.x = lerpf(0.32, 1.28, smoothstep(0.0, 0.78, et))
			cf_r.x = lerpf(-0.36, -1.08, smoothstep(0.0, 0.85, et))
			th_l.x = lerpf(0.18, 1.24, smoothstep(0.22, 1.0, et))
			cf_l.x = lerpf(-0.24, -1.10, smoothstep(0.22, 1.0, et))
			uarm_l = Vector3(lerpf(0.55, 0.90, et), 0.0, drop_l * 0.80)
			uarm_r = Vector3(lerpf(0.75, 0.90, et), 0.0, -drop_r * 0.80)
			larm_l.x = 0.56
			larm_r.x = 0.52
		"exit_car_step":
			blend_rate = 16.0
			var et := clampf(_ext_state_time / 0.86, 0.0, 1.0)
			var duck := sin(et * PI)
			hip_y = lerpf(-0.30, 0.0, smoothstep(0.18, 0.92, et))
			pelvis_e = Vector3(-0.04 * duck, 0.22 * duck, 0.0)
			spine1_e = Vector3(-0.24 * duck, 0.16 * duck, 0.0)
			th_l.x = lerpf(1.24, 0.04, smoothstep(0.12, 0.88, et))
			cf_l.x = lerpf(-1.10, -0.06, smoothstep(0.12, 0.90, et))
			th_r.x = lerpf(1.24, 0.04, smoothstep(0.28, 0.96, et))
			cf_r.x = lerpf(-1.10, -0.06, smoothstep(0.28, 0.96, et))
			uarm_l = Vector3(lerpf(0.84, 0.08, et), 0.0, drop_l * 0.84 + 0.18 * duck)
			uarm_r = Vector3(lerpf(0.76, 0.08, et), 0.0, -drop_r * 0.84)
			larm_l.x = lerpf(0.45, 0.18, et)
			larm_r.x = lerpf(0.45, 0.18, et)
		"mount_moto":
			blend_rate = 18.0
			var et := clampf(_ext_state_time / 0.54, 0.0, 1.0)
			var swing := sin(et * PI)
			hip_y = lerpf(0.0, -0.24, smoothstep(0.15, 1.0, et))
			spine1_e.x = lerpf(-0.08, -0.14, et) - 0.10 * swing
			uarm_l = Vector3(lerpf(0.40, 0.92, et), 0.0, drop_l * 0.80)
			uarm_r = Vector3(lerpf(0.40, 0.92, et), 0.0, -drop_r * 0.80)
			larm_l.x = 0.44
			larm_r.x = 0.44
			th_l.x = lerpf(0.20, 1.02, et)
			cf_l.x = lerpf(-0.32, -1.18, et)
			th_r = Vector3(lerpf(0.22, 1.02, et) + 0.28 * swing, -0.18 * swing, -0.58 * swing)
			cf_r.x = lerpf(-0.32, -1.18, et)
		"dismount_moto":
			blend_rate = 18.0
			var et := clampf(_ext_state_time / 0.52, 0.0, 1.0)
			var swing := sin(et * PI)
			hip_y = lerpf(-0.24, 0.0, smoothstep(0.0, 0.92, et))
			spine1_e.x = lerpf(-0.14, 0.0, et) - 0.08 * swing
			uarm_l = Vector3(lerpf(0.92, 0.08, et), 0.0, drop_l * 0.85)
			uarm_r = Vector3(lerpf(0.92, 0.08, et), 0.0, -drop_r * 0.85)
			larm_l.x = lerpf(0.44, 0.18, et)
			larm_r.x = lerpf(0.44, 0.18, et)
			th_l.x = lerpf(1.02, 0.04, et)
			cf_l.x = lerpf(-1.18, -0.06, et)
			th_r = Vector3(lerpf(1.02, 0.04, et) + 0.28 * swing, -0.18 * swing, -0.58 * swing)
			cf_r.x = lerpf(-1.18, -0.06, et)
		"climb":
			blend_rate = 14.0
			_ext_phase = fmod(_ext_phase + dt * _ext_anim_speed * 7.2, TAU)
			var cl := sin(_ext_phase)
			var cl2 := cos(_ext_phase)
			hip_y = absf(cl2) * 0.032 - 0.02
			pelvis_e = Vector3(-0.04, cl * 0.10, cl * 0.04)
			spine1_e = Vector3(-0.08, -cl * 0.08, -cl * 0.04)
			head_e.x += 0.14
			uarm_l = Vector3(1.58 + cl * 0.62, 0.0, drop_l * 0.58)
			uarm_r = Vector3(1.58 - cl * 0.62, 0.0, -drop_r * 0.58)
			larm_l.x = 0.56 - cl * 0.24
			larm_r.x = 0.56 + cl * 0.24
			th_l.x = 0.54 - cl * 0.42
			th_r.x = 0.54 + cl * 0.42
			cf_l.x = -0.82 + cl * 0.26
			cf_r.x = -0.82 - cl * 0.26
			ft_l.x = clampf(-(th_l.x + cf_l.x) * 0.5, -0.35, 0.35)
			ft_r.x = clampf(-(th_r.x + cf_r.x) * 0.5, -0.35, 0.35)
		"swim":
			blend_rate = 10.0
			_ext_phase = fmod(_ext_phase + dt * _ext_anim_speed * 5.8, TAU)
			var sw := sin(_ext_phase)
			var sw_c := cos(_ext_phase)
			var kick := sin(_ext_phase * 2.0)
			pelvis_e = Vector3(-0.34, 0.0, sw * 0.12)
			spine1_e = Vector3(-0.56, sw * 0.08, -sw * 0.08)
			spine2_e = Vector3(-0.36, sw * 0.10, 0.0)
			head_e.x += 0.72 + absf(sw_c) * 0.08
			uarm_l = Vector3(1.38 + sw * 0.92, 0.0, drop_l * 0.35 + maxf(0.0, -sw_c) * 0.32)
			uarm_r = Vector3(1.38 - sw * 0.92, 0.0, -drop_r * 0.35 - maxf(0.0, sw_c) * 0.32)
			larm_l.x = 0.28 + maxf(0.0, -sw_c) * 0.62
			larm_r.x = 0.28 + maxf(0.0, sw_c) * 0.62
			th_l.x = -0.10 + kick * 0.34
			th_r.x = -0.10 - kick * 0.34
			cf_l.x = -0.26 - maxf(0.0, -kick) * 0.24
			cf_r.x = -0.26 - maxf(0.0, kick) * 0.24
			ft_l.x = -0.45
			ft_r.x = -0.45
		"tread_water":
			blend_rate = 10.0
			_ext_phase = fmod(_ext_phase + dt * _ext_anim_speed * 3.4, TAU)
			var tw := sin(_ext_phase)
			var tw_c := cos(_ext_phase)
			hip_y = tw * 0.035
			pelvis_e = Vector3(-0.04, tw * 0.04, tw_c * 0.025)
			spine1_e.x = -0.06
			head_e.x += 0.08
			uarm_l = Vector3(0.32 + tw * 0.10, 0.0, drop_l * 0.55 + 0.22 + tw_c * 0.18)
			uarm_r = Vector3(0.32 - tw * 0.10, 0.0, -drop_r * 0.55 - 0.22 - tw_c * 0.18)
			larm_l.x = 0.48 + tw * 0.12
			larm_r.x = 0.48 - tw * 0.12
			th_l.x = 0.24 + tw * 0.26
			th_r.x = 0.24 - tw * 0.26
			cf_l.x = -0.48 - maxf(0.0, -tw) * 0.20
			cf_r.x = -0.48 - maxf(0.0, tw) * 0.20
			ft_l.x = -0.22
			ft_r.x = -0.22
		"punch_jab":
			blend_rate = 24.0
			var pt := clampf(_ext_state_time / 0.32, 0.0, 1.0)
			var ext := sin(minf(pt / 0.42, 1.0) * PI * 0.5) if pt < 0.42 else maxf(0.0, 1.0 - (pt - 0.42) / 0.58)
			hip_y = -0.03 * ext
			pelvis_e.y = -0.18 * ext
			spine1_e = Vector3(-0.10 * ext, -0.28 * ext, 0.0)
			spine2_e = Vector3(-0.08 * ext, -0.34 * ext, 0.0)
			head_e.y += 0.28 * ext
			uarm_l = Vector3(lerpf(0.92, 1.56, ext), 0.08 * ext, drop_l * 0.86)
			larm_l.x = lerpf(1.36, 0.06, ext)
			uarm_r = Vector3(lerpf(0.90, 0.72, ext), 0.0, -drop_r * 0.74)
			larm_r.x = 1.48
			th_l.x = 0.24 + 0.10 * ext
			th_r.x = -0.18 - 0.10 * ext
			cf_l.x = -0.30
			cf_r.x = -0.14
		"punch_cross":
			blend_rate = 24.0
			var pt := clampf(_ext_state_time / 0.36, 0.0, 1.0)
			var ext := sin(minf(pt / 0.44, 1.0) * PI * 0.5) if pt < 0.44 else maxf(0.0, 1.0 - (pt - 0.44) / 0.56)
			var wind_b := maxf(0.0, 1.0 - pt * 4.0)
			hip_y = -0.04 * ext
			pelvis_e.y = lerpf(-0.16 * wind_b, 0.28, ext)
			spine1_e = Vector3(-0.14 * ext, lerpf(-0.20 * wind_b, 0.38, ext), 0.0)
			spine2_e = Vector3(-0.10 * ext, lerpf(-0.22 * wind_b, 0.46, ext), 0.0)
			head_e.y -= 0.40 * ext
			uarm_r = Vector3(lerpf(0.66, 1.62, ext), -0.08 * ext, -drop_r * 0.88)
			larm_r.x = lerpf(1.48, 0.05, ext)
			uarm_l = Vector3(lerpf(1.02, 0.66, ext), 0.0, drop_l * 0.72)
			larm_l.x = 1.46
			th_l.x = 0.26 + 0.14 * ext
			th_r.x = -0.22 - 0.14 * ext
			cf_l.x = -0.34
			cf_r.x = -0.16
		"punch_hook":
			# Haymaker hook kiri (konsisten dengan skeleton internal!)
			blend_rate = 24.0
			var pt := clampf(_ext_state_time / 0.42, 0.0, 1.0)
			var wind := sin(minf(pt / 0.32, 1.0) * PI) if pt < 0.32 else 0.0
			var snap := clampf((pt - 0.24) / 0.30, 0.0, 1.0)
			var rec := clampf((pt - 0.58) / 0.42, 0.0, 1.0)
			var impact := snap * (1.0 - rec)
			hip_y = -0.06 * (wind + impact)
			pelvis_e.y = 0.34 * wind - 0.52 * impact
			spine1_e = Vector3(-0.18 * impact, 0.32 * wind - 0.56 * impact, 0.10 * impact)
			spine2_e = Vector3(-0.14 * impact, 0.36 * wind - 0.62 * impact, 0.08 * impact)
			head_e.y += 0.48 * impact
			uarm_l = Vector3(lerpf(0.65, 1.52, impact), 0.35 * wind - 0.54 * impact, drop_l * 0.60 + 0.68 * wind)
			larm_l.x = lerpf(1.36, 1.08, impact)
			uarm_r = Vector3(lerpf(0.86, 0.48, impact), 0.0, -drop_r * 0.72)
			larm_r.x = 1.48
			th_l.x = 0.26 + 0.20 * impact
			th_r.x = -0.22 - 0.18 * impact
			cf_l.x = -0.34 - 0.16 * impact
			cf_r.x = -0.18
		"stomp":
			blend_rate = 22.0
			var pt := clampf(_ext_state_time / 0.44, 0.0, 1.0)
			var raise := sin(minf(pt / 0.42, 1.0) * PI * 0.5) if pt < 0.42 else 0.0
			var slam := sin(clampf((pt - 0.36) / 0.30, 0.0, 1.0) * PI * 0.5) if pt >= 0.36 else 0.0
			var rec := clampf((pt - 0.66) / 0.34, 0.0, 1.0)
			var w_r := raise if pt < 0.42 else (1.0 - slam)
			var w_d := slam * (1.0 - rec)
			hip_y = 0.03 * w_r - 0.10 * w_d
			spine1_e.x = -0.08 * w_r - 0.34 * w_d
			spine2_e.x = -0.20 * w_d
			head_e.x += 0.18 * w_d
			th_r.x = 1.32 * w_r + 0.58 * w_d
			cf_r.x = -1.42 * w_r - 0.18 * w_d
			ft_r.x = -0.28 * w_r + 0.18 * w_d
			th_l.x = -0.10 * w_r + 0.16 * w_d
			cf_l.x = -0.08 - 0.24 * w_d
			uarm_l = Vector3(0.28, 0.0, drop_l * 0.58 + 0.28 * (w_r + w_d))
			uarm_r = Vector3(0.28, 0.0, -drop_r * 0.58 - 0.28 * (w_r + w_d))
			larm_l.x = 0.55
			larm_r.x = 0.55
		"pistol_idle":
			blend_rate = 16.0
			spine1_e = Vector3(-0.04 + breath * 0.012, -0.12, 0.0)
			spine3_e = Vector3(-0.03 + breath * 0.014, -0.14, 0.0)
			head_e.y += 0.22
			uarm_r = Vector3(1.44 + breath * 0.010, -0.08, -drop_r * 0.90)
			larm_r.x = 0.06
			uarm_l = Vector3(1.36 + breath * 0.010, 0.30, drop_l * 0.58)
			larm_l.x = 0.38
			th_l.x = 0.14
			th_r.x = -0.14
			cf_l.x = -0.18
			cf_r.x = -0.12
		"pistol_shoot":
			blend_rate = 26.0
			var pt := clampf(_ext_state_time / 0.20, 0.0, 1.0)
			var kick := sin(minf(pt / 0.28, 1.0) * PI * 0.5) if pt < 0.28 else maxf(0.0, 1.0 - (pt - 0.28) / 0.72)
			spine1_e = Vector3(-0.04 + 0.08 * kick, -0.12, 0.0)
			spine3_e = Vector3(-0.03 + 0.11 * kick, -0.14, 0.0)
			head_e = Vector3(head_e.x - 0.06 * kick, head_e.y + 0.22, head_e.z)
			uarm_r = Vector3(1.44 + 0.28 * kick, -0.08, -drop_r * 0.90)
			larm_r.x = 0.06 + 0.22 * kick
			uarm_l = Vector3(1.36 + 0.22 * kick, 0.30, drop_l * 0.58)
			larm_l.x = 0.38 + 0.16 * kick
			th_l.x = 0.14
			th_r.x = -0.14
			cf_l.x = -0.18
			cf_r.x = -0.12
		"knockdown":
			blend_rate = 14.0
			var kt := smoothstep(0.0, 1.0, clampf(_ext_state_time / 0.55, 0.0, 1.0))
			hip_y = lerpf(0.0, -0.78, kt)
			pelvis_e = Vector3(lerpf(0.0, 1.48, kt), 0.06 * kt, 0.05 * kt)
			spine1_e.x = 0.16 * sin(kt * PI)
			head_e.x -= 0.22 * kt
			uarm_l = Vector3(0.45 * sin(kt * PI), 0.0, drop_l * (1.0 - 0.65 * kt) + 0.42 * kt)
			uarm_r = Vector3(0.42 * sin(kt * PI), 0.0, -drop_r * (1.0 - 0.65 * kt) - 0.48 * kt)
			th_l.x = 0.18 * kt
			th_r.x = 0.28 * kt
			cf_l.x = -0.28 * kt
			cf_r.x = -0.46 * kt
		"getup":
			blend_rate = 14.0
			var gt := smoothstep(0.0, 1.0, clampf(_ext_state_time / 0.58, 0.0, 1.0))
			var mid := sin(gt * PI)
			hip_y = lerpf(-0.76, 0.0, gt)
			pelvis_e.x = lerpf(1.42, 0.0, gt)
			spine1_e.x = -0.32 * mid
			th_l.x = 0.72 * mid
			th_r.x = 0.68 * mid
			cf_l.x = -0.96 * mid
			cf_r.x = -0.92 * mid
			uarm_l = Vector3(0.84 * mid, 0.0, drop_l * 0.78)
			uarm_r = Vector3(0.84 * mid, 0.0, -drop_r * 0.78)
			larm_l.x = 0.45 * mid + 0.16
			larm_r.x = 0.45 * mid + 0.16
		_:
			# Idle hidup bergaya GTA V / FiveM: napas multi-harmonik, tumpuan contrapposto,
			# lutut rileks menapak lantai, lirikan kepala alami, serta gestur kecil tiap ~11 detik.
			var breath_chest := sin(_life_time * 1.75 - 0.35)
			var sway := sin(_life_time * 0.58)
			var sway_slow := cos(_life_time * 0.33)
			var look_yaw := sin(_life_time * 0.44) * 0.16 + sin(_life_time * 0.19) * 0.11
			var look_pitch := sin(_life_time * 0.37) * 0.045 - breath_chest * 0.016

			# Siklus micro-gestur lembut (memutar bahu/tangan kanan santai setiap ~11 detik)
			var fidget_phase := fmod(_life_time, 11.5)
			var fidget := 0.0
			if fidget_phase > 6.0 and fidget_phase < 9.2:
				var u := (fidget_phase - 6.0) / 3.2
				fidget = sin(u * PI)
				fidget = fidget * fidget * (3.0 - 2.0 * fidget)

			# Kaki contrapposto lembut (tidak mengunci kaku lurus)
			var l_load := clampf(0.5 + sway * 0.5, 0.0, 1.0)
			th_l = Vector3(0.03 + l_load * 0.045, 0.025, 0.035 + l_load * 0.018)
			cf_l = Vector3(-(0.055 + l_load * 0.085), 0.0, 0.0)
			th_r = Vector3(0.03 + (1.0 - l_load) * 0.045, -0.025, -0.035 - (1.0 - l_load) * 0.018)
			cf_r = Vector3(-(0.055 + (1.0 - l_load) * 0.085), 0.0, 0.0)
			ft_l.x = clampf(-(th_l.x + cf_l.x), -0.35, 0.35)
			ft_r.x = clampf(-(th_r.x + cf_r.x), -0.35, 0.35)

			var idle_drop := maxf(_calc_ext_leg_drop(th_l.x, cf_l.x), _calc_ext_leg_drop(th_r.x, cf_r.x))
			hip_y = idle_drop + breath * 0.008 - absf(sway) * 0.005

			pelvis_e = Vector3(0.012 + breath * 0.008, sway * 0.048, sway * 0.038)
			spine1_e = Vector3(breath * 0.018, -sway * 0.028, -sway * 0.022)
			spine2_e = Vector3(breath_chest * 0.020, -sway * 0.020 + sway_slow * 0.015, -sway * 0.014)
			spine3_e = Vector3(breath_chest * 0.026, sin(_life_time * 0.52) * 0.030 + fidget * 0.055, -sway * 0.010)
			neck_e.y += look_yaw * 0.38 + fidget * 0.08
			neck_e.x += look_pitch * 0.35
			head_e.x += look_pitch * 0.65 - fidget * 0.06
			head_e.y += look_yaw * 0.62 + fidget * 0.14
			head_e.z += -sway * 0.022 + sin(_life_time * 0.31) * 0.018

			uarm_l = Vector3(0.065 + sway * 0.038, 0.045, drop_l + 0.042 - breath_chest * 0.018)
			uarm_r = Vector3(0.065 - sway * 0.038 + fidget * 0.24, -0.045 + fidget * 0.12, -drop_r - 0.042 + breath_chest * 0.018 - fidget * 0.05)
			larm_l.x = 0.28 + breath_chest * 0.028 + sway * 0.03
			larm_r.x = 0.28 - breath_chest * 0.026 + fidget * 0.42

	# Blending eksponensial frame-rate independent agar transisi mulus di semua FPS
	var blend := 1.0 - exp(-blend_rate * dt)
	_ext_cur_hip_y = lerpf(_ext_cur_hip_y, hip_y, blend)
	_set_ext_pelvis_y_offset(_ext_cur_hip_y)
	_set_ext_bone_char_euler("pelvis", _smooth_ext_euler("pelvis", pelvis_e, blend))
	_set_ext_bone_char_euler("spine01", _smooth_ext_euler("spine01", spine1_e, blend))
	_set_ext_bone_char_euler("spine02", _smooth_ext_euler("spine02", spine2_e, blend))
	_set_ext_bone_char_euler("spine03", _smooth_ext_euler("spine03", spine3_e, blend))
	_set_ext_bone_char_euler("neck", _smooth_ext_euler("neck", neck_e, blend))
	_set_ext_bone_char_euler("head", _smooth_ext_euler("head", head_e, blend))
	_set_ext_bone_char_euler("upperarm_l", _smooth_ext_euler("upperarm_l", uarm_l, blend))
	_set_ext_bone_char_euler("lowerarm_l", _smooth_ext_euler("lowerarm_l", larm_l, blend))
	_set_ext_bone_char_euler("upperarm_r", _smooth_ext_euler("upperarm_r", uarm_r, blend))
	_set_ext_bone_char_euler("lowerarm_r", _smooth_ext_euler("lowerarm_r", larm_r, blend))
	_set_ext_bone_char_euler("thigh_l", _smooth_ext_euler("thigh_l", th_l, blend))
	_set_ext_bone_char_euler("calf_l", _smooth_ext_euler("calf_l", cf_l, blend))
	_set_ext_bone_char_euler("foot_l", _smooth_ext_euler("foot_l", ft_l, blend))
	_set_ext_bone_char_euler("thigh_r", _smooth_ext_euler("thigh_r", th_r, blend))
	_set_ext_bone_char_euler("calf_r", _smooth_ext_euler("calf_r", cf_r, blend))
	_set_ext_bone_char_euler("foot_r", _smooth_ext_euler("foot_r", ft_r, blend))

func play_animation(anim_name: String, speed_scale: float = 1.0, force_restart: bool = false) -> void:
	if _ext_procedural_rig:
		var mapped := "jump_airborne" if anim_name == "jump" else anim_name
		if mapped != _current_anim or force_restart:
			_ext_state_time = 0.0
		_current_anim = mapped
		_ext_anim_speed = clampf(speed_scale, 0.0, 2.5)
		return
	if anim_player == null:
		return
	var target_anim := anim_name
	if target_anim == "jump":
		target_anim = "jump_airborne"
	var logical_anim := target_anim
	if not anim_player.has_animation(target_anim):
		if _using_external_glb and target_anim.begins_with("jump") and anim_player.has_animation("jump"):
			target_anim = "jump"
			logical_anim = "jump"
		elif anim_player.has_animation("idle"):
			target_anim = "idle"
			if logical_anim != "fainted":
				logical_anim = "idle"
		else:
			return

	_current_anim = logical_anim
	if _distant_lod:
		return
	if anim_tree != null and state_machine != null and not _using_external_glb:
		anim_tree.set("parameters/speed_scale/scale", speed_scale)
		if _current_sm_state != target_anim:
			_current_sm_state = target_anim
			state_machine.travel(target_anim)
		elif force_restart:
			state_machine.start(target_anim, true)
	else:
		anim_player.speed_scale = speed_scale
		if anim_player.current_animation != target_anim or force_restart:
			anim_player.play(target_anim, 0.14 if not force_restart else 0.05)

func _add_rot_track(anim: Animation, bone_name: String, keys: Array) -> void:
	var track := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track, "Skeleton3D:" + bone_name)
	for k in keys:
		var euler: Vector3 = k[1]
		anim.rotation_track_insert_key(track, float(k[0]), Quaternion.from_euler(euler))

func _add_pos_track(anim: Animation, bone_name: String, keys: Array) -> void:
	var track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(track, "Skeleton3D:" + bone_name)
	for k in keys:
		anim.position_track_insert_key(track, float(k[0]), k[1])

func _make_idle_anim() -> Animation:
	# Relaxed weight-shifting idle with asymmetric breathing, soft stance, and natural arm drape
	var a := Animation.new()
	a.length = 4.0
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [
		[0.0, Vector3(-0.010, 0.936, 0.0)],
		[1.0, Vector3(0.008, 0.946, 0.004)],
		[2.0, Vector3(0.014, 0.938, 0.0)],
		[3.0, Vector3(-0.004, 0.947, -0.003)],
		[4.0, Vector3(-0.010, 0.936, 0.0)],
	])
	_add_rot_track(a, "Hips", [
		[0.0, Vector3(-0.015, 0.035, 0.018)],
		[1.0, Vector3(-0.010, 0.005, -0.008)],
		[2.0, Vector3(-0.018, -0.032, -0.020)],
		[3.0, Vector3(-0.008, 0.008, 0.006)],
		[4.0, Vector3(-0.015, 0.035, 0.018)],
	])
	_add_rot_track(a, "Spine", [
		[0.0, Vector3(0.012, -0.022, -0.015)],
		[1.0, Vector3(0.030, 0.010, 0.008)],
		[2.0, Vector3(0.010, 0.025, 0.016)],
		[3.0, Vector3(0.028, -0.008, -0.005)],
		[4.0, Vector3(0.012, -0.022, -0.015)],
	])
	_add_rot_track(a, "Chest", [
		[0.0, Vector3(0.008, -0.018, -0.010)],
		[1.0, Vector3(0.038, 0.012, 0.006)],
		[2.0, Vector3(0.012, 0.018, 0.012)],
		[3.0, Vector3(0.036, -0.010, -0.004)],
		[4.0, Vector3(0.008, -0.018, -0.010)],
	])
	_add_rot_track(a, "Head", [
		[0.0, Vector3(0.010, 0.038, 0.010)],
		[1.0, Vector3(-0.020, -0.015, -0.008)],
		[2.0, Vector3(0.008, -0.045, -0.012)],
		[3.0, Vector3(-0.018, 0.012, 0.008)],
		[4.0, Vector3(0.010, 0.038, 0.010)],
	])
	_add_rot_track(a, "UpperArm_L", [
		[0.0, Vector3(0.055, 0.02, 0.105)],
		[1.0, Vector3(0.085, 0.03, 0.132)],
		[2.0, Vector3(0.035, 0.01, 0.098)],
		[3.0, Vector3(0.075, 0.02, 0.125)],
		[4.0, Vector3(0.055, 0.02, 0.105)],
	])
	_add_rot_track(a, "UpperArm_R", [
		[0.0, Vector3(0.035, -0.02, -0.098)],
		[1.0, Vector3(0.072, -0.03, -0.126)],
		[2.0, Vector3(0.062, -0.01, -0.112)],
		[3.0, Vector3(0.080, -0.02, -0.130)],
		[4.0, Vector3(0.035, -0.02, -0.098)],
	])
	_add_rot_track(a, "Forearm_L", [
		[0.0, Vector3(0.22, 0.0, 0.0)],
		[1.2, Vector3(0.28, 0.0, 0.0)],
		[2.2, Vector3(0.20, 0.0, 0.0)],
		[3.2, Vector3(0.27, 0.0, 0.0)],
		[4.0, Vector3(0.22, 0.0, 0.0)],
	])
	_add_rot_track(a, "Forearm_R", [
		[0.0, Vector3(0.20, 0.0, 0.0)],
		[1.3, Vector3(0.26, 0.0, 0.0)],
		[2.3, Vector3(0.24, 0.0, 0.0)],
		[3.3, Vector3(0.29, 0.0, 0.0)],
		[4.0, Vector3(0.20, 0.0, 0.0)],
	])
	_add_rot_track(a, "Thigh_L", [
		[0.0, Vector3(0.045, 0.04, 0.038)],
		[2.0, Vector3(0.015, 0.03, 0.052)],
		[4.0, Vector3(0.045, 0.04, 0.038)],
	])
	_add_rot_track(a, "Thigh_R", [
		[0.0, Vector3(0.015, -0.03, -0.052)],
		[2.0, Vector3(0.048, -0.04, -0.036)],
		[4.0, Vector3(0.015, -0.03, -0.052)],
	])
	_add_rot_track(a, "Shin_L", [
		[0.0, Vector3(-0.085, 0.0, 0.0)],
		[2.0, Vector3(-0.045, 0.0, 0.0)],
		[4.0, Vector3(-0.085, 0.0, 0.0)],
	])
	_add_rot_track(a, "Shin_R", [
		[0.0, Vector3(-0.042, 0.0, 0.0)],
		[2.0, Vector3(-0.088, 0.0, 0.0)],
		[4.0, Vector3(-0.042, 0.0, 0.0)],
	])
	_add_rot_track(a, "Foot_L", [
		[0.0, Vector3(0.045, 0.0, 0.0)],
		[2.0, Vector3(0.030, 0.0, 0.0)],
		[4.0, Vector3(0.045, 0.0, 0.0)],
	])
	_add_rot_track(a, "Foot_R", [
		[0.0, Vector3(0.028, 0.0, 0.0)],
		[2.0, Vector3(0.046, 0.0, 0.0)],
		[4.0, Vector3(0.028, 0.0, 0.0)],
	])
	return a

func _make_locomotion_anim(dur: float, leg_amp: float, arm_amp: float, elbow_bend: float, lean: float, bob: float) -> Animation:
	# 9-point anatomically grounded figure-8 gait: Contact -> Down -> Passing -> Up -> Contact
	var a := Animation.new()
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR
	var steps := 8
	var dt := dur / float(steps)

	var hip_pos_keys: Array = []
	var hip_rot_keys: Array = []
	var spine_keys: Array = []
	var chest_keys: Array = []
	var head_keys: Array = []
	var th_l_keys: Array = []
	var th_r_keys: Array = []
	var sh_l_keys: Array = []
	var sh_r_keys: Array = []
	var ft_l_keys: Array = []
	var ft_r_keys: Array = []
	var arm_l_keys: Array = []
	var arm_r_keys: Array = []
	var fore_l_keys: Array = []
	var fore_r_keys: Array = []

	var sway_amp := 0.026 if leg_amp < 0.6 else 0.018
	var tilt_amp := 0.048 if leg_amp < 0.6 else 0.038
	var twist_amp := 0.095 + leg_amp * 0.055
	var knee_swing_max := 0.68 + leg_amp * 0.56
	var stance_drop := bob * 0.72
	var base_hip_y := 0.935 - lean * 0.09

	for i in range(steps + 1):
		var t := float(i) * dt
		var ph := (float(i) / float(steps)) * TAU
		var s := sin(ph)
		var c := cos(ph)
		# Double-frequency vertical bounce: lowest at Down (ph=PI/4, 5PI/4), highest at Passing/Up
		var bounce := -cos(2.0 * ph - 0.55) * bob + (1.0 - absf(c)) * stance_drop * 0.25
		hip_pos_keys.append([t, Vector3(s * sway_amp, base_hip_y + bounce, 0.0)])
		hip_rot_keys.append([t, Vector3(-lean * 0.16, -c * twist_amp * 0.85, s * tilt_amp)])
		spine_keys.append([t, Vector3(-lean * 0.44 + absf(s) * 0.022, c * twist_amp * 0.68, -s * tilt_amp * 0.55)])
		chest_keys.append([t, Vector3(-lean * 0.56 - cos(2.0 * ph) * 0.018, c * twist_amp * 1.15, -s * tilt_amp * 0.45)])
		head_keys.append([t, Vector3(lean * 0.50 + cos(2.0 * ph) * 0.024, -c * twist_amp * 0.58, s * tilt_amp * 0.35)])

		# Legs: forward swing peak at c=1, backward push at c=-1
		var tl := c * leg_amp
		var tr := -c * leg_amp
		# Knee flexion peaks smoothly during swing passing phase (s > 0 for L, s < 0 for R)
		var swing_l := maxf(0.0, s)
		var swing_r := maxf(0.0, -s)
		var stance_l := maxf(0.0, -s) * 0.14
		var stance_r := maxf(0.0, s) * 0.14
		var sl := -(0.08 + stance_l + pow(swing_l, 0.85) * knee_swing_max)
		var sr := -(0.08 + stance_r + pow(swing_r, 0.85) * knee_swing_max)

		# Ankle: heel strike dorsiflex (+), flat stance (0), toe-off plantarflex (-)
		var fl := c * (0.24 + leg_amp * 0.08) - swing_l * 0.22
		var fr := -c * (0.24 + leg_amp * 0.08) - swing_r * 0.22

		th_l_keys.append([t, Vector3(tl, 0.0, 0.025 + swing_l * 0.015)])
		th_r_keys.append([t, Vector3(tr, 0.0, -0.025 - swing_r * 0.015)])
		sh_l_keys.append([t, Vector3(sl, 0.0, 0.0)])
		sh_r_keys.append([t, Vector3(sr, 0.0, 0.0)])
		ft_l_keys.append([t, Vector3(fl, 0.0, 0.0)])
		ft_r_keys.append([t, Vector3(fr, 0.0, 0.0)])

		# Arms counter-swing legs with outward flare during sprint & phase-lagged elbow bend (kills robotic sticks!)
		var flare := 0.095 + leg_amp * 0.06
		var al := -c * arm_amp
		var ar := c * arm_amp
		var el_l := elbow_bend * (0.72 + 0.42 * sin(ph - 0.65))
		var el_r := elbow_bend * (0.72 - 0.42 * sin(ph - 0.65))
		arm_l_keys.append([t, Vector3(al, 0.04 * maxf(0.0, al), flare + absf(s) * 0.028)])
		arm_r_keys.append([t, Vector3(ar, -0.04 * maxf(0.0, ar), -flare - absf(s) * 0.028)])
		fore_l_keys.append([t, Vector3(maxf(0.14, el_l), 0.0, 0.0)])
		fore_r_keys.append([t, Vector3(maxf(0.14, el_r), 0.0, 0.0)])

	_add_pos_track(a, "Hips", hip_pos_keys)
	_add_rot_track(a, "Hips", hip_rot_keys)
	_add_rot_track(a, "Spine", spine_keys)
	_add_rot_track(a, "Chest", chest_keys)
	_add_rot_track(a, "Head", head_keys)
	_add_rot_track(a, "Thigh_L", th_l_keys)
	_add_rot_track(a, "Thigh_R", th_r_keys)
	_add_rot_track(a, "Shin_L", sh_l_keys)
	_add_rot_track(a, "Shin_R", sh_r_keys)
	_add_rot_track(a, "Foot_L", ft_l_keys)
	_add_rot_track(a, "Foot_R", ft_r_keys)
	_add_rot_track(a, "UpperArm_L", arm_l_keys)
	_add_rot_track(a, "UpperArm_R", arm_r_keys)
	_add_rot_track(a, "Forearm_L", fore_l_keys)
	_add_rot_track(a, "Forearm_R", fore_r_keys)
	return a

func _make_jump_prep_anim() -> Animation:
	# A. Persiapan Lompat: pusat gravitasi turun, lutut menekuk, lengan ditarik ke belakang, kepala stabil ke depan
	var a := Animation.new()
	a.length = 0.14
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.92, 0)], [0.10, Vector3(0, 0.77, 0.02)], [0.14, Vector3(0, 0.79, 0.01)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.04, 0, 0)], [0.12, Vector3(-0.10, 0.04, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.08, 0, 0)], [0.12, Vector3(-0.18, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.06, 0, 0)], [0.12, Vector3(-0.14, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.08, 0, 0)], [0.12, Vector3(0.24, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(-0.20, 0, 0.14)], [0.12, Vector3(-0.72, 0, 0.22)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(-0.20, 0, -0.14)], [0.12, Vector3(-0.72, 0, -0.22)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.24, 0, 0)], [0.12, Vector3(0.42, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.24, 0, 0)], [0.12, Vector3(0.42, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.22, 0, 0.05)], [0.12, Vector3(0.60, 0, 0.07)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.20, 0, -0.05)], [0.12, Vector3(0.56, 0, -0.07)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.35, 0, 0)], [0.12, Vector3(-1.08, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.32, 0, 0)], [0.12, Vector3(-1.02, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.14, 0, 0)], [0.12, Vector3(0.46, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(0.12, 0, 0)], [0.12, Vector3(0.44, 0, 0)]])
	return a

func _make_jump_takeoff_anim() -> Animation:
	# B. Awal Lompatan: dorongan kaki eksplosif melurus, tangan mengayun ke depan & atas dengan siku lentur
	var a := Animation.new()
	a.length = 0.22
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.84, 0)], [0.12, Vector3(0, 0.98, 0)], [0.22, Vector3(0, 0.96, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.06, 0, 0)], [0.18, Vector3(0.04, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.14, 0, 0)], [0.18, Vector3(-0.04, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.10, 0, 0)], [0.18, Vector3(0.05, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.16, 0, 0)], [0.18, Vector3(-0.02, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(-0.45, 0, 0.22)], [0.16, Vector3(1.12, 0, 0.34)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(-0.35, 0, -0.22)], [0.16, Vector3(0.86, 0, -0.30)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.55, 0, 0)], [0.16, Vector3(0.88, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.45, 0, 0)], [0.16, Vector3(0.95, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.32, 0, 0.04)], [0.18, Vector3(0.68, 0, 0.04)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.10, 0, -0.04)], [0.18, Vector3(-0.26, 0, -0.04)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.62, 0, 0)], [0.18, Vector3(-0.92, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.22, 0, 0)], [0.18, Vector3(-0.10, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.15, 0, 0)], [0.18, Vector3(-0.26, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.25, 0, 0)], [0.18, Vector3(-0.48, 0, 0)]])
	return a

func _make_jump_airborne_anim() -> Animation:
	# C. Di Udara (Lompat Standar): lengan aktif menjaga keseimbangan, lutut sedikit tertekuk & kaki natural
	var a := Animation.new()
	a.length = 0.80
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.96, 0)], [0.40, Vector3(0, 0.99, 0)], [0.80, Vector3(0, 0.96, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0.02, -0.04, 0)], [0.40, Vector3(-0.04, 0.04, 0)], [0.80, Vector3(0.02, -0.04, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.06, 0.04, 0)], [0.40, Vector3(-0.10, -0.04, 0)], [0.80, Vector3(-0.06, 0.04, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.04, 0.06, 0)], [0.40, Vector3(-0.08, -0.06, 0)], [0.80, Vector3(-0.04, 0.06, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.06, -0.04, 0)], [0.40, Vector3(0.08, 0.04, 0)], [0.80, Vector3(0.06, -0.04, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.88, 0, 0.36)], [0.40, Vector3(0.46, 0, 0.44)], [0.80, Vector3(0.88, 0, 0.36)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.54, 0, -0.36)], [0.40, Vector3(0.92, 0, -0.42)], [0.80, Vector3(0.54, 0, -0.36)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.84, 0, 0)], [0.40, Vector3(1.04, 0, 0)], [0.80, Vector3(0.84, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(1.02, 0, 0)], [0.40, Vector3(0.82, 0, 0)], [0.80, Vector3(1.02, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.64, 0, 0.05)], [0.40, Vector3(0.42, 0, 0.05)], [0.80, Vector3(0.64, 0, 0.05)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.14, 0, -0.05)], [0.40, Vector3(0.24, 0, -0.05)], [0.80, Vector3(-0.14, 0, -0.05)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.96, 0, 0)], [0.40, Vector3(-0.72, 0, 0)], [0.80, Vector3(-0.96, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.42, 0, 0)], [0.40, Vector3(-0.68, 0, 0)], [0.80, Vector3(-0.42, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(-0.22, 0, 0)], [0.40, Vector3(-0.12, 0, 0)], [0.80, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.28, 0, 0)], [0.40, Vector3(-0.16, 0, 0)], [0.80, Vector3(-0.28, 0, 0)]])
	return a

func _make_jump_run_air_anim() -> Animation:
	# E. Variasi Lompat Sambil Berlari/Sprint: langkah split atletik dengan ayunan tangan berlawanan kaki
	var a := Animation.new()
	a.length = 0.72
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.96, 0)], [0.36, Vector3(0, 0.99, 0)], [0.72, Vector3(0, 0.96, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.04, -0.10, 0)], [0.36, Vector3(-0.02, 0.08, 0)], [0.72, Vector3(-0.04, -0.10, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.14, 0.08, 0)], [0.36, Vector3(-0.12, -0.08, 0)], [0.72, Vector3(-0.14, 0.08, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.10, 0.12, 0)], [0.36, Vector3(-0.08, -0.12, 0)], [0.72, Vector3(-0.10, 0.12, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.18, -0.06, 0)], [0.36, Vector3(0.16, 0.06, 0)], [0.72, Vector3(0.18, -0.06, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(-0.34, 0, 0.24)], [0.36, Vector3(0.68, 0, 0.30)], [0.72, Vector3(-0.34, 0, 0.24)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(1.06, 0, -0.26)], [0.36, Vector3(0.18, 0, -0.24)], [0.72, Vector3(1.06, 0, -0.26)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(1.12, 0, 0)], [0.36, Vector3(0.86, 0, 0)], [0.72, Vector3(1.12, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.94, 0, 0)], [0.36, Vector3(1.15, 0, 0)], [0.72, Vector3(0.94, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.88, 0, 0.04)], [0.36, Vector3(0.32, 0, 0.04)], [0.72, Vector3(0.88, 0, 0.04)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.46, 0, -0.04)], [0.36, Vector3(0.28, 0, -0.04)], [0.72, Vector3(-0.46, 0, -0.04)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-1.12, 0, 0)], [0.36, Vector3(-0.56, 0, 0)], [0.72, Vector3(-1.12, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.54, 0, 0)], [0.36, Vector3(-0.82, 0, 0)], [0.72, Vector3(-0.54, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.10, 0, 0)], [0.36, Vector3(-0.18, 0, 0)], [0.72, Vector3(0.10, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.34, 0, 0)], [0.36, Vector3(-0.20, 0, 0)], [0.72, Vector3(-0.34, 0, 0)]])
	return a

func _make_jump_vault_anim() -> Animation:
	# E. Variasi Lompat Melewati Objek Rendah: lutut diangkat tinggi & tangan menjulur menjaga keseimbangan
	var a := Animation.new()
	a.length = 0.52
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.98, 0)], [0.26, Vector3(0, 1.02, 0)], [0.52, Vector3(0, 0.95, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.20, 0.06, 0)], [0.26, Vector3(-0.24, -0.04, 0)], [0.52, Vector3(-0.14, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.14, 0, 0)], [0.52, Vector3(-0.08, 0, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.08, 0, 0)], [0.52, Vector3(0.0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.24, 0, 0)], [0.52, Vector3(0.14, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.88, 0, 0.34)], [0.26, Vector3(0.58, 0, 0.42)], [0.52, Vector3(0.45, 0, 0.28)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.55, 0, -0.34)], [0.26, Vector3(0.82, 0, -0.42)], [0.52, Vector3(0.45, 0, -0.28)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.75, 0, 0)], [0.52, Vector3(0.65, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.75, 0, 0)], [0.52, Vector3(0.65, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(1.12, 0, 0.06)], [0.28, Vector3(0.95, 0, 0.06)], [0.52, Vector3(0.48, 0, 0.04)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.76, 0, -0.06)], [0.28, Vector3(0.88, 0, -0.06)], [0.52, Vector3(0.35, 0, -0.04)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-1.46, 0, 0)], [0.52, Vector3(-0.78, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-1.32, 0, 0)], [0.52, Vector3(-0.68, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.18, 0, 0)], [0.52, Vector3(-0.18, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(0.12, 0, 0)], [0.52, Vector3(-0.22, 0, 0)]])
	return a

func _make_falling_anim() -> Animation:
	# C/D Transisi Jatuh: lengan terbuka menjaga keseimbangan, pandangan ke bawah, kaki siap menyerap benturan
	var a := Animation.new()
	a.length = 0.64
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.94, 0)], [0.32, Vector3(0, 0.96, 0)], [0.64, Vector3(0, 0.94, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.10, 0.03, 0)], [0.32, Vector3(-0.14, -0.03, 0)], [0.64, Vector3(-0.10, 0.03, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.08, -0.04, 0)], [0.32, Vector3(-0.12, 0.04, 0)], [0.64, Vector3(-0.08, -0.04, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(-0.12, 0, 0)], [0.32, Vector3(-0.16, 0, 0)], [0.64, Vector3(-0.12, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.65, 0, 0.68)], [0.32, Vector3(0.95, 0, 0.78)], [0.64, Vector3(0.65, 0, 0.68)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.95, 0, -0.78)], [0.32, Vector3(0.65, 0, -0.68)], [0.64, Vector3(0.95, 0, -0.78)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.75, 0, 0)], [0.32, Vector3(0.92, 0, 0)], [0.64, Vector3(0.75, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.92, 0, 0)], [0.32, Vector3(0.75, 0, 0)], [0.64, Vector3(0.92, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.46, 0, 0.08)], [0.32, Vector3(0.32, 0, 0.08)], [0.64, Vector3(0.46, 0, 0.08)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.24, 0, -0.08)], [0.32, Vector3(0.42, 0, -0.08)], [0.64, Vector3(0.24, 0, -0.08)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.68, 0, 0)], [0.32, Vector3(-0.48, 0, 0)], [0.64, Vector3(-0.68, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.44, 0, 0)], [0.32, Vector3(-0.64, 0, 0)], [0.64, Vector3(-0.44, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(-0.18, 0, 0)], [0.64, Vector3(-0.18, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.22, 0, 0)], [0.64, Vector3(-0.22, 0, 0)]])
	return a

func _make_jump_land_anim() -> Animation:
	# D. Mendarat: kontak kaki penuh, lutut menekuk menyerap benturan, pinggang turun, tangan ke depan/samping penyeimbang
	var a := Animation.new()
	a.length = 0.24
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [0.09, Vector3(0, 0.74, 0.02)], [0.24, Vector3(0, 0.83, 0.01)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.04, 0, 0)], [0.09, Vector3(-0.10, 0, 0)], [0.24, Vector3(-0.04, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.12, 0, 0)], [0.09, Vector3(-0.24, 0, 0)], [0.24, Vector3(-0.14, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.08, 0, 0)], [0.09, Vector3(-0.16, 0, 0)], [0.24, Vector3(-0.08, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.10, 0, 0)], [0.09, Vector3(0.24, 0, 0)], [0.24, Vector3(0.12, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.32, 0, 0.34)], [0.09, Vector3(0.62, 0, 0.42)], [0.24, Vector3(0.32, 0, 0.22)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.32, 0, -0.34)], [0.09, Vector3(0.62, 0, -0.42)], [0.24, Vector3(0.32, 0, -0.22)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.62, 0, 0)], [0.09, Vector3(0.88, 0, 0)], [0.24, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.62, 0, 0)], [0.09, Vector3(0.88, 0, 0)], [0.24, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.34, 0, 0.05)], [0.09, Vector3(0.66, 0, 0.07)], [0.24, Vector3(0.34, 0, 0.04)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.30, 0, -0.05)], [0.09, Vector3(0.62, 0, -0.07)], [0.24, Vector3(0.30, 0, -0.04)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.48, 0, 0)], [0.09, Vector3(-1.14, 0, 0)], [0.24, Vector3(-0.54, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.44, 0, 0)], [0.09, Vector3(-1.08, 0, 0)], [0.24, Vector3(-0.50, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(-0.14, 0, 0)], [0.09, Vector3(0.44, 0, 0)], [0.24, Vector3(0.18, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.14, 0, 0)], [0.09, Vector3(0.42, 0, 0)], [0.24, Vector3(0.18, 0, 0)]])
	return a

func _make_jump_recover_anim() -> Animation:
	# D. Pemulihan setelah mendarat: karakter berdiri tegak kembali secara alami (tanpa memutus paksa ke idle)
	var a := Animation.new()
	a.length = 0.24
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.84, 0)], [0.14, Vector3(0, 0.92, 0)], [0.24, Vector3(0, 0.94, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.12, 0, 0)], [0.24, Vector3(0, 0.02, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.07, 0, 0)], [0.24, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.10, 0, 0)], [0.24, Vector3(0, 0.03, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.24, 0, 0.20)], [0.24, Vector3(0.04, 0, 0.08)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.24, 0, -0.20)], [0.24, Vector3(0.04, 0, -0.08)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.45, 0, 0)], [0.24, Vector3(0.16, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.45, 0, 0)], [0.24, Vector3(0.16, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.28, 0, 0.04)], [0.24, Vector3(0, 0, 0.02)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.26, 0, -0.04)], [0.24, Vector3(0, 0, -0.02)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.46, 0, 0)], [0.24, Vector3(-0.03, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.42, 0, 0)], [0.24, Vector3(-0.03, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.16, 0, 0)], [0.24, Vector3(0.03, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(0.14, 0, 0)], [0.24, Vector3(0.03, 0, 0)]])
	return a

func _solve_crouch_leg_ik(hip_y: float, foot_fwd: float, foot_y: float, hip_rx: float) -> Vector2:
	# Exact 2-bone analytic IK for Thigh_X (tl) and Shin_X (sl), L1=0.41, L2=0.41, SOLE=0.05
	const L1 := 0.41
	const L2 := 0.41
	const SOLE := 0.05
	var d := maxf(0.20, (hip_y - SOLE) - foot_y)
	var dist := minf(0.80, sqrt(foot_fwd * foot_fwd + d * d))
	var cos_a := clampf((L1 * L1 + dist * dist - L2 * L2) / (2.0 * L1 * dist), -1.0, 1.0)
	var cos_b := clampf((L1 * L1 + L2 * L2 - dist * dist) / (2.0 * L1 * L2), -1.0, 1.0)
	var th_w := atan2(foot_fwd, d) + acos(cos_a)
	var sl := -(PI - acos(cos_b))
	var tl := th_w - hip_rx
	return Vector2(tl, sl)

func _make_crouch_idle_anim() -> Animation:
	# Deep low GTA V-style athletic stealth crouch idle with 2-bone analytic IK grounding:
	# Pelvis rides low at 0.59-0.61m (~33cm drop from standing), ~84-96 deg knee bend,
	# staggered stance (L flat ahead, R slightly back), level head tracking, arms hanging near knees.
	var a := Animation.new()
	var dur := 3.2
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR
	var hip_ys: Array[float] = [0.600, 0.614, 0.594, 0.608, 0.600]
	var hip_rxs: Array[float] = [-0.18, -0.16, -0.19, -0.17, -0.18]
	var ts: Array[float] = [0.0, 0.8, 1.6, 2.4, dur]
	var th_l_keys: Array = []
	var sh_l_keys: Array = []
	var ft_l_keys: Array = []
	var th_r_keys: Array = []
	var sh_r_keys: Array = []
	var ft_r_keys: Array = []
	for i in range(ts.size()):
		var t: float = ts[i]
		var hy: float = hip_ys[i]
		var hrx: float = hip_rxs[i]
		var ik_l := _solve_crouch_leg_ik(hy, 0.14, 0.0, hrx)
		var ik_r := _solve_crouch_leg_ik(hy, -0.16, 0.0, hrx)
		th_l_keys.append([t, Vector3(ik_l.x, -0.06, 0.13)])
		sh_l_keys.append([t, Vector3(ik_l.y, 0.0, 0.0)])
		ft_l_keys.append([t, Vector3(-(hrx + ik_l.x + ik_l.y), 0.07, 0.0)])
		th_r_keys.append([t, Vector3(ik_r.x, 0.08, -0.13)])
		sh_r_keys.append([t, Vector3(ik_r.y, 0.0, 0.0)])
		ft_r_keys.append([t, Vector3(-(hrx + ik_r.x + ik_r.y) - 0.10, -0.08, 0.0)])
	_add_pos_track(a, "Hips", [
		[0.0, Vector3(-0.012, hip_ys[0], 0.062)],
		[0.8, Vector3(-0.004, hip_ys[1], 0.056)],
		[1.6, Vector3(0.012, hip_ys[2], 0.066)],
		[2.4, Vector3(0.002, hip_ys[3], 0.058)],
		[dur, Vector3(-0.012, hip_ys[4], 0.062)],
	])
	_add_rot_track(a, "Hips", [
		[0.0, Vector3(hip_rxs[0], 0.10, 0.020)],
		[0.8, Vector3(hip_rxs[1], 0.07, 0.008)],
		[1.6, Vector3(hip_rxs[2], 0.04, -0.018)],
		[2.4, Vector3(hip_rxs[3], 0.09, -0.004)],
		[dur, Vector3(hip_rxs[4], 0.10, 0.020)],
	])
	_add_rot_track(a, "Spine", [
		[0.0, Vector3(-0.38, -0.05, -0.016)],
		[0.8, Vector3(-0.34, -0.02, -0.006)],
		[1.6, Vector3(-0.40, 0.01, 0.014)],
		[2.4, Vector3(-0.35, -0.03, 0.004)],
		[dur, Vector3(-0.38, -0.05, -0.016)],
	])
	_add_rot_track(a, "Chest", [
		[0.0, Vector3(-0.30, -0.04, -0.010)],
		[0.8, Vector3(-0.26, 0.00, 0.000)],
		[1.6, Vector3(-0.32, 0.03, 0.010)],
		[2.4, Vector3(-0.27, -0.02, 0.000)],
		[dur, Vector3(-0.30, -0.04, -0.010)],
	])
	_add_rot_track(a, "Head", [
		[0.0, Vector3(0.80, 0.05, -0.016)],
		[0.8, Vector3(0.72, -0.04, 0.008)],
		[1.6, Vector3(0.84, -0.08, 0.016)],
		[2.4, Vector3(0.74, 0.02, -0.008)],
		[dur, Vector3(0.80, 0.05, -0.016)],
	])
	_add_rot_track(a, "Thigh_L", th_l_keys)
	_add_rot_track(a, "Shin_L", sh_l_keys)
	_add_rot_track(a, "Foot_L", ft_l_keys)
	_add_rot_track(a, "Thigh_R", th_r_keys)
	_add_rot_track(a, "Shin_R", sh_r_keys)
	_add_rot_track(a, "Foot_R", ft_r_keys)
	_add_rot_track(a, "UpperArm_L", [
		[0.0, Vector3(0.96, 0.08, 0.22)],
		[0.8, Vector3(0.91, 0.06, 0.24)],
		[1.6, Vector3(1.01, 0.10, 0.20)],
		[2.4, Vector3(0.93, 0.07, 0.23)],
		[dur, Vector3(0.96, 0.08, 0.22)],
	])
	_add_rot_track(a, "UpperArm_R", [
		[0.0, Vector3(0.92, -0.08, -0.23)],
		[0.8, Vector3(0.87, -0.06, -0.25)],
		[1.6, Vector3(0.98, -0.10, -0.21)],
		[2.4, Vector3(0.89, -0.07, -0.24)],
		[dur, Vector3(0.92, -0.08, -0.23)],
	])
	_add_rot_track(a, "Forearm_L", [
		[0.0, Vector3(0.38, 0.10, 0.0)],
		[0.8, Vector3(0.44, 0.08, 0.0)],
		[1.6, Vector3(0.34, 0.12, 0.0)],
		[2.4, Vector3(0.42, 0.09, 0.0)],
		[dur, Vector3(0.38, 0.10, 0.0)],
	])
	_add_rot_track(a, "Forearm_R", [
		[0.0, Vector3(0.44, -0.12, 0.0)],
		[0.8, Vector3(0.50, -0.10, 0.0)],
		[1.6, Vector3(0.40, -0.14, 0.0)],
		[2.4, Vector3(0.47, -0.11, 0.0)],
		[dur, Vector3(0.44, -0.12, 0.0)],
	])
	return a

func _make_crouch_walk_anim() -> Animation:
	# Smooth 12-step GTA V stealth crouch-walk driven by exact 2-bone analytic IK:
	# Stance foot glides flat on ground (+0.32m -> -0.32m), swing foot lifts cleanly (+0.085m),
	# knee flexion stays anatomically natural (78.6..104.3 deg) with ZERO over-fold behind the pelvis.
	var a := Animation.new()
	var dur := 0.88
	var steps := 12
	var dt := dur / float(steps)
	a.length = dur
	a.loop_mode = Animation.LOOP_LINEAR

	var hip_pos_keys: Array = []
	var hip_rot_keys: Array = []
	var spine_keys: Array = []
	var chest_keys: Array = []
	var head_keys: Array = []
	var th_l_keys: Array = []
	var th_r_keys: Array = []
	var sh_l_keys: Array = []
	var sh_r_keys: Array = []
	var ft_l_keys: Array = []
	var ft_r_keys: Array = []
	var arm_l_keys: Array = []
	var arm_r_keys: Array = []
	var fore_l_keys: Array = []
	var fore_r_keys: Array = []

	for i in range(steps + 1):
		var t := float(i) * dt
		var ph := (float(i) / float(steps)) * TAU
		var s := sin(ph)
		var c := cos(ph)

		var hip_rx := -0.20 - cos(2.0 * ph) * 0.020
		var hip_y := 0.618 - cos(2.0 * ph) * 0.020
		var hip_z := 0.064 + cos(2.0 * ph) * 0.008

		# L foot target: stance during s >= 0 (+0.32 -> -0.32 flat), swing during s < 0
		var fwd_l := c * 0.32
		var lift_l := 0.085 * pow(maxf(0.0, -s), 0.85)
		var ik_l := _solve_crouch_leg_ik(hip_y, fwd_l, lift_l, hip_rx)

		# R foot target: exact opposite half-cycle (stance when s <= 0, swing when s > 0)
		var fwd_r := -c * 0.32
		var lift_r := 0.085 * pow(maxf(0.0, s), 0.85)
		var ik_r := _solve_crouch_leg_ik(hip_y, fwd_r, lift_r, hip_rx)

		# Heel-strike dorsiflex (+), flat mid-stance (0), rear toe push-off plantarflex (-)
		var push_l := pow(maxf(0.0, -c), 1.4)
		var push_r := pow(maxf(0.0, c), 1.4)
		var fw_l := 0.16 * maxf(0.0, c) - 0.24 * push_l
		var fw_r := 0.16 * maxf(0.0, -c) - 0.24 * push_r
		var fl := -(hip_rx + ik_l.x + ik_l.y) + fw_l
		var fr := -(hip_rx + ik_r.x + ik_r.y) + fw_r

		var torso_bob := cos(2.0 * ph) * 0.022
		hip_pos_keys.append([t, Vector3(s * 0.026, hip_y, hip_z)])
		hip_rot_keys.append([t, Vector3(hip_rx, -c * 0.130, s * 0.042)])
		spine_keys.append([t, Vector3(-0.38 + torso_bob, c * 0.110, -s * 0.032)])
		chest_keys.append([t, Vector3(-0.31 - torso_bob * 0.60, c * 0.140, -s * 0.024)])
		head_keys.append([t, Vector3(0.83 - torso_bob * 0.35, -c * 0.105, s * 0.018)])

		th_l_keys.append([t, Vector3(ik_l.x, -0.04, 0.125)])
		th_r_keys.append([t, Vector3(ik_r.x, 0.04, -0.125)])
		sh_l_keys.append([t, Vector3(ik_l.y, 0.0, 0.0)])
		sh_r_keys.append([t, Vector3(ik_r.y, 0.0, 0.0)])
		ft_l_keys.append([t, Vector3(fl, 0.06, 0.0)])
		ft_r_keys.append([t, Vector3(fr, -0.06, 0.0)])

		var arm_swing := 0.24
		var al := 0.98 - c * arm_swing + torso_bob * 0.5
		var ar := 0.98 + c * arm_swing + torso_bob * 0.5
		var el_l := 0.38 + 0.14 * sin(ph - 0.65)
		var el_r := 0.38 - 0.14 * sin(ph - 0.65)
		arm_l_keys.append([t, Vector3(al, 0.05 * maxf(0.0, -c), 0.23 + absf(s) * 0.025)])
		arm_r_keys.append([t, Vector3(ar, -0.05 * maxf(0.0, c), -0.23 - absf(s) * 0.025)])
		fore_l_keys.append([t, Vector3(el_l, 0.08, 0.0)])
		fore_r_keys.append([t, Vector3(el_r, -0.08, 0.0)])

	_add_pos_track(a, "Hips", hip_pos_keys)
	_add_rot_track(a, "Hips", hip_rot_keys)
	_add_rot_track(a, "Spine", spine_keys)
	_add_rot_track(a, "Chest", chest_keys)
	_add_rot_track(a, "Head", head_keys)
	_add_rot_track(a, "Thigh_L", th_l_keys)
	_add_rot_track(a, "Thigh_R", th_r_keys)
	_add_rot_track(a, "Shin_L", sh_l_keys)
	_add_rot_track(a, "Shin_R", sh_r_keys)
	_add_rot_track(a, "Foot_L", ft_l_keys)
	_add_rot_track(a, "Foot_R", ft_r_keys)
	_add_rot_track(a, "UpperArm_L", arm_l_keys)
	_add_rot_track(a, "UpperArm_R", arm_r_keys)
	_add_rot_track(a, "Forearm_L", fore_l_keys)
	_add_rot_track(a, "Forearm_R", fore_r_keys)
	return a

func _make_climb_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.72
	a.loop_mode = Animation.LOOP_LINEAR
	var q := 0.18
	var h := 0.36
	var q3 := 0.54
	_add_pos_track(a, "Hips", [[0.0, Vector3(0.018, 0.90, 0)], [q, Vector3(0, 0.935, 0)], [h, Vector3(-0.018, 0.90, 0)], [q3, Vector3(0, 0.935, 0)], [0.72, Vector3(0.018, 0.90, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.04, 0.08, 0.03)], [h, Vector3(-0.04, -0.08, -0.03)], [0.72, Vector3(-0.04, 0.08, 0.03)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.08, -0.06, -0.025)], [h, Vector3(-0.08, 0.06, 0.025)], [0.72, Vector3(-0.08, -0.06, -0.025)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.06, -0.06, 0)], [h, Vector3(-0.06, 0.06, 0)], [0.72, Vector3(-0.06, -0.06, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.14, 0, 0)], [0.72, Vector3(0.14, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(2.25, 0, 0.15)], [h, Vector3(1.30, 0, 0.15)], [0.72, Vector3(2.25, 0, 0.15)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(1.30, 0, -0.15)], [h, Vector3(2.25, 0, -0.15)], [0.72, Vector3(1.30, 0, -0.15)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.55, 0, 0)], [h, Vector3(0.95, 0, 0)], [0.72, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.95, 0, 0)], [h, Vector3(0.55, 0, 0)], [0.72, Vector3(0.95, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.25, 0, 0.03)], [h, Vector3(0.95, 0, 0.04)], [0.72, Vector3(0.25, 0, 0.03)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.95, 0, -0.04)], [h, Vector3(0.25, 0, -0.03)], [0.72, Vector3(0.95, 0, -0.04)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.4, 0, 0)], [h, Vector3(-1.1, 0, 0)], [0.72, Vector3(-0.4, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-1.1, 0, 0)], [h, Vector3(-0.4, 0, 0)], [0.72, Vector3(-1.1, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.16, 0, 0)], [h, Vector3(0.08, 0, 0)], [0.72, Vector3(0.16, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(0.08, 0, 0)], [h, Vector3(0.16, 0, 0)], [0.72, Vector3(0.08, 0, 0)]])
	return a

func _make_sit_anim() -> Animation:
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.45, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0.05, 0, 0)], [1.0, Vector3(0.08, 0, 0)], [2.0, Vector3(0.05, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0.04, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.0, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(1.48, 0, 0.06)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(1.48, 0, -0.06)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-1.48, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-1.48, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.24, 0, 0.12)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.24, 0, -0.12)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.65, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.65, 0, 0)]])
	return a

func _make_ride_moto_anim() -> Animation:
	var a := Animation.new()
	a.length = 1.6
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.42, 0)], [0.8, Vector3(0, 0.435, 0)], [1.6, Vector3(0, 0.42, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.14, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.18, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.85, 0.14, 0.18)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.85, -0.14, -0.18)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.45, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.45, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(1.12, 0, 0.34)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(1.12, 0, -0.34)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-1.38, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-1.38, 0, 0)]])
	return a

func _make_drive_car_anim() -> Animation:
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	# Pinggul dinaikkan & lutut ditekuk masuk agar kaki tidak menembus lantai mobil sport/sedan
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.30, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0.10, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0.08, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(-0.12, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.75, 0.18, 0.14)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.75, -0.18, -0.14)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(1.56, 0, 0.08)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(1.56, 0, -0.08)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.82, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.82, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(0.28, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(0.28, 0, 0)]])
	return a

func _make_enter_car_reach_anim() -> Animation:
	# Tahap 1: Tangan kanan menjangkau gagang pintu mobil lalu menarik pintu hingga terbuka
	var a := Animation.new()
	a.length = 0.56
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.94, 0)], [0.22, Vector3(0, 0.91, -0.02)], [0.56, Vector3(0, 0.90, 0.02)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0, 0, 0)], [0.24, Vector3(-0.04, 0.14, 0)], [0.56, Vector3(0.02, -0.10, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0, 0, 0)], [0.24, Vector3(-0.14, 0.16, 0)], [0.56, Vector3(0.08, -0.12, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0, 0, 0)], [0.24, Vector3(-0.10, 0.22, 0)], [0.56, Vector3(0.06, -0.16, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0, 0, 0)], [0.24, Vector3(0.06, -0.12, 0)], [0.56, Vector3(-0.02, 0.08, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.08, 0, -0.10)], [0.22, Vector3(1.24, -0.14, -0.18)], [0.36, Vector3(1.16, -0.22, -0.24)], [0.56, Vector3(0.58, -0.34, -0.38)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.18, 0, 0)], [0.22, Vector3(0.28, 0, 0)], [0.42, Vector3(0.88, 0, 0)], [0.56, Vector3(0.68, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.04, 0, 0.08)], [0.24, Vector3(0.22, 0.10, 0.18)], [0.56, Vector3(0.52, 0.16, 0.22)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.16, 0, 0)], [0.24, Vector3(0.45, 0, 0)], [0.56, Vector3(0.58, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.04, 0, 0.03)], [0.24, Vector3(0.24, 0, 0.04)], [0.56, Vector3(0.18, 0, 0.05)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0, 0, -0.03)], [0.24, Vector3(-0.14, 0, -0.04)], [0.56, Vector3(0.22, 0, -0.06)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.04, 0, 0)], [0.24, Vector3(-0.28, 0, 0)], [0.56, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.04, 0, 0)], [0.24, Vector3(-0.12, 0, 0)], [0.56, Vector3(-0.26, 0, 0)]])
	return a

func _make_enter_car_step_anim() -> Animation:
	# Tahap 2: Menundukkan kepala/tubuh, melangkahkan kaki masuk kabin, lalu duduk ke posisi mengemudi
	var a := Animation.new()
	a.length = 0.64
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [0.26, Vector3(0, 0.62, 0.02)], [0.48, Vector3(0, 0.36, 0)], [0.64, Vector3(0, 0.30, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.05, 0.12, 0)], [0.30, Vector3(-0.08, -0.18, 0)], [0.64, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.18, 0.10, 0)], [0.26, Vector3(-0.36, -0.14, 0.06)], [0.50, Vector3(-0.10, 0, 0)], [0.64, Vector3(0.10, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.14, 0.08, 0)], [0.26, Vector3(-0.28, -0.12, 0)], [0.64, Vector3(0.08, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.16, 0, 0)], [0.26, Vector3(0.24, 0.10, 0)], [0.64, Vector3(-0.12, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.55, 0.12, 0.22)], [0.30, Vector3(0.92, 0.24, 0.28)], [0.64, Vector3(0.75, 0.18, 0.14)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.74, -0.16, -0.24)], [0.30, Vector3(1.02, -0.20, -0.16)], [0.64, Vector3(0.75, -0.18, -0.14)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.62, 0, 0)], [0.30, Vector3(0.84, 0, 0)], [0.64, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.55, 0, 0)], [0.30, Vector3(0.74, 0, 0)], [0.64, Vector3(0.55, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.32, 0, -0.08)], [0.26, Vector3(1.22, -0.16, -0.14)], [0.50, Vector3(1.48, 0, -0.08)], [0.64, Vector3(1.56, 0, -0.08)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.36, 0, 0)], [0.26, Vector3(-1.14, 0, 0)], [0.64, Vector3(-0.82, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.18, 0, 0.06)], [0.34, Vector3(0.74, 0.12, 0.12)], [0.54, Vector3(1.40, 0, 0.08)], [0.64, Vector3(1.56, 0, 0.08)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.24, 0, 0)], [0.34, Vector3(-0.96, 0, 0)], [0.64, Vector3(-0.82, 0, 0)]])
	return a

func _make_exit_car_step_anim() -> Animation:
	# Keluar Mobil: Membuka pintu dari dalam, mengayunkan kaki keluar kabin, berdiri tegak, & menutup pintu
	var a := Animation.new()
	a.length = 0.88
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.30, 0)], [0.24, Vector3(0, 0.38, 0)], [0.56, Vector3(0, 0.68, 0)], [0.76, Vector3(0, 0.90, 0)], [0.88, Vector3(0, 0.94, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0, 0, 0)], [0.24, Vector3(-0.04, 0.26, 0)], [0.58, Vector3(-0.06, 0.12, 0)], [0.88, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0.10, 0, 0)], [0.26, Vector3(-0.22, 0.22, 0)], [0.56, Vector3(-0.28, 0.08, 0)], [0.88, Vector3(0, 0.02, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0.08, 0, 0)], [0.26, Vector3(-0.18, 0.18, 0)], [0.60, Vector3(-0.16, -0.10, 0)], [0.88, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(-0.12, 0, 0)], [0.26, Vector3(0.18, 0.14, 0)], [0.88, Vector3(0, 0.03, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.75, 0.18, 0.14)], [0.18, Vector3(0.95, 0.44, 0.36)], [0.58, Vector3(0.55, 0.24, 0.22)], [0.76, Vector3(0.84, -0.14, 0.18)], [0.88, Vector3(0.06, 0, 0.09)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.55, 0, 0)], [0.18, Vector3(0.32, 0, 0)], [0.76, Vector3(0.42, 0, 0)], [0.88, Vector3(0.18, 0, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.75, -0.18, -0.14)], [0.35, Vector3(0.38, 0, -0.18)], [0.88, Vector3(0.04, 0, -0.08)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.55, 0, 0)], [0.88, Vector3(0.16, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(1.56, 0, 0.08)], [0.28, Vector3(0.92, 0.22, 0.18)], [0.56, Vector3(0.36, 0, 0.06)], [0.88, Vector3(0, 0, 0.02)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.82, 0, 0)], [0.32, Vector3(-0.62, 0, 0)], [0.60, Vector3(-0.28, 0, 0)], [0.88, Vector3(-0.03, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(1.56, 0, -0.08)], [0.38, Vector3(0.86, 0, -0.10)], [0.64, Vector3(0.28, 0, -0.04)], [0.88, Vector3(0, 0, -0.02)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.82, 0, 0)], [0.42, Vector3(-0.56, 0, 0)], [0.88, Vector3(-0.03, 0, 0)]])
	return a

func _make_mount_moto_anim() -> Animation:
	# Mengayunkan kaki kanan melintasi jok motor & meraih setang
	var a := Animation.new()
	a.length = 0.56
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.92, 0)], [0.24, Vector3(0, 0.78, 0)], [0.56, Vector3(0, 0.42, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.10, 0, 0)], [0.28, Vector3(-0.24, -0.10, 0)], [0.56, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.06, 0, 0)], [0.56, Vector3(-0.14, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.45, 0.10, 0.18)], [0.56, Vector3(0.85, 0.14, 0.18)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.45, -0.10, -0.18)], [0.56, Vector3(0.85, -0.14, -0.18)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.42, 0, 0)], [0.56, Vector3(0.45, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.42, 0, 0)], [0.56, Vector3(0.45, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.24, 0, 0.12)], [0.56, Vector3(1.12, 0, 0.34)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.34, 0, 0)], [0.56, Vector3(-1.38, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.22, 0, -0.14)], [0.24, Vector3(1.24, -0.22, -0.78)], [0.56, Vector3(1.12, 0, -0.34)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.32, 0, 0)], [0.24, Vector3(-1.12, 0, 0)], [0.56, Vector3(-1.38, 0, 0)]])
	return a

func _make_dismount_moto_anim() -> Animation:
	# Turun dari motor: mengayunkan kaki kanan turun ke kiri & berdiri tegak
	var a := Animation.new()
	a.length = 0.54
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.42, 0)], [0.26, Vector3(0, 0.78, 0)], [0.54, Vector3(0, 0.94, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.22, 0, 0)], [0.26, Vector3(-0.18, 0.10, 0)], [0.54, Vector3(0, 0.02, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.14, 0, 0)], [0.54, Vector3(0, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.85, 0.14, 0.18)], [0.54, Vector3(0.04, 0, 0.08)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.85, -0.14, -0.18)], [0.54, Vector3(0.04, 0, -0.08)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.45, 0, 0)], [0.54, Vector3(0.16, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.45, 0, 0)], [0.54, Vector3(0.16, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(1.12, 0, 0.34)], [0.54, Vector3(0, 0, 0.02)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-1.38, 0, 0)], [0.54, Vector3(-0.03, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(1.12, 0, -0.34)], [0.24, Vector3(1.22, -0.20, -0.76)], [0.54, Vector3(0, 0, -0.02)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-1.38, 0, 0)], [0.24, Vector3(-1.06, 0, 0)], [0.54, Vector3(-0.03, 0, 0)]])
	return a

func _make_swim_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.85
	a.loop_mode = Animation.LOOP_LINEAR
	var h := 0.425
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.90, 0)], [h, Vector3(0, 0.92, 0)], [0.85, Vector3(0, 0.90, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.30, 0, 0.10)], [h, Vector3(-0.30, 0, -0.10)], [0.85, Vector3(-0.30, 0, 0.10)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.62, 0.08, -0.06)], [h, Vector3(-0.62, -0.08, 0.06)], [0.85, Vector3(-0.62, 0.08, -0.06)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.42, 0.10, 0)], [h, Vector3(-0.42, -0.10, 0)], [0.85, Vector3(-0.42, 0.10, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.76, 0, 0)], [h, Vector3(0.84, 0, 0)], [0.85, Vector3(0.76, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(2.3, 0, 0.35)], [h, Vector3(0.5, 0, 0.35)], [0.85, Vector3(2.3, 0, 0.35)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.5, 0, -0.35)], [h, Vector3(2.3, 0, -0.35)], [0.85, Vector3(0.5, 0, -0.35)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.25, 0, 0)], [h, Vector3(0.72, 0, 0)], [0.85, Vector3(0.25, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.72, 0, 0)], [h, Vector3(0.25, 0, 0)], [0.85, Vector3(0.72, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.35, 0, 0)], [h, Vector3(-0.35, 0, 0)], [0.85, Vector3(0.35, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.35, 0, 0)], [h, Vector3(0.35, 0, 0)], [0.85, Vector3(-0.35, 0, 0)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.22, 0, 0)], [h, Vector3(-0.44, 0, 0)], [0.85, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.44, 0, 0)], [h, Vector3(-0.22, 0, 0)], [0.85, Vector3(-0.44, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(-0.46, 0, 0)], [0.85, Vector3(-0.46, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.46, 0, 0)], [0.85, Vector3(-0.46, 0, 0)]])
	return a

func _make_tread_water_anim() -> Animation:
	var a := Animation.new()
	a.length = 1.2
	a.loop_mode = Animation.LOOP_LINEAR
	var h := 0.6
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [h, Vector3(0, 0.94, 0)], [1.2, Vector3(0, 0.88, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(-0.04, 0.04, 0.02)], [h, Vector3(-0.04, -0.04, -0.02)], [1.2, Vector3(-0.04, 0.04, 0.02)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.08, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.06, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.08, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.35, 0, 0.65)], [h, Vector3(0.35, 0, 0.25)], [1.2, Vector3(0.35, 0, 0.65)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.35, 0, -0.65)], [h, Vector3(0.35, 0, -0.25)], [1.2, Vector3(0.35, 0, -0.65)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.45, 0, 0)], [h, Vector3(0.62, 0, 0)], [1.2, Vector3(0.45, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.62, 0, 0)], [h, Vector3(0.45, 0, 0)], [1.2, Vector3(0.62, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.4, 0, 0)], [h, Vector3(-0.15, 0, 0)], [1.2, Vector3(0.4, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.15, 0, 0)], [h, Vector3(0.4, 0, 0)], [1.2, Vector3(-0.15, 0, 0)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.45, 0, 0)], [h, Vector3(-0.62, 0, 0)], [1.2, Vector3(-0.45, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.62, 0, 0)], [h, Vector3(-0.45, 0, 0)], [1.2, Vector3(-0.62, 0, 0)]])
	_add_rot_track(a, "Foot_L", [[0.0, Vector3(-0.24, 0, 0)], [h, Vector3(-0.12, 0, 0)], [1.2, Vector3(-0.24, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(-0.12, 0, 0)], [h, Vector3(-0.24, 0, 0)], [1.2, Vector3(-0.12, 0, 0)]])
	return a

func _build_hand_pistol_mesh() -> void:
	if skeleton == null:
		return
	var attach := BoneAttachment3D.new()
	attach.name = "PistolBoneAttach"
	attach.bone_name = "Hand_R"
	skeleton.add_child(attach)

	_pistol_root = Node3D.new()
	_pistol_root.name = "Pistol9mmMesh"
	# Orient forward along arm when arm points along -Z (UpperArm_R.x ~= 1.48)
	_pistol_root.position = Vector3(0.0, -0.055, -0.015)
	_pistol_root.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_pistol_root.visible = false
	attach.add_child(_pistol_root)

	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.11, 0.12, 0.14)
	metal.metallic = 0.85
	metal.roughness = 0.30

	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.16, 0.13, 0.10)
	grip_mat.roughness = 0.72

	var slide := MeshInstance3D.new()
	var s_box := BoxMesh.new()
	s_box.size = Vector3(0.036, 0.044, 0.21)
	slide.mesh = s_box
	slide.material_override = metal
	slide.position = Vector3(0.0, 0.042, -0.06)
	_pistol_root.add_child(slide)

	var frame := MeshInstance3D.new()
	var f_box := BoxMesh.new()
	f_box.size = Vector3(0.032, 0.026, 0.17)
	frame.mesh = f_box
	frame.material_override = metal
	frame.position = Vector3(0.0, 0.016, -0.04)
	_pistol_root.add_child(frame)

	var grip := MeshInstance3D.new()
	var g_box := BoxMesh.new()
	g_box.size = Vector3(0.030, 0.11, 0.044)
	grip.mesh = g_box
	grip.material_override = grip_mat
	grip.position = Vector3(0.0, -0.038, 0.015)
	grip.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
	_pistol_root.add_child(grip)

	_muzzle_marker = Node3D.new()
	_muzzle_marker.name = "MuzzlePoint"
	_muzzle_marker.position = Vector3(0.0, 0.042, -0.185)
	_pistol_root.add_child(_muzzle_marker)

	_muzzle_flash_mesh = MeshInstance3D.new()
	var fl_sph := SphereMesh.new()
	fl_sph.radius = 0.065
	fl_sph.height = 0.14
	fl_sph.radial_segments = 8
	fl_sph.rings = 4
	_muzzle_flash_mesh.mesh = fl_sph
	var fl_mat := StandardMaterial3D.new()
	fl_mat.albedo_color = Color(1.0, 0.85, 0.35)
	fl_mat.emission_enabled = true
	fl_mat.emission = Color(1.0, 0.65, 0.18)
	fl_mat.emission_energy_multiplier = 4.5
	fl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_flash_mesh.material_override = fl_mat
	_muzzle_flash_mesh.visible = false
	_muzzle_marker.add_child(_muzzle_flash_mesh)

func set_weapon_visible(weapon_id: String) -> void:
	if _pistol_root != null:
		_pistol_root.visible = (weapon_id == "pistol_9mm")

func flash_muzzle() -> void:
	if _muzzle_flash_mesh != null:
		_muzzle_flash_mesh.visible = true
		_muzzle_flash_timer = 0.075

func get_muzzle_world_pos() -> Vector3:
	if _muzzle_marker != null and is_instance_valid(_muzzle_marker):
		return _muzzle_marker.global_position
	return global_position + Vector3(0.0, 1.38, 0.0)

func _make_punch_jab_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.34
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.93, 0)], [0.12, Vector3(0, 0.90, -0.05)], [0.34, Vector3(0, 0.93, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0, 0, 0)], [0.12, Vector3(-0.04, -0.20, 0)], [0.34, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.06, 0.08, 0)], [0.12, Vector3(-0.14, -0.34, 0)], [0.34, Vector3(-0.04, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.05, 0.12, 0)], [0.12, Vector3(-0.10, -0.44, 0)], [0.34, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.05, -0.08, 0)], [0.12, Vector3(0.10, 0.34, 0)], [0.34, Vector3(0, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.95, 0, 0.24)], [0.12, Vector3(1.56, 0.10, 0.06)], [0.22, Vector3(1.42, 0.08, 0.10)], [0.34, Vector3(0.88, 0, 0.22)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(1.42, 0, 0)], [0.12, Vector3(0.06, 0, 0)], [0.22, Vector3(0.32, 0, 0)], [0.34, Vector3(1.32, 0, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.92, 0, -0.24)], [0.12, Vector3(0.82, -0.10, -0.28)], [0.34, Vector3(0.88, 0, -0.22)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(1.48, 0, 0)], [0.12, Vector3(1.56, 0, 0)], [0.34, Vector3(1.38, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.24, 0, 0.08)], [0.12, Vector3(0.34, 0, 0.10)], [0.34, Vector3(0.14, 0, 0.05)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.22, 0, -0.08)], [0.12, Vector3(-0.32, 0, -0.10)], [0.34, Vector3(-0.12, 0, -0.05)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.28, 0, 0)], [0.12, Vector3(-0.36, 0, 0)], [0.34, Vector3(-0.16, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.18, 0, 0)], [0.12, Vector3(-0.20, 0, 0)], [0.34, Vector3(-0.12, 0, 0)]])
	return a

func _make_punch_cross_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.38
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.92, 0)], [0.15, Vector3(0, 0.89, -0.08)], [0.38, Vector3(0, 0.93, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0, -0.18, 0)], [0.15, Vector3(-0.08, 0.30, 0)], [0.38, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.05, -0.24, 0)], [0.15, Vector3(-0.20, 0.42, 0)], [0.38, Vector3(-0.04, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.04, -0.28, 0)], [0.15, Vector3(-0.14, 0.52, 0)], [0.38, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.04, 0.24, 0)], [0.15, Vector3(0.16, -0.46, 0)], [0.38, Vector3(0, 0, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.65, -0.20, -0.34)], [0.15, Vector3(1.64, -0.08, -0.05)], [0.26, Vector3(1.48, -0.06, -0.08)], [0.38, Vector3(0.86, 0, -0.22)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(1.52, 0, 0)], [0.15, Vector3(0.04, 0, 0)], [0.26, Vector3(0.38, 0, 0)], [0.38, Vector3(1.32, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(1.05, 0, 0.22)], [0.15, Vector3(0.68, 0.16, 0.34)], [0.38, Vector3(0.88, 0, 0.22)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(1.36, 0, 0)], [0.15, Vector3(1.62, 0, 0)], [0.38, Vector3(1.32, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.28, 0, 0.08)], [0.15, Vector3(0.42, 0, 0.10)], [0.38, Vector3(0.14, 0, 0.05)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.26, 0, -0.08)], [0.15, Vector3(-0.40, 0, -0.10)], [0.38, Vector3(-0.12, 0, -0.05)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.30, 0, 0)], [0.15, Vector3(-0.44, 0, 0)], [0.38, Vector3(-0.16, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.22, 0, 0)], [0.15, Vector3(-0.24, 0, 0)], [0.38, Vector3(-0.12, 0, 0)]])
	return a

func _make_punch_hook_anim() -> Animation:
	# Haymaker hook besar untuk menjatuhkan (knockdown) lawan!
	var a := Animation.new()
	a.length = 0.44
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.90, 0.02)], [0.14, Vector3(0, 0.85, 0.05)], [0.24, Vector3(0, 0.88, -0.12)], [0.44, Vector3(0, 0.93, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0, 0.25, 0)], [0.14, Vector3(-0.08, 0.48, 0)], [0.24, Vector3(-0.12, -0.58, 0)], [0.44, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.06, 0.22, 0)], [0.14, Vector3(-0.16, 0.42, -0.10)], [0.24, Vector3(-0.24, -0.62, 0.14)], [0.44, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.04, 0.28, 0)], [0.14, Vector3(-0.12, 0.46, -0.08)], [0.24, Vector3(-0.18, -0.68, 0.12)], [0.44, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.06, -0.22, 0)], [0.24, Vector3(0.20, 0.56, 0)], [0.44, Vector3(0, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.75, 0.20, 0.55)], [0.14, Vector3(0.55, 0.45, 1.18)], [0.24, Vector3(1.52, -0.58, 0.34)], [0.34, Vector3(1.38, -0.35, 0.24)], [0.44, Vector3(0.86, 0, 0.22)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(1.20, 0, 0)], [0.14, Vector3(1.38, 0, 0)], [0.24, Vector3(1.12, 0, 0)], [0.44, Vector3(1.32, 0, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.88, 0, -0.22)], [0.24, Vector3(0.45, 0, -0.45)], [0.44, Vector3(0.86, 0, -0.22)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(1.42, 0, 0)], [0.24, Vector3(1.58, 0, 0)], [0.44, Vector3(1.32, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.26, 0, 0.10)], [0.24, Vector3(0.52, 0, 0.14)], [0.44, Vector3(0.14, 0, 0.05)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.24, 0, -0.10)], [0.24, Vector3(-0.46, 0, -0.12)], [0.44, Vector3(-0.12, 0, -0.05)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.34, 0, 0)], [0.24, Vector3(-0.56, 0, 0)], [0.44, Vector3(-0.16, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.26, 0, 0)], [0.24, Vector3(-0.28, 0, 0)], [0.44, Vector3(-0.12, 0, 0)]])
	return a

func _make_stomp_anim() -> Animation:
	# Angkat lutut kanan tinggi lalu injak kuat ke bawah ke lawan yang terjatuh
	var a := Animation.new()
	a.length = 0.46
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.93, 0)], [0.18, Vector3(0, 0.96, 0.02)], [0.28, Vector3(0, 0.80, -0.06)], [0.46, Vector3(0, 0.93, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(-0.08, 0, 0)], [0.28, Vector3(-0.36, 0, 0)], [0.46, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0, 0, 0)], [0.28, Vector3(-0.24, 0, 0)], [0.46, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0, 0, 0)], [0.28, Vector3(0.18, 0, 0)], [0.46, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.05, 0, -0.04)], [0.18, Vector3(1.38, 0, -0.08)], [0.28, Vector3(0.62, 0, -0.06)], [0.46, Vector3(0, 0, -0.03)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.08, 0, 0)], [0.18, Vector3(-1.46, 0, 0)], [0.28, Vector3(-0.14, 0, 0)], [0.46, Vector3(-0.06, 0, 0)]])
	_add_rot_track(a, "Foot_R", [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(-0.32, 0, 0)], [0.28, Vector3(0.18, 0, 0)], [0.46, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.04, 0, 0.04)], [0.18, Vector3(-0.12, 0, 0.06)], [0.28, Vector3(0.16, 0, 0.08)], [0.46, Vector3(0, 0, 0.03)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.08, 0, 0)], [0.28, Vector3(-0.32, 0, 0)], [0.46, Vector3(-0.06, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.25, 0, 0.18)], [0.18, Vector3(0.42, 0, 0.45)], [0.28, Vector3(0.15, 0, 0.32)], [0.46, Vector3(0.10, 0, 0.12)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.25, 0, -0.18)], [0.18, Vector3(0.42, 0, -0.45)], [0.28, Vector3(0.15, 0, -0.32)], [0.46, Vector3(0.10, 0, -0.12)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.65, 0, 0)], [0.46, Vector3(0.25, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.65, 0, 0)], [0.46, Vector3(0.25, 0, 0)]])
	return a

func _make_knockdown_anim() -> Animation:
	# Terjatuh terlentang ke tanah hingga posisi terbaring rata
	var a := Animation.new()
	a.length = 0.65
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.93, 0)], [0.22, Vector3(0, 0.68, 0.12)], [0.48, Vector3(0, 0.18, 0.28)], [0.65, Vector3(0, 0.14, 0.30)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(0.48, 0.12, 0.06)], [0.48, Vector3(1.48, 0.08, 0.08)], [0.65, Vector3(1.52, 0.04, 0.05)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(0.24, 0, 0)], [0.65, Vector3(0.06, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0, 0, 0)], [0.65, Vector3(0.04, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(-0.32, 0.18, 0)], [0.65, Vector3(-0.18, 0.22, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.15, 0, 0.15)], [0.28, Vector3(0.95, 0, 0.65)], [0.65, Vector3(0.12, 0, 0.72)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.15, 0, -0.15)], [0.28, Vector3(0.85, 0, -0.78)], [0.65, Vector3(0.18, 0, -0.82)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.25, 0, 0)], [0.65, Vector3(0.32, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.25, 0, 0)], [0.65, Vector3(0.45, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.04, 0, 0.04)], [0.65, Vector3(0.18, 0, 0.12)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.04, 0, -0.04)], [0.65, Vector3(0.32, 0, -0.16)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.08, 0, 0)], [0.65, Vector3(-0.28, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.08, 0, 0)], [0.65, Vector3(-0.52, 0, 0)]])
	return a

func _make_getup_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.60
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.14, 0.30)], [0.30, Vector3(0, 0.48, 0.12)], [0.60, Vector3(0, 0.93, 0)]])
	_add_rot_track(a, "Hips", [[0.0, Vector3(1.52, 0.04, 0.05)], [0.30, Vector3(0.42, 0, 0)], [0.60, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(0.06, 0, 0)], [0.30, Vector3(-0.32, 0, 0)], [0.60, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(0.04, 0, 0)], [0.60, Vector3(0, 0, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(-0.18, 0.22, 0)], [0.60, Vector3(0, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(0.12, 0, 0.72)], [0.30, Vector3(0.92, 0, 0.25)], [0.60, Vector3(0.05, 0, 0.10)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(0.18, 0, -0.82)], [0.30, Vector3(0.92, 0, -0.25)], [0.60, Vector3(0.05, 0, -0.10)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.32, 0, 0)], [0.30, Vector3(0.64, 0, 0)], [0.60, Vector3(0.20, 0, 0)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.45, 0, 0)], [0.30, Vector3(0.64, 0, 0)], [0.60, Vector3(0.20, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.18, 0, 0.12)], [0.30, Vector3(0.75, 0, 0.10)], [0.60, Vector3(0.02, 0, 0.03)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(0.32, 0, -0.16)], [0.30, Vector3(0.75, 0, -0.10)], [0.60, Vector3(0.02, 0, -0.03)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.28, 0, 0)], [0.30, Vector3(-0.98, 0, 0)], [0.60, Vector3(-0.06, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.52, 0, 0)], [0.30, Vector3(-0.98, 0, 0)], [0.60, Vector3(-0.06, 0, 0)]])
	return a

func _make_pistol_idle_anim() -> Animation:
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.92, 0)], [1.0, Vector3(0, 0.93, 0)], [2.0, Vector3(0, 0.92, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.06, -0.14, 0)], [1.0, Vector3(-0.08, -0.12, 0)], [2.0, Vector3(-0.06, -0.14, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.04, -0.16, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.08, 0.24, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(1.50, -0.08, -0.08)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.06, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(1.42, 0.34, 0.24)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.38, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.18, 0, 0.08)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.18, 0, -0.08)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.16, 0, 0)]])
	return a

func _make_pistol_shoot_anim() -> Animation:
	var a := Animation.new()
	a.length = 0.22
	a.loop_mode = Animation.LOOP_NONE
	_add_pos_track(a, "Hips", [[0.0, Vector3(0, 0.92, 0)], [0.06, Vector3(0, 0.92, 0.03)], [0.22, Vector3(0, 0.92, 0)]])
	_add_rot_track(a, "Spine", [[0.0, Vector3(-0.06, -0.14, 0)], [0.06, Vector3(0.04, -0.16, 0)], [0.22, Vector3(-0.06, -0.14, 0)]])
	_add_rot_track(a, "Chest", [[0.0, Vector3(-0.04, -0.16, 0)], [0.06, Vector3(0.08, -0.16, 0)], [0.22, Vector3(-0.04, -0.16, 0)]])
	_add_rot_track(a, "Head", [[0.0, Vector3(0.08, 0.24, 0)], [0.06, Vector3(0.02, 0.24, 0)], [0.22, Vector3(0.08, 0.24, 0)]])
	_add_rot_track(a, "UpperArm_R", [[0.0, Vector3(1.50, -0.08, -0.08)], [0.05, Vector3(1.78, -0.08, -0.08)], [0.22, Vector3(1.50, -0.08, -0.08)]])
	_add_rot_track(a, "Forearm_R", [[0.0, Vector3(0.06, 0, 0)], [0.05, Vector3(0.24, 0, 0)], [0.22, Vector3(0.06, 0, 0)]])
	_add_rot_track(a, "UpperArm_L", [[0.0, Vector3(1.42, 0.34, 0.24)], [0.05, Vector3(1.64, 0.34, 0.24)], [0.22, Vector3(1.42, 0.34, 0.24)]])
	_add_rot_track(a, "Forearm_L", [[0.0, Vector3(0.38, 0, 0)], [0.05, Vector3(0.50, 0, 0)], [0.22, Vector3(0.38, 0, 0)]])
	_add_rot_track(a, "Thigh_L", [[0.0, Vector3(0.18, 0, 0.08)]])
	_add_rot_track(a, "Thigh_R", [[0.0, Vector3(-0.18, 0, -0.08)]])
	_add_rot_track(a, "Shin_L", [[0.0, Vector3(-0.22, 0, 0)]])
	_add_rot_track(a, "Shin_R", [[0.0, Vector3(-0.16, 0, 0)]])
	return a

