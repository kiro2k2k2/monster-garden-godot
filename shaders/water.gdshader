// Cartoon water. Vertex colour R = how deep the ground is below (0 shore, 1 deep).
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform vec3 shallow : source_color = vec3(0.50, 0.92, 0.88);
uniform vec3 middle : source_color = vec3(0.20, 0.74, 0.86);
uniform vec3 deep : source_color = vec3(0.13, 0.55, 0.80);
uniform vec3 horizon : source_color = vec3(0.66, 0.90, 0.95);
uniform vec3 glint : source_color = vec3(0.80, 0.97, 0.98);
uniform vec3 foam : source_color = vec3(1.0);
uniform float foam_width = 0.05;
// How much of the ground can be seen at the shore.
uniform float clearness = 0.22;
uniform float speed = 1.0;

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
	vec2 p = world_pos.xz + 300.0;
	float depth = COLOR.r;
	float wobble = noise(p * 0.9 + TIME * speed * 0.25) - 0.5;
	float d = depth + wobble * 0.06;
	vec3 col = mix(shallow, middle, smoothstep(0.16, 0.24, d));
	col = mix(col, deep, smoothstep(0.55, 0.68, d + wobble * 0.15));

	// Soft light patches that drift.
	float a = noise(p * vec2(0.8, 1.3) + vec2(0.22, 0.1) * TIME * speed);
	float b = noise(p * vec2(1.1, 0.9) - vec2(0.17, -0.12) * TIME * speed + 50.0);
	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(18.0, 60.0, dist);
	col = mix(col, glint, smoothstep(0.045, 0.03, abs(a - b)) * 0.35 * near);

	// Foam at the shore, plus one ring that rolls in.
	float shore = 1.0 - smoothstep(foam_width, foam_width + 0.012, depth + wobble * 0.05);
	float roll = fract(-TIME * 0.13);
	float ring = smoothstep(0.018, 0.008, abs(depth + wobble * 0.05 - foam_width - roll * 0.16)) * (1.0 - roll);
	col = mix(col, foam, clamp(shore + ring * 0.8, 0.0, 1.0) * 0.92);

	col = mix(col, horizon, smoothstep(45.0, 150.0, dist));
	ALBEDO = col;
	ALPHA = mix(1.0 - clearness, 1.0, smoothstep(0.1, 0.6, depth + shore));
}
