shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// Les lueurs, ajoutées par paliers tramés : jamais de fumée lisse.
uniform float now;
varying vec3 at;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float b2(vec2 g) { g = floor(g); return fract(g.x * .5 + g.y * g.y * .75); }
float bayer(vec2 g) { return b2(g * .5) * .25 + b2(g); }
void vertex() { at = VERTEX; }
void fragment() {
	float k = UV.x > 2. ? 1. : max(0., 1. - length(UV)); if (UV.x <= 2.) { k *= k; }
	k = floor(k * COLOR.a * 14. + bayer(floor(FRAGCOORD.xy))) / 14.;
	ALBEDO = COLOR.rgb * k * .8;
}
