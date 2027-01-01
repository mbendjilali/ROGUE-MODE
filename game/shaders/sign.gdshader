shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le titre, debout parmi les arbres (crossing.gd). Il se défait par blocs quand elle est passée au travers.
uniform sampler2D tex : filter_linear_mipmap;
uniform float there = 1.;                 // 0 : pas encore là, ou déjà défait
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < .5 || h1(floor(UV * vec2(64., 16.))) >= there) { discard; }
	vec3 k = UV.x < .535 ? mix(vec3(1., .80, .36), vec3(1., .42, .16), UV.y) : mix(vec3(.80, .97, 1.), vec3(.30, .62, 1.), UV.y);
	ALBEDO = c.r > .6 ? k : c.rgb;
}
