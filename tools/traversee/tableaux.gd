extends SceneTree
## Cinq tableaux de la traversée (docs/STORYBOARD.md) : les décors de vues.gd, MODE 4, puis le verre du moniteur.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/traversee/tableaux.gd" -- <dossier de vues.gd> <dossier de sortie> [12345]
const LOW := Vector2i(536, 302)
const TITLE := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
const ARROW := ["X...........", "XX..........", "XoX.........", "XooX........", "XoooX.......", "XooooX......", "XoooooX.....", "XooooooX....", "XoooooooX...", "XooooooooX..", "XoooooXXXXX.", "XooXooX.....", "XoX.XooX....", "XX..XooX....", "X....XooX...", ".....XooX...", "......XX...."]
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
var pix: SubViewport; var back: TextureRect; var low: Ink; var top: Ink; var view: SubViewport; var scene: ShaderMaterial; var post: ShaderMaterial; var paint: ColorRect
var _tex := {}

func _init() -> void: _go.call_deferred()

func tex(name_: String) -> Texture2D:
	if name_ not in _tex: var im := Image.load_from_file(_from + "/" + name_ + ".png"); im.generate_mipmaps(); _tex[name_] = ImageTexture.create_from_image(im)
	return _tex[name_]

func _stage() -> void:
	pix = SubViewport.new(); pix.size = LOW; pix.own_world_3d = true; pix.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(pix)
	back = TextureRect.new(); back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; pix.add_child(back)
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

func set_paint(k: Dictionary) -> void:
	paint.visible = true
	for n: String in k: paint.material.set_shader_parameter(n, k[n])

func photo(name_: String) -> void: paint.visible = false; back.texture = tex(name_)

func _letter(p: Vector2, turn: float, w: float, wet := false) -> void:
	top.draw_set_transform(p, turn, Vector2.ONE * w / 60); top.draw_rect(Rect2(-32, -22, 64, 44), Color("#16242c") if wet else Color("#241a2c")); top.draw_rect(Rect2(-30, -20, 60, 40), Color("#bfe6d8") if wet else Color("#efe6d8")); top.draw_polyline(PackedVector2Array([Vector2(-30, -20), Vector2(0, 4), Vector2(30, -20)]), Color("#5c9c98") if wet else Color("#a8968c"), 3)
	if not wet: top.draw_circle(Vector2(0, 4), 5, Color("#c0392b"))
	top.draw_set_transform(Vector2.ZERO)

func _folder(p: Vector2, t: String, c: Color, turn: float) -> void:
	top.draw_set_transform(p, turn, Vector2.ONE * 1.3); top.draw_rect(Rect2(-26, -22, 52, 44), Color("#16121a")); top.draw_rect(Rect2(-24, -20, 22, 8), c.darkened(.2)); top.draw_rect(Rect2(-24, -14, 48, 34), c); top.draw_rect(Rect2(-24, -14, 48, 5), c.lightened(.35))
	top.draw_string(MONO, Vector2(-40, 42), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color.WHITE); top.draw_set_transform(Vector2.ZERO)

## Une petite fenêtre de travers, avec quelques lignes.
func slip(at: Vector2, turn: float, size: Vector2, title: String, lines: Array, k := 1.0, body := Color("#eceaf4")) -> void:
	top.draw_set_transform(at, turn, Vector2.ONE * k); pane(Rect2(-size / 2, size), title, body)
	for i in lines.size(): top.draw_string(MONO, Vector2(-size.x / 2 + 18, -size.y / 2 + 62 + i * 30), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#2b1a24"))
	top.draw_set_transform(Vector2.ZERO)

# ---------- 1. la corbeille est un gouffre, et quelque chose répond ----------
func one() -> void:
	set_paint({kind = 0, fall = 0.0, star = Vector2(1430, 150)}); _her(Vector2(262, 480), Vector2(-4, -2), 0.0); scene.set_shader_parameter("look", Vector2(.95, .3))
	post.set_shader_parameter("lamp", Vector2(1430, 150)); post.set_shader_parameter("flick", 1.0); post.set_shader_parameter("sun", 1.0); post.set_shader_parameter("gaze", Vector2(-.8, .5))
	top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top.on = func(_n: Node2D) -> void:
		top.draw_set_transform(Vector2(850, 490), -.045, Vector2.ONE)
		var w := Rect2(-520, -365, 1040, 730); pane(w, "Trash"); var src := Vector2(536, 302); var body := Rect2(-520, -336, 1040, 701); var cut := src.y * body.size.x / body.size.y
		top.draw_texture_rect_region(tex("v_corbeille"), body, Rect2((src.x - cut) / 2, 0, cut, src.y))
		for i in 6: top.draw_rect(body.grow(-i * 5), Color(0, 0, 0, .30 - i * .05), false, 5)
		top.draw_set_transform(Vector2.ZERO)
		_folder(Vector2(372, 222), "Work", Color("#f0a43c"), .5); _folder(Vector2(232, 700), "Home", Color("#ee7a5a"), -.3)
		slip(Vector2(1330, 700), .42, Vector2(330, 190), "Inbox", ["B&Mo      Work", "Mum       Home", "returns   Trash"])
		for q: Array in [[Vector2(560, 330), .30, 90.0], [Vector2(700, 410), -.5, 62.0], [Vector2(770, 470), .9, 36.0]]: _letter(q[0], q[1], q[2])
		for i in 9: top.draw_circle(Vector2(872 + sin(i * 1.1) * 9, 560 + i * 17), 15 - i, Color(.5, 1, .9, .20 - i * .018))
		for i in 5: top.draw_circle(Vector2(880, 520), 92 - i * 13, Color(.55, 1, .9, .06))
		_letter(Vector2(880, 520), -.16, 118, true); for q: Array in [[848, 566], [900, 574], [884, 590]]: top.draw_rect(Rect2(q[0], q[1], 5, 12), Color("#8fe0e8"))
		say(Vector2(300, 400), "It goes down. Something comes up."); cursor(top, Vector2(596, 352), 3, Color.WHITE, Color("#16121a")); bar()

# ---------- 2. derrière l'écran ----------
func two() -> void:
	photo("v_dessous"); _her(Vector2(1065, 690), Vector2(20, 110)); scene.set_shader_parameter("look", Vector2(-.6, -.8)); _red(Vector2(-9000, -9000))
	low.on = func(_n: Node2D) -> void:
		_halo(Vector2(355, 229), 34); thread(Vector2(330, 120), Vector2(354, 224), 6); cursor(low, Vector2(318, 84), 3, Color.WHITE, Color(.06, .05, .10)); sparks(Vector2(329, 118), 30, 12, Color(.3, .7, 1), Color.WHITE)
	top.on = func(_n: Node2D) -> void:
		slip(Vector2(1330, 560), .20, Vector2(360, 150), "MODE 4, test 31", ["Good morning!", "You have 3 letters."], 1.0, Color("#d8c8a4"))
		slip(Vector2(1395, 740), .27, Vector2(360, 150), "MODE 4, test 12", ["Good morning!", "You have 3 letters."], .92, Color("#b8a888"))
		_letter(Vector2(610, 720), -.7, 70.0); _letter(Vector2(480, 560), .5, 54.0); say(Vector2(925, 660), "i said that this morning.")

## Une lueur bleue, en points tramés, pour qu'on la trouve tout de suite.
func _halo(c: Vector2, r: float) -> void:
	for y in range(-int(r), int(r)): for x in range(-int(r), int(r)):
		var d := Vector2(x, y).length() / r; if d < 1 and float((x * 3 + y * 5) % 8 + 8) / 8 - 1 < 1 - d * .9: low.draw_rect(Rect2(c.floor() + Vector2(x, y), Vector2.ONE), Color(.16, .42, 1, .55 * (1 - d)))

func _red(at: Vector2) -> void: post.set_shader_parameter("lamp", at); post.set_shader_parameter("iris", 0.0); post.set_shader_parameter("evil", 1.0); post.set_shader_parameter("flick", 0.0)

# ---------- 3. le fil se rompt, devant l'arbre qui tient le bureau ----------
func three() -> void:
	photo("v_fil"); _her(Vector2(1030, 400), Vector2(-16, -90)); scene.set_shader_parameter("look", Vector2(-.6, -.6))
	low.on = func(_n: Node2D) -> void:
		for i in 200:      # le jour rouge du bureau déchiré
			var y := i * 1.0; for x in range(int(428 - y * .22), int(446 + y * .28)): if (x * 7 + int(y) * 5) % 9 < 3 - int(y / 75): low.draw_rect(Rect2(x, y, 1, 1), Color(1, .28, .16, .55))
		thread(Vector2(436, 22), Vector2(344, 126), 5, 0, .42); _halo(Vector2(343, 133), 30); thread(Vector2(436, 22), Vector2(344, 126), 5, .66, 1); cursor(low, Vector2(430, 2), 2, Color.WHITE, Color(.06, .05, .10))
		sparks(Vector2(388, 80), 60, 24, Color(.3, .75, 1), Color.WHITE); sparks(Vector2(388, 80), 46, 38, Color(1, .6, .2), Color(1, .9, .6), 7)
	top.on = func(_n: Node2D) -> void:
		for i in 7: cursor(top, Vector2(1164 + i * 20, 236 - i * 24), 22, Color(1, .6, .2, .05), Color(1, .5, .1, .05))
		cursor(top, Vector2(1164, 236), 22, Color("#ffb13c"), Color("#3a1408"))
		say(Vector2(880, 372), "i can do it?"); say(Vector2(330, 200), "Let me free your hand.", true)

# ---------- 4. la machine entière ----------
func four() -> void:
	photo("v_machine"); _her(Vector2(806, 170), Vector2(-20, -150)); scene.set_shader_parameter("look", Vector2(.1, .95))
	low.on = func(_n: Node2D) -> void:
		_halo(Vector2(268, 57), 44); for i in 56: low.draw_rect(Rect2(268 - i / 8 + sin(i * .5) * 1.5, 52 - i, 2, 1), Color(.3, .7, 1, .9 - i * .016))
		for q: Array in [[Vector2(96, 22), -1], [Vector2(440, 62), 1]]:
			for i in 30: var p: Vector2 = Vector2(268, 2).lerp(q[0], i / 29.0) + Vector2(0, -14 * sin(i / 29.0 * PI)); low.draw_rect(Rect2(p.floor(), Vector2(2, 2)), Color(1, .82, .30, .2 + i * .027))
	top.on = func(_n: Node2D) -> void:
		for q: Array in [["ESS", Vector2(290, 66), -.35], ["ADDR", Vector2(1322, 188), .3]]:
			for i in 4: top.draw_circle(q[1], 52 - i * 9, Color(1, .85, .35, .10))
			top.draw_set_transform(q[1], q[2], Vector2.ONE * 1.3); top.draw_rect(Rect2(-29, -15, 58, 30), Color("#2b1a10")); top.draw_rect(Rect2(-27, -13, 54, 26), Color("#ffd04a")); top.draw_string(TITLE, Vector2(-24, 9), q[0], HORIZONTAL_ALIGNMENT_CENTER, 48, 26, Color("#2b1a10")); top.draw_set_transform(Vector2.ZERO)

# ---------- 5. la plongée, par le titre ----------
func five() -> void:
	photo("v_plongee"); _her(Vector2(752, 556), Vector2(30, -150)); scene.set_shader_parameter("look", Vector2(.1, .9))
	low.on = func(_n: Node2D) -> void:
		_halo(Vector2(250, 186), 36); thread(Vector2(276, 90), Vector2(252, 176), 0)
		var g := RandomNumberGenerator.new(); g.seed = 8; var c := Vector2(252, 180)
		for i in 130: var d := Vector2.from_angle(g.randf() * TAU); var r := g.randf_range(130, 300); low.draw_line(c + d * r, c + d * (r + g.randf_range(6, 26)), Color(.75, .9, 1, g.randf_range(.15, .55)))
	top.on = func(_n: Node2D) -> void:
		slip(Vector2(250, 640), .13, Vector2(290, 130), "a game by", [". . . . . . . ."]); slip(Vector2(1120, 130), .13, Vector2(290, 130), "world and music", [". . . . . . . ."], .85); slip(Vector2(1180, 760), .13, Vector2(250, 130), "in the chair", ["you"])

func _go() -> void:
	var args := OS.get_cmdline_user_args(); _from = args[0]; _to = args[1]; var which := args[2] if args.size() > 2 else "12345"
	for i in 5:
		if str(i + 1) not in which: continue
		_stage(); low.on = func(_n: Node2D) -> void: pass
		[one, two, three, four, five][i].call()
		for k in 4: low.queue_redraw(); top.queue_redraw(); await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/tableau-%d.png" % [_to, i + 1]); pix.queue_free(); view.queue_free()
	quit()
