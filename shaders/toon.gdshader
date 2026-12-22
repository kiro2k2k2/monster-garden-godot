// Cartoon shading with a brushed, hand-painted feel.
// Colours come from the vertex colours that MeshPainter writes.
shader_type spatial;
render_mode specular_disabled;

#include "see_through.gdshaderinc"

uniform float paint_strength = 0.09;
uniform float paint_scale = 3.2;
uniform float rim_strength = 0.3;
uniform float glow = 0.0;
// Wind: bends the mesh more the higher it is.
uniform float sway = 0.0;

varying vec3 local_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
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

void vertex() {
	local_pos = VERTEX;
	if (sway > 0.0) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		float bend = sway * max(VERTEX.y, 0.0);
		VERTEX.x += sin(TIME * 1.6 + origin.x * 0.7 + origin.z * 0.4) * bend;
		VERTEX.z += cos(TIME * 1.3 + origin.x * 0.5) * bend * 0.6;
	}
}

void fragment() {
	if (!IN_SHADOW_PASS && is_in_the_way(VERTEX, VIEW_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float n = noise(local_pos * paint_scale * vec3(1.0, 0.6, 1.0) + 11.0);
	float strokes = smoothstep(0.42, 0.5, n) * 0.6 + smoothstep(0.6, 0.66, n) * 0.4;
	base *= 1.0 + paint_strength * (strokes * 2.0 - 1.0);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	EMISSION = base * glow;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.04, 0.1, facing) * 0.78 + smoothstep(0.5, 0.64, facing) * 0.22;
	lit *= smoothstep(0.25, 0.75, ATTENUATION);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength;
	DIFFUSE_LIGHT += lit * (1.0 + rim) * LIGHT_COLOR / PI;
}
