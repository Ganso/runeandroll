shader_type canvas_item;

void fragment() {
	float edge = 1.0 - smoothstep(0.47, 0.50, distance(UV, vec2(0.5)));
	COLOR.a *= edge;
}
