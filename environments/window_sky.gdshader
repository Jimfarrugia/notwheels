shader_type sky;
// Panorama outside the windows: softened colour and a capped sun, so floor reflections stay natural.
uniform sampler2D panorama : filter_linear, source_color, hint_default_black;
uniform float energy = 3.0;
uniform float grey : hint_range(0.0, 1.0) = 0.4;
uniform float cap = 6.0;

void sky() {
	vec3 c = min(texture(panorama, SKY_COORDS).rgb, vec3(cap));
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(1.04, 1.0, 0.95), grey);
	COLOR = c * energy;
}
