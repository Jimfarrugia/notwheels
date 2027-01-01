shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, fog_disabled;
// Lights up the Great Scoot's cables and coils, laid over whatever they're made of. Drawn twice: once as the tube itself, and once
// fatter and fainter as its halo, because Low has next to none of its own. The Tour Bus's neon sign too. See speed_effect.gd.

uniform float lit = 0.0;
uniform float grow = 0.0006;    // how far outside the cable it's drawn
uniform float cover = 0.9;      // how much it hides what's behind
uniform vec3 core = vec3(1.0);  // light, not paint: these can go above 1
uniform vec3 edge = vec3(1.0);
uniform bool clamped = true;    // held by the Great Scoot's clamps

// The clamps that hold them stay dark: how far back each one is from the middle of WiresL and WiresR, as in blender/great_scoot.py
const float CLAMPS[4] = {-0.2317, -0.0767, 0.0433, 0.1583};

varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX = (VERTEX + NORMAL * grow) * step(0.004, lit);
}

void fragment() {
	float bare = clamped ? smoothstep(0.113, 0.110, abs(at.x)) : 1.0;   // the ends of the coils
	if (clamped && at.y < -0.005) {                                // the cables over the roof have none
		for (int i = 0; i < 4; i++) {
			bare *= smoothstep(0.0112, 0.0125 + grow * 0.5, abs(at.z - CLAMPS[i]));
		}
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = clamped || cover == 0.0 ? 0.0 : 0.55;   // the sign's strokes meet end to end, and would have dark seams there
	float body = bare * lit * mix(rim, 1.0, smoothstep(0.0, 0.9, facing));
	ALBEDO = mix(edge, core, facing * facing) * body;
	ALPHA = body * cover;
}
