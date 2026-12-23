shader_type sky;

uniform vec3 top : source_color = vec3(0.25, 0.60, 0.91);
uniform vec3 middle : source_color = vec3(0.50, 0.81, 0.96);
uniform vec3 horizon : source_color = vec3(0.86, 0.96, 0.95);

uniform float stars = 0.0;
// Long clouds or smoke. They don't move, because a sky that moves costs a lot of time.
uniform float veil = 0.0;
uniform vec3 veil_color : source_color = vec3(1.0);
// Direction of an evening sun. Zero means the sun stands where the light comes from.
uniform vec3 low_sun = vec3(0.0);
uniform float sun_strength = 1.0;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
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
	bool evening = dot(low_sun, low_sun) > 0.0;
	if (evening) {
		float sun = dot(EYEDIR, normalize(low_sun));
		col = mix(col, vec3(1.0, 0.72, 0.38), smoothstep(0.86, 1.0, sun) * 0.55);
		col = mix(col, vec3(1.0, 0.93, 0.66), smoothstep(0.9988, 0.9990, sun));
	}
	if (veil > 0.0) {
		vec3 q = EYEDIR * vec3(3.0, 11.0, 3.0) + 20.0;
		float n = noise(q) * 0.65 + noise(q * 2.3) * 0.35;
		col = mix(col, veil_color, (smoothstep(0.48, 0.54, n) * 0.6 + smoothstep(0.6, 0.66, n) * 0.4) * veil * smoothstep(0.03, 0.16, h));
	}
	if (LIGHT0_ENABLED && !evening && sun_strength > 0.0) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		col = mix(col, vec3(1.0, 0.97, 0.80), smoothstep(0.93, 1.0, sun) * 0.45 * sun_strength);
		col = mix(col, vec3(1.0, 0.98, 0.86), smoothstep(0.9965, 0.9972, sun) * sun_strength);
	}
	COLOR = col;
}
