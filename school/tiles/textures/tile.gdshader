shader_type spatial;
render_mode unshaded;

uniform sampler2D albedo_tex : source_color, filter_nearest;

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
}