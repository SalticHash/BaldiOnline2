shader_type spatial;

uniform bool pressed = false;
uniform sampler2D normal_tex : filter_nearest;
uniform sampler2D pressed_tex : filter_nearest;
uniform sampler2D normal_mask : filter_nearest;
uniform sampler2D pressed_mask : filter_nearest;
uniform vec4 color: source_color;

void fragment() {
	vec4 col;
	vec4 mask;
	if (pressed) {
		col = texture(pressed_tex, UV);
		mask = texture(pressed_mask, UV);
	} else {
		col = texture(normal_tex, UV);
		mask = texture(normal_mask, UV);
	}
	if (mask.r > 0.5) col = col *= color;
	ALBEDO = col.rgb;
	if (col.a < 0.5) discard;
}
