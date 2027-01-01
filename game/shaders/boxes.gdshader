shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le dessous du bureau (crossing.gd) : des milliers de boîtes, une seule forme répétée. Dossiers, tiroirs, lettres, racines.
// INSTANCE_CUSTOM : demi-tailles, puis combien d'unités fait un de ses points. Opacité de la couleur sous ,5 : un tiroir, avec sa poignée ; au-dessus de ,98 : ce qui luit.
uniform vec3 up = vec3(.10, .34, .42);    // la lueur qui vient d'en bas
uniform vec3 key = vec3(.50, .45, .60);
uniform vec3 fog = vec3(.02, .03, .09);
uniform vec2 far = vec2(2500., 9000.);
varying vec3 wp;
varying flat vec3 wn;
varying flat vec2 size;
varying vec2 q;
varying flat vec4 tone;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void vertex() {
	vec3 h = INSTANCE_CUSTOM.xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * (NORMAL / h));
	vec2 k = abs(NORMAL.x) > .5 ? h.yz : abs(NORMAL.y) > .5 ? h.xz : h.xy;
	size = 2. * k / INSTANCE_CUSTOM.w; q = (UV * 2.) * k / INSTANCE_CUSTOM.w; tone = COLOR;
}
void fragment() {
	vec2 id = floor(q / vec2(9., 7.)), f = fract(q / vec2(9., 7.)); vec3 c = tone.rgb;
	vec2 e = min(q, size - q);
	if (min(e.x, e.y) < 3.) { c *= 1.35; }
	else if (size.x > 60. && q.y > 14. && f.y < .36 && f.x < .9 && h1(vec2(id.y, floor(size.x))) * size.x > q.x) { c *= .62; }      // des lignes d'écriture
	if (tone.a < .5 && length((q - size * .5) / vec2(3., 1.)) < 3.2) { c = vec3(.86, .74, .42); }
	vec3 L = key * (.35 + .65 * max(dot(wn, normalize(vec3(-.4, -.6, .5))), 0.)) + up * (max(-wn.z, 0.) * 1.5 + .35 * (1. - abs(wn.z)));
	if (tone.a < .98) { c *= L * 1.9; }
	ALBEDO = mix(c, fog, smoothstep(far.x, far.y, length(wp - CAMERA_POSITION_WORLD)));
}
