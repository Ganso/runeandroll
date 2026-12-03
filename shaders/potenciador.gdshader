// A power-up gem (docs/GDD.md §5.4): the gem it came from, with bands of light running along its direction
// (a Filo: horizontal or vertical) and a pulsing glow, so it reads as charged from across the board.
shader_type canvas_item;

uniform vec2 dir = vec2(1.0, 0.0);
uniform vec4 glow : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float speed = 2.2;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float along = dot(UV - 0.5, normalize(vec2(-dir.y, dir.x)));
	float bands = 0.5 + 0.5 * sin(along * 40.0 - TIME * speed * 6.0);
	float pulse = 0.55 + 0.45 * sin(TIME * 5.0);
	COLOR = c;
	COLOR.rgb += glow.rgb * c.a * (pow(bands, 6.0) * 0.7 + 0.18 * pulse);
}
