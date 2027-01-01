shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// A brake light on the back of the Snub Nose, and its halo. Always drawn, fully clear when it's off, so that the first one
// doesn't freeze a race. Lit, it hides the lamp behind it, which would turn it pink in the sun. See speed_effect.gd.

uniform float lit = 0.0;
const float LENS = 0.33;    // how much of the halo's radius the lamp itself takes up

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float lens = smoothstep(LENS, LENS * 0.85, r);
	float halo = pow(max(1.0 - r, 0.0), 2.0);
	ALBEDO = (vec3(3.2, 0.09, 0.04) * lens + vec3(1.1, 0.02, 0.0) * halo) * lit;
	ALPHA = lens * smoothstep(0.0, 0.2, lit);
}
