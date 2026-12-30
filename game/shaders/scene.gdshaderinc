// Première passe : le bureau, les ombres, les fenêtres, les failles et MIA, en coordonnées logiques 1600 x 900.
// Le même dessin sert aux puzzles et au combat. Le combat ajoute un faisceau, des Sentinelles et un bouclier.
// Avec WORLD, la grande carte : les positions arrivent déjà ramenées à l'écran, le sol vient de board.gd, et la lumière
// de plusieurs lampes, dont l'œil de ROGUE. Règles dans world.gd.

uniform vec2 res;                       // taille réelle de l'image, en pixels
uniform vec2 lamp;
uniform float time;
uniform float danger;
uniform float wink;                     // ouverture des yeux
uniform float gone;                     // aspirée par la sortie
uniform float alive;
uniform float burst;
uniform float process = 0.;             // 0 à 1 : les ressources qu'elle a prises. Ses flammes grandissent, ses pixels dérapent
uniform int nb;
uniform vec4 box[8];                    // fenêtres : x, y, largeur, hauteur
uniform vec4 info[8];                   // hauteur t (0 : ombre dans edge), emplacement dans l'atlas, survol, 2 = antivirus ou 0 à 1 = abîmée
uniform int nc;
uniform vec4 cel[4];                    // cellules : x, y, éclairée
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform sampler2D desk : filter_linear, repeat_disable;
uniform sampler2D reach : filter_linear, repeat_disable;
uniform vec2 body[7];
uniform vec2 look;
uniform vec4 ga;                        // faille d'entrée
uniform vec4 gate[4];                   // failles de sortie
uniform float gate_k[4];                // leur ouverture ; -1 : aucune ; -.5 : cachée, elle grésille de temps en temps
uniform vec3 ghost;                     // où ira-t-elle ? x, y, présence
uniform vec3 scan;                      // faisceau : x, présence, avancement

// nuit
uniform float night;                    // 0 : jour, 1 : lampe éteinte
uniform float gives[8];                 // fenêtres, la nuit : 1 éclaire, 0 arrête la lumière, -1 ni l'un ni l'autre
uniform float peek;                     // pointeur sur la lampe : contour de ce que l'autre moment éclaire
const float GLOW = 150.;                // mêmes valeurs que dans logic.gd
const float FAR = 50.;

// paysage
uniform float land;                     // 0 : le bureau, 1 : la forêt
uniform sampler2D ground : filter_linear, repeat_disable;      // peint par forest.gdshader : couleurs en haut, relief et nature en bas
uniform sampler2D ground_is : filter_nearest, repeat_disable;  // la même image, sans lissage
uniform int np;
#ifdef WORLD
const int PROPS = 36;
const int EDGES = 108;
const vec2 ATLAS = vec2(2880., 2080.);   // seize emplacements
const float COLS = 4.;
uniform vec2 cam;                       // coin de l'écran sur la carte
uniform vec2 world_size;
uniform sampler2D board : filter_nearest, repeat_disable;      // peint par board.gd, un point pour 3 unités
uniform sampler2D board_is : filter_nearest, repeat_disable;   // rouge : avancement le long d'une piste ; vert : nature ; bleu : lueur
uniform int nl;
uniform vec4 light[10];                 // x, y, portée, éclat
uniform vec4 light_is[10];              // direction, demi-angle (10 : partout), halo autour, 1 : l'œil ou une patrouille
uniform vec4 hush[4];                   // nœuds et cache : leur regard s'arrête à la clôture (World.hushed)
#else
const int PROPS = 12;
const int EDGES = 72;
const vec2 ATLAS = vec2(2048.);
const float COLS = 2.;
#endif
uniform vec4 prop[PROPS];               // arbres, rochers, champignons : x, y, rayon, hauteur
uniform float prop_gives[PROPS];        // comme gives

// combat
uniform vec3 beam = vec3(0., 10., 1.);  // lampe ennemie : direction, demi-angle (10 : éclaire partout), éclat
uniform int ns;
uniform vec3 edge[EDGES];                  // ombres : six demi-plans chacune, le premier face à la lampe, voir Fight.shadow_of
uniform int nf;
uniform vec4 foe[8];                    // Sentinelle : x, y, direction, annonce (0 à 1 ; 2 : en charge)
uniform vec4 foe_is[8];                 // vie, présence, assommée, touchée
uniform vec3 foe_size;                  // demi-taille de la fenêtre, demi-largeur de la charge
uniform vec2 foe_big[8];                // taille (1, ou plus pour un super-sbire), longueur de la charge
uniform float evil;                     // 1 en combat : la lumière devient rouge
uniform vec4 shield;                    // x, y, inclinaison, présence (2 : parade parfaite possible)
uniform vec2 shield_size;
uniform float shield_worn;              // 0 neuf, 1 brisé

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
vec2 turned(vec2 v, float a) { float c = cos(a), s = sin(a); return vec2(c * v.x + s * v.y, c * v.y - s * v.x); }
const vec3 TEAL = vec3(.42, .95, .82);   // la lumière du scan
const vec3 ALARM = vec3(.95, .25, .12);
const vec3 HOT = vec3(1., .80, .26);     // attaque imminente : du jaune, pour rester visible dans la lumière rouge
vec4 soft4(sampler2D t, vec2 uv, vec2 texel, float foot) {
	vec2 o = texel * .25 * max(foot, 0.);
	return .25 * (texture(t, uv + o) + texture(t, uv - o) + texture(t, uv + vec2(o.x, -o.y)) + texture(t, uv + vec2(-o.x, o.y)));
}
// Distance signée à l'ombre : le long du rayon vers la lampe, la distance à une fenêtre est convexe.
// Même règle que box_shade dans logic.gd : changer l'un oblige à changer l'autre.
vec2 shade_of(vec2 P, vec2 from, vec4 b, float t) {
	float a = 1. / (1. + t), c = 1.;
	vec2 D = P - from;
	for (int i = 0; i < 9; i++) {
		float m = mix(a, c, .34), n = mix(a, c, .66);
		if (sb(from + D * m, b, 4.) < sb(from + D * n, b, 4.)) { c = n; } else { a = m; }
	}
	float u = (a + c) * .5;
	return vec2(sb(from + D * u, b, 4.) / u, 1. / u - 1.);
}
// La même distance pour un disque, sans tâtonner. Même règle que _disc_shade dans logic.gd.
vec2 disc_of(vec2 P, vec2 from, vec4 b, float t) {
	vec2 D = P - from, C = b.xy - from;
	float u = clamp(dot(C, D) / max(dot(D, D), 1e-4), 1. / (1. + t), 1.);
	return vec2((length(D * u - C) - b.z) / u, 1. / u - 1.);
}
// La nuit, même règle que glowing dans logic.gd : distance signée à ce que les fenêtres claires éclairent (positive : éclairé),
// force de la lumière, et la même sans tenir compte des fenêtres sombres.
vec3 moon(vec2 P) {
	vec3 m = vec3(-1e5, 0., 0.);
	for (int i = 0; i < nb; i++) {
		if (gives[i] < .5) { continue; }
		float q = sb(P, box[i], 0.), s = GLOW - q, k = clamp(1. - max(q, 0.) / GLOW, 0., 1.);
		m.z = max(m.z, k);
		for (int j = 0; j < nb && s > -30.; j++) {
			if (gives[j] == 0.) { s = min(s, shade_of(P, box[i].xy + box[i].zw * .5, box[j], FAR).x); }
		}
		for (int j = 0; j < np && s > -30.; j++) {
			if (prop_gives[j] == 0.) { s = min(s, disc_of(P, box[i].xy + box[i].zw * .5, prop[j], FAR).x); }
		}
		m.x = max(m.x, s);
		m.y = max(m.y, k * smoothstep(-3., 3., s));
	}
	for (int i = 0; i < np; i++) {
		if (prop_gives[i] < .5) { continue; }
		float q = length(P - prop[i].xy) - prop[i].z, s = GLOW - q, k = clamp(1. - max(q, 0.) / GLOW, 0., 1.);
		m.z = max(m.z, k);
		for (int j = 0; j < nb && s > -30.; j++) {
			if (gives[j] == 0.) { s = min(s, shade_of(P, prop[i].xy, box[j], FAR).x); }
		}
		for (int j = 0; j < np && s > -30.; j++) {
			if (prop_gives[j] == 0.) { s = min(s, disc_of(P, prop[i].xy, prop[j], FAR).x); }
		}
		m.x = max(m.x, s);
		m.y = max(m.y, k * smoothstep(-3., 3., s));
	}
	return m;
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
	vec3 alb;
	float is = 0.;                       // nature du point : .25 eau, .5 rocher, .75 feuillage, 1 champignon
#ifdef WORLD
	vec2 G0 = P + cam;                   // le sol : de gros points, un arbre à fils qui ondule un peu
	n = vec2(0.);
	float solid = 0.;
	for (int i = 0; i < np; i++) {
		vec2 d = P - prop[i].xy;
		float l = length(d) / prop[i].z;
		if (l > 1.06) { continue; }
		if (prop_gives[i] < -.5) { G0 += vec2(sin(time * .9 + prop[i].x * .01 + cam.x * .01 + d.y * .03), cos(time * .7 + d.x * .03)) * 3.4 * l * l; }
		n = d / prop[i].z * .8;
		solid = 1.;
	}
	vec3 now = texture(board_is, G0 / world_size).rgb;
	alb = texture(board, G0 / world_size).rgb * step(0., G0.y);
	is = solid * .75;
#else
	if (land > .5) {
		alb = texture(ground, UV * vec2(1., .5)).rgb;
		vec3 g = texture(ground_is, UV * vec2(1., .5) + vec2(0., .5)).rgb;
		n = (g.rg * 2. - 1.) * 1.3;
		is = g.b;
	} else { alb = wall(P, n); }
#endif
	vec4 dk = soft4(desk, UV, 1. / vec2(2400., 1350.), 2400. / res.x);
	alb = mix(alb, dk.rgb / max(dk.a, .001), dk.a);
	n *= 1. - dk.a;
	alb = mix(alb, vec3(dot(alb, vec3(.42, .42, .16))) * vec3(.94, .98, 1.12), .62 * night * (1. - dk.a));      // la nuit, les couleurs s'éteignent
	float bar = step(P.y, 36.);

	// lumière et ombres
#ifdef WORLD
	float sd = -1e5, red = 0.;           // sd : distance au bord de la lumière, positive dedans
	vec3 L = vec3(0.), high = vec3(0.);  // high : ce que reçoit le dessus des objets, que leur propre ombre ne cache pas
	float quiet = 0.;
	for (int i = 0; i < 4; i++) { vec2 k = step(hush[i].xy, P) * step(P, hush[i].xy + hush[i].zw); quiet = max(quiet, k.x * k.y); }
	for (int i = 0; i < nl; i++) {
		vec2 D = light[i].xy - P;
		float d = length(D), far = light[i].z, s = far - d;
		if (s < -40.) { continue; }
		bool eye_on = light_is[i].w > .5;
		if (eye_on && quiet > .5) { continue; }
		if (light_is[i].y < 4.) { s = min(s, max((light_is[i].y - abs(mod(atan(-D.y, -D.x) - light_is[i].x + PI, TAU) - PI)) * d, light_is[i].z - d)); }
		float bare = s, tall = eye_on ? mix(FAR, .9, evil) : FAR;
		for (int j = 0; j < nb && s > -30.; j++) {
			if (gives[j] != 0. || eye_on && (info[j].x <= 0. || sb(light[i].xy, box[j], 0.) < 20.)) { continue; }
			s = min(s, shade_of(P, light[i].xy, box[j], tall).x);
		}
		for (int j = 0; j < np && s > -30.; j++) {
			float near = length(prop[j].xy - light[i].xy) - prop[j].z;
			if (near > far || near < 20.) { continue; }
			s = min(s, disc_of(P, light[i].xy, prop[j], tall).x);
		}
		if (eye_on) {
			for (int k = 0; k < ns; k++) {
				float m = -1e5;
				for (int j = 0; j < 6; j++) { m = max(m, dot(edge[k * 6 + j], vec3(P, 1.))); }
				s = min(s, m);
			}
		}
		float k = clamp(1. - d / far, 0., 1.), soft = 2. + 11. * d / far, bad = eye_on ? evil : 0.;
		float waves = .90 + .16 * step(.62, fract(d / 26. - time * (eye_on ? 1.6 : .55)));      // un scan : des anneaux qui s'éloignent
		vec3 tint = mix(mix(vec3(1., .66, .30), vec3(1., .84, .56), k), mix(vec3(.78, .05, .05), vec3(1.10, .20, .09), k), bad);
		tint *= (.42 + 1.05 * k * k) * light[i].w * waves * clamp(.94 + .42 * dot(n, D / max(d, 1.)), .72, 1.4);
		L += tint * smoothstep(-soft, 3., s);
		high += tint * smoothstep(-16., 16., bare);
		if (s > sd) { sd = s; red = bad; }
	}
	float d = length(lamp - P), at = 1. / (1. + pow(d / 640., 2.)), day = beam.z, sh = smoothstep(-3., 3., sd), rc = 0., wide = 0.;
	L = mix(L, max(L, high * .92), solid);
	L = mix(L, vec3(.42, .46, .62), bar);
	vec3 warm = mix(vec3(1., .72, .42), vec3(1., .20, .10), red), pale = mix(vec3(1., .88, .74), vec3(1., .46, .36), evil), mo = vec3(-1e5, 0., 0.);
	vec3 dim = vec3(.30, .37, .58) * clamp(1. + .5 * dot(n, vec2(-.6, -.8)), .6, 1.5) * (1. - .22 * evil);
	vec3 c = mix(alb * dim * (1. - .6 * min(L.r * 1.6, 1.)) + mix(alb, vec3(dot(alb, vec3(.36, .44, .20))) * 1.45, .66) * L, alb * L, bar);      // en pleine lumière, les couleurs du vernis s'effacent sous l'ambre
	if (bar < .5) {                      // les pistes portent des signaux, les voyants luisent
		float run = fract(now.r * 9. - time * .42), sig = step(.12, now.g) * step(now.g, .4) * step(.004, now.r);
		c += mix(vec3(.10, .85, .72), vec3(.62, .40, 1.), step(.33, now.g)) * sig * (smoothstep(.90, 1., run) * 1.05 + .035);
		c += vec3(.36, .56, 1.) * step(.12, now.g) * step(now.g, .4) * step(.004, now.r) * alive * (1. - gone) * exp(-length(P - body[0]) / 80.) * (.45 + .9 * smoothstep(.6, 1., fract(now.r * 40. - time * 2.4)));      // les pistes s'éveillent sous elle
		c += alb * now.b * (.75 + .45 * sin(time * 1.6 + G0.x * .021 + G0.y * .013));
	}
	c += warm * .30 * exp(-pow((sd - 1.) / 2.2, 2.)) * step(36., P.y);
	for (int i = 0; i < nl; i++) {       // les lampes fixes : une ampoule dans sa douille
		if (light_is[i].w > .5) { continue; }
		float q = length(light[i].xy - P);
		c += vec3(1., .62, .28) * .34 * light[i].w * exp(-max(q - 15., 0.) / 16.);
		c = mix(c, vec3(.16, .12, .14), smoothstep(24., 22.6, q));
		c = mix(c, mix(vec3(.30, .24, .24), vec3(.62, .58, .60), .6 * smoothstep(9., 2., length(light[i].xy - P + vec2(4., 5.)))), smoothstep(17.6, 16.2, q));
		c = mix(c, mix(vec3(1., .72, .36), vec3(1.25, 1.12, .92), smoothstep(16., 2., length(light[i].xy - P + vec2(4., 5.)))), smoothstep(17.6, 16.2, q) * light[i].w);
	}
#else
	float sd = 1e5, wide = 0.;
	for (int i = 0; i < nb; i++) {
		if (info[i].x <= 0.) { continue; }
		vec2 s = shade_of(P, lamp, box[i], info[i].x);
		if (s.x < sd) { sd = s.x; wide = s.y; }
	}
	for (int i = 0; i < np; i++) {
		vec2 s = disc_of(P, lamp, prop[i], prop[i].w);
		if (s.x < sd) { sd = s.x; wide = s.y; }
	}
	vec2 D = lamp - P;
	float d = length(D);
	for (int i = 0; i < ns; i++) {
		float m = -1e5;
		for (int j = 0; j < 6; j++) { m = max(m, dot(edge[i * 6 + j], vec3(P, 1.))); }
		if (m < sd) { sd = m; wide = clamp(-dot(edge[i * 6], vec3(P, 1.)) / max(dot(edge[i * 6], vec3(lamp, 1.)), 1.), 0., 1.); }
	}
	float inside = 1.;                   // hors du faisceau, le dessus des arbres reste sombre aussi
	if (beam.y < 4.) {
		float m = max((beam.y - abs(mod(atan(-D.y, -D.x) - beam.x + PI, TAU) - PI)) * d, 170. - d);      // 170 : Fight.AURA
		if (m < sd) { sd = m; wide = min(.5, d / 2000.); }
		inside = smoothstep(-16., 16., m);
	}
	float soft = 2. + 13. * wide, sh = max(smoothstep(-soft, 3., sd), bar);
	float top = step(.4, is);            // le dessus d'un arbre reste au soleil : son ombre est derrière lui
	sh = max(sh, top * .92 * inside);
	float at = 1. / (1. + pow(d / 640., 2.)), wrap = clamp(.94 + .42 * dot(n, D / max(d, 1.)), .72, 1.4);
	vec3 warm = mix(mix(vec3(1., .74, .50), vec3(1., .90, .74), at), mix(vec3(.74, .04, .055), vec3(1.10, .19, .09), at * at), evil);
	warm = mix(warm, mix(vec3(.93, .88, .60), vec3(1.02, .98, .80), at), land * (1. - evil));      // en forêt, un soleil vert et or
	warm *= mix(1., .70 + .60 * noise(P * .0075 + vec2(time * .16, -time * .23)), evil);     // elle fume
	vec3 pale = mix(vec3(1., .90, .80), vec3(1., .46, .36), evil);
	float day = beam.z * (1. - night);
	vec3 mo = night > 0. || peek > 0. ? moon(P) : vec3(-1e5, 0., 0.);
	vec3 L = warm * (.36 + .84 * at) * wrap * sh * day + vec3(.70, .84, 1.10) * smoothstep(-3., 3., mo.x) * (.50 + .80 * mo.y * mo.y) * night;
	L = mix(L, mix(vec3(.80, .74, .70), vec3(.42, .46, .62), night), bar);
	float relief = dot(alb, vec3(.45, .40, .15));            // les plis du fond se creusent, comme de la chair
	L *= mix(1., clamp(relief * relief * 4.4, .48, 1.25), evil * step(dk.a, .5) * (1. - bar));
	float rc = texture(reach, UV).r;
	vec3 dim = mix(vec3(.060, .060, .105), vec3(.170, .085, .250), smoothstep(.2, .8, rc));
	vec3 blue = mix(vec3(.045, .058, .150), vec3(.120, .150, .400), smoothstep(.2, .8, rc)) * clamp(1. + .55 * dot(n, vec2(-.6, -.8)), .55, 1.6);      // clair de lune sur les plis
	vec3 c = alb * (mix(dim, blue, night) + L + top * night * (vec3(.10, .13, .26) + vec3(.34, .42, .56) * mo.z * mo.z));
	if (land > .5) {
		if (is > .9) { c += alb * vec3(.55, .80, 1.) * (.12 + night * (.75 + .12 * sin(time * 1.7 + P.x * .02))); }      // les champignons luisent
		if (is > .2 && is < .3) {        // reflets
			vec2 u = floor(P / 4.);
			float g = step(.80, noise(vec2(u.x * .10 + time * .25, u.y * .55)) * .6 + noise(vec2(u.x * .16 - time * .4, u.y * .7 + 9.)) * .5);
			c += g * mix(vec3(.30, .32, .22) * sh, vec3(.05, .08, .16) + vec3(.2, .3, .4) * mo.y, night);
		}
		vec2 u = floor(P / 150.), v = (u + .5 + .36 * vec2(sin(time * .31 + h1(u) * 40.), cos(time * .23 + h1(u + 3.) * 40.))) * 150.;      // lucioles
		float fly = smoothstep(.55, 1., sin(time * (.8 + h1(u + 8.)) + h1(u + 5.) * 40.)) * step(.45, h1(u + 11.)) * step(36., P.y);
		c += vec3(.80, 1., .45) * night * fly * (step(length(P - v), 3.) + .20 * exp(-length(P - v) / 9.));
	}
	c += warm * .11 * exp(-pow((sd - 1.) / 2., 2.)) * (.35 + at) * step(36., P.y) * day;
	c += vec3(.55, .78, 1.) * .34 * exp(-pow((mo.x - 1.) / 2., 2.)) * step(36., P.y) * night;
	if (peek > 0.) {
		float o = mix(mo.x, sd, step(.5, night));
		c += mix(vec3(.55, .80, 1.), vec3(1., .74, .40), step(.5, night)) * .60 * peek * exp(-pow(o / 1.5, 2.)) * step(.45, fract((P.x + P.y) / 20. - time * .5)) * step(36., P.y);
	}
	c += vec3(.46, .22, .70) * .075 * smoothstep(.4, 1., rc) * smoothstep(.56, .74, noise(vec2(P.x * .04, P.y * .16) + vec2(time * .5, floor(time * 6.)))) * (1. - sh) * (1. - night);
	if (scan.y > .0) {
		float bq = P.x - scan.x, g = exp(-pow(bq / 7., 2.)) * 1.1 + exp(-abs(bq) / 34.) * .40 + step(bq, 0.) * exp(bq / 150.) * .22;
		c += vec3(.42, .95, .82) * g * scan.y * (.8 + .35 * h1(vec2(floor(P.y / 4.), floor(time * 30.)))) * step(36., P.y);
	}

#endif
	// le chemin d'une charge : un scan qui se remplit, puis vire au rouge quand la direction est fixée
	for (int i = 0; i < nf; i++) {
		float k = foe[i].w;
		if (k <= 0. || k > 1.) { continue; }
		vec2 q = turned(P - foe[i].xy, foe[i].z);
		float side = foe_size.z * foe_big[i].x - abs(q.y), on = step(0., q.x) * smoothstep(1., -1., q.x - foe_big[i].y) * step(36., P.y);
		float g = step(0., side) * (.10 + .24 * step(q.x, k * foe_big[i].y) + .8 * exp(-pow((q.x - k * foe_big[i].y) / 6., 2.))) + .75 * exp(-pow(side / 2.2, 2.));
		g *= on * (.8 + .35 * h1(vec2(floor(q.x / 4.), floor(time * 30.))));
		if (k < .68) { c += TEAL * g; } else { c = mix(c, HOT, min(g * 1.7, 1.)); }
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
		c *= 1. - .38 * exp(-max(q, 0.) / 9.) * step(0., q) * (1. - night * abs(gives[i]));
		if (q < .8) {
			vec2 f = P - b.xy, tl = vec2(mod(info[i].y, COLS), floor(info[i].y / COLS)) * vec2(720., 520.);
			float rot = info[i].w > 1. ? 0. : info[i].w, torn = 0.;
			if (rot > 0.) {              // abîmée : des lignes glissent, des blocs manquent, comme au bord des failles
				float row = floor(f.y / 9.), T = floor(time * 9.);
				f.x = clamp(f.x + (h1(vec2(row, T)) - .5) * 70. * step(1. - rot * .3, h1(vec2(row, T + 3.))), 2., b.z - 2.);
				vec2 u = floor(f / vec2(26., 9.));
				torn = step(1. - rot * rot * .7, h1(u + 7. * info[i].y) + .12 * (h1(u + T) - .5));
			}
			vec4 t = soft4(atlas, (tl + f * 2. + 1.) / ATLAS, 1. / ATLAS, 3200. / res.x);
			vec2 w = lamp - P;
			float dd = length(w), aw = day / (1. + pow(dd / 600., 2.));
			vec3 k = t.rgb * mix(vec3(.44, .40, .44) + pale * (.18 * beam.z + .48 * aw), abs(gives[i]) > .5 ? vec3(.90, .98, 1.10) : vec3(.36, .40, .58) + vec3(.34, .42, .56) * mo.z * mo.z, night);
#ifdef WORLD
			k = t.rgb * (vec3(.66, .69, .82) * (1. - .15 * evil) + min(high, vec3(.9)) * .42);      // un écran éclaire un peu lui-même
#endif
			vec2 g = vec2(sb(P + vec2(1., 0.), b, 8.) - sb(P - vec2(1., 0.), b, 8.), sb(P + vec2(0., 1.), b, 8.) - sb(P - vec2(0., 1.), b, 8.)) * .5;
			k += mix(vec3(1., .74, .48), vec3(1., .22, .14), evil) * exp(-pow((q + 1.2) / 1.5, 2.)) * max(dot(g, w / max(dd, 1.)), 0.) * (.30 + .9 * aw);
			if (info[i].w > 1.5) {       // barre d'avancement de l'antivirus
				vec4 br = vec4(20., b.w - 46., b.z - 40., 22.);
				vec2 e = f - br.xy;
				if (e.x > 0. && e.y > 0. && e.x < br.z && e.y < br.w) {
					float fl = step(e.x / br.z, scan.z) * step(.18, fract(e.x / 14.));
					k = mix(vec3(.05, .10, .09), mix(vec3(.20, .62, .52), vec3(.95, .25, .12), step(.8, scan.z) * (.5 + .5 * sin(time * 18.))), fl);
				}
			}
			k += vec3(.42, .95, .82) * .16 * exp(-pow((P.x - scan.x) / 16., 2.)) * scan.y;
			if (torn > 0.) {
				float ch = h1(floor(f / vec2(26., 9.)) + floor(time * 9.));
				k = mix(vec3(.012, .006, .018), ch < .33 ? vec3(.85, .10, .30) : (ch < .66 ? vec3(.10, .55, .75) : vec3(.55, .20, .85)), step(.80, h1(floor(f / vec2(9.)) + floor(time * 9.))) * .8);
			}
			k += vec3(1., .42, .18) * .6 * info[i].z * exp(-pow((q + 1.4) / 1.8, 2.));
			c = mix(c, k, smoothstep(.8, -.6, q));
		}
	}

	// Sentinelles : de petites fenêtres de l'antivirus, avec un œil. Leur barre est leur vie.
	for (int i = 0; i < nf; i++) {
		float big = foe_big[i].x;
		vec2 h = foe_size.xy * big;
		vec4 b = vec4(foe[i].xy - h, h * 2.), st = foe_is[i];
		vec2 f = P - b.xy;
		if (foe[i].w < 0.) { f += (vec2(h1(vec2(floor(time * 30.), 1.)), h1(vec2(floor(time * 30.), 2.))) - .5) * -14. * foe[i].w; }
		if (foe[i].w > 0.) { f.x += (h1(vec2(floor(f.y / 6.), floor(time * 20.))) - .5) * (foe[i].w > 1. ? 26. : 12.) * step(.55, h1(vec2(floor(f.y / 6.), floor(time * 20.) + 5.))); }
		float q = sb(f, vec4(0., 0., h * 2.), 6.);
		if (q > 70.) { continue; }
		float here = step(h1(floor(f / vec2(13., 7.)) + floor(time * 14.)), st.y), hot = foe[i].w > 1. ? 1. : step(.68, abs(foe[i].w));
		vec3 glow = mix(TEAL, HOT, hot) * (1. - st.z);
		c *= 1. - .38 * exp(-max(q, 0.) / 9.) * step(0., q) * st.y;
		c += glow * .22 * exp(-max(q, 0.) / 16.) * step(0., q) * st.y;
		if (q < .8 && here > 0.) {
			vec3 t = mix(vec3(.357, .341, .310), vec3(.227, .216, .196), f.y / 14.);
			for (int j = 0; j < 3; j++) {
				t = mix(t, j == 0 ? vec3(.925, .416, .200) : vec3(.553, .529, .486), smoothstep(.6, -.6, length(f - vec2(9. + float(j) * 9., 7.5)) - 3.));
			}
			if (f.y > 14.) {
				t = vec3(.05, .10, .09) + .035 * step(.5, fract(f.y / 6.));
				vec2 g = (floor((f - vec2(h.x, h.y + (big > 1. ? 1. : 0.))) / 3.) * 3. + 1.5) / big, look_at = vec2(cos(foe[i].z), sin(foe[i].z)) * vec2(9., 4.);
				float open_eye = mix(1., .16, st.z), white = step(length(g / vec2(23., 12.5 * open_eye)), 1.);
				t = mix(t, mix(vec3(.62, .95, .86), vec3(1., .90, .55), hot), white);
				t = mix(t, vec3(.03, .06, .06), step(length((g - look_at) / (big > 1. ? vec2(4., 10.) : vec2(6.5))), 1.) * white * (1. - st.z));
				vec2 e = f - vec2(6., h.y * 2. - 6. - 7. * big);
				if (e.x > 0. && e.y > 0. && e.x < h.x * 2. - 12. && e.y < 7. * big) {
					float at_x = e.x / (h.x * 2. - 12.);
					t = mix(vec3(.10, .17, .16), mix(vec3(.30, .82, .70), HOT, hot), step(at_x, st.x) * step(.12, fract(at_x * (big > 1. ? 14. : 5.))));
				}
			}
			vec2 w = lamp - P;
			float dd = length(w), aw = beam.z / (1. + pow(dd / 600., 2.));
			vec3 k = t * (vec3(.62, .60, .62) + pale * (.18 * beam.z + .42 * aw)) + t * glow * .25;
			k = mix(k, vec3(.80, .76, .74) * (.55 + .4 * aw), .62 * st.z);      // « not responding » : elle pâlit
			k += glow * .55 * exp(-pow((q + 1.2) / 1.6, 2.));
			k = mix(k, vec3(1., .96, .90), st.w);
			c = mix(c, k, smoothstep(.8, -.6, q));
		}
	}

#ifndef WORLD
	// failles
	float f1;
	float r1 = rift(P, ga, .86, f1);
	float ch = h1(floor(P / vec2(26., 9.)) + floor(time * 9.));
	vec3 fc = ch < .33 ? vec3(.85, .10, .30) : (ch < .66 ? vec3(.10, .55, .75) : vec3(.55, .20, .85));
	c = mix(c, fc * .8, (f1 - r1) * .55);
	for (int i = 0; i < 4; i++) {
		if (gate_k[i] < 0.) {
			if (gate_k[i] > -.9) {
				float f0, r0 = rift(P, gate[i], .06, f0), on = time > 0. ? step(.72, h1(vec2(floor(time * 2.6), 4.))) : .5;
				c = mix(c, fc * 1.1, max(f0, r0) * on * step(.45, h1(floor(P / vec2(26., 9.)) + floor(time * 12.))) * .8);
			}
			continue;
		}
		float f2, r2 = rift(P, gate[i], .25 + .72 * gate_k[i], f2);
		c = mix(c, mix(vec3(.45, .05, .08), fc * 1.25, gate_k[i]), (f2 - r2) * (.45 + .45 * gate_k[i]));
		r1 = max(r1, r2);
	}
	vec3 vo = vec3(.012, .006, .018) + .05 * step(.93, h1(floor(P / vec2(5., 3.)) + floor(time * 14.)));
	c = mix(c, vo, r1);

#endif
	// MODE 4, d'après le dessin de Moussa (docs/dessins) : une boule bleue au contour indigo, une couronne de flammes, des yeux blancs
	float row = floor(P.y / 7.), jit = step(.90 - .35 * danger - .5 * burst, h1(vec2(row, floor(time * 11.))));
	vec2 B = P + vec2((h1(vec2(row, floor(time * 11.) + 5.)) - .5) * jit * (24. + 40. * (danger + burst)), 0.);
	float m = 1e5, wob = fbm(B * .042 + vec2(time * .5, time * .9));
	for (int i = 0; i < 7; i++) {
		float r = (24. - float(i) * 3.) * alive * (1. - gone), q = length((B - body[i]) * vec2(1., .92)) - r, h = clamp(.5 + .5 * (q - m) / 16., 0., 1.);
		m = mix(q, m, h) - 16. * h * (1. - h);
	}
	m += (wob - .5) * (5. + 16. * danger) * smoothstep(0., 26., length(B - body[0]));
	// la couronne : quatre flammes, qui penchent à l'opposé de la marche
	vec2 H = B - body[0], lean = clamp((body[3] - body[0]) * .45, vec2(-17.), vec2(17.));
	float big = alive * (1. - gone), fire = 1e5, tipward = 0.;
	for (int i = 0; i < 4; i++) {
		float fi = float(i), side = (fi - 1.5) / 1.5;
		vec2 root = vec2(side * 17.5, -10. - 8. * (1. - side * side)) * big;
		vec2 way = vec2(side * 9. + 2.5 * sin(time * 2.3 + fi * 1.9), -(i == 2 ? 37. : (i == 0 ? 31. : 25.)) * (.92 + .12 * sin(time * (3.1 + fi) + fi * 2.)) * (1. + .45 * process)) * big + lean;
		vec2 v = H - root;
		float h = clamp(dot(v, way) / max(dot(way, way), 1.), 0., 1.);
		v -= way * h + vec2(sin(h * 3.4 + time * 4.6 + fi) * 3. * h, 0.);
		float q = length(v) - mix(9.5, 1.2, h) * big;
		if (q < fire) { fire = q; tipward = h; }
	}
	float ball = m, join = clamp(.5 + .5 * (fire - m) / 5., 0., 1.);
	m = mix(fire, m, join) - 5. * join * (1. - join);
	float over = 0.;
	for (int i = 0; i < nb; i++) { if (sb(body[0], box[i], 8.) < -4.) { over = 1.; } }
	for (int i = 0; i < np; i++) { if (length(body[0] - prop[i].xy) < prop[i].z - 4.) { over = 1.; } }
	float a = smoothstep(3., -6., m) * mix(1., .80, over);
	vec3 skin = mix(vec3(0., .55, .86), vec3(.05, .74, 1.), smoothstep(-26., 14., -H.y - abs(H.x) * .4));      // plus claire en haut
	skin = mix(skin, vec3(.30, .84, 1.), .75 * smoothstep(-13., -9., ball) * smoothstep(-5., -8., ball) * smoothstep(-4., 10., -H.y + H.x * .3));      // le reflet, en arc
	skin = mix(skin, vec3(.90, .98, 1.), .8 * step(.35, tipward) * step(tipward, .86) * smoothstep(-3.4, -4.4, fire) * step(fire, ball));      // et un trait blanc dans chaque flamme
	skin = mix(skin, vec3(.20, .22, .74), smoothstep(-4.4, -3., m));      // le contour
	float slip_ = step(.988 - .05 * process, h1(floor(B / vec2(11., 4.)) + floor(time * 9.)));      // le « glitched process » : quelques pixels d'ailleurs
	skin = mix(skin, h1(floor(B / vec2(11., 4.)) + 3.) < .5 ? vec3(.85, .10, .45) : vec3(.55, .25, 1.), slip_ * .85);
	skin = mix(skin, vec3(1., .62, .52), danger * .20 * (.5 + .5 * sin(time * 26.)));      // elle brûle, mais reste bleue : dans la lumière rouge, on doit la voir
	c = mix(c, skin, smoothstep(1., -1.2, m) * mix(1., .86, over) * step(.02, alive));
	float rim = exp(-pow((m - 1.) / 3., 2.)) * alive * (1. - gone);
	c += mix(vec3(.16, .36, 1.), vec3(.55, .50, 1.), danger) * (rim * .22 + .20 * exp(-max(m, 0.) / 20.) * step(0., m) * alive * (1. - gone));
	c += vec3(1., .40, .12) * danger * .22 * exp(-max(m - 5., 0.) / 12.) * step(5., m) * alive;
	vec2 eye = body[0] + look * 7. + vec2(0., -4.);
	for (int s = -1; s <= 1; s += 2) {
		vec2 v = B - eye - vec2(float(s) * 7.5, 0.);
		float q = length(v / vec2(3., max(6.6 * wink, .7)));
		c = mix(c, vec3(1.), smoothstep(1.2, .8, q) * step(.02, alive) * (1. - gone));
	}

	// le bouclier : une petite fenêtre tenue de profil, sa barre de titre vers l'ennemi
	if (shield.w > 0.) {
		vec2 v = turned(P - shield.xy, shield.z), w = lamp - P;
		float q = sb(v, vec4(-shield_size, shield_size * 2.), 4.);
		c *= 1. - .38 * exp(-max(q, 0.) / 9.) * step(0., q);
		if (q < .8) {
			vec3 t = v.x < 0. ? vec3(.725, .478, .341) : vec3(1., .50, .14);
			t = mix(t, vec3(1.), step(abs(v.x + 5.), 1.) * step(abs(v.y + 6.), 30.));
			for (int j = 0; j < 3; j++) { t = mix(t, vec3(1.), smoothstep(.6, -.6, length(v - vec2(4.5, -shield_size.y + 10. + float(j) * 9.)) - 2.6)); }
			t = mix(t, vec3(1.), step(-2.2, q));
			vec3 k = t * (vec3(.62, .58, .60) + pale * .66 * beam.z / (1. + pow(length(w) / 600., 2.)));
			k += vec3(1., .42, .18) * .6 * exp(-pow((q + 1.4) / 1.8, 2.));
			float gap = step(h1(floor((v + 60.) / vec2(5., 7.)) + floor(time * 9.) * .01), shield_worn * shield_worn * .75);
			k = mix(k, mix(vec3(.012, .006, .018), vec3(.55, .20, .85), step(.75, h1(floor(v / 5.) + floor(time * 9.)))), gap);
			k = mix(k, vec3(1., .96, .90), .7 * step(1.5, shield.w));
			c = mix(c, k, smoothstep(.8, -.6, q));
		}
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
