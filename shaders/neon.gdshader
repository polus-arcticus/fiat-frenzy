// The night's retro neon look (NeonNight), all in one pass over the finished picture: the dark turns deep violet, every edge
// is traced in light, a grid lies on the ground and the walls, and the sky is a banded sun among stars. What is lit stays lit.
// It reads the depth, the normals and the roughness (which marks the people and things: watercolor_surface.gdshader).
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform sampler2D depths : hint_depth_texture, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, filter_nearest;
uniform vec3 sun_dir = vec3(0.0, 0.12, -1.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;  // 0 by day, 1 at night

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 view_at(vec2 uv, float d, mat4 inv_projection) {
	vec4 v = inv_projection * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / v.w;
}

vec3 sky(vec3 dir) {
	float up = max(dir.y, 0.0);
	vec3 col = mix(vec3(0.75, 0.03, 0.38), vec3(0.12, 0.0, 0.3), smoothstep(0.0, 0.22, up));
	col = mix(col, vec3(0.004, 0.002, 0.03), smoothstep(0.18, 0.7, up));
	vec3 sun = normalize(sun_dir);
	float r = distance(dir, sun) / 0.2;
	float low = (dir.y - sun.y) / 0.2;
	float stripes = low > 0.1 ? 1.0 : step(fract(low * 6.0), 0.78 + low * 0.5);
	vec3 disc = mix(vec3(1.4, 0.05, 0.45), vec3(2.2, 1.6, 0.15), smoothstep(-0.8, 0.7, low));
	col = mix(col, disc, (1.0 - smoothstep(0.98, 1.0, r)) * stripes);
	col += vec3(0.6, 0.05, 0.4) * exp(-r * 2.2) * 0.5;
	vec2 cell = vec2(atan(dir.x, dir.z) * 90.0, dir.y * 90.0);
	float h = fract(sin(dot(floor(cell), vec2(127.1, 311.7))) * 43758.5453);
	col += vec3(0.8, 0.9, 1.6) * step(0.985, h) * smoothstep(0.35, 0.1, length(fract(cell) - 0.5)) * smoothstep(0.1, 0.35, up);
	return col;
}

// A line every `every` metres of `at`, `wide` metres broad.
float grid(float at, float every, float wide) {
	float off = abs(fract(at / every + 0.5) - 0.5) * every;
	return 1.0 - smoothstep(wide * 0.5, wide * 1.5, off);
}

void fragment() {
	float d = texture(depths, SCREEN_UV).r;
	vec3 view = view_at(SCREEN_UV, max(d, 0.000001), INV_PROJECTION_MATRIX);
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(view, 0.0)).xyz);
	vec3 was = texture(screen, SCREEN_UV).rgb;
	vec3 col;
	if (d <= 0.000001) {
		col = sky(dir) * 0.8;
	} else {
		vec3 world = (INV_VIEW_MATRIX * vec4(view, 1.0)).xyz;
		float dist = length(view);
		vec4 packed = texture(normals, SCREEN_UV);
		vec3 n = normalize(packed.xyz * 2.0 - 1.0);
		float rough = packed.w;  // (Godot hands it over unpacked)
		float thing = smoothstep(0.3, 0.36, rough) * (1.0 - smoothstep(0.52, 0.58, rough));
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
		// edges: where the surface turns, or the depth bends
		vec2 px = 1.3 / VIEWPORT_SIZE;
		float turn = 0.0;
		float bend = 0.0;
		for (int axis = 0; axis < 2; axis++) {
			vec2 step_uv = axis == 0 ? vec2(px.x, 0.0) : vec2(0.0, px.y);
			float z0 = view_at(SCREEN_UV - step_uv, texture(depths, SCREEN_UV - step_uv).r + 0.000001, INV_PROJECTION_MATRIX).z;
			float z1 = view_at(SCREEN_UV + step_uv, texture(depths, SCREEN_UV + step_uv).r + 0.000001, INV_PROJECTION_MATRIX).z;
			bend = max(bend, abs(z0 + z1 - 2.0 * view.z) / dist);
			for (float side = -1.0; side < 2.0; side += 2.0) {
				vec3 m = normalize(texture(normals, SCREEN_UV + step_uv * side).xyz * 2.0 - 1.0);
				turn = max(turn, 1.0 - dot(n, m));
			}
		}
		float edge = max(smoothstep(0.08, 0.3, turn), smoothstep(0.006, 0.02, bend));
		float far = exp(-dist / 260.0);
		col = vec3(0.01, 0.001, 0.035) * (1.0 - thing) + was;
		// the grids
		float pixel = dist * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y) / clamp(abs(dot(wn, -dir)), 0.12, 1.0);
		float wide = max(0.035, pixel);
		float level = smoothstep(0.8, 0.95, wn.y);
		float city = 1.0 - thing;  // (no grid over people and things)
		float floor_grid = max(grid(world.x, 4.0, wide), grid(world.z, 4.0, wide)) * level;
		float along = dot(world.xz, normalize(vec2(-wn.z, wn.x) + vec2(0.00001)));
		float wall_grid = max(grid(world.y, 3.3, wide), grid(along, 3.2, wide)) * (1.0 - level);
		float fine = clamp(0.2 / wide, 0.0, 1.0);  // (far off the lines would merge into a wash)
		vec3 ground_light = mix(vec3(1.0, 0.72, 0.02), vec3(0.0, 0.85, 1.0), step(2.0, abs(world.y)));
		col += ground_light * floor_grid * fine * far * 0.8 * city;
		col += vec3(0.55, 0.02, 0.9) * wall_grid * fine * far * 0.35 * city;
		// the edges' light: pink low down, violet higher, and cyan on what is small and near the ground
		vec3 trace = mix(vec3(1.0, 0.03, 0.55), vec3(0.28, 0.1, 1.0), smoothstep(6.0, 45.0, world.y));
		trace = mix(trace, vec3(0.02, 0.8, 1.0), level * (1.0 - smoothstep(0.6, 2.5, abs(world.y))));
		trace = mix(trace, vec3(0.05, 0.95, 1.0), thing);
		col = mix(col, trace * 1.7, edge * (0.2 + 0.8 * far));
		col = mix(sky(normalize(vec3(dir.x, 0.02, dir.z))) * 0.45, col, 0.25 + 0.75 * exp(-dist / 900.0));  // haze
	}
	ALBEDO = mix(was, col, amount);
}
