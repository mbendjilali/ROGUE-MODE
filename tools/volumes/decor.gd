extends RefCounted
## Essai : le décor de l'écran, bâti une seule fois en vrais volumes. Dans les objets, x et y sont ceux du jeu (y retourné pour Godot),
## z monte. Tout ce qui est à z = 0 tombe exactement où le jeu 2D le dessine.

const Rules := preload("regles.gd")
const Carte := preload("carte.gd")
const Floor := preload("sous_bois.gd")
const H := 1450.0                          # hauteur de l'œil

var root := Node3D.new()
var paper: ShaderMaterial                  # sol.gdshader
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _u := PackedVector2Array(); var _a := PackedFloat32Array(); var _b := PackedFloat32Array(); var _i := PackedInt32Array()
var _is := Vector4.ZERO                    # nature, rien, hauteur du sol à son pied, rayon ou hauteur
var _of := Vector2.ZERO                    # le milieu de l'objet
var _tint := 0.0
var _r := RandomNumberGenerator.new()
var _foot := 0.0                          # hauteur du sol sous les boîtes à venir
var reapers: Array = []
var mails: Array = []                      # ce qui court sur les fils tendus : [objet, d'où, vers où, son heure]
var young: Array = []                      # l'arbre qu'on lance : ses fenêtres, une à une, puis sa jauge
const SPROUT := 3                          # le buisson dont il prend la place

func point(p: Vector3, n: Vector3, uv: Vector2, k: float) -> void:
	_v.append(Vector3(p.x, -p.y, p.z)); _n.append(Vector3(n.x, -n.y, n.z)); _u.append(uv); _a.append_array([_is.x, k, _is.z, _is.w]); _b.append_array([_of.x, _of.y, _tint, 0])

func quad(p: Array, n: Vector3, uv: Array, k: Array) -> void:
	var o := _v.size()
	for i in 4: point(p[i], n, uv[i], k[i])
	_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

func lid(line: PackedVector2Array, z: float) -> void:
	var o := _v.size()
	for p in line: point(Vector3(p.x, p.y, z), Vector3(0, 0, 1), p, 0)
	for i in Geometry2D.triangulate_polygon(line): _i.append(o + i)

## Un disque à la hauteur z ; from et read : le rond qu'il lit sur la feuille peinte.
func disc(c: Vector2, r: float, z: float, from: Vector2, read: float, k: float, n := 28) -> void:
	var o := _v.size(); point(Vector3(c.x, c.y, z), Vector3(0, 0, 1), from, k)
	for i in n: var d := Vector2.from_angle(i * TAU / n); point(Vector3(c.x + d.x * r, c.y + d.y * r, z), Vector3(0, 0, 1), from + d * read, k); _i.append_array([o, o + 1 + i, o + 1 + (i + 1) % n])

func _done() -> void:
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_CUSTOM0] = _a; a[Mesh.ARRAY_CUSTOM1] = _b; a[Mesh.ARRAY_INDEX] = _i
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = paper; o.extra_cull_margin = 16384; root.add_child(o)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _u = PackedVector2Array(); _a = PackedFloat32Array(); _b = PackedFloat32Array(); _i = PackedInt32Array()

func build() -> void:
	var from: Vector2 = Rules.HERE; var t: float = Rules.STEP * Rules.tall; _r.seed = 8
	var on := func(l: PackedVector2Array) -> PackedVector2Array: return Transform2D(0, from) * l
	var all: PackedVector2Array = on.call(PackedVector2Array([Vector2(-400, -400), Vector2(2000, -400), Vector2(2000, 1300), Vector2(-400, 1300)]))
	if t == 0: lid(all, 0)
	else:
		var low: PackedVector2Array = on.call(Rules.low_side()); var high: PackedVector2Array = on.call(Rules.high_side())
		for a: PackedVector2Array in Geometry2D.clip_polygons(all, low): for b: PackedVector2Array in Geometry2D.clip_polygons(a, high): lid(b, 0)
		for a: PackedVector2Array in Geometry2D.intersect_polygons(all, low): lid(a, -t)
		for a: PackedVector2Array in Geometry2D.intersect_polygons(all, high): lid(a, t)
		_is = Vector4(7, 0, 0, 0); _of = Vector2.ZERO; _tint = 0
		for r: Array in Rules.RAMPS: _cascade(Rect2(r[0].position + from, r[0].size), r[1])
		for s: Array in Rules.stairs(): _face(s[0] + from, s[1] + from)
	for i in Carte.TREES.size(): _tree(Carte.TREES[i], i)
	for i in Carte.BUSHES.size():
		if i == SPROUT: continue
		var b: Array = Carte.BUSHES[i]; var c: Vector2 = b[0] + from
		_crown(c, Rules.ground(c), b[1] * 1.25, 34, Floor.crown_at(Carte.TREES.size() + i), b[1] * 1.7, 9)
	for l: Array in Carte.LAMPS: _lamp(l[0] + from)
	_grass()
	_done()
	for q: Array in Carte.REAPERS: reapers.append(_reaper(q))
	_launch(Carte.BUSHES[SPROUT][0] + from)
	for q: Array in Carte.LINES: _line(q[0], q[1])

# ---------- ce qui est construit : marches, réverbères, fenêtres, faucheurs ----------
## Une boîte de couleur unie. p : son coin en haut à gauche et en bas. glow : ce qu'elle éclaire toute seule ; kind 12 : un curseur, qui clignote.
func _box(p: Vector3, s: Vector3, c: Color, glow := 0.0, kind := 9.0) -> void:
	_is = Vector4(kind, 0, _foot, glow); _of = Vector2(c.r, c.g); _tint = c.b; _block(p, s)
func _block(p: Vector3, s: Vector3, front := Rect2(), top := Rect2()) -> void:
	var q := p + s; var no := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; const K := [1, 1, 0, 0]
	var f := _corners(front); var t := _corners(top)
	quad([Vector3(p.x, p.y, q.z), Vector3(q.x, p.y, q.z), Vector3(q.x, q.y, q.z), Vector3(p.x, q.y, q.z)], Vector3(0, 0, 1), t if top.has_area() else no, [1, 1, 1, 1])
	quad([Vector3(p.x, q.y, q.z), Vector3(q.x, q.y, q.z), Vector3(q.x, q.y, p.z), Vector3(p.x, q.y, p.z)], Vector3(0, 1, 0), f if front.has_area() else no, K)
	for x: float in [p.x, q.x]: quad([Vector3(x, p.y, q.z), Vector3(x, q.y, q.z), Vector3(x, q.y, p.z), Vector3(x, p.y, p.z)], Vector3(signf(x - p.x - 1), 0, 0), f if front.has_area() else no, K)
static func _corners(b: Rect2) -> Array: return [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]

## Un escalier : cinq fenêtres en cascade. Le devant d'une marche est sa barre de titre, le dessus est la fenêtre, usée par les pas.
func _cascade(b: Rect2, z: float) -> void:
	const N := 5; var deep := b.size.y / N; var high: float = Rules.STEP / N
	for i in N:
		var y := b.end.y - i * deep; var x := b.position.x + (i - 2) * 2.0
		_block(Vector3(x, b.position.y, z), Vector3(b.size.x, y - b.position.y, (i + 1) * high - 5))
		_block(Vector3(x - 3, y - deep - 2, z + i * high), Vector3(b.size.x + 6, deep + 5, high), Rect2(Floor.bar_at(i), Vector2(Floor.BAR * 3)), Rect2(Floor.bar_at(N), Vector2(Floor.BAR * 3)))

## Un réverbère : un socle, un mât, une lanterne à quatre vitres, et la lumière qui tombe. L'ampoule est à la hauteur que dit la règle.
func _lamp(c: Vector2) -> void:
	var z: float = Rules.ground(c); var b: float = Rules.BULB; _foot = z; var iron := Color("#2c3448"); var pale := Color("#5c6a90")
	_box(Vector3(c.x - 11, c.y - 9, z), Vector3(22, 18, 5), iron); _box(Vector3(c.x - 7, c.y - 6, z + 5), Vector3(14, 12, 7), pale)
	_box(Vector3(c.x - 3.5, c.y - 3.5, z + 12), Vector3(7, 7, b - 24), iron); _box(Vector3(c.x - 6, c.y - 5, z + 40), Vector3(12, 10, 4), pale)
	_box(Vector3(c.x - 13, c.y - 11, z + b - 12), Vector3(26, 22, 4), pale)
	_box(Vector3(c.x - 11, c.y - 9, z + b - 8), Vector3(22, 18, 26), Color(1, .80, .44), 1)
	for x: float in [-13, 10]: for y: float in [-11, 8]: _box(Vector3(c.x + x, c.y + y, z + b - 8), Vector3(3, 3, 26), iron)
	for i in 4: var w := 34.0 - i * 9; _box(Vector3(c.x - w / 2, c.y - w * .44, z + b + 18 + i * 5), Vector3(w, w * .88, 5), pale if i == 0 else iron)
	_ring(c, 11, z, 74, z + 1, 0, 13, z + b - 12, 1, 0)

## Une fenêtre a poussé dans le feuillage.
func _pane(c: Vector2, z: float, what: int) -> void:
	_is = Vector4(10, 0, z, 0); _of = c; _tint = 0; var s := Vector2(Floor.PANEL * 3) * Vector2(1, 1.25)
	var up := Vector3((Rules.HERE.x + 800 - c.x) * s.y / H, 0, s.y); var a := Vector3(c.x - s.x / 2, c.y, z); var b := a + Vector3(s.x, 0, 0)      # inclinée pour rester droite à l'écran
	quad([a + up, b + up, b, a], Vector3(0, 1, 0), _corners(Rect2(Floor.panel_at(what), Vector2(Floor.PANEL * 3))), [1, 1, 0, 0])

## Une feuille : une petite fenêtre debout, et son ombre juste derrière. lit : ce qu'elle reçoit de jour.
func _sheet(c: Vector2, z: float, from: Vector2, pts: Vector2, size: float, lit: float, base: float) -> void:
	_is = Vector4(13, 0, base, lit); _of = c; _tint = 0; var s := pts * 3 * size; s.y *= 1.25
	var up := Vector3((Rules.HERE.x + 800 - c.x) * s.y / H, 0, s.y); var a := Vector3(c.x - s.x / 2, c.y, z); var b := a + Vector3(s.x, 0, 0); var o := Vector3(5, -1.5, -6)
	quad([a + up + o, b + up + o, b + o, a + o], Vector3(0, 1, 0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 0, 0])
	quad([a + up, b + up, b, a], Vector3(0, 1, 0), _corners(Rect2(from, pts * 3)), [1, 1, 0, 0])

## Un feuillage de fenêtres, en cascade sur un dôme : celles du bas dans l'ombre, celles du haut au jour.
func _leaves(c: Vector2, z: float, r: float, high: float, tint: int, base: float) -> void:
	var size := clampf(r / 78, .78, 1.2)
	for row: Array in [[.72, .80, 2, .92, -1.0], [-.22, .92, 4, .66, 1.0], [.12, 1.0, 5, .86, 1.0], [.48, .86, 4, 1.06, 1.0], [.84, .56, 3, 1.26, 1.0], [1.14, .12, 1, 1.5, 1.0]]:
		for i in row[2]:
			var a := lerpf(.10, PI - .10, (i + .5) / row[2] + _r.randf_range(-.05, .05)); var p: Vector2 = c + Vector2(cos(a), sin(a) * .72 * row[4]) * r * row[1]
			_sheet(p, z + (high + 34) * row[0] + _r.randf_range(-7, 7), Floor.leaf_at(tint, 6 if _r.randf() < .10 else _r.randi_range(0, 5)), Vector2(Floor.LEAF), size * _r.randf_range(.92, 1.12), row[3], base)

## L'arbre qu'on vient de lancer : il pousse fenêtre par fenêtre, puis il recommence.
func _launch(c: Vector2) -> void:
	var z: float = Rules.ground(c)
	for j in 4: _ring(c, 2, z, 9 - j * .8, z + j * 24, j / 4.0, 8.2 - j * .8, z + j * 24 + 24, (j + 1) / 4.0, 1)
	_done()
	for q: Array in [[-26, 70, .85], [24, 76, .9], [0, 92, 1.0], [-34, 104, 1.0], [32, 110, 1.05], [2, 126, 1.15], [-18, 146, 1.2], [18, 152, 1.25], [0, 176, 1.35]]:
		_sheet(c + Vector2(q[0], 14 - absf(q[0]) * .3), z + q[1], Floor.leaf_at(1, young.size() % 7), Vector2(Floor.LEAF), .82, q[2], z); _done(); young.append(root.get_child(-1))
	_sheet(c + Vector2(0, 26), z + 14, Floor.LOADING, Vector2(34, 14), 1, 1.5, z); _done()
	_foot = z; _box(Vector3(0, 0, 0), Vector3(90, 1, 10), Color("#7dffb0"), 1); _done(); var bar: Node3D = root.get_child(-1); bar.position = Vector3(c.x - 45, -(c.y + 27.5), z + 18.5); young.append(bar)

## Un fil tendu d'un arbre à l'autre, et un message qui y court.
static func _hang(a: Vector3, b: Vector3, k: float) -> Vector3: return a.lerp(b, k) - Vector3(0, 0, a.distance_to(b) * .32 * k * (1 - k))
func _line(i: int, j: int) -> void:
	var e := []; for n: int in [i, j]: var t: Array = Carte.TREES[n]; var c: Vector2 = t[0] + Rules.HERE; e.append(Vector3(c.x, c.y + 4, Rules.ground(c) + t[3] + (t[5] * .52 if t[2] == Carte.FIR else -14.0)))
	for s: float in [0, 7]: for k in 18: 
		var p := _hang(e[0], e[1], k / 18.0) + Vector3(0, 0, s); var q := _hang(e[0], e[1], (k + 1) / 18.0) + Vector3(0, 0, s); var c := Color("#48d8c0") if s else Color("#e08a4a")
		_is = Vector4(9, 0, 0, .55); _of = Vector2(c.r, c.g); _tint = c.b; quad([p + Vector3(0, 0, 3), q + Vector3(0, 0, 3), q, p], Vector3(0, 1, 0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 0, 0])
	_done(); _foot = 0
	_box(Vector3(-15, 0, -20), Vector3(30, 2, 21), Color("#fff4dc"), .75)
	for k in 5: for x: float in [-13.5 + k * 3, 10.5 - k * 3]: _box(Vector3(x, 2, -2.5 - k * 2.4), Vector3(3, 1, 3), Color("#8a6a58"), .5)
	_box(Vector3(-3, 3, -15), Vector3(6, 1, 6), Color("#ff5a4a"), 1); _done(); mails.append([root.get_child(-1), e[0], e[1], mails.size() * .37])

## Un faucheur : une pèlerine, deux yeux, et les ciseaux de « Couper », plus grands que lui. Rend [corps, lame, lame, arbre, travail, dépôt, hauteur, où il est, son heure].
func _reaper(q: Array) -> Array:
	var from: Vector2 = Rules.HERE; var z: float = Rules.ground(q[1] + from); _foot = z; var coat := Color("#b4a4d8"); var o := []
	for i in 4: var w := 34.0 - i * 4; _box(Vector3(-w / 2, -w * .36, i * 9), Vector3(w, w * .72, 9), coat.darkened(.34 - .1 * i), .22)
	_box(Vector3(-13, -10, 36), Vector3(26, 20, 19), coat.lightened(.10), .28); _box(Vector3(-9, -7, 55), Vector3(18, 13, 5), coat, .28); _box(Vector3(-4, -6, 60), Vector3(8, 8, 6), coat, .28); _box(Vector3(-9, 9, 38), Vector3(18, 2, 13), Color("#141020"))
	for x: float in [-6, 3]: _box(Vector3(x, 11, 42), Vector3(3.5, 1, 6), Color("#f4f0ff"), 1)
	for i in 5: _box(Vector3(-20 + i * 2, -14 + i, 20 + i * 5), Vector3(38, 3, 3), Color("#c8c8d0").darkened(i * .08))      # son fagot de fils
	_done(); o.append(root.get_child(-1))
	for s: float in [-1, 1]:
		_box(Vector3(0, -2.5, 0), Vector3(40, 5, 4), Color("#e4ecf4") if s > 0 else Color("#b8c4d4"), .4)
		for r: Array in [[-24, -s * 3 - 2, 24, 4], [-24, -s * 15 - 2, 16, 4], [-24, minf(-s * 3, -s * 15), 4, 12], [-11, minf(-s * 3, -s * 15), 4, 12]]: _box(Vector3(r[0], r[1], 0), Vector3(r[2], r[3], 5), Color("#f0a0e8"), .4)
		_done(); o.append(root.get_child(-1))
	return o + [q[0], q[1] + from, q[2] + from, z, q[1] + from, 0.0]

## Ils coupent, portent, reviennent. dt n'y change rien : tout se lit dans l'heure.
func work(time: float) -> void:
	var grown := fposmod(time * .11 + .35, 1.25)
	for i in young.size() - 1: (young[i] as Node3D).visible = grown > (i + .6) / (young.size() - 1)
	(young[-1] as Node3D).scale = Vector3(clampf(floorf(grown * 15) / 15, .04, 1), 1, 1)
	for q: Array in mails:
		var k := pingpong(time * .10 + q[3], 1.0); var p := _hang(q[1], q[2], k); (q[0] as Node3D).position = Vector3(p.x, -p.y - 2, p.z); (q[0] as Node3D).rotation.y = .10 * sin(time * 3 + q[3] * 9)
	for i in reapers.size():
		var r: Array = reapers[i]; var t := fposmod(time + i * 3.7, 11.0); var k := smoothstep(4.0, 6.2, t) * (1 - smoothstep(8.4, 10.6, t)); var at: Vector2 = r[4].lerp(r[5], k)
		var moving := k > .01 and k < .99; var snip := absf(sin(t * 3.2)) if t < 3.6 else .12; var tree: Vector2 = Carte.TREES[r[3]][0] + Rules.HERE; var hop := absf(sin(time * 9)) * 4 if moving else 0.0
		(r[0] as Node3D).position = Vector3(at.x, -at.y, r[6] + hop)
		var aim: float = (tree - at).angle() if t < 4 else (r[5] - r[4]).angle() if t < 8.4 else (r[4] - r[5]).angle(); var hold := at + Vector2.from_angle(aim) * 12 + Vector2(0, 14)
		for j in 2: var b: Node3D = r[1 + j]; b.position = Vector3(hold.x, -hold.y, r[6] + 26 + hop); b.scale = Vector3.ONE * 1.35; b.rotation.z = -aim + (.05 + .45 * snip) * (1 if j else -1)
		r[7] = at; r[8] = t

## Un arbre à threads, entier : des fils sortent de terre, se tressent en tronc, montent, et retombent.
func _tree(t: Array, i: int) -> void:
	var c: Vector2 = t[0] + Rules.HERE; var z: float = Rules.ground(c); var r: float = t[1]; const M := 9
	var high: float = t[3] + 24; var dead := i in Carte.DEAD
	if dead: high = 150
	for j in M:
		var u := j / float(M); var w := (j + 1) / float(M)
		_ring(c, 2, z, r * (.40 + .64 * pow(1 - u, 4.0)), z + high * u, u, r * (.40 + .64 * pow(1 - w, 4.0)), z + high * w, w, 4.0 if dead else float(t[6]))
	if dead:                                 # quelques fils gris pendent encore, et une fenêtre qui ne répond plus
		for q: Array in [[.62, 74.0], [.40, 104.0]]: _ring(c, 5, z, 74 * q[0], z + q[1], 0, 9, z + 156, 1, 4.1)
		_pane(c + Vector2(0, 40), z + 92, Floor.PANELS.size() - 1); return
	if t[2] == Carte.WIDE:
		for q: Array in [[1.0, -26.0, .34], [.90, 2.0, .52]]: _ring(c, 5, z, t[4] * q[0], z + t[3] + q[1], 0, t[4] * .80, z + t[3] + t[5] * q[2] + 8, 1, t[6] + .3)      # les fils retombent tout autour
		_crown(c, z + t[3], t[4] * .86, t[5] * .9, Floor.crown_at(i), minf(t[4], 88), 9, .34)      # le sombre entre les fenêtres
		_leaves(c, z + t[3], t[4], t[5], t[6], z)
		if i % 2: _pane(c + Vector2(0, t[4] + 9), z + t[3] - 34, i % (Floor.PANELS.size() - 1))
		return
	const N := 6
	for j in N:                              # un sapin : des fenêtres de plus en plus petites, chacune avec sa frange de fils
		var u := j / float(N); var foot: float = z + t[3] + t[5] * u * .86; var wide: float = t[4] * (1 - u * .86)
		_ring(c, 5, z, wide * 1.04, foot, 0, wide * .74, foot + t[5] * .15, 1, t[6] + .1 * j)
		var w := wide * 1.72; var n := 0; for q in Floor.WIDTHS.size(): if absf(Floor.WIDTHS[q] * 3 - w) < absf(Floor.WIDTHS[n] * 3 - w): n = q
		var x := c.x - w / 2 + _r.randf_range(-.07, .07) * w; var pts := Vector2(Floor.WIDTHS[n], 8) * 3
		_is = Vector4(13, 0, z, .74 + .13 * j); _of = c; _tint = 0
		_block(Vector3(x, c.y - w * .36, foot + t[5] * .13), Vector3(w, w * .72, 25), Rect2(Floor.tier_at(t[6], n, (i + j) % 2), pts), Rect2(Floor.body_at(t[6]), Vector2(minf(w, 156), minf(w * .72, 108))))

## Un anneau de paroi, d'un cercle à l'autre.
func _ring(c: Vector2, kind: float, z: float, r0: float, z0: float, k0: float, r1: float, z1: float, k1: float, tint: float) -> void:
	_is = Vector4(kind, 0, z, r0); _of = c; _tint = tint; const N := 24
	for k in N:
		var d := Vector2.from_angle(k * TAU / N); var e := Vector2.from_angle((k + 1) * TAU / N); var m := (d + e).normalized()
		quad([Vector3(c.x + d.x * r1, c.y + d.y * r1, z1), Vector3(c.x + e.x * r1, c.y + e.y * r1, z1), Vector3(c.x + e.x * r0, c.y + e.y * r0, z0), Vector3(c.x + d.x * r0, c.y + d.y * r0, z0)], Vector3(m.x, m.y, 0), [c, c, c, c], [k1, k1, k0, k0])

func _crown(c: Vector2, z: float, r: float, high: float, from: Vector2, read: float, n: int, low := 0.0) -> void:
	_is = Vector4(4, 0, Rules.ground(c), r); _of = c
	for i in n:
		var k := lerpf(low, 1, i / float(n - 1)); var wide := lerpf(.84, 1.0, minf(k / .22, 1)) * sqrt(maxf(0, 1 - .86 * pow(maxf(0, k - .22) / .78, 2)))
		disc(c, r * wide, z + high * k, from, read * .90, k)

## L'herbe : des brins debout, jamais sur le sentier.
func _grass() -> void:
	for i in 900:
		var p := Vector2(_r.randf_range(-60, 1660), _r.randf_range(150, 960)); var c: Vector2 = p + Rules.HERE; var z: float = Rules.ground(c)
		if Carte.on_path(p) < 42 or Rules.RAMPS.any(func(q: Array) -> bool: return (q[0] as Rect2).grow(10).has_point(p)) or Carte.LAMPS.any(func(l: Array) -> bool: return p.distance_to(l[0]) < 50): continue
		_is = Vector4(8, 0, z, 0); _of = c; _tint = _r.randf()
		for k in 4:
			var x := c.x + (k - 1.5) * 4.5; var tip := x + (k - 1.5) * 3 + _r.randf_range(-3, 3); var o := _v.size(); var tall := _r.randf_range(16, 32)
			for q: Array in [[Vector3(x - 1.8, c.y, z), 0.0], [Vector3(x + 1.8, c.y, z), 0.0], [Vector3(tip, c.y, z + tall), 1.0]]: point(q[0], Vector3(0, 1, 0), c, q[1])
			_i.append_array([o, o + 1, o + 2])

	for i in 46:                             # et parmi eux, des curseurs de texte, qui attendent qu'on écrive
		var p := Vector2(_r.randf_range(20, 1580), _r.randf_range(210, 890)); var c: Vector2 = p + Rules.HERE
		if Carte.on_path(p) < 46 or Rules.RAMPS.any(func(q: Array) -> bool: return (q[0] as Rect2).grow(24).has_point(p)) or Carte.TREES.any(func(t: Array) -> bool: return p.distance_to(t[0]) < t[1] + 14) or Rules._on_a_step(c + Vector2(0, 9)): continue
		_foot = Rules.ground(c); var tone := Color(.92, 1, .90); var beat := .5 + .5 * _r.randf()
		for q: Array in [[-1.5, 0, 3, 33], [-6, 0, 12, 4], [-6, 33, 12, 4]]: _box(Vector3(c.x + q[0], c.y, _foot + q[1]), Vector3(q[2], 2, q[3]), tone, beat, 12)

## La paroi d'une marche : là où le sol n'est pas à la même hauteur des deux côtés du trait.
func _face(a: Vector2, b: Vector2) -> void:
	_tint = 0
	var n := maxi(1, ceili(a.distance_to(b) / 10)); var d := a.direction_to(b); var s := d.orthogonal()
	for i in n:
		var p := a.lerp(b, i / float(n)); var q := a.lerp(b, (i + 1) / float(n)); var m := d * .5
		var l := [Rules.ground(p + m + s * 1.5), Rules.ground(q - m + s * 1.5)]; var r := [Rules.ground(p + m - s * 1.5), Rules.ground(q - m - s * 1.5)]
		if absf(l[0] - r[0]) < 2 and absf(l[1] - r[1]) < 2: continue
		var out := -s if l[0] + l[1] > r[0] + r[1] else s; var top: Array = l if out == -s else r; var foot: Array = r if out == -s else l
		_is = Vector4(1, 0, foot[0], maxf(3, top[0] - foot[0]))
		quad([Vector3(p.x, p.y, top[0]), Vector3(q.x, q.y, top[1]), Vector3(q.x, q.y, foot[1]), Vector3(p.x, p.y, foot[0])], Vector3(out.x, out.y, 0), [p, q, q, p], [1, 1, 0, 0])
