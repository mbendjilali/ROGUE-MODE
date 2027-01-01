shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le bord d'un niveau (crossing.gd) : la barre de titre d'une fenêtre géante, puis sa tranche, des lignes de code qui s'enfoncent dans le noir.
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 tint;
uniform vec2 size;
uniform float bar;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void fragment() {
	vec2 p = UV * size;
	if (p.y < bar) { ALBEDO = texture(tex, vec2(UV.x, p.y / bar)).rgb; }
	else {
		float d = (p.y - bar) / max(size.y - bar, 1.); vec2 q = p / vec2(190., 34.), id = floor(q); q.x += h1(vec2(id.y, 1.)) * 3.; id = floor(q); vec2 f = fract(q);
		float on = step(.25, h1(id)) * step(f.y, .55) * step(f.x, .35 + .6 * h1(id + 5.));
		ALBEDO = mix(tint * .30, mix(tint * 1.2, vec3(1., .75, .4), step(.9, h1(id + 9.))), on) * mix(.95, .03, smoothstep(0., .9, d));
	}
}
