// The washer's suds on the floor and the track. They creep from the washer towards the front, and later fizz away.
// Solid, so nothing has to be sorted: where there's no foam, nothing is drawn. See scripts/suds.gd.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bubbles : filter_linear_mipmap, repeat_enable;   // which way they face, and how high they are
uniform float laid = 1000.0;   // how far towards the front they have come, in z
uniform float gone = 0.0;      // from 0 to 1 as they fizz away

varying float foam;   // how much there is here. Below 0 is none

void vertex() {
	float z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	foam = UV2.x - 1.8 * smoothstep(laid - 1.3, laid, z) - 1.8 * gone;
	VERTEX.y += UV2.y * sqrt(clamp(foam, 0.0, 1.3));
}

void fragment() {
	vec4 big = texture(bubbles, UV * 0.8);
	vec4 small = texture(bubbles, UV * 2.3 + 0.37);
	float high = big.a * 0.6 + small.a * 0.4;
	if (foam + (high - 0.6) * 0.3 < 0.04) {
		discard;
	}
	vec2 lean = (big.xy - 0.5) * 1.1 + (small.xy - 0.5) * 0.8;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(lean.x, 0.0, lean.y, 0.0)).xyz);
	ALBEDO = mix(vec3(0.62, 0.74, 0.86), vec3(0.95, 0.97, 0.99), smoothstep(0.1, 0.65, high));
	ROUGHNESS = 0.3;
	SPECULAR = 0.45;
	BACKLIGHT = vec3(0.25, 0.27, 0.3);
}
