shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Le décor en volume posé à l'écran, les ampoules, les fenêtres, puis MODE 4 : celle du jeu (mode4.gdshaderinc).
uniform sampler2D relief : filter_nearest, repeat_disable;
uniform sampler2D panes : filter_linear, repeat_disable;
uniform vec2 slip;
uniform float time;
uniform int nl;
uniform vec4 bulb[6];                     // à l'écran : x, y, éclat
uniform vec2 body[7];
uniform vec2 look;
uniform float alive = 1.;
uniform float gone = 0.;
uniform float danger = 0.;
uniform float burst = 0.;
uniform float process = 0.;
uniform float wild = 1.;
uniform float wink = 1.;
uniform float mood = 0.;
uniform float covered = 0.;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
#include "res://shaders/mode4.gdshaderinc"
void fragment() {
	vec2 P = UV * vec2(1600., 900.);
	vec3 c = texture(relief, (floor((P + slip) / 3.) + .5) / vec2(536., 302.)).rgb;
	for (int i = 0; i < nl; i++) {
		float q = length(bulb[i].xy - P), r = length(bulb[i].xy - P + vec2(4., 5.));
		c += vec3(1., .62, .28) * .34 * exp(-max(q - 15., 0.) / 16.);
		c = mix(c, vec3(.16, .12, .14), smoothstep(24., 22.6, q));
		c = mix(c, mix(vec3(1., .72, .36), vec3(1.25, 1.12, .92), smoothstep(16., 2., r)), smoothstep(17.6, 16.2, q));
	}
	vec4 w = texture(panes, UV);
	c = mix(c, w.rgb / max(w.a, .001), w.a);
	c = her(c, P, covered);
	COLOR = vec4(c, 1.);
}
