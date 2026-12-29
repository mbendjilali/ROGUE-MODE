shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Le vernis du circuit imprimé, sous ce que dessine board.gd. Un point vaut 3 unités de la carte.
uniform vec2 cells = vec2(1600., 900.);

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * .55 + noise(p * 2.1 + 7.) * .28 + noise(p * 4.3 + 3.) * .17; }
float bayer(vec2 c) {
	vec2 a = mod(c, 2.), b = mod(floor(c / 2.), 2.);
	return (4. * mod(a.x * 2. + a.y * 3. - 4. * a.x * a.y + 4., 4.) + mod(b.x * 2. + b.y * 3. - 4. * b.x * b.y + 4., 4.)) / 16.;
}
void fragment() {
	vec2 c = floor(UV * cells);
	float d = bayer(c) - .5, k = fbm(c / 74.) * 3.4 - .2 + d * .7, hue = fbm(c / 190. + 20.);
	vec3 a = k < 1. ? vec3(.150, .330, .285) : k < 2. ? vec3(.175, .385, .310) : vec3(.215, .440, .335);
	vec3 b = k < 1. ? vec3(.155, .270, .365) : k < 2. ? vec3(.180, .315, .420) : vec3(.220, .365, .465);
	vec3 o = mix(a, b, step(.54, hue + d * .10));                       // du vert, et des plages bleu nuit
	float pour = step(.57, fbm(c / 58. + 50.) + d * .05);              // plan de masse : un quadrillage de cuivre sous le vernis
	float hatch = max(step(mod(c.x + c.y, 8.), .5), step(mod(c.x - c.y, 8.), .5));
	o = mix(o, vec3(.42, .43, .27), pour * hatch * .55);
	o *= .96 + .08 * h1(c);
	COLOR = vec4(o, 1.);
}
