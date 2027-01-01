// Le fond d'écran de B&Mo : une prairie sous le soleil, en gros pixels tramés, quelques couleurs seulement. Le soleil est
// l'œil de ROGUE. Dessous, pour la descente (fall) : la terre, où dorment de vieux fichiers, les câbles, puis le circuit.

vec3 shades(vec3 a, vec3 b, float k, float n, float d) { return mix(a, b, clamp(floor(k * n + d) / n, 0., 1.)); }      // n aplats, tramés entre eux

vec3 meadow(vec2 P, vec2 sun, out vec3 glow) {
	vec2 g = floor((P + vec2(0., fall)) / 4.), p = g * 4.;
	float d = bayer(g);
	glow = vec3(0.);
	float back = 575. - 34. * sin(p.x * .0036 + .4) - 13. * sin(p.x * .0097 + 1.3), hill = 652. - 58. * sin(p.x * .0025 + 3.7) - 13. * sin(p.x * .0071);
	float under = p.y - 940. - 26. * noise(vec2(p.x * .02, 3.));
	if (under > 0.) {
		float cables = under - beds.x - 120. * noise(vec2(floor(p.x / 28.) * 3.1, 1.)), chip = under - beds.y - 160. * noise(vec2(floor(p.x / 28.) * 1.7, 5.));
		if (chip > 0.) {                 // le circuit : des pistes qui descendent, et des signaux dessus
			vec3 c = shades(vec3(.045, .070, .165), vec3(.060, .115, .175), noise(p * .006), 4., d);
			float lane = floor(p.x / 20.), in_ = p.x - lane * 20., on = step(.42, h1(vec2(lane, floor((p.y + 900. * h1(vec2(lane, 2.))) / 640.))));
			if (in_ < 4. && on > 0.) {
				c = vec3(.080, .175, .245);
				glow = mix(vec3(.10, .85, .72), vec3(.62, .40, 1.), step(.7, h1(vec2(lane, 8.)))) * smoothstep(.90, 1., fract(p.y / 420. - time * .5 + h1(vec2(lane, 4.)) * 7.));
			}
			vec2 pad = floor(p / vec2(80., 56.));
			if (h1(pad + 31.) > .93 && fract(p.x / 80.) < .4 && fract(p.y / 56.) < .3) { c = vec3(.30, .27, .20); }
			return c;
		}
		if (cables > 0.) {               // des nappes de câbles, qui pendent
			float lane = floor((p.x + 10. * sin(p.y * .004 + floor(p.x / 168.) * 2.)) / 28.), in_ = fract((p.x + 10. * sin(p.y * .004 + floor(p.x / 168.) * 2.)) / 28.);
			float pick = h1(vec2(lane, 11.));
			vec3 c = pick < .3 ? vec3(.36, .22, .17) : (pick < .55 ? vec3(.17, .25, .42) : (pick < .75 ? vec3(.30, .16, .30) : vec3(.16, .32, .30)));
			c *= in_ < .15 ? .35 : (in_ < .45 ? 1.35 : 1.);
			return c * (.55 + .25 * step(.5, d)) * (1. - .35 * smoothstep(900., 1300., cables));
		}
		vec3 c = shades(vec3(.36, .22, .20), vec3(.16, .11, .20), under / 900. + .3 * (noise(p * vec2(.006, .03)) - .5), 6., d);
		vec2 slot = floor(vec2(p.x + 57. * floor(under / 92.), under) / vec2(148., 92.)), in_ = fract(vec2(p.x + 57. * floor(under / 92.), under) / vec2(148., 92.)) * vec2(148., 92.);
		if (h1(slot + 5.) > .74 && in_.x > 40. && in_.x < 88. && in_.y > 20. && in_.y < 64.) {      // un vieux fichier, coin plié
			if (in_.x - 72. > in_.y - 20.) { return c; }
			c = mix(c, vec3(.72, .64, .58), .62);
			if (mod(in_.y - 32., 12.) < 4. && in_.y > 32. && in_.x > 46. && in_.x < 80.) { c *= .62; }
		}
		return under < 26. ? shades(vec3(.30, .50, .20), c, under / 26., 3., d) : c;
	}
	if (p.y > hill) {
		float k = (p.y - hill) / 280., tone = .30 + .34 * sin(p.x * .0025 + 2.5) - .30 * k + .42 * noise(p * vec2(.008, .020)) + .16 * noise(p * vec2(.05, .11));
		vec3 c = shades(vec3(.30, .55, .22), vec3(.66, .84, .32), tone, 5., d);
		float f = h1(g + 3.);
		return f > .9975 ? vec3(1., .97, .72) : (f > .9950 ? vec3(1.) : c);
	}
	if (p.y > back) { return shades(vec3(.40, .66, .44), vec3(.60, .82, .52), .5 + .5 * sin(p.x * .0036 + 2.0) - (p.y - back) / 160., 4., d); }
	vec3 c = shades(vec3(.16, .42, .86), vec3(.50, .77, .96), pow(clamp(p.y / 575., 0., 1.), 1.15), 9., d);
	vec2 q = vec2(p.x * .0034 + time * .0035, p.y * .0088);
	float band = .63 + .16 * smoothstep(180., 60., p.y) + .10 * smoothstep(430., 560., p.y) - (d - .5) * .035;
	float puff = noise(q + 2.) * .5 + noise((q + 2.) * 2.1 + 7.) * .27;      // fbm, en deux temps : le détail ne se calcule que là où il peut y avoir un nuage
	if (puff + .23 > band) {
		puff += noise((q + 2.) * 4.3 + 3.) * .15 + noise((q + 2.) * 8.7) * .08;
		if (puff > band) {
			float lit = puff - fbm(q + vec2(.05, .16) + 2.) + (d - .5) * .05;
			c = lit > -.01 ? vec3(1.) : (lit > -.09 ? vec3(.90, .95, 1.) : vec3(.78, .87, .97));
		}
	}
	float s = length(p + 2. - sun - vec2(0., fall));
	return shades(c, vec3(1., .93, .62), 1.1 * exp(-max(s - 34., 0.) / 26.), 5., d);
}
