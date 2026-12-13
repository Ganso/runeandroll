shader_type canvas_item;

uniform vec4 surface_tint : source_color;
uniform float strength;
uniform float foot_uv;
uniform float compression;
uniform float padding_uv;
uniform float wave_amplitude;
uniform sampler2D contacts : filter_linear, repeat_disable;

float contact_at(float x) {
	return texture(contacts, vec2(x, 0.5)).r;
}

void fragment() {
	float contact = contact_at(UV.x);
	float lift = max(0.0, foot_uv - contact);
	float depth = UV.y - padding_uv + lift / compression;
	float waves = sin(depth * 54.0 - TIME * 3.1) + 0.35 * sin(depth * 93.0 + TIME * 2.3);
	float x = UV.x + waves * wave_amplitude * smoothstep(0.025, 0.30, depth);
	vec2 source = vec2(x, foot_uv - lift - depth);
	vec4 actor = texture(TEXTURE, clamp(source, vec2(0.0), vec2(1.0)));
	float extent = step(0.0, source.x) * step(source.x, 1.0) * step(0.0, source.y) * step(source.y, 1.0);

	float fade = (1.0 - smoothstep(0.025, 0.64, depth)) * smoothstep(-0.006, 0.003, depth);
	COLOR = vec4(mix(actor.rgb, surface_tint.rgb, 0.35), actor.a * strength * fade * extent);
}
