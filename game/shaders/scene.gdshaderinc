// Première passe : le sol, les ombres, les fenêtres et MODE 4, en coordonnées logiques 1600 x 900.
// FOREST en plus : Thread Forest, dont le décor et la lumière viennent de forest.gd.
// Sans WORLD, l'arène de DEBUG : une lampe ennemie, des ombres données par six demi-plans. Avec WORLD, la grande carte et le
// bureau du début : les positions arrivent déjà ramenées à l'écran, et la lumière vient de plusieurs lampes. Règles dans world.gd.

uniform vec2 res;                       // taille réelle de l'image, en pixels
uniform vec2 lamp;
uniform float time;
uniform float danger;
uniform float wink;                     // ouverture des yeux
uniform float gone;                     // aspirée par la sortie
uniform float alive;
uniform float burst;
uniform float process = 0.;             // 0 à 1 : les ressources qu'elle a prises. Ses flammes grandissent, ses pixels dérapent
uniform float wild = 1.;                // 0 : l'orbe des débuts, 1 : éveillée
uniform int nb;
uniform vec4 box[16];                    // fenêtres : x, y, largeur, hauteur
uniform vec4 info[16];                   // hauteur t (0 : l'ombre pour l'œil est dans edge ; -1 : pas d'ombre), emplacement dans l'atlas, survol, abîmée
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform sampler2D desk : filter_linear, repeat_disable;
uniform vec2 body[7];
uniform vec2 look;
uniform float mood;                     // 1 : elle se bat, ses yeux se plissent
uniform vec4 gate;                      // une faille, au bord de l'écran
uniform float gate_k = -1.;             // son ouverture ; -1 : aucune

#ifdef WORLD
const int PROPS = 36;
const int EDGES = 108;
const vec2 ATLAS = vec2(2880., 2600.);   // vingt emplacements
const float COLS = 4.;
const float FAR = 50.;                   // World.FAR
const float INSET = 9.;                  // Logic.INSET
uniform vec2 cam;                       // coin de l'écran sur la carte
uniform vec2 world_size;
uniform sampler2D board : filter_nearest, repeat_disable;      // peint par board.gd, un point pour 3 unités
uniform sampler2D board_is : filter_nearest, repeat_disable;   // rouge : avancement le long d'une piste ; vert : nature ; bleu : lueur
uniform int nl;
uniform vec4 light[10];                 // x, y, portée, éclat
uniform vec4 light_is[10];              // direction, demi-angle (10 : partout), halo autour, 1 : l'œil ou une patrouille
uniform vec4 hush[4];                   // nœuds et cache : leur regard s'arrête à la clôture (World.hushed)
// Distance au bord des lieux où leur regard ne va pas, négative dedans. w < 0 : un cercle, de rayon z (World.hushed).
float haven(vec2 P) {
	float o = 1e4;
	for (int i = 0; i < 4; i++) { vec4 h = hush[i]; vec2 q = abs(P - h.xy - h.zw * .5) - h.zw * .5; o = min(o, h.w < 0. ? length(P - h.xy) - h.z : length(max(q, 0.)) + min(max(q.x, q.y), 0.)); }
	return o;
}
uniform int np;
uniform vec4 prop[PROPS];               // arbres et composants : x, y, rayon, hauteur
uniform float prop_is[PROPS];           // -1 : un arbre à fils, qui ondule
uniform float indoor = 0.;              // 1 : le bureau du début, son papier peint et sa lumière chaude
uniform float scorch = 0.;                // le bureau : 0, un beau soleil ; 1, sa lumière brûle
uniform float under = 0.;                // 1 : elle est passée sous le bureau ; on voit ce que filme crossing.gd
uniform sampler2D below : filter_nearest, repeat_disable;      // son image, deux points par point gardé
uniform mat3 lay;                       // dans le puits : d'un point de l'écran à un point du jeu (crossing.sheet, inversée)
uniform float hunt = 0.;                // la poursuite : dans le puits, l'œil brûle
uniform vec3 ambient = vec3(.30, .37, .58);      // ce qu'on voit sans lumière : bleu nuit dans la forêt, cuivre dans le colisée
uniform sampler2D relief : filter_nearest, repeat_disable;     // Thread Forest : le décor en volume, déjà éclairé (forest.gd)
uniform vec2 slip;                      // le reste, quand la caméra tombe entre deux gros points
uniform float tall = 50.;               // hauteur des ombres d'une lampe fixe. Sur le bureau docile, elles sont courtes
#else
const int EDGES = 72;
const vec2 ATLAS = vec2(2048.);
const float COLS = 2.;
#endif
// combat
uniform vec3 beam = vec3(0., 10., 1.);  // lampe ennemie : direction, demi-angle (10 : éclaire partout), éclat
uniform int ns;
uniform vec3 edge[EDGES];                  // ombres : six demi-plans chacune, le premier face à la lampe, voir Fight.shadow_of
uniform int nf;
uniform vec4 foe[8];                    // Sentinelle : x, y, direction, annonce (0 à 1 ; 2 : en charge)
uniform vec4 foe_is[8];                 // vie, présence, assommée, touchée
uniform vec3 foe_size;                  // demi-taille de la fenêtre, demi-largeur de la charge
uniform vec3 foe_big[8];                // taille (1, ou plus pour un super-sbire), longueur de la charge, 1 si elle traverse les fenêtres
uniform float evil;                     // 1 en combat : la lumière devient rouge
uniform vec4 shield;                    // x, y, inclinaison, présence (2 : parade parfaite possible)
uniform vec2 shield_size;
uniform float shield_worn;              // 0 neuf, 1 brisé
uniform float shield_up;                // 0 : on vient de le lever, 1 : en place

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
	vec2 D = P - from, e = vec2(D.x < 0. ? -1. : 1., D.y < 0. ? -1. : 1.) * max(abs(D), vec2(1e-3));
	vec2 p = (b.xy + 4. - from) / e, q = (b.xy + b.zw - 4. - from) / e, in_ = min(p, q), out_ = max(p, q);
	float far = max(in_.x, in_.y), near = min(out_.x, out_.y), least = 1. / (1. + t);      // l'entrée et la sortie du rayon : chercher entre les deux seulement, sinon le bord ondule près de la lampe
	float a = clamp(min(far, near), least, 1.), c = clamp(max(far, near), least, 1.);
	for (int i = 0; i < 7; i++) {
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

#include "res://shaders/mode4.gdshaderinc"
#ifdef WORLD
#include "res://shaders/gatekeeper.gdshaderinc"
#include "res://shaders/meadow.gdshaderinc"
uniform int keep_at = -1;               // sa place parmi les Sentinelles : lui n'est pas une fenêtre
#endif

vec3 path(vec3 c, vec2 P, int i) {
	float k = foe[i].w;
	if (k <= 0. || k > 1.) { return c; }
	vec2 q = turned(P - foe[i].xy, foe[i].z);
	float side = foe_size.z * foe_big[i].x - abs(q.y), on = step(0., q.x) * smoothstep(1., -1., q.x - foe_big[i].y) * step(36., P.y);
	float g = step(0., side) * (.10 + .24 * step(q.x, k * foe_big[i].y) + .8 * exp(-pow((q.x - k * foe_big[i].y) / 6., 2.))) + .75 * exp(-pow(side / 2.2, 2.));
	g *= on * (.8 + .35 * h1(vec2(floor(q.x / 4.), floor(time * 30.))));
	return k < .68 && foe_big[i].z < .5 ? c + TEAL * g : mix(c, k < .68 ? TEAL * .85 : HOT, min(g * 1.7, 1.));      // sur une fenêtre claire, ajouter du turquoise ne donne que du blanc
}

void fragment() {
	vec2 P = UV * vec2(1600., 900.);
	vec2 n;
	vec3 alb;
#ifdef FOREST
	n = vec2(0.); alb = vec3(0.);
#elif defined(WORLD)
	vec2 G0 = P + cam;
	n = vec2(0.);
	float solid = 0.;
	for (int i = 0; i < np; i++) {
		vec2 d = P - prop[i].xy;
		float l = length(d) / prop[i].z;
		if (l > 1.06) { continue; }
		if (prop_is[i] < -.5) { G0 += vec2(sin(time * .9 + prop[i].x * .01 + cam.x * .01 + d.y * .03), cos(time * .7 + d.x * .03)) * 3.4 * l * l; }
		n = d / prop[i].z * .8;
		solid = 1.;
	}
	vec3 now = texture(board_is, G0 / world_size).rgb;
	if (now.g > .9) { solid = 1.; now = vec3(0.); }      // le dessus d'un bloc du colisée : sa propre ombre ne le cache pas
	alb = texture(board, G0 / world_size).rgb * step(0., G0.y);
	if (now.g > .55 && now.g < .65) { now = vec3(0.); }
	if (indoor > .5) {
		n = vec2(0.); now = vec3(0.);
		if (under > .5) {                // quatre points en font un : les feuilles ne grésillent pas
			ivec2 q = ivec2(floor((P + slip) / 3. + .5)) * 2;
			alb = (texelFetch(below, q, 0) + texelFetch(below, q + ivec2(1, 0), 0) + texelFetch(below, q + ivec2(0, 1), 0) + texelFetch(below, q + ivec2(1), 0)).rgb * .25;
		} else { alb = meadow(P, lamp); }
	}
#else
	alb = wall(P, n);
#endif
	vec4 dk = soft4(desk, UV, 1. / vec2(2400., 1350.), 2400. / res.x);
	alb = mix(alb, dk.rgb / max(dk.a, .001), dk.a);
	n *= 1. - dk.a;
	float bar = step(P.y, 36.);
#if defined(WORLD) && !defined(FOREST)
	if (under > .5) { vec3 q = lay * vec3(P, 1.); P = q.xy / q.z; }      // elle et les fenêtres sont debout dans le puits, sous le même angle que ses murs
#endif

	// lumière et ombres
#ifdef FOREST
	vec3 high = vec3(0.);                // le décor arrive déjà éclairé de forest.gd ; ici, ce que reçoivent les fenêtres
	for (int i = 0; i < nl; i++) {
		vec2 D = light[i].xy - P;
		float d = length(D), far = light[i].z, s = far - d, k = clamp(1. - d / far, 0., 1.);
		if (light_is[i].y < 4.) { s = min(s, max((light_is[i].y - abs(mod(atan(-D.y, -D.x) - light_is[i].x + PI, TAU) - PI)) * d, light_is[i].z - d)); }
		high += mix(vec3(1., .75, .43), mix(vec3(.78, .05, .05), vec3(1.10, .20, .09), k), light_is[i].w * evil) * (.42 + 1.05 * k * k) * light[i].w * smoothstep(-16., 16., s);
	}
	float day = beam.z;
	vec3 pale = mix(vec3(1., .88, .74), vec3(1., .46, .36), evil);
	vec3 c = mix(texture(relief, (floor((P + slip) / 3. + .5) + .5) / vec2(536., 302.)).rgb, alb * vec3(.42, .46, .62), bar);
	for (int i = 0; i < nl; i++) {       // l'éclat des lanternes
		if (light_is[i].w > .5) { continue; }
		float q = length((light[i].xy - P) * vec2(1., .9));
		c += vec3(1., .62, .28) * (.16 * exp(-max(q - 12., 0.) / 18.) + .07 * exp(-q / 70.)) * light[i].w * (1. - bar);
	}
#elif defined(WORLD)
	float sd = -1e5, red = 0.;           // sd : distance au bord de la lumière, positive dedans
	vec3 L = vec3(0.), high = vec3(0.);  // high : ce que reçoit le dessus des objets, que leur propre ombre ne cache pas
	float open_ = haven(P);
	for (int i = 0; i < nl; i++) {
		vec2 D = light[i].xy - P;
		float d = length(D), far = light[i].z, s = far - d;
		bool eye_on = light_is[i].w > .5;
		if (eye_on) { s = min(s, open_); }
		if (s < -40.) { continue; }
		if (light_is[i].y < 4.) { s = min(s, max((light_is[i].y - abs(mod(atan(-D.y, -D.x) - light_is[i].x + PI, TAU) - PI)) * d, light_is[i].z - d)); }
		float bare = s, high_ = eye_on ? mix(FAR, .9, evil) : tall, in_ = eye_on ? 0. : INSET;      // une lampe fixe passe un peu sous le bord des fenêtres : on voit exactement où elle s'arrête
		for (int j = 0; j < nb && s > -30.; j++) {
			if (info[j].x < 0. || eye_on && (info[j].x <= 0. || sb(light[i].xy, box[j], 0.) < 20.)) { continue; }
			s = min(s, shade_of(P, light[i].xy, box[j] + vec4(in_, in_, -2. * in_, -2. * in_), high_).x);
		}
		for (int j = 0; j < np && s > -30.; j++) {
			float near = length(prop[j].xy - light[i].xy) - prop[j].z;
			if (near > far || near < 20.) { continue; }
			s = min(s, disc_of(P, light[i].xy, prop[j] - vec4(0., 0., in_, 0.), high_).x);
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
	float d = length(lamp - P), at = 1. / (1. + pow(d / 640., 2.)), day = beam.z, sh = smoothstep(-3., 3., sd);
	L = mix(L, max(L, high * .92), solid);
	L = mix(L, vec3(.42, .46, .62), bar);
	vec3 warm = mix(vec3(1., .72, .42), vec3(1., .20, .10), red), pale = mix(vec3(1., .88, .74), vec3(1., .46, .36), evil);
	vec3 dim = ambient * clamp(1. + .5 * dot(n, vec2(-.6, -.8)), .6, 1.5) * (1. - .22 * evil);
	vec3 c = mix(alb * dim * (1. - .6 * min(L.r * 1.6, 1.)) + mix(alb, vec3(dot(alb, vec3(.36, .44, .20))) * 1.45, .66) * L, alb * L, bar);      // en pleine lumière, les couleurs du vernis s'effacent sous l'ambre
	if (bar < .5) {                      // les pistes portent des signaux, les voyants luisent
		float run = fract(now.r * 9. - time * .42), sig = step(.12, now.g) * step(now.g, .4) * step(.004, now.r);
		c += mix(vec3(.10, .85, .72), vec3(.62, .40, 1.), step(.33, now.g)) * sig * (smoothstep(.90, 1., run) * 1.05 + .035);
		c += vec3(.36, .56, 1.) * step(.12, now.g) * step(now.g, .4) * step(.004, now.r) * alive * (1. - gone) * exp(-length(P - body[0]) / 80.) * (.45 + .9 * smoothstep(.6, 1., fract(now.r * 40. - time * 2.4)));      // les pistes s'éveillent sous elle
		c += alb * now.b * (.75 + .45 * sin(time * 1.6 + G0.x * .021 + G0.y * .013));
	}
	c += warm * .30 * exp(-pow((sd - 1.) / 2.2, 2.)) * step(36., P.y);
	if (indoor > .5) {                   // le bureau : le soleil, et des ombres bleues. Quand il brûle, tout vire à l'ambre ; à l'alerte, au rouge
		float edge_ = smoothstep(-2. - 13. * clamp(1. - 1. / (1. + tall * .1), 0., 1.) * d / 900., 3., sd);
		vec3 day_ = mix(vec3(1., .97, .90) * (.70 + .10 * at), mix(vec3(1., .60, .27), vec3(1., .84, .52), at) * (.62 + .42 * at), scorch);
		L = mix(mix(day_, mix(vec3(.74, .04, .055), vec3(1.10, .19, .09), at * at) * (.42 + .84 * at), evil) * light[0].w * edge_, vec3(.80, .74, .70), bar);
		if (under > .5) {                // le décor arrive éclairé ; dans le puits, l'ombre l'assombrit et l'œil l'enflamme
			c = alb * mix(1., .46, hunt);
			c += (alb * 1.5 + .05) * L * hunt + vec3(1., .5, .3) * .16 * exp(-pow((sd - 1.) / 2., 2.)) * hunt * light[0].w;
			c = mix(c, alb * L, bar);
			L = mix(vec3(.80, .78, .84), L, max(hunt, bar));
		} else {
		alb = mix(alb, vec3(dot(alb, vec3(.34, .46, .20))) * vec3(1.1, .92, .88), .85 * evil * (1. - bar));
		c = alb * (mix(vec3(.15, .17, .36), vec3(.17, .10, .28), max(scorch, evil)) * (1. - bar) + L);
		c += vec3(1., .95, .80) * .10 * exp(-pow((sd - 1.) / 2., 2.)) * (.35 + at) * (1. - bar);
		}
		c += alb * vec3(.10, .52, 1.25) * process * 2.2 * exp(-length(P - body[0]) / 210.) * (1. - bar);      // l'éveil éclaire l'herbe en bleu
		high = L;
	}
	for (int i = indoor > .5 ? 1 : 0; i < nl; i++) {    // les lampes fixes : une ampoule dans sa douille ; sur le bureau, la première est l'œil
		if (light_is[i].w > .5) { continue; }
		float q = length(light[i].xy - P);
		c += vec3(1., .62, .28) * .34 * light[i].w * exp(-max(q - 15., 0.) / 16.);
		c = mix(c, vec3(.16, .12, .14), smoothstep(24., 22.6, q));
		c = mix(c, mix(vec3(.30, .24, .24), vec3(.62, .58, .60), .6 * smoothstep(9., 2., length(light[i].xy - P + vec2(4., 5.)))), smoothstep(17.6, 16.2, q));
		c = mix(c, mix(vec3(1., .72, .36), vec3(1.25, 1.12, .92), smoothstep(16., 2., length(light[i].xy - P + vec2(4., 5.)))), smoothstep(17.6, 16.2, q) * light[i].w);
	}
#else
	float sd = 1e5, wide = 0.;
	vec2 D = lamp - P;
	float d = length(D);
	for (int i = 0; i < ns; i++) {
		float m = -1e5;
		for (int j = 0; j < 6; j++) { m = max(m, dot(edge[i * 6 + j], vec3(P, 1.))); }
		if (m < sd) { sd = m; wide = clamp(-dot(edge[i * 6], vec3(P, 1.)) / max(dot(edge[i * 6], vec3(lamp, 1.)), 1.), 0., 1.); }
	}
	if (beam.y < 4.) {
		float m = max((beam.y - abs(mod(atan(-D.y, -D.x) - beam.x + PI, TAU) - PI)) * d, 170. - d);      // 170 : Fight.AURA
		if (m < sd) { sd = m; wide = min(.5, d / 2000.); }
	}
	float soft = 2. + 13. * wide, sh = max(smoothstep(-soft, 3., sd), bar);
	float at = 1. / (1. + pow(d / 640., 2.)), wrap = clamp(.94 + .42 * dot(n, D / max(d, 1.)), .72, 1.4);
	vec3 warm = mix(mix(vec3(1., .74, .50), vec3(1., .90, .74), at), mix(vec3(.74, .04, .055), vec3(1.10, .19, .09), at * at), evil);
	warm *= mix(1., .70 + .60 * noise(P * .0075 + vec2(time * .16, -time * .23)), evil);     // elle fume
	vec3 pale = mix(vec3(1., .90, .80), vec3(1., .46, .36), evil);
	float day = beam.z;
	vec3 L = mix(warm * (.36 + .84 * at) * wrap * sh * day, vec3(.80, .74, .70), bar);
	float relief = dot(alb, vec3(.45, .40, .15));            // les plis du fond se creusent, comme de la chair
	L *= mix(1., clamp(relief * relief * 4.4, .48, 1.25), evil * step(dk.a, .5) * (1. - bar));
	vec3 c = alb * (vec3(.170, .085, .250) + L);
	c += warm * .11 * exp(-pow((sd - 1.) / 2., 2.)) * (.35 + at) * step(36., P.y) * day;
	c += vec3(.46, .22, .70) * .075 * smoothstep(.56, .74, noise(vec2(P.x * .04, P.y * .16) + vec2(time * .5, floor(time * 6.)))) * (1. - sh);
#endif
	// le chemin d'une charge : un scan qui se remplit, puis vire au rouge quand la direction est fixée
	for (int i = 0; i < nf; i++) { if (foe_big[i].z < .5) { c = path(c, P, i); } }

#ifdef WORLD
	if (keep.w > 0.) { c = keeper(c, P, vec3(.62, .60, .66) + pale * (.18 * beam.z + .42 * beam.z / (1. + pow(length(lamp - P) / 600., 2.)))); }
#endif

	// fenêtres
	for (int i = 0; i < nb; i++) {
		vec4 b = box[i];
		float q = sb(P, b, 8.);
		c *= 1. - .38 * exp(-max(q, 0.) / 9.) * step(0., q);
		if (q < .8) {
			vec2 f = P - b.xy, tl = vec2(mod(info[i].y, COLS), floor(info[i].y / COLS)) * vec2(720., 520.);
			float rot = info[i].w, torn = 0.;
			if (rot > 0.) {              // abîmée : des lignes glissent, des blocs manquent, comme au bord des failles
				float row = floor(f.y / 9.), T = floor(time * 9.);
				f.x = clamp(f.x + (h1(vec2(row, T)) - .5) * 70. * step(1. - rot * .3, h1(vec2(row, T + 3.))), 2., b.z - 2.);
				vec2 u = floor(f / vec2(26., 9.));
				torn = step(1. - rot * rot * .7, h1(u + 7. * info[i].y) + .12 * (h1(u + T) - .5));
			}
			vec4 t = soft4(atlas, (tl + f * 2. + 1.) / ATLAS, 1. / ATLAS, 3200. / res.x);
			vec2 w = lamp - P;
			float dd = length(w), aw = day / (1. + pow(dd / 600., 2.));
			vec3 k = t.rgb * (vec3(.44, .40, .44) + pale * (.18 * beam.z + .48 * aw));
#ifdef WORLD
			if (indoor < .5) k = t.rgb * (vec3(.66, .69, .82) * (1. - .15 * evil) + min(high, vec3(.9)) * .42);      // un écran éclaire un peu lui-même
#endif
			vec2 g = vec2(sb(P + vec2(1., 0.), b, 8.) - sb(P - vec2(1., 0.), b, 8.), sb(P + vec2(0., 1.), b, 8.) - sb(P - vec2(0., 1.), b, 8.)) * .5;
			k += mix(vec3(1., .74, .48), vec3(1., .22, .14), evil) * exp(-pow((q + 1.2) / 1.5, 2.)) * max(dot(g, w / max(dd, 1.)), 0.) * (.30 + .9 * aw);
			if (torn > 0.) {
				float ch = h1(floor(f / vec2(26., 9.)) + floor(time * 9.));
				k = mix(vec3(.012, .006, .018), ch < .33 ? vec3(.85, .10, .30) : (ch < .66 ? vec3(.10, .55, .75) : vec3(.55, .20, .85)), step(.80, h1(floor(f / vec2(9.)) + floor(time * 9.))) * .8);
			}
			k += vec3(1., .42, .18) * .6 * info[i].z * exp(-pow((q + 1.4) / 1.8, 2.));
#ifdef WORLD
			if (under > .5) k = mix(k, vec3(.03, .035, .10), .92 * smoothstep(880., 1480., P.y));      // de loin, la brume du puits
#endif
			c = mix(c, k, smoothstep(.8, -.6, q));
		}
	}

	for (int i = 0; i < nf; i++) { if (foe_big[i].z > .5) { c = path(c, P, i); } }      // celle qui les traverse : son chemin se voit par-dessus

	// Sentinelles : de petites fenêtres de l'antivirus, avec un œil. Leur barre est leur vie.
	for (int i = 0; i < nf; i++) {
#ifdef WORLD
		if (i == keep_at) { continue; }
#endif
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

	// une faille
	if (gate_k >= 0.) {
		float f2, r2 = rift(P, gate, .25 + .72 * gate_k, f2), ch = h1(floor(P / vec2(26., 9.)) + floor(time * 9.));
		vec3 fc = ch < .33 ? vec3(.85, .10, .30) : (ch < .66 ? vec3(.10, .55, .75) : vec3(.55, .20, .85));
		c = mix(c, mix(vec3(.45, .05, .08), fc * 1.25, gate_k), (f2 - r2) * (.45 + .45 * gate_k));
		c = mix(c, vec3(.012, .006, .018) + .05 * step(.93, h1(floor(P / vec2(5., 3.)) + floor(time * 14.))), r2);
	}
	// le bouclier : une petite fenêtre en gros points, sa barre de titre vers l'ennemi. Un de ses trois boutons s'éteint à chaque tiers d'usure.
	// Dessiné avant MODE 4 : il ne lui cache jamais un œil
	if (shield.w > 0.) {
		vec2 v = turned((floor(P / 3.) + .5) * 3. - shield.xy, shield.z), h = shield_size;
		float q = max(abs(v.x) - h.x, abs(v.y) - h.y), full = floor(shield_up * 3. + .01) / 3.;
		c *= 1. - .38 * exp(-max(q, 0.) / 9.) * step(0., q);
		if (q < 3.) {
			float line = floor((h.x - 9. - v.x) / 3.), n = floor((line - 1.) / 2.);      // de la barre vers elle, un point sur deux
			vec3 t = vec3(.725, .478, .341);
			if (v.x > h.x - 9.) { t = mix(vec3(1., .50, .14), v.y < 31. - 9. * floor(shield_worn * 3.) - h.y ? vec3(1., .93, .84) : vec3(.20, .08, .10), step(abs(v.x - h.x + 4.5), 2.4) * step(mod(v.y + h.y - 4., 9.), 5.) * step(v.y, 27. - h.y)); }
			else if (mod(line, 2.) > .5 && n < 2. && abs(v.y + 5. * mod(n, 2.)) < h.y - 9. - 5. * n) { t = vec3(1., .95, .88); }
			if (shield.w > 1.5) { t = 1. - t; }              // la parade parfaite : ses couleurs s'inversent
			vec3 k = t * (vec3(.70, .66, .68) + pale * .60 * beam.z / (1. + pow(length(lamp - P) / 600., 2.)));
			if (abs(v.y) > h.y * full) { k = c; }            // levé : le contour d'abord, puis il se remplit
			float gap = step(h1(floor((v + 60.) / 6.) + floor(time * 9.) * .01), max(0., shield_worn - .6));
			k = mix(k, mix(vec3(.012, .006, .018), vec3(.55, .20, .85), step(.75, h1(floor(v / 6.) + floor(time * 9.)))), gap);
			c = q > 0. ? vec3(.10, .06, .09) : k;
		}
	}

	// MODE 4 : voir mode4.gdshaderinc
	float over = 0.;
	for (int i = 0; i < nb; i++) { if (sb(body[0], box[i], 8.) < -4.) { over = 1.; } }
#if defined(WORLD) && !defined(FOREST)
	for (int i = 0; i < np; i++) { if (length(body[0] - prop[i].xy) < prop[i].z - 4.) { over = 1.; } }
#endif
	c = her(c, P, over);

	COLOR = vec4(c, 1.);
}
