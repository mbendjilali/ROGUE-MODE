extends SceneTree
## Quatre tableaux de la traversée (docs/PLAN-OUVERTURE.md), au style du jeu : volumes en 536 x 302 points, MODE 4, puis le verre du moniteur.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/traversee/tableaux.gd" -- <dossier de survol.gd> <dossier de sortie> [1234]
const LOW := Vector2i(536, 302)
const TITLE := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
const ARROW := ["X...........", "XX..........", "XoX.........", "XooX........", "XoooX.......", "XooooX......", "XoooooX.....", "XooooooX....", "XoooooooX...", "XooooooooX..", "XoooooXXXXX.", "XooXooX.....", "XoX.XooX....", "XX..XooX....", "X....XooX...", ".....XooX...", "......XX...."]
const SOLID := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D tex2 : filter_linear_mipmap_anisotropic, repeat_disable; uniform float melt = 0.;
uniform int kind = 0; uniform vec3 tint = vec3(1.); uniform vec3 fog = vec3(.02, .025, .075); uniform vec2 far = vec2(20., 60.); uniform float power = 1.; uniform vec3 up_light = vec3(.1, .7, .7); uniform vec3 top_light = vec3(.9, .1, .1); uniform float mono = 0.;
varying vec3 wp; varying vec3 wn;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float d = length(wp - CAMERA_POSITION_WORLD); vec3 c = tint;
	if (kind == 0) { c = max(texture(tex, UV, -.9).rgb, texture(tex2, UV, -.9).rgb); c = pow(c, vec3(.86)) * tint; if (melt > 0.) { vec2 e = abs(UV - .5) * 2.; c = mix(c * power, fog, smoothstep(.45, .98, length(e * vec2(.9, 1.)))) / power; } if (mono > 0.) { float k = dot(c, vec3(.3, .6, .1)); c = vec3(smoothstep(.10, .42, k)) * tint; } }
	else if (kind == 1) {        // une racine : des lignes de commande enroulées, des anneaux de fenêtres
		vec2 q = UV * vec2(14., 3.), id = floor(q), f = fract(q); float one = h1(id);
		c = mix(vec3(.13, .12, .30), vec3(.26, .20, .46), one);
		if (f.y < .22) { c *= .35; } else if (f.y < .42) { c = mix(vec3(.38, .30, .62), vec3(.80, .42, .26), step(.86, one)); }
		else if (fract(f.y * 5.) < .45 && f.x > .12 && f.x < .25 + .6 * h1(id + 7.)) { c = mix(c * 2.0, vec3(.20, .72, .72), step(.78, h1(id + 3.))); }
		vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float rim = pow(1. - abs(dot(v, wn)), 2.5);
		c *= .40 + .75 * max(dot(wn, normalize(vec3(-.5, .35, .7))), 0.); c += up_light * (max(-wn.y, 0.) * .32 + rim * .30) + top_light * max(wn.y, 0.) * .45;
	} else if (kind == 2) {      // la paroi du gouffre : des feuilles et des dossiers empilés, de plus en plus sombres
		vec2 q = UV * vec2(9., 46.); q.x += .5 * mod(floor(q.y), 2.) + .3 * h1(vec2(floor(q.y), 2.)); vec2 id = floor(q), f = fract(q); float one = h1(id);
		c = one > .88 ? vec3(.86, .50, .24) : one > .70 ? vec3(.34, .36, .66) : one > .35 ? vec3(.62, .58, .64) : vec3(.38, .30, .40);
		c *= (.55 + .6 * h1(id + 9.)) * (f.y < .16 ? .3 : 1.) * (f.x < .04 ? .4 : 1.); if (f.y > .45 && f.y < .62 && f.x > .15 && f.x < .7) { c *= .7; }
		c = c * mix(.95, .07, smoothstep(.10, .50, UV.y)) * tint + up_light * smoothstep(.35, 1., UV.y) * .55 * (.4 + .6 * one);
	} else if (kind == 3) {      // la tranche d'une fenêtre : du texte serré
		vec2 q = UV * vec2(90., 5.), id = floor(q); c = tint * (fract(q.y) < .25 ? .35 : h1(id) > .45 ? 1. : .5);
	} else if (kind == 4) {      // un fil, et ce qui court dessus
		float k = pow(max(0., 1. - fract(UV.y * 5. + h1(vec2(tint.x * 9., wp.x * 3.)))), 7.); c = tint * (.28 + 1.5 * k);
	}
	c = mix(c * power, fog, smoothstep(far.x, far.y, d)); ALBEDO = c;
}"
const PAINT := "shader_type canvas_item; render_mode unshaded;
uniform float fall = 0.; uniform vec2 beds = vec2(99999.); uniform float time = 9.; uniform int kind = 0; uniform vec2 star = vec2(800., 150.);
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float b2(vec2 p) { p = floor(p); return fract(p.x * .5 + p.y * p.y * .75); } float bayer(vec2 p) { return b2(p * .5) * .25 + b2(p); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + 1.), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * .5 + noise(p * 2.1 + 7.) * .27 + noise(p * 4.3 + 3.) * .15 + noise(p * 8.7) * .08; }
#include \"res://shaders/meadow.gdshaderinc\"
void fragment() {
	vec2 P = floor(UV * vec2(536., 302.)) * 3. + 1.5; vec3 glow, c = meadow(P, star, glow); float d = bayer(P / 3.);
	if (kind == 1) {             // la faille : l'image du bureau se déchire, et il y a de la terre derrière
		float y = P.y + fall, under = y - 940.;
		float l = dot(c, vec3(.3, .6, .1));
		if (under < 0.) { c = mix(c, vec3(l * 1.05 + .10, l * .16, l * .20 + .03), .88); } else { c *= mix(vec3(1.35, .95, .95), vec3(.75, .72, 1.05), smoothstep(0., 620., under)); }
		float row = floor(P.y / 12.), jag = (h1(vec2(row, 3.)) - .5) * 74. + (h1(vec2(floor(P.y / 36.), 8.)) - .5) * 70.;
		float top = 330., half_ = P.y < top ? -60. : mix(120., 285., smoothstep(top, top + 120., P.y)) + 46. * sin(P.y * .008 + 1.);
		float x = P.x - 830. - 40. * sin(P.y * .006), edge = half_ + jag * (under < 0. ? 1. : .55) - abs(x);
		if (edge > 0.) {
			vec3 deep = mix(vec3(.085, .030, .070), vec3(.020, .025, .075), smoothstep(330., 800., P.y));
			float wall = smoothstep(90., 0., edge + (noise(P * .02) - .5) * 60.); deep += wall * .5 * c * (.35 + .4 * step(.5, d));
			vec2 s = floor(P / vec2(9., 9.)); if (h1(s + 4.) > .991 && P.y > 520.) { deep += vec3(.10, .60, .62) * .7; }
			c = deep;
			if (edge < 15. && under < 30.) { float k = h1(vec2(row, 21.)); c = k < .25 ? vec3(.95, .22, .55) : k < .5 ? vec3(.20, .85, .90) : k < .7 ? vec3(.97, .93, .96) : c; }
		} else if (edge > -150. && under < 40. && h1(vec2(floor(P.x / 48.), row)) > .80 && P.y > top - 60.) { c = mix(c, h1(vec2(row, 5.)) > .5 ? vec3(.85, .16, .50) : vec3(.18, .72, .80), .75); }
		vec2 e = P - star; float a = abs(atan(e.x - 10., e.y)), beam = smoothstep(.20 + (d - .5) * .03, .17, a) * smoothstep(900., 80., length(e)); c += vec3(.95, .14, .08) * beam * .34;
		c += vec3(.9, .10, .05) * exp(-max(length(e) - 40., 0.) / 60.) * .6;
	}
	COLOR = vec4(c, 1.);
}"

class Ink extends Node2D:
	var on: Callable
	func _draw() -> void: on.call(self)

var _from := ""; var _to := ""
var pix: SubViewport; var space: Node3D; var lens: Camera3D; var low: Ink; var top: Ink; var view: SubViewport; var scene: ShaderMaterial; var post: ShaderMaterial; var paint: ColorRect
var _tex := {}

func _init() -> void: _go.call_deferred()

func tex(name_: String) -> Texture2D:
	if name_ not in _tex: var im := Image.load_from_file(_from + "/" + name_ + ".png"); im.generate_mipmaps(); _tex[name_] = ImageTexture.create_from_image(im)
	return _tex[name_]

func _stage() -> void:
	pix = SubViewport.new(); pix.size = LOW; pix.own_world_3d = true; pix.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(pix)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(.02, .025, .075); pix.add_child(env)
	space = Node3D.new(); pix.add_child(space); lens = Camera3D.new(); pix.add_child(lens)
	paint = ColorRect.new(); paint.size = Vector2(LOW); paint.visible = false; var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = PAINT; paint.material = m; pix.add_child(paint)
	low = Ink.new(); low.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; pix.add_child(low)
	view = SubViewport.new(); view.disable_3d = true; view.size = Vector2i(1600, 900); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(view)
	scene = ShaderMaterial.new(); scene.shader = load("res://depths/screen.gdshader"); post = ShaderMaterial.new(); post.shader = load("res://shaders/post.gdshader")
	for q: ShaderMaterial in [scene, null, post]:
		if q == null: top = Ink.new(); view.add_child(top); continue
		var r := ColorRect.new(); r.material = q; r.size = Vector2(1600, 900); view.add_child(r)
	for k: Array in [["relief", pix.get_texture()], ["low", Vector2(LOW)], ["slip", Vector2.ZERO], ["cam", Vector2.ZERO], ["time", 9.0], ["look", Vector2(0, 1)], ["air_tint", Vector3(.3, .8, .9)]]: scene.set_shader_parameter(k[0], k[1])
	for k: Array in [["power", 1.0], ["evil", 0.0], ["iris", 1.0], ["cool", 0.0], ["flick", 0.0], ["burst", 0.0], ["gate_k", -1.0], ["lamp", Vector2(-9000, -9000)], ["res", Vector2(1600, 900)], ["time", 9.0], ["seed", 5.0], ["veil", Vector3.ZERO]]: post.set_shader_parameter(k[0], k[1])

func _her(at: Vector2, tail: Vector2, wild := 1.0) -> void:
	var b := PackedVector2Array(); for i in 7: b.append(at + tail * i / 6.0 + Vector2(sin(i * 1.3) * i * 1.2, 0))
	scene.set_shader_parameter("body", b); scene.set_shader_parameter("wild", wild)

func mat(kind: int, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = SOLID; m.set_shader_parameter("kind", kind)
	for k: String in more: m.set_shader_parameter(k, more[k])
	return m

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, m: Material) -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n := (b - a).cross(d - a).normalized()
	for q: Array in [[a, 0, 0], [b, 1, 0], [c, 1, 1], [a, 0, 0], [c, 1, 1], [d, 0, 1]]: s.set_normal(n); s.set_uv(Vector2(q[1], q[2])); s.add_vertex(q[0])
	var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = m; space.add_child(o)

func tube(line: Array, r0: float, r1: float, m: Material, twist := 0.0) -> void:
	var curve := Curve3D.new(); for i in line.size(): var t: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) * .22; curve.add_point(line[i], -t, t)
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); const A := 18; var all := curve.get_baked_length(); var n := int(all * 3) + 2; var rings := []
	for i in n:
		var t := i / float(n - 1); var p := curve.sample_baked(t * all); var dir := (curve.sample_baked(minf(t * all + .1, all)) - curve.sample_baked(maxf(t * all - .1, 0))).normalized(); var u := dir.cross(Vector3(.2, .1, 1)).normalized(); var w := dir.cross(u)
		var r := lerpf(r0, r1, pow(t, .7)); var ring := []
		for j in A + 1: var g := TAU * j / A + twist * t; var o := u * cos(g) + w * sin(g); ring.append([p + o * r * (1 + .10 * sin(j * 3.0 + i * .5)), o, Vector2(j / float(A), t * all * .30)])
		rings.append(ring)
	for i in n - 1: for j in A: for q: Array in [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i][j], rings[i + 1][j + 1], rings[i + 1][j]]: s.set_normal(q[1]); s.set_uv(q[2]); s.add_vertex(q[0])
	var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = m; space.add_child(o)

## Un curseur, en gros points.
func cursor(on: CanvasItem, at: Vector2, k: float, fill: Color, rim: Color) -> void:
	for y in ARROW.size(): for x in ARROW[y].length(): if ARROW[y][x] != ".": on.draw_rect(Rect2(at + Vector2(x, y) * k, Vector2(k, k)), rim if ARROW[y][x] == "X" else fill)

## Le fil : des points bleus, clairs au milieu.
func thread(a: Vector2, b: Vector2, sag: float, from := 0.0, to := 1.0) -> void:
	for i in 260:
		var t := i / 259.0; if t < from or t > to: continue
		var p := (a.lerp(b, t) + Vector2(sin(t * 9) * 3 * sin(t * PI), sag * sin(t * PI))).floor()
		low.draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color(.10, .35, 1, .10)); low.draw_rect(Rect2(p, Vector2(2, 2)), Color(.25, .62, 1)); if i % 11 < 5: low.draw_rect(Rect2(p, Vector2(1, 1)), Color(.9, 1, 1))

func sparks(c: Vector2, n: int, r: float, a: Color, b: Color, s := 4) -> void:
	var g := RandomNumberGenerator.new(); g.seed = s
	for i in n: var p := (c + Vector2.from_angle(g.randf() * TAU) * r * sqrt(g.randf())).floor(); low.draw_rect(Rect2(p, Vector2.ONE * g.randi_range(1, 3)), a.lerp(b, g.randf()))

func pane(b: Rect2, title: String, body := Color("#eceaf4")) -> void:
	for i in 4: top.draw_rect(b.grow(9 - i * 2), Color(.02, .01, .04, .10))
	top.draw_rect(b.grow(1), Color("#0d0a10")); top.draw_rect(b, body); top.draw_rect(Rect2(b.position, Vector2(b.size.x, 29)), Color("#48434a")); top.draw_rect(Rect2(b.position, Vector2(b.size.x, 2)), Color("#6d666e"))
	for i in 3: top.draw_circle(b.position + Vector2(16 + i * 20, 15), 7, Color("#e2673a") if i == 0 else Color("#8f8890"))
	top.draw_string(TITLE, b.position + Vector2(76, 23), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#f4efe8"))

func say(at: Vector2, t: String, rogue := false) -> void:
	var w := MONO.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 26; var b := Rect2(at - Vector2(w / 2, 40), Vector2(w, 36))
	if rogue: top.draw_rect(b.grow(3), Color("#ff7a3c")); top.draw_rect(b, Color("#1b0c12"))
	else: top.draw_rect(b.grow(3), Color("#16121a")); top.draw_rect(b, Color("#f6efe2")); top.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -4), at + Vector2(9, -4), at + Vector2(0, 8)]), Color("#f6efe2"))
	top.draw_string(MONO, b.position + Vector2(13, 26), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#ffb070") if rogue else Color("#2b1a24"))

func bar() -> void:
	top.draw_rect(Rect2(0, 0, 1600, 36), Color("#2f2b30")); top.draw_rect(Rect2(0, 35, 1600, 1), Color("#16121a")); top.draw_circle(Vector2(38, 18), 8, Color("#e2673a")); top.draw_circle(Vector2(38, 18), 4, Color("#2f2b30"))
	for q: Array in [["Applications", 58], ["Places", 176], ["System", 246]]: top.draw_string(TITLE, Vector2(q[1], 26), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#d9d2c8"))

func see(from: Vector3, to: Vector3, fov: float) -> void: lens.fov = fov; lens.near = .1; lens.far = 400; lens.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < .98 else Vector3.FORWARD)

func set_paint(k: Dictionary) -> void:
	paint.visible = true
	for n: String in k: paint.material.set_shader_parameter(n, k[n])

# ---------- 1. la corbeille est un gouffre ----------
func one() -> void:
	set_paint({kind = 0, fall = 0.0, star = Vector2(1180, 210)}); _her(Vector2(640, 560), Vector2(-50, -8), 0.0); scene.set_shader_parameter("look", Vector2(.8, .3))
	post.set_shader_parameter("lamp", Vector2(1180, 210)); post.set_shader_parameter("flick", 1.0); post.set_shader_parameter("sun", 1.0); post.set_shader_parameter("gaze", Vector2(-.5, .7))
	var inner := SubViewport.new(); inner.size = Vector2i(228, 166); inner.own_world_3d = true; inner.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(inner)
	var was := space; var eye := lens; space = Node3D.new(); inner.add_child(space); lens = Camera3D.new(); inner.add_child(lens)
	var a := 2.9; var b := 2.1; var deep := -26.0; var m := mat(2, {tint = Vector3(1.0, .95, .95), far = Vector2(900, 999), up_light = Vector3(.10, .62, .58)})
	var c := [Vector3(-a, 7, -b), Vector3(a, 7, -b), Vector3(a, 7, b), Vector3(-a, 7, b)]; var down := Vector3(0, deep - 6, 0)
	for i in 4: quad(c[i], c[(i + 1) % 4], c[(i + 1) % 4] + down, c[i] + down, m)
	quad(Vector3(-15, deep - 3, -9.5), Vector3(15, deep - 3, -9.5), Vector3(15, deep - 3, 9.5), Vector3(-15, deep - 3, 9.5), mat(0, {tex = tex("foret0"), tex2 = tex("foret1"), power = 1.5, far = Vector2(900, 999)}))
	see(Vector3(.5, 3.6, .8), Vector3(.1, -20, .1), 68); space = was; lens = eye
	top.on = func(_n: Node2D) -> void:
		for q: Array in [["Work", 92, "#f0a43c"], ["Home", 188, "#ee7a5a"]]: _folder(Vector2(72, q[1]), q[0], Color(q[2]))
		pane(Rect2(150, 90, 330, 210), "Inbox"); for i in 3: top.draw_string(MONO, Vector2(172, 156 + i * 34), ["B&Mo", "Mum", "B&Mo, returns"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#2b1a24")); top.draw_string(MONO, Vector2(366, 156 + i * 34), ["Work", "Home", "Trash"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#8a5a3c"))
		var w := Rect2(770, 290, 684, 527); pane(w, "Trash"); top.draw_texture_rect(inner.get_texture(), Rect2(770, 319, 684, 498), false)
		for i in 5: top.draw_rect(Rect2(770, 319, 684, 498).grow(-i * 4), Color(0, 0, 0, .18 - i * .035), false, 4)
		for q: Array in [[Vector2(900, 420), .30, 84.0], [Vector2(1085, 545), -.5, 46.0], [Vector2(1130, 590), .9, 22.0]]: _letter(q[0], q[1], q[2])
		say(Vector2(640, 510), "It goes down. A lot.")
		cursor(top, Vector2(930, 455), 3, Color.WHITE, Color("#16121a")); bar()

func _folder(p: Vector2, t: String, c: Color) -> void:
	top.draw_rect(Rect2(p - Vector2(24, 20), Vector2(22, 8)), c.darkened(.2)); top.draw_rect(Rect2(p - Vector2(24, 14), Vector2(48, 34)), c); top.draw_rect(Rect2(p - Vector2(24, 14), Vector2(48, 5)), c.lightened(.35))
	top.draw_string(MONO, p + Vector2(-40, 42), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color.WHITE)

func _letter(p: Vector2, turn: float, w: float) -> void:
	top.draw_set_transform(p, turn, Vector2.ONE * w / 60); top.draw_rect(Rect2(-31, -21, 62, 42), Color("#241a2c")); top.draw_rect(Rect2(-30, -20, 60, 40), Color("#efe6d8")); top.draw_polyline(PackedVector2Array([Vector2(-30, -20), Vector2(0, 4), Vector2(30, -20)]), Color("#a8968c"), 3); top.draw_circle(Vector2(0, 4), 5, Color("#c0392b")); top.draw_set_transform(Vector2.ZERO)

# ---------- 2. elle s'accroche au curseur, dans la faille ----------
func two() -> void:
	set_paint({kind = 1, fall = 450.0, star = Vector2(812, 118)}); _her(Vector2(800, 690), Vector2(34, -104)); scene.set_shader_parameter("look", Vector2(-.3, -.9))
	post.set_shader_parameter("lamp", Vector2(812, 118)); post.set_shader_parameter("flick", 1.0); post.set_shader_parameter("iris", 0.0); post.set_shader_parameter("evil", 1.0); post.set_shader_parameter("gaze", Vector2(0, 1))
	low.on = func(_n: Node2D) -> void:
		thread(Vector2(216, 171), Vector2(266, 226), 5); sparks(Vector2(217, 172), 26, 11, Color(.3, .7, 1), Color.WHITE)
		cursor(low, Vector2(203, 142), 2, Color.WHITE, Color(.06, .05, .10))
		sparks(Vector2(330, 176), 30, 26, Color(1, .6, .2), Color(1, .9, .6), 9)
	top.on = func(_n: Node2D) -> void:
		cursor(top, Vector2(1010, 470), 4.5, Color("#ffb13c"), Color("#3a1408"))
		for q: Array in [[Vector2(1000, 760), .5, 50.0], [Vector2(690, 820), -.7, 60.0]]: _letter(q[0], q[1], q[2])
		say(Vector2(930, 650), "do not let go."); say(Vector2(1110, 200), "MODE 4, this is not a door.", true); bar()

# ---------- 3. les racines : le fil se rompt ----------
func three() -> void:
	paint.visible = false; _her(Vector2(880, 560), Vector2(-26, -120)); scene.set_shader_parameter("look", Vector2(.5, .8)); scene.set_shader_parameter("air", 2)
	var near_ := mat(1, {far = Vector2(20, 60)})
	var g := RandomNumberGenerator.new(); g.seed = 21
	tube([Vector3(-11, 13, -3), Vector3(-9, 6, -2), Vector3(-5.5, 1.5, -5), Vector3(-7.5, -6, -6), Vector3(-5, -16, -9), Vector3(-6, -32, -12)], 3.3, .1, near_, 1.5)
	tube([Vector3(11, 14, -6), Vector3(9.5, 6, -5), Vector3(6.5, 0, -7), Vector3(8, -8, -9), Vector3(4.5, -18, -11), Vector3(5, -34, -14)], 3.0, .1, near_, -1.5)
	tube([Vector3(-2, 16, -16), Vector3(1, 7, -15), Vector3(-1.5, -2, -17), Vector3(1, -12, -18), Vector3(0, -34, -20)], 2.4, .1, near_, 1)
	for i in 16:
		var x := g.randf_range(-24, 24); var z := g.randf_range(-34, -9); var r := g.randf_range(.18, .95); var l := []; for k in 6: l.append(Vector3(x + g.randf_range(-2, 2), 16 - k * 9.5, z + g.randf_range(-1.5, 1.5)))
		tube(l, r, .02, near_)
	for q: Array in [[Vector3(-5.9, 2.4, -4.4), 1], [Vector3(-7.2, -4.6, -5.8), 1], [Vector3(7, 1.2, -6.6), -1], [Vector3(7.6, -6.4, -8.6), -1], [Vector3(-5.6, -13, -8), 1]]:      # des fourches
		var p: Vector3 = q[0]; var s: float = q[1]; tube([p, p + Vector3(2.2 * s, -1.6, .8), p + Vector3(3.4 * s, -4.6, .6), p + Vector3(3.3 * s, -9.5, 0), p + Vector3(4.6 * s, -17, -2)], 1.1, .03, near_)
	quad(Vector3(-88, -62, -96), Vector3(88, -62, -96), Vector3(88, -62, 15), Vector3(-88, -62, 15), mat(0, {tex = tex("foret0"), tex2 = tex("foret1"), power = 1.25, melt = 1.0, far = Vector2(70, 190), fog = Vector3(.02, .025, .075)}))
	see(Vector3(0, 7, 13), Vector3(0, -6.5, -4.5), 62)
	low.on = func(_n: Node2D) -> void:
		thread(Vector2(238, 74), Vector2(292, 176), 4, 0, .40); thread(Vector2(238, 74), Vector2(292, 176), 4, .66, 1); sparks(Vector2(268, 130), 46, 20, Color(.3, .75, 1), Color.WHITE); sparks(Vector2(268, 130), 22, 30, Color(1, .6, .2), Color(1, .9, .6), 7)
		cursor(low, Vector2(225, 44), 2, Color.WHITE, Color(.06, .05, .10))
	top.on = func(_n: Node2D) -> void:
		cursor(top, Vector2(830, 385), 4.5, Color("#ffb13c"), Color("#3a1408")); say(Vector2(1010, 530), "i can do it?"); bar()

# ---------- 4. la machine entière, et elle qui tombe dedans ----------
func plate(c: Vector3, w: float, h: float, m: Material, edge: Color) -> void:
	var a := c + Vector3(-w, 0, -h) / 2; var b := c + Vector3(w, 0, -h) / 2; var d := c + Vector3(w, 0, h) / 2; var e := c + Vector3(-w, 0, h) / 2; var t := Vector3(0, -.38, 0); var v := Vector3(edge.r, edge.g, edge.b); var clear := Vector2(900, 999)
	quad(a, b, d, e, m)
	var o := Vector3(0, .02, -.55); quad(a + o, b + o, b + Vector3(0, .02, 0), a + Vector3(0, .02, 0), mat(5, {tint = Vector3(.36, .33, .38), far = clear}))      # sa barre de titre
	for i in 3: var p := a + Vector3(.25 + i * .42, .04, -.42); quad(p, p + Vector3(.28, 0, 0), p + Vector3(.28, 0, .28), p + Vector3(0, 0, .28), mat(5, {tint = Vector3(.95, .42, .22) if i == 0 else Vector3(.66, .62, .68), far = clear}))
	quad(e, d, d + t, e + t, mat(3, {tint = v, far = clear})); quad(a + Vector3(0, 0, -.55), e, e + t, a + t + Vector3(0, 0, -.55), mat(3, {tint = v * .6, far = clear})); quad(b + Vector3(0, 0, -.55), d, d + t, b + t + Vector3(0, 0, -.55), mat(3, {tint = v * .6, far = clear}))

func four() -> void:
	paint.visible = false; _her(Vector2(330, 330), Vector2(-60, -190)); scene.set_shader_parameter("look", Vector2(.35, .9)); var clear := Vector2(900, 999)
	plate(Vector3(0, 0, 0), 12.4, 7.87, mat(0, {tex = tex("foret0"), tex2 = tex("foret1"), power = 1.25, far = clear}), Color(.16, .46, .44))
	plate(Vector3(2.9, -5.0, 2.2), 11, 6.65, mat(0, {tex = tex("city"), tex2 = tex("city"), power = 1.25, far = clear}), Color(.50, .24, .62))
	plate(Vector3(5.8, -10.0, 4.4), 11, 6.85, mat(0, {tex = tex("mine"), tex2 = tex("mine"), power = 1.3, far = clear}), Color(.66, .32, .18))
	plate(Vector3(8.7, -15.0, 6.6), 11, 6.85, mat(0, {tex = tex("boot"), tex2 = tex("boot"), power = 1.0, mono = 1.0, far = clear}), Color(.8, .8, .84))
	var g := RandomNumberGenerator.new(); g.seed = 6
	for k in 3: for i in 15:
		var c := Vector3(2.9 * k, -5.0 * k - .3, 2.2 * k); var p := c + Vector3(g.randf_range(-3, 6), 0, 3.4 + g.randf_range(-.6, .5)); var col: Vector3 = [Vector3(.12, .75, .70), Vector3(.75, .35, .95), Vector3(1.0, .55, .22)][k]
		quad(p, p + Vector3(.05, 0, 0), p + Vector3(.05, -4.7, 0), p + Vector3(0, -4.7, 0), mat(4, {tint = col, far = clear}))
	see(Vector3(-2.2, 15.5, 15.0), Vector3(1.9, -5.4, 1.7), 46)
	low.on = func(_n: Node2D) -> void:
		var r := RandomNumberGenerator.new(); r.seed = 3
		for i in 90: var p := Vector2(r.randi_range(0, 535), r.randi_range(0, 301)); if pix_dark(p): low.draw_rect(Rect2(p, Vector2(1, r.randi_range(2, 7))), Color(.25, .45, .75, r.randf_range(.15, .5)))

func pix_dark(p: Vector2) -> bool: return p.x < 150 or p.y < 30 or p.x < 230 and p.y > 170

func _go() -> void:
	var args := OS.get_cmdline_user_args(); _from = args[0]; _to = args[1]; var which := args[2] if args.size() > 2 else "1234"
	for i in 4:
		if str(i + 1) not in which: continue
		_stage(); low.on = func(_n: Node2D) -> void: pass
		if i == 3: top.on = func(_n: Node2D) -> void: bar()
		[one, two, three, four][i].call(); if i == 3: top.on = func(_n: Node2D) -> void: title()
		for k in 4: low.queue_redraw(); top.queue_redraw(); await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/tableau-%d.png" % [_to, i + 1]); pix.queue_free(); view.queue_free()
	quit()

func title() -> void:
	# les deux moitiés de l'adresse, et l'endroit où chacune tombe
	for q: Array in [["ESS", Vector2(520, 196), Vector2(640, 62), -.35], ["ADDR", Vector2(834, 204), Vector2(790, 62), .3]]:
		for i in 16: var k := i / 15.0; var p: Vector2 = q[2].lerp(q[1], k); top.draw_rect(Rect2(p.snapped(Vector2(3, 3)), Vector2(3, 3) * (1 + int(k * 1.5))), Color(1, .82, .30, .25 + .6 * k))
		top.draw_set_transform(q[1], q[3]); top.draw_rect(Rect2(-29, -15, 58, 30), Color("#2b1a10")); top.draw_rect(Rect2(-27, -13, 54, 26), Color("#ffd04a")); top.draw_string(TITLE, Vector2(-24, 9), q[0], HORIZONTAL_ALIGNMENT_CENTER, 48, 26, Color("#2b1a10")); top.draw_set_transform(Vector2.ZERO)
	top.draw_string(TITLE, Vector2(96, 646), "ROGUE/MODE", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(.02, .02, .06, .8)); top.draw_string(TITLE, Vector2(90, 640), "ROGUE/MODE", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color("#fff6ea")); top.draw_string(TITLE, Vector2(94, 682), "B&Mo", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#ffb13c"))
	for i in 8: top.draw_string(MONO, Vector2(1160, 250 + i * 34), ["a game by", ". . . . . .", "", "world and music", ". . . . . .", "", "in the chair", "you"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#7f95bd") if i % 3 == 0 else Color("#fff6ea"))
	bar()
