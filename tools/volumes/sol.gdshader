shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le sol de la clairière et ce qui en dépasse, en vrais volumes. Les couleurs viennent du sol peint par sous_bois.gd ;
// lampes et ombres suivent scene.gdshaderinc, plus les marches (stair, même calcul que regles.gd).
// UV : le point du sol peint à lire. CUSTOM0 : nature (0 sol, 1 paroi, 2 tronc, 4 feuillage, 5 jupe de sapin, 7 escalier, 8 herbe),
// hauteur dans l'objet (0 à 1), hauteur du sol à son pied, rayon. CUSTOM1 : le milieu de l'objet, sa teinte.
uniform sampler2D board : filter_nearest, repeat_disable;
uniform sampler2D board_is : filter_nearest, repeat_disable;
uniform sampler2D life : filter_nearest, repeat_disable;
uniform vec2 life_at;
uniform vec2 world_size = vec2(3750., 1700.);
uniform vec2 here;                        // coin de l'écran sur la carte
uniform float now;
uniform vec3 ambient = vec3(.30, .37, .58);
uniform float bulb_z = 72.;
uniform int nl;
uniform vec4 light[6];                    // x, y, portée, hauteur de l'ampoule
uniform int nb;
uniform vec4 box[8];
uniform int np;
uniform vec4 prop[48];                    // x, y, rayon, hauteur de son sol
uniform int nt;
uniform vec4 step_at[64];                 // une marche : a, b
uniform vec2 step_z[64];                  // hauteur de son bord en a, en b
uniform vec3 body;                        // MODE 4
uniform vec2 her_at;                      // …dans l'image, en points
uniform float probe = 0.;                 // 1 : pour la vérification, éclairé ou non, sans décor
const float FAR = 50.;
const float INSET = 9.;

varying flat vec4 is;
varying flat vec3 of;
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
	is = CUSTOM0; of = CUSTOM1.xyz; tall_ = CUSTOM0.y; vec3 V = VERTEX;
	if (is.x > 3.5 && is.x < 4.5) { V.xy += vec2(sin(now * .9 + CUSTOM1.x * .01), cos(now * .7 + CUSTOM1.y * .01)) * .05 * is.w * is.y * is.y; }
	if (is.x > 7.5) { V.x += sin(now * 1.3 + of.x * .02 + of.y * .013) * 3. * is.y; }
	VERTEX = V; at = V; at.y = -at.y; nor = NORMAL; nor.y = -nor.y; g = UV;
}

// Le bord d'une marche, vu du sol : x, on est au pied ; y, on est au bord, en haut. Distances.
vec2 ledge(vec3 p) {
	vec2 o = vec2(1e4);
	for (int j = 0; j < nt; j++) {
		vec2 a = step_at[j].xy, ab = step_at[j].zw - a; float t = clamp(dot(p.xy - a, ab) / dot(ab, ab), 0., 1.);
		float d = length(p.xy - a - ab * t), z = mix(step_z[j].x, step_z[j].y, t);
		if (z > p.z + 12.) { o.x = min(o.x, d); } else if (abs(z - p.z) < 6.) { o.y = min(o.y, d); }
	}
	return o;
}

void fragment() {
	vec2 pix = floor(FRAGCOORD.xy); float by = bayer(pix) - .5, k = tall_;
	bool steps = is.x > 6.5 && is.x < 7.5, ground = is.x < .5 || steps, cliff = is.x > .5 && is.x < 1.5, trunk = is.x > 1.5 && is.x < 2.5, leaf = is.x > 3.5 && is.x < 4.5, blade = is.x > 7.5, skirt = is.x > 4.5 && is.x < 5.5;
	if ((leaf || trunk || skirt) && at.z > is.z + 14. && length(pix - her_at) < 27. + 14. * by) { discard; }      // ce qui passe devant elle s'écarte
	vec3 a = texture(board, g / world_size).rgb, w = texture(board_is, g / world_size).rgb, glow = vec3(0.);
	if (!ground) { w = vec3(0., 0., leaf ? w.b * step(.3, k) : 0.); }      // au bout des fils, de petites lueurs
	float level = clamp((ground ? at.z : is.z) / 110., -1., 1.);
	if (cliff) {                            // une falaise : l'herbe qui déborde, la terre claire en colonnes, des racines, le pied sombre
		vec2 q = floor(vec2(dot(at.xy, vec2(1., .35)), (1. - k) * is.w) / 3.);
		float col = floor(q.x / 4. + 2. * h1(vec2(floor(q.x / 9.), 3.))), hang = 3. + floor(4. * h1(vec2(q.x, 1.)) * h1(vec2(floor(q.x / 3.), 2.)) + 2. * h1(vec2(floor(q.x / 7.), 5.)));
		float y = 1. - k, crack = step(.90, h1(vec2(floor(q.x / 2.), floor(q.y / 5.) + col)));
		a = mix(vec3(1.02, .74, .46), vec3(.58, .38, .32), smoothstep(0., 1., y)) * (.80 + .34 * h1(vec2(col, 7.))) * (1. - .16 * step(.5, fract(q.y / 9. + .3 * h1(vec2(col, 1.))))) * (1. - .38 * crack);
		float root = h1(vec2(floor(q.x / 2.), 11.)), deep = .35 + .6 * h1(vec2(floor(q.x / 2.), 12.));
		if (root > .90 && y < deep) { a = root > .95 ? vec3(.50, .86, .74) : vec3(.95, .60, .34); glow = vec3(.10, .85, .72) * step(.93, fract(y * .8 - now * .3 + root * 40.)) * step(.95, root); }
		if (q.y < hang) { a = mix(vec3(.62, 1.10, .46), vec3(.34, .70, .38), q.y / hang) * (.85 + .3 * h1(q)); }
		a *= 1. - .55 * smoothstep(.86, 1., y);
	} else if (trunk) {                     // des fils tressés
		float turn = atan(at.y - of.y, at.x - of.x) / TAU + (at.z - is.z) * .0032, n = floor(turn * 26.), f = fract(turn * 26.), id = h1(vec2(mod(n, 26.), of.x));
		a = (id > .84 ? vec3(.40, .78, .70) : id > .70 ? vec3(.95, .58, .30) : mix(vec3(.62, .42, .30), vec3(.86, .64, .44), id)) * (.55 + .55 * step(.25, f)) * (.72 + .4 * k) * (nor.x < -.2 ? 1.2 : nor.x > .5 ? .7 : 1.);
		glow = vec3(.10, .85, .72) * step(.84, id) * step(.86, fract((at.z - is.z) / 130. - now * .45 + id * 30.));      // un signal monte
		a *= mix(1., .45, smoothstep(.75, 1., k));      // sous la couronne
	} else if (leaf) {
		if (w.b < .5 && dot(a, vec3(.40, .40, .30)) < .05 + .30 * k * k) { discard; }
		a *= .62 + 1.15 * k;
	} else if (skirt) {                     // des fils qui retombent, de longueurs inégales, clairs au bout
		float n = floor((atan(at.y - of.y, at.x - of.x) / TAU + .5) * floor(is.w * 1.5)), tier = floor(fract(of.z) * 10. + .5), id = h1(vec2(n, tier + of.x)); int t = int(of.z);
		if (k < id * .22) { discard; }
		vec3 low = t == 0 ? vec3(.36, .18, .11) : t == 1 ? vec3(.08, .27, .29) : t == 2 ? vec3(.21, .13, .36) : vec3(.13, .27, .13);
		vec3 high = t == 0 ? vec3(.92, .56, .30) : t == 1 ? vec3(.26, .72, .66) : t == 2 ? vec3(.62, .44, .86) : vec3(.52, .74, .32);
		a = mix(high, low, smoothstep(.05, .75, k)) * (.70 + .50 * h1(vec2(n, 4.))) * (nor.x < -.3 ? 1.15 : nor.x > .5 ? .72 : 1.) * (1. + .10 * tier);
		if (k < id * .22 + .05) { a = high * 1.35; w.b = step(.80, h1(vec2(n, tier))) * 1.2; }
	} else if (blade) { a = mix(vec3(.26, .56, .38), mix(vec3(.66, 1.10, .56), vec3(1.05, 1.25, .60), of.z), k); }
	vec4 busy = vec4(0.);
	if (steps) {                            // un escalier : le dessus des marches clair, leur devant sombre
		float f = fract((at.z + 330.) / 110. * 7. - .001), rim = min(k, 1. - k) * 110.;
		a = (f < .40 ? vec3(.42, .27, .20) : f < .56 ? vec3(1.30, 1.10, .78) : vec3(.98, .76, .50)) * (.92 + .16 * h1(floor(at.xy / 3.)));
		if (rim < 9.) { a = vec3(.60, .42, .30) * (f < .4 ? .8 : 1.15); }
		w = vec3(0.);
	}
	if (ground) { busy = texture(life, (floor(g / 3.) * 3. + 1.5 - life_at) / vec2(1608., 906.)); if (g.x < life_at.x || g.y < life_at.y || g.x > life_at.x + 1608. || g.y > life_at.y + 906.) { busy = vec4(0.); } a = a * (1. - busy.a) + busy.rgb; w *= 1. - step(.9, busy.a); }
	bool solid = trunk || leaf || skirt;
	vec2 P = cliff ? at.xy + nor.xy * 5. : at.xy;
	float sd; vec3 L = lit(P, solid || blade ? is.z : at.z, solid, sd);
	if (probe > .5) { ALBEDO = ground ? (sd > 0. ? vec3(1., 0., 0.) : vec3(0., 0., 1.)) : vec3(0., 1., 0.); if (blade) { discard; } }
	else {
		// un étage se reconnaît à sa teinte : bleu et sombre en bas, vert au milieu, clair et chaud en haut
		vec3 air = level < 0. ? mix(vec3(1.15), vec3(.62, .84, 1.26), -level) : mix(vec3(1.15), vec3(1.85, 1.62, .95), level);
		vec3 c = a * ambient * (cliff ? vec3(1.75, 1.35, 1.05) * mix(vec3(1.), air, .35) : air);
		if (is.x < .5) { vec2 e = ledge(at); c *= 1. - .62 * smoothstep(46. + 14. * by, 0., e.x); c += a * vec3(.30, .34, .14) * step(e.y, 7.); }      // le pied s'enfonce, le bord accroche la lumière
		c = c * (1. - .6 * min(L.r * 1.6, 1.)) + mix(a, vec3(dot(a, vec3(.36, .44, .20))) * 1.45, .66) * L;
		float run = fract(w.r * 9. - now * .42), sig = step(.12, w.g) * step(w.g, .4) * step(.004, w.r);
		c += vec3(.10, .85, .72) * sig * (smoothstep(.90, 1., run) * 1.05 + .035);
		c += busy.rgb * step(.9, busy.a) * .42 * (1. - .75 * min(L.r, 1.));
		c += a * w.b * (.75 + .45 * sin(now * 1.6 + g.x * .021 + g.y * .013)) + glow;
		if (!solid && !blade) { c += vec3(1., .72, .42) * .30 * exp(-pow((sd - 1.5) / 2.6, 2.)); }
		ALBEDO = clamp(c, 0., 1.);
	}
}
