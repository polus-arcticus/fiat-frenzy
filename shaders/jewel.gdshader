// Cut gemstone (Jewels): a clean saturated colour, a hard bright glint, and by day a little light of its own, most where it is
// seen at a slant. A vertex's alpha says how much light is behind it (1: none), which still shows, faintly, at night.
// `daylight` is DayNight's. No noise and nothing moves by itself.
shader_type spatial;
render_mode cull_back;

uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float inner = 0.05;  // the light it gives seen square on...
uniform float rim = 0.7;     // ...and what a slant adds
uniform float back_day = 1.1;    // the light from behind, by day (more, and it washes out to white)...
uniform float back_night = 1.7;  // ...and at night (bright enough to bloom)

varying vec3 stone;

void fragment() {
	stone = COLOR.rgb;
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	float back = (1.0 - COLOR.a) * mix(back_night, back_day, daylight);
	EMISSION = COLOR.rgb * ((inner + rim * slant) * daylight + back);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float lit = LIGHT_IS_DIRECTIONAL ? smoothstep(0.0, 0.75, facing) * ATTENUATION : sqrt(facing * clamp(ATTENUATION, 0.0, 1.0));
	DIFFUSE_LIGHT += lit * LIGHT_COLOR / PI;
	float nh = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
	SPECULAR_LIGHT += pow(nh, 60.0) * 2.5 * mix(vec3(1.0), stone, 0.5) * LIGHT_COLOR * clamp(ATTENUATION, 0.0, 1.0) / PI;
}
