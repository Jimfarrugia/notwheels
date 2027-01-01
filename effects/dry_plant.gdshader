// The dry plants at Uluru: blades and domes that are dark at the root and pale at the tip. They don't move.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 root : source_color = vec3(0.35, 0.28, 0.15);
uniform vec3 tip : source_color = vec3(0.75, 0.66, 0.42);

varying float up;
varying float shade;

void vertex() {
	up = UV.y;
	shade = INSTANCE_CUSTOM.x;
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;   // lit as the whole plant is, not by the way a blade faces
	ALBEDO = mix(root, tip, up) * (0.72 + 0.4 * shade);
	ROUGHNESS = 1.0;
}
