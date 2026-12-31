extends SubViewport
## Le colisée en vrais volumes, en 534 × 300 points : le mur de la piste, les gradins, les passages, la loge et les blocs.
## Le sol reste à plat, peint par socket_board.gd : à la hauteur 0, un point de la règle est au même endroit à l'écran.
## Rien n'y bouge : une image suffit, refaite quand un bloc se fend ou tombe.

const H := 1200.0                        # hauteur de l'œil
const EYE := Vector2(800, 860)           # au bord sud de la piste : on voit de face le mur du nord, et aucun mur ne cache le sol
const WALL := 108.0                       # le mur de la piste
const TIERS := 6
const DEEP := 26.0                       # un gradin : sa profondeur, sa marche
const RISE := 20.0
const TALL := 62.0                       # un bloc
const SLACK := 34.0                      # au sud d'un passage, le mur recule : penché vers nous, il couvrirait le chemin
const GOLD := Color("#e8bd62")
const LIT := Color("#ffd27a")
const DARK := Color("#1b1238")
const STONE := Color("#4fb3dc")
const PALE := Color("#a996f4")
const FIN := Color("#a8233f")            # une ailette, et sa tranche
const EDGE := Color("#ee5a72")

var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _c := PackedColorArray(); var _u := PackedVector2Array(); var _i := PackedInt32Array()
var _paint := ShaderMaterial.new()
var _stands := MeshInstance3D.new()
var _blocks := MeshInstance3D.new()

func _init() -> void:
	size = Vector2i(534, 300); own_world_3d = true; transparent_bg = true; render_target_update_mode = UPDATE_DISABLED; msaa_3d = Viewport.MSAA_DISABLED
	_paint.shader = preload("res://shaders/bowl.gdshader")
	var lens := Camera3D.new(); const NEAR := 20.0; const K := NEAR / H
	lens.position = Vector3(EYE.x, -EYE.y, H); lens.set_frustum(900 * K, Vector2(801 - EYE.x, EYE.y - 450) * K, NEAR, 3000)
	add_child(lens); add_child(_stands); add_child(_blocks)
	_build(); _done(_stands)

## Où l'on voit, à l'écran, un point posé à la hauteur z ; et l'inverse.
static func seen(p: Vector2, z: float) -> Vector2: return EYE + (p - EYE) * H / (H - z)
static func under(s: Vector2, z: float) -> Vector2: return EYE + (s - EYE) * (H - z) / H

## Les blocs encore debout.
func lay(blocks: Array[Fight.Block]) -> void:
	for b in blocks: _block(b)
	_done(_blocks); render_target_update_mode = UPDATE_ONCE

# ---------- de quoi bâtir ----------

func _quad(p: Array, n: Vector3, c: Color, glow := 0.0, along := 0.0) -> void:
	var o := _v.size(); var wide: float = (p[0] as Vector3).distance_to(p[1])
	for k in 4:
		_v.append(Vector3(p[k].x, -p[k].y, p[k].z)); _n.append(n); _c.append(Color(c, glow))
		_u.append(Vector2(p[k].x, p[k].y) if n.z > .9 else Vector2(along + wide * int(k in [1, 2]), p[k].z))
	_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

## Une face debout entre deux points du sol, tournée vers n.
func _side(a: Vector2, b: Vector2, z0: float, z1: float, n: Vector2, c: Color, glow := 0.0, along := 0.0) -> void:
	_quad([Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)], Vector3(n.x, -n.y, 0), c, glow, along)

func _flat(p: PackedVector2Array, z: float, c: Color, glow := 0.0) -> void:
	_quad([Vector3(p[0].x, p[0].y, z), Vector3(p[1].x, p[1].y, z), Vector3(p[2].x, p[2].y, z), Vector3(p[3].x, p[3].y, z)], Vector3(0, 0, 1), c, glow)

func _box(r: Rect2, z0: float, z1: float, c: Color, glow := 0.0, top := Color.TRANSPARENT) -> void:
	var a := r.position; var b := r.end
	_side(Vector2(a.x, b.y), b, z0, z1, Vector2.DOWN, c, glow); _side(a, Vector2(b.x, a.y), z0, z1, Vector2.UP, c, glow)
	_side(a, Vector2(a.x, b.y), z0, z1, Vector2.LEFT, c, glow); _side(Vector2(b.x, a.y), b, z0, z1, Vector2.RIGHT, c, glow)
	_flat([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)], z1, top if top.a > 0 else c, glow)

func _done(into: MeshInstance3D) -> void:
	into.mesh = null
	if _v.is_empty(): return
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_INDEX] = _i
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); into.mesh = m; into.material_override = _paint
	_v = PackedVector3Array(); _n = PackedVector3Array(); _c = PackedColorArray(); _u = PackedVector2Array(); _i = PackedInt32Array()

# ---------- le lieu ----------

## Le tour de la piste, à g du mur : la moitié nord ou la moitié sud, d'un passage à l'autre, les coins de plus en plus ronds.
static func _half(g: float, north: bool) -> PackedVector2Array:
	var r := Socket.PIT; var o := PackedVector2Array()
	var cut := _cut(north); var y := r.position.y if north else r.end.y
	o.append(Vector2(r.position.x - g, cut))
	for k in 9: o.append(Vector2(r.position.x, y) + Vector2.from_angle(PI + (1 if north else -1) * k * PI / 16) * g)
	for k in 9: o.append(Vector2(r.end.x, y) + Vector2.from_angle((-1 if north else 1) * (PI / 2 - k * PI / 16)) * g)
	o.append(Vector2(r.end.x + g, cut))
	return o

static func _cut(north: bool) -> float: return Socket.CENTER.y + (-Socket.DOORS if north else Socket.DOORS + SLACK)

## Le pied des quatre piliers, au coin des passages.
static func post(side: float, north: bool) -> Vector2: return Vector2(Socket.CENTER.x + side * (Socket.PIT.size.x / 2 + 12), _cut(north) - (14 if north else -14))

func _build() -> void:
	for north: bool in [true, false]:
		var foot := _half(0, north); var into := 1.0 if north else -1.0; var cut := _cut(north)
		for i in foot.size() - 1:            # le mur, ses arcades allumées, sa corniche
			var a := foot[i]; var b := foot[i + 1]; var far := a.distance_to(b)
			if far < 1: continue
			var d := a.direction_to(b); var n := d.orthogonal() * -into
			_side(a, b, 0, WALL, n, STONE)
			_side(a + n, b + n, 0, 9, n, Color("#2f86bd"))
			var bays := int(far / 48); var gap := far / bays
			for k in bays:
				var m := a + d * (k + .5) * gap
				_side(m - d * 14 + n * 2, m + d * 14 + n * 2, 9, 66, n, DARK, .6); _side(m - d * 9 + n * 2, m + d * 9 + n * 2, 66, 76, n, DARK, .6)
				_side(m - d * 9 + n * 3, m + d * 9 + n * 3, 9, 9 + [44, 24, 34][k % 3], n, GOLD if k % 3 else LIT, .85)
				_side(a + d * k * gap - d * 4 + n * 4, a + d * k * gap + d * 4 + n * 4, 0, WALL, n, Color("#8fdcf5"))
			_side(a + n * 8, b + n * 8, WALL - 9, WALL, n, Color("#c9f1ff"))
		for k in TIERS:                      # les gradins
			var g := k * DEEP; var z := WALL + k * RISE
			var near := _half(g, north); var back := _half(g + DEEP, north); var lip := _half(g + 5 if k else -8.0, north)
			var along := 0.0
			for i in near.size() - 1:
				_flat([near[i], near[i + 1], back[i + 1], back[i]], z, Color("#a348b4") if k % 2 else Color("#96409f"))
				_flat([near[i], near[i + 1], lip[i + 1], lip[i]], z + .4, Color("#c9f1ff") if k == 0 else Color("#d07be0"))
				var d := back[i].direction_to(back[i + 1]); _side(back[i], back[i + 1], z, z + RISE, d.orthogonal() * -into, Color("#6a2b80"), 0, along); along += back[i].distance_to(back[i + 1])
			for side: float in [-1, 1]:      # le flanc du passage
				var x := Socket.CENTER.x + side * (Socket.PIT.size.x / 2 + g)
				_side(Vector2(x, cut), Vector2(x + side * DEEP, cut), 0, z, Vector2(0, into), Color("#6b58c4"))
				_side(Vector2(x, cut + into), Vector2(x + side * DEEP, cut + into), z - 6, z, Vector2(0, into), PALE)
		for side: float in [-1, 1]:          # un pilier et sa lanterne à chaque angle des passages
			var r := Rect2(post(side, north), Vector2.ZERO)
			_box(r.grow(15), 0, WALL + 26, Color("#6b58c4")); _box(r.grow(19), WALL + 26, WALL + 34, PALE); _box(r.grow(11), WALL + 34, WALL + 58, GOLD, .9, LIT)
	_loge()

## La loge est un balcon qui avance au-dessus du mur. Son drap rouge est peint à plat par socket_board.gd, sur la face que ceci encadre.
func _loge() -> void:
	const FRONT := 60.0; const TOP := 168.0
	var r := Rect2(under(Vector2(538, 134), FRONT), Vector2.ZERO).expand(under(Vector2(1062, 134), FRONT)); r.position.y -= 70; r.end.y += 2
	_box(r, FRONT - 14, FRONT, Color("#a8762f")); _box(r, FRONT, TOP, Color("#4a2a14"))
	for k in 5:                          # les consoles qui le portent
		var x := lerpf(r.position.x + 20, r.end.x - 34, k / 4.0); _box(Rect2(x, r.end.y - 16, 14, 14), 16, FRONT - 14, Color("#a8762f"))

## Un bloc : un radiateur. Un socle, et des ailettes debout. Fendu, une ailette sur trois est cassée.
func _block(b: Fight.Block) -> void:
	const BASE := 16.0; var hurt := b.hp <= 1
	for i in 3:
		var a := b.shape[i]; var e := b.shape[(i + 1) % 3]; var n := a.direction_to(e).orthogonal()
		if n.dot(b.at - a) > 0: n = -n
		_side(a, e, 0, BASE, n, Color("#a45be0"))
	_quad([Vector3(b.shape[0].x, b.shape[0].y, BASE), Vector3(b.shape[1].x, b.shape[1].y, BASE), Vector3(b.shape[2].x, b.shape[2].y, BASE), Vector3(b.shape[2].x, b.shape[2].y, BASE)], Vector3(0, 0, 1), Color("#4a0c1e"))
	var tip := b.shape[0]; var foot := b.shape[1].y; var way := signf(foot - tip.y); var tall := absf(foot - tip.y); var n := int(tall / 21)
	for k in range(1, n):
		var y := tip.y + way * (k + .5) * tall / n; var t := absf(y - tip.y) / tall
		var x0 := lerpf(tip.x, minf(b.shape[1].x, b.shape[2].x), t) + 9; var x1 := lerpf(tip.x, maxf(b.shape[1].x, b.shape[2].x), t) - 9
		if x1 - x0 < 8: continue
		if not hurt: _box(Rect2(x0, y - 5, x1 - x0, 10), BASE, TALL, FIN, 0, EDGE); continue
		var gap := lerpf(x0, x1, .5 + .16 * sin(k * 2.1)); var low := TALL if k % 3 else 26.0      # la fente zigzague, on voit la braise dessous
		_box(Rect2(x0, y - 5, gap - 8 - x0, 10), BASE, low, FIN, 0, EDGE); _box(Rect2(gap + 8, y - 5, x1 - gap - 8, 10), BASE, TALL, FIN, 0, EDGE)
		_box(Rect2(gap - 7, y - 9, 14, 18), BASE, BASE + 2, Color("#ff8a4a"), .95)
