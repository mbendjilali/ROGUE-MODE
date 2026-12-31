shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Peint ROGUE paroxysmique comme le reste du jeu : des points de 3 unités, cinq tons par matière, une trame là où ils se touchent, un contour.
uniform sampler2D raw : filter_nearest, repeat_disable;
uniform vec2 size;
uniform float shape = 0.;                 // 1 : la silhouette seule
uniform float now = 0.;

float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .5) * .25 + b2(g); }
vec3 hex(int c) { return vec3(float(c >> 16 & 255), float(c >> 8 & 255), float(c & 255)) / 255.; }
vec3 five(int k, int a, int b, int c, int d, int e) { return hex(k < 1 ? a : k < 2 ? b : k < 3 ? c : k < 4 ? d : e); }
vec4 at(vec2 g) { return texelFetch(raw, ivec2(clamp(g, vec2(0.), size - 1.)), 0); }

void fragment() {
	vec2 g = floor(UV * size); vec4 q = at(g); int id = int(q.g * 16. + .5); float by = bayer(g) - .5; vec3 c;
	int k = int(clamp(floor(q.r * 5. + by * .55), 0., 4.));
	if (id == 0) { c = five(int(q.r * 4. + .1 + by * .9), 0x08040a, 0x1c0610, 0x360a16, 0x52101c, 0x52101c); if (h1(floor(g / 2.) + floor(now * 3.)) > .9985) { c = hex(0xff8a3c); } }
	else if (id == 2) { c = five(k, 0x4a2a34, 0x8c6a68, 0xd8c4b0, 0xfff4dc, 0xffffff); }
	else if (id == 3) { c = five(k, 0x14131c, 0x2a2a3a, 0x4c5068, 0x7c86a4, 0xb8c4dc); }
	else if (id == 4) { c = five(k, 0x22060f, 0x4a0c1a, 0x861824, 0xc22c30, 0xf2604a); }
	else if (id == 5) { c = five(k, 0x14020a, 0x3a0612, 0x74101c, 0xb01c24, 0xe0483a); }
	else if (id == 6) { c = five(k, 0x14020a, 0xb4500c, 0xf08a1c, 0xffb83c, 0xffe89a); }
	else if (id == 7) { c = five(k, 0x74101c, 0xb04038, 0xe08a70, 0xffd8c0, 0xffffff); }
	else if (id == 8) { c = five(k, 0x3a0a10, 0x8a2410, 0xd8560e, 0xff9424, 0xffcc58); }
	else if (id == 9) { c = five(k, 0x3a1420, 0x74303a, 0xb06860, 0xe4ac94, 0xffe4cc); }
	else { c = hex(0xffb83c); }
	if (id > 0 && id != 10) {                // le contour : là où il s'arrête, et là où une forme passe devant une autre
		float gap = 0.; bool out_ = false; for (int i = 0; i < 4; i++) { vec4 o = at(g + (i < 2 ? vec2(float(i) * 2. - 1., 0.) : vec2(0., float(i) * 2. - 5.))); out_ = out_ || o.g < .03; gap = max(gap, o.b - q.b); }
		if (out_ || gap > .035) { c = id == 2 ? hex(0x4a2a34) : hex(0x10040a); }
	}
	if (shape > .5) { c = id == 0 ? hex(0x08040a) : id == 6 || id == 10 ? hex(0xffb83c) : hex(0xa81c24); }
	COLOR = vec4(c, 1.);
}
