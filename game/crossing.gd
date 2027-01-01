class_name Crossing extends Node3D
## Ce qu'il y a sous le bureau, en volume, dans la même scène que la vraie forêt (forest.gd) : le bureau vu de dessous, le puits
## des vieux courriers, les racines d'init, puis le logiciel entier vu de très haut, et la plongée jusqu'à la clairière où la
## forêt commence. Ici le décor et la caméra, rien d'autre : desktop.gd dit où l'on en est, desktop_view.gd le montre.
## Repère de la carte : x à l'est, y au sud, z vers le haut. flip() passe à celui de Godot.

const TIMES := 2                         # points calculés par point gardé, dans chaque sens : sans cela, les feuilles grésillent
const DEEP := 3000.0                     # hauteur d'un tronçon du puits
const SLOTS := 5
const HALF := Vector2(2600, 1700)        # demi-largeurs du puits
const MID := Vector2(5100, 5600)         # il débouche au sud d'init
const LOOP := 12000.0                    # dans le puits, l'œil ne bouge pas : c'est le puits qui monte
const PACE := 3.0                        # unités par pixel de chute
const ROOF := 2300.0
const LID := 3300.0                      # le bureau, au-dessus de l'œil, au départ
const PAPERS := [Color("#6a5a48"), Color("#8a6a3c"), Color("#4a4468"), Color("#39405e"), Color("#7a4a3c"), Color("#9a9080"), Color("#3c5a5e")]
const LABELS: Array[String] = ["OLD VERSIONS", "SENT", "RETURNED", "DRAFTS", "DELETED", "NEVER SENT"]      # dans l'ordre où on les passe, chacune une fois
const BAR := Color("#ffc65a")

class Pose:
	var eye := Vector3.ZERO              # repère de Godot
	var turn := Basis.IDENTITY
	var tall := 1.0                      # hauteur de l'image, à une unité de l'œil
	var off := Vector2.ZERO              # de combien elle est décalée

var forest: SubViewport
var slip := Vector2(3, 3)
var ready_ := false
var _well := Node3D.new()
var _slots: Array[Node3D] = []
var _kinds: Array = []                   # par sorte : des modèles de tronçon
var _labels: Array[Texture2D] = []
var _lid: MeshInstance3D                 # le bureau, vu de dessous
var _roof := Node3D.new()
var _below := Node3D.new()               # les bords de la forêt, UPTIME, la mine
var _twins := Node3D.new()
var _north := Node3D.new()
var _sign: MeshInstance3D
var _places: Array = []                  # gardés : sans cela, ce qui peint leurs images disparaît avec eux
var _sky: Environment
var _cube: ArrayMesh
var _gone := 0.0                         # hauteur déjà parcourue dans le puits
var _turned := 0                         # tronçons déjà recyclés
var _home := Vector2.ZERO                # le coin de l'écran, à l'arrivée
var _shift := 0.0                        # en sortant, tout est redescendu d'autant : le puits débouche juste au-dessus des arbres
var _open := false
var halves: Array[Vector2] = []          # où tombent les deux moitiés de l'adresse : leur vraie place dans la forêt
var _seen := false                       # on a la photo du bureau
var _far := false                        # les lampes montrées : celles d'init, puis celles de la clairière
var _lamps: Array = []
var _ground: Callable

static func flip(p: Vector3) -> Vector3: return Vector3(p.x, -p.y, p.z)
static func aim(eye: Vector3, to: Vector3, wide: float, roll := 0.0) -> Pose:
	var p := Pose.new(); p.eye = flip(eye); p.tall = 2 * tan(deg_to_rad(wide) / 2) * 302 / 536.0
	var d := (flip(to) - p.eye).normalized()
	p.turn = Basis.looking_at(d, Vector3(0, 0, 1) if absf(d.z) < .96 else Vector3(0, 1, 0)) * Basis(Vector3(0, 0, 1), deg_to_rad(roll)); return p
static func between(a: Pose, b: Pose, k: float) -> Pose:
	var p := Pose.new(); p.eye = a.eye.lerp(b.eye, k); p.turn = Basis(a.turn.get_rotation_quaternion().slerp(b.turn.get_rotation_quaternion(), k)); p.tall = lerpf(a.tall, b.tall, k); p.off = a.off.lerp(b.off, k); return p

# ---------- construire ----------

## La forêt est déjà plantée. home : le coin de l'écran là où elle atterrira.
func build(f: SubViewport, home: Vector2, w: World) -> void:
	halves.clear()
	for id: String in ["host", "tail"]: halves.append(w.zones.filter(func(z: World.Zone) -> bool: return z.piece == id)[0].goal)
	forest = f; _lamps = w.lamps; _ground = w.ground; _home = home; _sky = (f.get_child(0) as WorldEnvironment).environment
	_cube = _unit()
	for n: Node3D in [_well, _roof, _below, _twins, _north]: add_child(n)
	for s in LABELS: _labels.append(_bar(s, Color("#3a3358"), false))
	for k in 3: _kinds.append([_segment(k, 3 + k), _segment(k, 30 + k)])
	for i in SLOTS: var n := Node3D.new(); _well.add_child(n); _slots.append(n)
	_lid = _plate(Vector3(HALF.x + 250, -HALF.y - 120, 0), Vector3(-HALF.x * 2 - 500, 0, 0), Vector3(0, HALF.y * 2 + 240, 0), preload("res://shaders/behind.gdshader")); _well.add_child(_lid)
	_roof.add_child(_ceiling())
	_lip("THREAD FOREST", -5400, 15800, 6300, 0, 2400, Color("#2f4fb0")); _level("city", Vector3(-4400, 5600, -3000), 8.0, 8250)
	_lip("UPTIME", -7000, 17000, 8250, -3000, 2200, Color("#a8328c")); _level("mine", Vector3(-4600, 3300, -6800), 8.0, -1e6)
	for side: int in [-1, 1]: var twin: Node3D = forest.root.duplicate(); twin.position.x = side * 11400; _twins.add_child(twin)      # la carte s'arrête là ; au loin, la forêt continue
	for side: int in [-1, 0]: var twin: Node3D = forest.root.duplicate(); twin.position = Vector3(side * 11400, 7600, 0); _north.add_child(twin)
	_title(); ready_ = true; restart()

## Le puits tout entier, au départ.
func restart() -> void:
	_gone = 0; _turned = 0; _shift = 0; _open = false; _far = false; lights(Vector2(5100, 3300)); _well.position.z = 0
	for i in SLOTS: _fill(i, 0, i)

func _unit() -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array()
	for s: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var a := Vector3(0, 1, 0) if absf(s.x) > .5 else Vector3(1, 0, 0); var b := Vector3(0, 0, -1) if absf(s.z) < .5 else Vector3(0, -1, 0)
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(s + a * (q.x * 2 - 1) + b * (q.y * 2 - 1)); n.append(s); u.append(q)
	var all := []; all.resize(Mesh.ARRAY_MAX); all[Mesh.ARRAY_VERTEX] = v; all[Mesh.ARRAY_NORMAL] = n; all[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all); return m

## Des boîtes : [centre, demi-tailles, couleur, rotation, unités par point].
func _boxes(all: Array, set_: Dictionary) -> MultiMeshInstance3D:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; m.mesh = _cube; m.instance_count = all.size()
	var raw := PackedFloat32Array(); raw.resize(all.size() * 20); var i := 0
	for b: Array in all:
		var h: Vector3 = b[1]; var t: Basis = Basis.from_euler(b[3]) if b.size() > 3 and b[3] else Basis.IDENTITY; var c: Color = b[2]; var p := flip(b[0])
		var x := t.x * h.x; var y := t.y * h.y; var z := t.z * h.z
		raw[i] = x.x; raw[i + 1] = y.x; raw[i + 2] = z.x; raw[i + 3] = p.x; raw[i + 4] = x.y; raw[i + 5] = y.y; raw[i + 6] = z.y; raw[i + 7] = p.y; raw[i + 8] = x.z; raw[i + 9] = y.z; raw[i + 10] = z.z; raw[i + 11] = p.z
		raw[i + 12] = c.r; raw[i + 13] = c.g; raw[i + 14] = c.b; raw[i + 15] = c.a; raw[i + 16] = h.x; raw[i + 17] = h.y; raw[i + 18] = h.z; raw[i + 19] = b[4] if b.size() > 4 else 4.0; i += 20
	m.buffer = raw
	var o := MultiMeshInstance3D.new(); o.multimesh = m; o.extra_cull_margin = 500; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/boxes.gdshader"); o.material_override = s
	for k: String in set_: s.set_shader_parameter(k, set_[k])
	return o

## Un tronçon du puits, 3000 de haut, milieu en 0, sommet à z = 0. 0 : des couches d'anciennes versions ; 1 : des tiroirs ; 2 : des tiroirs que les racines ont ouverts.
func _segment(kind: int, seed_: int) -> MultiMeshInstance3D:
	var g := RandomNumberGenerator.new(); g.seed = seed_; var all := []; var high: float = [120.0, 300.0, 300.0][kind]
	for side in 4:
		var n: Vector2 = [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)][side]; var u := Vector2(-n.y, n.x); var along := side % 2 == 0; var reach := HALF.x if along else HALF.y; var off := HALF.y if along else HALF.x
		for r in int(DEEP / high):
			var z := -(r + .5) * high; var x := -reach - 200; var tone: Color = [Color("#7a5a44"), Color("#4f5a86"), Color("#8a6a58"), Color("#5c4a7c"), Color("#3e6a70")][(r / 5) % 5]
			while x < reach + 200:
				if kind == 0:
					var w := g.randf_range(110, 420); var out := g.randf_range(40, 200) + (420 * g.randf() if g.randf() > .9 else 0.0); var q := -n * (off + 200 - out) + u * (x + w / 2)
					all.append([Vector3(q.x, q.y, z), Vector3(w / 2 - 5, 200, 52) if along else Vector3(200, w / 2 - 5, 52), tone.lerp(Color("#d8c8a8") if g.randf() > .8 else tone.darkened(.4), g.randf() * .7), Vector3(0, 0, g.randf_range(-.05, .05)), 5.0]); x += w
					continue
				var open_: float = 0.0 if g.randf() < (.55 if kind == 1 else .35) else g.randf_range(80, 620) * (1 if g.randf() > .2 else 1.4)
				if side == 2: open_ = minf(open_, 120)                 # la caméra est contre ce mur-là
				var p := -n * (off - open_ / 2 + 60) + u * (x + 210)
				var c: Color = [Color("#5c5480"), Color("#4c5a8c"), Color("#6a5078"), Color("#46486e")][g.randi() % 4]; var lean := Vector3.ZERO if kind == 1 or g.randf() < .6 else Vector3(g.randf_range(-.12, .12), g.randf_range(-.12, .12), g.randf_range(-.16, .16))
				all.append([Vector3(p.x, p.y, z), Vector3(201, open_ / 2 + 60, 141) if along else Vector3(open_ / 2 + 60, 201, 141), Color(c, .2), lean, 6.0])
				if open_ > 120: for k in 5: var e := p + n * (open_ * .5 * g.randf_range(-.6, .8)) + u * g.randf_range(-120, 120); all.append([Vector3(e.x, e.y, z + 170), Vector3(90, 8, 90) if along else Vector3(8, 90, 90), [Color("#f2ecd8"), Color("#d8a850"), Color("#c8d4f0")][k % 3], Vector3(g.randf_range(-.3, .3), g.randf_range(-.3, .3), 0)])
				x += 420
	for i in [10, 16, 22][kind]: all.append([Vector3(g.randf_range(-.8, .8) * HALF.x, g.randf_range(-.8, .1) * HALF.y, -DEEP * g.randf()), Vector3(110, 80, 3), Color("#f4eedc") if i % 4 else Color("#e0a848"), Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf() * 3), 3.0])      # des lettres, en l'air
	if kind == 2: for i in 9:
		var a := i * 2.4; var r := Vector2(cos(a) * HALF.x * .92, sin(a) * HALF.y * .92); if r.y > 400: r.y = -r.y
		for j in 90: var t := j / 90.0; var w := 70 + 26 * sin(i * 3.1); all.append([Vector3(r.x + 210 * sin(t * TAU + i), r.y + 150 * cos(t * TAU + i * 2), -DEEP * t), Vector3(w, w, 20), Color("#35c8d0") if g.randf() < .07 else [Color("#3a3060"), Color("#33406a"), Color("#4f3a5c")][i % 3].lightened(.25 * g.randf()), Vector3(sin(t * TAU + i) * .3, cos(t * TAU + i) * .3, j * .22)])
	return _boxes(all, [{key = Vector3(.66, .52, .66), up = Vector3(.20, .12, .24)}, {key = Vector3(.72, .64, .80), up = Vector3(.08, .20, .30)}, {key = Vector3(.50, .56, .74), up = Vector3(.10, .44, .48)}][kind].merged({fog = Vector3(.03, .035, .10), far = Vector2(3200, 9800)}))

## Un tronçon, à la hauteur `down` tronçons sous l'œil, et l'étiquette qui le nomme.
func _fill(slot: int, kind: int, number: int) -> void:
	var n := _slots[slot]
	for c in n.get_children(): n.remove_child(c); c.queue_free()
	var o: MultiMeshInstance3D = _kinds[kind][number % 2].duplicate(); n.add_child(o)
	n.position = Vector3(MID.x, -MID.y, LOOP + DEEP * (1 - number)); n.set_meta("number", number)
	if number % 5 == 1: _name(n, LABELS[mini(number / 5, LABELS.size() - 1)])

func _name(n: Node3D, t: String) -> void:
	var tex := _labels[LABELS.find(t)]; var w := HALF.x * 1.5; var o := _plate(Vector3(-w / 2, -HALF.y + 660, -700), Vector3(w, 0, 0), Vector3(0, 90, -w / 8), preload("res://shaders/lip.gdshader"))
	for k: Array in [["tex", tex], ["size", Vector2(w, w / 8)], ["bar", w / 8 + 1], ["tint", Vector3.ONE]]: o.material_override.set_shader_parameter(k[0], k[1])
	n.add_child(o)

func _plate(a: Vector3, u: Vector3, v: Vector3, shader: Shader) -> MeshInstance3D:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: s.set_uv(c); s.add_vertex(flip(a + u * c.x + v * c.y))
	var o := MeshInstance3D.new(); o.mesh = s.commit(); var m := ShaderMaterial.new(); m.shader = shader; o.material_override = m; return o

func _ink(size: Vector2i, paint: Callable) -> Texture2D:
	var ink := SubViewport.new(); ink.disable_3d = true; ink.transparent_bg = true; ink.size = size; ink.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(ink)
	var n := Node2D.new(); ink.add_child(n); n.draw.connect(func() -> void: paint.call(n)); return ink.get_texture()

## Une barre de titre : celle d'un niveau, très longue, ou l'étiquette d'un tronçon.
func _bar(t: String, tint: Color, long: bool) -> Texture2D:
	var w := 4096 if long else 1024
	return _ink(Vector2i(w, 128), func(n: Node2D) -> void:
		n.draw_rect(Rect2(0, 0, w, 128), tint); n.draw_rect(Rect2(0, 0, w, 8), tint.lightened(.6)); n.draw_rect(Rect2(0, 118, w, 10), tint.darkened(.5))
		for k in 24: n.draw_rect(Rect2(0, 22 + k * 4, w, 1), tint.darkened(.12))
		for i in 3: n.draw_rect(Rect2(w - 196 - i * 110, 26, 76, 76), Color("#e2673a") if i == 0 else tint.lightened(.45)) if long else null; n.draw_rect(Rect2(w - 184 - i * 110, 38, 52, 52), tint.darkened(.35)) if long else null
		n.draw_string(preload("res://fonts/Jersey10.woff2"), Vector2(w / 2.0 - 700 if long else 0.0, 106), t, HORIZONTAL_ALIGNMENT_CENTER, 1400 if long else w, 124, Color.WHITE if long else BAR))

## Le bord d'un niveau : sa barre de titre, puis sa tranche, qui descend dans le noir.
func _lip(t: String, x0: float, x1: float, y: float, z: float, tall: float, tint: Color) -> void:
	var o := _plate(Vector3(x0, y, z), Vector3(x1 - x0, 0, 0), Vector3(0, 0, -tall), preload("res://shaders/lip.gdshader")); _below.add_child(o)
	for k: Array in [["tex", _bar(t, tint, true)], ["tint", Vector3(tint.r, tint.g, tint.b)], ["size", Vector2(x1 - x0, tall)], ["bar", (x1 - x0) / 32]]: o.material_override.set_shader_parameter(k[0], k[1])

## Un vrai lieu des profondeurs (depths/), en grand, sous la forêt. Ce qui est au nord de cut ne se verrait pas.
func _level(name_: String, corner: Vector3, big: float, cut: float) -> void:
	var ink := SubViewport.new(); ink.disable_3d = true; ink.size = Vector2i(DepthPaint.HALF.x * 2, DepthPaint.HALF.y); ink.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(ink)
	var p: DepthPlace = load("res://depths/%s.gd" % name_).new(); _places.append(p); p.paint = DepthPaint.new(); p.root = Node3D.new(); ink.add_child(p.paint); _below.add_child(p.root)
	p.solid = ShaderMaterial.new(); p.solid.shader = preload("res://depths/relief.gdshader"); p.light = ShaderMaterial.new(); p.light.shader = preload("res://depths/glow.gdshader")
	p.basics(); p.tiles(); p.build(); p.done(); p.time = 9; p.live(0)
	p.root.position = flip(corner); p.root.scale = Vector3.ONE * big
	for k: String in p.mood: var v: Variant = p.mood[k]; p.solid.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)
	var lamps := p.lamps.duplicate(); lamps.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var at := PackedVector4Array(); var is_ := PackedVector4Array()
	for l: Array in lamps.slice(0, 40): at.append(Vector4(l[0].x, l[0].y, l[0].z, l[1])); is_.append(Vector4(l[2].r, l[2].g, l[2].b, l[2].a))
	var n := at.size(); at.resize(40); is_.resize(40)
	for k: Array in [["atlas", ink.get_texture()], ["half_size", Vector2(DepthPaint.HALF)], ["now", 9.0], ["org", corner], ["big", big], ["cut", (cut - corner.y) / big], ["gain", 1.35], ["nl", n], ["lamp_at", at], ["lamp_is", is_], ["ns", 0], ["nb", 0], ["her_at", Vector2(-9999, -9999)], ["over_", 1.0]]: p.solid.set_shader_parameter(k[0], k[1])

## Le dessous du bureau : la terre est faite de vieux dossiers, et les racines pendent jusqu'à init. Au milieu, la bouche du puits.
func _ceiling() -> Node3D:
	var g := RandomNumberGenerator.new(); g.seed = 7; var all := []; var hole := Rect2(MID - HALF, HALF * 2).grow(60); var span := Rect2(-2400, -3200, 15000, 13200)
	for r: Rect2 in [Rect2(span.position, Vector2(span.size.x, hole.position.y - span.position.y)), Rect2(span.position.x, hole.end.y, span.size.x, span.end.y - hole.end.y), Rect2(span.position.x, hole.position.y, hole.position.x - span.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, span.end.x - hole.end.x, hole.size.y)]: all.append([Vector3(r.get_center().x, r.get_center().y, ROOF + 600), Vector3(r.size.x / 2, r.size.y / 2, 300), Color("#2c2436")])
	for i in 9000:
		var p := Vector2(g.randf_range(-100, 10300), -2600 + 11600 * g.randf()); var k := g.randf_range(50, 150)
		if hole.grow(k * .6).has_point(p): continue
		var low := 260 * sin(p.x * .0011 + 1) * sin(p.y * .0013) + 420 * pow(g.randf(), 5) + 900 * exp(-pow(p.distance_to(Vector2(5100, 3300)) / 620, 2))
		all.append([Vector3(p.x, p.y, ROOF + 300 - low * .9 - g.randf() * 120), Vector3(k, k * g.randf_range(.5, 1), g.randf_range(20, 110)), PAPERS[g.randi() % PAPERS.size()], Vector3(g.randf_range(-.25, .25), g.randf_range(-.25, .25), g.randf() * 3)])
	for i in 46:                                       # les racines : une file de petites fenêtres, qui va de la terre à la cime
		var a := i * 2.4; var out := 300 + 2300 * sqrt(i / 46.0); var from := Vector3(5100 + cos(a) * out, 3300 + sin(a) * out, ROOF + 200); if hole.grow(-80).has_point(Vector2(from.x, from.y)): from.y = hole.position.y
		var to := Vector3(5100 + cos(a) * (120 + out * .10), 3300 + sin(a) * (120 + out * .10), 430) if i < 26 else from + Vector3(g.randf_range(-260, 260), g.randf_range(-260, 260), -g.randf_range(500, 1250))
		var wide := g.randf_range(26, 60); var n := int(from.distance_to(to) / 26); var tone: Color = [Color("#3a3060"), Color("#33406a"), Color("#4f3a5c")][i % 3]
		for j in n:
			var t := j / float(n); var p := from.lerp(to, t) + Vector3(cos(a + t * 5), sin(a + t * 6), 0) * 120 * sin(t * PI); var r := wide * (1 - .55 * t)
			all.append([p, Vector3(r, r, 17), tone.lightened(.25 * g.randf()) if g.randf() > .06 else Color("#35c8d0"), Vector3(sin(t * 9 + i) * .3, cos(t * 8 + i) * .3, j * .22)])
	return _boxes(all, {up = Vector3(.14, .42, .46), far = Vector2(1500, 8500), fog = Vector3(.055, .16, .30)})

## ROGUE/MODE, debout parmi les arbres, face à la plongée. Elle passe par la barre.
func _title() -> void:
	var tex := _ink(Vector2i(2048, 512), func(n: Node2D) -> void:
		var font: Font = preload("res://fonts/Jersey10.woff2")
		for i in 9: n.draw_string(font, Vector2(14 + i * 2, 372 + i * 3), Texts.TITLE, HORIZONTAL_ALIGNMENT_CENTER, 2000, 470, Color("#1a1030"))
		n.draw_string(font, Vector2(14, 366), Texts.TITLE, HORIZONTAL_ALIGNMENT_CENTER, 2000, 470, Color.WHITE))
	var b := _dive().turn; var u := b.x * SIGN_W; var v := -(b.y * .75 + b.z * .66) * SIGN_W / 4
	_sign = _plate(SIGN - flip(u) / 2 - flip(v) / 2, flip(u), flip(v), preload("res://shaders/sign.gdshader")); _sign.material_override.set_shader_parameter("tex", tex); add_child(_sign)

# ---------- la caméra ----------

const SIGN := Vector3(1750, 3560, 760)
const SIGN_W := 3100.0
func _dive() -> Pose: return aim(Vector3(1980, 5100, 2300), Vector3(1700, 3640, 300), 92, 9)
func _roots() -> Pose: return aim(Vector3(5500, 5900, 760), Vector3(5060, 3300, 640), 78, 3)
func _machine() -> Pose: return aim(Vector3(5250, 10900, 4300), Vector3(5150, 6900, -430), 84)
## Droit vers le bas, exactement la vue de forest.look() : on passe dans la forêt sans coupure.
func _landed() -> Pose:
	forest.rise = 0; forest.look(_home); slip = forest.slip
	var l: Camera3D = forest.lens; var p := Pose.new(); p.eye = l.position; p.tall = l.size / l.near; p.off = l.frustum_offset / l.near; return p

func _take(p: Pose) -> void:
	var l: Camera3D = forest.lens; l.transform = Transform3D(p.turn, p.eye); l.set_frustum(p.tall * 12, p.off * 12, 12, 60000); forest.paper.set_shader_parameter("eye_x", p.eye.x)

func _show(well: bool, woods: bool, roof: bool, machine: bool, sign_: bool) -> void:
	_well.visible = well; (forest.root as Node3D).visible = woods; _roof.visible = roof; _below.visible = machine; _twins.visible = machine or sign_; _north.visible = sign_; _sign.visible = sign_; forest.paper.set_shader_parameter("south", 6300.0 if machine else 1e6)

## Dix lampes au plus : les plus proches de focus.
func lights(focus: Vector2) -> void:
	var near := _lamps.duplicate(); near.sort_custom(func(a: World.Lamp, b: World.Lamp) -> bool: return a.at.distance_squared_to(focus) < b.at.distance_squared_to(focus))
	var at := PackedVector4Array(); var is_ := PackedVector4Array(); var z := PackedFloat32Array()
	for p: World.Lamp in near.slice(0, 10): at.append(Vector4(p.at.x, p.at.y, p.r * 1.1, 1.2)); is_.append(Vector4(0, 10, 0, 0)); z.append(_ground.call(p.at) + World.BULB)
	at.resize(10); is_.resize(10); z.resize(10)
	var m: ShaderMaterial = forest.paper; var none := PackedVector4Array(); none.resize(4)
	for k: Array in [["nl", mini(10, near.size())], ["light", at], ["light_is", is_], ["light_z", z], ["cam", Vector2.ZERO], ["nb", 0], ["np", 0], ["ns", 0], ["nt", 0], ["rise", 0.0], ["hush", none], ["evil", 0.0], ["her_at", Vector2(-999, -999)]]: m.set_shader_parameter(k[0], k[1])

func picture(t: Texture2D) -> void: _seen = true; _lid.material_override.set_shader_parameter("tex", t)

## Derrière l'écran, puis dans le puits. gone : pixels de chute. behind : 1, on regarde encore le bureau. sway : elle, de -1 à 1.
func well(gone: float, behind: float, part: int, sway: float, t: float, torn: float, gaze: Vector2) -> void:
	if gone * PACE < _gone - DEEP: restart()      # la poursuite reprise du début : les tronçons passés remontent
	_gone = gone * PACE; _show(true, false, false, false, false); _sky.background_color = Color(.03, .035, .10)
	while _gone - DEEP * (_turned + 1) > DEEP * .6: _turned += 1; _fill((_turned - 1) % SLOTS, [0, 1, 1, 2, 2][clampi(part, 0, 4)], _turned + SLOTS - 1)
	_well.position.z = _gone; _lid.position = Vector3(MID.x, -MID.y, LOOP + LID); _lid.visible = _seen and _gone < 9000
	_slots[3].visible = true; _slots[4].visible = true
	_lid.material_override.set_shader_parameter("torn", torn); _lid.material_override.set_shader_parameter("gaze", gaze)
	var p := _inside(sway, t)
	if behind > 0: p = between(p, aim(Vector3(MID.x + 350, MID.y + 420, LOOP - 100), Vector3(MID.x - 50, MID.y + 20, LOOP + LID), 92, 12), smoothstep(0, 1, behind))
	_take(p)

func _inside(sway: float, t: float) -> Pose: return aim(Vector3(MID.x + 420 * sway, MID.y + 1350, LOOP), Vector3(MID.x + 120 * sway, MID.y - 1300, LOOP - 1750 - 350 * sin(t * .21)), 88, -3 * sway + 2.5 * sin(t * .33))

## Il débouche : k de 0 à 1, du puits aux racines d'init.
func mouth(k: float, sway: float, t: float) -> void:
	if not _open:
		_open = true; var low := 1e9
		for n in _slots: low = minf(low, n.position.z + _well.position.z - DEEP)
		_shift = low - ROOF - 600; _well.position.z -= _shift
	_show(k < 1, true, true, false, false); _sky.background_color = Color(.03, .035, .10).lerp(Color(.055, .16, .30), smoothstep(.2, .7, k))
	var a := _inside(sway, t); a.eye.z -= _shift; var b := _roots(); b.eye += Vector3(60 * sin(t * .4), 0, 40 * sin(t * .7)); _roof.position.z = 0
	var p := between(a, b, smoothstep(.45, 1, k)); p.eye.z = cubic_interpolate(a.eye.z, b.eye.z, a.eye.z + 1260 * 4.5, b.eye.z, k); _take(p)
	forest.paper.set_shader_parameter("ambient", Vector3(.42, .50, .74))

## Au-dessus de tout, puis dedans. t : secondes depuis qu'elle est lâchée ; k : 1, arrivée.
const OUT := Vector2(.6, 5.4)            # la caméra recule
const DIVE := Vector2(7.8, 12.2)          # elle plonge jusqu'au titre
const DOWN := Vector2(14.6, 20.2)         # et jusqu'à la clairière
const END := DOWN.y
const THERE := 14.9                      # elle a passé le titre
func plunge(t: float) -> void:
	var out := smoothstep(OUT.x, OUT.y, t); var dive := smoothstep(DIVE.x, DIVE.y, t); var down := clampf((t - DOWN.x) / (DOWN.y - DOWN.x), 0, 1); down = down * down * (3 - 2 * down)
	if t > 6.5 and not _far: _far = true; lights(Vector2(1200, 4000))
	_show(false, true, t < 5, t < DIVE.y, t > DIVE.x and t < DOWN.y); _roof.position.z = 1500 * maxf(0, t - .5) ** 2
	_sky.background_color = Color(.055, .16, .30).lerp(Color(.02, .03, .08), smoothstep(2, 5, t)).lerp(Color("#020306"), down)
	_sign.material_override.set_shader_parameter("there", clampf((t - DIVE.x - .6) / 1.2, 0, 1) * (1 - smoothstep(DOWN.x + 1.2, DOWN.x + 2.6, t)))
	var m := _machine(); m.eye += Vector3(-40, 30, -45) * (t - 4); var p := between(between(_roots(), m, out), _dive(), dive); p = between(p, _landed(), down)
	_take(p); forest.paper.set_shader_parameter("ambient", Vector3(.42, .50, .74).lerp(Vector3(.30, .37, .58), down))

## Par la corbeille : le puits, et tout au fond la forêt.
func peek(t: float) -> void:
	_show(true, true, false, false, false); _lid.visible = false; _well.position.z = 0; _slots[3].visible = false; _slots[4].visible = false; _sky.background_color = Color(.055, .16, .30)
	_take(aim(Vector3(MID.x + 200 * sin(t * .3), MID.y + 200, LOOP - 200), Vector3(MID.x, MID.y, LOOP - 6000), 78, -7 + 3 * sin(t * .5)))

## Où un point de la carte se voit, sur l'écran de 1600 × 900.
func seen(p: Vector2) -> Vector2: return forest.lens.unproject_position(flip(Vector3(p.x, p.y, _ground.call(p)))) * Vector2(1600, 900) / Vector2(forest.size)

## La forêt redevient celle du jeu.
func leave() -> void:
	_show(false, true, false, false, false); _north.visible = false; forest.size = Vector2i(forest.LOW); _sky.background_color = Color("#020306"); forest.paper.set_shader_parameter("ambient", Vector3(.30, .37, .58))
