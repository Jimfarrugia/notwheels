// One layer of fur, drawn a little outside the skin. Hairs are dots that get thinner in each layer further out,
// so together they look like tapering strands. Vertex colour says how long the fur is there.
shader_type spatial;
render_mode cull_back, specular_disabled, shadows_disabled;

uniform sampler2D coat : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float out_ : hint_range(0, 1);
uniform float hair_length = 0.075;
uniform float hairs = 520.0;

varying float grown;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	grown = COLOR.r;
	vec3 down = (vec4(0.0, -1.0, 0.0, 0.0) * MODEL_MATRIX).xyz;
	VERTEX += (NORMAL + down * 0.45 * out_) * hair_length * grown * out_;
}

void fragment() {
	vec2 at = UV * hairs;
	vec2 cell = floor(at);
	float tall = 0.35 + 0.65 * hash(cell);
	float thick = 0.62 * (1.0 - out_ / tall);
	vec2 root = vec2(hash(cell + 7.1), hash(cell + 3.7)) * 0.4 + 0.3;
	if (grown < 0.06 || out_ > tall || distance(fract(at), root) > thick) {
		discard;
	}
	ALBEDO = texture(coat, UV).rgb * mix(0.72, 1.12, out_);
	ROUGHNESS = 1.0;
}
