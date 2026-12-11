// The surface of everything vertex-coloured (the city, the props, the people): one clean colour under a coat of polished
// resin with pearl in it, in smooth light, with a small colour difference per instance so repeated props don't look stamped.
// No noise anywhere: blotches and hard bands of light crawl and flicker as the view moves. Everything the coat adds is a share
// of the light that falls, so the night stays as dark.
shader_type spatial;
render_mode cull_back;

uniform vec4 tint : source_color = vec4(1.0);
uniform float instance_jitter : hint_range(0.0, 0.2) = 0.06;
uniform float emission_strength = 0.0;
uniform float pearl_amount : hint_range(0.0, 1.0) = 0.65;
uniform float pour : hint_range(0.0, 0.3) = 0.07;  // how far the coat's long, slow wave tips what it throws back
uniform float scenery = 0.0;  // 1: the city itself; 0: the people and things, which at night light up in their own colours
global uniform float neon;    // how far the night's neon look is in (NeonNight)

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	// A heap repeated in a MultiMesh (BinsView): its pieces are numbered in UV.x, and each instance shows those up to its count.
	if (INSTANCE_CUSTOM.y > 0.5 && UV.x > INSTANCE_CUSTOM.x) {
		VERTEX = vec3(0.0);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Mother of pearl: a slow turn from rose to aqua and back as the angle and the place change (two hues, not a rainbow).
vec3 pearl(float t) {
	return mix(vec3(1.0, 0.70, 0.86), vec3(0.66, 0.92, 1.0), 0.5 + 0.5 * sin(6.2832 * t));
}

// The ground is always seen at a slant: it takes little of the sheen, or it would all be white.
float level_ground(float up) {
	return smoothstep(0.7, 1.0, up);
}

void fragment() {
	vec3 base = COLOR.rgb * tint.rgb;
	float h = fract(sin(dot(NODE_POSITION_WORLD.xz, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	base *= 1.0 + h * instance_jitter * vec3(1.0, -0.6, 0.8);
	float flat_ground = level_ground(world_normal.y);
	float sheen = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * pearl_amount * (1.0 - 0.8 * flat_ground);
	vec3 nacre = pearl(sheen * 0.9 + dot(world_pos, vec3(0.019, 0.043, 0.023)));
	base = mix(base, base * nacre * 1.35 + 0.02, sheen);
	ALBEDO = clamp(base, 0.0, 1.0);
	ROUGHNESS = mix(0.2, 0.12, flat_ground);
	SPECULAR = mix(0.35, 0.16, flat_ground);
	float thing = neon * (1.0 - scenery);
	ROUGHNESS = mix(ROUGHNESS, 0.45, step(0.5, thing));  // (how the neon pass tells a thing from the city)
	EMISSION = base * (emission_strength + 0.4 * thing);
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float lit;
	if (LIGHT_IS_DIRECTIONAL) {
		// the sun and moon: soft, and full well before a face is square to them
		lit = smoothstep(0.0, 0.75, facing) * ATTENUATION;
		// level surfaces (roofs, paving) take less of it, or the noon sun bleaches them
		lit *= 1.0 - 0.6 * level_ground(world_normal.y);
	} else {
		// lamps, fires and the flashlight fall off softly (the root of it, so the ground a beam only grazes still shows)
		lit = sqrt(facing * clamp(ATTENUATION, 0.0, 1.0));
	}
	DIFFUSE_LIGHT += lit * LIGHT_COLOR / PI;
	// the coat is not quite flat: a long smooth wave in it, seen only in what it throws back
	vec3 wave = vec3(sin(world_pos.x * 0.31 + world_pos.y * 0.23), sin(world_pos.z * 0.27 - world_pos.y * 0.19),
		sin((world_pos.x + world_pos.z) * 0.17));
	vec3 coat = normalize(NORMAL + wave * pour);
	float nh = clamp(dot(coat, normalize(LIGHT + VIEW)), 0.0, 1.0);
	float flat_ground = level_ground(world_normal.y);
	float glint = (pow(nh, 90.0) * 0.6 + pow(nh, 18.0) * 0.05) * (1.0 - 0.7 * flat_ground);
	float edge = pow(1.0 - clamp(dot(coat, VIEW), 0.0, 1.0), 3.0) * 0.4 * (1.0 - 0.9 * flat_ground);
	vec3 iris = mix(vec3(1.0), pearl(edge * 1.2 + world_pos.y * 0.04), pearl_amount);
	SPECULAR_LIGHT += (glint + edge * lit) * iris * LIGHT_COLOR * clamp(ATTENUATION, 0.0, 1.0) / PI;
}
