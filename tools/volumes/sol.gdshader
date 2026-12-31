shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le sol de la forêt et ce qui en dépasse, en vrais volumes. Les couleurs viennent du circuit peint par board.gd, comme dans le jeu ;
// lampes et ombres suivent scene.gdshaderinc, plus les marches (stair, même calcul que regles.gd).
// UV : le point du circuit à lire. CUSTOM0 : nature (0 sol, 1 marche, 2 flanc, 3 dessus, 4 feuillage, 5 câbles, 6 tranche d'une crevasse),
// hauteur dans l'objet (0 à 1), hauteur du sol à son pied, rayon.
uniform sampler2D board : filter_nearest, repeat_disable;
uniform sampler2D board_is : filter_nearest, repeat_disable;
uniform sampler2D life : filter_nearest, repeat_disable;
uniform vec2 life_at;
uniform vec2 world_size = vec2(4800., 2700.);
uniform vec2 here;                        // coin de l'écran sur la carte
uniform float now;
uniform vec3 ambient = vec3(.30, .37, .58);
uniform float bulb_z = 72.;
uniform int nl;
uniform vec4 light[6];                    // x, y, portée, hauteur de l'ampoule
uniform int nb;
uniform vec4 box[8];
uniform int np;
uniform vec4 prop[36];                    // x, y, rayon, hauteur de son sol
uniform int nt;
uniform vec4 step_at[48];                 // une marche : a, b
uniform vec2 step_z[48];                  // hauteur de son bord en a, en b
uniform vec3 body;                        // MODE 4
uniform vec2 her_at;                      // …dans l'image, en points
uniform float probe = 0.;                 // 1 : pour la vérification, éclairé ou non, sans décor
const float FAR = 50.;
const float INSET = 9.;

varying flat vec4 is;
varying vec3 at;
varying vec3 nor;
varying vec2 g;
varying float tall_;                      // à part : « is » n'est pas interpolé d'un coin à l'autre

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float b2(vec2 p) { p = floor(p); return fract(p.x * .5 + p.y * p.y * .75); }
float bayer(vec2 p) { return b2(p * .5) * .25 + b2(p); }
float sb(vec2 p, vec4 b, float r) { vec2 q = abs(p - b.xy - b.zw * .5) - b.zw * .5 + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }
float shade_of(vec2 P, vec2 from, vec4 b, float t) {
	float a = 1. / (1. + t), c = 1.; vec2 D = P - from;
	for (int i = 0; i < 9; i++) { float m = mix(a, c, .34), n = mix(a, c, .66); if (sb(from + D * m, b, 4.) < sb(from + D * n, b, 4.)) { c = n; } else { a = m; } }
	float u = (a + c) * .5;
	return sb(from + D * u, b, 4.) / u;
}
float disc_of(vec2 P, vec2 from, vec4 b, float t) { vec2 D = P - from, C = b.xy - from; float u = clamp(dot(C, D) / max(dot(D, D), 1e-4), 1. / (1. + t), 1.); return (length(D * u - C) - b.z) / u; }
float cross2(vec2 a, vec2 b) { return a.x * b.y - a.y * b.x; }
// Distance signée à l'ombre d'une marche, négative dedans.
float stair(vec2 P, float zp, vec2 from, float zf, vec4 s, vec2 h) {
	vec2 D = P - from, AB = s.zw - s.xy, W = s.xy - from;
	float den = cross2(D, AB);
	if (abs(den) < 1e-4) { return 1e4; }
	float u = cross2(W, AB) / den, v = cross2(W, D) / den;
	if (u <= 0.) { return 1e4; }
	float a = max((zf - mix(h.x, h.y, clamp(v, 0., 1.))) / (zf - zp), 0.), d = length(D);
	float side = max(-v, v - 1.) * abs(den) / d / u;
	return max(side, max((u - 1.) * d, a > 0. ? d * (1. - u / a) : -1e4));
}
// Ce que reçoit un point : la teinte des lampes, et la distance au bord de la lumière.
vec3 lit(vec2 P, float zp, bool solid, out float sd) {
	vec3 L = vec3(0.); sd = -1e5;
	for (int i = 0; i < nl; i++) {
		vec2 D = light[i].xy - P; float d = length(D), far = light[i].z, s = far - d;
		if (s < -40.) { continue; }
		s = min(s, light[i].w - zp);
		for (int j = 0; j < nt && s > -30.; j++) { s = min(s, stair(P, zp, light[i].xy, light[i].w, step_at[j], step_z[j])); }
		if (!solid) {
			for (int j = 0; j < nb && s > -30.; j++) { s = min(s, shade_of(P, light[i].xy, box[j] + vec4(INSET, INSET, -2. * INSET, -2. * INSET), FAR)); }
			for (int j = 0; j < np && s > -30.; j++) { float near = length(prop[j].xy - light[i].xy) - prop[j].z; if (near > far || near < 20.) { continue; } s = min(s, disc_of(P, light[i].xy, vec4(prop[j].xy, prop[j].z - INSET, 0.), FAR)); }
		}
		float k = clamp(1. - d / far, 0., 1.), soft = 2. + 11. * d / far;
		vec3 tint = mix(vec3(1., .66, .30), vec3(1., .84, .56), k) * (.42 + 1.05 * k * k) * (.90 + .16 * step(.62, fract(d / 26. - now * .55)));
		L += tint * smoothstep(-soft, 3., s) * (solid ? .92 : 1.);
		sd = max(sd, s);
	}
	return L;
}

void vertex() {
	is = CUSTOM0; tall_ = CUSTOM0.y; vec3 V = VERTEX;
	if (is.x > 3.5 && is.x < 4.5) { V.xy += vec2(sin(now * .9 + CUSTOM1.x * .01), cos(now * .7 + CUSTOM1.y * .01)) * .05 * is.w * is.y * is.y; }
	VERTEX = V; at = V; at.y = -at.y; nor = NORMAL; nor.y = -nor.y; g = UV;
}

void fragment() {
	vec2 pix = floor(FRAGCOORD.xy); float by = bayer(pix) - .5, k = tall_;
	vec3 a = texture(board, g / world_size).rgb, w = texture(board_is, g / world_size).rgb;
	bool ground = is.x < .5;
	if (at.z > is.z + 14. && !ground && is.x > 1.5 && length(pix - her_at) < 30. + 9. * by) { discard; }      // ce qui passe devant elle s'écarte
	if (ground && w.g > .55 && w.g < .65) { discard; }      // une crevasse : on voit la ville
	if (is.x > .5) { w = vec3(0., 0., is.x > 3.5 && is.x < 4.5 ? w.b * step(.3, k) : 0.); }      // au bout des fils, de petites lueurs
	float cut = 0.;
	if (is.x > .5 && is.x < 1.5) {          // une marche : la tranche du circuit, vernis, cuivre, fibre, cuivre
		float y = floor((1. - k) * is.w / 3.), n = floor(is.w / 3.), gr = h1(floor(vec2(dot(at.xy, vec2(1.)), at.z) / 3.));
		a = y < 2. ? vec3(.55, 1., .80) : y < 5. ? vec3(1.05, .66, .30) : mod(y, 9.) < 2. ? vec3(.80, .50, .28) : vec3(.60, .56, .42) * (.80 + .40 * gr);      // toujours plus claire que le sol : une paroi noire passerait pour un abri
		a *= y < 5. ? 1.15 : mix(1.10, .72, y / n); cut = y < 2. ? .75 : y < 5. ? .30 : 0.;
	} else if (is.x > 1.5 && is.x < 2.5) { a *= (.42 + .55 * k) * (.78 + .22 * step(.5, fract(atan(at.y - g.y, at.x - g.x) * 5. + at.x * .02))); a += a * .8 * step(.90, k); }
	else if (is.x > 2.5 && is.x < 3.5) { a *= 1.15; }
	else if (is.x > 3.5 && is.x < 4.5) { if (w.b < .5 && dot(a, vec3(.40, .40, .30)) < .05 + .30 * k * k) { discard; } a *= .46 + 1.05 * k; }
	else if (is.x > 4.5 && is.x < 5.5) { a *= .75 + .55 * k; }
	else if (is.x > 5.5) { float y = 1. - k, gr = h1(floor(vec2(dot(at.xy, vec2(1.)), at.z) / 3.)); a = (y < .12 ? vec3(.42, .80, .62) : y < .26 ? vec3(.95, .62, .28) : y < .8 ? vec3(.42, .40, .28) * (.8 + .4 * gr) : vec3(.6, .36, .2)) * mix(1.7, .40, y); }
	vec4 busy = vec4(0.);
	if (ground) { busy = texture(life, (floor(g / 3.) * 3. + 1.5 - life_at) / vec2(1608., 906.)); if (g.x < life_at.x || g.y < life_at.y || g.x > life_at.x + 1608. || g.y > life_at.y + 906.) { busy = vec4(0.); } a = a * (1. - busy.a) + busy.rgb; w *= 1. - step(.9, busy.a); }
	bool wall_ = is.x > .5 && is.x < 1.5 || is.x > 5.5;
	bool solid = !ground && !wall_;
	vec2 P = wall_ ? at.xy + nor.xy * 5. : at.xy;
	float sd; vec3 L = lit(P, solid ? is.z : at.z, solid, sd);
	if (probe > .5) { ALBEDO = ground ? (sd > 0. ? vec3(1., 0., 0.) : vec3(0., 0., 1.)) : vec3(0., 1., 0.); }
	else {
		float up = nor.z > .5 ? 1. : nor.y > .5 ? 1.15 : .95;
		if (ground) { a *= mix(mix(vec3(1.), vec3(.72, .86, 1.10), clamp(-at.z / 90., 0., 1.)), vec3(1.42, 1.44, 1.16), clamp(at.z / 90., 0., 1.)); }      // un étage se reconnaît à sa teinte : clair et chaud en haut, bleu en bas
		vec3 c = a * (wall_ ? vec3(.40, .38, .42) : ambient) * up * (1. - .6 * min(L.r * 1.6, 1.)) + mix(a, vec3(dot(a, vec3(.36, .44, .20))) * 1.45, .66) * L;
		float run = fract(w.r * 9. - now * .42), sig = step(.12, w.g) * step(w.g, .4) * step(.004, w.r);
		c += mix(vec3(.10, .85, .72), vec3(.62, .40, 1.), step(.33, w.g)) * sig * (smoothstep(.90, 1., run) * 1.05 + .035);
		c += vec3(.36, .56, 1.) * sig * exp(-length(at - body) / 80.) * (.45 + .9 * smoothstep(.6, 1., fract(w.r * 40. - now * 2.4)));
		c += busy.rgb * step(.9, busy.a) * .42 * (1. - .75 * min(L.r, 1.));
		c += a * w.b * (ground ? 1. : 1.3) * (.75 + .45 * sin(now * 1.6 + g.x * .021 + g.y * .013));
		c += a * cut * .5;
		if (!solid) { c += vec3(1., .72, .42) * .30 * exp(-pow((sd - 1.5) / 2.6, 2.)); }
		ALBEDO = clamp(c, 0., 1.);
	}
}
