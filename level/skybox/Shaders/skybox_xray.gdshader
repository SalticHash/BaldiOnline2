shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_always;

instance uniform bool behind_wall = true;
uniform samplerCube source_panorama : filter_nearest, source_color, hint_default_black;
uniform float exposure : hint_range(0, 128) = 1.0;
void vertex() {
	if (behind_wall) VERTEX.z -= 0.0001;
	else VERTEX.z += 0.0001;
}
void fragment() {
	vec3 eyedir = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	ALBEDO = texture(source_panorama, eyedir).rgb * exposure;
	ALPHA = 1.0;
}
