shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Le colisée en volume (bowl.gd). COLOR : la couleur, et ce que la face éclaire toute seule. UV : le long du mur, et sa hauteur.
// Rien n'est éclairé ici : la lampe et ses ombres sont ajoutées par scene.gdshaderinc, comme sur la piste.
varying vec3 n;
varying vec4 tint;

float h1(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5); }

void vertex() { n = NORMAL; tint = COLOR; }

void fragment() {
	vec2 w = UV;
	float flat_ = step(.9, n.z);
	float face = mix(.70 + .16 * max(-n.y, 0.) - .16 * max(n.y, 0.) - .07 * n.x, 1., flat_);
	vec2 brick = vec2(w.x / 42. + .5 * mod(floor(w.y / 14.), 2.), w.y / 14.);
	float joint = max(step(fract(brick.x) * 42., 3.), step(fract(brick.y) * 14., 3.)) * (1. - flat_);      // des briques sur les murs
	float worn = step(.86, h1(w / vec2(12., 3.))) * .10 + step(.93, h1(w / 3. + 7.)) * .10;                  // des points usés partout
	face *= mix(1., .62 + .38 * smoothstep(0., 70., w.y), 1. - flat_);      // le pied des murs, plus sombre : le trou se lit à sa paroi
	vec3 c = tint.rgb * mix(face * (1. - .16 * joint) * (1. - worn), 1., tint.a);
	ALBEDO = c;
}
