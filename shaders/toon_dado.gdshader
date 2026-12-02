// The dice's look, the same as the characters' (tools/blender/toon.py): flat colour, one soft lilac band
// away from a key light on the left, and the silhouette outline added afterwards in 2D.
shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 base_color : source_color = vec4(0.96, 0.78, 0.24, 1.0);
uniform vec4 shadow : source_color = vec4(0.84, 0.78, 0.94, 1.0);
uniform vec3 light_dir = vec3(-0.65, 0.6, 0.45);

varying vec3 world_normal;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float lit = dot(normalize(world_normal), normalize(light_dir));
	// Facets catch a little more or less light, in two flat steps: the die reads as a solid.
	vec3 c = base_color.rgb * (lit > 0.05 ? (lit > 0.55 ? vec3(1.06) : vec3(0.97)) : shadow.rgb);
	ALBEDO = c;
}
