// Island ground: sand, grass, earth bank and path with painted edges.
// Vertex colour: R = grass amount, G = path amount, B = earth amount, A = 0 for the dark
// path to the boss.
shader_type spatial;
render_mode specular_disabled;

uniform vec3 grass_a : source_color = vec3(0.46, 0.80, 0.33);
uniform vec3 grass_b : source_color = vec3(0.36, 0.71, 0.32);
uniform vec3 grass_c : source_color = vec3(0.63, 0.88, 0.38);
uniform vec3 sand_a : source_color = vec3(0.98, 0.87, 0.62);
uniform vec3 sand_b : source_color = vec3(0.93, 0.76, 0.49);
uniform vec3 earth : source_color = vec3(0.71, 0.47, 0.32);
uniform vec3 path : source_color = vec3(0.93, 0.78, 0.53);
// 1 for glowing cracks in the ground.
uniform float cracks = 0.0;
// Steep ground shows these layers of stone. All black means none.
uniform vec3 layers[6] : source_color;
uniform vec3 dark_path : source_color = vec3(0.47, 0.38, 0.58);

varying vec3 world_pos;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 43.7);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float big = noise(p * 0.45 + 40.0);
	float mid = noise(p * 1.5 + 70.0);
	float fine = noise(p * 5.0 + 90.0);
	float ragged = (mid - 0.5) * 0.35 + (fine - 0.5) * 0.3;

	vec3 grass = mix(grass_a, grass_b, smoothstep(0.52, 0.6, big + (fine - 0.5) * 0.16));
	grass = mix(grass, grass_c, smoothstep(0.62, 0.68, mid + (fine - 0.5) * 0.2) * 0.6);
	vec3 sand = mix(sand_a, sand_b, smoothstep(0.55, 0.62, mid) * 0.55);
	sand = mix(sand_b * 0.82, sand, smoothstep(0.02, 0.16, world_pos.y));

	vec3 col = sand;
	vec3 bank = earth * (0.85 + 0.25 * step(0.5, noise(vec2(p.x + p.y, world_pos.y * 9.0))));
	float is_layered = step(0.01, layers[0].r);
	if (is_layered > 0.5) {
		bank = layers[int(mod(floor(world_pos.y * 2.6 + noise(p * 0.3) * 1.5 + (mid - 0.5) * 0.5), 6.0))];
	}
	float steep = smoothstep(0.42, 0.5, COLOR.b + ragged * 0.4);
	col = mix(col, bank, steep);
	col = mix(col, grass_b * 0.8, smoothstep(0.4, 0.44, COLOR.r + ragged));
	col = mix(col, grass, smoothstep(0.5, 0.55, COLOR.r + ragged));
	col = mix(col, bank, steep * is_layered);
	vec3 way = mix(dark_path, path, COLOR.a);
	col = mix(col, way * 0.78, smoothstep(0.38, 0.42, COLOR.g + ragged) * step(0.45, COLOR.r));
	col = mix(col, way * (0.94 + 0.12 * step(0.55, mid)), smoothstep(0.5, 0.54, COLOR.g + ragged) * step(0.45, COLOR.r));
	float gap = abs(noise(p * 0.55 + 11.0) - noise(p * 0.62 + 77.0) + (fine - 0.5) * 0.05);
	float hot = cracks * smoothstep(0.55, 0.62, big) * smoothstep(0.7, 0.95, COLOR.r) * (1.0 - smoothstep(0.02, 0.12, COLOR.g));
	col = mix(col, grass_b * 0.55, smoothstep(0.075, 0.055, gap) * hot);
	vec3 lava = mix(vec3(1.0, 0.16, 0.01), vec3(1.0, 0.62, 0.08), smoothstep(0.03, 0.0, gap)) * smoothstep(0.045, 0.03, gap) * hot;
	ALBEDO = col * (1.0 - smoothstep(0.045, 0.03, gap) * hot);
	EMISSION = lava * (0.9 + 0.12 * sin(TIME * 1.3 + p.x));
	ROUGHNESS = 1.0;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.05, 0.3, facing) * 0.85 + smoothstep(0.7, 0.86, facing) * 0.15;
	lit *= smoothstep(0.25, 0.75, ATTENUATION);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR / PI;
}
