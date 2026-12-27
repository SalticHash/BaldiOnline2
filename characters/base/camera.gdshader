shader_type spatial;
render_mode blend_mul, unshaded, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
global uniform sampler2D light_map : filter_nearest, repeat_disable;
global uniform vec2 map_origin;
global uniform vec2 map_size;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		if (depth >= 1.0) discard;
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth * 2.0 - 1.0);
	#else
		if (depth <= 0.0) discard;
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	world_pos += normalize(CAMERA_POSITION_WORLD - world_pos) * 0.01;

	vec2 map_uv = (world_pos.xz - map_origin) / map_size;
	float strength = texture(light_map, map_uv).r;
	#if CURRENT_RENDERER == RENDERER_MOBILE
	ALBEDO = vec3(pow(strength, 2.2) * 2.0);
	#else
	ALBEDO = vec3(pow(strength, 2.2));
	#endif
}
