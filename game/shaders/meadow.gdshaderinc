// Le fond d'écran de B&Mo : une prairie sous le soleil, en gros pixels tramés, quelques couleurs seulement. Le soleil est
// l'œil de ROGUE.

vec3 shades(vec3 a, vec3 b, float k, float n, float d) { return mix(a, b, clamp(floor(k * n + d) / n, 0., 1.)); }      // n aplats, tramés entre eux

vec3 meadow(vec2 P, vec2 sun) {
	vec2 g = floor(P / 4.), p = g * 4.;
	float d = bayer(g);
	float back = 575. - 34. * sin(p.x * .0036 + .4) - 13. * sin(p.x * .0097 + 1.3), hill = 652. - 58. * sin(p.x * .0025 + 3.7) - 13. * sin(p.x * .0071);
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
	float s = length(p + 2. - sun);
	return shades(c, vec3(1., .93, .62), 1.1 * exp(-max(s - 34., 0.) / 26.), 5., d);
}
