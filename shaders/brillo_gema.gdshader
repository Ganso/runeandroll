// A band of light that sweeps a gem diagonally (docs/INTERFAZ.md §4.1, «barrido de brillo», from Dulce
// Voltaje §9.2). `phase` goes from about -0.3 to 1.3 during the sweep; outside that range nothing shows.
shader_type canvas_item;

uniform float phase = -1.0;
uniform float width = 0.16;
uniform float strength = 0.85;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = (UV.x + UV.y) * 0.5 - phase;
	float band = smoothstep(width, 0.0, abs(d));
	COLOR = c;
	COLOR.rgb += band * strength * c.a;
}
