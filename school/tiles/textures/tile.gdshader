shader_type spatial;

uniform bool billboard = false;
uniform sampler2D albedo : source_color, filter_nearest, hint_default_transparent;
uniform bool use_mask = false;
uniform sampler2D mask : source_color, filter_nearest;
uniform bool use_overlay = false;
uniform sampler2D overlay : source_color, filter_nearest;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float bayer8(vec2 a) { return bayer4(0.5 * a) * 0.25 + bayer2(a); }

void vertex() {
	if (billboard) {
		// Billboard Mode: Y-Billboard
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
				vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
				vec4(0.0, 1.0, 0.0, 0.0),
				vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
				MODEL_MATRIX[3]);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}
void fragment() {
	vec4 overlay_color = texture(overlay, UV);
	if (overlay_color.a > 0.0 && use_overlay) {
		ALBEDO = overlay_color.rgb;
		if (overlay_color.a < 1.0 && (overlay_color.a - 0.05) < bayer4(FRAGCOORD.xy)) {
			discard;
		}
	} else {
		vec4 color = texture(albedo, UV);
		ALBEDO = color.rgb;
		float alpha = color.a;
		if (use_mask) alpha *= texture(mask, UV).r;
		if (alpha < 0.01 || (alpha < 1.0 && (alpha - 0.05) < bayer4(FRAGCOORD.xy))) {
			discard;
		}
	}
}
