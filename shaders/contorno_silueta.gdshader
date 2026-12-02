// Black outline around the whole silhouette of a sprite, never inside it (docs/GDD.md §9.2b, rule 4):
// a pixel outside the figure turns outline colour if any figure pixel lies within `width` texels.
shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.05, 0.035, 0.065, 1.0);
uniform float width = 12.0;     // in texels of the frame (frames are rendered at 2x their screen size)

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float near = 0.0;
	for (int ring = 1; ring <= 2; ring++) {
		float r = width * float(ring) / 2.0;
		for (int i = 0; i < 16; i++) {
			float ang = float(i) * 0.39269908;
			near = max(near, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * r * TEXTURE_PIXEL_SIZE).a);
		}
	}
	vec4 line = vec4(outline_color.rgb, outline_color.a * smoothstep(0.1, 0.5, near));
	COLOR = mix(line, c, c.a);
}
