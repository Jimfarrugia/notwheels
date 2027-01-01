// The washer's suds on the floor and the track. They creep from the washer towards the front, and later fizz away.
// Fine froth with big clear bubbles in it, and a wet film round the edge. Drawn before everything else that's see-through, and it
// hides what's behind it, so nothing has to be sorted. See scripts/suds.gd.
shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform sampler2D bubbles : filter_linear_mipmap, repeat_enable;   // which way they lean, a number for each, and how high they are
uniform float laid = 1000.0;   // how far towards the front they have come, in z
uniform float gone = 0.0;      // from 0 to 1 as they fizz away

varying float foam;   // how much there is here. Below 0 is none

void vertex() {
	float z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	foam = UV2.x - 1.8 * smoothstep(laid - 1.3, laid, z) - 1.8 * gone;
	VERTEX.y += UV2.y * smoothstep(0.0, 0.75, foam) + 0.005;   // as in Suds.heap(), and the film lies just clear of the floor
}

void fragment() {
	if (foam < 0.0) {
		discard;
	}
	vec4 big = texture(bubbles, UV * 0.55);
	vec4 small = texture(bubbles, UV * 1.25 + 0.37);
	float clear = smoothstep(0.4, 0.5, big.a) * smoothstep(0.1, 0.4, foam);   // only the biggest stand out of the froth
	vec4 bubble = mix(small, big, clear);
	float froth = smoothstep(0.05, 0.4, foam + (bubble.a - 0.3) * 0.3);   // the rest is film
	vec2 lean = (bubble.xy * 2.0 - 1.0) * froth;
	float rim = dot(lean, lean);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(lean.x, 0.0, lean.y, 0.0)).xyz * mix(0.8, 1.1, clear));
	vec3 rainbow = 0.5 + 0.5 * cos(6.283 * (rim * 0.9 + bubble.z + UV.x * 0.3 + vec3(0.0, 0.33, 0.67)));
	vec3 pearl = mix(vec3(0.50, 0.68, 0.80), vec3(0.76, 0.87, 0.93), smoothstep(0.1, 0.8, rim));
	float window = clear * froth * (1.0 - smoothstep(0.12, 0.2, length(NORMAL.xy - vec2(-0.3, 0.55))));   // reflected in each big one
	ALBEDO = mix(pearl, rainbow, (0.12 + 0.28 * clear) * rim);
	EMISSION = vec3(0.7) * window + pearl * 0.08 * froth * (1.0 - clear);   // light goes round inside froth
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = max(mix(0.2, mix(0.62 + 0.35 * sqrt(rim), 0.3 + 0.6 * rim * rim, clear), froth), window);
}
