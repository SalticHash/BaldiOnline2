shader_type spatial;
render_mode unshaded;

uniform sampler2D albedo : source_color, filter_nearest;
uniform bool use_mask = false;
uniform sampler2D mask : source_color, filter_nearest;
uniform bool use_overlay = false;
uniform sampler2D overlay : source_color, filter_nearest;

void fragment() {
	vec4 overlay_color = texture(overlay, UV);
	if (overlay_color.a > 0.0 && use_overlay) {
		ALBEDO = overlay_color.rgb;
		ALPHA = overlay_color.a;
	} else {
		vec4 color = texture(albedo, UV);
		ALBEDO = color.rgb;
		if (use_mask) ALPHA = texture(mask, UV).r * color.a;
		else ALPHA = color.a;
	}
}