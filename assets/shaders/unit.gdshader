shader_type canvas_item;
// Shared unit shader: white hit flash + noise dissolve on death.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge : source_color = vec4(1.0, 0.75, 0.2, 1.0);

varying vec2 local_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	c.rgb = mix(c.rgb, flash_color.rgb, flash);
	if (dissolve > 0.0) {
		float n = hash(floor(local_pos / 7.0));
		if (n < dissolve) {
			discard;
		}
		if (n < dissolve + 0.1) {
			c.rgb = dissolve_edge.rgb;
		}
	}
	COLOR = c;
}
