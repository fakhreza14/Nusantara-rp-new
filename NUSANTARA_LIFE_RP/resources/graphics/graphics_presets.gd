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
				"screen_space_aa": Viewport.SCREEN_SPACE_AA_DISABLED,
				"shadow_size": 512,
				"soft_shadows": false,
				"soft_shadow_quality": RenderingServer.SHADOW_QUALITY_HARD,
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
				"label": "Menengah (Android Standar — FXAA & Bayangan Halus)",
				"render_scale": 0.78,
				"msaa_3d": Viewport.MSAA_DISABLED,
				"screen_space_aa": Viewport.SCREEN_SPACE_AA_FXAA,
				"shadow_size": 1024,
				"soft_shadows": true,
				"soft_shadow_quality": RenderingServer.SHADOW_QUALITY_SOFT_LOW,
				"shadow_splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
				"shadow_distance": 72.0,
				"far_clip": 780.0,
				"grass_distance": 54.0,
				"target_fps": 30,
				"glow_enabled": true,
				"npc_density": 0.42,
				"vehicle_density": 0.42,
				"water_quality": 1,
				"reflection_quality": 1,
			}
		Quality.HIGH:
			return {
				"name": "HIGH",
				"label": "Tinggi (Android Mid-Flagship — FXAA, MSAA 2x & Bayangan Halus)",
				"render_scale": 0.92,
				"msaa_3d": Viewport.MSAA_2X,
				"screen_space_aa": Viewport.SCREEN_SPACE_AA_FXAA,
				"shadow_size": 2048,
				"soft_shadows": true,
				"soft_shadow_quality": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
				"shadow_splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
				"shadow_distance": 132.0,
				"far_clip": 1320.0,
				"grass_distance": 102.0,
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
				"screen_space_aa": Viewport.SCREEN_SPACE_AA_FXAA,
				"shadow_size": 4096,
				"soft_shadows": true,
				"soft_shadow_quality": RenderingServer.SHADOW_QUALITY_SOFT_HIGH,
				"shadow_splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
				"shadow_distance": 190.0,
				"far_clip": 1950.0,
				"grass_distance": 135.0,
				"target_fps": 60,
				"glow_enabled": true,
				"npc_density": 1.0,
				"vehicle_density": 1.0,
				"water_quality": 3,
				"reflection_quality": 3,
			}
		_:
			return get_preset_data(Quality.MEDIUM)
