shader_type canvas_item;
render_mode unshaded;
// Découpe l'image au bord du verre bombé.
void fragment() {
	vec2 s = UV * 2. - 1.;
	vec2 q = abs(s * (1. + vec2(.032, .055) * s.yx * s.yx)) * vec2(800., 450.) - vec2(799., 449.) + 43.;
	float g = length(max(q, 0.)) + min(max(q.x, q.y), 0.) - 43.;
	COLOR = vec4(texture(TEXTURE, UV).rgb, smoothstep(.7, -.7, g / fwidth(g)));
}
