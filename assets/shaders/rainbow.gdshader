shader_type canvas_item;
// GODLIKE text: animated rainbow. Dark outline stays dark because colours are multiplied.

uniform float speed = 2.5;
uniform float spread = 0.004;

varying vec2 world_pos;

void vertex() {
	world_pos = VERTEX;
}

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec4 c = COLOR;
	vec3 rainbow = hue(fract(TIME * speed * 0.2 + world_pos.x * spread));
	c.rgb = c.rgb * mix(vec3(1.0), rainbow * 1.25, 0.9);
	COLOR = c;
}
