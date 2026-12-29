shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Sol de l'arène (prototype) : le faisceau ennemi et les ombres. Clair = danger, sombre = abri.
uniform vec2 lamp;
uniform float beam;                     // direction du faisceau
uniform float cone;                     // demi-angle
uniform float glow;                     // 0 quand la lampe est éteinte
uniform int nb;
uniform vec4 box[14];                   // ce qui fait de l'ombre : centre, demi-taille
uniform vec2 info[14];                  // hauteur t, inclinaison

// Même règle que Fight._blocks, avec un bord adouci.
float shade(vec2 P, vec4 b, vec2 f) {
	float c = cos(-f.y), s = sin(-f.y);
	mat2 turn = mat2(vec2(c, s), vec2(-s, c));
	vec2 l = turn * (lamp - b.xy), d = turn * (P - b.xy) - l;
	d += vec2(equal(d, vec2(0.))) * 1e-4;
	vec2 u = (-b.zw - l) / d, v = (b.zw - l) / d;
	vec2 lo = min(u, v), hi = max(u, v);
	float a = max(max(lo.x, lo.y), 1. / (1. + f.x)), e = min(min(hi.x, hi.y), 1.);
	return smoothstep(-3., 3., (e - a) * length(d));
}

void fragment() {
	vec2 P = UV * vec2(1600., 900.);
	vec2 D = P - lamp;
	float d = length(D);
	float off = abs(mod(atan(D.y, D.x) - beam + PI, TAU) - PI);
	float L = smoothstep(6., -6., (off - cone) * d) * glow;
	for (int i = 0; i < nb; i++) { L *= 1. - shade(P, box[i], info[i]); }
	vec2 g = abs(fract((P - vec2(0., 36.)) / 48.) - .5);
	float line = smoothstep(.47, .5, max(g.x, g.y));
	vec3 dark = mix(vec3(.150, .092, .205), vec3(.200, .125, .270), line);
	vec3 bright = mix(vec3(.96, .66, .40), vec3(.78, .40, .30), smoothstep(150., 1500., d)) * (1. - .12 * line);
	vec3 c = mix(dark, bright, L);
	vec2 e = min(P - vec2(0., 36.), vec2(1600., 900.) - P);
	c *= .72 + .28 * smoothstep(0., 60., min(e.x, e.y));
	COLOR = vec4(c, 1.);
}
