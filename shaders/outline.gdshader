// Soft dark outline: draws the back faces, pushed outwards.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

#include "see_through.gdshaderinc"

uniform float width = 0.0026;
uniform float sway = 0.0;

void vertex() {
	if (sway > 0.0) {
		vec3 origin = MODEL_MATRIX[3].xyz;
		float bend = sway * max(VERTEX.y, 0.0);
		VERTEX.x += sin(TIME * 1.6 + origin.x * 0.7 + origin.z * 0.4) * bend;
		VERTEX.z += cos(TIME * 1.3 + origin.x * 0.5) * bend * 0.6;
	}
	vec3 view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_normal = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	// Same thickness on screen up close, thinner far away.
	view_pos += view_normal * width * clamp(-view_pos.z, 1.0, 14.0);
	POSITION = PROJECTION_MATRIX * vec4(view_pos, 1.0);
}

void fragment() {
	if (!IN_SHADOW_PASS && is_in_the_way(VERTEX, VIEW_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = mix(vec3(0.045, 0.018, 0.075), base * 0.3, 0.6);
}
