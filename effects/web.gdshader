// The spider's web on the track. It appears as the spider goes, from the back of the room towards the front.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D threads : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float laid = 1000.0;   // how far towards the front it reaches

varying float z;

void vertex() {
	z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float there = texture(threads, UV).a;
	ALBEDO = vec3(0.74, 0.75, 0.78);
	ROUGHNESS = 0.5;
	BACKLIGHT = vec3(0.3);
	ALPHA = there * 0.8 * (1.0 - smoothstep(laid - 0.3, laid, z));
}
