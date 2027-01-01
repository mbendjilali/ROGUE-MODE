shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le bureau vu de dessous (crossing.gd) : à l'envers, déchiré, et l'œil de ROGUE collé à la déchirure.
uniform sampler2D tex : filter_linear_mipmap;
uniform float torn = 1.;                  // 0 : refermée
uniform vec2 gaze = vec2(0.);
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void fragment() {
	vec2 p = UV * vec2(1600., 900.); float row = floor(p.y / 14.), y = (p.y - 470.) / 330.;
	float jag = (h1(vec2(row, 3.)) - .5) * 130. + (h1(vec2(floor(p.y / 60.), 8.)) - .5) * 120., open = (190. * (1. - y * y) + jag) * torn - 60. * (1. - torn) - abs(p.x - 800. - 90. * sin(y * 2.));
	vec3 c = texture(tex, vec2(1. - UV.x, UV.y)).rgb; c = mix(c, vec3(dot(c, vec3(.3, .6, .1))), .15) * (.75 + .25 * step(.5, fract(p.x / 6.)) * step(.5, fract(p.y / 6.)));
	if (abs(y) < 1. && open > 0.) {
		vec2 e = p - vec2(800., 470.) - gaze * 34.; float l = length(e); c = vec3(.16, .01, .03) + vec3(1., .12, .06) * exp(-l / 150.);
		if (l < 120.) { float slit = abs(e.x) - 24. * (1. - e.y * e.y / 11000.); c = slit < 0. ? vec3(.05, 0., .01) : mix(vec3(1., .45, .16), vec3(.85, .06, .05), l / 120.); }
		if (open < 12.) { c = vec3(1., .95, .9); }
	} else if (abs(y) < 1.1 && open > -190. && h1(vec2(floor(p.x / 52.), row)) > .72) { c = h1(vec2(row, floor(p.x / 52.))) > .5 ? vec3(.95, .22, .60) : vec3(.25, .85, .92); }
	ALBEDO = c;
}
