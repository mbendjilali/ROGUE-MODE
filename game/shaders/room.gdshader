shader_type canvas_item;
// La pièce autour du moniteur : une lueur aubergine.
void fragment() {
	float r = length((UV - vec2(.5, .38)) / vec2(.9, .7));
	vec3 a = vec3(.227, .102, .173), b = vec3(.114, .055, .098), c = vec3(.059, .031, .051);
	COLOR = vec4(r < .55 ? mix(a, b, r / .55) : mix(b, c, clamp((r - .55) / .45, 0., 1.)), 1.);
}
