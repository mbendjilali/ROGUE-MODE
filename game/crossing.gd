class_name Crossing extends Node3D
## Ce qu'il y a sous le bureau, en volume, dans la même scène que la vraie forêt (forest.gd) : le bureau vu de dessous, le puits
## des vieux courriers, puis le logiciel entier vu de très haut, et la plongée jusqu'à la clairière où la forêt commence. La caméra
## ne fait que descendre. Ici le décor et la caméra, rien d'autre : desktop.gd dit où l'on en est, desktop_view.gd le montre.
## Repère de la carte : x à l'est, y au sud, z vers le haut. flip() passe à celui de Godot.

const TIMES := 2                         # points calculés par point gardé, dans chaque sens : sans cela, les feuilles grésillent
const DEEP := 3000.0                     # hauteur d'un tronçon du puits
const SLOTS := 5
const HALF := Vector2(2600, 1700)        # demi-largeurs du puits
const MID := Vector2(5100, 5600)         # il débouche au sud d'init
const LOOP := 12000.0                    # dans le puits, l'œil ne bouge pas : c'est le puits qui monte
const PACE := 3.0                        # unités par pixel de chute
const START := -933.0                   # au départ, le haut du puits est juste au-dessus de l'œil
const LID := 3300.0                      # le bureau, au-dessus de l'œil, au départ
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
var halves: Array[Vector2] = []          # où tombent les deux moitiés de l'adresse : leur vraie place dans la forêt
var _seen := false                       # on a la photo du bureau
var _far := false                        # les lampes montrées : celles d'init, puis celles de la clairière
var _lamps: Array = []
var _last := Pose.new()                 # la dernière vue du puits : la chute en part
var _drop := Vector2(-1, 0)              # en sortant : où en était le puits, et de combien il doit monter
var _ground: Callable

static func flip(p: Vector3) -> Vector3: return Vector3(p.x, -p.y, p.z)
static func aim(eye: Vector3, to: Vector3, wide: float, roll := 0.0, up := Vector3(0, 1, 0)) -> Pose:
	var p := Pose.new(); p.eye = flip(eye); p.tall = 2 * tan(deg_to_rad(wide) / 2) * 302 / 536.0
	var d := (flip(to) - p.eye).normalized()
	p.turn = Basis.looking_at(d, Vector3(0, 0, 1) if absf(d.z) < .96 else up) * Basis(Vector3(0, 0, 1), deg_to_rad(roll)); return p
static func between(a: Pose, b: Pose, k: float) -> Pose:
	var p := Pose.new(); p.eye = a.eye.lerp(b.eye, k); p.turn = Basis(a.turn.get_rotation_quaternion().slerp(b.turn.get_rotation_quaternion(), k)); p.tall = lerpf(a.tall, b.tall, k); p.off = a.off.lerp(b.off, k); return p

# ---------- construire ----------

## La forêt est déjà plantée. home : le coin de l'écran là où elle atterrira.
func build(f: SubViewport, home: Vector2, w: World) -> void:
	halves.clear()
	for id: String in ["host", "tail"]: halves.append(w.zones.filter(func(z: World.Zone) -> bool: return z.piece == id)[0].goal)
	forest = f; _lamps = w.lamps; _ground = w.ground; _home = home; _sky = (f.get_child(0) as WorldEnvironment).environment
	_cube = _unit()
	for n: Node3D in [_well, _below, _twins, _north]: add_child(n)
	for s in LABELS: _labels.append(_bar(s, Color("#3a3358"), false))
	for k in 3: _kinds.append([_segment(k, 3 + k), _segment(k, 30 + k)])
	for i in SLOTS: var n := Node3D.new(); _well.add_child(n); _slots.append(n)
	_lid = _plate(Vector3(2720, -1800, 0), Vector3(-5440, 0, 0), Vector3(0, 3600, 0), preload("res://shaders/behind.gdshader")); _well.add_child(_lid)      # 1360 × 900 pixels du bureau, à 4 unités par pixel : le trou est au milieu du puits
	_lip("THREAD FOREST", -5400, 15800, 6300, 0, 2400, Color("#2f4fb0")); _level("city", Vector3(-4400, 5600, -3000), 8.0, 8250)
	_lip("UPTIME", -7000, 17000, 8250, -3000, 2200, Color("#a8328c")); _level("mine", Vector3(-4600, 3300, -6800), 8.0, -1e6)
	var more: Node3D = forest.fill(home); _twins.add_child(more)
	for side: int in [-1, 1]: var twin: Node3D = forest.copy(); twin.add_child(more.duplicate()); twin.position.x = side * 11400; _twins.add_child(twin)      # la carte s'arrête là ; au loin, la forêt continue
	for side: int in [-1, 0, 1]: var twin: Node3D = forest.copy(true); twin.add_child(more.duplicate()); twin.position = Vector3(side * 11400, 7600, 0); _north.add_child(twin)
	_title(); ready_ = true; restart()

## Le puits tout entier, au départ.
func restart() -> void:
	_gone = 0; _turned = 0; _drop.x = -1; _far = false; lights(Vector2(5100, 3300)); _well.position.z = 0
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
func _machine() -> Pose: return aim(Vector3(5250, 10900, 4300), Vector3(5150, 6900, -430), 84)
## Droit vers le bas, exactement la vue de forest.look() : on passe dans la forêt sans coupure.
func _landed() -> Pose:
	forest.rise = 0; forest.look(_home); slip = forest.slip
	var l: Camera3D = forest.lens; var p := Pose.new(); p.eye = l.position; p.tall = l.size / l.near; p.off = l.frustum_offset / l.near; return p

func _take(p: Pose) -> void:
	var l: Camera3D = forest.lens; l.transform = Transform3D(p.turn, p.eye); l.set_frustum(p.tall * 12, p.off * 12, 12, 60000); forest.paper.set_shader_parameter("eye_x", p.eye.x)

func _show(well_: bool, woods: bool, machine: bool, sign_: bool) -> void:
	_well.visible = well_; (forest.root as Node3D).visible = woods; _below.visible = machine; _twins.visible = machine or sign_; _north.visible = machine or sign_; _sign.visible = sign_; forest.paper.set_shader_parameter("south", 6300.0 if machine else 1e6)

## Dix lampes au plus : les plus proches de focus.
func lights(focus: Vector2) -> void:
	var near := _lamps.duplicate(); near.sort_custom(func(a: World.Lamp, b: World.Lamp) -> bool: return a.at.distance_squared_to(focus) < b.at.distance_squared_to(focus))
	var at := PackedVector4Array(); var is_ := PackedVector4Array(); var z := PackedFloat32Array()
	for p: World.Lamp in near.slice(0, 10): at.append(Vector4(p.at.x, p.at.y, p.r * 1.1, 1.2)); is_.append(Vector4(0, 10, 0, 0)); z.append(_ground.call(p.at) + World.BULB)
	at.resize(10); is_.resize(10); z.resize(10)
	var m: ShaderMaterial = forest.paper; var none := PackedVector4Array(); none.resize(4)
	for k: Array in [["nl", mini(10, near.size())], ["light", at], ["light_is", is_], ["light_z", z], ["cam", Vector2.ZERO], ["nb", 0], ["np", 0], ["ns", 0], ["nt", 0], ["rise", 0.0], ["hush", none], ["evil", 0.0], ["her_at", Vector2(-999, -999)]]: m.set_shader_parameter(k[0], k[1])

func picture(t: Texture2D) -> void: _seen = true; _lid.material_override.set_shader_parameter("tex", t)

## L'œil, collé au trou. torn : 1, il est passé ; near : 1, tout contre ; lid : 1, fermé ; slit : 1, il l'a trouvée.
func eye(torn: float, gaze: Vector2, near: float, lid: float, slit: float) -> void:
	for k: Array in [["torn", torn], ["gaze", gaze], ["near", near], ["lid", lid], ["slit", slit]]: _lid.material_override.set_shader_parameter(k[0], k[1])

## Dans le puits. gone : pixels de chute. back : 1, on regarde vers le trou ; since : depuis qu'elle a sauté. sway : elle, de -1 à 1.
func well(gone: float, back: float, since: float, part: int, sway: float, t: float) -> void:
	if gone * PACE < _gone - DEEP: restart()      # la poursuite reprise du début : les tronçons passés remontent
	var turn := smoothstep(.1, 1.3, since)      # d'abord la vue de la corbeille
	_gone = gone * PACE; _show(true, false, false, false); _sky.background_color = Color(.03, .035, .10)
	while _gone - DEEP * (_turned + 1) > DEEP * .6: _turned += 1; _fill((_turned - 1) % SLOTS, [0, 1, 1, 2, 2][clampi(part, 0, 4)], _turned + SLOTS - 1)
	_well.position.z = _gone; _lid.position = Vector3(MID.x, -MID.y, LOOP + LID); _lid.visible = _seen and _gone < 9000
	var p := _inside(sway, t)
	if back > 0:
		var level := aim(Vector3(MID.x, MID.y + 500, LOOP - 100), Vector3(MID.x, MID.y - 2000, LOOP - 100), 84, -4)
		var up := aim(Vector3(MID.x + 180 + 60 * sin(t * .7), MID.y + 640, LOOP - 100), Vector3(MID.x - 20, MID.y + 60, LOOP + LID + _gone), 80, 5 + 2 * sin(t * .5), Vector3(0, -1, 0))
		if back >= 1: p = between(between(_through(t), level, turn), between(level, up, turn), turn)
		else: var k := smoothstep(0, 1, 1 - back); p = between(between(up, level, k), between(level, p, k), k)
	_last = p; _take(p)

func _inside(sway: float, t: float) -> Pose:
	var x := MID.x + 240 * sway; return aim(Vector3(x, MID.y + 1350, LOOP), Vector3(x, MID.y - 1300, LOOP - 2345 - 90 * sin(t * .21)), 88, -2.5 * sway + 1.5 * sin(t * .33))

## Là où elle tombe : un plan debout dans le puits. Rend ce qui mène d'un point du jeu à un point de l'écran : les fenêtres et elle
## se voient sous le même angle que les murs. Une matrice 3 × 3 ; diviser par z.
func sheet() -> Basis:
	var f := 900 / _last.tall; var back := _last.turn.inverse(); var far := 2922.0; var s := .85 * far / f
	var x := back * Vector3(s, 0, 0); var y := back * Vector3(0, 0, -s); var o := Vector3(0, 40 / f, -1) * far - x * 800 - y * 430
	var on := func(v: Vector3) -> Vector3: return Vector3(-800 * v.z + f * v.x, -450 * v.z - f * v.y, -v.z) / far
	return Basis(on.call(x), on.call(y), on.call(o))

## Le trou, à l'écran : son centre et son rayon.
func hole() -> Vector3:
	var l: Camera3D = forest.lens; var k := Vector2(1600, 900) / Vector2(forest.size); var c := Vector3(MID.x, -MID.y, LOOP + LID + _gone)
	var a := l.unproject_position(c) * k; return Vector3(a.x, a.y, a.distance_to(l.unproject_position(c + Vector3(600, 0, 0)) * k))

## Le puits s'arrête, et s'envole au-dessus d'elle : tout le logiciel est là, loin dessous. Puis dedans. t : secondes depuis qu'elle est lâchée.
const OUT := Vector2(2.3, 6.4)           # la caméra s'écarte, et descend
const DIVE := Vector2(8.6, 13.0)          # elle plonge jusqu'au titre
const DOWN := Vector2(15.4, 21.0)         # et jusqu'à la clairière
const END := DOWN.y
const THERE := 18.2                      # le titre s'est effacé : elle peut parler
const FREE := 2.6                        # le puits est passé
func plunge(t: float) -> void:
	if _drop.x < 0:
		var low := 1e9
		for n in _slots: low = minf(low, n.position.z + _well.position.z - DEEP)
		_drop = Vector2(_well.position.z, LOOP + 900 - low); if _last.eye == Vector3.ZERO: _last = _inside(0, 0)
	var out := smoothstep(OUT.x, OUT.y, t); var dive := smoothstep(DIVE.x, DIVE.y, t); var down := clampf((t - DOWN.x) / (DOWN.y - DOWN.x), 0, 1); down = down * down * (3 - 2 * down)
	if t > 7.3 and not _far: _far = true; lights(Vector2(1200, 4000))
	_show(t < FREE, true, t < DIVE.y, t > DIVE.x and t < DOWN.y); forest.far_off(t < DIVE.x + .6)
	var v := Chase.SINK * PACE; _well.position.z = _drop.x + v * t + (_drop.y - v * FREE) * (t / FREE) ** 3; _lid.visible = false
	_sky.background_color = Color(.03, .035, .10).lerp(Color("#020306"), down)
	_sign.material_override.set_shader_parameter("there", clampf((t - DIVE.x - .6) / 1.2, 0, 1) * (1 - smoothstep(DOWN.x + 1.2, DOWN.x + 2.6, t)))
	var fall := aim(Vector3(MID.x + 30, MID.y + 1250, LOOP - 700), Vector3(MID.x, 4300, 0), 86, 4); var high := aim(Vector3(5250, 12300, 7600), Vector3(5150, 4600, -800), 84, -2)
	var p := between(_last, fall, smoothstep(0, FREE, t)); p = between(p, high, out); p = between(p, _machine(), smoothstep(5.0, 10.5, t)); p = between(p, _dive(), dive); p = between(p, _landed(), down)
	_take(p); forest.paper.set_shader_parameter("ambient", Vector3(.05, .08, .20).lerp(Vector3(.42, .50, .74), smoothstep(.2, 2.4, t)).lerp(Vector3(.30, .37, .58), down))

## Par la corbeille : le puits, et rien au fond. La forêt se découvre en sortant.
func peek(t: float) -> void:
	_show(true, false, false, false); _lid.visible = false; _well.position.z = START * PACE; _sky.background_color = Color(.03, .035, .10)
	_take(_through(t))

func _through(t: float) -> Pose: return aim(Vector3(MID.x + 200 * sin(t * .3), MID.y + 200, LOOP - 200), Vector3(MID.x, MID.y, LOOP - 6000), 78, -7 + 3 * sin(t * .5))

## Où un point de la carte se voit, sur l'écran de 1600 × 900.
func seen(p: Vector2) -> Vector2: return forest.lens.unproject_position(flip(Vector3(p.x, p.y, _ground.call(p)))) * Vector2(1600, 900) / Vector2(forest.size)

## La forêt redevient celle du jeu.
func leave() -> void:
	_show(false, true, false, false); forest.far_off(false); forest.size = Vector2i(forest.LOW); _sky.background_color = Color("#020306"); forest.paper.set_shader_parameter("ambient", Vector3(.30, .37, .58))
