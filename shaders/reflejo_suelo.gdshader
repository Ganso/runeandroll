shader_type canvas_item;

uniform vec4 surface_tint : source_color = vec4(0.55, 0.83, 0.85, 0.9);
uniform float strength = 0.36;
uniform float foot_uv = 0.95;

void fragment() {
	vec4 actor = COLOR;
	float depth = clamp((foot_uv - UV.y) / max(foot_uv, 0.001), 0.0, 1.0);
	float fade = 1.0 - smoothstep(0.02, 0.84, depth);
	COLOR = vec4(mix(actor.rgb, surface_tint.rgb, 0.35), actor.a * strength * fade);
}
