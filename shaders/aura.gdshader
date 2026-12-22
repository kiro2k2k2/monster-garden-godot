// Soft light around a monster. The same shader draws the glow behind it (mode 0),
// the light rays around it (mode 1) and the shine on the ground (mode 2).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform int mode = 0;
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 color_top : source_color = vec3(1.0, 0.95, 0.7);
uniform float strength = 0.5;
uniform float speed = 1.0;

varying float height;

// 1 below "from", 0 above "to".
float fade(float from, float to, float x) {
	return 1.0 - smoothstep(from, to, x);
}

float wave(float around, float t) {
	return sin(around * 5.0 + t * 1.3) * 0.5 + sin(around * 9.0 - t * 1.9) * 0.3 + sin(around * 14.0 + t * 2.7) * 0.2;
}

void vertex() {
	height = VERTEX.y / 2.3 + 0.5;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (mode == 0) {
		// A flat picture that always faces the camera, a bit behind the monster.
		vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 to_eye = normalize(CAMERA_POSITION_WORLD - middle);
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye));
		vec3 up = cross(to_eye, side);
		float size = length(MODEL_MATRIX[0].xyz);
		vec3 place = middle - to_eye * 0.45 * size + (side * VERTEX.x + up * VERTEX.y) * size;
		POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(place, 1.0));
	}
}

void fragment() {
	float t = TIME * speed;
	float alpha = 0.0;
	vec3 tint = color;
	if (mode == 0) {
		vec2 p = (UV - 0.5) * 2.0;
		float around = atan(p.x, -p.y);
		// Tongues of light, longer at the top and short near the ground.
		float upwards = -p.y / max(length(p), 0.001);
		float reach = 0.72 + 0.14 * upwards + (0.05 + 0.03 * upwards) * wave(around, t * 2.0);
		float d = length(p) / reach;
		alpha = fade(0.5, 1.0, d) * 0.8 + fade(0.86, 0.94, d) * 0.2;
		tint = mix(color_top, color, smoothstep(0.55, 0.9, d));
	} else if (mode == 1) {
		float around = UV.x * TAU;
		float columns = pow(max(0.0, sin(around * 7.0 + t * 0.6)), 5.0) + 0.8 * pow(max(0.0, sin(around * 5.0 - t * 0.9 + 1.0)), 7.0);
		alpha = columns * fade(0.15, 0.95, height + 0.15 * sin(around * 3.0 + t * 2.0)) * smoothstep(0.0, 0.05, height) * 0.8;
		tint = mix(color, color_top, 0.35 + height * 0.6);
	} else {
		float d = length(UV - 0.5) * 2.0;
		float ring = fade(0.0, 0.1, abs(d - 0.8 - 0.03 * sin(t * 2.6)));
		alpha = fade(0.3, 0.95, d) * 0.6 + ring * 0.8;
		tint = mix(color, color_top, ring * 0.5);
	}
	ALBEDO = tint;
	ALPHA = clamp(alpha * strength * (0.9 + 0.1 * sin(t * 2.6)), 0.0, 1.0);
}
