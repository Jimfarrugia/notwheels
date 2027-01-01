shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// KITT's red light, sweeping from side to side along the eight lamps on its nose, with a tail that dies away. Laid over the lamps. Always
// drawn, fully clear when it's off, so that the first one doesn't freeze a race. See Dashboard in speed_effect.gd.

uniform float clock = 0.0;
uniform float strength = 0.0;

const float HALF = 0.046;       // how far from the middle it turns back
const float SWEEPS = 5.0;       // there and back, in the clock's 8 seconds. The sound in tools/build_sounds.py keeps time with it
const float LAMP = 0.013;       // from one to the next

varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.0006;
}

void fragment() {
	float now = clock * SWEEPS * TAU / 8.0;
	float here = acos(clamp(at.x / HALF, -0.98, 0.98));
	// How long ago it passed here, on the way there and on the way back, as an angle
	float passed = min(mod(now - here, TAU), mod(now + here, TAU));
	float comes = min(mod(here - now, TAU), mod(-here - now, TAU));
	float light = exp(-passed * 1.5) + exp(-comes * 7.0);
	float gap = abs(fract(at.x / LAMP + 0.5) - 0.5);      // 0 between two lamps
	light *= mix(1.0, smoothstep(0.03, 0.12, gap), 0.75) * strength;
	ALBEDO = vec3(5.5, 0.16, 0.06) * light + vec3(1.6, 0.7, 0.4) * light * light * light;
	ALPHA = smoothstep(0.0, 0.3, strength) * 0.85;     // so lamps it isn't at go dark
}
