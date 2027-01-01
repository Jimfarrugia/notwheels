shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soft glow round a trophy, facing the camera. It stands behind all the trophies, so it never bleaches the metal. See showcase.gd.

uniform vec3 shine = vec3(1.0);     // light, not paint: this can go above 1
uniform float rays = 0.0;           // how much of it is beams
const float TURNS = 0.175;          // how fast they go round, clockwise: once in 36 seconds. The same in medal_glow.gdshader
uniform float middle = 0.5;         // how high up its middle is, as it fades out before the floor

uniform float behind = 0.3;         // how far

varying float height;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float far = distance(at, CAMERA_POSITION_WORLD);
	at += (at - CAMERA_POSITION_WORLD) / far * behind;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0) + vec4(VERTEX.xy * (far + behind) / far, 0.0, 0.0);   // looks as wide from there
	height = (INV_VIEW_MATRIX * seen).y - MODEL_MATRIX[3].y + middle;
	VERTEX = seen.xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) - TIME * TURNS;
	float beams = 0.5 + 0.25 * sin(a * 9.0) + 0.25 * sin(a * 14.0);
	float soft = pow(max(1.0 - r, 0.0), 2.3) * mix(1.0, 0.35 + 1.3 * beams, rays * smoothstep(0.1, 0.5, r));
	soft *= smoothstep(0.0, 0.3, height);
	ALBEDO = shine * soft;
	ALPHA = min(soft * 0.4, 1.0);       // over a sunny floor, light alone would only turn it white
}
