shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Le décor en volume posé à l'écran, sur la grille du sol ; ce qui passe dans l'air ; et MODE 4, la vraie (mode4.gdshaderinc).
uniform sampler2D relief : filter_nearest, repeat_disable;
uniform vec2 low;                         // taille de l'image du décor
uniform vec2 slip;                        // de combien la caméra est entre deux points
uniform vec2 cam;
uniform float time;
uniform int air = 0;                      // 1 pluie, 2 poussière, 3 eau, 4 braises, 5 poussière dans un rayon, 6 aube
uniform vec3 air_tint = vec3(1.);
uniform vec3 grade_low = vec3(0.);        // les couleurs du lieu : ombres et clairs
uniform vec3 grade_high = vec3(1.);
uniform float mono = 0.;                  // 1 : le lieu a perdu ses couleurs. Seule MODE 4 garde les siennes
uniform vec4 bulb[4];                     // les lampes qui menacent : x, y, présence, 1 : dans une douille
uniform vec2 body[7];
uniform vec2 look;
uniform float alive = 1.;
uniform float gone = 0.;
uniform float danger = 0.;
uniform float burst = 0.;
uniform float process = .3;
uniform float wild = 1.;
uniform float wink = 1.;
uniform float mood = 0.;

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
#include "res://shaders/mode4.gdshaderinc"

vec3 pick(vec2 g) { return texture(relief, (g + .5) / low).rgb; }
// des grains à une altitude donnée : cellules de cette couche, décalées par la caméra
vec2 layer(vec2 P, float lift, vec2 drift) { return (P + cam * lift - vec2(800., 450.)) / lift + drift; }

void fragment() {
	vec2 P = UV * vec2(1600., 900.), g = floor((P + slip) / 3.);
	if (air == 3) { g += floor(vec2(sin(g.y * .09 + time * 1.5) + .6 * sin(g.y * .23 - time * 2.1), cos(g.x * .07 + time * 1.2)) * 1.25 + .5); }
	if (air == 4) { g.x += floor(sin(g.y * .22 - time * 5.) * .75 + .5) * step(h1(vec2(floor(g.y / 9.), floor(time * 3.))), .35); }
	vec3 c = pick(g);
	float by = bayer(g) - .5;
	if (air == 1) {                        // la pluie : trois rideaux, les plus proches plus longs
		for (int i = 0; i < 3; i++) {
			float lift = 1.15 + .5 * float(i); vec2 u = floor(layer(floor(P / 3.) * 3., lift, vec2(time * 46., -time * (900. + 500. * float(i)))) / 3.), k = vec2(floor(u.x / 9.), floor(u.y / 42.));
			vec2 f = u - k * vec2(9., 42.); float on = step(h1(k + float(i) * 31.), .13);
			c += air_tint * on * step(abs(f.x - 4.), .5) * step(f.y, 7. + 5. * float(i)) * (.09 + .05 * float(i));
		}
	} else if (air == 2 || air == 5 || air == 6) {
		for (int i = 0; i < 3; i++) {
			float lift = 1.1 + .45 * float(i); vec2 u = floor(layer(floor(P / 3.) * 3., lift, vec2(time * (26. + 22. * float(i)), time * 6. * sin(float(i) + 1.))) / 3.), k = floor(u / 31.), f = u - k * 31.;
			vec2 s = floor(vec2(h1(k + float(i)), h1(k + 7.)) * 29.);
			if (f.x >= s.x && f.x < s.x + 1. + step(1.5, float(i)) && f.y == s.y) { c += air_tint * (.16 + .30 * h1(k + 3.)) * (.5 + .5 * sin(time * 2. + h1(k) * 20.)); }
		}
	} else if (air == 3) {                 // des bulles qui montent, et la lumière de la surface
		for (int i = 0; i < 3; i++) {
			float lift = 1.05 + .4 * float(i); vec2 u = floor(layer(floor(P / 3.) * 3., lift, vec2(sin(time * .8 + float(i)) * 9., time * (52. + 40. * float(i)))) / 3.), k = floor(u / vec2(47., 39.)), f = u - k * vec2(47., 39.);
			vec2 s = 4. + floor(vec2(h1(k + float(i)), h1(k + 7.)) * vec2(38., 30.)); float r = 1. + floor(h1(k + 5.) * 2.5), d = length(f - s);
			if (h1(k + 2.) < .34 && d < r + .6) { c = mix(c, air_tint, (d > r - .7 ? .55 : .10)); if (f.x - s.x == -1. && f.y - s.y == -1.) { c = vec3(.9, 1., 1.); } }
		}
		float ray = noise(vec2((g.x * 3. + g.y * 1.6 + cam.x * .25) * .012, time * .22)); c += air_tint * .13 * smoothstep(.55, .85, ray + by * .1) * smoothstep(300., 30., g.y);
	} else if (air == 4) {                 // des braises qui montent en tournant
		for (int i = 0; i < 4; i++) {
			float lift = 1.05 + .4 * float(i); vec2 u = floor(layer(floor(P / 3.) * 3., lift, vec2(sin(time * 1.3 + float(i) * 2.) * 16., time * (70. + 60. * float(i)))) / 3.), k = floor(u / 37.), f = u - k * 37.;
			vec2 s = floor(vec2(h1(k + float(i)), h1(k + 7.)) * 35.); float hot = h1(k + 4.);
			if (hot < .55 && f.x >= s.x && f.x < s.x + 1. + step(2.5, float(i)) && f.y >= s.y && f.y < s.y + 1. + step(2.5, float(i))) { c = mix(vec3(1., .30, .10), vec3(1., .86, .45), hot * 1.8) * (.6 + .4 * sin(time * 9. + hot * 40.)); }
		}
	}
	for (int i = 0; i < 4; i++) {          // les lampes fixes, comme dans le jeu : une ampoule dans sa douille
		if (bulb[i].w < .5) { continue; }
		vec2 v = floor((P + slip) / 3.) * 3. + 1.5 - slip - bulb[i].xy; float q = max(abs(v.x), abs(v.y)), r = length(v);
		if (q < 39.) { c = q > 33. ? vec3(.10, .09, .12) : vec3(.40, .36, .36); if (min(abs(v.x), abs(v.y)) > 22. && q < 30.) { c = vec3(.95, .88, .72); } }
		if (r < 25.) { c = vec3(.13, .10, .13); }
		if (r < 18.) { c = mix(vec3(1., .74, .36), vec3(1., .96, .80), step(r + by * 6., 10.)); }
		c += vec3(1., .62, .28) * .30 * bulb[i].z * exp(-max(r - 18., 0.) / 16.);
	}
	float l = dot(c, vec3(.3, .59, .11));
	c = grade_low + c * (grade_high - grade_low);
	c = floor(max(c, 0.) * 21. + .5 + by * .95) / 21.;      // une trame fine : les dégradés sont des points
	if (mono > 0.) { float k = clamp((dot(c, vec3(.3, .59, .11)) - .07) / .48, 0., 1.); k = k * k * (3. - 2. * k); c = mix(c, vec3(floor(k * 6. + .5 + by * .9) / 6.), mono); }
	c = her(c, P, 0.);
	COLOR = vec4(c, 1.);
}
