shader_type spatial;
uniform sampler2D albedo: hint_default_white, filter_nearest;


void fragment() {
	ALBEDO.rgb = texture(albedo, UV).rgb;
}
