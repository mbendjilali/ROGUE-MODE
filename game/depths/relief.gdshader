shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le décor en volume d'une profondeur. Un point de l'image vaut 3 unités. Tout est calculé ici : la petite lumière du décor, la
// lumière qui menace (mêmes ombres que scene.gdshaderinc, à plat sur le sol), la brume qui s'épaissit en descendant.
// CUSTOM0 : la case dans l'image. CUSTOM1 : nature (0 rien, 1 ondule, 2 façade à fenêtres, 3 clignote, 4 défile, 5 braise), et ses réglages.

uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 half_size;
uniform float now;
uniform vec3 sky = vec3(.5);              // ce que reçoit le dessus des choses, sans lampe
uniform vec3 face = vec3(.42);            // leur côté sud
uniform vec3 flank = vec3(.30);           // leurs autres côtés
uniform vec3 mist = vec3(.1, .1, .2);     // la brume, en descendant…
uniform vec3 abyss = vec3(.05, .05, .1);  // …et tout au fond
uniform vec3 abyss_b = vec3(-1.);         // par plages, une seconde teinte
uniform float thick = 1.4;                // par mille unités
uniform float bottom = 1200.;
uniform float over_ = .55;                // ce qui passe près de l'œil s'assombrit
uniform vec3 tone_a = vec3(1.);           // le sol n'est pas uni : deux teintes, par plages tramées
uniform vec3 tone_b = vec3(1.);
uniform int nl;
uniform vec4 lamp_at[40];                 // x, y, z, portée
uniform vec4 lamp_is[40];                 // couleur, éclat
uniform int ns;
uniform vec4 scan_at[4];                  // x, y, portée, éclat
uniform vec4 scan_is[4];                  // direction, demi-angle (10 : partout), halo autour, longueur des ombres
uniform vec4 scan_tint[4];                // couleur ; w : anneaux qui s'éloignent
uniform int nb;
uniform vec4 stop[24];                    // ce qui l'arrête : x, y, largeur, hauteur ; hauteur -1 : un disque, rayon en z
uniform vec4 roof[2];                     // ce qui passe au-dessus (le Bus, une pale) : milieu, demi-longueur, demi-largeur. Son ombre tombe droit
uniform vec2 roof_way[2];
uniform vec2 her_at;                      // MODE 4 dans l'image, en points : ce qui passe devant elle s'efface
uniform vec3 warm_side = vec3(0.);        // une lueur qui vient d'en bas (lave, ville)
uniform float bleach = .72;               // de combien la lumière qui menace efface les couleurs
uniform vec3 org = vec3(0.);               // vu de très haut, depuis la traversée (crossing.gd) : où le lieu est posé, et à quelle échelle…
uniform float big = 1.;
uniform float cut = 1e6;                  // …ce qu'on n'en garde pas, au nord…
uniform float gain = 1.;                  // …et son éclat
uniform float caustic = 0.;               // sous l'eau : la surface danse sur le fond

varying flat vec4 cell;
varying flat vec4 is;
varying vec3 at;
varying vec3 nor;

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .5) * .25 + b2(g); }
float sb(vec2 p, vec4 b) { vec2 q = abs(p - b.xy - b.zw * .5) - b.zw * .5; return length(max(q, 0.)) + min(max(q.x, q.y), 0.); }
// distance au bord de l'ombre d'une fenêtre ou d'un disque : la règle de logic.gd
float shade(vec2 P, vec2 from, vec4 b, float t) {
	vec2 D = P - from;
	if (b.w < 0.) { vec2 C = b.xy - from; float u = clamp(dot(C, D) / max(dot(D, D), 1e-4), 1. / (1. + t), 1.); return (length(D * u - C) - b.z) / u; }
	float a = 1. / (1. + t), c = 1.;
	for (int i = 0; i < 9; i++) { float m = mix(a, c, .34), n = mix(a, c, .66); if (sb(from + D * m, b) < sb(from + D * n, b)) { c = n; } else { a = m; } }
	float u = (a + c) * .5;
	return sb(from + D * u, b) / u;
}

void vertex() {
	cell = CUSTOM0; is = CUSTOM1;
	vec3 V = VERTEX;
	if (is.x > .5 && is.x < 1.5) { V.xy += vec2(sin(now * .9 + is.z + V.z * .012), cos(now * .7 + is.z * 1.7 + V.z * .009)) * is.y * UV.x * .01; }
	VERTEX = V;
	at = (MODEL_MATRIX * vec4(V, 1.)).xyz; at.y = -at.y; at = (at - org) / big;
	nor = normalize(mat3(MODEL_MATRIX) * NORMAL); nor.y = -nor.y;
}

void fragment() {
	if (at.y > cut) { discard; }
	vec2 pix = floor(FRAGCOORD.xy), t = floor(UV);
	float by = bayer(pix);
	if (is.x > 3.5 && is.x < 4.5) { t = floor(UV + now * is.yz); }
	vec2 q = cell.xy + mod(t + .5, cell.zw);        // le demi-point évite un arrondi qui dessinait des lignes noires aux raccords
	vec3 a = texture(atlas, q / half_size * vec2(.5, 1.)).rgb;
	float glow = texture(atlas, q / half_size * vec2(.5, 1.) + vec2(.5, 0.)).r;
	if (a.r > .9 && a.b > .9 && a.g < .1) { discard; }
	if (at.z > 14. && length(pix - her_at) < 26. + 5. * (by - .5)) { if (length(pix - her_at) < 15. || by < .55) { discard; } }
	a *= COLOR.rgb;
	if (is.x < .5 && nor.z > .7 && COLOR.a > .99) { vec2 g = floor(at.xy / 3.); float n1 = noise(g / 46.) + (by - .5) * .22, n2 = noise(g / 21. + 40.) + (by - .5) * .25; a *= mix(tone_a, tone_b, step(.52, n1)) * (n2 < .34 ? .88 : n2 < .70 ? 1. : 1.10); }
	float blink = 1.;
	if (is.x > 1.5 && is.x < 2.5) {        // une façade : des fenêtres allumées ou non, étage par étage
		vec2 c = floor((t + .5) / vec2(is.w, is.w + 1.)), f = floor(mod(t + .5, vec2(is.w, is.w + 1.)));
		float on = step(1. - is.z, h1(c + is.y * 17.)) * step(.03, h1(c + floor(now * .7) * 3.1 + is.y));
		if (f.x > .5 && f.x < is.w - .5 && f.y > .5 && f.y < is.w - .5) {
			vec3 k = h1(vec2(is.y, 4.)) < .45 ? vec3(1., .70, .32) : h1(vec2(is.y, 4.)) < .75 ? vec3(.42, .92, 1.) : vec3(1., .42, .66);
			a = mix(a * .42, mix(k, vec3(1., .92, .75), h1(c + 9.) * .5) * (.55 + .45 * h1(c + 3.)), on); glow = max(glow, on * .9);
		}
	}
	if (is.x > 2.5 && is.x < 3.5) { blink = step(is.z, fract(now * is.y + is.w)); }
	if (is.x > 4.5) { float e = noise(vec2(UV.x * .12, UV.y * .12 - now * is.y)) + (by - .5) * .25; vec3 fire = e < .30 ? vec3(.42, .05, .08) : e < .48 ? vec3(.80, .13, .06) : e < .64 ? vec3(1., .42, .08) : vec3(1., .84, .34); a = fire * COLOR.rgb; glow = max(glow, .55 + e * .6); }

	// le jour qui tombe d'en haut, puis les petites lampes
	vec3 L = nor.z > .5 ? sky : nor.y > .5 ? face : flank * (nor.x > .5 ? 1.12 : .86);
	L += warm_side * clamp(-at.z / 400. + .15, 0., 1.) * (1. - max(nor.z, 0.) * .7);
	for (int i = 0; i < nl; i++) {
		vec3 v = lamp_at[i].xyz - at; float d = length(v), k = clamp(1. - d / lamp_at[i].w, 0., 1.);
		if (k <= 0.) { continue; }
		k = floor(k * k * 9. + by) / 9.;
		L += lamp_is[i].rgb * lamp_is[i].w * k * clamp(dot(nor, v) / d * .75 + .35, 0., 1.);
	}
	if (caustic > 0.) {
		vec2 g = floor(at.xy / 3. + .5) * 3. / 46.; float w1 = abs(noise(g + vec2(now * .24, now * .13)) - .5), w2 = abs(noise(g * 1.4 - vec2(now * .20, -now * .11) + 9.) - .5);
		L += caustic * vec3(.55, 1., .95) * smoothstep(.10, .0, w1 * w2 * 3.2 + (by - .5) * .03) * clamp(1. + at.z / 700., .05, 1.) * max(nor.z, .25);
	}
	vec3 c = a * L;
	// la lumière qui menace : une ombre sur le sol, un liseré au bord
	float sd = -1e5; vec3 rim = vec3(0.);
	vec2 P = at.xy + nor.xy * 7.;
	for (int i = 0; i < ns; i++) {
		vec2 D = scan_at[i].xy - P; float d = length(D), far = scan_at[i].z, s = far - d;
		if (s < -20.) { continue; }
		if (scan_is[i].y < 4.) { s = min(s, max((scan_is[i].y - abs(mod(atan(-D.y, -D.x) - scan_is[i].x + PI, TAU) - PI)) * d, scan_is[i].z - d)); }
		if (nor.z < .5 || at.z < 16.) { for (int j = 0; j < nb && s > -20.; j++) { s = min(s, shade(P, scan_at[i].xy, stop[j], scan_is[i].w)); } }
		for (int j = 0; j < 2; j++) { if (roof[j].z > 0. && at.z < 60.) { vec2 v = at.xy - roof[j].xy, r = roof_way[j], e = abs(vec2(dot(v, r), dot(v, vec2(-r.y, r.x)))) - roof[j].zw; s = min(s, max(e.x, e.y)); } }
		float k = clamp(1. - d / far, 0., 1.), rings = mix(1., .88 + .20 * step(.62, fract(d / 26. - now * .55)), scan_tint[i].w), fall = at.z < 0. ? exp(at.z / 320.) : 1.;
		float on = step(-1.5 + 3. * by, s);
		vec3 tint = scan_tint[i].rgb * (.45 + 1.0 * k * k) * scan_at[i].w * rings * fall;
		c = mix(c, c * .45 + mix(a, vec3(dot(a, vec3(.36, .44, .20))) * 1.45, bleach) * tint, on);
		if (s > sd) { sd = s; rim = scan_tint[i].rgb * scan_at[i].w * fall * max(nor.z, .3); }
	}
	c += rim * .34 * exp(-pow((sd - 1.) / 3., 2.));
	// ce qui luit de soi-même
	c = mix(c, a * (1.05 + .15 * glow), glow * blink * COLOR.a);
	float deep = max(-at.z, 0.), veil = (1. - exp(-deep / 1000. * thick)) * (1. - .82 * glow * blink);
	vec3 far_ = abyss; if (abyss_b.r >= 0.) { far_ = mix(abyss, abyss_b, smoothstep(.35, .65, noise(floor(at.xy / 9.) * 9. * .0022 + 5.) + (by - .5) * .12)); }
	c = mix(c, mix(mist, far_, smoothstep(.15, 1., deep / bottom)) * (.80 + .4 * noise(at.xy * .005 + vec2(now * .08, 0.))), veil);
	c *= mix(1., over_, smoothstep(220., 620., at.z) * (1. - glow));
	ALBEDO = clamp(c * gain, 0., 1.);
}
