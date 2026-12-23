// A soft, see-through cloud on a flat square that always faces the camera.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

uniform vec3 low : source_color = vec3(0.72, 0.84, 0.98);
uniform vec3 high : source_color = vec3(1.0);
uniform float opacity = 0.72;

varying flat float seed;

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

float puff(vec2 p, vec2 middle, float radius) {
	return 1.0 - smoothstep(0.0, radius, length((p - middle) * vec2(1.0, 1.15)));
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(at.x * 0.37 + at.z * 0.73) * 60.0;
	// Drifts slowly around its place.
	at += vec3(sin(TIME * 0.35 + seed), 0.35 * sin(TIME * 0.6 + seed * 2.0), 0.5 * cos(TIME * 0.27 + seed)) * 0.3;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(at, 1.0));
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -0.62);
	float side = fract(seed) > 0.5 ? 1.0 : -1.0;
	p.x *= side;
	float n = noise(p * 3.2 + seed + TIME * 0.05) * 0.65 + noise(p * 7.0 - seed) * 0.35;
	vec2 q = p + (n - 0.5) * 0.16;
	float gap = (1.0 - puff(q, vec2(0.02, 0.0), 0.6)) * (1.0 - puff(q, vec2(-0.45, -0.1), 0.44))
		* (1.0 - puff(q, vec2(0.46, -0.12), 0.42)) * (1.0 - puff(q, vec2(0.2, 0.17), 0.38)) * (1.0 - puff(q, vec2(-0.2, 0.12), 0.36));
	float thick = 1.0 - gap;
	float edge = smoothstep(1.0, 0.8, abs(p.x)) * smoothstep(0.62, 0.48, abs(p.y));
	ALBEDO = mix(low, high, smoothstep(-0.3, 0.2, p.y + (n - 0.5) * 0.35));
	// It dissolves in front of the camera, so nobody bumps into a flat picture.
	ALPHA = smoothstep(0.12, 0.85, thick + (n - 0.5) * 0.3) * edge * opacity * smoothstep(0.8, 3.0, -VERTEX.z);
}
