// Races: whatever stands between the camera and the player's monster gets holes, so
// the monster can always be seen. xyz is the middle of the monster, w is 0 or 1.
global uniform vec4 see_through;

bool is_in_the_way(vec3 view_pos, mat4 view_matrix, vec2 pixel) {
	if (see_through.w < 0.5) {
		return false;
	}
	vec3 middle = (view_matrix * vec4(see_through.xyz, 1.0)).xyz;
	if (view_pos.z < middle.z + 0.85) {
		return false;
	}
	vec2 off = view_pos.xy * (middle.z / view_pos.z) - middle.xy;
	float hidden = smoothstep(1.5, 1.1, length(off));
	// Every fourth pixel stays.
	vec2 cell = mod(floor(pixel), 2.0);
	return (cell.x + cell.y * 2.0 + 0.5) / 4.0 < hidden * 0.8;
}
