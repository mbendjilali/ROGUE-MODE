shader_type canvas_item;
render_mode unshaded;
// ROGUE paroxysmique. Réservé à l'affrontement final : rien d'ici ne doit servir ailleurs dans le jeu.
// Un vrai volume, sculpté par distances puis rendu en points. Sa pupille est devenue sa gueule ; au fond, l'œil calme regarde encore.
uniform float open = 1.;                  // 0 : à peine fendu ; 1 : le paroxysme
uniform float now = 0.;
uniform float shape = 0.;                 // 1 : la silhouette seule
uniform vec2 size = vec2(1600., 900.);
uniform float pt = 2.;                    // un point, en unités
uniform vec2 look = vec2(0.);             // tourné, penché
uniform float zoom = 1.;
uniform vec2 aim = vec2(0.);              // ce que vise l'image

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float h3(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1., 0., 0.)), f.x), mix(h3(i + vec3(0., 1., 0.)), h3(i + vec3(1., 1., 0.)), f.x), f.y), mix(mix(h3(i + vec3(0., 0., 1.)), h3(i + vec3(1., 0., 1.)), f.x), mix(h3(i + vec3(0., 1., 1.)), h3(i + 1.), f.x), f.y), f.z); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .25) * .0625 + b2(g * .5) * .25 + b2(g); }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
mat2 rot(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }
float spike(vec3 p, vec3 a, vec3 b, float r) { vec3 d = b - a; float u = clamp(dot(p - a, d) / dot(d, d), 0., 1.); return length(p - a - d * u) - r * pow(1. - u, .75) - .002; }

// La moitié de la largeur de la gueule, à cette hauteur : une fente un peu tordue.
float gape(float y) { float q = y / .86; return mix(.05, .36, open) * pow(max(1. - q * q, 0.), .72) * (1. + .10 * sin(y * 9. + 1.)); }
float bend(float y) { return .05 * sin(y * 3.4 + .6); }

// Rend la distance, et la matière : 1 chair, 2 crocs, 3 anneau, 4 bras, 5 gorge, 6 l'œil du fond, 7 glaire.
vec2 map(vec3 p) {
	vec2 o = vec2(1e3, 0.); float r = length(p);
	if (r < 1.5) {
		float x = p.x - bend(p.y), e = abs(x) - gape(p.y) - .10 * smoothstep(.9, .0, p.z) * open * step(abs(p.y), .80), a = atan(p.y, x);
		float lip = exp(-pow(max(e, 0.) / .10, 2.)), fold = sin(p.y * 58. + 5. * n3(p * 6.));
		float vein = abs(n3(p * 4.2 + 3.) - .5) + .5 * abs(n3(p * 9.) - .5), iris = smoothstep(.66, .60, length(p.xy * vec2(1., .82))) * step(0., p.z);
		float skin = r - 1. - .035 * smoothstep(.10, .0, vein) * (1. - iris) - lip * (.085 + .014 * fold) - iris * .016 * sin(a * 74. + 6. * n3(p * 7.)) + .035 * smoothstep(.05, .0, abs(length(p.xy * vec2(1., .82)) - .68)) * step(0., p.z);
		skin -= .018 * n3(p * 17.);
		float hole = max(e + .022 * sin(p.z * 34. + 3. * n3(p * 5.)), -.62 - p.z), d = max(skin, -hole);
		o = vec2(d * .62, -hole > skin - .012 ? 5. : 1.);
		float s = x < 0. ? -1. : 1.;
		for (int j = 0; j < 3; j++) {        // trois rangées de crocs, vers la gorge
			float cell = .088 + .012 * float(j), k = floor(p.y / cell + (s < 0. ? .5 : 0.));
			for (int i = -1; i <= 1; i++) {
				float id = k + float(i), y = (id + .5 - (s < 0. ? .5 : 0.)) * cell, w = gape(y); if (abs(y) > .80 || w < .03) { continue; }
				float h = h1(vec2(id + 40. * float(j), s + 3.)), len = w * mix(.42, 1.02, h * h) * (j == 0 ? 1. : .8), z = sqrt(max(1. - w * w - y * y, 0.)) + .05 - .21 * float(j);
				vec3 root_ = vec3(bend(y) + s * (w + .05), y, z), tip = vec3(bend(y) + s * (w - len), y + (h1(vec2(id, 7.)) - .5) * .09 - .03, z + (j == 0 ? .10 : -.02) - .10 * h);
				float t = spike(p, root_, tip, (.026 + .014 * h) * mix(.4, 1., open)); if (t < o.x) { o = vec2(t * .85, 2.); }
			}
		}
		for (int i = 0; i < 4; i++) {        // des glaires, tendues d'un bord à l'autre
			float y = -.46 + .27 * float(i) + .05 * h1(vec2(float(i), 2.)), w = gape(y); vec3 q = p - vec3(bend(y), y, sqrt(1. - y * y) - .10); float u = clamp(q.x / max(w, .01), -1., 1.);
			q.y += (1. - u * u) * .11 + u * .05 * sin(float(i) * 2.); q.x -= u * w; float t = length(q) - .0035 - .007 * u * u - .008 * smoothstep(.12, 0., abs(u - .2)); if (t < o.x && open > .5) { o = vec2(t * .7, 7.); }
		}
		float core = length(p - vec3(.0, .02, -.30)) - .19; if (core < o.x) { o = vec2(core, 6.); }
	} else { o.x = r - 1.32; }
	// les bras : de la chair annelée, arrachée vers l'arrière. Aucun n'a la taille de son voisin.
	const float N = 15.; float a = atan(p.y, p.x), c = floor(a / TAU * N + .5), pr = length(p.xy);
	for (int i = -1; i <= 1 && r > .62; i++) {
		float id = mod(c + float(i), N), h = h1(vec2(id, 21.)), g = h1(vec2(id, 22.)), to = (c + float(i)) * TAU / N + (h - .5) * .24, far = mix(.95, 2.0 + 1.7 * g, open);
		float s = dot(p.xy, vec2(cos(to), sin(to))), t = dot(p.xy, vec2(-sin(to), cos(to))), u = clamp((s - .70) / (far - .70), 0., 1.), v = u * u;
		vec2 off = vec2((h - .5) * 1.7 * v + .07 * sin(u * 9. + id * 2. - now), -.38 - .25 * u + (g - .35) * 1.5 * v);
		float ridge = abs(fract(u * (15. + 9. * g)) - .5), thick = (.21 + .07 * h) * pow(1. - u, .80) * (1. - .20 * smoothstep(.32, .5, ridge)) + .004;
		vec2 q = vec2(t, p.z) - off; float d = length(vec3(q, max(max(.70 - s, s - far), 0.))) - thick;
		d -= .30 * thick * smoothstep(.10, 0., abs(n2(vec2(s * 5. + id * 9., atan(q.y, q.x) * 3.)) - .5));
		float thorn = length(vec2(abs(fract(u * 7.) - .5) * (far - .7) / 7. * .9, q.x)) + (q.y - thick * 1.7) * .32; if (u < .85) { d = min(d, max(thorn, thick * .5 - q.y) * .8); }      // des épines sur le dos
		d *= .50; if (d < o.x + .10) { float m = smin(o.x, d, .10); o = vec2(m, d < o.x ? 4. : o.y); }
	}
	// l'anneau du scan, brisé, qui tournait autour de l'œil calme
	vec3 q = p; q.yz *= rot(.34); q.xy *= rot(now * .06); float sec = floor(atan(q.y, q.x) / TAU * 11.), f = fract(atan(q.y, q.x) / TAU * 11.) - .5, h = h1(vec2(sec, 31.));
	float R = 1.40 + .30 * h * open, half_ = .47 - .30 * h1(vec2(sec, 33.)) * open; q.z -= .22 + (h1(vec2(sec, 32.)) - .5) * .5 * open;
	vec2 b = abs(vec2(length(q.xy) - R, q.z)) - vec2(.040 + .022 * step(.62, fract(f * 5.)), .055); float ring = max(length(max(b, 0.)) + min(max(b.x, b.y), 0.) - .006, (abs(f) - half_ + .05 * n2(vec2(length(q.xy) * 40., sec))) * TAU / 11. * R);
	if (ring * .7 < o.x) { o = vec2(ring * .7, 3.); }
	return o;
}
vec3 normal(vec3 p) { vec2 e = vec2(.0022, -.0022); return normalize(e.xyy * map(p + e.xyy).x + e.yyx * map(p + e.yyx).x + e.yxy * map(p + e.yxy).x + e.xxx * map(p + e.xxx).x); }

void fragment() {
	vec2 g = floor(UV * size / pt), P = ((g + .5) * pt - size * .5) / size.y; P.y = -P.y; float by = bayer(g) - .5;
	P = P / zoom + aim; vec3 eye = vec3(0., 0., 7.2), dir = normalize(vec3(P * 4.6, -7.2));
	eye.yz *= rot(look.y); dir.yz *= rot(look.y); eye.xz *= rot(look.x); dir.xz *= rot(look.x);
	float t = 3.2, m = 0., near = 1e3; vec3 p;
	for (int i = 0; i < 240; i++) { p = eye + dir * t; vec2 d = map(p); near = min(near, d.x); if (d.x < .0012 * t * .5) { m = d.y; break; } t += d.x; if (t > 11.) { break; } }
	float r = length(P), a = atan(P.y, P.x); vec3 c;
	if (m < .5) {                            // derrière lui : des filaments arrachés, et ses regards dans la poussière
		float R = r * 4.6, wisp = 0.; for (int i = 0; i < 3; i++) { float k = float(i), w = abs(n2(vec2(cos(a), sin(a)) * (7. + 6. * k) + vec2(R * .55, -R * .4) * (1. + .3 * k) + k * 9.) - .5); wisp += smoothstep(.055, 0., w) / (1. + k * .6); }
		c = vec3(.004, .002, .005) + vec3(.26, .014, .022) * wisp * smoothstep(3.6, .9, R) * open + vec3(.17, .010, .016) * exp(-max(R - 1., 0.) * 1.5) * mix(.3, 1., open);
		for (int i = 0; i < 6; i++) { float to = vec2(.33, 0.).x + float(i) * 1.047 + 1.3 * (h1(vec2(float(i), 6.)) - .5), e = abs(mod(a - to + PI, TAU) - PI), w = .012 + .045 * h1(vec2(float(i), 8.)); c += vec3(.55, .07, .04) * open * smoothstep(w, w * .25, e) * (.35 + .65 * n2(P * 26. + float(i))) * exp(-R * .42); }
		vec2 q = floor(P * 60.); float s = h1(q + 5.); if (s > .978) { vec2 f = fract(P * 60.) - .5; f.xy *= rot(a); c += vec3(1., .34, .14) * step(abs(f.x), .30 * s) * step(abs(f.y), .055) * smoothstep(3.6, .8, R) * open; }
	} else {
		vec3 n = normal(p), v = -dir, key = normalize(vec3(-.55, .80, .55)), h = normalize(key + v);
		float ao = 1.; for (int i = 1; i <= 4; i++) { float d = .045 * float(i * i) * .6; ao -= max(d - map(p + n * d).x / .6, 0.) * .85 / float(i); } ao = clamp(ao, 0., 1.);
		float sh = 1., s = .05; for (int i = 0; i < 16; i++) { float d = map(p + n * .02 + key * s).x; sh = min(sh, 9. * d / s); s += clamp(d, .03, .22); if (sh < .02) { break; } } sh = clamp(sh, 0., 1.);
		vec3 base = vec3(.30, .022, .030); float gloss = 46., wet = .55; vec3 glow = vec3(0.);
		float grain = n3(p * 26.), e = abs(p.x - bend(p.y)) - gape(p.y), ir = length(p.xy * vec2(1., .82));
		if (m < 1.5) {
			float vein = abs(n3(p * 4.2 + 3.) - .5) + .5 * abs(n3(p * 9.) - .5), ang = atan(p.y, p.x - bend(p.y)), fib = n2(vec2(ang * 34., ir * 5.)) * .6 + n2(vec2(ang * 90., ir * 9.)) * .4;
			base = mix(vec3(.46, .25, .17), vec3(.20, .022, .030), clamp(smoothstep(.66, .98, ir) * .9 + .9 * (n3(p * 5.) - .35), 0., 1.)); base = mix(base, vec3(.30, .012, .022), smoothstep(.13, .02, vein));      // le blanc de l'œil, injecté
			if (ir < .67 && p.z > 0.) { base = mix(vec3(.24, .012, .016), mix(vec3(.88, .16, .03), vec3(1., .52, .10), smoothstep(.50, .25, ir)), smoothstep(.25, .80, fib)); glow = base * .16; base *= 1. - .75 * smoothstep(.58, .67, ir); }
			base = mix(base, vec3(.20, .010, .022), smoothstep(.11, .02, e));
		} else if (m < 2.5) { float deep = smoothstep(.02, -.20, e); base = mix(vec3(.34, .16, .08), vec3(.86, .77, .60), deep) * (.72 + .4 * n3(p * vec3(18., 60., 18.))); gloss = 80.; wet = .9; }
		else if (m < 3.5) { vec3 q = p; q.yz *= rot(.34); q.xy *= rot(now * .06); float k = atan(q.y, q.x) / TAU * 11.; base = mix(vec3(.17, .11, .10), vec3(.07, .035, .04), smoothstep(.40, .65, n3(p * 9.))); gloss = 26.; wet = 1.1; glow = vec3(1., .50, .10) * 1.1 * step(.70, fract(k * 15.)) * step(.30, h1(floor(vec2(k * 15., 3.)))) * step(abs(q.z - .22 - (h1(vec2(floor(k), 32.)) - .5) * .5 * open), .030); }
		else if (m < 4.5) { base = mix(vec3(.22, .016, .026), vec3(.42, .06, .045), grain) * mix(1., .45, smoothstep(1.2, 2.8, length(p))); }
		else if (m < 5.5) { base = mix(vec3(.26, .012, .02), vec3(.48, .05, .04), .5 + .5 * sin(p.z * 34.)); wet = 1.; }
		else if (m < 6.5) { vec2 q = p.xy - vec2(0., .02); float k = length(q); base = vec3(.1); wet = 0.; glow = abs(q.x) < .030 * (1. - pow(abs(q.y) / .12, 2.)) ? vec3(.02, 0., 0.) : mix(vec3(1.9, 1.35, .55), vec3(1.1, .40, .04), smoothstep(.03, .15, k)) * (.8 + .4 * n2(vec2(atan(q.y, q.x) * 9., k * 20.))); }
		else { base = vec3(.50, .20, .16); gloss = 120.; wet = 2.; }
		vec3 in_ = vec3(0., .0, -.05) - p; float il = length(in_); in_ /= il;
		c = base * vec3(1.25, 1.12, 1.20) * 2.1 * max(dot(n, key), 0.) * sh;
		c += base * vec3(2.6, .75, .25) * (m > 4.5 && m < 5.5 || m < 2.5 && m > 1.5 ? .30 + .7 * max(dot(n, in_), 0.) : max(dot(n, in_), 0.)) / (.25 + il * il * 2.2);
		c += base * vec3(.55, .16, .20) * (.35 + .65 * n.y) * ao; c *= .30 + .70 * ao;
		c += vec3(1., .86, .80) * wet * pow(max(dot(n, h), 0.), gloss) * sh;
		c += vec3(.62, .07, .10) * pow(1. - max(dot(n, v), 0.), 3.) * ao * (m > 3.5 && m < 4.5 ? .9 : .35); c += vec3(.16, .20, .42) * pow(max(dot(n, normalize(vec3(.9, -.1, -.3))), 0.), 2.) * .5 * ao;
		c = c * ao + glow; c *= mix(1., .42, smoothstep(-.4, -1.8, p.z));
	}
	c = c / (1. + .32 * c); c = pow(max(c, 0.), vec3(.60)); c = mix(c, c * c * (3. - 2. * c), .55); c = floor(c * 15. + .5 + by * .9) / 15.;
	if (shape > .5) { c = m > .5 && !(m > 4.5 && m < 6.5) ? vec3(.62, .05, .07) : m > 5.5 && m < 6.5 ? vec3(1., .72, .25) : vec3(.02, .012, .02); }
	COLOR = vec4(clamp(c, 0., 1.), 1.);
}
