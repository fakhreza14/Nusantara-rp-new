class_name NusantaraCityLifeManager
extends Node

## Pengelola Lampu Lalu Lintas & Registri NPC Kota (Mode Bersih & Ringan Android):
## - Seluruh NPC jalanan & mobil lalu lintas AI dihapus sesuai permintaan demi performa
##   Android yang lancar. NPC Penjual Senjata di Kota Gurun tetap aktif terpisah.
## - Lampu lalu lintas 4-arah tetap bekerja ringan.
## - Registri target kombat (find_melee_target / apply_npc_hit / hit_npc_ray) tetap
##   disediakan agar sistem pukul/injak/tembak tidak error.

enum SignalPhase {
	NS_GREEN = 0,
	NS_YELLOW = 1,
	EW_GREEN = 2,
	EW_YELLOW = 3,
}

var _world: Node3D = null
var _player: PlayerController = null
var _env_ctrl: NusantaraEnvironmentController = null

var _traffic_lights: Array[Dictionary] = []
var _signal_phase: int = SignalPhase.NS_GREEN
var _signal_timer: float = 0.0
var _npcs: Array[Dictionary] = []

func setup(world_node: Node3D, player: PlayerController, env: NusantaraEnvironmentController) -> void:
	_world = world_node
	_player = player
	_env_ctrl = env
	_collect_traffic_lights()
	_apply_signal_visuals()

func _collect_traffic_lights() -> void:
	_traffic_lights.clear()
	if _world == null:
		return
	var infra := _world.get_node_or_null("WorldHighwaysAndTerrain")
	if infra == null:
		return
	var configs := [
		{"node": "TrafficLight_SE", "axis": "NS"},
		{"node": "TrafficLight_NW", "axis": "NS"},
		{"node": "TrafficLight_SW", "axis": "EW"},
		{"node": "TrafficLight_NE", "axis": "EW"},
	]
	for tl_cfg: Dictionary in configs:
		var holder := infra.find_child(str(tl_cfg["node"]), true, false)
		if holder == null:
			continue
		var bulbs: Array[MeshInstance3D] = []
		for i in range(3):
			var b := holder.find_child("Bulb_%d" % i, true, false) as MeshInstance3D
			if b != null:
				bulbs.append(b)
		if bulbs.size() == 3:
			_traffic_lights.append({"axis": str(tl_cfg["axis"]), "bulbs": bulbs})

func _process(delta: float) -> void:
	if _traffic_lights.is_empty():
		return
	_signal_timer += delta
	match _signal_phase:
		SignalPhase.NS_GREEN:
			if _signal_timer >= 9.0:
				_signal_timer = 0.0
				_signal_phase = SignalPhase.NS_YELLOW
				_apply_signal_visuals()
		SignalPhase.NS_YELLOW:
			if _signal_timer >= 2.2:
				_signal_timer = 0.0
				_signal_phase = SignalPhase.EW_GREEN
				_apply_signal_visuals()
		SignalPhase.EW_GREEN:
			if _signal_timer >= 9.0:
				_signal_timer = 0.0
				_signal_phase = SignalPhase.EW_YELLOW
				_apply_signal_visuals()
		SignalPhase.EW_YELLOW:
			if _signal_timer >= 2.2:
				_signal_timer = 0.0
				_signal_phase = SignalPhase.NS_GREEN
				_apply_signal_visuals()

func _apply_signal_visuals() -> void:
	for tl: Dictionary in _traffic_lights:
		var axis := str(tl["axis"])
		var bulbs: Array = tl["bulbs"]
		var active_idx := 0
		if axis == "NS":
			if _signal_phase == SignalPhase.NS_GREEN:
				active_idx = 2
			elif _signal_phase == SignalPhase.NS_YELLOW:
				active_idx = 1
		else:
			if _signal_phase == SignalPhase.EW_GREEN:
				active_idx = 2
			elif _signal_phase == SignalPhase.EW_YELLOW:
				active_idx = 1
		for i in range(bulbs.size()):
			var b: MeshInstance3D = bulbs[i]
			var mat := b.material_override as StandardMaterial3D
			if mat != null:
				mat.emission_energy_multiplier = 2.6 if i == active_idx else 0.12

func find_melee_target(origin: Vector3, fwd: Vector3, range_m: float = 2.6) -> Dictionary:
	var best: Dictionary = {}
	var best_d := range_m
	var flat_fwd := Vector2(fwd.x, fwd.z)
	if flat_fwd.length_squared() > 0.001:
		flat_fwd = flat_fwd.normalized()
	for n: Dictionary in _npcs:
		if not bool(n.get("active", false)):
			continue
		var root: Node3D = n["root"]
		var diff := Vector2(root.global_position.x - origin.x, root.global_position.z - origin.z)
		var d := diff.length()
		if d > best_d:
			continue
		if d > 0.7 and flat_fwd.length_squared() > 0.001:
			if diff.normalized().dot(flat_fwd) < -0.15:
				continue
		best_d = d
		best = n
	return best

func apply_npc_hit(npc_ref: Dictionary, dmg: float, knock_down: bool) -> String:
	if npc_ref.is_empty():
		return ""
	var prev_st := str(npc_ref.get("state", "alive"))
	var hp := maxf(0.0, float(npc_ref.get("hp", 100.0)) - dmg)
	npc_ref["hp"] = hp
	var anim: CharacterAnimator = npc_ref.get("anim") as CharacterAnimator
	if prev_st == "down":
		npc_ref["down_timer"] = maxf(float(npc_ref.get("down_timer", 2.0)), 3.2)
		if hp <= 0.0:
			npc_ref["state"] = "ko"
			npc_ref["down_timer"] = 8.0
			return "ko"
		return "stomp"
	if knock_down or hp <= 25.0:
		npc_ref["state"] = "ko" if hp <= 0.0 else "down"
		npc_ref["down_timer"] = 8.0 if hp <= 0.0 else 5.5
		if anim != null:
			anim.play_animation("knockdown")
		return "ko" if hp <= 0.0 else "knockdown"
	return "hit"

func hit_npc_ray(origin: Vector3, dir: Vector3, max_dist: float, dmg: float) -> Dictionary:
	var n_dir := dir.normalized()
	var best: Dictionary = {}
	var best_t := max_dist
	for n: Dictionary in _npcs:
		if not bool(n.get("active", false)):
			continue
		var root: Node3D = n["root"]
		var center := root.global_position + Vector3(0.0, 0.95, 0.0)
		var to_c := center - origin
		var t := to_c.dot(n_dir)
		if t < 0.2 or t > best_t:
			continue
		var closest := origin + n_dir * t
		if closest.distance_to(center) <= 0.72:
			best_t = t
			best = n
	if best.is_empty():
		return {}
	var outcome := apply_npc_hit(best, dmg, true)
	return {"npc": best, "dist": best_t, "outcome": outcome, "pos": (best["root"] as Node3D).global_position + Vector3(0.0, 1.1, 0.0)}
