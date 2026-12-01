shader_type spatial;
render_mode unshaded;
uniform sampler2D albedo : source_color, filter_nearest;

void fragment() {
	vec4 color = texture(albedo, UV);
	ALBEDO = color.rgb;
	if (color.a == 0.0) discard;
}
