// Le Gatekeeper : une puce géante sur huit pattes-broches, son blindage à deux volets, et derrière, son cœur.
// Inclus par scene.gdshaderinc (grande carte seulement). keeper.gd calcule l'état et les pattes.

uniform vec4 keep;                      // x, y, taille (comme foe_big), présence
uniform vec4 keep_is;                   // volets (0 fermés, 1 ouverts), chaleur (0 calme, 1 il va frapper), cadenas brisés (0 à 3), touché
uniform vec4 keep_to;                   // où il regarde (x, y), inclinaison, plantage (1 : ne répond plus)
uniform float keep_up = 1.;             // 0 : une puce endormie, à plat dans son socle
uniform vec4 leg[8];                    // genou et pied, depuis son centre
uniform vec2 leg_root[8];
uniform float leg_is[8];                // 1 : une lame, levée ou en train de frapper

float bar_of(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 d = b - a; float h = clamp(dot(p - a, d) / max(dot(d, d), 1.), 0., 1.); return length(p - a - d * h) - mix(ra, rb, h); }
float rect(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r; }

vec3 keeper(vec3 c, vec2 P, vec3 light_) {
	vec2 V = P - keep.xy;
	if (keep.w <= 0. || max(abs(V.x) - 34. * keep.z, abs(V.y) - 31. * keep.z) > 240.) { return c; }
	float s = min(keep.z, 3.05), px = .9 / s, hot = keep_is.y, dead = keep_to.w, broke = keep_is.z;
	vec3 eye_ = mix(mix(vec3(.42, .95, .82), vec3(1., .80, .26), hot), vec3(1., .42, .50), dead);      // turquoise, puis jaune : le code des Sentinelles
	eye_ *= .06 + .94 * keep_up;
	float here = step(h1(floor(V / vec2(15., 9.)) + floor(time * 14.)), keep.w);
	c *= 1. - .50 * keep.w * keep_up * smoothstep(34., -14., rect(V - vec2(0., 20.), vec2(30., 27.) * s, 20.));      // son ombre portée : il est haut sur pattes

	// les pattes : l'or des broches, un genou, une pointe
	for (int i = 0; i < 8; i++) {
		vec2 a = leg_root[i], k = leg[i].xy, f = leg[i].zw;
		float cut = leg_is[i];
		c *= 1. - .34 * keep.w * keep_up * smoothstep(9., -2., length((V - f) * vec2(1., 1.7)) - 4.);
		float up_ = bar_of(V, a, k, 9.5, 6.5), low = bar_of(V, k, f, mix(6.5, 10.5, cut), mix(1.6, .2, cut)), q = min(min(up_, low), length(V - k) - 8.5);
		if (q > 3.) { continue; }
		vec2 d = normalize(up_ < low ? k - a : f - k), side = vec2(-d.y, d.x) * (d.x > 0. ? 1. : -1.);
		float shine = dot(V - (up_ < low ? a : k), side);
		vec3 g = mix(vec3(.44, .25, .10), vec3(1., .77, .34), smoothstep(5., -4., shine));
		g = mix(g, vec3(1., .95, .72), smoothstep(1.4, .4, abs(shine + 2.6)) * .8);
		if (length(V - k) < 8.5) { g = mix(vec3(.20, .17, .23), vec3(.42, .38, .46), smoothstep(5., -5., V.y - k.y)); g = mix(g, eye_, smoothstep(3.4, 2.2, length(V - k)) * (.45 + .3 * broke)); }
		if (low <= up_) { g = mix(g, mix(vec3(.62, .58, .66), vec3(1.35, 1.28, 1.10), step(0., shine)), cut * .85); g += eye_ * cut * .55 * smoothstep(2.6, .0, abs(shine)); }      // la lame : une arête, une face claire, une face sombre
		g = g * light_ * 1.12 + eye_ * .10 * hot;
		c = mix(c, mix(g, vec3(.05, .03, .06), smoothstep(-2.6, -1.4, q)), smoothstep(.9, -.9, q) * here);
	}

	vec2 u = turned(V, keep_to.z) / s;    // le corps, en unités de Fight.FOE_BOX : 34 x 31
	if (hot > 0. && dead < .5) { u += (vec2(h1(vec2(floor(time * 30.), 1.)), h1(vec2(floor(time * 30.), 2.))) - .5) * 1.8 * hot; }
	// entre ses quatre coins écartés, tout est foudroyé
	float wide = keep.z / s;
	if (wide > 1.02 && hot > .6) {
		float in_ = rect(V, vec2(34., 31.) * keep.z, 6.), rows = step(.45, fract(V.y / 14. - time * 5.)), arc = abs(noise(V * .03 + time * 9.) - .5);
		c = mix(c, vec3(1., .74, .22), smoothstep(1., -1., in_) * (.34 + .20 * rows));
		c += vec3(1., .85, .45) * smoothstep(1., -1., in_) * smoothstep(.035, .0, arc) * 1.2;
		c = mix(c, vec3(1., .95, .75), smoothstep(5., 2., abs(in_)));
	}
	// la galette de céramique, bordée de contacts dorés
	float slab = rect(u, vec2(30.5, 27.5), 3.);
	if (slab < 1.) {
		vec3 t = mix(vec3(.125, .11, .165), vec3(.20, .175, .255), smoothstep(20., -28., u.y + u.x * .4));
		float along = abs(u.x) > abs(u.y) + 3. ? u.y : u.x;
		t = mix(t, vec3(.92, .68, .28), step(-3.6, slab) * step(slab, -1.3) * step(.42, fract(along / 3.2)));
		t = mix(t, vec3(.42, .37, .52), step(-.9, slab));
		t = mix(t, vec3(.35, .30, .42), smoothstep(px, -px, abs(rect(u, vec2(22., 19.5), 2.)) - .35));
		float crack = abs(fbm(u * .11 + 4.) - .47) - .011 * broke * step(1., broke);      // chaque cadenas brisé le fend un peu plus
		t = t * light_ + vec3(1., .30, .10) * smoothstep(.012, -.006, crack) * step(1., broke) * (.7 + .3 * sin(time * 7. + u.x));
		c = mix(c, t, smoothstep(px, -px, slab) * here);
	}
	// le cœur, vu entre les deux volets
	float doors = keep_is.x, gap = mix(2.3, 14.5, doors), frame = rect(u, vec2(20., 17.5), 2.);
	if (frame < 1.) {
		vec2 look_ = keep_to.xy * vec2(11., mix(0., 3., doors)), g = floor(u / 1.5) * 1.5 + .75;
		vec3 t = vec3(.035, .02, .05) + vec3(.10, .03, .06) * step(.5, fract(u.y / 2.));
		float beam_ = max(abs(u.x - look_.x) - 4.2, abs(u.y) - 2.4);                        // fermé : une visière, et sa lumière qui la suit
		t += eye_ * (exp(-max(beam_, 0.) / 2.4) * 1.1 + step(beam_, 0.) * .8) * (1. - doors) * (1. - dead);
		float r = length(g), cell = h1(floor(u / 1.5) + floor(time * 7.));                    // ouvert : le silicium à nu, et la roue d'un programme planté
		vec3 core = mix(vec3(1., .22, .24), vec3(1., .74, .42), step(.55, cell)) * (.30 + .75 * step(.30, cell)) * smoothstep(18.5, 7., r) * (1.25 + .30 * sin(time * 9.));
		float an = atan(u.y, u.x) / TAU, tooth = fract(an * 8.), lit_ = fract(floor(an * 8. + 8.) / 8. - time * 1.1);
		core = mix(core, vec3(.12, .02, .06), smoothstep(8.6, 8., length(u)));
		core = mix(core, vec3(1., .97, .90) * (.25 + .85 * lit_), step(abs(length(u) - 5.6), 1.7) * step(abs(tooth - .5), .30));
		core += vec3(1., .30, .16) * .34 * exp(-max(r - 6., 0.) / 7.);
		t = mix(t, core, doors);
		// les volets : de l'acier strié, un liseré rouille là où ils se joignent
		float leaf = abs(u.y) - gap;
		if (leaf > 0.) {
			float slide = abs(u.y) - gap + 2.3;                                                  // la matière coulisse avec le volet
			vec3 steel = mix(vec3(.46, .47, .55), vec3(.70, .71, .78), u.y < 0. ? .75 : .30) * (.88 + .14 * step(.5, fract(slide / 3.)));
			steel = mix(steel, mix(vec3(.13, .09, .12), vec3(.86, .34, .14), step(.5, fract((u.x + slide * (u.y < 0. ? 1. : -1.)) / 6.))), step(slide, 5.4));
			steel = mix(steel, vec3(.95, .95, 1.), step(slide, 2.9) * .65);
			steel = mix(steel, vec3(.20, .18, .24), smoothstep(1.2, .8, length(vec2(abs(u.x) - 17., slide - 8.))));
			for (int i = 0; i < 3; i++) {                                                      // la place d'un cadenas arraché : un trou qui rougeoie
				if (float(i) > 2.5 - broke && u.y > 0.) { float h = length(vec2(u.x - (float(i) - 1.) * 12.5, slide - 10.2)); steel = mix(steel, vec3(.10, .02, .03), smoothstep(3.6, 3., h)); steel += vec3(1., .30, .08) * exp(-h / 2.4) * (.8 + .3 * sin(time * 9.)); }
			}
			t = steel * light_ + eye_ * .30 * exp(-leaf / 1.6) * (1. - doors);
		}
		t = mix(t, vec3(.09, .07, .11), step(-1.1, frame));
		c = mix(c, t, smoothstep(px, -px, frame) * here);
	}
	// quatre coins de blindage, en ailettes. « Maximize » les jette aux coins du cadre
	vec2 w = V / keep.z; w = wide > 1.02 ? (V - sign(V) * vec2(34., 31.) * (keep.z - s)) / s : u;
	vec2 n = wide > 1.02 ? sign(V) : sign(u), q2 = vec2(34., 31.) - w * n;                                            // distance aux deux bords, depuis le coin
	float plate = max(max(-q2.x, -q2.y), max(q2.x + q2.y - 21., max(q2.x, q2.y) - 16.));
	if (plate < 1. && (wide > 1.02 || abs(u.x) > 8.)) {
		float fin = fract((q2.x - q2.y) / 3.4);
		vec3 t = mix(vec3(.23, .21, .30), vec3(.62, .60, .72), smoothstep(.30, .42, fin) * smoothstep(1., .86, fin)) * (n.y < 0. ? 1.1 : .8);
		t = mix(t, vec3(.62, .13, .16), step(-3.4, plate));                                       // liseré de ROGUE
		t = mix(t, vec3(.10, .05, .09), step(-1.1, plate));
		t = t * light_ + eye_ * .35 * hot * step(-3.4, plate);
		c = mix(c, t, smoothstep(px, -px, plate) * here);
	}
	float all = min(slab, plate);
	c = mix(c, vec3(1., .96, .90), .80 * keep_is.w * smoothstep(px, -px, all) * here);
	c = mix(c, vec3(dot(c, vec3(.33))) * .55 + vec3(.42, .39, .40), .50 * dead * smoothstep(px, -px, all) * smoothstep(-1., 1., max(frame, abs(u.y) - gap)) * here);      // planté, il pâlit ; son cœur, non
	return c;
}
