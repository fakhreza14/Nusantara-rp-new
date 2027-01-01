shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.05, 0.42, 0.46, 0.80);
uniform vec4 mid_color : source_color = vec4(0.02, 0.24, 0.34, 0.91);
uniform vec4 deep_color : source_color = vec4(0.012, 0.08, 0.17, 0.97);
uniform vec4 sss_color : source_color = vec4(0.08, 0.56, 0.52, 1.0);
uniform vec3 sun_dir = vec3(0.45, 0.62, 0.64);
uniform vec3 sky_tint : source_color = vec3(0.54, 0.70, 0.84);
uniform float shoreline_z = 159.66;
uniform float wave_speed = 1.10;
uniform float wave_height = 0.22;
uniform float metallic_val = 0.38;
uniform float roughness_val = 0.055;
uniform int water_quality = 1;

varying float v_wave;
varying vec2 v_world_xz;
varying float v_shore_dist;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_xz = wp.xz;
	v_shore_dist = max(wp.z - shoreline_z, -4.0);

	// Redam ombak besar saat sangat dekat dengan pasir pantai, tambahkan riak pantai (shoaling)
	float deep_fade = clamp(v_shore_dist / 16.0, 0.15, 1.0);
	float t = TIME * wave_speed;

	// Gelombang arah silang (hemat trig di preset LOW)
	float p1 = wp.x * 0.075 + wp.z * 0.145 - t * 1.15;
	float h1 = sin(p1) * 0.56;
	float h2 = 0.0;
	float h3 = 0.0;
	float dx = cos(p1) * 0.075 * 0.56;
	float dz = cos(p1) * 0.145 * 0.56;
	if (water_quality >= 1) {
		float p2 = -wp.x * 0.13 + wp.z * 0.22 - t * 1.48;
		float p3 = wp.x * 0.26 - wp.z * 0.36 + t * 1.85;
		h2 = sin(p2) * 0.30;
		h3 = cos(p3) * 0.14;
		dx += -cos(p2) * 0.13 * 0.30 - sin(p3) * 0.26 * 0.14;
		dz += cos(p2) * 0.22 * 0.30 + sin(p3) * 0.36 * 0.14;
	}
	float surf_roll = (water_quality >= 1) ? sin(wp.z * 0.42 - t * 2.1 + sin(wp.x * 0.08) * 1.5) * (1.0 - smoothstep(0.0, 22.0, v_shore_dist)) * 0.28 : 0.0;

	v_wave = (h1 + h2 + h3 + surf_roll) * wave_height * deep_fade;
	VERTEX.y += v_wave;

	// Sedikit dorongan horizontal agar puncak ombak lebih tajam realistis
	if (water_quality >= 1) {
		VERTEX.z += cos(p1) * 0.12 * deep_fade;
	}

	float d_scale = wave_height * deep_fade;
	NORMAL = normalize(vec3(-dx * d_scale, 1.0, -dz * d_scale));
}

void fragment() {
	float t = TIME * wave_speed;
	float depth_t = clamp(v_shore_dist / 52.0, 0.0, 1.0);
	vec3 base_col = mix(shallow_color.rgb, mid_color.rgb, smoothstep(0.0, 0.35, depth_t));
	base_col = mix(base_col, deep_color.rgb, smoothstep(0.28, 1.0, depth_t));

	if (water_quality <= 0) {
		float f_b = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float f_b2 = f_b * f_b;
		float fresnel_low = f_b2 * f_b2;
		vec3 low_col = mix(base_col, sky_tint, fresnel_low * 0.55);
		float shore_band = 1.0 - smoothstep(0.0, 3.0, abs(v_shore_dist - 1.2));
		float foam_low = clamp(shore_band * 0.72 + smoothstep(0.14, 0.25, v_wave) * 0.35, 0.0, 0.90);
		low_col = mix(low_col, vec3(0.88, 0.92, 0.95), foam_low * 0.80);
		ALBEDO = low_col;
		METALLIC = 0.15;
		ROUGHNESS = mix(0.18, 0.50, foam_low);
		SPECULAR = 0.45;
		float shore_a_low = smoothstep(-0.8, 3.2, v_shore_dist);
		ALPHA = clamp(max(mix(shallow_color.a, deep_color.a, depth_t) * shore_a_low, foam_low * 0.85), 0.0, 0.98);
	} else {
		float r1 = noise2(v_world_xz * 0.72 + vec2(t * 0.32, -t * 0.44));
		float r2 = noise2(v_world_xz * 2.15 + vec2(-t * 0.48, t * 0.36));
		float r3 = (water_quality >= 2) ? noise2(v_world_xz * 4.8 + vec2(t * 0.6, t * 0.5)) : r2;

		vec3 micro_n = normalize(vec3((r1 - 0.5) * 0.36 + (r2 - 0.5) * 0.20, 1.0, (r2 - 0.5) * 0.34 + (r3 - 0.5) * 0.16));
		NORMAL = normalize(mix(NORMAL, micro_n, 0.52));

		// Subsurface scattering warna toska saat puncak ombak ditembus cahaya matahari
		vec3 sun_n = normalize(sun_dir);
		float crest_sss = smoothstep(0.04, 0.22, v_wave) * (0.45 + 0.55 * clamp(dot(sun_n, -VIEW), 0.0, 1.0));
		base_col = mix(base_col, sss_color.rgb, clamp(crest_sss * 0.42, 0.0, 0.55));

		// Pantulan Schlick Fresnel langit tropis
		float f_b = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float f_b2 = f_b * f_b;
		float fresnel = f_b2 * f_b2;
		vec3 water_col = mix(base_col, sky_tint, fresnel * 0.62);

		// Busa ombak pecah di garis pantai (swash zone) + buih puncak gelombang laut lepas
		float swash_wave = sin(v_world_xz.x * 0.065 + t * 1.25) * 1.15 + sin(v_world_xz.x * 0.19 - t * 0.85) * 0.45;
		float swash_band = 1.0 - smoothstep(0.0, 4.4, abs(v_shore_dist - (1.4 + swash_wave)));
		float surf_line = 1.0 - smoothstep(0.0, 2.2, v_shore_dist);
		float foam_cells = smoothstep(0.44, 0.76, r1 * 0.65 + r2 * 0.35);
		float shore_foam = clamp((swash_band * 0.85 + surf_line * 0.95) * (0.45 + 0.75 * foam_cells), 0.0, 1.0);
		float outer_breaker = (1.0 - smoothstep(0.0, 2.8, abs(v_shore_dist - (8.8 + swash_wave * 0.65)))) * foam_cells * 0.55;
		float crest_foam = smoothstep(0.13, 0.25, v_wave + (r1 - 0.5) * 0.09) * 0.42;
		float total_foam = clamp(max(shore_foam, outer_breaker) + crest_foam, 0.0, 0.96);

		water_col = mix(water_col, vec3(0.88, 0.92, 0.95), total_foam * 0.82);

		// Kilau specular matahari di atas riak air
		vec3 half_v = normalize(sun_n + VIEW);
		float spec_pow = mix(180.0, 24.0, total_foam);
		float sun_glint = pow(max(dot(NORMAL, half_v), 0.0), spec_pow);
		water_col += vec3(1.0, 0.94, 0.80) * sun_glint * (1.0 - total_foam * 0.7) * 0.85;

		ALBEDO = water_col;
		METALLIC = mix(metallic_val, 0.05, total_foam);
		ROUGHNESS = mix(roughness_val, 0.48, total_foam);
		SPECULAR = 0.88;

		// Air sangat jernih di tepi pasir (z ~ shoreline_z), semakin pekat ke laut dalam
		float shore_alpha = smoothstep(-0.8, 3.2, v_shore_dist);
		float base_alpha = mix(shallow_color.a, deep_color.a, depth_t);
		ALPHA = clamp(max(base_alpha * shore_alpha, total_foam * 0.88), 0.0, 0.98);
	}
}
