class_name DepthPlace
extends RefCounted
## Une profondeur à regarder : un décor en volume, bâti une seule fois, sous une caméra qui le voit d'en haut. x et y sont ceux
## du jeu, z monte. À z = 0, tout tombe exactement où le jeu 2D le dessinerait : le relief ne change aucune règle.

const PT := 3.0                            # un point du décor, en unités du jeu
const H := 1000.0                          # hauteur de l'œil au-dessus du sol : à z = -H, tout est deux fois plus petit

var title := ""
var sub := ""
var eye := Vector2(800, 700)               # le point de fuite, à l'écran : plus il est bas, plus on voit les façades
var bounds := Rect2(0, 0, 2400, 1500)      # où la caméra peut aller
var start := Vector2(400, 300)             # son coin au départ
var her := Vector2(1200, 760)
var look := Vector2.RIGHT
var says := ""                             # ce que dit MODE 4 en arrivant
var mood := {}                             # réglages envoyés aux shaders, voir relief.gdshader et screen.gdshader
var scans: Array = []                      # la lumière qui menace : {at, reach, dir, cone, aura, power, tint, tall}
var stops: Array = []                      # ce qui l'arrête : Rect2, ou Vector3(x, y, rayon)
var lamps: Array = []                      # les petites lumières du décor : [Vector3, rayon, couleur, vacille]
var panes: Array = []                      # des fenêtres du jeu : {box, title, lines, dark}
var words: Array = []                      # des bulles : [Vector2, texte]
var movers := {}                           # ce qui bouge : nom -> Node3D
var paint: DepthPaint
var root: Node3D
var rng := RandomNumberGenerator.new()
var time := 0.0

var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _c := PackedColorArray(); var _u := PackedVector2Array()
var _a := PackedFloat32Array(); var _b := PackedFloat32Array(); var _i := PackedInt32Array()
var _gv := PackedVector3Array(); var _gc := PackedColorArray(); var _gu := PackedVector2Array(); var _gi := PackedInt32Array()
var is_ := Vector4.ZERO                    # nature des faces à venir : voir relief.gdshader
var slide := 0.0                           # sa bulle, poussée de côté quand elle cacherait quelque chose
var foot := .55                            # ce qui touche le sol est plus sombre en bas
var solid: ShaderMaterial
var light: ShaderMaterial

# ---------- à écrire par chaque lieu ----------
func tiles() -> void: pass                 # les images
func build() -> void: pass                 # le décor
func live(_dt: float) -> void: pass        # ce qui bouge

# ---------- formes ----------
func _tile(key: String) -> Rect2i: return paint.rect_of(key)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, key: String, uv: Vector2, tint := Color.WHITE, low := 1.0, shift := Vector2.ZERO) -> void:
	## a b en haut, c d en bas (sens de lecture) ; uv : taille en points
	var o := _v.size(); var t := _tile(key)
	for p: Vector3 in [a, b, c, d]: _v.append(Vector3(p.x, -p.y, p.z)); _n.append(Vector3(n.x, -n.y, n.z)); _a.append_array([t.position.x, t.position.y, t.size.x, t.size.y]); _b.append_array([is_.x, is_.y, is_.z, is_.w])
	var dark := Color(tint.r * low, tint.g * low, tint.b * low, tint.a)
	_c.append_array([tint, tint, dark, dark]); _u.append_array([shift, shift + Vector2(uv.x, 0), shift + uv, shift + Vector2(0, uv.y)])
	_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

## Une boîte : p, son coin en haut à gauche et en bas (x, y, z) ; s, largeur, profondeur, hauteur.
func box(p: Vector3, s: Vector3, side: String, top := "", tint := Color.WHITE, south := "") -> void:
	var q := p + s; var u := s / PT
	var f := foot if absf(s.z) > 12 else .85
	if side:
		quad(Vector3(p.x, q.y, q.z), Vector3(q.x, q.y, q.z), Vector3(q.x, q.y, p.z), Vector3(p.x, q.y, p.z), Vector3(0, 1, 0), south if south else side, Vector2(u.x, u.z), tint, f)
		quad(Vector3(q.x, q.y, q.z), Vector3(q.x, p.y, q.z), Vector3(q.x, p.y, p.z), Vector3(q.x, q.y, p.z), Vector3(1, 0, 0), side, Vector2(u.y, u.z), tint, f)
		quad(Vector3(p.x, p.y, q.z), Vector3(p.x, q.y, q.z), Vector3(p.x, q.y, p.z), Vector3(p.x, p.y, p.z), Vector3(-1, 0, 0), side, Vector2(u.y, u.z), tint, f)
		quad(Vector3(q.x, p.y, q.z), Vector3(p.x, p.y, q.z), Vector3(p.x, p.y, p.z), Vector3(q.x, p.y, p.z), Vector3(0, -1, 0), side, Vector2(u.x, u.z), tint, f)
	if top: quad(Vector3(p.x, p.y, q.z), Vector3(q.x, p.y, q.z), Vector3(q.x, q.y, q.z), Vector3(p.x, q.y, q.z), Vector3(0, 0, 1), top, Vector2(u.x, u.y), tint)

## Un sol plat.
func floor_(p: Vector3, s: Vector2, key: String, tint := Color.WHITE) -> void: quad(p, p + Vector3(s.x, 0, 0), p + Vector3(s.x, s.y, 0), p + Vector3(0, s.y, 0), Vector3(0, 0, 1), key, s / PT, tint)

## Un mur le long d'une ligne brisée, de z1 à z0. Vu de la gauche du trait.
func wall(line: PackedVector2Array, z1: float, z0: float, key: String, tint := Color.WHITE, closed := false, low := -1.0) -> void:
	var u := 0.0; var n := line.size()
	for i in n if closed else n - 1:
		var a := line[i]; var b := line[(i + 1) % n]; var d := a.distance_to(b)
		if d < .5: continue
		var out := (b - a).orthogonal() / d
		quad(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0), Vector3(a.x, a.y, z0), Vector3(-out.x, -out.y, 0), key, Vector2(d, z1 - z0) / PT, tint, foot if low < 0 else low, Vector2(u, 0)); u += d / PT

func ring(c: Vector2, rad: float, n := 16, turn := 0.0, squash := 1.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n: o.append(c + Vector2.from_angle(turn + i * TAU / n) * Vector2(rad, rad * squash))
	return o

## Un couvercle : un polygone plat. tiled : l'image se lit depuis org.
func lid(line: PackedVector2Array, z: float, key: String, tint := Color.WHITE, org := Vector2.INF) -> void:
	var t := _tile(key); var o := _v.size(); var from := org
	if org == Vector2.INF: from = line[0]; for p in line: from = from.min(p)
	var tri := Geometry2D.triangulate_polygon(line)
	for p in line:
		_v.append(Vector3(p.x, -p.y, z)); _n.append(Vector3(0, 0, 1)); _c.append(tint); _u.append((p - from) / PT)
		_a.append_array([t.position.x, t.position.y, t.size.x, t.size.y]); _b.append_array([is_.x, is_.y, is_.z, is_.w])
	for k in tri: _i.append(o + k)

func tower(line: PackedVector2Array, z0: float, z1: float, side: String, top: String, tint := Color.WHITE) -> void:
	var l := line.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
	wall(l, z1, z0, side, tint, true); if top: lid(l, z1, top, tint)

func can(c: Vector2, rad: float, z0: float, z1: float, side: String, top: String, tint := Color.WHITE, n := 18) -> void: tower(ring(c, rad, n), z0, z1, side, top, tint)

## Un tuyau, un câble ou une corde le long de points.
func tube(p: Array, rad: float, key: String, tint := Color.WHITE, sides := 5) -> void:
	var u := 0.0
	for i in p.size() - 1:
		var a: Vector3 = p[i]; var b: Vector3 = p[i + 1]; var d := (b - a).normalized(); var l := a.distance_to(b); if l < .1: continue
		var s := d.cross(Vector3(0, 0, 1)); s = s.normalized() if s.length() > .05 else Vector3(1, 0, 0); var t := s.cross(d).normalized()
		for k in sides:
			var e0 := s * cos(k * TAU / sides) + t * sin(k * TAU / sides); var e1 := s * cos((k + 1) * TAU / sides) + t * sin((k + 1) * TAU / sides)
			quad(a + e0 * rad, b + e0 * rad, b + e1 * rad, a + e1 * rad, (e0 + e1).normalized(), key, Vector2(l, TAU * rad / sides) / PT, tint, 1.0, Vector2(u, k * TAU * rad / sides / PT))
		u += l / PT

## Une poutre droite entre deux points, plate et large : planches, lames.
func beam(a: Vector3, b: Vector3, wide: float, thick: float, key: String, tint := Color.WHITE) -> void:
	var d := (b - a).normalized(); var s := d.cross(Vector3(0, 0, 1)); s = (s.normalized() if s.length() > .05 else Vector3(1, 0, 0)) * wide / 2; var t := s.cross(d).normalized() * thick
	if t.z < 0: t = -t
	var l := a.distance_to(b) / PT
	quad(a - s + t, b - s + t, b + s + t, a + s + t, t.normalized(), key, Vector2(l, wide / PT), tint)
	for k: float in [-1, 1]: quad(a + s * k + t, b + s * k + t, b + s * k, a + s * k, (s * k).normalized(), key, Vector2(l, thick / PT), tint, .7)

## Une corde qui pend entre deux points.
func sag(a: Vector3, b: Vector3, down: float, n := 10) -> Array:
	var o := []; for i in n + 1: var k := i / float(n); o.append(a.lerp(b, k) - Vector3(0, 0, down * 4 * k * (1 - k)))
	return o

# ---------- lumières ----------
func lamp(p: Vector3, rad: float, c: Color, flick := 0.0, halo_ := 0.0) -> void:
	lamps.append([p, rad, c, flick]); if halo_ > 0: halo(p, halo_, c)
## Une lueur ronde, toujours face à l'œil.
func halo(p: Vector3, rad: float, c: Color, k := .5) -> void: _glow([p + Vector3(-rad, -rad, 0), p + Vector3(rad, -rad, 0), p + Vector3(rad, rad, 0), p + Vector3(-rad, rad, 0)], [Color(c, k), Color(c, k), Color(c, k), Color(c, k)], [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
## Un pan de lumière : du bord a-b vers c-d, qui s'éteint.
func shaft(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, k := .3, end := 0.0) -> void: _glow([a, b, c, d], [Color(col, k), Color(col, k), Color(col, end), Color(col, end)], [Vector2(9, 9), Vector2(9, 9), Vector2(9, 9), Vector2(9, 9)])
func _glow(p: Array, c: Array, u: Array) -> void:
	var o := _gv.size()
	for i in 4: _gv.append(Vector3(p[i].x, -p[i].y, p[i].z)); _gc.append(c[i]); _gu.append(u[i])
	_gi.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

# ---------- assemblage ----------
## Ce qui a été bâti depuis le dernier appel devient un objet, qu'on peut bouger.
func done(key := "", at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	if _v.size():
		var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_CUSTOM0] = _a; a[Mesh.ARRAY_CUSTOM1] = _b; a[Mesh.ARRAY_INDEX] = _i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var i := MeshInstance3D.new(); i.mesh = m; i.material_override = solid; i.extra_cull_margin = 16384; node.add_child(i)
	if _gv.size():
		var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _gv; a[Mesh.ARRAY_COLOR] = _gc; a[Mesh.ARRAY_TEX_UV] = _gu; a[Mesh.ARRAY_INDEX] = _gi
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var i := MeshInstance3D.new(); i.mesh = m; i.material_override = light; i.extra_cull_margin = 16384; node.add_child(i)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _c = PackedColorArray(); _u = PackedVector2Array(); _a = PackedFloat32Array(); _b = PackedFloat32Array(); _i = PackedInt32Array()
	_gv = PackedVector3Array(); _gc = PackedColorArray(); _gu = PackedVector2Array(); _gi = PackedInt32Array()
	node.position = Vector3(at.x, -at.y, at.z); root.add_child(node); if key: movers[key] = node
	return node

func put(key: String, p: Vector3, turn := 0.0) -> void: var n: Node3D = movers[key]; n.position = Vector3(p.x, -p.y, p.z); n.rotation.z = -turn

## Des matières qui servent partout.
func basics() -> void:
	paint.tile("blank", 4, 4, func(p: DepthPaint) -> void: p.fill(Color.WHITE))
	paint.tile("lit", 4, 4, func(p: DepthPaint) -> void: p.fill(Color.WHITE, 1.0))
	paint.tile("body_side", 5, 5, func(p: DepthPaint) -> void: p.fill(Color(.62, .62, .66)))
	paint.tile("body_face", 5, 5, func(p: DepthPaint) -> void: p.fill(Color(.95, .95, .95)); p.r(1, 1, 1, 2, Color("#1a1018")); p.r(3, 1, 1, 2, Color("#1a1018")); p.r(0, 4, 5, 1, Color(.5, .5, .55)))

# ---------- habitants ----------
var _folk: Array = []                      # [objet, chemin (Vector3), longueur, allure, départ]
## Des petits programmes, comme ceux de la forêt : n marcheurs le long d'un chemin, aller et retour ou en boucle.
func folk(n: int, path: Array, speed := 46.0, coats: Array = [], load_ := .5, big := 1.0) -> void:
	done()                                 # ce qui précède est du décor
	var long := 0.0; for i in path.size() - 1: long += (path[i] as Vector3).distance_to(path[i + 1])
	for k in n:
		var c: Color = coats[rng.randi() % coats.size()] if coats else [Color("#ef8a5a"), Color("#8fd07a"), Color("#c79bff"), Color("#f2c14e"), Color("#ff7fa8"), Color("#7fd0ff")][rng.randi() % 6]
		_person(c, rng.randf() < load_, big); var o := done(); _folk.append([o, path, long, speed * rng.randf_range(.8, 1.25), rng.randf() * long])

func _person(c: Color, block: bool, big := 1.0) -> void:
	var s := Vector3(15, 10, 15) * big
	box(Vector3(-s.x / 2, -s.y / 2, 0), s, "body_side", "blank", c.lightened(.12), "body_face")
	if block: box(Vector3(-6, -5, 16) * big, Vector3(12, 9, 9) * big, "blank", "blank", [Color("#e8e4f0"), Color("#ffd257"), Color("#ff7fa8"), Color("#8fe0c0"), Color("#b79bff")][rng.randi() % 5])

func walk(_dt: float) -> void:
	for q: Array in _folk:
		var long: float = q[2]; var far := fposmod(q[4] + time * q[3], long * 2); var back := far > long; if back: far = long * 2 - far
		var p: Array = q[1]
		for i in p.size() - 1:
			var a: Vector3 = p[i]; var b: Vector3 = p[i + 1]; var d := a.distance_to(b)
			if far <= d or i == p.size() - 2:
				var at := a.lerp(b, minf(far / d, 1)); var side := (Vector2(b.x - a.x, b.y - a.y).normalized() * (-1 if back else 1)).orthogonal() * 9
				(q[0] as Node3D).position = Vector3(at.x + side.x, -(at.y + side.y), at.z + absf(sin(time * 13 + q[4])) * 3); break
			far -= d

# ---------- la ville, vue d'au-dessus : elle sert à deux profondeurs ----------
const NEON: Array[Color] = [Color("#ff8a3c"), Color("#38e0e8"), Color("#ff4f9a"), Color("#ffd257"), Color("#9a6bff"), Color("#5dffb0")]

func city_tiles() -> void:
	paint.tile("facade", 60, 72, func(p: DepthPaint) -> void:
		p.fill(Color("#5a5780")); for i in range(0, 60, 6): p.r(i, 0, 1, 72, Color("#474468"))
		for j in range(0, 72, 7): p.r(0, j, 60, 1, Color("#3c3a5e")))
	paint.tile("roof", 40, 40, func(p: DepthPaint) -> void:
		p.fill(Color("#454a6e")); p.frame(0, 0, 40, 40, Color("#7a80ac")); p.frame(1, 1, 38, 38, Color("#30335a")); p.r(6, 8, 10, 8, Color("#282a48")); p.r(7, 9, 8, 1, Color("#8b93c8")); p.disc(29, 28, 6, Color("#2b2d4c")); p.disc(29, 28, 4, Color("#6a719c")); p.r(20, 5, 12, 3, Color("#5b618e")); p.r(5, 26, 3, 9, Color("#ffb45e"), .8); p.px(33, 6, Color("#ff4030"), 1))
	paint.tile("cap_side", 40, 30, func(p: DepthPaint) -> void: p.fill(Color("#3a3f78")); p.r(0, 0, 40, 2, Color("#aab2e0")); p.r(6, 0, 5, 30, Color("#c3c9e8")); p.r(0, 24, 40, 6, Color("#23264c")); for i in 5: p.r(7, 4 + i * 5, 3, 2, Color("#3a3f78")))
	paint.tile("cap_top", 60, 60, func(p: DepthPaint) -> void: p.fill(Color("#9aa3cf")); p.disc(30, 30, 24, Color("#b9c2ea")); p.r(29, 8, 2, 22, Color("#6c74a4")); p.line(Vector2(30, 30), Vector2(14, 46), Color("#6c74a4"), 0, 2); p.line(Vector2(30, 30), Vector2(46, 46), Color("#6c74a4"), 0, 2))
	paint.tile("steel", 12, 12, func(p: DepthPaint) -> void: p.fill(Color("#5b608c")); p.r(0, 0, 2, 12, Color("#8a90c0")); p.r(10, 0, 2, 12, Color("#3a3d62")); p.px(5, 5, Color("#8a90c0")))
	paint.tile("street", 40, 120, func(p: DepthPaint) -> void:
		p.fill(Color("#2a2440")); p.r(19, 0, 1, 120, Color("#6a4a60"))
		for i in 5: var y := p.rng.randi() % 110; p.r(8 + (i % 2) * 2, y, 3, 2, Color("#ffe6b0"), 1); p.r(8 + (i % 2) * 2, y + 2, 3, 5, Color("#7a6050"), .5)
		for i in 4: var y := p.rng.randi() % 110; p.r(28 + (i % 2) * 3, y, 3, 2, Color("#ff3a2a"), 1))
	paint.tile("street_h", 120, 40, func(p: DepthPaint) -> void:
		p.fill(Color("#2a2440")); p.r(0, 19, 120, 1, Color("#6a4a60"))
		for i in 5: var y := p.rng.randi() % 110; p.r(y, 8 + (i % 2) * 2, 2, 3, Color("#ffe6b0"), 1); p.r(y + 2, 8 + (i % 2) * 2, 5, 3, Color("#7a6050"), .5)
		for i in 4: var y := p.rng.randi() % 110; p.r(y, 28 + (i % 2) * 3, 2, 3, Color("#ff3a2a"), 1))
	for q: Array in [["RAM", 0], ["24H", 1], ["HOTEL", 2], ["NULL", 3], ["BYTES", 4], ["REBOOT", 5]]:
		paint.tile("sign_" + q[0], 16, 12 * str(q[0]).length() + 6, func(p: DepthPaint) -> void:
			p.fill(Color("#1b1030")); p.frame(0, 0, p.w(), p.h(), NEON[q[1]], 1); for i in str(q[0]).length(): p.mid(str(q[0])[i], 13 + i * 12, NEON[q[1]].lightened(.35), 20, 1))

func tower_(b: Rect2, z0: float, z1: float, id: float) -> void:
	is_ = Vector4(2, id * 97, .10 + .30 * rng.randf(), [5, 6, 7][rng.randi() % 3])
	var c: Color = [Color("#6f5fb8"), Color("#4f86b0"), Color("#8f5aa0"), Color("#4a9098"), Color("#6a5ab0")][rng.randi() % 5]
	box(Vector3(b.position.x, b.position.y, z0), Vector3(b.size.x, b.size.y, z1 - z0), "facade", "", c); is_ = Vector4.ZERO
	box(Vector3(b.position.x - 5, b.position.y - 5, z1), Vector3(b.size.x + 10, b.size.y + 10, 8), "steel", "roof", c.lightened(.15))
	if z1 > -200 or rng.randf() < .4:
		var s := Vector2(rng.randf_range(.25, .5), rng.randf_range(.25, .5)) * b.size; var p := b.position + (b.size - s) * Vector2(rng.randf(), rng.randf())
		box(Vector3(p.x, p.y, z1 + 8), Vector3(s.x, s.y, rng.randf_range(20, 50)), "steel", "roof", c)

## Tout en bas : des rues, leurs phares, et des immeubles qui montent vers nous.
func skyline(z0: float) -> void:
	is_ = Vector4.ZERO; floor_(Vector3(-900, -700, z0 - 2), Vector2(4400, 3300), "blank", Color("#2c2140"))
	for i in range(-3, 14): is_ = Vector4(4, 0, 16 if i % 2 else -16, 0); floor_(Vector3(-20 + i * 236, -700, z0), Vector2(64, 3300), "street"); is_ = Vector4(4, 14 if i % 2 else -14, 0, 0); if i < 10: floor_(Vector3(-900, 10 + i * 214, z0 + 1), Vector2(4400, 60), "street_h")
	is_ = Vector4.ZERO
	for i in range(-3, 14):
		for j in range(-3, 10):
			var b := Rect2(48 + i * 236, 74 + j * 214, 162, 146); var z := z0 + 60 + pow(rng.randf(), 1.6) * 620
			if rng.randf() < .30: tower_(Rect2(b.position, b.size * Vector2(.46, 1)), z0, z, rng.randf()); tower_(Rect2(b.position + Vector2(b.size.x * .52, 0), b.size * Vector2(.48, 1)), z0, z0 + 60 + rng.randf() * 420, rng.randf())
			elif rng.randf() < .16: can(b.get_center(), 62, z0, z, "cap_side", "cap_top")
			else: tower_(b, z0, z, rng.randf())
			if rng.randf() < .34:
				var c: Color = NEON[rng.randi() % 6]; var k := "sign_" + str(["RAM", "24H", "HOTEL", "NULL", "BYTES", "REBOOT"][rng.randi() % 6]); var t := _tile(k)
				is_ = Vector4(3, .5 + rng.randf() * 2, .1, rng.randf()); box(Vector3(b.position.x + 20, b.end.y, z - t.size.y * 3 - 10), Vector3(48, 8, t.size.y * 3), k, "", Color.WHITE, k); is_ = Vector4.ZERO; halo(Vector3(b.position.x + 44, b.end.y + 30, z - 60), 120, c, .45)
			elif rng.randf() < .3: halo(Vector3(b.end.x + 30, b.end.y + 30, z0 + 30), 130, NEON[[0, 0, 2, 1][rng.randi() % 4]], .5)

# ---------- la forêt : ses fils et ses arbres ----------
## Un fil : un ruban plat le long de points, qui ondule vers le bout. tints : une couleur par point.
func strand(p: PackedVector3Array, wide: float, tints: PackedColorArray, sway := 10.0, phase := 0.0) -> void:
	var o := _v.size(); var t := _tile("blank"); var n := p.size()
	for i in n:
		var d := p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]; var s := Vector3(-d.y, d.x, 0); s = (s.normalized() if s.length() > .1 else Vector3(1, 0, 0)) * wide / 2; var u := i / float(n - 1)
		for k: float in [-1, 1]:
			var q := p[i] + s * k; _v.append(Vector3(q.x, -q.y, q.z)); _n.append(Vector3(0, 0, 1)); _c.append(tints[i]); _u.append(Vector2(u, 0)); _a.append_array([t.position.x, t.position.y, 1, 1]); _b.append_array([1.0, sway * 100, phase, 0.0])
		if i: var b := o + i * 2; _i.append_array([b - 2, b - 1, b + 1, b - 2, b + 1, b])

## Un arbre à fils : un tronc de cuivre, et des fibres qui jaillissent, retombent, et luisent au bout. tone : sombre, moyen, clair, bout.
func crown(at: Vector3, rad: float, high: float, tone: Array, n := 420, trunk := true) -> void:
	if trunk: can(Vector2(at.x, at.y), rad * .15, at.z, at.z + high * .8, "coil", "coil", Color.WHITE, 9)
	for k in 4: lid(ring(Vector2(at.x, at.y), rad * [.86, .72, .52, .28][k], 12, k * .4), at.z + high * [.22, .42, .60, .76][k], "blank", (tone[0] as Color) * [.42, .52, .66, .85][k] * Color(1, 1, 1, .98))      # le sombre entre les fils
	var curl := (1.0 if rng.randf() < .5 else -1.0) * rng.randf_range(.4, .9); var root_z := at.z + high * .72
	for i in n:
		var a := i * TAU * .618034 + rng.randf_range(-.06, .06); var inner := i < n * .45; var far := rad * (rng.randf_range(.35, .70) if inner else rng.randf_range(.72, 1.05)); var up := high * (rng.randf_range(.30, .50) if inner else rng.randf_range(.10, .34)); var down := high * (rng.randf_range(.0, .22) if inner else rng.randf_range(.25, .62)); var k := rng.randf()
		var p := PackedVector3Array(); var c := PackedColorArray()
		for j in 7:
			var u := j / 6.0; var d := Vector2.from_angle(a + curl * pow(u, 1.4)) * far * u
			p.append(Vector3(at.x + d.x, at.y + d.y, root_z + up * sin(minf(u * 1.9, PI)) - down * u * u))
			var col: Color = (tone[0] as Color).lerp(tone[1] if k < .55 else tone[2], pow(u, .8)) * (.72 + .5 * u * k); col.a = .98; c.append(col)
		strand(p, 6.0 if k < .5 else 4.4, c, 9.0, a + at.x)
		if k > .40: is_ = Vector4(1, 0, a + at.x, 0); var e := p[6]; box(e - Vector3(3, 3, 2), Vector3(6, 6, 4), "", "tip", tone[3] if k > .7 else tone[2]); is_ = Vector4.ZERO

## Une piste lumineuse posée sur le sol : un signal y court.
func trace(p: Array, z: float, c: Color, speed := 22.0, wide := 4.0) -> void:
	var u := 0.0; is_ = Vector4(4, -speed, 0, 0)
	for i in p.size() - 1:
		var a: Vector2 = p[i]; var b: Vector2 = p[i + 1]; var s := (b - a).normalized().orthogonal() * wide / 2; var l := a.distance_to(b)
		quad(Vector3(a.x - s.x, a.y - s.y, z), Vector3(b.x - s.x, b.y - s.y, z), Vector3(b.x + s.x, b.y + s.y, z), Vector3(a.x + s.x, a.y + s.y, z), Vector3(0, 0, 1), "signal", Vector2(l / PT, 1), Color(c, .98), 1.0, Vector2(u, 0)); u += l / PT
	is_ = Vector4.ZERO

func wood_tiles() -> void:
	paint.tile("pid", 41, 13, func(p: DepthPaint) -> void: p.fill(Color("#e8d8b0"), .7); p.frame(0, 0, 41, 13, Color("#6a4a2a")); p.mid("init  1", 11, Color("#3a2418"), 13))
	paint.tile("coil", 24, 24, func(p: DepthPaint) -> void:
		p.fill(Color("#7c3d1e")); for j in range(0, 24, 3): p.r(0, j, 24, 1, Color("#d98a48")); p.r(0, j + 1, 24, 1, Color("#a85a2a")))
	paint.tile("bark", 48, 8, func(p: DepthPaint) -> void: p.fill(Color(.80, .80, .80)); p.r(0, 0, 48, 1, Color(1.1, 1.1, 1.1).clamp()); p.r(0, 7, 48, 1, Color(.42, .42, .46)); p.r(0, 3, 48, 1, Color(.64, .64, .68)); p.grain(22, Color(.96, .96, .96), 12); p.grain(14, Color(.55, .55, .6), 10))
	paint.tile("tip", 2, 2, func(p: DepthPaint) -> void: p.fill(Color.WHITE, .8))
	paint.tile("signal", 90, 1, func(p: DepthPaint) -> void: p.fill(Color("#1d3f52"), .1); p.r(60, 0, 14, 1, Color(.7, .7, .7), .8); p.r(74, 0, 8, 1, Color.WHITE, 1))
	paint.tile("ribbon", 30, 30, func(p: DepthPaint) -> void:
		var w: Array = [Color("#c8743a"), Color("#e0a05a"), Color("#4f8f86"), Color("#7c5a94"), Color("#b8493c"), Color("#c9b46a"), Color("#5a7f9c"), Color("#8d8577")]
		for j in 30: p.r(0, j, 30, 1, (w[j / 2 % 8] as Color) * (1.0 if j % 2 else .72)))
	paint.tile("slab", 64, 26, func(p: DepthPaint) -> void:      # la tranche du circuit : vernis, cuivre, fibre, cuivre
		p.fill(Color("#6a6240")); p.r(0, 0, 64, 2, Color("#6fd0a4")); p.r(0, 2, 64, 3, Color("#f0a04a")); p.r(0, 5, 64, 1, Color("#8a5426")); p.r(0, 15, 64, 2, Color("#c07a3c")); p.r(0, 23, 64, 3, Color("#2a2632")); p.grain(70, Color("#857b52"), 5); p.grain(50, Color("#4c4630"), 4))
	paint.tile("wires", 24, 40, func(p: DepthPaint) -> void:
		var w: Array = [Color("#c8743a"), Color("#4f8f86"), Color("#7c5a94"), Color("#c9b46a"), Color("#5a7f9c")]
		for i in 24: p.r(i, 0, 1, 40, (w[i / 3 % 5] as Color) * [1.0, .78, .5][i % 3])
		p.r(0, 18, 24, 3, Color("#15181e")); p.r(0, 18, 24, 1, Color("#6b7580")))
	paint.tile("plank", 40, 8, func(p: DepthPaint) -> void: p.fill(Color("#8a5a34")); p.r(0, 0, 40, 1, Color("#c08a50")); p.r(0, 7, 40, 1, Color("#4a2c1c")); p.grain(14, Color("#6d4326"), 9); p.r(0, 0, 1, 8, Color("#4a2c1c")); p.px(3, 3, Color("#2a1a14")); p.px(36, 3, Color("#2a1a14")))

# ---------- anneaux et dômes ----------
## Un anneau plat : l'image tourne avec lui, u le long du cercle, v vers le dehors.
func annulus(c: Vector2, r0: float, r1: float, z: float, key: String, tint := Color.WHITE, n := 40, from := 0.0, to := TAU) -> void:
	var u := 0.0
	for i in n:
		var a := lerpf(from, to, i / float(n)); var b := lerpf(from, to, (i + 1) / float(n)); var l := r1 * (b - a) / PT
		var p := Vector2.from_angle(a); var q := Vector2.from_angle(b)
		quad(Vector3(c.x + p.x * r1, c.y + p.y * r1, z), Vector3(c.x + q.x * r1, c.y + q.y * r1, z), Vector3(c.x + q.x * r0, c.y + q.y * r0, z), Vector3(c.x + p.x * r0, c.y + p.y * r0, z), Vector3(0, 0, 1), key, Vector2(l, (r1 - r0) / PT), Color(tint, .98), 1.0, Vector2(u, 0)); u += l
## La paroi d'un puits rond, vue du dedans.
func well(c: Vector2, rad: float, z1: float, z0: float, key: String, tint := Color.WHITE, n := 40, low := .5) -> void:
	var l := ring(c, rad, n); l.reverse(); wall(l, z1, z0, key, tint, true, low)
## Une demi-boule.
func dome(c: Vector3, rad: float, key: String, tint := Color.WHITE, flat := 1.0, n := 18, m := 7) -> void:
	for j in m:
		var a0 := j * PI / 2 / m; var a1 := (j + 1) * PI / 2 / m
		for i in n:
			var b0 := i * TAU / n; var b1 := (i + 1) * TAU / n
			var f := func(b: float, a: float) -> Vector3: return c + Vector3(cos(b) * cos(a), sin(b) * cos(a), sin(a) * flat) * rad
			var mid := Vector3(cos((b0 + b1) / 2) * cos((a0 + a1) / 2), sin((b0 + b1) / 2) * cos((a0 + a1) / 2), sin((a0 + a1) / 2)); var g := .55 + .6 * clampf(mid.dot(Vector3(-.45, -.35, .8)), 0, 1)
			quad(f.call(b0, a1), f.call(b1, a1), f.call(b1, a0), f.call(b0, a0), mid, key, Vector2(rad * (b1 - b0) * cos(a0), rad * (a1 - a0)) / PT, Color(tint.r * g, tint.g * g, tint.b * g, .98), 1.0, Vector2(rad * b0 / PT, (m - j) * rad * (a1 - a0) / PT))
