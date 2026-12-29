shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Première passe : le bureau, les ombres, les fenêtres, les failles et MIA, en coordonnées logiques 1600 x 900.

uniform vec2 res;                       // taille réelle de l'image, en pixels
uniform vec2 lamp;
uniform float time;
uniform float danger;
uniform float wink;                     // ouverture des yeux
uniform float gone;                     // aspirée par la sortie
uniform float openk;                    // ouverture de la faille de sortie
uniform float alive;
uniform float burst;
uniform int nb;
uniform vec4 box[8];                    // fenêtres : x, y, largeur, hauteur
uniform vec4 info[8];                   // hauteur t, emplacement dans l'atlas, survol, 2 = antivirus
uniform int nc;
uniform vec4 cel[4];                    // cellules : x, y, éclairée
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform sampler2D desk : filter_linear, repeat_disable;
uniform sampler2D reach : filter_linear, repeat_disable;
uniform vec2 body[7];
uniform vec2 look;
uniform vec4 ga;                        // faille d'entrée
uniform vec4 gb;                        // faille de sortie
uniform vec3 ghost;                     // où ira-t-elle ? x, y, présence
uniform vec3 scan;                      // faisceau : x, présence, avancement

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * .5 + noise(p * 2.1 + 7.) * .27 + noise(p * 4.3 + 3.) * .15 + noise(p * 8.7) * .08; }
float sb(vec2 p, vec4 b, float r) {      // distance signée à un rectangle arrondi
	vec2 q = abs(p - b.xy - b.zw * .5) - b.zw * .5 + r;
	return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
}
// Les textes sont peints deux fois trop grands : quatre lectures évitent qu'ils scintillent une fois réduits.
vec4 soft4(sampler2D t, vec2 uv, vec2 texel, float foot) {
	vec2 o = texel * .25 * max(foot, 0.);
	return .25 * (texture(t, uv + o) + texture(t, uv - o) + texture(t, uv + vec2(o.x, -o.y)) + texture(t, uv + vec2(-o.x, o.y)));
}
// Distance signée à l'ombre : le long du rayon vers la lampe, la distance à une fenêtre est convexe.
// Même règle que box_shade dans logic.gd : changer l'un oblige à changer l'autre.
vec2 shade_of(vec2 P, vec4 b, float t) {
	float a = 1. / (1. + t), c = 1.;
	vec2 D = P - lamp;
	for (int i = 0; i < 9; i++) {
		float m = mix(a, c, .34), n = mix(a, c, .66);
		if (sb(lamp + D * m, b, 4.) < sb(lamp + D * n, b, 4.)) { c = n; } else { a = m; }
	}
	float u = (a + c) * .5;
	return vec2(sb(lamp + D * u, b, 4.) / u, 1. / u - 1.);
}
// Papier peint : de grands plis d'étoffe, aubergine et braise. Toujours plus clairs qu'une ombre.
float fold(vec2 u) {
	float w = noise(u * 1.15 + vec2(3., 8.)) * 1.5 + noise(u * 2.3) * .45;
	float a = u.x * .62 + u.y * 1.25 + w * .62;
	float s = abs(fract(a * .82) - .5) * 2.;
	return s * s * (3. - 2. * s) * .75 + .25 * noise(vec2(a * 5., w));
}
vec3 wall(vec2 P, out vec2 n) {
	vec2 u = P / 900.;
	float h = fold(u), e = .006;
	n = vec2(fold(u + vec2(e, 0.)) - h, fold(u + vec2(0., e)) - h) / e * -.30;
	float g = clamp(u.x * .36 + (1. - u.y) * .30 + h * .34, 0., 1.);
	vec3 c = mix(vec3(.42, .22, .36), vec3(.62, .33, .38), smoothstep(.10, .55, g));
	c = mix(c, vec3(.86, .55, .38), smoothstep(.45, .95, g));
	c = mix(c, vec3(.95, .80, .66), .45 * smoothstep(.72, 1., h));
	return c * (.93 + .10 * noise(P * .35));
}
// Une faille : le noir ronge l'image par blocs, depuis le bord.
float rift(vec2 P, vec4 r, float k, out float fr) {
	vec2 c = r.xy + r.zw * .5;
	bool side = r.w > r.z || r.x < 1. || r.x > 1500.;
	float along = side ? abs(P.y - c.y) / (r.w * .5) : abs(P.x - c.x) / (r.z * .5);
	float deep = side ? (r.x < 1. ? P.x : 1600. - P.x) / r.z : (r.y < 100. ? P.y - 36. : 900. - P.y) / r.w;
	float T = floor(time * 9.), b1 = h1(floor(P / vec2(26., 9.)) + T * .37), b2 = h1(floor(P / vec2(9., 9.)) + floor(T * .5) * 1.7);
	float lim = (1.12 - along * along * .75) * k + (b1 - .5) * .55 + (b2 - .5) * .28;
	fr = step(deep, lim + .10 + .35 * step(.86, b1)) * step(along, 1.45) * step(0., deep);
	return step(deep, lim) * step(along, 1.35) * step(0., deep);
}

void fragment() {
	vec2 P = UV * vec2(1600., 900.);
	vec2 n;
	vec3 alb = wall(P, n);
	vec4 dk = soft4(desk, UV, 1. / vec2(2400., 1350.), 2400. / res.x);
	alb = mix(alb, dk.rgb / max(dk.a, .001), dk.a);
	n *= 1. - dk.a;
	float bar = step(P.y, 36.);

	// lumière et ombres
	float sd = 1e5, wide = 0.;
	for (int i = 0; i < nb; i++) {
		vec2 s = shade_of(P, box[i], info[i].x);
		if (s.x < sd) { sd = s.x; wide = s.y; }
	}
	vec2 D = lamp - P;
	float d = length(D), soft = 2. + 13. * wide, sh = max(smoothstep(-soft, 3., sd), bar);
	float at = 1. / (1. + pow(d / 640., 2.)), wrap = clamp(.94 + .42 * dot(n, D / max(d, 1.)), .72, 1.4);
	vec3 warm = mix(vec3(1., .74, .50), vec3(1., .90, .74), at);
	vec3 L = mix(warm * (.36 + .84 * at) * wrap * sh, vec3(.80, .74, .70), bar);
	float rc = texture(reach, UV).r;
	vec3 c = alb * (mix(vec3(.060, .060, .105), vec3(.170, .085, .250), smoothstep(.2, .8, rc)) + L);
	c += warm * .11 * exp(-pow((sd - 1.) / 2., 2.)) * (.35 + at) * step(36., P.y);
	c += vec3(.46, .22, .70) * .075 * smoothstep(.4, 1., rc) * smoothstep(.56, .74, noise(vec2(P.x * .04, P.y * .16) + vec2(time * .5, floor(time * 6.)))) * (1. - sh);
	if (scan.y > .0) {
		float bq = P.x - scan.x, g = exp(-pow(bq / 7., 2.)) * 1.1 + exp(-abs(bq) / 34.) * .40 + step(bq, 0.) * exp(bq / 150.) * .22;
		c += vec3(.42, .95, .82) * g * scan.y * (.8 + .35 * h1(vec2(floor(P.y / 4.), floor(time * 30.)))) * step(36., P.y);
	}

	// cellules solaires
	for (int i = 0; i < nc; i++) {
		vec2 q = P - cel[i].xy;
		float b = sb(P, vec4(cel[i].xy - 27., 54., 54.), 6.), k = cel[i].z;
		vec2 g = abs(fract((q + 24.) / 16.) - .5);
		float line = smoothstep(.40, .46, max(g.x, g.y));
		vec3 s = mix(vec3(.07, .11, .24), vec3(.60, .66, .70), line * .55);
		s = s * (.45 + 1.3 * k) + k * vec3(.95, .55, .22) * (.16 + .20 * smoothstep(.2, .9, fract((q.x + q.y) / 110. - time * .35)));
		s = mix(vec3(.72, .62, .56), s, step(b, -4.));
		c = mix(c, s, smoothstep(1., -1., b));
		c += mix(vec3(.55, .05, .06) * (.5 + .5 * sin(time * 7.)), vec3(1., .58, .24) * .5, k) * exp(-max(b, 0.) / 13.) * step(0., b) * .55;
	}

	// fenêtres
	for (int i = 0; i < nb; i++) {
		vec4 b = box[i];
		float q = sb(P, b, 8.);
		c *= 1. - .38 * exp(-max(q, 0.) / 9.) * step(0., q);
		if (q < .8) {
			vec2 f = P - b.xy, tl = vec2(mod(info[i].y, 2.), floor(info[i].y / 2.)) * vec2(720., 520.);
			vec4 t = soft4(atlas, (tl + f * 2. + 1.) / 2048., vec2(1. / 2048.), 3200. / res.x);
			vec2 w = lamp - P;
			float dd = length(w), aw = 1. / (1. + pow(dd / 600., 2.));
			vec3 k = t.rgb * (vec3(.44, .40, .44) + vec3(1., .90, .80) * (.18 + .48 * aw));
			vec2 g = vec2(sb(P + vec2(1., 0.), b, 8.) - sb(P - vec2(1., 0.), b, 8.), sb(P + vec2(0., 1.), b, 8.) - sb(P - vec2(0., 1.), b, 8.)) * .5;
			k += vec3(1., .74, .48) * exp(-pow((q + 1.2) / 1.5, 2.)) * max(dot(g, w / max(dd, 1.)), 0.) * (.30 + .9 * aw);
			if (info[i].w > 1.5) {       // barre d'avancement de l'antivirus
				vec4 br = vec4(20., b.w - 46., b.z - 40., 22.);
				vec2 e = f - br.xy;
				if (e.x > 0. && e.y > 0. && e.x < br.z && e.y < br.w) {
					float fl = step(e.x / br.z, scan.z) * step(.18, fract(e.x / 14.));
					k = mix(vec3(.05, .10, .09), mix(vec3(.20, .62, .52), vec3(.95, .25, .12), step(.8, scan.z) * (.5 + .5 * sin(time * 18.))), fl);
				}
			}
			k += vec3(.42, .95, .82) * .16 * exp(-pow((P.x - scan.x) / 16., 2.)) * scan.y;
			k += vec3(1., .42, .18) * .6 * info[i].z * exp(-pow((q + 1.4) / 1.8, 2.));
			c = mix(c, k, smoothstep(.8, -.6, q));
		}
	}

	// failles
	float f1, f2;
	float r1 = rift(P, ga, .86, f1);
	float r2 = rift(P, gb, .25 + .72 * openk, f2);
	float ch = h1(floor(P / vec2(26., 9.)) + floor(time * 9.));
	vec3 fc = ch < .33 ? vec3(.85, .10, .30) : (ch < .66 ? vec3(.10, .55, .75) : vec3(.55, .20, .85));
	c = mix(c, fc * .8, (f1 - r1) * .55);
	c = mix(c, mix(vec3(.45, .05, .08), fc * 1.25, openk), (f2 - r2) * (.45 + .45 * openk));
	vec3 vo = vec3(.012, .006, .018) + .05 * step(.93, h1(floor(P / vec2(5., 3.)) + floor(time * 14.)));
	c = mix(c, vo, max(r1, r2));

	// MIA : une fumée d'encre, découpée par le balayage de l'écran
	float row = floor(P.y / 7.), jit = step(.90 - .35 * danger - .5 * burst, h1(vec2(row, floor(time * 11.))));
	vec2 B = P + vec2((h1(vec2(row, floor(time * 11.) + 5.)) - .5) * jit * (24. + 40. * (danger + burst)), 0.);
	float m = 1e5, wob = fbm(B * .042 + vec2(time * .5, time * .9));
	for (int i = 0; i < 7; i++) {
		float r = (25. - float(i) * 2.9) * alive * (1. - gone), q = length((B - body[i]) * vec2(1., .92)) - r, h = clamp(.5 + .5 * (q - m) / 16., 0., 1.);
		m = mix(q, m, h) - 16. * h * (1. - h);
	}
	m += (wob - .5) * (17. + 14. * danger);
	float over = 0.;
	for (int i = 0; i < nb; i++) { if (sb(body[0], box[i], 8.) < -4.) { over = 1.; } }
	float a = smoothstep(3., -6., m) * mix(1., .80, over);
	c = mix(c, mix(vec3(.016, .008, .022), vec3(.42, .08, .03), danger * .7), a * step(.02, alive));
	float rim = exp(-pow((m - 1.) / 3., 2.)) * alive * (1. - gone);
	c += mix(vec3(.34, .17, .52), vec3(1., .34, .08), danger) * rim * (.30 + .25 * over);
	c += vec3(1., .40, .12) * danger * .45 * exp(-max(m, 0.) / 16.) * step(0., m) * alive;
	vec2 eye = body[0] + look * 7. + vec2(0., -4.);
	for (int s = -1; s <= 1; s += 2) {
		vec2 v = B - eye - vec2(float(s) * 7.5, 0.);
		float q = length(v / vec2(2.3, max(4.6 * wink, .6)));
		c += (vec3(1., .90, .76) * smoothstep(1.25, .6, q) * 1.1 + vec3(.9, .6, .45) * .22 * exp(-length(v) / 5.)) * alive * (1. - gone);
	}

	// où ira-t-elle quand tout s'arrêtera ?
	if (ghost.z > .01) {
		vec2 G = P - ghost.xy;
		float an = atan(G.y, G.x), gq = length(G) + 4. * sin(an * 6. + time * 3.);
		c += vec3(.62, .36, .95) * ghost.z * (.55 * exp(-pow((gq - 25.) / 2.2, 2.)) * step(.35, fract(an * 1.9 + time * .5)) + .10 * smoothstep(26., 8., gq));
		for (int s = -1; s <= 1; s += 2) {
			c += vec3(.9, .75, 1.) * .45 * ghost.z * smoothstep(1.3, .6, length((G - vec2(float(s) * 7.5, -4.)) / vec2(2.2, 4.4)));
		}
	}
	COLOR = vec4(c, 1.);
}
