// MODE 4 : un feu follet en gros pixels, cœur de nuit et bord brûlant. Des flammes montent, se détachent et s'éteignent.
// wild : 1, éveillée ; 0, l'orbe lisse et docile des débuts. Entre les deux, la nuit gagne depuis son cœur.
// Inclus par scene.gdshaderinc, qui déclare body, look, alive, gone, danger, burst, process, wild, wink, mood et time.

const vec3 NIGHT = vec3(.045, .055, .235);
const float DOT = 3.;                    // un de ses pixels : la taille de ceux du sol
const float FRAMES = 12.;                // images par seconde de ses flammes

float blend(float a, float b, float k) { float h = clamp(.5 + .5 * (b - a) / k, 0., 1.); return mix(b, a, h) - k * h * (1. - h); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .5) * .25 + b2(g); }      // trame ordonnée 4 x 4, de 0 à 1
// les yeux : k = 1 dans l'œil, et la lueur autour
vec2 eyes(vec2 B, float apart, vec2 size, float far_) {
	vec2 e = body[0] + look * far_ + vec2(0., -3.), o = vec2(0.);
	for (int s = -1; s <= 1; s += 2) {
		vec2 v = B - e - vec2(float(s) * apart, 0.);
		float lid = -size.y * .30 - float(s) * v.x * .75;      // la paupière descend vers le milieu
		float in_ = smoothstep(1.15, .85, length(v / vec2(size.x * (1. + .12 * mood), max(size.y * mix(wink, .92, mood), .8)))) * mix(1., smoothstep(-.7, .7, v.y - lid), mood);
		o = max(o, vec2(in_, exp(-length(v) / 6.)));
	}
	return o * alive * (1. - gone);
}

vec3 her(vec3 c, vec2 P, float over) {
	float big = alive * (1. - gone);
	if (big < .02 || length(P - body[0]) > 170. + length(body[6] - body[0])) { return c; }
	float row = floor((P.y - body[0].y) / 6. + .5), T = floor(time * FRAMES) / FRAMES;
	float face = smoothstep(9., 17., abs(row * 6. + 3.));      // les déchirures n'atteignent jamais ses yeux : son visage reste lisible
	float torn = face * wild * step(.955 - .22 * danger - .4 * burst, h1(vec2(row, floor(time * 11.))));
	vec2 B = P + vec2((h1(vec2(row, floor(time * 11.) + 5.)) - .5) * torn * (16. + 26. * danger + 40. * burst), 0.);
	vec2 g = floor((B - body[0]) / DOT + .5), C = g * DOT, wake = body[3] - body[0];      // wake : ce qui traîne derrière elle
	float fast = clamp(length(wake) / 45., 0., 1.), force = clamp(.55 * fast + .45 * mood + .35 * process + .7 * danger, 0., 1.2) * wild;

	// le corps, et la fumée qu'elle laisse
	float m = 1e5;
	for (int i = 0; i < 7; i++) { m = blend(length(body[0] + C - body[i]) - max(23. - float(i) * mix(2., 3.2, wild), 0.) * big, m, 13.); }
	float off = clamp(length(C) / 26. - .8, 0., 1.);
	m += (noise(C * .10 + vec2(3., T * 2.4)) - .5) * wild * (6.5 + 3. * force + 15. * off * fast);
	// ses flammes : chacune naît sur elle, monte, se détache et s'éteint. Au repos il n'y en a souvent aucune
	for (int j = 0; j < 6; j++) {
		float f = float(j), at_ = T * (.62 + .30 * h1(vec2(f, 1.)) + .45 * force) + h1(vec2(f, 7.)) * 9., turn = floor(at_), u = at_ - turn;
		if (h1(vec2(f, turn)) > (.38 + .50 * force) * wild) { continue; }
		float rise = (30. + 26. * force + 16. * process) * (.65 + .6 * h1(vec2(f + 9., turn)));
		vec2 to = vec2((h1(vec2(f + 3., turn)) - .5) * 30. * (1. - .4 * u) + 4. * sin(u * 6. + f * 2.), -13. - rise * u) * big + wake * .55 * u;
		m = blend(m, length((C - to) * vec2(1.2, .72)) - 10.5 * (1. - u) * smoothstep(0., .2, u) * big, 9. * (1. - u) + 1.);
	}

	// les couleurs : quatre aplats, tramés d'un pixel à l'endroit où ils se touchent
	float dither = bayer(g) - .5, tone = (-m + dither * 2.6) / 3.3 + (noise(C * .15 + vec2(7., T * 2.)) - .5) * 1.5, l = length(C) / 24.;
	vec3 k = tone < 1. ? vec3(.30, .93, 1.) : (tone < 2. ? vec3(.07, .52, 1.) : (tone < 3.1 ? vec3(.09, .19, .80) : NIGHT));
	vec3 n3 = vec3(C / 25., sqrt(max(0., 1. - l * l)));      // l'orbe : une boule éclairée d'en haut à gauche
	float lit = dot(n3, vec3(-.56, -.70, .44)) + dither * .20;
	vec3 ball = lit < .02 ? vec3(.04, .16, .66) : (lit < .34 ? vec3(.05, .34, .95) : (lit < .66 ? vec3(.10, .58, 1.) : (lit < .90 ? vec3(.38, .84, 1.) : vec3(.88, .99, 1.))));
	k = mix(ball, k, max(step(1.02, l), step(l + dither * .22, wild * 1.5 - .12)));

	float slip_ = face * wild * step(.990 - .06 * process, h1(floor(B / vec2(12., 3.)) + floor(time * 9.)));      // le « glitched process » : quelques pixels d'ailleurs
	k = mix(k, h1(floor(B / vec2(12., 3.)) + 3.) < .5 ? vec3(.95, .12, .48) : vec3(.60, .28, 1.), slip_ * .85);
	k = mix(k, vec3(1., .62, .52), danger * (.5 + .5 * sin(time * 26.)) * .22);      // elle brûle, mais reste bleue : dans la lumière rouge, on doit la voir
	float far_ = max(m, 0.);
	c += mix(vec3(.10, .40, 1.), vec3(.50, .46, 1.), danger) * (mix(.46, .28, wild) + .14 * process) * exp(-far_ / mix(26., 17., wild)) * step(0., m) * big;
	c += vec3(1., .40, .12) * danger * .22 * exp(-max(m - 5., 0.) / 12.) * step(5., m) * alive;
	c = mix(c, k, step(m, 0.) * mix(1., .82, over));
	vec2 o = eyes(B, 7.8, vec2(3.5, 7.2), 6.);
	c = mix(c + vec3(.20, .55, 1.) * o.y * .5 * wild, vec3(.03, .10, .42), min(o.y * 1.5, .85) * (1. - wild) * step(m, 0.));      // sur l'orbe claire, une ombre autour des yeux
	return mix(c, vec3(1.), o.x);
}
