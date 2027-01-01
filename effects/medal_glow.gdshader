shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// The glow behind a large medal, of the same kind as the one round a trophy: see halo.gdshader, and MedalPicture in hud.gd.

uniform vec3 shine : source_color = vec3(1.0);
uniform float rays = 0.6;   // how much of it is beams
const float TURNS = 0.175;   // how fast they go round, clockwise: once in 36 seconds. The same in halo.gdshader

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) - TIME * TURNS;
	float beams = 0.5 + 0.25 * sin(a * 9.0) + 0.25 * sin(a * 14.0);
	float soft = pow(max(1.0 - r, 0.0), 1.6) * mix(1.0, 0.35 + 1.3 * beams, rays * smoothstep(0.1, 0.5, r));
	COLOR = vec4(shine * soft, min(soft * 0.4, 1.0));
}
