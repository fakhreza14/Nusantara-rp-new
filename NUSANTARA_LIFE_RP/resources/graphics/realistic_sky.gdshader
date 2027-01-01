shader_type sky;

// Langit Atmosfer Tropis Nusantara Realistis:
// - Gradien Rayleigh/Mie Siang-Sore-Senja-Malam
// - Awan Kumulus Berlapis + Rim Pencahayaan Matahari + Awan Badai
// - Bintang Malam, Bulan, & Kilatan Petir Badai Tropis

uniform vec3 day_top_color : source_color = vec3(0.09, 0.31, 0.66);
uniform vec3 day_horizon_color : source_color = vec3(0.60, 0.76, 0.89);
uniform vec3 sunset_horizon_color : source_color = vec3(0.96, 0.48, 0.20);
uniform vec3 twilight_top_color : source_color = vec3(0.14, 0.14, 0.30);
uniform vec3 night_top_color : source_color = vec3(0.032, 0.056, 0.13);
uniform vec3 night_horizon_color : source_color = vec3(0.11, 0.16, 0.28);
uniform float night_blend : hint_range(0.0, 1.0) = 0.0;
uniform float golden_blend : hint_range(0.0, 1.0) = 0.25;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.48;
uniform float overcast_blend : hint_range(0.0, 1.0) = 0.0;
uniform float storm_darkness : hint_range(0.0, 1.0) = 0.0;
uniform float lightning_flash : hint_range(0.0, 2.0) = 0.0;
uniform int sky_quality = 1;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm_q(vec2 p, int octaves) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		if (i >= octaves) {
			break;
		}
		v += amp * noise2(p);
		p *= 2.04;
		amp *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, -1.0, 1.0);
	float horizon_curve = pow(1.0 - clamp(abs(up), 0.0, 1.0), 3.3);

	vec3 top_day = mix(day_top_color, twilight_top_color, golden_blend * 0.55);
	vec3 top_col = mix(top_day, night_top_color, night_blend);
	vec3 hor_base = mix(day_horizon_color, sunset_horizon_color, golden_blend);
	vec3 hor_col = mix(hor_base, night_horizon_color, night_blend);

	vec3 overcast_col = mix(vec3(0.36, 0.42, 0.49), vec3(0.05, 0.07, 0.12), night_blend);
	overcast_col = mix(overcast_col, vec3(0.14, 0.17, 0.22), storm_darkness * (1.0 - night_blend));
	top_col = mix(top_col, overcast_col * 0.78, overcast_blend * 0.85);
	hor_col = mix(hor_col, overcast_col, overcast_blend * 0.88);

	vec3 col = mix(top_col, hor_col, horizon_curve);

	// Gradien bawah cakrawala agar pantulan logam & air terlihat natural
	if (up < 0.0) {
		vec3 ground_col = mix(vec3(0.14, 0.17, 0.15), vec3(0.02, 0.03, 0.05), night_blend);
		col = mix(hor_col, ground_col, clamp(-up * 4.5, 0.0, 1.0));
	}

	// Bintang Malam & Bulan Purnama Tropis
	if (night_blend > 0.12 && up > 0.03) {
		float clear_sky = clamp(1.0 - overcast_blend * 0.9, 0.0, 1.0);
		vec2 star_uv = dir.xz / (up + 0.35) * 48.0;
		float star_cell = hash21(floor(star_uv));
		float star_twinkle = 0.65 + 0.35 * sin(TIME * 2.2 + star_cell * 60.0);
		float star = smoothstep(0.992, 0.9985, star_cell) * star_twinkle * night_blend * clear_sky * smoothstep(0.03, 0.25, up);
		col += vec3(0.84, 0.90, 1.0) * star * 1.15;

		vec3 moon_dir = normalize(vec3(-0.42, 0.46, -0.78));
		float moon_dot = max(dot(dir, moon_dir), 0.0);
		float moon_disc = smoothstep(0.9988, 0.9993, moon_dot);
		float moon_halo = pow(moon_dot, 28.0) * 0.22;
		col += (vec3(0.88, 0.93, 1.0) * moon_disc * 1.3 + vec3(0.35, 0.48, 0.72) * moon_halo) * night_blend * clear_sky;
	}

	// Disk Matahari & Halo Atmosfer Mie
	if (LIGHT0_ENABLED) {
		vec3 sun_d = normalize(LIGHT0_DIRECTION);
		float sun_dot = max(dot(dir, sun_d), 0.0);
		float sun_halo = pow(sun_dot, 9.0) * 0.34 + pow(sun_dot, 64.0) * 0.56;
		float sun_disc = smoothstep(0.9986, 0.9994, sun_dot);
		vec3 sun_tint = mix(vec3(1.0, 0.92, 0.78), vec3(1.0, 0.54, 0.22), golden_blend);
		float mie_band = horizon_curve * pow(sun_dot, 3.0) * (0.20 + 0.34 * golden_blend);
		float sun_vis = (1.0 - night_blend) * (1.0 - overcast_blend * 0.82);
		col += (sun_tint * (sun_halo + mie_band) + vec3(1.55, 1.38, 1.12) * sun_disc) * sun_vis;
	}

	// Awan Kumulus Tropis Berlapis + Rim Pencahayaan & Kilat Petir
	if (up > 0.02) {
		int cloud_oct = (sky_quality <= 0) ? 2 : ((sky_quality == 1) ? 3 : 4);
		vec2 cloud_uv = dir.xz / (up + 0.16);
		float speed_m = mix(1.0, 2.2, storm_darkness);
		vec2 drift = vec2(TIME * 0.011 * speed_m, TIME * 0.005 * speed_m);
		float n1 = fbm_q(cloud_uv * 0.62 + drift, cloud_oct);
		float cov = clamp(cloud_coverage + overcast_blend * 0.28, 0.0, 0.95);
		float low_thresh = 1.0 - cov;
		float n2 = 0.5;
		if (sky_quality >= 1 && n1 * 0.72 + 0.28 > low_thresh) {
			n2 = fbm_q(cloud_uv * 1.48 - drift * 0.65, (sky_quality >= 2) ? 3 : 2);
		}
		float density = smoothstep(low_thresh, 0.86, n1 * 0.72 + n2 * 0.28);
		float fade_horizon = smoothstep(0.02, 0.20, up);

		vec3 cloud_lit = mix(vec3(0.96, 0.96, 0.95), vec3(1.0, 0.66, 0.40), golden_blend);
		cloud_lit = mix(cloud_lit, vec3(0.15, 0.19, 0.28), night_blend);
		cloud_lit = mix(cloud_lit, vec3(0.32, 0.36, 0.42), storm_darkness * 0.75);

		vec3 cloud_shadow = mix(vec3(0.52, 0.60, 0.68), vec3(0.05, 0.07, 0.13), night_blend);
		cloud_shadow = mix(cloud_shadow, vec3(0.14, 0.16, 0.21), storm_darkness * 0.85);

		float shade = smoothstep(0.32, 0.84, (sky_quality >= 1) ? n2 : n1);
		vec3 cloud_col = mix(cloud_shadow, cloud_lit, shade);

		if (LIGHT0_ENABLED && sky_quality >= 1) {
			float sun_rim = pow(max(dot(dir, normalize(LIGHT0_DIRECTION)), 0.0), 8.0) * (1.0 - smoothstep(0.30, 0.82, density));
			vec3 rim_tint = mix(vec3(1.0, 0.95, 0.86), vec3(1.0, 0.62, 0.30), golden_blend);
			cloud_col += rim_tint * sun_rim * 0.45 * (1.0 - night_blend) * (1.0 - overcast_blend * 0.75);
		}

		// Kilat petir menerangi bagian dalam awan badai
		if (lightning_flash > 0.01) {
			cloud_col += vec3(0.75, 0.86, 1.0) * lightning_flash * (0.45 + 0.55 * n1);
		}

		col = mix(col, cloud_col, density * fade_horizon * 0.90);
	}

	if (lightning_flash > 0.01) {
		col += vec3(0.35, 0.46, 0.64) * lightning_flash * 0.35;
	}

	COLOR = col;
}
