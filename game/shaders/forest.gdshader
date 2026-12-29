shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Le sol de la forêt vu de dessus, en gros pixels, peint une seule fois par lieu dans une image de 1600 x 1800 :
// en haut les couleurs, en bas le relief (rouge, vert) et la nature de chaque point (bleu), lus par scene.gdshader.
// Nature : 0 sol, .25 eau, .5 rocher, .75 feuillage, 1 champignon. Tout doit rester plus clair qu'une ombre.

uniform int np;
uniform vec4 prop[12];                  // x, y, rayon, sorte : 0 arbre, 1 rocher, 2 champignons
uniform int nw;
uniform vec4 water[6];                  // segments
uniform float wide[6];                  // demi-largeurs
uniform vec4 bridge;
uniform int nd;
uniform vec2 door[4];                   // les sentiers mènent aux failles
uniform vec2 hub;
uniform float seed;
uniform float dry;                      // 1 : vers le nord, la mousse cède au sable
const float PX = 4.;

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
vec2 h2(vec2 p) { return vec2(h1(p), h1(p + 71.7)); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * .55 + noise(p * 2.1 + 7.) * .28 + noise(p * 4.3 + 3.) * .17; }
float bayer(vec2 c) {                    // trame 4 x 4, comme les vieilles consoles
	vec2 a = mod(c, 2.), b = mod(floor(c / 2.), 2.);
	return (4. * mod(a.x * 2. + a.y * 3. - 2. * a.x * a.y * 2. + 4., 4.) + mod(b.x * 2. + b.y * 3. - 4. * b.x * b.y + 4., 4.)) / 16.;
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 v = b - a; return length(p - a - v * clamp(dot(p - a, v) / max(dot(v, v), 1.), 0., 1.)); }
vec3 ramp(float k, vec3 a, vec3 b, vec3 c, vec3 d) { return k < 1. ? a : k < 2. ? b : k < 3. ? c : d; }

// Des touffes de feuilles : bosses rondes en désordre. Rend la hauteur, et le relief dans n.
float tufts(vec2 p, float size, out vec2 n) {
	vec2 g = p / size, i = floor(g);
	float best = -1.;
	n = vec2(0.);
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y));
		vec2 d = (g - c - h2(c + seed)) / .95;
		float h = 1. - dot(d, d) + .25 * h1(c + 5.);
		if (h > best) { best = h; n = d; }
	} }
	return best;
}

void fragment() {
	bool relief = UV.y >= .5;
	vec2 P = vec2(UV.x * 1600., fract(UV.y * 2.) * 900.), cell = floor(P / PX);
	P = (cell + .5) * PX;
	float dith = bayer(cell) - .5;

	// mousse
	float big = fbm(P / 210. + seed), tint = fbm(P / 480. + seed * 2.);
	float k = clamp(big * 3.6 - .1 + dith * .8, 0., 3.99);
	vec3 c = ramp(k, vec3(.36, .46, .25), vec3(.43, .54, .28), vec3(.51, .61, .31), vec3(.61, .68, .36));
	c = mix(c, c * vec3(1.16, .98, .72), smoothstep(.45, .7, tint));
	float sand = dry * step(.5, smoothstep(.95, .25, P.y / 900. + (fbm(P / 150. + 5.) - .5) * 1.1) + dith * .55);
	if (sand > 0.) {                     // de petites dunes
		float dune = fract((P.y + 26. * sin(P.x / 120. + seed) + 60. * noise(P / 190.)) / 46.);
		c = ramp(clamp(dune * 2.4 + fbm(P / 90.) * 1.8 - .2 + dith * .8, 0., 3.99), vec3(.68, .54, .34), vec3(.77, .63, .40), vec3(.85, .72, .47), vec3(.92, .81, .56));
	}
	vec2 n = vec2(noise(P / 60. + 4.) - noise(P / 60. + vec2(4.4, 4.)), noise(P / 60. + 4.) - noise(P / 60. + vec2(4., 4.4))) * .9;
	float is = 0.;

	// sentiers de terre
	float path = 1e5;
	for (int i = 0; i < nd; i++) { path = min(path, seg(P + (vec2(noise(P / 130. + 3.), noise(P / 130. + 9.)) - .5) * 150. * smoothstep(0., 160., min(length(P - door[i]), length(P - hub))), door[i], hub)); }
	float edge = path - 40. + (noise(P / 22.) - .5) * 26. + dith * 7.;
	if (edge < 0.) {
		c = ramp(clamp(fbm(P / 70.) * 4. - .5 + dith, 0., 3.99), vec3(.55, .44, .30), vec3(.62, .50, .34), vec3(.68, .56, .38), vec3(.74, .62, .43));
		if (h1(cell) > .985) { c *= .84; }
	} else if (edge < 6.) { c *= .86; }

	// herbes, feuilles mortes, fleurs
	vec2 g = floor(P / 28.), at = (g + .2 + .6 * h2(g + seed)) * 28., q = floor((P - at) / PX);
	float what = h1(g + 40. + seed);
	if (edge > 10. && sand < .5) {
		if (what < .42 && (q == vec2(0.) || q == vec2(-1., -1.) || q == vec2(1., -1.) || q == vec2(-1., -2.) || q == vec2(1., -3.))) { c *= what < .2 ? 1.22 : .84; }
		else if (what > .955 && abs(q.x) + abs(q.y) <= 1.) { c = q == vec2(0.) ? vec3(.98, .86, .42) : what > .975 ? vec3(.93, .62, .66) : vec3(.95, .93, .86); }
		else if (what > .88 && what < .93 && q.y == 0. && abs(q.x) <= 1.) { c = vec3(.78, .47, .25); }
	}

	// eau : une rive claire, puis le fond
	float w = 1e5;
	for (int i = 0; i < nw; i++) { w = min(w, seg(P, water[i].xy, water[i].zw) - wide[i]); }
	w += (noise(P / 26. + seed) - .5) * 14.;
	if (w < 16.) { c = mix(c, vec3(.70, .64, .45), step(dith * 10., 13. - max(w, 0.))); }
	if (w < 0.) {
		is = .25;
		c = w > -7. ? vec3(.80, .90, .82) : ramp(clamp(-w / 17. + dith, 0., 3.99), vec3(.42, .69, .68), vec3(.33, .60, .65), vec3(.27, .52, .61), vec3(.24, .46, .57));
		n = vec2(0.);
	}
	vec2 b = P - bridge.xy;
	if (bridge.z > 0. && b.x > 0. && b.y > 0. && b.x < bridge.z && b.y < bridge.w) {      // planches, et deux rambardes
		is = 0.;
		float plank = floor(b.x / 20.);
		c = mix(vec3(.66, .47, .30), vec3(.77, .57, .37), h1(vec2(plank, 3.)));
		if (mod(b.x, 20.) < PX) { c = vec3(.42, .29, .20); }
		if (h1(vec2(plank, floor(b.y / 8.))) > .9) { c *= .85; }
		if (b.y < 8. || b.y > bridge.w - 8.) { c = vec3(.50, .34, .23) * (mod(b.x, 40.) < 8. ? 1.4 : 1.); }
		n = vec2(0.);
	}

	// racines, puis pied d'ombre légère : l'arbre tient au sol
	for (int i = 0; i < np; i++) {
		vec2 d = P - prop[i].xy;
		float r = prop[i].z, l = length(d), a = atan(d.y, d.x);
		if (prop[i].w < .5 && r > 100. && is < .2) {
			float root = r + 46. * pow(abs(sin(a * 3.5 + seed + noise(vec2(l / 30., seed)) * .8)), 5.) + dith * 6.;
			if (l < root) { c = l < root - 8. ? vec3(.52, .38, .26) : vec3(.38, .28, .20); }
		}
		if (l > r && l < r + 12. && is < .2) { c *= .80; }
	}

	for (int i = 0; i < np; i++) {
		vec2 d = P - prop[i].xy;
		float r = prop[i].z, l = length(d), a = atan(d.y, d.x);
		if (prop[i].w < .5) {                // feuillage : le bord ondule, l'ombre reste un disque
			float rim = r + 5. * sin(a * floor(r / 9.) + seed) + 3. * (h1(cell) - .5);
			if (l > rim) { continue; }
			vec2 t;
			float h = tufts(P + float(i) * 37., r > 100. ? 40. : 27., t), dome = 1. - l / r;
			float lit = clamp(h * 1.5 + dome * 1.5 + .35 + dith * .9, 0., 3.99);
			c = ramp(lit, vec3(.20, .34, .22), vec3(.28, .45, .25), vec3(.39, .57, .29), vec3(.54, .69, .35));
			c = mix(c, c * vec3(1.25, .95, .70), step(.80, h1(vec2(prop[i].x, seed))));       // quelques arbres roussis
			if (l > rim - 5.) { c = vec3(.16, .27, .19); }
			n = t * .55 + d / r * .55;
			is = .75;
		} else if (prop[i].w < 1.5) {        // rocher : des facettes
			float f = floor((a + h1(prop[i].xy)) * 1.6), rim = r * (.93 + .09 * h1(vec2(f, r)));
			if (l > rim) { continue; }
			float top = l < r * .55 ? 1. : 0.;
			c = mix(vec3(.50, .49, .47), vec3(.60, .59, .55), top) * (.90 + .16 * h1(vec2(f, 2.))) * (1. + dith * .08);
			if (noise(P / 14. + 3.) > .66) { c = vec3(.45, .55, .30); }
			if (l > rim - 5.) { c = vec3(.34, .33, .33); }
			n = d / r * (1. - top) * 1.1;
			is = .5;
		} else {                             // champignons : trois chapeaux pâles
			for (int j = 0; j < 3; j++) {
				float s = r * (j == 0 ? .62 : j == 1 ? .44 : .36);
				vec2 m = d - (j == 0 ? vec2(-.18, .12) : j == 1 ? vec2(.52, -.30) : vec2(.30, .58)) * r;
				float e = length(m);
				if (e > s) { continue; }
				c = e > s - 5. ? vec3(.42, .52, .66) : length(m - vec2(-.3, -.3) * s) < s * .4 ? vec3(.95, .99, 1.) : vec3(.72, .84, .95);
				if (h1(floor(m / 8.) + float(j)) > .80 && e < s - 6.) { c = vec3(.98, 1., 1.); }
				n = m / s * .8;
				is = 1.;
			}
		}
	}
	COLOR = relief ? vec4(clamp(n, -1., 1.) * .5 + .5, is, 1.) : vec4(c, 1.);
}
