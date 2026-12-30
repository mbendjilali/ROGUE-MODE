// Le relief de la forêt : ce qui dépasse du sol, et la ville qu'on voit par les crevasses. Rien que du dessin : les règles restent à plat.
// Un point du sol à la profondeur h s'affiche à EYE + (point - EYE) / (1 + h) ; s'il dépasse de h, à EYE + (point - EYE) * (1 + h).
uniform float rise = 0.;                // 0 : les arbres à plat, 1 : à leur hauteur
uniform float sunk = 0.;                // 0 : pas de crevasses, 1 : la ville est tout en bas
uniform sampler2D under : filter_nearest, repeat_disable;      // peint par under.gd : couleurs, puis hauteur, circulation ou numéro, lueur
uniform int nh = 0;
uniform vec4 hand[12];                  // les bricoleurs : x, y, profondeur, numéro (négatif : pendu à un fil)
const vec2 EYE = vec2(800., 700.);      // Under.EYE, SLAB, DEEP, TALL
const float SLAB = .075;
const float DEEP = .72;
const float TALL = .40;

vec4 city(vec2 g) { return texture(under, fract(g / 1920.) * vec2(.5, 1.)); }
vec3 city_is(vec2 g) { return texture(under, fract(g / 1920.) * vec2(.5, 1.) + vec2(.5, 0.)).rgb; }
bool open_at(vec2 g) { float k = texture(board_is, g / world_size).g; return k > .55 && k < .65; }

// Un arbre ou un composant, dressé. at : où lire le sol, ou -1 si rien ; rend la clarté.
float stand(vec2 P, vec4 b, bool tree, inout vec2 at) {
	float H = (tree ? .10 + b.z * .0006 : .05 + b.z * .0006) * rise;
	H *= mix(.25, 1., smoothstep(50., 190., length(P - body[0])));      // les fils s'écartent autour d'elle
	vec2 D = P - EYE, C = b.xy - EYE;
	float dd = max(dot(D, D), 1.), a = 1. / (1. + H), u = clamp(dot(C, D) / dd, a, 1.);
	if (length(D * u - C) > b.z) { return -1.; }
	float half_ = dot(C, D), in_ = half_ * half_ - dd * (dot(C, C) - b.z * b.z);
	float first = clamp((half_ - sqrt(max(in_, 0.))) / dd, a, 1.), top = 1. / first - 1.;      // en descendant, là où l'on entre dedans
	if (!tree) {
		vec2 q = D * first - C;
		at = b.xy + cam + q * min(1., .97 * b.z / max(length(q), 1.));
		if (top >= H - .0001) { return 1.12; }
		float k = top / H;                  // le flanc : plus sombre en bas, avec une bande claire
		return (.30 + .45 * k) * (.75 + .25 * step(.5, fract(atan(q.y, q.x) * 5.))) + .5 * step(.86, k);
	}
	for (int i = 0; i < 12; i++) {
		float h = top * (1. - float(i) / 12.), k = h / max(H, .0001);
		vec2 q = (D / (1. + h) - C) / b.z + vec2(sin(time * .9 + b.x * .01 + cam.x * .01), cos(time * .7 + b.y * .01)) * .05 * k * k;
		float wide = sqrt(1. - .62 * k * k), l = length(q);
		if (l > wide) { continue; }
		vec2 g = b.xy + cam + q / wide * b.z * .99;
		vec3 s = texture(board, g / world_size).rgb;
		if (dot(s, vec3(.40, .40, .30)) > .05 + .30 * k * k) { at = g; return .42 + 1.05 * k; }      // en haut, il ne reste que les fils clairs : on voit au travers
	}
	at = b.xy + cam + (D - C) * .99;
	return length(D - C) < b.z ? .36 : -1.;
}

// Ce qu'on voit par une crevasse : la tranche du sol, puis la ville.
vec3 below(vec2 P) {
	vec2 D = P - EYE, O = cam + EYE;
	for (int i = 1; i <= 7; i++) {         // la tranche : vernis, cuivre, fibre, cuivre
		float k = float(i) / 7.;
		vec2 g = O + D * (1. + SLAB * k * sunk);
		if (!open_at(g)) {
			float grain = h1(floor(g / 3.));
			vec3 s = k < .2 ? vec3(.24, .50, .40) : k < .35 ? vec3(.95, .62, .26) : k < .75 ? vec3(.42, .40, .26) * (.75 + .4 * grain) : k < .9 ? vec3(.62, .36, .20) : vec3(.13, .11, .16);
			return s * (.70 + .25 * step(.92, grain)) * mix(1.1, .22, k);      // de plus en plus noire : c'est un trou, pas un bord qui dépasse
		}
	}
	float h = (DEEP - TALL) * sunk, step_ = TALL * sunk / 18., hit = DEEP * sunk;
	vec2 g = O;
	bool found = false;
	for (int i = 0; i < 19; i++) {
		g = O + D * (1. + h);
		if (DEEP * sunk - h <= city_is(g).r * TALL * sunk + .0005) { hit = h; found = true; break; }
		h += step_;
	}
	if (found) {
		float a = hit - step_, b = hit;
		for (int i = 0; i < 5; i++) { float m = (a + b) * .5; g = O + D * (1. + m); if (DEEP * sunk - m <= city_is(g).r * TALL * sunk + .0005) { b = m; } else { a = m; } }
		hit = b;
	}
	g = O + D * (1. + hit);
	vec3 is = city_is(g), c = city(g).rgb;
	float high = is.r * TALL * sunk, up = DEEP * sunk - hit, bright = 0.;
	if (is.r < .02) {                      // la rue : des phares d'un côté, des feux rouges de l'autre
		c *= .85;
		if (is.g > .05) { float way = step(.5, h1(floor(g / 120.))), run = fract(is.g * 9. + time * mix(.35, -.35, way)); c += mix(vec3(1., .86, .60), vec3(1., .16, .12), way) * step(.80, run) * .9; bright = step(.80, run); }
		if (is.b > .6) { c *= 1.7; bright = 1.; }
	} else if (high - up > .012 * sunk) {       // une façade : des fenêtres, allumées ou non
		vec2 to = -sign(D) * 4.;
		bool side = city_is(g + vec2(to.x, 0.)).r < is.r - .02;
		float along = side ? g.y : g.x, id = is.g;
		vec2 cell = vec2(floor(along / 9.), floor(up / sunk / .021));
		float lit = step(.70 - .30 * h1(vec2(id * 91., 3.)), h1(cell + id * 57.)) * step(.25, fract(along / 9.)) * step(.35, fract(up / sunk / .021));
		lit *= step(.02, h1(cell + floor(time * 1.3)));
		vec3 warm_ = mix(vec3(1., .62, .26), vec3(.42, .86, .95), step(.62, h1(vec2(id * 31., 1.))));
		c = c * (side ? .42 : .62) * mix(.55, 1.1, up / max(high, .001)) + warm_ * lit * .80;
		float neon = step(.72, h1(vec2(id * 13., 8.))) * step(.5, float(int(floor(along / 6.)) % 7 == int(id * 7.)));      // une enseigne verticale
		neon *= step(.25, up / max(high, .001)) * step(up / max(high, .001), .9) * step(.3, fract(up / sunk / .042)) * step(.06, h1(vec2(floor(time * 8.), id)));
		vec3 tint = h1(vec2(id, 2.)) < .4 ? vec3(1., .30, .62) : h1(vec2(id, 2.)) < .7 ? vec3(.25, .95, 1.) : vec3(1., .55, .20);
		c = mix(c, tint * 1.2, neon); bright = max(lit * .6, neon);
	} else if (is.b > .3) { c *= 1.5 * (.80 + .20 * step(.12, h1(vec2(is.g * 77., floor(time * 7.))))); bright = 1.; }
	float fog = 1. - exp(-(hit / max(sunk, .01) - SLAB) * 1.9);
	float down = hit / max(sunk, .01) / DEEP;
	vec3 mist = mix(vec3(.05, .10, .20), mix(vec3(.10, .20, .30), vec3(.34, .13, .20), noise(g * .0022 + 5.)), smoothstep(.45, 1., down)) * (.70 + .6 * noise(g * .006 + vec2(time * .10, 0.)));
	c = mix(c * mix(1.5, .80, down * (1. - bright)), mist, fog * (.40 - .34 * bright));
	for (int k = 0; k < 2; k++) {          // des paquets de données filent entre les immeubles, à deux altitudes
		float alt = (k == 0 ? .17 : .27) * sunk;
		if (alt > hit) { continue; }
		vec2 q = O + D * (1. + alt);
		if (k == 1) { q = q.yx; }
		float lane = floor(q.y / 111.), way = h1(vec2(lane, 4. + float(k))) < .5 ? -1. : 1., x = q.x * way - time * (170. + 90. * h1(vec2(lane, 9.))), slot = floor(x / 260.);
		if (h1(vec2(lane, slot)) < .45) { continue; }
		vec2 e = vec2(mod(x, 260.) - 200. , q.y - (lane + .5) * 111. - 30. * (h1(vec2(slot, lane + 3.)) - .5));
		if (abs(e.y) < 6. && abs(e.x) < 12.) { c = e.x > 6. ? vec3(1., .95, .78) : e.x < -7. ? vec3(1., .20, .16) : mix(vec3(.30, .34, .48), vec3(.72, .78, .92), step(e.y, -1.)); }
		else if (e.x > 0. && e.x < 100.) { c += vec3(1., .82, .52) * .20 * smoothstep(100., 0., e.x) * step(abs(e.y), 4. + e.x * .22); }
		else if (e.x < 0. && e.x > -46.) { c += vec3(1., .20, .16) * .16 * smoothstep(-46., 0., e.x) * step(abs(e.y), 4.); }
	}
	for (int i = 0; i < nh; i++) {          // les bricoleurs, et l'éclair de leur soudure
		float z = hand[i].z * sunk, id = abs(hand[i].w), hang = step(hand[i].w, 0.);
		vec2 S = EYE + (hand[i].xy - EYE) / (1. + z);
		if (hang > .5) {
			S.x += sin(time * 1.1 + id) * 5.;
			vec2 T = EYE + (hand[i].xy - EYE) / (1. + SLAB * sunk), v = S - T;
			float t = clamp(dot(P - T, v) / max(dot(v, v), 1.), 0., 1.);
			if (length(P - T - v * t) < 1.6) { c = vec3(.10, .07, .12); }
		}
		vec2 e = floor((P - S) / 3. + .5);
		float work = step(.35, h1(vec2(floor(time * .55 + id * .37), id))), spark = work * step(.42, h1(vec2(floor(time * 22.), id)));
		vec2 tool = vec2(4., 1.);
		if (hit < z - .02 * sunk) { continue; }
		c += vec3(.55, .80, 1.) * spark * (.75 * exp(-length(e - tool) / 5.) + .16 * exp(-length(e - tool) / 22.));
		if (abs(e.x) <= 2. && e.y >= -2. && e.y <= 2.) {
			vec3 coat = mix(vec3(.95, .72, .30), mix(vec3(.90, .52, .62), vec3(.62, .82, .60), step(.66, h1(vec2(id, 6.)))), step(.33, h1(vec2(id, 6.))));
			if (e.y < -1. && abs(e.x) > 1.) { continue; }
			c = e.y < -.5 ? coat * 1.15 : coat * .72;
			if (e.y == -1. && e.x > -.5) { c = mix(vec3(.10, .06, .12), vec3(.85, .96, 1.), spark); }      // son masque renvoie l'éclair
			if (e.y > 1.5 && e.x == 0.) { c = vec3(.10, .06, .12); }
		}
		if (spark > 0. && length(e - tool) < 1.2) { c = vec3(1.25, 1.25, 1.2); }
		vec2 fly = tool + vec2(1., -1.) * 9. * (vec2(h1(vec2(floor(time * 22.), id + 1.)), h1(vec2(floor(time * 22.), id + 2.))) - vec2(.4, .5));
		if (spark > 0. && length(e - floor(fly)) < .8) { c = vec3(1., .80, .40); }
	}
	float shut = 0.;                        // l'ombre du sol sur la ville, juste sous la paroi
	for (int i = 0; i < 4; i++) { shut += .25 * float(!open_at(O + D * (1. + SLAB * (1.35 + .55 * float(i)) * sunk))); }
	c *= 1. - .80 * shut;
	c += vec3(.22, .34, .44) * .16 * smoothstep(.50, .85, fbm(P * .006 + vec2(time * .05, time * .12) + cam * .006));      // la vapeur qui remonte
	return c;
}
