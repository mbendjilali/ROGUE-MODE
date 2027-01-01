extends SceneTree
## La vraie forêt (forest.gd) et, dessous, les vrais niveaux des profondeurs (depths/), dans une seule scène, filmés par une caméra libre.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/traversee/vues.gd" -- <dossier absolu> [noms, séparés par des virgules] [photo du bureau, pour dessous : 44_choix.png de playthrough.gd]
const TIMES := 4                          # points calculés par point gardé, dans chaque sens : sans cela les feuilles grésillent
const CITY := ["city", Vector3(-1200, -900, -5200), 5.2]
const MINE := ["mine", Vector3(-1200, -900, -13500), 5.2]
const JAIL := ["boot", Vector3(-1200, -900, -21500), 5.2]
## œil, cible, ouverture, roulis en degrés ; puis les niveaux du dessous : lieu, coin, échelle
const VIEWS := {
	machine = [Vector3(5250, 10900, 4300), Vector3(5150, 6900, -430), 84.0, 0.0, [["lip", "THREAD FOREST", -5400, 15800, 6300, 0, 2400, Color("#2f4fb0")], ["city", Vector3(-4400, 5600, -3000), 8.0, 8250], ["lip", "UPTIME", -7000, 17000, 8250, -3000, 2200, Color("#a8328c")], ["mine", Vector3(-4600, 3300, -6800), 8.0]], 6300.0, 1],
	plongee = [Vector3(5350, 4150, 1750), Vector3(5060, 3420, 0), 96.0, 13.0, [["city", Vector3(-1230, -1330, -4200), 5.2], ["sign", Vector3(5080, 3560, 660), 2350.0]]],
	fil = [Vector3(5500, 5900, 760), Vector3(5060, 3300, 640), 78.0, 3.0, [["roof", 2300.0, Vector2(5100, 3300)], ["city", Vector3(900, 800, -3000), 4.0]], 99999.0, 0, Color(.055, .16, .30)],
	corbeille = [Vector3(5100, 4300, 9400), Vector3(5100, 3500, 0), 74.0, -7.0, [["well", Vector2(5100, 3700), Vector2(3000, 2000), 9000.0, 3300.0], ["city", Vector3(900, 800, -3000), 4.0]]],
	dessous = [Vector3(20350, 420, 900), Vector3(19950, 20, 4300), 92.0, 14.0, [["under", Vector2(20000, 0), 4300.0]], 99999.0, 0, Color(.01, .01, .03)]}
const BACK := "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D tex : filter_linear_mipmap;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void fragment() {
	vec2 p = UV * vec2(1600., 900.); float row = floor(p.y / 14.), y = (p.y - 470.) / 330.;
	float jag = (h1(vec2(row, 3.)) - .5) * 130. + (h1(vec2(floor(p.y / 60.), 8.)) - .5) * 120., open = 190. * (1. - y * y) + jag - abs(p.x - 800. - 90. * sin(y * 2.));
	vec2 w = vec2(1. - UV.x, UV.y); if (w.x > .66 && w.x < .885 && w.y > .765 && w.y < .96) { w.x = .63; }      // elle n'est plus sur le bureau
	vec3 c = texture(tex, w).rgb; c = mix(c, vec3(dot(c, vec3(.3, .6, .1))), .15) * (.75 + .25 * step(.5, fract(p.x / 6.)) * step(.5, fract(p.y / 6.)));
	if (abs(y) < 1. && open > 0.) { vec2 e = p - vec2(800., 470.); float l = length(e * vec2(1., 1.)); c = vec3(.16, .01, .03) + vec3(1., .12, .06) * exp(-l / 150.);
		if (l < 120.) { float slit = abs(e.x) - 24. * (1. - e.y * e.y / 11000.); c = slit < 0. ? vec3(.05, 0., .01) : mix(vec3(1., .45, .16), vec3(.85, .06, .05), l / 120.); } if (open < 12.) { c = vec3(1., .95, .9); } }
	else if (abs(y) < 1.1 && open > -190. && h1(vec2(floor(p.x / 52.), row)) > .72) { c = h1(vec2(row, floor(p.x / 52.))) > .5 ? vec3(.95, .22, .60) : vec3(.25, .85, .92); }
	ALBEDO = c;
}"
const LIP := "shader_type spatial; render_mode unshaded, cull_disabled;
uniform sampler2D tex : filter_linear_mipmap; uniform vec3 tint; uniform vec2 size; uniform float bar;
float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void fragment() {
	vec2 p = UV * size; if (p.y < bar) { ALBEDO = texture(tex, vec2(UV.x, p.y / bar)).rgb; }
	else { float d = (p.y - bar) / (size.y - bar); vec2 q = p / vec2(190., 34.), id = floor(q); q.x += h1(vec2(id.y, 1.)) * 3.; id = floor(q); vec2 f = fract(q); float on = step(.25, h1(id)) * step(f.y, .55) * step(f.x, .35 + .6 * h1(id + 5.));
		ALBEDO = mix(tint * .30, mix(tint * 1.2, vec3(1., .75, .4), step(.9, h1(id + 9.))), on) * mix(.95, .03, smoothstep(0., .9, d)); }
}"
var levels := {}
var places: Array = []                    # gardés : sans cela, ce qui peint leurs images disparaît avec eux

func _init() -> void: _go.call_deferred()

static func flip(p: Vector3) -> Vector3: return Vector3(p.x, -p.y, p.z)

## Un lieu des profondeurs, posé dans la scène : sa lumière se calcule dans son propre repère.
func level(into: Node, q: Array) -> Node3D:
	var ink := SubViewport.new(); ink.disable_3d = true; ink.size = Vector2i(DepthPaint.HALF.x * 2, DepthPaint.HALF.y); ink.render_target_update_mode = SubViewport.UPDATE_ONCE; root.add_child(ink)
	var p: DepthPlace = load("res://depths/%s.gd" % q[0]).new(); places.append(p); p.paint = DepthPaint.new(); p.root = Node3D.new(); ink.add_child(p.paint); into.add_child(p.root)
	var code: String = load("res://depths/relief.gdshader").code
	code = code.replace("at.y = -at.y;", "at.y = -at.y; at = (at - org) / big;").replace("uniform float now;", "uniform float now; uniform vec3 org; uniform float big;").replace("[40]", "[90]").replace("	vec2 pix = floor", "	if (at.y > cut) { discard; }\n	vec2 pix = floor").replace("ALBEDO = clamp(c,", "ALBEDO = clamp(c * 1.35,").replace("uniform vec3 org;", "uniform vec3 org; uniform float cut;")
	p.solid = ShaderMaterial.new(); p.solid.shader = Shader.new(); p.solid.shader.code = code; p.light = ShaderMaterial.new(); p.light.shader = load("res://depths/glow.gdshader")
	p.basics(); p.tiles(); p.build(); p.done(); p.time = 9; p.live(0)
	p.root.position = flip(q[1]); p.root.scale = Vector3.ONE * q[2]
	for k: String in p.mood: var v: Variant = p.mood[k]; p.solid.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)
	var la := PackedVector4Array(); var li := PackedVector4Array()
	for l: Array in p.lamps.slice(0, 90): la.append(Vector4(l[0].x, l[0].y, l[0].z, l[1])); li.append(Vector4(l[2].r, l[2].g, l[2].b, l[2].a))
	var n := la.size(); la.resize(90); li.resize(90)
	for k: Array in [["atlas", ink.get_texture()], ["half_size", Vector2(DepthPaint.HALF)], ["now", 9.0], ["org", q[1]], ["big", q[2]], ["cut", (q[3] - q[1].y) / q[2] if q.size() > 3 else 99999.0], ["nl", n], ["lamp_at", la], ["lamp_is", li], ["ns", 0], ["nb", 0], ["her_at", Vector2(-9999, -9999)], ["over_", 1.0]]: p.solid.set_shader_parameter(k[0], k[1])
	return p.root

## Le bord d'un niveau : la barre de titre d'une fenêtre géante, puis sa tranche, qui descend dans le noir.
func lip(into: Node, t: String, x0: float, x1: float, y: float, z: float, tall: float, tint: Color) -> Node3D:
	var ink := SubViewport.new(); ink.disable_3d = true; ink.size = Vector2i(4096, 128); ink.render_target_update_mode = SubViewport.UPDATE_ONCE; root.add_child(ink)
	var n := Node2D.new(); ink.add_child(n); n.draw.connect(func() -> void:
		n.draw_rect(Rect2(0, 0, 4096, 128), tint); n.draw_rect(Rect2(0, 0, 4096, 8), tint.lightened(.6)); n.draw_rect(Rect2(0, 118, 4096, 10), tint.darkened(.5))
		for k in 24: n.draw_rect(Rect2(0, 22 + k * 4, 4096, 1), tint.darkened(.12))
		for i in 3: n.draw_rect(Rect2(3900 - i * 110, 26, 76, 76), Color("#e2673a") if i == 0 else tint.lightened(.45)); n.draw_rect(Rect2(3912 - i * 110, 38, 52, 52), tint.darkened(.35))
		n.draw_string(load("res://fonts/Jersey10.woff2"), Vector2(2048 - 700, 106), t, HORIZONTAL_ALIGNMENT_CENTER, 1400, 124, Color.WHITE))
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in [[x0, 0], [x1, 0], [x1, 1], [x0, 0], [x1, 1], [x0, 1]]: s.set_uv(Vector2((c[0] - x0) / (x1 - x0), c[1])); s.add_vertex(flip(Vector3(c[0], y, z - c[1] * tall)))
	var o := MeshInstance3D.new(); o.mesh = s.commit(); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = LIP; o.material_override = m
	for k: Array in [["tex", ink.get_texture()], ["tint", Vector3(tint.r, tint.g, tint.b)], ["size", Vector2(x1 - x0, tall)], ["bar", (x1 - x0) / 32.0]]: m.set_shader_parameter(k[0], k[1])
	into.add_child(o); return o

## Des boîtes au hasard : [centre, demi-tailles, couleur] ; une seule surface.
const BOX := "shader_type spatial; render_mode unshaded, cull_disabled;
uniform vec3 up = vec3(.10, .34, .42); uniform vec3 fog = vec3(.02, .03, .09); uniform vec2 far = vec2(2500., 9000.); uniform vec3 key = vec3(.5, .45, .6); uniform vec2 deep = vec2(-9e5, -8e5);
varying vec3 wp; varying vec3 wn; float h1(vec2 p) { vec3 a = fract(p.xyx * .1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec2 q = UV, id = floor(q / vec2(9., 7.)), f = fract(q / vec2(9., 7.)); vec3 c = COLOR.rgb;
	if (UV2.x > .5) { vec2 e = min(q, UV2 - q); if (min(e.x, e.y) < 3.) { c *= 1.35; } else if (UV2.x > 60. && q.y > 14. && f.y < .36 && f.x < .9 && h1(vec2(id.y, UV2.x)) * UV2.x > q.x) { c *= .62; } if (length((q - vec2(UV2.x * .5, UV2.y * .5)) / vec2(3., 1.)) < 3.2 && COLOR.a < .5) { c = vec3(.86, .74, .42); } }
	vec3 L = key * (.35 + .65 * max(dot(wn, normalize(vec3(-.4, -.6, .5))), 0.)) + up * (max(-wn.z, 0.) * 1.5 + .35 * (1. - abs(wn.z)));
	c *= L * 1.9; c *= mix(.10, 1., smoothstep(deep.x, deep.y, wp.z));
	ALBEDO = mix(c, fog, smoothstep(far.x, far.y, length(wp - CAMERA_POSITION_WORLD)));
}"
func boxes(into: Node, all: Array, set_ := {}) -> Node3D:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in all:
		var c: Vector3 = flip(b[0]); var h: Vector3 = b[1]; var turn := Basis.from_euler(b[3]) if b.size() > 3 else Basis.IDENTITY
		for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			var u := Vector3(0, 1, 0) if absf(n.x) > .5 else Vector3(1, 0, 0); var v := Vector3(0, 0, -1) if absf(n.z) < .5 else Vector3(0, -1, 0); var k := Vector2(absf(u.dot(h)), absf(v.dot(h))); var unit: float = b[4] if b.size() > 4 else 4.0
			for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
				s.set_normal(turn * n); s.set_color(b[2]); s.set_uv((Vector2(q[0], q[1]) + Vector2.ONE) * k / unit); s.set_uv2(k * 2 / unit); s.add_vertex(c + turn * (n * h + u * k.x * q[0] + v * k.y * q[1]))
	var o := MeshInstance3D.new(); o.mesh = s.commit(); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = BOX; o.material_override = m
	for k: String in set_: m.set_shader_parameter(k, set_[k])
	into.add_child(o); return o

const PAPERS := [Color("#6a5a48"), Color("#8a6a3c"), Color("#4a4468"), Color("#39405e"), Color("#7a4a3c"), Color("#9a9080"), Color("#3c5a5e")]
## Le dessous du bureau : la terre est faite de vieux dossiers, et les racines pendent jusqu'à init.
func roof(into: Node, z: float, c: Vector2) -> Node3D:
	var g := RandomNumberGenerator.new(); g.seed = 7; var all := [[Vector3(c.x, c.y, z + 600), Vector3(9000, 9000, 300), Color("#2c2436")]]
	for i in 9000:
		var p := c + Vector2(g.randf_range(-5200, 5200), -9000 + 12600 * g.randf()); var low := 260 * sin(p.x * .0011 + 1) * sin(p.y * .0013) + 420 * pow(g.randf(), 5) + 900 * exp(-pow(p.distance_to(Vector2(5100, 3300)) / 620, 2)); var k := g.randf_range(50, 150)
		all.append([Vector3(p.x, p.y, z + 300 - low * .9 - g.randf() * 120), Vector3(k, k * g.randf_range(.5, 1), g.randf_range(20, 110)), PAPERS[g.randi() % PAPERS.size()], Vector3(g.randf_range(-.25, .25), g.randf_range(-.25, .25), g.randf() * 3)])
	for i in 46:                                       # les racines : une file de petites fenêtres, qui va de la terre à la cime
		var a := i * 2.4; var out := 300 + 2300 * sqrt(i / 46.0); var from := Vector3(5100 + cos(a) * out, 3300 + sin(a) * out, z + 200); var to := Vector3(5100 + cos(a) * (120 + out * .10), 3300 + sin(a) * (120 + out * .10), 430) if i < 26 else from + Vector3(g.randf_range(-260, 260), g.randf_range(-260, 260), -g.randf_range(500, 1250))
		var wide := g.randf_range(26, 60); var n := int(from.distance_to(to) / 26); var tone: Color = [Color("#3a3060"), Color("#33406a"), Color("#4f3a5c")][i % 3]
		for j in n:
			var t := j / float(n); var p := from.lerp(to, t) + Vector3(cos(a + t * 5), sin(a + t * 6), 0) * 120 * sin(t * PI); var r := wide * (1 - .55 * t)
			all.append([p, Vector3(r, r, 17), tone.lightened(.25 * g.randf()) if g.randf() > .06 else Color("#35c8d0"), Vector3(sin(t * 9 + i) * .3, cos(t * 8 + i) * .3, j * .22)])
	return boxes(into, all, {up = Vector3(.14, .42, .46), far = Vector2(1500, 8500), fog = Vector3(.055, .16, .30)})

## Le puits de la corbeille : des tiroirs sur quatre murs, et beaucoup sont restés ouverts.
func well(into: Node, c: Vector2, half: Vector2, z1: float, z0: float) -> Node3D:
	var g := RandomNumberGenerator.new(); g.seed = 11; var all := []; const W := 420.0; const H := 300.0
	for side in 4:
		var n: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][side]; var u := Vector2(-n.y, n.x); var reach := half.x if side % 2 == 0 else half.y; var off := half.y if side % 2 == 0 else half.x; var m := int(ceil(reach * 2 / W))
		for r in int((z1 - z0) / H): for i in m:
			var open_: float = 0.0 if g.randf() < .55 else g.randf_range(80, 620) * (1 if g.randf() > .2 else 1.4); var q: Vector2 = c - n * (off - open_ / 2 + 60) + u * ((i + .5) * W - m * W / 2); var z := z1 - (r + .5) * H; var tone: Color = [Color("#5c5480"), Color("#4c5a8c"), Color("#6a5078"), Color("#46486e")][g.randi() % 4]
			var size := Vector3(W / 2 - 9, open_ / 2 + 60, H / 2 - 9) if side % 2 == 0 else Vector3(open_ / 2 + 60, W / 2 - 9, H / 2 - 9); all.append([Vector3(q.x, q.y, z), size, Color(tone, .2), Vector3.ZERO, 6.0])
			if open_ > 120: for k in 5: var e: Vector2 = q + n * (open_ * .5 * g.randf_range(-.6, .8)) + u * g.randf_range(-120, 120); all.append([Vector3(e.x, e.y, z + H / 2 + 20), Vector3(90, 8, 90) if side % 2 == 0 else Vector3(8, 90, 90), [Color("#f2ecd8"), Color("#d8a850"), Color("#c8d4f0")][k % 3], Vector3(g.randf_range(-.3, .3), g.randf_range(-.3, .3), 0)])
	for i in 70: var t := g.randf(); all.append([Vector3(c.x + g.randf_range(-.8, .8) * half.x, c.y + g.randf_range(-.8, .8) * half.y, lerpf(z1 - 1500, 900, t)), Vector3(110, 80, 3), Color("#f4eedc") if i % 4 else Color("#e0a848"), Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf() * 3), 3.0])
	return boxes(into, all, {up = Vector3(.06, .22, .28), key = Vector3(.80, .70, .84), far = Vector2(40000, 50000), deep = Vector2(z0 - 3600, z1 - 1600)})

func picture(into: Node, tex: Texture2D, a: Vector3, u: Vector3, v: Vector3, code: String) -> Node3D:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: s.set_uv(c); s.add_vertex(flip(a + u * c.x + v * c.y))
	var o := MeshInstance3D.new(); o.mesh = s.commit(); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = code; o.material_override = m; m.set_shader_parameter("tex", tex); into.add_child(o); return o

## Le titre, debout parmi les arbres : les cimes passent devant.
func sign(into: Node, c: Vector3, wide: float) -> Node3D:
	var ink := SubViewport.new(); ink.disable_3d = true; ink.transparent_bg = true; ink.size = Vector2i(2048, 512); ink.render_target_update_mode = SubViewport.UPDATE_ONCE; root.add_child(ink)
	var n := Node2D.new(); ink.add_child(n); n.draw.connect(func() -> void:
		var font: Font = load("res://fonts/Jersey10.woff2")
		for i in 9: n.draw_string(font, Vector2(14 + i * 2, 372 + i * 3), "ROGUE/MODE", HORIZONTAL_ALIGNMENT_CENTER, 2000, 470, Color("#1a1030"))
		n.draw_string(font, Vector2(14, 366), "ROGUE/MODE", HORIZONTAL_ALIGNMENT_CENTER, 2000, 470, Color.WHITE))
	var b: Basis = (into.lens as Camera3D).global_transform.basis; var u := b.x * wide; var v := -(b.y * .75 + b.z * .66) * wide / 4
	return picture(into, ink.get_texture(), c - flip(u) / 2 - flip(v) / 2, flip(u), flip(v), "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D tex : filter_linear_mipmap; void fragment() { vec4 c = texture(tex, UV); if (c.a < .5) { discard; } float x = UV.x; vec3 k = x < .535 ? mix(vec3(1., .80, .36), vec3(1., .42, .16), UV.y) : mix(vec3(.80, .97, 1.), vec3(.30, .62, 1.), UV.y); ALBEDO = c.r > .6 ? k : c.rgb; }")

## Le bureau vu par derrière, déchiré, au bout d'un puits de terre : chaque couche est une version d'avant.
func under(into: Node, c: Vector2, z: float) -> Node3D:
	var all := []; var g := RandomNumberGenerator.new(); g.seed = 5; var half := Vector2(2450, 1560)
	for r in 46:
		var h := z + 60 - r * 120.0; var t := r / 46.0; var tone: Color = [Color("#7a5a44"), Color("#4f5a86"), Color("#8a6a58"), Color("#5c4a7c"), Color("#3e6a70")][(r / 5) % 5]
		for side in 4:
			var n: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][side]; var u := Vector2(-n.y, n.x); var reach := half.x if side % 2 == 0 else half.y; var off := half.y if side % 2 == 0 else half.x; var x := -reach - 200
			while x < reach + 200:
				var w := g.randf_range(110, 420); var out := g.randf_range(40, 260) * (.35 + t) + (420 * g.randf() if g.randf() > .9 else 0.0); var q: Vector2 = c - n * (off + 200 - out) + u * (x + w / 2)
				all.append([Vector3(q.x, q.y, h), Vector3(w / 2 - 5, 200, 52) if side % 2 == 0 else Vector3(200, w / 2 - 5, 52), tone.lerp(Color("#d8c8a8") if g.randf() > .8 else tone.darkened(.4), g.randf() * .7), Vector3(0, 0, g.randf_range(-.05, .05)), 5.0]); x += w
	var o := boxes(into, all, {key = Vector3(.50, .42, .62), up = Vector3(.16, .12, .22), fog = Vector3(.01, .01, .03), far = Vector2(9000, 20000), deep = Vector2(700, 4300)})
	var im := Image.load_from_file(OS.get_cmdline_user_args()[2]); im.generate_mipmaps()
	o.add_child(picture(into, ImageTexture.create_from_image(im), Vector3(c.x + half.x + 250, c.y - half.y - 60, z), Vector3(-half.x * 2 - 500, 0, 0), Vector3(0, half.y * 2 + 120, 0), BACK).duplicate()); return o

func _go() -> void:
	var args := OS.get_cmdline_user_args(); var to := args[0]
	var main: Control = load("res://main.tscn").instantiate(); main.records_path = ""; root.add_child(main)
	main.set_process(false); main.start_world()
	var w: World = main.world; var f: SubViewport = main.get_node("Forest"); var m: ShaderMaterial = f.paper
	w.time = 9; main.realm.follow(0, Vector2(800, 450), true); f.look(Vector2.ZERO); f.size = Vector2i(536, 302) * TIMES; f.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var open := Shader.new(); open.code = m.shader.code.replace("if (is.x > 14.5 && is.x < 15.5) {", "if (is.x > 14.5 && is.x < 15.5) { discard;").replace("	bool steps =", "	if (at.y > cut) { discard; }\n	bool steps =").replace("void fragment()", "uniform float cut = 99999.;\nvoid fragment()"); m.shader = open      # UPTIME peint au fond de la Chute : retiré, le vrai est dessous
	for name_: String in (args[1].split(",") if args.size() > 1 else VIEWS.keys()):
		var q: Array = VIEWS[name_]; var l: Camera3D = f.lens
		for k: Node in levels.values(): k.queue_free()
		levels.clear()
		for z: Array in q[4]: levels[z] = callv(z[0], [f] + z.slice(1)) if z[0] in ["lip", "roof", "well", "under", "sign"] else level(f, z)
		for side in ([-1, 1] if q.size() > 6 and q[6] else []): var twin: Node3D = f.root.duplicate(); twin.position.x += side * 10400; f.root.get_parent().add_child(twin); levels[side] = twin      # la carte s'arrête là : au loin, la forêt continue
		if l.environment == null: l.environment = Environment.new()
		l.environment.background_mode = Environment.BG_COLOR; l.environment.background_color = q[7] if q.size() > 7 else Color(.02, .03, .08)
		m.set_shader_parameter("cut", q[5] if q.size() > 5 else 99999.0)
		l.projection = Camera3D.PROJECTION_PERSPECTIVE; l.keep_aspect = Camera3D.KEEP_WIDTH; l.fov = q[2]; l.near = 10; l.far = 60000
		l.look_at_from_position(flip(q[0]), flip(q[1]), Vector3(0, 0, 1) if absf((flip(q[1]) - flip(q[0])).normalized().z) < .96 else Vector3(0, 1, 0)); l.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(q[3]))
		for k: Array in [["cam", Vector2.ZERO], ["nb", 0], ["np", 0], ["ns", 0], ["nt", 0], ["rise", 0.0], ["eye_x", q[0].x], ["her_at", Vector2(-999, -999)], ["ambient", Vector3(.42, .50, .74)]]: m.set_shader_parameter(k[0], k[1])
		var all := PackedVector4Array(); all.resize(4); m.set_shader_parameter("hush", all)
		var sum: Image
		for pass_ in 2:
			var at := PackedVector4Array(); var what := PackedVector4Array(); var z := PackedFloat32Array()
			for p: World.Lamp in w.lamps.slice(pass_ * 10, pass_ * 10 + 10): at.append(Vector4(p.at.x, p.at.y, p.r * 1.15, 1.25)); what.append(Vector4(0, 10, 0, 0)); z.append(w.ground(p.at) + 170)
			m.set_shader_parameter("nl", at.size()); at.resize(10); what.resize(10); z.resize(10)
			for k: Array in [["light", at], ["light_is", what], ["light_z", z]]: m.set_shader_parameter(k[0], k[1])
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw
			var im := f.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			if not sum: sum = im; continue
			var x := sum.get_data(); var y := im.get_data()
			for i in x.size(): if y[i] > x[i]: x[i] = y[i]
			sum = Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGB8, x)
		sum.shrink_x2(); sum.shrink_x2(); sum.save_png("%s/v_%s.png" % [to, name_])
	quit()
