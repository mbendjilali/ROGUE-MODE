shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Thread Forest en vrais volumes (forest.gd). Le sol vient de board.gd, tout le reste de la feuille peinte par leaves.gd ;
// lampes, regards et ombres suivent la même règle que scene.gdshaderinc, plus les marches (stair, comme World.behind_a_step).
// UV : le point à lire, sur la carte ou sur la feuille. CUSTOM0 : nature, hauteur dans l'objet (0 à 1), hauteur du sol à son pied, rayon ou éclat.
// CUSTOM1 : le milieu de l'objet (ou sa couleur, pour 9 et 12), sa teinte, la hauteur d'une fenêtre à redresser.
// Natures : 0 sol, 1 paroi, 2 tronc, 3 câble, 4 feuillage, 5 jupe de sapin, 7 escalier ou pont, 8 herbe, 9 boîte unie, 10 fenêtre peinte,
// 16 plancher d'un feuillage de la cime,
// 11 lumière qui tombe d'une lampe, 12 curseur, 13 feuille, 14 verre d'une lanterne, 15 UPTIME, au fond de la Chute.
uniform sampler2D board : filter_nearest, repeat_enable;
uniform sampler2D board_is : filter_nearest, repeat_enable;
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform sampler2D wild : filter_linear, repeat_disable;      // 1 : la forêt épaisse, où l'on ne va pas
uniform vec2 world_size;
uniform vec2 cam;                         // le coin de l'écran sur la carte. Lampes, fenêtres, obstacles et marches sont comptés depuis lui, comme dans scene.gdshaderinc
uniform float eye_x;                      // l'axe de l'œil
uniform float now;
uniform float south = 1e6;                // vue de très haut (crossing.gd), la forêt est tranchée net, et l'on voit ce qu'il y a dessous
uniform float evil = 0.;                  // 1 en combat : les regards deviennent rouges
uniform vec3 ambient = vec3(.30, .37, .58);
uniform int nl;
uniform vec4 light[10];                   // x, y, portée, éclat
uniform vec4 light_is[10];                // direction, demi-angle (10 : partout), halo autour, 1 : l'œil ou une patrouille
uniform float light_z[10];                // hauteur de l'ampoule. 10000 : l'œil, qu'aucune marche n'arrête
uniform vec4 hush[4];                     // les nœuds : leur regard s'arrête à la clôture
uniform int nb;
uniform vec4 box[8];
uniform vec4 info[8];
uniform int np;
uniform vec4 prop[36];                    // x, y, rayon
uniform int ns;
uniform vec3 edge[108];                   // les ombres du combat, voir Fight.shadow_of
uniform int nt;
uniform vec4 step_at[64];                 // une marche : a, b
uniform vec2 step_z[64];                  // hauteur de son bord en a, en b
uniform vec2 foes[8];                    // ce qui la chasse, pareil
uniform vec2 her_at;                      // MODE 4 dans l'image, en points
uniform float rise = 0.;                  // hauteur gagnée par l'œil : 0 en bas, 400 à la cime
uniform vec4 weld[3];                     // les soudeurs, sous les ponts : a, b, voir World.Weld
uniform vec2 weld_at[3];                  // le milieu de leur ombre, depuis a, et sa demi-largeur
uniform float probe = 0.;                 // 1 : pour la vérification, éclairé ou non, sans décor
const float FAR = 50.;
const vec2 SHEET = vec2(600., 566.);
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
	vec2 D = P - from, e = vec2(D.x < 0. ? -1. : 1., D.y < 0. ? -1. : 1.) * max(abs(D), vec2(1e-3));
	vec2 p = (b.xy + 4. - from) / e, q = (b.xy + b.zw - 4. - from) / e, in_ = min(p, q), out_ = max(p, q);
	float far = max(in_.x, in_.y), near = min(out_.x, out_.y), least = 1. / (1. + t), a = clamp(min(far, near), least, 1.), c = clamp(max(far, near), least, 1.);      // comme dans scene.gdshaderinc
	for (int i = 0; i < 7; i++) { float m = mix(a, c, .34), n = mix(a, c, .66); if (sb(from + D * m, b, 4.) < sb(from + D * n, b, 4.)) { c = n; } else { a = m; } }
	float u = (a + c) * .5;
	return sb(from + D * u, b, 4.) / u;
}
float disc_of(vec2 P, vec2 from, vec4 b, float t) { vec2 D = P - from, C = b.xy - from; float u = clamp(dot(C, D) / max(dot(D, D), 1e-4), 1. / (1. + t), 1.); return (length(D * u - C) - b.z) / u; }
float cross2(vec2 a, vec2 b) { return a.x * b.y - a.y * b.x; }
// Un point d'une lettre (leaves.gd, GLYPHS). q : colonne 0 à 3, rangée 0 à 5 ; la dernière de chaque est vide.
float letter(vec2 q, float n) { n = floor(n); return texture(sheet, (vec2(452., 4.) + vec2(mod(n, 32.), floor(n / 32.)) * vec2(4., 6.) + floor(q) + .5) / SHEET).r; }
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
// Distance au bord des lieux où leur regard ne va pas, négative dedans. w < 0 : un cercle, de rayon z (World.hushed).
float haven(vec2 P) {
	float o = 1e4;
	for (int i = 0; i < 4; i++) { vec4 h = hush[i]; vec2 q = abs(P - h.xy - h.zw * .5) - h.zw * .5; o = min(o, h.w < 0. ? length(P - h.xy) - h.z : length(max(q, 0.)) + min(max(q.x, q.y), 0.)); }
	return o;
}
// Distance à la clôture d'un puzzle, pour un point de l'écran.
float fence(vec2 P) {
	float o = 1e4;
	for (int i = 0; i < 4; i++) { vec4 h = hush[i]; if (h.z > 0. && h.w > 0.) { vec2 q = abs(P - h.xy - h.zw * .5) - h.zw * .5; o = min(o, length(max(q, 0.))); } }
	return o;
}
// Ce que reçoit un point : la teinte des lampes, et la distance au bord de la lumière.
vec3 lit(vec2 P, float zp, bool solid, out float sd) {
	vec3 L = vec3(0.); sd = -1e5; float open_ = haven(P);
	for (int i = 0; i < nl; i++) {
		vec2 D = light[i].xy - P; float d = length(D), far = light[i].z, s = far - d; bool eye_on = light_is[i].w > .5;
		if (eye_on) { s = min(s, open_); }
		if (s < -40.) { continue; }
		if (light_is[i].y < 4.) { s = min(s, max((light_is[i].y - abs(mod(atan(-D.y, -D.x) - light_is[i].x + PI, TAU) - PI)) * d, light_is[i].z - d)); }
		s = min(s, light_z[i] - zp);
		if (light_z[i] < 1e3) { for (int j = 0; j < nt && s > -30.; j++) { s = min(s, stair(P, zp, light[i].xy, light_z[i], step_at[j], step_z[j])); } }
		if (!solid) {
			float high = eye_on ? mix(FAR, .9, evil) : FAR, in_ = eye_on ? 0. : INSET;
			for (int j = 0; j < nb && s > -30.; j++) {
				if (info[j].x < 0. || eye_on && (info[j].x <= 0. || sb(light[i].xy, box[j], 0.) < 20.)) { continue; }
				s = min(s, shade_of(P, light[i].xy, box[j] + vec4(in_, in_, -2. * in_, -2. * in_), high));
			}
			for (int j = 0; j < np && s > -30.; j++) { float near = length(prop[j].xy - light[i].xy) - prop[j].z; if (near > far || eye_on && near < 20.) { continue; } s = min(s, disc_of(P, light[i].xy, vec4(prop[j].xy, prop[j].z - in_, 0.), high)); }
			if (eye_on) { for (int k = 0; k < ns; k++) { float m = -1e5; for (int j = 0; j < 6; j++) { m = max(m, dot(edge[k * 6 + j], vec3(P, 1.))); } s = min(s, m); } }
		}
		float k = clamp(1. - d / far, 0., 1.), soft = 2. + 11. * d / far, bad = eye_on ? evil : 0.;
		vec3 tint = mix(mix(vec3(1., .66, .30), vec3(1., .84, .56), k), mix(vec3(.78, .05, .05), vec3(1.10, .20, .09), k), bad);
		tint *= (.42 + 1.05 * k * k) * light[i].w * (.90 + .16 * step(.62, fract(d / 26. - now * (eye_on ? 1.6 : .55))));
		L += tint * smoothstep(-soft, 3., s) * (solid ? .92 : 1.);
		sd = max(sd, s);
	}
	return L;
}

// Le sous-bois : là où l'on ne marche pas, des buissons serrés, rangée par rangée, qui montent vers le haut de l'écran.
// Rend sa couleur, et 1 s'il couvre ce point ; sinon, dans a, moins que rien : l'ombre à son pied.
vec4 bush(vec2 p) {
	const float ROW = 15., WIDE = 33.; p = floor(p / 3.) * 3. + 1.5;
	if (texture(wild, p / world_size).r + texture(wild, (p + vec2(0., 20.)) / world_size).r + texture(wild, (p + vec2(0., 44.)) / world_size).r < .1) { return vec4(0., 0., 0., -.45 * step(.5, texture(wild, (p - vec2(0., 12.)) / world_size).r)); }
	float row = floor((p.y + 44.) / ROW);
	for (int i = 0; i < 4; i++) {
		float y = row * ROW - p.y; if (y < 0.) { break; }
		float slide = .5 * mod(row, 2.) + .3 * h1(vec2(row, 5.)), n = floor(p.x / WIDE + slide), id = h1(vec2(n, row)), dx = (p.x / WIDE + slide - n - .5) * 2.;
		vec2 foot = vec2((n + .5 - slide) * WIDE, row * ROW);
		if (texture(wild, foot / world_size).r > .5) {
			float top = mix(24., 43., id) * (1. - .5 * dx * dx) - 6. * h1(vec2(floor(p.x / 6.), row));
			if (y < top) {
				float k = y / top; vec2 q = vec2(p.x + 6. * floor(y / 9.), y), leaf_ = floor(q / vec2(12., 9.)), in_ = floor(mod(q, vec2(12., 9.)) / 3.); float one = h1(leaf_ + row * 7.);
				vec3 low = id > .975 ? vec3(.30, .20, .46) : id > .94 ? vec3(.46, .26, .18) : id > .45 ? vec3(.12, .33, .34) : vec3(.15, .35, .22), high = id > .975 ? vec3(.54, .44, .78) : id > .94 ? vec3(.72, .48, .32) : id > .45 ? vec3(.26, .64, .61) : vec3(.38, .68, .38);
				vec3 c = mix(low, high, k * k * (.45 + .55 * one)) * (dx < -.2 ? 1.12 : dx > .5 ? .80 : 1.);
				if (in_.y > 1.5 && one > .5) { c = mix(c, high, .30 + .35 * k); }      // une feuille est une petite fenêtre : sa barre de titre
				if (y > top - 3.) { c = high * 1.12; }
				return vec4(c, 1.);
			}
		}
		row -= 1.;
	}
	return vec4(0.);
}

void vertex() {
	is = CUSTOM0; of = CUSTOM1.xyz; tall_ = CUSTOM0.y; vec3 V = VERTEX, O = MODEL_MATRIX[3].xyz;
	is.z += O.z; if (is.x < 8.5 || is.x > 12.5 || abs(is.x - 10.) < .5) { of.xy += vec2(O.x, -O.y); }      // un modèle copié ailleurs
	V.x += (eye_x - of.x) * CUSTOM1.w / (1450. + rise);
	if (is.x > 3.5 && is.x < 4.5) { V.xy += vec2(sin(now * .9 + of.x * .01), cos(now * .7 + of.y * .01)) * .05 * is.w * is.y * is.y; }
	if (is.x > 7.5 && is.x < 8.5) { V.x += sin(now * 1.3 + of.x * .02 + of.y * .013) * 3. * is.y; }
	VERTEX = V; at = (MODEL_MATRIX * vec4(V, 1.)).xyz; at.y = -at.y; nor = mat3(MODEL_MATRIX) * NORMAL; nor.y = -nor.y; g = UV;
}

// Le bord d'une marche, vu du sol : x, on est au pied ; y, on est au bord, en haut. Distances.
vec2 ledge(vec3 p) {
	vec2 o = vec2(1e4);
	for (int j = 0; j < nt; j++) {
		vec2 a = step_at[j].xy + cam, ab = step_at[j].zw + cam - a; float t = clamp(dot(p.xy - a, ab) / dot(ab, ab), 0., 1.);
		float d = length(p.xy - a - ab * t), z = mix(step_z[j].x, step_z[j].y, t);
		if (z > p.z + 12.) { o.x = min(o.x, d); } else if (abs(z - p.z) < 6.) { o.y = min(o.y, d); }
	}
	return o;
}

void fragment() {
	vec2 pix = floor(FRAGCOORD.xy); float by = bayer(pix) - .5, k = tall_, up_ = max(rise, 0.) / 400., down_ = clamp(-rise / 230., 0., 1.); bool deep = is.z < -200. && is.z > -300.;
	if (at.z > 40. && !deep && is.z != 300. && bayer(pix) < down_) { discard; }      // d'en dessous, ce qui dépasse du sol s'efface
	bool rope = is.x > 2.5 && is.x < 3.5 && is.z == 300., sky = is.z > 345. && !rope;                  // la cime : une trame légère vue d'en bas, pleine quand on y est
	if (sky && bayer(pix) > mix((is.x > 2.5 && is.x < 3.5 ? .42 : .22) * smoothstep(0., 60., fence(pix * 3.)), 1.1, up_)) { discard; }      // vue d'en bas, elle s'efface au-dessus d'un puzzle
	if (!sky && !rope && at.z > 385. && up_ > .5) { discard; }
	if (at.y > south) { discard; }
	bool steps = is.x > 6.5 && is.x < 7.5, floor_ = is.x > 15.5, ground = is.x < .5 || steps, cliff = is.x > .5 && is.x < 1.5, trunk = is.x > 1.5 && is.x < 2.5, leaf = is.x > 3.5 && is.x < 4.5, blade = is.x > 7.5 && is.x < 8.5, skirt = is.x > 4.5 && is.x < 5.5, cable = is.x > 2.5 && is.x < 3.5, thing = is.x > 8.5 && is.x < 15.5, live_leaf = is.x > 12.5 && is.x < 13.5, pane = thing && ((is.x > 9.5 && is.x < 10.5) || live_leaf);
	if (is.x > 14.5 && is.x < 15.5) {                       // UPTIME, tout en bas : des toits noirs, des fenêtres allumées, des rues qui bougent
		vec2 q = nor.z > .5 ? at.xy : vec2(at.x + at.y, at.z); float air = clamp((at.z + 900.) / 420., 0., 1.); vec2 w = floor(q / vec2(13., 17.)), f = fract(q / vec2(13., 17.)); float id = h1(w + floor(of.xy)); vec3 c = vec3(.010, .014, .030) * (1. + 2.5 * air);
		if (nor.z > .5) { vec2 r = abs(fract(q / 90.) - .5); if (is.w < 1.) { c += vec3(.55, .22, .10) * step(.462, max(r.x, r.y)) * (.35 + .65 * step(.55, fract((q.x + q.y) / 90. - now * .22 + h1(floor(q / 90.))))); } }
		else if (id > .52 && f.x > .3 && f.y > .4) { c += (id > .92 ? vec3(.25, .60, .85) : id > .84 ? vec3(.85, .22, .55) : vec3(.92, .58, .26)) * (.30 + .5 * h1(w + 7.)) * step(.03, fract(id * 9. + now * .05)); }
		if (probe > .5) { c = vec3(0., 1., 0.); } ALBEDO = c;
	} else if (is.x > 10.5 && is.x < 11.5) {        // la lumière qui tombe : une trame, plus serrée près de la lanterne
		float on = 0.; for (int i = 0; i < nl; i++) { if (length(light[i].xy + cam - of.xy) < 6. && light_is[i].w < .5) { on = light[i].w; } }
		if (probe > .5 || bayer(pix) > (.02 + .24 * k * k) * on) { discard; }
		ALBEDO = vec3(1., .78, .42) * (.55 + .45 * k);
	} else {
	if ((leaf || trunk || skirt || pane) && at.z > is.z + 14.) {       // ce qui passe devant elle, ou devant ce qui la chasse, s'écarte
		float gap = length(pix - her_at) - 27.; for (int i = 0; i < 8; i++) { gap = min(gap, length(pix - foes[i]) - 30.); }
		if (gap < 14. * by) { discard; }
	}
	vec3 a = texture(board, g / world_size).rgb, w = texture(board_is, g / world_size).rgb, glow = vec3(0.);
	vec4 wood = is.x < .5 ? bush(g) : vec4(0.);
	if (wood.a > .5) { a = wood.rgb; w = vec3(0.); } else { a *= 1. + wood.a; }
	if (blade && texture(wild, vec2(of.x, of.y) / world_size).r > .4) { discard; }
	if (!ground) { a = texture(sheet, g / 3. / SHEET).rgb; w = vec3(0., 0., 0.); }
	float level = clamp((ground ? at.z : is.z) / 110., -1., 1.);
	if (cliff) {                            // une falaise : l'herbe qui déborde, la terre claire en colonnes, des racines, le pied sombre
		vec2 q = floor(vec2(dot(at.xy, vec2(1., .35)), (1. - k) * is.w) / 3.);
		float col = floor(q.x / 4. + 2. * h1(vec2(floor(q.x / 9.), 3.))), hang = 3. + floor(4. * h1(vec2(q.x, 1.)) * h1(vec2(floor(q.x / 3.), 2.)) + 2. * h1(vec2(floor(q.x / 7.), 5.)));
		float y = 1. - k, crack = step(.90, h1(vec2(floor(q.x / 2.), floor(q.y / 5.) + col)));
		a = mix(vec3(1.02, .74, .46), vec3(.58, .38, .32), smoothstep(0., 1., y)) * (.80 + .34 * h1(vec2(col, 7.))) * (1. - .16 * step(.5, fract(q.y / 9. + .3 * h1(vec2(col, 1.))))) * (1. - .38 * crack);
		float root = h1(vec2(floor(q.x / 2.), 11.)), deep = .35 + .6 * h1(vec2(floor(q.x / 2.), 12.));
		if (root > .90 && y < deep) { a = root > .95 ? vec3(.50, .86, .74) : vec3(.95, .60, .34); glow = vec3(.10, .85, .72) * step(.93, fract(y * .8 - now * .3 + root * 40.)) * step(.95, root); }
		// la terre est de la mémoire : des octets, rangée par rangée. Quelques-uns changent encore.
		vec2 t = vec2(q.x, floor(y * is.w * (is.z < -9. ? .70 : .88) / 3.) - 15.), cell = floor(t / vec2(4., 6.)); float id_ = h1(cell + 3.);
		if (t.y >= 0. && mod(cell.x, 3.) < 1.5) {
			float live = step(.93, h1(vec2(floor(cell.x / 3.), cell.y) + 9.)), on = letter(mod(t, vec2(4., 6.)), 16. * fract(id_ + live * floor(now * 3. + id_ * 7.) * .37));
			a = mix(a * (on > .5 ? 1. : .80), live > .5 ? vec3(.40, 1.05, .90) : vec3(1.30, 1.02, .70) * (1. - .35 * y), on * (live > .5 ? 1. : .80)); glow += vec3(.10, .80, .70) * on * live;
		}
		// le haut de la paroi est la barre de titre d'une fenêtre immense
		if (q.y < 13.) { a = texture(sheet, (vec2(452., 446.) + vec2(mod(q.x, 140.), q.y) + .5) / SHEET).rgb * vec3(.95, 1.05, 1.15); glow = a * .16; hang *= step(.58, h1(vec2(floor(q.x / 11.), 6.))); }
		else if (q.y < 15.) { a *= .45; }
		if (q.y < hang) { a = mix(vec3(.62, 1.10, .46), vec3(.34, .70, .38), q.y / hang) * (.85 + .3 * h1(q)); }
		a *= 1. - .55 * smoothstep(.86, 1., y);
		if (of.z > .5) { float down = exp(-y * is.w / 210.); a *= down; glow *= down; }      // la Chute : la paroi se perd dans le noir
	} else if (floor_) {                     // des fils tressés en rond, clairs vers le bord, et quelques feuilles tombées
		vec2 d = at.xy - of.xy; float r = length(d), row = floor(r / 15.), turn = atan(d.y, d.x) / TAU, n = floor(turn * floor(8. + row * 5.) + .5 * mod(row, 2.)), id = h1(vec2(n, row + of.x));
		vec3 low = of.z < .5 ? vec3(.62, .36, .20) : of.z < 1.5 ? vec3(.20, .50, .48) : of.z < 2.5 ? vec3(.44, .32, .62) : vec3(.36, .52, .26);
		a = mix(low, low.gbr, .18 * id) * (.72 + .5 * id) * (.62 + .38 * step(.22, fract(r / 15.))) * (nor.z < .5 && at.z < 398. ? .5 : 1.);
		if (h1(floor(at.xy / 9.)) > .965) { a = low * 1.7 + .12; }
		if (k < .03 || r > is.w - 10.) { a = low * 1.7 + .1; }
	} else if (steps) { a = texture(sheet, g / 3. / SHEET).rgb;
	} else if (cable) {                      // des fils côte à côte, tenus par des colliers ; un signal y court
		float n = floor(g.x * 24.), id = h1(vec2(n, is.w)); a = mix(vec3(.62, .40, .28), id > .7 ? vec3(.34, .62, .60) : id > .4 ? vec3(.90, .58, .32) : vec3(.60, .40, .66), .75) * (.55 + .45 * step(.3, fract(g.x * 24.))) * (nor.z > .3 ? 1.15 : .6);
		if (mod(g.y, 150.) < 12.) { a = vec3(.10, .11, .14) * (nor.z > .3 ? 1.6 : 1.); } else { glow = vec3(.10, .85, .72) * step(.80, id) * step(.90, fract(g.y / 420. - now * .5 + id * 9.)); }
		a *= clamp(1. + is.z / 700., .15, 1.); glow *= clamp(1. + is.z / 700., .15, 1.);
	} else if (is.x > 13.5) { float on = 0.; for (int i = 0; i < nl; i++) { if (length(light[i].xy + cam - at.xy) < 20. && light_is[i].w < .5) { on = light[i].w; } } a = mix(vec3(.24, .22, .26), vec3(1., .82, .48), on); glow = a * on;
	} else if (thing) {                      // ce qui est construit : une couleur par face
		if (live_leaf) { a = dot(g, g) < 1. ? vec3(.035, .06, .08) : a * is.w * (nor.z > .5 ? .95 : abs(nor.x) > .5 ? .5 : 1.1); }
		else { a = (pane ? (abs(nor.y) > .5 ? a : vec3(.30, .34, .52)) : of) * (nor.z > .5 ? 1.18 : abs(nor.x) > .5 ? .62 : .92); }
		if (is.x > 11.5 && !live_leaf) { glow = a * .75 * step(.5, fract(now * .8 + is.w * 7.)); a *= .4; } else if (!pane) { glow = of * is.w * (nor.z > .5 ? .9 : 1.1); }
		if (pane) { glow = a * (live_leaf ? .20 : .34); }
	} else if (trunk) {                     // des fils tressés
		float turn = atan(at.y - of.y, at.x - of.x) / TAU + (at.z - is.z) * .0032, n = floor(turn * 26.), f = fract(turn * 26.), id = h1(vec2(mod(n, 26.), of.x));
		a = (id > .84 ? vec3(.40, .78, .70) : id > .70 ? vec3(.95, .58, .30) : mix(vec3(.62, .42, .30), vec3(.86, .64, .44), id)) * (.55 + .55 * step(.25, f)) * (.72 + .4 * k) * (nor.x < -.2 ? 1.2 : nor.x > .5 ? .7 : 1.);
		bool dead = of.z > 3.5; if (dead) { a = vec3(dot(a, vec3(.4))) * vec3(1.05, 1.05, 1.15); }
		glow = dead ? vec3(0.) : vec3(.10, .85, .72) * 1.25 * step(.72, id) * step(.80, fract((at.z - is.z) / 130. - now * .45 + id * 30.));      // un signal monte
		a *= mix(1., .45, smoothstep(.75, 1., k)); if (is.z < -500.) { a *= clamp(1. + (at.z + 60.) / 620., .03, 1.); glow *= clamp(1. + (at.z + 60.) / 620., .1, 1.); }      // sous la couronne ; INIT sort du noir
	} else if (leaf) {
		if (dot(a, vec3(.40, .40, .30)) < .05 + .30 * k * k) { discard; }
		a *= .62 + 1.15 * k;
	} else if (skirt) {                     // des fils qui retombent, de longueurs inégales, clairs au bout
		float n = floor((atan(at.y - of.y, at.x - of.x) / TAU + .5) * floor(is.w * 1.5)), tier = floor(fract(of.z) * 10. + .5), id = h1(vec2(n, tier + of.x)); int t = int(of.z);
		if (k < id * .22 || (t > 3 && h1(vec2(n, 21.)) > .34)) { discard; }
		vec3 low = t == 0 ? vec3(.36, .18, .11) : t == 1 ? vec3(.08, .27, .29) : t == 2 ? vec3(.21, .13, .36) : vec3(.13, .27, .13);
		vec3 high = t == 0 ? vec3(.92, .56, .30) : t == 1 ? vec3(.26, .72, .66) : t == 2 ? vec3(.62, .44, .86) : vec3(.52, .74, .32);
		a = mix(high, low, smoothstep(.05, .75, k)) * (.70 + .50 * h1(vec2(n, 4.))) * (nor.x < -.3 ? 1.15 : nor.x > .5 ? .72 : 1.) * (1. + .10 * tier);
		if (t > 3) { a = vec3(.66, .66, .72) * (.6 + .5 * id); high = vec3(.8); }
		else {                               // un fil est une ligne de texte : elle descend, lettre après lettre
			float wide = floor(is.w * TAU / 12.), col = (atan(at.y - of.y, at.x - of.x) / TAU + .5) * wide, id2 = h1(vec2(floor(col), tier * 3. + of.x + 5.));
			float long_ = is.w * 1.5, line = (k * long_ + now * (6. + 16. * id2)) / 3. + id2 * 90., row = floor(line / 6.);
			if (id2 > .42) { float on = letter(vec2(fract(col) * 4., 5.99 - mod(line, 6.)), 58. * h1(vec2(row, floor(col) + tier * 7.))); a = mix(a * .82, high * (id2 > .86 ? 1.9 : 1.35), on * smoothstep(.95, .5, k)); w.b = on * step(.86, id2) * .8; }
		}
		if (k < id * .22 + .05) { a = high * 1.35; w.b = t > 3 ? 0. : step(.80, h1(vec2(n, tier))) * 1.2; }
	} else if (blade) { a = mix(vec3(.26, .56, .38), mix(vec3(.66, 1.10, .56), vec3(1.05, 1.25, .60), of.z), k); }
	if (steps) {                            // une marche : le dessus d'une fenêtre, et sa barre de titre devant
		if (dot(g, g) < 1.) { a = vec3(.20, .24, .40); }
		a *= nor.z > .5 ? 1.25 : abs(nor.x) > .5 ? .50 : 1.05; w = vec3(0.);
	}
	bool solid = trunk || leaf || skirt || thing || cable;
	vec2 P = (cliff ? at.xy + nor.xy * 5. : at.xy) - cam;
	float sd; vec3 L = lit(P, solid || blade ? is.z : at.z, solid || floor_, sd);
	if (sky && !cable) { L = vec3(0.); }      // l'œil ne voit rien dans un feuillage
	if (is.z == -230.) { L = vec3(0.); }      // la corniche : seules les lampes des soudeurs y viennent
	if (thing && !pane) { L = min(L, vec3(1.)) * .55; }
	if (probe > .5) { ALBEDO = ground && wood.a < .5 ? (sd > 0. ? vec3(1., 0., 0.) : vec3(0., 0., 1.)) : vec3(0., 1., 0.); if (blade || (is.x > 11.5 && is.x < 12.5)) { discard; } }
	else {
		// un étage se reconnaît à sa teinte : bleu et sombre en bas, vert au milieu, clair et chaud en haut
		vec3 air = level < 0. ? mix(vec3(1.15), vec3(.62, .84, 1.26), -level) : mix(vec3(1.15), vec3(1.85, 1.62, .95), level);
		vec3 c = a * ambient * (1. - .22 * evil) * (cliff ? vec3(1.75, 1.35, 1.05) * mix(vec3(1.), air, .35) : air);
		if (is.x < .5) { vec2 e = ledge(at); c *= 1. - .62 * smoothstep(46. + 14. * by, 0., e.x); c += a * vec3(.30, .34, .14) * step(e.y, 7.); }      // le pied s'enfonce, le bord accroche la lumière
		c = c * (1. - .6 * min(L.r * 1.6, 1.)) + mix(a, vec3(dot(a, vec3(.36, .44, .20))) * 1.45, .66) * L;
		float run = fract(w.r * 9. - now * .42), sig = step(.12, w.g) * step(w.g, .4) * step(.004, w.r);
		c += vec3(.10, .85, .72) * sig * (smoothstep(.90, 1., run) * 1.05 + .035);
		c += a * w.b * (.75 + .45 * sin(now * 1.6 + g.x * .021 + g.y * .013)) + glow;
		if (pane && !live_leaf) { c = max(c, a * .62); }
		if (sky) { c = max(c, a * .52 + glow) + (cable ? a * L * .5 : vec3(0.)); } else { c = mix(c, c * .52 + vec3(.010, .022, .050), up_); }      // d'en haut, tout le bas s'éloigne
		if (!solid && !blade) { c += mix(vec3(1., .72, .42), vec3(1., .20, .10), evil) * .30 * exp(-pow((sd - 1.5) / 2.6, 2.)); }
		if (is.z == -230.) {
			float on = 0.;
			for (int i = 0; i < 3; i++) { vec2 d = weld[i].zw - weld[i].xy, q = at.xy - weld[i].xy; float l = max(length(d), 1.), s = dot(q, d) / l; if (s > 0. && s < l && abs(s - weld_at[i].x) > weld_at[i].y && abs(cross2(q, d)) / l < 90.) { on = 1.; } }
			c = a * mix(vec3(.34, .40, .62), vec3(2.6, 1.75, .85), on);
		} else if (!deep) { c = mix(c, c * .42 + vec3(.008, .012, .030), down_); }
		ALBEDO = clamp(c, 0., 1.);
	}
	}
}
