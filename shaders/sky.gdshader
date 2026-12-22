shader_type sky;

uniform vec3 top : source_color = vec3(0.25, 0.60, 0.91);
uniform vec3 middle : source_color = vec3(0.50, 0.81, 0.96);
uniform vec3 horizon : source_color = vec3(0.86, 0.96, 0.95);

void sky() {
	float h = EYEDIR.y;
	vec3 col = mix(horizon, middle, smoothstep(0.0, 0.22, h));
	col = mix(col, top, smoothstep(0.2, 0.85, h));
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		col = mix(col, vec3(1.0, 0.97, 0.80), smoothstep(0.93, 1.0, sun) * 0.45);
		col = mix(col, vec3(1.0, 0.98, 0.86), smoothstep(0.9965, 0.9972, sun));
	}
	COLOR = col;
}
