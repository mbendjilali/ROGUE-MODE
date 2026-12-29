shader_type canvas_item;
render_mode unshaded;
// La coque du moniteur et le creux moulé qui suit le galbe du verre.
uniform vec3 spill = vec3(1., .604, .333);  // lueur de l'écran sur le plastique, rouge en combat
uniform vec2 size;                      // coque, sans la marge
uniform float margin;                   // place laissée autour pour l'ombre portée
uniform vec4 hollow;                    // creux : x, y, largeur, hauteur

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y);
}
float shell(vec2 p) {                   // rectangle arrondi : 34 en haut, 14 en bas
	vec2 c = p - size * .5;
	float r = c.y < 0. ? 34. : 14.;
	vec2 q = abs(c) - size * .5 + r;
	return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
}
void over(inout vec4 c, vec3 k, float a) { float o = a + c.a * (1. - a); c.rgb = mix(c.rgb * c.a, k, a) / max(o, 1e-4); c.a = o; }
vec3 ramp(float t, vec3 a, vec3 b, vec3 c, float m) { return t < m ? mix(a, b, t / m) : mix(b, c, (t - m) / (1. - m)); }

void fragment() {
	vec2 p = UV * (size + 2. * margin) - margin;
	float d = shell(p), aa = fwidth(p.x) * .7;
	vec4 c = vec4(0.);
	over(c, vec3(0.), .85 * smoothstep(78., -78., shell(p - vec2(0., 40.))));
	over(c, vec3(.173, .149, .133), smoothstep(aa, -aa, shell(p - vec2(0., 4.))));

	// plastique
	vec2 dir = vec2(.139, .990);
	float t = clamp(dot(p - size * .5, dir) / dot(size, dir) + .5, 0., 1.);
	vec3 k = t < .22 ? mix(vec3(.702, .659, .608), vec3(.631, .588, .541), t / .22) : ramp((t - .22) / .78, vec3(.631, .588, .541), vec3(.522, .478, .435), vec3(.369, .333, .302), .513);
	float grain = noise(p * .9) * .5 + noise(p * 1.8 + 9.) * .3 + noise(p * 3.6 + 4.) * .2;
	k *= 1. - clamp(.0575 + .275 * (grain - .5), 0., 1.);
	k = mix(k, vec3(0.), .33 * smoothstep(-3., 3., shell(p - vec2(0., -4.))));
	k = mix(k, vec3(0.), .20 * smoothstep(-2., 2., shell(p - vec2(-3., 0.))));
	k = mix(k, vec3(.847, .804, .749), .33 * smoothstep(-1., 1., shell(p - vec2(2., 0.))));
	k = mix(k, vec3(.914, .878, .831), .67 * smoothstep(-1., 1., shell(p - vec2(0., 2.))));

	// creux : les mêmes contours que le verre, de plus en plus larges
	vec2 u = (p - hollow.xy) / hollow.zw;                       // 0..1 dans le creux, dessiné sur 1700 x 1000
	vec2 s = (u * vec2(1700., 1000.) - vec2(850., 500.)) / vec2(800., 450.);
	vec2 q = abs(s * (1. + vec2(.032, .055) * s.yx * s.yx)) * vec2(800., 450.) - vec2(800., 450.) + 44.;
	float g = length(max(q, 0.)) + min(max(q.x, q.y), 0.) - 44.;
	float ga = fwidth(g) * .7;
	k = mix(k, ramp(clamp(u.y, 0., 1.), vec3(.216, .188, .169), vec3(.427, .388, .353), vec3(.725, .678, .624), .5), smoothstep(48. + ga, 48. - ga, g));
	vec3 deep = ramp(clamp(u.y, 0., 1.), vec3(.078, .063, .055), vec3(.227, .200, .180), vec3(.459, .412, .373), .55);
	deep = mix(deep, spill, .42 * clamp(1. - length(u - vec2(.5, 1.02)) / .62, 0., 1.));
	k = mix(k, deep, smoothstep(40. + ga, 40. - ga, g));
	k = mix(k, vec3(.043, .031, .027), smoothstep(26., 4., g));
	k = mix(k, vec3(.024, .016, .020), smoothstep(5. + ga, 5. - ga, g));
	over(c, k, smoothstep(aa, -aa, d));
	COLOR = c;
}
