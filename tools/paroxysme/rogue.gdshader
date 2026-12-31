shader_type canvas_item;
render_mode unshaded, blend_disabled;
// ROGUE paroxysmique. Réservé à l'affrontement final : rien d'ici ne doit servir ailleurs dans le jeu.
// Un vrai volume, sculpté par distances. Rend, pour chaque point : sa clarté, sa matière, sa distance ; points.gdshader le peint. Sa pupille est devenue sa gueule ; au fond, l'œil calme regarde encore.
uniform float open = 1.;                  // 0 : à peine fendu ; 1 : le paroxysme
uniform float now = 0.;
uniform vec2 size = vec2(1600., 900.);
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
		float lip = exp(-pow(max(e, 0.) / .10, 2.)), fold = sin(p.y * 40. + 3. * n3(p * 4.));
		float vein = abs(n3(p * 4.2 + 3.) - .5) + .5 * abs(n3(p * 9.) - .5), iris = smoothstep(.66, .60, length(p.xy * vec2(1., .82))) * step(0., p.z);
		float skin = r - 1. - .035 * smoothstep(.10, .0, vein) * (1. - iris) - lip * (.085 + .014 * fold) - iris * .030 * sin(a * 40. + 3. * n3(p * 5.)) + .035 * smoothstep(.05, .0, abs(length(p.xy * vec2(1., .82)) - .68)) * step(0., p.z);
		float hole = max(e + .022 * sin(p.z * 34. + 3. * n3(p * 5.)), -.62 - p.z), d = max(skin, -hole);
		o = vec2(d * .62, -hole > skin - .012 ? 5. : 1.);
		float s = x < 0. ? -1. : 1.;
		for (int j = 0; j < 3; j++) {        // trois rangées de crocs, vers la gorge
			float cell = .135 + .015 * float(j), k = floor(p.y / cell + (s < 0. ? .5 : 0.));
			for (int i = -1; i <= 1; i++) {
				float id = k + float(i), y = (id + .5 - (s < 0. ? .5 : 0.)) * cell, w = gape(y); if (abs(y) > .80 || w < .03) { continue; }
				float h = h1(vec2(id + 40. * float(j), s + 3.)), len = w * mix(.42, 1.02, h * h) * (j == 0 ? 1. : .8), z = sqrt(max(1. - w * w - y * y, 0.)) + .05 - .21 * float(j);
				vec3 root_ = vec3(bend(y) + s * (w + .05), y, z), tip = vec3(bend(y) + s * (w - len), y + (h1(vec2(id, 7.)) - .5) * .09 - .03, z + (j == 0 ? .10 : -.02) - .10 * h);
				float t = spike(p, root_, tip, (.046 + .018 * h) * mix(.4, 1., open)); if (t < o.x) { o = vec2(t * .85, 2.); }
			}
		}
		for (int i = 0; i < 4; i++) {        // des glaires, tendues d'un bord à l'autre
			float y = -.46 + .27 * float(i) + .05 * h1(vec2(float(i), 2.)), w = gape(y); vec3 q = p - vec3(bend(y), y, sqrt(1. - y * y) - .10); float u = clamp(q.x / max(w, .01), -1., 1.);
			q.y += (1. - u * u) * .11 + u * .05 * sin(float(i) * 2.); q.x -= u * w; float t = length(q) - .010 - .008 * u * u - .008 * smoothstep(.12, 0., abs(u - .2)); if (t < o.x && open > .5) { o = vec2(t * .7, 7.); }
		}
		float core = length(p - vec3(.0, .02, -.30)) - .19; if (core < o.x) { o = vec2(core, 6.); }
	} else { o.x = r - 1.32; }
	// les bras : de la chair annelée, arrachée vers l'arrière. Aucun n'a la taille de son voisin.
	const float N = 15.; float a = atan(p.y, p.x), c = floor(a / TAU * N + .5), pr = length(p.xy);
	for (int i = -1; i <= 1 && r > .62; i++) {
		float id = mod(c + float(i), N), h = h1(vec2(id, 21.)), g = h1(vec2(id, 22.)), to = (c + float(i)) * TAU / N + (h - .5) * .24, far = mix(.95, 2.0 + 1.7 * g, open);
		float s = dot(p.xy, vec2(cos(to), sin(to))), t = dot(p.xy, vec2(-sin(to), cos(to))), u = clamp((s - .70) / (far - .70), 0., 1.), v = u * u;
		vec2 off = vec2((h - .5) * 1.7 * v + .07 * sin(u * 9. + id * 2. - now), -.38 - .25 * u + (g - .35) * 1.5 * v);
		float ridge = abs(fract(u * (8. + 5. * g)) - .5), thick = (.21 + .07 * h) * pow(1. - u, .80) * (1. - .34 * smoothstep(.30, .46, ridge)) + .004;
		vec2 q = vec2(t, p.z) - off; float d = length(vec3(q, max(max(.70 - s, s - far), 0.))) - thick;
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
	vec2 P = (floor(UV * size) + .5 - size * .5) / size.y; P.y = -P.y; float R = length(P) * 4.6, a = atan(P.y, P.x);      // un pixel d'ici est un point du jeu
	P = P / zoom + aim; vec3 eye = vec3(0., 0., 7.2), dir = normalize(vec3(P * 4.6, -7.2));
	eye.yz *= rot(look.y); dir.yz *= rot(look.y); eye.xz *= rot(look.x); dir.xz *= rot(look.x);
	float t = 3.2, m = 0.; vec3 p;
	for (int i = 0; i < 240; i++) { p = eye + dir * t; vec2 d = map(p); if (d.x < .0012 * t * .5) { m = d.y; break; } t += d.x; if (t > 11.) { break; } }
	if (m < .5) {                            // derrière lui : des filaments arrachés
		float wisp = 0.; for (int i = 0; i < 2; i++) { float k = float(i), w = abs(n2(vec2(cos(a), sin(a)) * (5. + 4. * k) + vec2(R * .55, -R * .4) * (1. + .3 * k) + k * 9.) - .5); wisp += smoothstep(.07, 0., w) / (1. + k * .6); }
		COLOR = vec4(clamp(open * (wisp * .55 * smoothstep(3.8, 1., R) + .34 * exp(-max(R - 1., 0.) * 1.3)), 0., 1.), 0., 1., 1.);
	} else {
		vec3 n = normal(p), v = -dir, key = normalize(vec3(-.55, .80, .55)), in_ = normalize(vec3(0., 0., -.05) - p);
		float ao = 1.; for (int i = 1; i <= 4; i++) { float d = .045 * float(i * i) * .6; ao -= max(d - map(p + n * d).x / .6, 0.) * .85 / float(i); } ao = clamp(ao, 0., 1.);
		float sh = 1., s = .05; for (int i = 0; i < 16; i++) { float d = map(p + n * .02 + key * s).x; sh = min(sh, 9. * d / s); s += clamp(d, .03, .22); if (sh < .02) { break; } } sh = clamp(sh, 0., 1.);
		float e = abs(p.x - bend(p.y)) - gape(p.y), ir = length(p.xy * vec2(1., .82)), lit = (.16 + .84 * max(dot(n, key), 0.) * sh) * (.45 + .55 * ao), id = m;
		if (m < 1.5) {                       // la chair, ou le blanc de l'œil, ou l'iris, ou la gencive
			float vein = abs(n3(p * 3.4 + 3.) - .5), ang = atan(p.y, p.x - bend(p.y));
			id = ir < .67 && p.z > 0. ? 8. : ir < .92 + .16 * (n3(p * 4.) - .5) && p.z > 0. ? 9. : 4.;
			if (id > 7.5 && id < 8.5) { lit = .20 + .75 * smoothstep(.66, .30, ir) * (.35 + .65 * step(.45, .5 + .5 * sin(ang * 40. + 3. * n3(p * 5.)))) + .15 * lit; }
			else if (id > 8.5 && vein < .035) { id = 4.; lit = .30; }
			if (e < .055) { id = 5.; lit = .35 + .5 * lit; }
		} else if (m < 2.5) { lit = mix(.18, .55 + .6 * lit, smoothstep(.03, -.10, e)); }
		else if (m > 3.5 && m < 4.5) { lit *= mix(1.15, .55, smoothstep(1.2, 3., length(p))); }
		else if (m > 4.5 && m < 5.5) { lit = .10 + .55 * max(dot(n, in_), 0.) * smoothstep(-.7, .3, p.z) + .3 * lit; }
		else if (m > 5.5 && m < 6.5) { vec2 q = p.xy - vec2(0., .02); float k = length(q); lit = k < .055 ? 0. : k < .11 ? 1. : .62; }
		if (m > 2.5 && m < 3.5) { vec3 q = p; q.yz *= rot(.34); q.xy *= rot(now * .06); float k = atan(q.y, q.x) / TAU * 11.; if (fract(k * 6.) > .72 && h1(vec2(floor(k * 6.), 3.)) > .45 && n.z > .5) { id = 10.; } }      // ses voyants
		COLOR = vec4(clamp(lit, 0., 1.), id / 16., clamp((t - 4.) / 6., 0., 1.), 1.);
	}
}
