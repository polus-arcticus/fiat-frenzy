// Watercolour water: one soft blue (the vertex colour), two slow washes drifting across each other for ripples, paler strokes
// where their crests meet, and a wash of sky when seen at a low angle. Lit as the surfaces are, so it darkens with the night.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D pigment_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 sky_wash : source_color = vec4(0.66, 0.74, 0.84, 1.0);
uniform float ripple : hint_range(0.0, 0.5) = 0.28;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float a = texture(pigment_noise, p * 0.041 + TIME * vec2(0.006, 0.004)).r;
	float b = texture(pigment_noise, p.yx * vec2(0.13, 0.09) - TIME * vec2(0.009, 0.013)).r;
	float wave = a + b - 1.0;
	vec3 base = COLOR.rgb * (1.0 + wave * ripple);
	base = mix(base, sky_wash.rgb, smoothstep(0.12, 0.22, wave) * 0.35);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	base = mix(base, sky_wash.rgb, fres * 0.35);
	ALBEDO = clamp(base, 0.0, 1.0);
	ROUGHNESS = 1.0;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * clamp(ATTENUATION, 0.0, 1.0);
	float band = LIGHT_IS_DIRECTIONAL ? smoothstep(0.04, 0.1, lit) * 0.6 + smoothstep(0.5, 0.56, lit) * 0.4 : sqrt(lit);
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}
