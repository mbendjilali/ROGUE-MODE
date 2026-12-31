extends RefCounted
## Essai : le décor de l'écran, bâti une seule fois en vrais volumes à partir de la vraie carte. Dans les objets, x et y sont ceux du
## jeu (y retourné pour Godot), z monte. Tout ce qui est à z = 0 tombe exactement où le jeu 2D le dessine.

const Rules := preload("regles.gd")
const H := 1000.0                          # hauteur de l'œil

var root := Node3D.new()
var paper: ShaderMaterial                  # sol.gdshader
var world: World
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _u := PackedVector2Array(); var _a := PackedFloat32Array(); var _b := PackedFloat32Array(); var _i := PackedInt32Array()
var _is := Vector4.ZERO
var _of := Vector2.ZERO

func point(p: Vector3, n: Vector3, uv: Vector2, k: float) -> void:
	_v.append(Vector3(p.x, -p.y, p.z)); _n.append(Vector3(n.x, -n.y, n.z)); _u.append(uv); _a.append_array([_is.x, k, _is.z, _is.w]); _b.append_array([_of.x, _of.y, 0, 0])

func quad(p: Array, n: Vector3, uv: Array, k: Array) -> void:
	var o := _v.size()
	for i in 4: point(p[i], n, uv[i], k[i])
	_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

func lid(line: PackedVector2Array, z: float) -> void:
	var o := _v.size()
	for p in line: point(Vector3(p.x, p.y, z), Vector3(0, 0, 1), p, 0)
	for i in Geometry2D.triangulate_polygon(line): _i.append(o + i)

## Un disque à la hauteur z ; read : le rayon qu'il lit sur le circuit.
func disc(c: Vector2, r: float, z: float, read: float, k: float, n := 28) -> void:
	var o := _v.size(); point(Vector3(c.x, c.y, z), Vector3(0, 0, 1), c, k)
	for i in n: var d := Vector2.from_angle(i * TAU / n); point(Vector3(c.x + d.x * r, c.y + d.y * r, z), Vector3(0, 0, 1), c + d * read, k); _i.append_array([o, o + 1 + i, o + 1 + (i + 1) % n])

func can(c: Vector2, r: float, z: float, high: float, n := 28) -> void:
	_is = Vector4(2, 0, z, r); _of = c
	for i in n:
		var d := Vector2.from_angle(i * TAU / n); var e := Vector2.from_angle((i + 1) * TAU / n); var m := (d + e).normalized()
		quad([Vector3(c.x + d.x * r, c.y + d.y * r, z + high), Vector3(c.x + e.x * r, c.y + e.y * r, z + high), Vector3(c.x + e.x * r, c.y + e.y * r, z), Vector3(c.x + d.x * r, c.y + d.y * r, z)], Vector3(m.x, m.y, 0), [c + d * r * .96, c + e * r * .96, c + e * r * .96, c + d * r * .96], [1, 1, 0, 0])
	_is.x = 3; disc(c, r, z + high, r, 1)

func _done() -> void:
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_CUSTOM0] = _a; a[Mesh.ARRAY_CUSTOM1] = _b; a[Mesh.ARRAY_INDEX] = _i
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = paper; o.extra_cull_margin = 16384; root.add_child(o)

func build(w: World) -> void:
	world = w; var from: Vector2 = Rules.HERE; var t: float = Rules.STEP * Rules.tall
	var on := func(l: PackedVector2Array) -> PackedVector2Array: return Transform2D(0, from) * l
	var all: PackedVector2Array = on.call(PackedVector2Array([Vector2(-420, -420), Vector2(2020, -420), Vector2(2020, 1320), Vector2(-420, 1320)]))
	var low: PackedVector2Array = on.call(Rules.low_side()); var high: PackedVector2Array = on.call(Rules.high_side())
	_is = Vector4.ZERO
	if t == 0: lid(all, 0)
	else:
		for a: PackedVector2Array in Geometry2D.clip_polygons(all, low): for b: PackedVector2Array in Geometry2D.clip_polygons(a, high): lid(b, 0)
		lid(low, -t)
		var cut := Rect2(Rules.RAMPS[3][0].position + from, Rules.RAMPS[3][0].size)
		for a: PackedVector2Array in Geometry2D.clip_polygons(high, PackedVector2Array([cut.position - Vector2(9, 0), Vector2(cut.end.x, cut.position.y), cut.end, Vector2(cut.position.x - 9, cut.end.y)])): lid(a, t)
		for r: Array in Rules.RAMPS:
			var b := Rect2(r[0].position + from, r[0].size); var lo: float = r[2] * Rules.tall; var hi: float = r[3] * Rules.tall
			var c := [b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]
			var z := [hi, hi, lo, lo] if r[1] == Vector2.UP else [lo, hi, hi, lo]
			quad([Vector3(c[0].x, c[0].y, z[0]), Vector3(c[1].x, c[1].y, z[1]), Vector3(c[2].x, c[2].y, z[2]), Vector3(c[3].x, c[3].y, z[3])], Vector3(0, 0, 1), c, [0, 0, 0, 0])
		for s: Array in Rules.stairs(): _face(s[0] + from, s[1] + from)
	for l: PackedVector2Array in Under.edges(): _hole(l)
	for q: Dictionary in w.harness: _cable(q.p, q.r)
	for b in w.props:
		var c := Vector2(b.x + b.w / 2, b.y + b.h / 2); var r := b.w / 2
		if not Rect2(from, World.SCREEN).grow(380).has_point(c): continue
		var z: float = Rules.ground(c); var h := (.10 if b.kind == "tree" else .05) + r * .0006; h = H * h / (1 + h)
		if b.kind != "tree": can(c, r, z, h); continue
		_is = Vector4(4, 0, z, r); _of = c
		for i in 18: var k := i / 17.0; var wide := sqrt(1 - .62 * k * k); disc(c, r * wide, z + 1 + h * k, r * .99, k)
	_done()

## La paroi d'une marche : là où le sol n'est pas à la même hauteur des deux côtés du trait.
func _face(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 10)); var d := a.direction_to(b); var s := d.orthogonal()
	for i in n:
		var p := a.lerp(b, i / float(n)); var q := a.lerp(b, (i + 1) / float(n)); var m := d * .5
		var l := [Rules.ground(p + m + s * 1.5), Rules.ground(q - m + s * 1.5)]; var r := [Rules.ground(p + m - s * 1.5), Rules.ground(q - m - s * 1.5)]
		if absf(l[0] - r[0]) < 2 and absf(l[1] - r[1]) < 2: continue
		var out := -s if l[0] + l[1] > r[0] + r[1] else s; var top: Array = l if out == -s else r; var foot: Array = r if out == -s else l
		_is = Vector4(1, 0, foot[0], maxf(3, top[0] - foot[0]))
		quad([Vector3(p.x, p.y, top[0]), Vector3(q.x, q.y, top[1]), Vector3(q.x, q.y, foot[1]), Vector3(p.x, p.y, foot[0])], Vector3(out.x, out.y, 0), [p, q, q, p], [1, 1, 0, 0])

## La tranche du circuit, au bord d'une crevasse.
func _hole(l: PackedVector2Array) -> void:
	if not Rect2(Rules.HERE, World.SCREEN).grow(100).has_point(l[0]): return
	for i in l.size():
		var a := l[i]; var b := l[(i + 1) % l.size()]; var s := a.direction_to(b).orthogonal(); if not Geometry2D.is_polygon_clockwise(l): s = -s
		var za: float = Rules.ground(a); var zb: float = Rules.ground(b); if absf(za - zb) > 20: zb = za
		_is = Vector4(6, 0, za, 78)
		quad([Vector3(a.x, a.y, za), Vector3(b.x, b.y, zb), Vector3(b.x, b.y, zb - 78), Vector3(a.x, a.y, za - 78)], Vector3(s.x, s.y, 0), [a, b, b, a], [1, 1, 0, 0])

## Une nappe de câbles : le dessin du sol, bombé.
func _cable(line: PackedVector2Array, r: float) -> void:
	if not Rect2(line[0], Vector2.ZERO).expand(line[-1]).grow(40).intersects(Rect2(Rules.HERE, World.SCREEN).grow(300)): return
	var fine := PackedVector2Array()
	for i in line.size() - 1: var n := maxi(1, int(line[i].distance_to(line[i + 1]) / 24)); for k in n: fine.append(line[i].lerp(line[i + 1], k / float(n)))
	fine.append(line[-1]); r += 5; const N := 8
	for k in N:
		var a := PI * k / N; var b := PI * (k + 1) / N; var p := Board_beside(fine, -cos(a) * r); var q := Board_beside(fine, -cos(b) * r)
		for i in fine.size() - 1:
			var z: float = Rules.ground(fine[i]); var y: float = Rules.ground(fine[i + 1]); _is = Vector4(5, 0, z, r)
			quad([Vector3(p[i].x, p[i].y, z + sin(a) * 40), Vector3(p[i + 1].x, p[i + 1].y, y + sin(a) * 40), Vector3(q[i + 1].x, q[i + 1].y, y + sin(b) * 40), Vector3(q[i].x, q[i].y, z + sin(b) * 40)], Vector3(0, 0, 1), [p[i], p[i + 1], q[i + 1], q[i]], [sin(a), sin(a), sin(b), sin(b)])
	for e: Vector2 in [line[0], line[-1]]: for k in 6: var u := k / 5.0; _is = Vector4(5, 0, Rules.ground(e), r); disc(e, r * sqrt(1 - u * u * .98), Rules.ground(e) + 1 + 39 * u, r, u, 16)

static func Board_beside(line: PackedVector2Array, off: float) -> PackedVector2Array: return preload("res://board.gd")._beside(line, off)
