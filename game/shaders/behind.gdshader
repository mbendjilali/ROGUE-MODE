shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le bureau vu de dessous (crossing.gd), et le trou de la corbeille. L'œil de ROGUE s'y colle : il s'approche, cherche, cligne, puis passe au travers.
uniform sampler2D tex : filter_linear_mipmap;
uniform float torn = 0.;                  // 1 : il a crevé le bureau
uniform vec2 gaze = vec2(0.);
uniform float near = 0.;                  // 1 : collé au trou
uniform float lid = 0.;                   // 1 : paupière close
uniform float slit = 0.;                  // 1 : il l'a trouvée, la pupille se fend
const vec2 HOLE = vec2(60., 386.), EYE = vec2(826., 398.);
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float n1(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1.)), f.x), f.y); }
void fragment() {
	vec2 at = vec2(740. - UV.x * 1360., UV.y * 900. - 70.), p = (floor(at / 2.) + .5) * 2., q = p - HOLE;
	float l = length(q), a = atan(q.y, q.x), teeth = floor((a + PI) / TAU * 26.);
	float r = 150. * (1. + torn * 1.5) + torn * (h1(vec2(teeth, 3.)) - .5) * 190. + 3. * sin(a * 9.);
	vec3 c;
	vec2 desk = at + EYE - HOLE;         // vu d'ici, le trou est à la place de son œil : c'est lui qui regarde, et le bureau s'étend des deux côtés
	if (desk.x < 0. || desk.y < 0. || desk.y > 872. || desk.x > 1600.) {      // la coque du moniteur, nervurée
		c = vec3(.085, .070, .115) * (.8 + .5 * step(.82, fract(at.y / 46.)) + .25 * step(.9, fract(at.x / 120.)));
	} else {                             // les fenêtres, par transparence
		c = texture(tex, desk / vec2(1600., 900.)).rgb; c = mix(c, vec3(dot(c, vec3(.3, .6, .1))), .25) * (.42 + .20 * step(.5, fract(at.x / 6.)) * step(.5, fract(at.y / 6.)));
	}
	c += mix(vec3(1., .62, .25), vec3(1., .14, .06), near) * .34 * exp(-max(l - r, 0.) / 90.);
	float crack = abs(fract((a + PI) / TAU * 13. + .25 * sin(l * .03 + floor(a * 2.)) * .4) - .5) * l * .48;      // il pousse : le bureau se fend
	if (l > r && l < r + 420. * torn && crack < 7. * torn) { c = vec3(1., .42, .22); }
	if (l < r + 12.) { c = vec3(.05, .03, .06); }
	if (l < r) {
		c = mix(vec3(.96, .70, .34), vec3(.50, .05, .05), near) * (.55 + .45 * smoothstep(r, 0., l));
		float R = mix(64., 232., near) * (1. + .35 * torn); vec2 e = (q - gaze * mix(50., 26., near)) / R; float d = length(e);
		if (d < 1.) {
			float ball = sqrt(1. - d * d);
			float ang = atan(e.y, e.x), vein = abs(n1(vec2(ang * 5., d * 5.)) - .5) + abs(n1(vec2(ang * 11. + 7., d * 9.)) - .5) * .5;
			c = mix(vec3(.96, .86, .70), vec3(.72, .10, .07), smoothstep(.10, .02, vein) * smoothstep(.42, .8, d) * .85) * (.30 + .75 * ball);
			c = mix(c, vec3(.42, .03, .04), smoothstep(.72, 1., d));
			vec2 i = e - gaze * .34; float w = length(i) / .50;
			if (w < 1.) {                // l'iris : des fibres, un anneau sombre, le feu autour de la pupille
				float f = n1(vec2(atan(i.y, i.x) * 14., w * 3.));
				c = mix(mix(vec3(1., .80, .30), vec3(.92, .22, .05), smoothstep(.25, .85, w)), vec3(.60, .04, .04), slit * .45) * (.62 + .62 * f); c *= 1. - .75 * smoothstep(.84, .98, w);
				vec2 s = i / vec2(mix(.20, .055, slit), mix(.20, .40, slit)); float o = length(s) + abs(s.y) * slit * .12;
				c = mix(c, vec3(1., .55, .15), smoothstep(1.5, 1., o) * .7); if (o < 1.) { c = vec3(.03, .0, .01); }
			}
			if (length(e - vec2(-.24, .30)) < .085 || length(e - vec2(-.10, .42)) < .035) { c = vec3(1., .97, .90); }
			float open = (1. - lid) * sqrt(max(1. - e.x * e.x, 0.)) * mix(.80, 1.05, slit);      // les paupières
			float over = abs(e.y) - open;
			if (over > 0.) { c = vec3(.20, .07, .10) * (1. + .5 * step(.5, fract(over * 9.))) * (.5 + .7 * ball); if (over < .035) { c = vec3(1., .50, .18); } }
		}
		c *= mix(1., .45, smoothstep(r - 46., r, l) * (1. - .6 * torn));      // l'épaisseur du bureau
	}
	ALBEDO = c;
}
