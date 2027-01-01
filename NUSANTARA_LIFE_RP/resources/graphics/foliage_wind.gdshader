shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform float alpha_scissor = 0.42;
uniform float wind_speed = 1.65;
uniform float wind_strength = 0.09;
uniform float root_anchor = 0.35;
uniform float roughness_val = 0.80;
uniform vec3 sss_tint : source_color = vec3(0.24, 0.36, 0.12);
uniform int foliage_quality = 1;

varying float v_color_var;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wind_speed;

	// Tiupan angin bergelombang melintasi lanskap (XZ world phase)
	float gust = sin(t * 0.85 + wp.x * 0.09 + wp.z * 0.07) * 0.65 + cos(t * 1.45 - wp.x * 0.17 + wp.z * 0.14) * 0.35;
	float flutter = (foliage_quality >= 1) ? sin(t * 3.1 + wp.x * 1.9 + wp.z * 1.7 + UV.x * 4.0) * 0.25 : 0.0;

	// QuadMesh UV.y = 1.0 di pangkal bawah, 0.0 di ujung atas
	float tip_w = mix(1.0, clamp(1.0 - UV.y, 0.0, 1.0), root_anchor);
	float disp = (gust + flutter) * wind_strength * tip_w;

	VERTEX.x += disp;
	VERTEX.z += disp * 0.55;
	VERTEX.y -= abs(disp) * 0.14 * tip_w;

	v_color_var = sin(wp.x * 0.21 + wp.z * 0.19) * 0.055;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	vec3 col = tex.rgb * (1.0 + v_color_var);
	if (foliage_quality >= 2) {
		float rim_b = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		float rim = rim_b * rim_b * sqrt(rim_b);
		col += sss_tint * rim * 0.28;
		NORMAL_MAP = texture(normal_tex, UV).xyz;
		NORMAL_MAP_DEPTH = 0.65;
	}

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	SPECULAR = (foliage_quality >= 1) ? 0.28 : 0.12;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
}
