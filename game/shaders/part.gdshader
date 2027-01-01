shader_type canvas_item;
render_mode unshaded;
// Les pièces du bandeau : 0 touche, 1 logement creux, 2 molette de volume, 3 voyant.
uniform vec2 size;
uniform float margin = 16.;
uniform int kind = 0;
uniform float value = 0.;               // touche enfoncée, position de la molette, ou voyant éteint
uniform float radius = 4.;

float box(vec2 p, float grow) {
	vec2 q = abs(p - size * .5) - size * .5 - grow + radius + grow;
	return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - radius - grow;
}
void over(inout vec4 c, vec3 k, float a) { float o = a + c.a * (1. - a); c.rgb = mix(c.rgb * c.a, k, a) / max(o, 1e-4); c.a = o; }

void fragment() {
	vec2 p = UV * (size + 2. * margin) - margin;
	float aa = fwidth(p.x) * .7;
	vec4 c = vec4(0.);
	if (kind == 0) {
		bool on = value > .5;
		p.y -= on ? 4. : 0.;
		float y = clamp(p.y / size.y, 0., 1.), d = box(p, 0.);
		if (!on) { over(c, vec3(0.), .47 * smoothstep(5., -5., box(p - vec2(0., 7.), 0.))); }
		over(c, vec3(.357, .322, .290), smoothstep(aa, -aa, box(p - vec2(0., on ? 1. : 5.), 1.)));
		over(c, vec3(.165, .141, .125), smoothstep(aa, -aa, box(p, 2.)));
		vec3 k = on ? mix(vec3(.576, .533, .486), vec3(.647, .604, .553), y) : mix(vec3(.741, .698, .647), vec3(.596, .553, .506), y);
		if (on) { k = mix(k, vec3(0.), .33 * smoothstep(-4., 3., box(p - vec2(0., 2.), 0.))); }
		else {
			k = mix(k, vec3(0.), .13 * smoothstep(-aa, aa, box(p + vec2(0., 2.), 0.)));
			k = mix(k, vec3(.894, .859, .816), smoothstep(-aa, aa, box(p - vec2(0., 1.), 0.)));
		}
		over(c, k, smoothstep(aa, -aa, d));
	} else if (kind == 1 || kind == 2) {
		float y = clamp(p.y / size.y, 0., 1.);
		over(c, vec3(.812, .769, .714), .33 * smoothstep(aa, -aa, box(p - vec2(0., 1.), 3.)));
		over(c, vec3(.165, .141, .125), smoothstep(aa, -aa, box(p, 2.)));
		vec3 k;
		if (kind == 1) {
			k = mix(vec3(.071, .039, .047), vec3(.114, .063, .067), y);
			k *= 1. - smoothstep(-9., 6., box(p - vec2(0., 3.), 0.));
		} else {
			float x = mod(p.x, 7.);
			k = x < 3. ? vec3(.106, .090, .078) : (x < 6. ? vec3(.290, .259, .231) : vec3(.165, .141, .125));
			k *= 1. - .67 * smoothstep(8., 2., p.y);
			k *= 1. - .53 * smoothstep(size.y - 8., size.y - 2., p.y);
			float t = abs(p.x - 2.5 - value * (size.x - 5.)) - 2.5;
			k = mix(k + vec3(.925, .416, .200) * .28 * smoothstep(7., 0., t), vec3(.925, .416, .200), smoothstep(aa, -aa, t));
		}
		over(c, k, smoothstep(aa, -aa, box(p, 0.)));
	} else {
		float d = length(p - size * .5) - size.x * .5;
		over(c, vec3(1., .478, .235), .6 * (1. - value) * smoothstep(13., -2., d) * smoothstep(13., 0., d));
		over(c, vec3(.165, .141, .125), smoothstep(aa, -aa, d - 2.));
		over(c, mix(vec3(1., .478, .235), vec3(.23, .12, .09), value), smoothstep(aa, -aa, d));
	}
	COLOR = c;
}
