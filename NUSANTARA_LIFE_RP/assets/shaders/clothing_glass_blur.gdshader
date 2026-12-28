shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod : hint_range(0.0, 5.0) = 2.8;
uniform vec4 tint_color : source_color = vec4(0.03, 0.05, 0.09, 0.62);
uniform float vignette_fade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (1.8 + blur_lod * 1.4);
	vec4 col = textureLod(screen_tex, SCREEN_UV, blur_lod) * 0.28;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px.x, 0.0), blur_lod) * 0.12;
	col += textureLod(screen_tex, SCREEN_UV - vec2(px.x, 0.0), blur_lod) * 0.12;
	col += textureLod(screen_tex, SCREEN_UV + vec2(0.0, px.y), blur_lod) * 0.12;
	col += textureLod(screen_tex, SCREEN_UV - vec2(0.0, px.y), blur_lod) * 0.12;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px.x, px.y), blur_lod) * 0.06;
	col += textureLod(screen_tex, SCREEN_UV - vec2(px.x, px.y), blur_lod) * 0.06;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px.x, -px.y), blur_lod) * 0.06;
	col += textureLod(screen_tex, SCREEN_UV + vec2(-px.x, px.y), blur_lod) * 0.06;

	float alpha = tint_color.a;
	if (vignette_fade > 0.001) {
		float edge = smoothstep(0.18, 0.78, UV.x);
		float mask = 1.0 - edge;
		alpha = mix(0.0, tint_color.a, mask * vignette_fade);
		col.rgb = mix(col.rgb, tint_color.rgb, tint_color.a);
		COLOR = vec4(col.rgb, alpha);
	} else {
		col.rgb = mix(col.rgb, tint_color.rgb, tint_color.a);
		COLOR = vec4(col.rgb, 1.0);
	}
}
