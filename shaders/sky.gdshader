shader_type sky;

uniform vec3 top : source_color = vec3(0.25, 0.60, 0.91);
uniform vec3 middle : source_color = vec3(0.50, 0.81, 0.96);
uniform vec3 horizon : source_color = vec3(0.86, 0.96, 0.95);

uniform float stars = 0.0;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	float h = EYEDIR.y;
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	col = mix(col, top, smoothstep(0.2, 0.85, h));
	if (stars > 0.0) {
		vec3 q = EYEDIR * 48.0;
		float dice = hash(floor(q) + 100.0);
		float near = length(fract(q) - 0.5);
		col += vec3(1.0, 0.97, 0.88) * step(0.965, dice) * smoothstep(0.24 * dice, 0.08, near) * stars * smoothstep(-0.02, 0.12, h);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		col = mix(col, vec3(1.0, 0.97, 0.80), smoothstep(0.93, 1.0, sun) * 0.45);
		col = mix(col, vec3(1.0, 0.98, 0.86), smoothstep(0.9965, 0.9972, sun));
	}
	COLOR = col;
}
