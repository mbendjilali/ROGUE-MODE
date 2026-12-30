// MODE 4. Plusieurs personnages au choix (style), avec les mêmes yeux : ronds au calme, plissés au combat.
// Inclus par scene.gdshaderinc, qui déclare body, look, drift, alive, gone, danger, burst, process, wink, mood et time.

const vec3 ICE = vec3(.93, .99, 1.);
const vec3 NIGHT = vec3(.045, .055, .235);

float blend(float a, float b, float k) { float h = clamp(.5 + .5 * (b - a) / k, 0., 1.); return mix(b, a, h) - k * h * (1. - h); }
float chain(vec2 B, float r, float less, float k) {      // le corps et ce qui traîne derrière lui
	float m = 1e5;
	for (int i = 0; i < 7; i++) { m = blend(length(B - body[i]) - max(r - float(i) * less, 0.) * alive * (1. - gone), m, k); }
	return m;
}
// une mèche courbe, de a vers a + way, qui s'effile ; at : où l'on est le long d'elle
float lick(vec2 v, vec2 way, float bend, float wide, float thin, out float at) {
	float l2 = max(dot(way, way), 1.);
	at = clamp(dot(v, way) / l2, 0., 1.);
	vec2 side = vec2(-way.y, way.x) / sqrt(l2);
	return length(v - way * at - side * bend * at * at) - mix(wide, thin, at);
}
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

vec3 her(vec3 c, vec2 P, float over, int who) {
	float big = alive * (1. - gone);
	if (big < .02 || length(P - body[0]) > 190. + length(body[6] - body[0])) { return c; }
	float row = floor(P.y / 7.), jit = step(.94 - .22 * danger - .4 * burst, h1(vec2(row, floor(time * 11.))));
	float face = smoothstep(9., 17., abs(row * 7. + 3.5 - body[0].y + 3.));      // jamais sur ses yeux : son visage reste lisible
	jit *= face;
	vec2 B = P + vec2((h1(vec2(row, floor(time * 11.) + 5.)) - .5) * jit * (16. + 26. * danger + 40. * burst), 0.), H = B - body[0];
	float hurt = danger * (.5 + .5 * sin(time * 26.)), veil_ = mix(1., .82, over), up = 1. + .4 * process;
	vec3 k; float m;
	if (who == 0) {                    // Will-o'-wisp : la fumée du prototype, en feu bleu. Cœur de nuit, bord brûlant
		float rise = smoothstep(6., -34., H.y), n1 = fbm(vec2(H.x * .055, H.y * .034 + time * 1.5)), n2 = noise(vec2(H.x * .11 + 9., H.y * .06 + time * 2.6));
		vec2 F = B; F.x += (n1 - .5) * 30. * rise; F.y = body[0].y + (H.y < 0. ? H.y * mix(1., .60 / up, rise) : H.y);
		m = chain(F, 25., 3., 15.) + (.42 - n1) * 26. * rise * up + (n2 - .5) * (4. + 7. * rise + 12. * danger);
		k = mix(vec3(.16, .84, 1.), vec3(.07, .34, 1.), smoothstep(-1.5, -6., m));
		k = mix(k, vec3(.10, .13, .66), smoothstep(-6., -9., m));
		k = mix(k, NIGHT, smoothstep(-9., -13., m));
		k = mix(k, ICE, .75 * smoothstep(-1.6, .4, m) * rise);
	} else if (who == 1) {             // Runaway : lisse, masquée, une écharpe de glitch
		vec2 W = drift + vec2(0., -6.), dir = normalize(W + vec2(.01, 0.)), neck = B - body[0] - vec2(0., 11.) * big;
		float L = (44. + .55 * min(length(drift), 90.)) * big * up;
		for (int j = 0; j < 2; j++) {
			float fj = float(j), u = dot(neck, dir) / L, wave = sin(u * 6.5 - time * (6.5 + fj) + fj * 2.2) * 6.5 * u + (fj - .5) * 20. * u, w = mix(6.5, 4., u) * big;
			float s = abs(dot(neck, vec2(-dir.y, dir.x)) - wave) - w;
			vec2 cell = floor(B / vec2(6., 5.));
			float on = step(0., u) * step(u, 1.) * step(h1(cell + floor(time * 8.)), 1.15 - max(u - .55, 0.) * 2.2);
			vec3 cloth = mix(vec3(1., .16, .50), vec3(.62, .10, .85), clamp(u + .25 * fj, 0., 1.));
			c = mix(c, vec3(.16, .02, .16), smoothstep(2.4, 1., s) * on * .85);
			c = mix(c, cloth * (s > -w * .8 ? .92 : 1.12), smoothstep(.8, -.8, s) * on);
		}
		float speed = min(length(body[2] - body[0]) / 60., .30);
		vec2 to = normalize(body[0] - body[2] + vec2(.001)), S = H; S -= to * dot(S, to) * speed; S += S * speed * .5;      // elle s'étire en courant
		m = length(S * vec2(1., 1.04)) - 23. * big;
		float at_, tuft = lick(H - vec2(-3., -17.) * big, (vec2(9., -21.) + drift * .22) * big * up, 8. + 3. * sin(time * 3.4), 10. * big, 1., at_);
		m = blend(m, tuft, 7.);
		k = mix(vec3(.05, .27, .98), vec3(.16, .80, 1.), smoothstep(16., -20., H.y + H.x * .25));
		k = mix(k, vec3(.62, .95, 1.), smoothstep(4., 0., length(H - vec2(-8., -16.)) - 4.) * .9);
		float mask = length((H - look * 4. - vec2(0., -3.)) / vec2(23., 10.5)) - 1.;
		k = mix(k, NIGHT, smoothstep(.06, -.06, mask));
		k = mix(k, NIGHT, smoothstep(-3.4, -2., m));
	} else if (who == 2) {             // Bitmap : une flamme en gros pixels tramés, qui perd ses pixels
		const float Q = 4.5;
		vec2 g = floor(H / Q + .5), C = g * Q; float rise = smoothstep(2., -34., C.y), n1 = fbm(vec2(C.x * .06, C.y * .04 + time * 1.7));
		vec2 F = body[0] + C; F.x += (n1 - .5) * 22. * rise; if (C.y < 0.) { F.y = body[0].y + C.y * mix(1., .58 / up, rise); }
		m = chain(F, 25., 3.4, 12.) + (.44 - n1) * 24. * rise + 12. * danger * (h1(g + floor(time * 12.)) - .5);
		float life = fract(time * (.7 + .5 * h1(vec2(g.x, 2.))) + h1(vec2(g.x, 7.))), spark = step(abs(g.y - floor(-6. - life * 11. * up)), .5) * step(abs(g.x), 6.) * step(.35, h1(vec2(g.x, floor(time * .7) + 3.)));
		float tone = clamp(-m / 24. + .20 * rise, 0., 1.) * 3.2 + (mod(g.x + g.y, 2.) - .5) * .55;
		k = tone < .5 ? vec3(.12, .16, .74) : (tone < 1.2 ? vec3(.05, .38, 1.) : (tone < 2.1 ? vec3(.06, .66, 1.) : vec3(.36, .90, 1.)));
		c = mix(c, vec3(.25, .72, 1.), spark * big * (1. - life) * step(0., m));
		vec2 gap = abs(H - C); k *= 1. - .16 * step(Q * .5 - .7, max(gap.x, gap.y));
		m = m < 0. ? -4. : max(m, 1.5);
	} else {                             // Imp : deux cornes de feu, une queue, un sourire quand elle se bat
		float speed = min(length(drift) / 160., .4), a0, a1, a2;
		m = length(H * vec2(1., 1.05)) - 22.5 * big;
		float sway = sin(time * 2.6) * 2.;
		float left = lick(H - vec2(-14., -12.) * big, (vec2(-17., -23. - sway) + drift * .20) * big * up, 12., 9.5 * big, .4, a0);
		float right = lick(H - vec2(14., -12.) * big, (vec2(17., -23. + sway) + drift * .20) * big * up, -12., 9.5 * big, .4, a1);
		// la queue finit en pointe de flèche, comme un curseur
		vec2 way = normalize(drift * .75 + vec2(.01, 6.)) * (46. + 22. * speed) * big, across = vec2(-way.y, way.x) / max(length(way), 1.), along = -vec2(-across.y, across.x);
		float curl = 11. * sin(time * 3.1) + 4. * sin(time * 6.3), tail = lick(H - way * .36, way * .84, curl, 3.8 * big, 2.6, a2);
		vec2 T = H - way * 1.24 - across * curl; T = vec2(dot(T, across), dot(T, normalize(along + across * curl * .03)));
		tail = min(tail, max(abs(T.x) * .84 + T.y * .54 - 6.5 * big, -T.y - 3.5));
		float horn = min(left, right);
		m = min(blend(m, horn, 5.), tail);
		k = mix(vec3(.03, .38, .98), vec3(.10, .70, 1.), step(H.y + H.x * .35, 3. + 2. * sin(H.x * .2)));      // deux aplats, comme un autocollant
		k = mix(k, vec3(.62, .96, 1.), step(horn, -2.2) * smoothstep(.35, .75, max(left < right ? a0 : a1, 0.)));
		k = mix(k, vec3(.55, .93, 1.), smoothstep(.8, -.8, abs(length(H) - 17.) - 1.7) * step(H.y, -8.) * step(H.x, 2.) * step(-14., H.x));
		k = mix(k, NIGHT, smoothstep(-3.6, -2.4, m));
		vec2 M = H - look * 5. - vec2(0., 8.);
		float grin = max(abs(M.y - M.x * M.x * -.035 - 1.) - 2.2 * smoothstep(9., 3., abs(M.x)), abs(M.x) - 8.5);
		k = mix(k, NIGHT, smoothstep(1.6, .4, grin) * mood); k = mix(k, ICE, smoothstep(.3, -.6, grin + .5 + .9 * step(.75, fract(M.x / 4.))) * mood);
	}
	float slip_ = face * step(.988 - .06 * process, h1(floor(B / vec2(11., 4.)) + floor(time * 9.)));      // le « glitched process » : quelques pixels d'ailleurs
	k = mix(k, h1(floor(B / vec2(11., 4.)) + 3.) < .5 ? vec3(.95, .12, .48) : vec3(.60, .28, 1.), slip_ * .85);
	k = mix(k, vec3(1., .62, .52), hurt * .22);      // elle brûle, mais reste bleue : dans la lumière rouge, on doit la voir
	c += mix(vec3(.10, .36, 1.), vec3(.50, .46, 1.), danger) * (.30 + .14 * process) * exp(-max(m, 0.) / 17.) * step(0., m) * big;
	c += vec3(1., .40, .12) * danger * .22 * exp(-max(m - 5., 0.) / 12.) * step(5., m) * alive;
	c = mix(c, k, smoothstep(.9, -.9, m) * veil_);
	if (who == 2) {                    // deux curseurs de texte
		vec2 v = floor((B - body[0] - look * 6. - vec2(0., -3.)) / 1.5 + .5) * 1.5;
		float in_ = step(abs(abs(v.x) - 8.), 2.6) * step(abs(v.y + mood * (2. - abs(abs(v.x) - 0.) * .0)), 7.5 * mix(wink, 1., mood)) * mix(1., step(-7. + (11. - abs(v.x)) * 1.1, v.y), mood);
		return mix(mix(c, NIGHT, step(abs(abs(v.x) - 8.), 4.2) * step(abs(v.y), 9.2) * .55 * step(m, 0.)), vec3(1.), in_ * big);
	}
	vec2 o = who == 0 ? eyes(B, 7.8, vec2(3.4, 7.2), 7.) : (who == 1 ? eyes(B, 8.4, vec2(4.0, 6.4), 5.) : eyes(B, 7.6, vec2(4.2, 7.4), 6.));
	c += vec3(.20, .55, 1.) * o.y * (who == 3 ? .0 : .55);
	return mix(c, vec3(1.), o.x);
}
