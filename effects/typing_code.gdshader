shader_type spatial;
render_mode unshaded, shadows_disabled;
// Code that types itself and scrolls up, on the server room's big monitor. The picture is a column of finished lines. What's
// left of each says how long the line is. tools/draw_code.py makes it, with the same numbers

uniform sampler2D code : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lengths : filter_nearest, repeat_enable;   // the same picture, as plain numbers: Low turns colours into light differently
const float LINES = 64.0;
const float WIDE = 64.0;     // letters in a line
const float ROWS = 18.0;     // on the screen
const float EACH = 1.7;      // seconds a line
const float FAST = 42.0;     // letters a second

void fragment() {
	float typed = TIME / EACH;
	float now = floor(typed);
	float since = (typed - now) * EACH;
	float y = UV.y * ROWS + now - ROWS + 0.5 + smoothstep(0.0, 0.15, since);   // in lines. The one being typed is at the bottom
	float line = floor(y);
	float x = UV.x * WIDE;
	vec3 letters = texture(code, vec2((1.0 + x) / (WIDE + 1.0), y / LINES)).rgb;
	float ends = round(textureLod(lengths, vec2(0.5 / (WIDE + 1.0), (now + 0.5) / LINES), 0.0).r * WIDE);
	float at = min(since * FAST, ends);
	float here = step(abs(line - now), 0.1);
	letters *= mix(step(line, now), step(x, at), here);
	float cursor = here * step(at, x) * step(x, at + 0.9) * step(abs(y - line - 0.5), 0.42);
	ALBEDO = (vec3(0.010, 0.022, 0.040) + here * vec3(0.012, 0.02, 0.03) + letters + cursor * 0.8) * 1.5;
}
