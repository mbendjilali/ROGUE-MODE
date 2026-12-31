shader_type canvas_item;
render_mode unshaded;
// ROGUE paroxysmique. Réservé à l'affrontement final : rien d'ici ne doit servir ailleurs dans le jeu.
// L'œil calme s'est déchiré de l'intérieur : sa pupille s'est fendue jusqu'à devenir une gueule, et son anneau d'ambre n'est plus que des éclats.
uniform float open = 1.;                  // 0 : l'œil calme ; 1 : le paroxysme
uniform float now = 0.;
uniform float shape = 0.;                 // 1 : la silhouette seule
uniform float pt = 3.;                    // un point, en unités

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .25) * .0625 + b2(g * .5) * .25 + b2(g); }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }

// Les langues de feu : angle, longueur, courbure, épaisseur. Lourdes d'un côté, longues de l'autre : jamais symétrique.
const vec4 TONGUE[11] = { vec4(-1.72, 330., .55, 62.), vec4(-1.12, 300., -.75, 54.), vec4(-.52, 470., -.55, 66.), vec4(.06, 430., .60, 50.), vec4(.55, 500., .55, 70.), vec4(1.10, 300., -.70, 56.),
	vec4(1.86, 290., .70, 60.), vec4(2.52, 450., -.62, 66.), vec4(3.05, 540., .42, 58.), vec4(3.62, 420., .70, 56.), vec4(4.05, 380., -.60, 58.) };
float mass(vec2 p, float t) {
	float r = mix(118., 204., open), d = length(p * vec2(1., .92)) - r;
	for (int i = 0; i < 11; i++) {
		vec4 q = TONGUE[i]; float a = q.x + .05 * sin(t * 1.3 + float(i) * 2.), far = q.y * open * (.94 + .06 * sin(t * 2.1 + float(i) * 1.7)), best = 1e4; vec2 was = vec2(0.);
		vec2 dir = vec2(cos(a), sin(a)), side = vec2(-dir.y, dir.x);
		for (int k = 0; k < 14; k++) {
			float u = float(k) / 13.; vec2 c = dir * (70. + u * far) + side * far * (q.z * .62 * u * u + .07 * sin(u * 7. - t * 3. + float(i)) * u);
			vec2 e = c - was; float v = clamp(dot(p - was, e) / max(dot(e, e), .01), 0., 1.);
			best = min(best, length(p - was - e * v) - (q.w * 1.25 * pow(1. - max(u - (1. - v) / 13., 0.), 1.15)) * open); was = c;
		}
		d = smin(d, best, 46.);
	}
	return d + (noise(p * .035 + vec2(0., t * 1.6)) - .5) * 24. * open * smoothstep(420., 180., length(p));
}
// La blessure : une fente, qui s'ouvre en bas en une gueule. Négatif dedans.
float slit(vec2 p) { float y = (p.y + 28.) / mix(66., 142., open), x = p.x + 7. * sin(p.y * .045) * open; return abs(y) > 1. ? 99. : abs(x) - mix(15., 25., open) * pow(1. - y * y, .8); }
float jaw(vec2 p, out float up, out float low) {
	float w = 158. * smoothstep(.25, 1., open), x = p.x / max(w, 1.), bow = sqrt(max(1. - x * x, 0.));
	up = 34. + 62. * x * x + 16. * x + 6. * sin(p.x * .07); low = 96. + 16. * x + 104. * bow * (.9 + .1 * sin(p.x * .03 + 1.));
	float out_ = abs(p.x) - w * .93, turn = p.x > 0. ? 1. : -1., rip = 96. + 16. * turn - out_ * (p.x > 0. ? .95 : .55) + 9. * (abs(fract(out_ / 26.) - .5) * 4. - 1.);     // les commissures, déchirées vers les tempes
	float tear = out_ < 0. || w < 1. ? 99. : abs(p.y - rip) - 13. * (1. - out_ / (p.x > 0. ? 74. : 52.));
	return abs(x) >= 1. ? tear : min(tear, max(up - p.y, p.y - low));
}
// Un croc : base, pointe ; ils ne sont ni alignés, ni de la même taille.
float fang(vec2 p, vec2 base, vec2 tip, float w) { vec2 d = tip - base; float u = dot(p - base, d) / dot(d, d); if (u < 0. || u > 1.) { return 9.; } vec2 s = p - base - d * u + vec2(9. * u * (1. - u) * sign(d.y), 0.); return length(s) - w * pow(1. - u, .7); }

void fragment() {
	vec2 g = floor(UV * vec2(1600., 900.) / pt), P = (g + .5) * pt - vec2(800., 430.); float by = bayer(g) - .5, t = floor(now * 10.) / 10.;
	vec3 c = vec3(.016, .008, .020); float d = mass(P, t), r = length(P), a = atan(P.y, P.x);
	// les regards : il en a plusieurs, et ils ne vont pas au même endroit
	float ray = 0., rim = 0.;
	for (int i = 0; i < 7; i++) {
		float to = -2.72 + float(i) * .897 + .12 * sin(t * .8 + float(i) * 2.4), w = .055 + .035 * h1(vec2(float(i), 4.)), e = abs(mod(a - to + PI, TAU) - PI);
		ray = max(ray, step(e, w)); rim = max(rim, step(abs(e - w) * r, 2.4));
	}
	c = mix(c, vec3(.30, .05, .09), ray * open * step(by + .5, .78 - r * .00038)); c = mix(c, vec3(1., .42, .42), rim * open * .8);
	c += vec3(.42, .02, .05) * open * floor(exp(-max(d, 0.) / 58.) * 6. + by) / 6.;
	for (float i = 0.; i < 90.; i++) {       // des braises, rouges et blanches, qui montent
		vec2 q = vec2(h1(vec2(i, 1.)) * 1600. - 800., mod(h1(vec2(i, 2.)) * 900. - t * (20. + 50. * h1(vec2(i, 3.))), 900.) - 430.); float s = h1(vec2(i, 5.)) < .2 ? 9. : 4.5;
		if (max(abs(P.x - q.x), abs(P.y - q.y)) < s * .5 * open) { c = h1(vec2(i, 6.)) < .28 ? vec3(1., .92, .88) : vec3(1., .16, .14); }
	}
	if (d < 0.) {
		float up, low, cut = slit(P), m = jaw(P, up, low), deep = clamp(-d / 150., 0., 1.);
		float heat = deep + .32 * (noise(vec2(a * 5., r * .018 - t * 1.4)) - .5) + by * .16;
		c = -d < 11. ? vec3(.36, .015, .07) : heat < .16 ? vec3(.62, .03, .08) : heat < .46 ? vec3(.88, .07, .10) : heat < .80 ? vec3(1., .20, .13) : vec3(1., .42, .20);
		c = mix(mix(vec3(.30, .08, .03), mix(vec3(1., .62, .22), vec3(1., .84, .46), smoothstep(110., 20., r + by * 30.)), step(11., -d)), c, smoothstep(0., .45, open));      // l'ambre du calme
		// l'image elle-même se déchire : des lignes de balayage manquantes
		float row = floor(P.y / 15.), gap = h1(vec2(row, 3.)), long_ = 60. + 150. * gap;
		if (open > .3 && mod(P.y, 15.) < 3.5 && gap > .30 && abs(P.x - 60. * (h1(vec2(row, 8.)) - .5)) < long_ * open) { c = vec3(.10, .0, .03); }
		if (cut < 13. * open || m < 11.) { c = vec3(.36, .015, .07); }
		if (cut < 0. || m < 0.) { c = vec3(.02, .0, .015); }
		if (cut < 0. && abs(P.x + 7. * sin(P.y * .045) * open) < 6. * open * (1. - pow(abs(P.y + 28.) / 142., 2.))) { c = vec3(.62, .03, .09); }      // au fond de la fente, quelque chose
		if (m < 5. && open > .5) {
			for (int i = 0; i < 9; i++) {
				float k = float(i), x = -136. + k * 34. + 10. * (h1(vec2(k, 1.)) - .5), u2, l2; jaw(vec2(x, 0.), u2, l2); float tall = min((l2 - u2) * .62, 40. + 56. * h1(vec2(k, 2.)));
				float f = min(fang(P, vec2(x, u2 - 5.), vec2(x + 12. * (h1(vec2(k, 3.)) - .5), u2 + tall), 11. + 6. * h1(vec2(k, 4.))), fang(P, vec2(x + 18., l2 + 5.), vec2(x + 14., l2 - tall * .8), 10. + 5. * h1(vec2(k, 7.))));
				if (f < 0. && abs(P.x) < 150.) { c = f > -3.5 ? vec3(.72, .52, .54) : vec3(1., .96, .92); }
			}
		}
	}
	// ce qui reste de l'œil calme : son anneau d'ambre, brisé, qui tourne encore autour de lui
	float ar = a + t * .10, sec = floor(ar / TAU * 13.), off = h1(vec2(sec, 9.)), R = mix(124., 262. + 90. * off, open), wide = mix(1., .30 + .42 * off, open);
	if (abs(r * cos((fract(ar / TAU * 13.) - .5) * TAU / 13. + (off - .5) * .7 * open) - R) < mix(4., 13. * (1. - 1.6 * abs(fract(ar / TAU * 13.) - .5) / max(wide, .1)), open) && abs(fract(ar / TAU * 13.) - .5) < wide * .5) { c = d < 0. || open < .5 ? vec3(1., .80, .38) : vec3(.86, .52, .20); }
	if (shape > .5) { c = d < 0. ? vec3(.88, .10, .12) : vec3(.02, .015, .03); float u, l; if (slit(P) < 0. || jaw(P, u, l) < 0.) { c = vec3(.02, .015, .03); } }
	COLOR = vec4(c, 1.);
}
