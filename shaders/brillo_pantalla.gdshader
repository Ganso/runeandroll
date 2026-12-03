// The screen's own bloom (docs/INTERFAZ.md §4.3, after Dulce Voltaje's brillo.gdshader): the brightest
// pixels (sparks, motes, gem highlights, the gold die) get a soft halo added on top. Soft on purpose: it
// lifts the magic and the hits, not the hero's skin.
shader_type canvas_item;
render_mode blend_add;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float threshold = 0.94;
uniform float amount = 0.30;
uniform float radius = 5.0;

void fragment() {
	vec3 acc = vec3(0.0);
	float wsum = 0.0;
	for (int i = -3; i <= 3; i++) {
		for (int j = -3; j <= 3; j++) {
			vec2 o = vec2(float(i), float(j)) * SCREEN_PIXEL_SIZE * radius;
			vec3 c = texture(screen_tex, SCREEN_UV + o).rgb;
			float l = max(max(c.r, c.g), c.b);
			float w = exp(-float(i * i + j * j) / 5.0);
			acc += c * smoothstep(threshold, 1.0, l) * w;
			wsum += w;
		}
	}
	COLOR = vec4(acc / wsum * amount, 1.0);
}
