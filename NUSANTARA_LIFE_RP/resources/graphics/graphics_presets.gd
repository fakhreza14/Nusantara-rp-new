class_name GraphicsPresets
extends RefCounted

## Definisi preset grafis adaptif untuk GPU Android (Mali, Adreno, PowerVR).
## Dirancang agar perangkat kelas menengah mencapai 30-60 FPS tanpa mengorbankan detail visual utama.

enum Quality {
	LOW = 0,
	MEDIUM = 1,
	HIGH = 2,
	ULTRA = 3,
}

static func get_preset_data(quality: int) -> Dictionary:
	match quality:
		Quality.LOW:
			return {
				"name": "LOW",
				"label": "Rendah (Android Hemat / Target 30 FPS Lancar)",
				"render_scale": 0.56,
				"msaa_3d": Viewport.MSAA_DISABLED,
				"shadow_size": 512,
				"soft_shadows": false,
				"shadow_splits": DirectionalLight3D.SHADOW_ORTHOGONAL,
				"shadow_distance": 36.0,
				"far_clip": 420.0,
				"grass_distance": 28.0,
				"target_fps": 30,
				"glow_enabled": false,
				"npc_density": 0.22,
				"vehicle_density": 0.24,
				"water_quality": 0,
				"reflection_quality": 0,
			}
		Quality.MEDIUM:
			return {
				"name": "MEDIUM",
				"label": "Menengah (Android Standar — Target 30 FPS Stabil)",
				"render_scale": 0.70,
				"msaa_3d": Viewport.MSAA_DISABLED,
				"shadow_size": 1024,
				"soft_shadows": false,
				"shadow_splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
				"shadow_distance": 64.0,
				"far_clip": 720.0,
				"grass_distance": 48.0,
				"target_fps": 30,
				"glow_enabled": false,
				"npc_density": 0.42,
				"vehicle_density": 0.42,
				"water_quality": 1,
				"reflection_quality": 1,
			}
		Quality.HIGH:
			return {
				"name": "HIGH",
				"label": "Tinggi (Android Mid-Flagship — Bayangan Halus & MSAA 2x)",
				"render_scale": 0.90,
				"msaa_3d": Viewport.MSAA_2X,
				"shadow_size": 2048,
				"soft_shadows": true,
				"shadow_splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
				"shadow_distance": 125.0,
				"far_clip": 1250.0,
				"grass_distance": 96.0,
				"target_fps": 60,
				"glow_enabled": true,
				"npc_density": 0.75,
				"vehicle_density": 0.75,
				"water_quality": 2,
				"reflection_quality": 2,
			}
		Quality.ULTRA:
			return {
				"name": "ULTRA",
				"label": "Ultra (Flagship Gaming / Snapdragon 8 Gen)",
				"render_scale": 1.0,
				"msaa_3d": Viewport.MSAA_4X,
				"shadow_size": 4096,
				"soft_shadows": true,
				"shadow_splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
				"shadow_distance": 180.0,
				"far_clip": 1850.0,
				"grass_distance": 130.0,
				"target_fps": 60,
				"glow_enabled": true,
				"npc_density": 1.0,
				"vehicle_density": 1.0,
				"water_quality": 3,
				"reflection_quality": 3,
			}
		_:
			return get_preset_data(Quality.MEDIUM)
