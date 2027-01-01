shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// KITT's dashboard, shown on its rear window: three red voice bars over three panels, and buttons down both sides. Laid over the glass.
// Always drawn, fully clear when it's off, so that the first one doesn't freeze a race. See Dashboard in speed_effect.gd.

uniform float clock = 0.0;
uniform float strength = 0.0;
uniform sampler2D words : filter_linear_mipmap_anisotropic, repeat_disable;     // from tools/build_kitt_words.sh, which knows these places too

// High and Medium make bright things paler than Low does, and dark ones lighter
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float DIM = 1.0;
const float OFF = 0.03;         // how much of a light can still be seen when it's off
#else
const float DIM = 0.42;
const float OFF = 0.012;
#endif

varying vec3 at;
varying float up;

void vertex() {
	at = VERTEX;
	up = NORMAL.y;
	VERTEX += NORMAL * 0.0006;
}

// Inside a box, given by its left, top, right and bottom, with a soft edge
float box(vec2 p, vec4 b, vec2 soft) {
	vec2 inside = smoothstep(b.xy - soft, b.xy + soft, p) * (1.0 - smoothstep(b.zw - soft, b.zw + soft, p));
	return inside.x * inside.y;
}

void fragment() {
	// 0 to 1 across the glass and down it, inside its painted frame
	float down = (at.z + 0.097) / 0.194;
	vec2 p = vec2(at.x / mix(0.082, 0.094, down) * 0.5 + 0.5, down);
	vec2 soft = fwidth(p) * 0.6 + 0.0005;
	float beat = clock * TAU / 8.0;     // only whole turns of this fit the clock
	vec3 light = vec3(0.0);

	// The voice: louder and softer, with a pause now and then
	float talk = abs(sin(beat * 13.0) + 0.7 * sin(beat * 31.0 + 1.0) + 0.5 * sin(beat * 47.0 + 2.0)) * 0.85;
	talk = (0.2 + 0.8 * min(talk, 1.0) * smoothstep(-0.75, -0.35, sin(beat * 3.0) + 0.5 * sin(beat * 7.0))) * smoothstep(0.1, 0.8, strength);
	for (int i = 0; i < 3; i++) {
		float left = 0.275 + 0.16 * float(i);
		float tall = i == 1 ? talk : talk * (0.66 + 0.14 * sin(beat * 23.0 + float(i) * 2.0));
		float rows = (p.y - 0.265) / 0.048;     // from the middle
		float lit = 1.0 - smoothstep(tall * 5.0 - 0.3, tall * 5.0 + 0.3, floor(abs(rows)) + 0.5);
		float gap = smoothstep(0.06, 0.16, 0.5 - abs(fract(rows) - 0.5));
		light += vec3(4.2, 0.10, 0.05) * (OFF + lit) * gap * box(p, vec4(left, 0.03, left + 0.13, 0.50), soft);
	}

	// The panels: each one on by itself as it gets faster. At top speed the last two take turns
	float turns = mod(clock, 4.0);
	float last = smoothstep(0.85, 0.95, strength) * step(turns, 2.7);
	vec3 on = vec3(smoothstep(0.05, 0.1, strength) * (1.0 - smoothstep(0.4, 0.45, strength)), smoothstep(0.4, 0.45, strength) * (1.0 - last),
		last * (0.75 + 0.25 * sin(beat * 24.0)));
	float ink = texture(words, p).r;
	const vec3 PANELS[3] = {vec3(0.5, 2.6, 0.55), vec3(2.9, 2.3, 0.5), vec3(0.75, 0.85, 3.6)};
	for (int i = 0; i < 3; i++) {
		float top = 0.53 + 0.16 * float(i);
		light += PANELS[i] * (OFF + on[i]) * (1.0 - 0.93 * ink) * box(p, vec4(0.26, top, 0.74, top + 0.13), soft);
	}

	// The buttons, amber over red, which come on one after another and then blink in their own time
	for (int i = 0; i < 8; i++) {
		float row = float(i / 2);
		float left = i % 2 == 0 ? 0.03 : 0.79;
		float blink = mix(0.05, 1.0, smoothstep(-0.55, -0.45, sin(beat * float(5 + (i * 3) % 7) + float(i) * 2.4)));
		float shown = smoothstep(0.1 * float(i), 0.1 * float(i) + 0.1, strength) * blink;
		vec3 glow = i < 4 ? vec3(3.0, 1.15, 0.10) : vec3(3.2, 0.10, 0.06);
		light += glow * (OFF + shown) * (1.0 - 0.93 * ink) * box(p, vec4(left, 0.05 + 0.24 * row, left + 0.18, 0.23 + 0.24 * row), soft);
	}

	float glass = box(p, vec4(0.0, 0.0, 1.0, 1.0), soft) * step(0.3, up) * smoothstep(0.0, 0.25, strength);
	ALBEDO = (light * DIM + 0.002) * glass;
	ALPHA = glass;
}
