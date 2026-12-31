shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le fond de la machine (boot.gd) : une page grise, éclairée, et des lettres debout. ROGUE la relit ligne par ligne, et sa lumière part
// de son œil. Le noir n'a que deux causes, une ligne déjà relue ou une ombre : les deux abritent. Rien d'autre n'est noir ici.
// L'ombre est vraie : de chaque point du sol, un rayon remonte vers l'œil, et on regarde quelle lettre il traverse.
// Dans le noir, des yeux : ceux de tout ce qui s'y cache. Ils se ferment tous juste avant que ROGUE se retourne.
// CUSTOM1 : nature (10 une lettre, 11 un petit programme), bord gauche de sa case, et sa phase.

uniform float now;
uniform vec3 eye_at;                      // d'où vient la lumière : l'œil de ROGUE
uniform float edge;                       // le haut de la ligne qu'il relit : au-dessus, tout est noir
uniform float line = 72.;
uniform float read_x;                     // jusqu'où il l'a relue
uniform sampler2D ink : filter_nearest, repeat_disable;      // les mots, un point par cube
uniform vec2 ink_size;
uniform int nw;
uniform vec4 word_at[96];                 // x, y, largeur, hauteur debout
uniform vec4 word_is[96];                 // sa place dans « ink », puis cubes par unité en largeur et en hauteur ; négatif : une fenêtre, pleine
uniform float slip;                       // de combien la page a défilé
uniform float beat;                       // le temps des anneaux
uniform float rage;                       // 1 : il s'est retourné
uniform float shut;                       // 1 : tous les yeux sont fermés
uniform vec2 her;
uniform vec3 paper = vec3(.56, .61, .60);
uniform vec3 dark = vec3(.012, .012, .022);      // le seul noir du lieu

varying flat vec4 is;
varying vec3 at;
varying vec3 nor;
varying flat float base;
varying float fell;                       // 1 : relue, donc couchée

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .5) * .25 + b2(g); }

// au noir, déjà relu : la distance à la marche, positive du côté éclairé
float unread(vec2 P) {
	vec2 a = P - vec2(read_x, edge);
	float up = P.y - edge, down = P.y - edge - line;
	return up < 0. ? up : (a.x > 0. ? (down > 0. ? max(a.x, down) : min(a.x, up)) : down);
}
// une lettre arrête-t-elle le rayon ? 0 non, 1 oui
float shaded(vec3 p, float own) {
	for (int i = 0; i < nw; i++) {
		vec4 b = word_at[i];
		if (abs(b.y - own) < 1. || b.y > p.y + 1.) { continue; }
		for (int k = 0; k < 2; k++) {     // sa face, puis son dos
			float y = b.y - float(k) * 9.; float u = (y - p.y) / min(eye_at.y - p.y, -.01);
			if (u <= .002 || u >= 1.) { continue; }
			float x = p.x + (eye_at.x - p.x) * u - b.x, z = mix(p.z, eye_at.z, u);
			if (x < 0. || x >= b.z || z < 0. || z >= b.w) { continue; }
			if (word_is[i].z < 0.) { return 1.; }
			if (b.y < edge + line && x + b.x < read_x) { continue; }
			vec2 t = word_is[i].xy + vec2(floor(x * word_is[i].z), floor((b.w - z) * word_is[i].w));
			if (texture(ink, (t + .5) / ink_size).r > .5) { return 1.; }
		}
	}
	return 0.;
}

// des veines qui partent de l'œil et rampent sur la page
float vein(vec2 q, float d) {
	float a = atan(q.y, q.x) * 3.8197, o = 0.;      // vingt-quatre secteurs
	for (float j = 0.; j < 2.; j++) {
		float w = a * (1. + j) + 1.6 * (noise(vec2(d * .018 + j * 9., floor(now * 1.5) * .02)) - .5) + 1.1 * (noise(q * .035 + j * 7.) - .5);
		float n = 24. * (1. + j), id = mod(floor(w), n), reach = (110. + 370. * h1(vec2(id, 3. + j))) * (1. + .5 * rage) * (.94 + .06 * sin(now * 5.));
		o = max(o, step(abs(fract(w) - .5) * d * 6.2832 / n, 5.5 * (1. - d / reach)) * step(d, reach) * step(.5, h1(vec2(id, 8. + j))));
	}
	return o;
}
// deux points pâles, qui la regardent
float eyes(vec2 P) {
	vec2 q = vec2(P.x, P.y + slip - 24.), id = floor(q / vec2(84., 72.)); float r = h1(id + 3.7);
	vec2 mid = (id + .5) * vec2(84., 72.) + floor(vec2(34. * (h1(id + 9.1) - .5), 8. * (h1(id + 5.3) - .5)) / 3.) * 3.;
	vec2 real = vec2(mid.x, mid.y - slip + 24.);
	if (r > .36 || distance(real, her) < 110.) { return 0.; }
	float open = step(.07, fract(now * (.11 + .1 * r) + r * 17.)) * (1. - shut), big = 2.;
	vec2 e = floor((q - mid) / 3.), to = sign(her - real) * step(vec2(30.), abs(her - real));
	e.x = abs(e.x + .5) - .5;             // les deux yeux d'une même tête
	vec2 u = e - vec2(3. + big, 0.); float s = sign(q.x - mid.x);
	if (abs(u.x) > big || abs(u.y) > big || (abs(u.x) == big && abs(u.y) == big && big > 1.)) { return 0.; }
	if (open < .5) { return 0.; }
	return big > 1. && vec2(u.x * s, u.y) == to ? 0. : .45 + .55 * step(r, .2);
}

void vertex() {
	is = CUSTOM1; vec3 V = VERTEX; vec3 o = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz; o.y = -o.y;
	nor = NORMAL; nor.y = -nor.y; base = o.y; fell = 0.;
	if (is.x > 9.5 && is.x < 10.5) {
		fell = o.y < edge ? 1. : o.y < edge + line ? smoothstep(0., 1., (read_x - o.x - is.y - 14.) / 64.) : 0.;
		float a = fell * PI * .5, c = cos(a), s = sin(a);
		V = vec3(V.x, V.y * c + V.z * s * 1.28, V.z * c + (12. - V.y) * s * .16);
		nor = vec3(nor.x, nor.y * c - nor.z * s, nor.z * c + nor.y * s);
	}
	VERTEX = V;
	at = (MODEL_MATRIX * vec4(V, 1.)).xyz; at.y = -at.y;
}

void fragment() {
	vec2 pix = floor(FRAGCOORD.xy); float by = bayer(pix);
	vec3 a = COLOR.rgb, c;
	float s = unread(at.xy), d = distance(at.xy, eye_at.xy);
	float k = floor((.40 + .66 * exp(-d * d / 230000.)) * (1. - .22 * rage) * 24. + by) / 24.;
	vec3 warm = mix(mix(vec3(1.), vec3(1.05, .80, .78), smoothstep(300., 900., d)), vec3(1.55, .82, .50), exp(-d / 190.));
	warm = mix(warm, vec3(1.45, .36, .30), rage);
	float ring = .93 + .10 * step(.62, fract(d / 30. - beat * .55));      // la lumière qui menace, dans tout le jeu : des anneaux qui s'éloignent
	if (is.x < 9.5) {                      // la page
		vec2 g = floor(at.xy / 3.);
		vec2 cell = mod(at.xy, vec2(36., 72.));
		vec3 lit = paper * k * warm * ring * (.96 + .07 * step(.55, noise(g / 34.) + (by - .5) * .2));
		if (cell.x < 3. && cell.y < 3.) { lit *= 1.14; }
		lit = mix(lit, vec3(.36, .03, .05) * (.7 + .5 * k), vein(at.xy - eye_at.xy, d) * .85);
		float dim = s < 0. ? 1. : shaded(vec3(at.xy, 0.), -1e4);
		c = mix(lit, dark, dim);
		if (s < -9.) { c = mix(c, vec3(.62, .66, .60), eyes(at.xy) * .8); }
		c = mix(c, mix(vec3(1., .82, .56), vec3(1., .25, .14), rage), step(0., s) * (1. - dim) * step(s, 4.5) * .85);
	} else if (is.x < 10.5) {
		float own = fell > .02 ? 0. : 1.;
		vec3 up = a * paper * k * warm * 1.9, front = a * (.52 + .20 * exp(-d / 420.)), side = a * .8 * warm;
		c = nor.z > .5 ? up : abs(nor.x) > .5 ? ((eye_at.x - at.x) * nor.x > 0. ? side : a * .34) : front;
		if (a.b > .9) {                     // le texte d'une fenêtre : toujours l'inverse de ce qu'on voit derrière lui
			vec2 e = vec2(CAMERA_POSITION_WORLD.x, -CAMERA_POSITION_WORLD.y), q = e + (at.xy - e) * CAMERA_POSITION_WORLD.z / (CAMERA_POSITION_WORLD.z - at.z);
			c = unread(q) < 0. ? vec3(.80, .79, .84) : vec3(.15, .13, .20); own = 0.;
		}
		if (own > .5 && shaded(at, base) > .5) { c *= .42; }
		vec3 flat_ = vec3(.16, .17, .21) + a * .22;      // relue : un texte gris, couché dans le noir
		c = mix(c, flat_ * (nor.y > .5 || nor.z > .5 ? 1. : .4), fell);
	} else {
		c = a * (nor.z > .5 ? 1.15 : abs(nor.x) > .5 ? .55 : .92);
		c *= s < 0. ? .62 : 1.; if (s >= 0.) { c *= mix(vec3(1.12), vec3(1.2, .5, .45), rage); }
	}
	ALBEDO = clamp(c, 0., 1.);
}
