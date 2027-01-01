shader_type canvas_item;
// A gleam that sweeps across a large medal now and then: a broad band of light with a thin one behind it. See MedalPicture in hud.gd.

const float FIRST = 2.0;    // seconds from when the medal appears to the first one...
const float EVERY = 5.5;    // ...from one to the next...
const float TAKES = 1.0;    // ...and how long each takes

uniform float shown = 0.0;  // for how long the medal has been there

void fragment() {
	float along = (UV.x + UV.y * 0.45) / 1.45;
	float at = mix(-0.2, 1.35, shown < FIRST ? 0.0 : min(mod(shown - FIRST, EVERY) / TAKES, 1.0));
	float band = smoothstep(0.11, 0.0, abs(along - at)) + 0.6 * smoothstep(0.025, 0.0, abs(along - at + 0.16));
	float metal = mix(0.2, 1.0, smoothstep(0.15, 0.55, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1))));   // the dark lines stay dark
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 1.0, 0.96), min(band * 0.75 * metal, 1.0));
}
