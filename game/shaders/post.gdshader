shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Seconde passe : le verre bombé, la lampe, le halo, le balayage et l'allumage du tube.
// Galbe : contenu = s * (1 + (.032, .055) * s.yx²). Mêmes constantes dans facade.gd (souris) et case.gdshader (creux).

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 res;
uniform vec2 lamp;
uniform float time;
uniform float seed;
uniform float flick;
uniform float burst;
uniform float power;                    // allumage, de 0 à 1
uniform vec4 gate;                      // une faille, et son ouverture ; -1 : aucune
uniform float gate_k = -1.;
uniform float evil;                     // 1 en combat : la lampe est un œil rouge
uniform float sun = 0.;                 // 1 : ce n'est encore que le soleil du fond d'écran
uniform float iris;                     // 1 : l'œil de ROGUE au repos, ambré, pupille ronde
uniform float cool;                     // 1 sur la grande carte : couleurs de nuit
uniform float mono = 0.;                // 1 : un lieu en noir et blanc, aux blancs éclatants. La couleur des êtres reste
uniform vec4 pane;                      // carte ouverte : elle passe par-dessus la lampe, et rien ne la déchire
uniform vec3 veil;                      // passage d'un lieu à l'autre : direction, et part de l'écran couverte de noir
uniform vec2 gaze;                      // où il regarde ; zéro : fermé
uniform float tilt = 0.;                // le bureau penche, quand la corbeille s'ouvre
uniform vec3 zoom = vec3(800., 450., 1.);      // ce que l'image met au milieu, et de combien elle s'approche

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
vec3 S(vec2 P, float l) { return textureLod(screen, P / vec2(1600., 900.), l).rgb; }

void fragment() {
	vec2 px = vec2(UV.x, 1. - UV.y) * res;           // pixels comptés depuis le bas, comme le balayage
	vec2 s = UV * 2. - 1.;
	vec2 v = s * (1. + vec2(.032, .055) * s.yx * s.yx);
	float py = smoothstep(.0, .55, power), pxx = smoothstep(.0, .18, power);
	v /= vec2(max(pxx, .02), max(py, .006));
	vec2 P = (v * .5 + .5) * vec2(1600., 900.);
	P = zoom.xy + mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * (P - vec2(800., 450.)) / zoom.z;
	float r2 = dot(s, s);
	float edge = smoothstep(1.002, .994, max(abs(v.x), abs(v.y)));
	// une faille déchire quelques lignes autour d'elle
	float row = floor(P.y / 6.), T = floor(time * 10.), t0 = h1(vec2(row, T));
	float near = gate_k < 0. ? 0. : gate_k * exp(-length(P - gate.xy - gate.zw * .5) / 170.);
	vec2 in_pane = step(pane.xy, P) * step(P, pane.xy + pane.zw);
	float bare = 1. - in_pane.x * in_pane.y;
	P.x += (h1(vec2(row, T + 3.)) - .5) * bare * step(pane.z, 0.) * (step(.80, t0) * near * 70. + step(.75, t0) * burst * 160.);
	vec2 ca = s * (.12 + r2 * .45 + burst * 9.);
	vec3 c = vec3(S(P + ca, 0.).r, S(P, 0.).g, S(P - ca, 0.).b);

	// la lampe : une boule de verre
	vec2 q = P - lamp;
	float R = 33., d = length(q);
	vec3 warm = mix(mix(vec3(1., .70, .42), vec3(1.), mono), vec3(1., .13, .08), evil);
	c += warm * (.50 * exp(-max(d - R, 0.) / 15.) + .22 * exp(-max(d - R, 0.) / 75.) + .07 * exp(-max(d - R, 0.) / 250.)) * flick * bare;
	if (d < R + 1. && bare > 0.) {
		float u = clamp(d / R, 0., 1.), lens = 1. - sqrt(max(1. - u * u * .99, 0.));
		vec3 g = vec3(0.), w = vec3(0.);
		for (int i = 0; i < 12; i++) {
			float x = (float(i) + .5) / 12.;
			vec3 k = clamp(1.5 - abs(4. * x - vec3(1., 2., 3.)), 0., 1.);
			g += S(lamp + q * (.55 - lens * (1.1 + .5 * x)), 2.2) * k;
			w += k;
		}
		g /= w;
		vec2 z = q / R, z1 = z - .2 * vec2(sin(time * .6), cos(time * .5)), z2 = z + .3 * vec2(cos(time * .4), sin(time * .7));
		float core = .9 * exp(-dot(z1, z1) * 4.5) + .5 * exp(-dot(z2, z2) * 8.);
		g = g * .7 + mix(vec3(1., .80, .54), vec3(1., .20, .09), evil) * (core * 1.3 + .18) * flick;
		float hi = pow(abs(dot(normalize(q + 1e-3), vec2(-.6, -.8))), 3.);
		g += mix(warm, vec3(1.), .6) * exp(-pow((R - d - 1.2) / 1.5, 2.)) * (.35 + 1.1 * hi);
		g = mix(g, mix(vec3(1., .82, .36), vec3(1., .97, .80), smoothstep(.95, .55, u)), sun);
		if (iris > 0.) {
			vec2 e = z - gaze * .36;
			float open_eye = dot(gaze, gaze), l = length(e);
			g = mix(g, g * mix(.45, .08, mono) + mix(vec3(1., .60, .20), vec3(1., .50, .06), mono) * (.55 + .5 * smoothstep(.62, .30, l)), iris * open_eye * smoothstep(.70, .60, l));
			g = mix(g, vec3(.05, .02, .02), iris * open_eye * smoothstep(.31, .25, l));
			g += vec3(1., .95, .85) * .8 * iris * open_eye * smoothstep(.10, .04, length(e - vec2(-.12, -.14)));
			g = mix(g, vec3(.10, .06, .07), iris * (1. - open_eye) * (.72 + .28 * step(abs(z.y - .10 + .12 * z.x * z.x), .06)));      // paupière close, une fente d'ambre
			g += vec3(1., .58, .20) * (.55 + .12 * sin(time * 1.3)) * iris * (1. - open_eye) * step(abs(z.y - .10 + .12 * z.x * z.x), .045) * smoothstep(.72, .5, abs(z.x));
		}
		if (evil > 0.) {
			vec2 e = z - gaze * .34;
			float lid = dot(gaze, gaze);
			g += vec3(1., .55, .12) * .55 * evil * lid * exp(-pow((length(e / vec2(.62, .74)) - .62) * 4., 2.));
			g = mix(g, vec3(.03, 0., .01), evil * smoothstep(1.12, .86, length(e / vec2(mix(.9, .17, lid), mix(.05, .66, lid)))));
		}
		c = mix(c, g, smoothstep(R + .7, R - .7, d) * (1. - cool * step(P.y, 36.)));      // la barre du haut passe devant l'œil
	}

	if (veil.z > 0.) {                   // le noir des failles avale l'écran par blocs
		vec2 cell = floor(P / vec2(40., 20.));
		float u = dot((cell * vec2(40., 20.)) / vec2(1600., 900.) - .5, veil.xy) + .5, k = h1(cell);
		c = mix(c, h1(cell + 9.) < .035 ? vec3(.26, .08, .36) : vec3(.012, .006, .018), step(1. - veil.z * 1.4, u - k * .4));
	}

	// halo et couleurs
	vec3 b = S(P, 3.) * .3 + S(P, 4.) * .35 + S(P, 5.) * .35;
	c += b * b * .30 + max(b - .45, 0.) * mix(mix(vec3(.62, .22, .08), vec3(.62, .06, .05), evil), vec3(.14, .24, .52), cool * .7 * (1. - evil)) * .5 * (1. - mono);
	c = mix(c, 1. - .3 * exp(-(c - .7) / .3), step(.7, c));
	float l = dot(c, vec3(.3, .59, .11));
	c = mix(vec3(l), c, .84);
	c = mix(c, c * c * (3. - 2. * c), .30);
	c = vec3(.030, .020, .036) + c * (mix(vec3(1., .955, .875), vec3(.93, .97, .98), cool) - vec3(.030, .020, .036));

	if (mono > 0.) { float w = max(c.r, max(c.g, c.b)), grey = 1. - smoothstep(.04, .14, w - min(c.r, min(c.g, c.b))); c = mix(c, vec3(mix(w * w * 1.1, 1.06, smoothstep(.62, .84, w))), mono * grey); }

	// tube : lignes de balayage, triades, bande qui défile
	l = clamp(dot(c, vec3(.3, .59, .11)), 0., 1.);
	float ln = res.x > 700. ? 1. : .5;
	c *= 1. - ln * (.085 - .05 * l) * (1. + cos(px.y * 2.0944));
	float tr = mod(px.x, 3.);
	c *= 1. + ln * .028 * (vec3(tr < 1. ? 1. : 0., tr >= 1. && tr < 2. ? 1. : 0., tr >= 2. ? 1. : 0.) * 3. - 1.);
	c *= 1.12 + .035 * exp(-pow((fract(s.y * .5 + .5 - time * .06) - .5) * 7., 2.));
	c *= 1. - .42 * smoothstep(.75, 2.05, r2);
	c += (h1(px + seed * 61.) - .5) * (.012 + .036 * sqrt(l) * (1. - .6 * l));
	c += vec3(1., .9, .95) * .018 * smoothstep(.9, .0, length(s - vec2(-.55, -.75)));
	c += vec3(1., .92, .85) * (1. - py) * 1.3;
	float st = 1. - smoothstep(.45, 1., power);
	c = mix(c, vec3(h1(floor(px / 2.) + seed * 7. + fract(time) * 91.)) * vec3(.75, .68, .72), st * .75);
	COLOR = vec4(c * edge, 1.);
}
