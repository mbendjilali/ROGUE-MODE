extends SubViewport
## Thread Forest en vrais volumes, en 536 × 302 points de 3 unités. La règle reste dans world.gd, l'image finale dans forest.gdshader.
## Repère : x comme la carte, y retourné, z vers l'œil. Tout ce qui ne bouge pas est bâti une fois par lay() ; look() suit la caméra.
## Un arbre de la forêt épaisse est la copie d'un modèle : le shader lit sa place dans la matrice de l'objet.

const Leaves := preload("res://leaves.gd")
const Ground := preload("res://board.gd")
const H := 1450.0                          # hauteur de l'œil
const EYE := Vector2(800, 1700)            # l'œil, depuis le coin de l'écran : plus bas que lui, on voit les falaises de face
const LOW := Vector2(536, 302)
const DEEP := -900.0                       # le fond de la Chute : UPTIME
const FIR := 0                             # un sapin : des étages de fenêtres
const WIDE := 1                            # une couronne levée sur son tronc
const DEAD := 4                            # teinte d'un thread qui ne répond plus

var world: World
var root := Node3D.new()
var lens := Camera3D.new()
var paper := ShaderMaterial.new()          # relief.gdshader
var cam := Vector2.ZERO                    # coin de l'écran sur la carte
var door: MeshInstance3D                   # ses barreaux
var rise := 0.0                            # à la cime, l'œil monte avec elle, d'autant
var slip := Vector2.ZERO                   # de quoi l'image, alignée sur les points, dépasse à gauche et en haut
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _u := PackedVector2Array(); var _a := PackedFloat32Array(); var _b := PackedFloat32Array(); var _i := PackedInt32Array()
var _is := Vector4.ZERO                    # nature, rien, hauteur du sol à son pied, rayon ou hauteur
var _of := Vector2.ZERO                    # le milieu de l'objet
var _tint := 0.0
var _r := RandomNumberGenerator.new()
var _foot := 0.0                           # hauteur du sol sous les boîtes à venir
var _trees: Array[Vector4] = []            # x, y, hauteur du sol, hauteur où s'accroche un fil
var _named: Array = []                     # les programmes : [Program, son volume, arrêté]
var _ropes: Array = []                     # les cordes : [Rope, son volume, roulée]
var _molds := {}                           # les modèles d'arbres
var _plain := {}                           # modèle -> le même en quatre fois moins de facettes, pour les copies de la forêt vues de très haut
var _sides := 24
var _light := {}                           # ces modèles simples
var _trunks := []                          # [arbre, modèle fin]
var _far_off := false
var reapers: Array = []
var panes: Array = []                      # les fenêtres des soudeurs : [soudeur, son volume]
var mails: Array = []                      # ce qui court sur les fils tendus : [objet, d'où, vers où, son heure]
var young: Array = []                      # l'arbre qu'on lance : ses fenêtres, une à une, puis sa jauge

func _init() -> void:
	size = Vector2i(LOW); own_world_3d = true; render_target_update_mode = SubViewport.UPDATE_DISABLED; msaa_3d = Viewport.MSAA_DISABLED
	paper.shader = preload("res://shaders/relief.gdshader")
	var sky := WorldEnvironment.new(); sky.environment = Environment.new(); sky.environment.background_mode = Environment.BG_COLOR; sky.environment.background_color = Color("#020306")
	add_child(sky); add_child(root); add_child(lens)

# ---------- de la carte à l'écran ----------
## Où l'on voit, à l'écran, un point de la carte posé à la hauteur z.
func seen(p: Vector2, z: float) -> Vector2: return EYE + (p - cam - EYE) * H / (H + rise - z)
func up(p: Vector2) -> Vector2: return seen(p, world.ground(p))
## L'inverse : le sol que montre un point de l'écran. Le plus haut l'emporte, c'est lui qu'on voit.
func under(s: Vector2) -> Vector2:
	var p := cam + s
	for z in range(int(World.STEP) + 1, -int(World.STEP) - 2, -2):
		p = cam + EYE + (s - EYE) * (H + rise - z) / H
		if world.ground(p) >= z - 1: return p
	return p

## Le même, à la cime, ou sur la corniche.
func under_air(s: Vector2, z := World.CANOPY) -> Vector2: return cam + EYE + (s - EYE) * (H + rise - z) / H

func look(to: Vector2) -> void:
	cam = to; var o := (cam / 3).floor() * 3 - Vector2(3, 3); slip = cam - o
	var e := o + Vector2(3, 3) + EYE; var mid := o + LOW * 1.5; const NEAR := 20.0; const K := NEAR / H
	lens.position = Vector3(e.x, -e.y, H + rise); lens.set_frustum(LOW.y * 3 * K, Vector2(mid.x - e.x, e.y - mid.y) * K, NEAR, 6000)
	if world and not world.welds.is_empty():
		var span := PackedVector4Array(); var at := PackedVector2Array()
		for w in world.welds: span.append(Vector4(w.a.x, w.a.y, w.b.x, w.b.y)); at.append(Vector2(w.shade(world.time), w.half))
		paper.set_shader_parameter("weld", span); paper.set_shader_parameter("weld_at", at)
	paper.set_shader_parameter("eye_x", e.x); paper.set_shader_parameter("rise", rise)

# ---------- construire ----------
func point(p: Vector3, n: Vector3, uv: Vector2, k: float, lean := 0.0) -> void:
	_v.append(Vector3(p.x, -p.y, p.z)); _n.append(Vector3(n.x, -n.y, n.z)); _u.append(uv); _a.append_array([_is.x, k, _is.z, _is.w]); _b.append_array([_of.x, _of.y, _tint, lean])

## lean : hauteur d'une fenêtre debout. Le shader la redresse, pour qu'elle reste droite à l'écran.
func quad(p: Array, n: Vector3, uv: Array, k: Array, lean := 0.0) -> void:
	var o := _v.size()
	for i in 4: point(p[i], n, uv[i], k[i], lean * k[i])
	_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

func lid(line: PackedVector2Array, z: float) -> void:
	var o := _v.size()
	for p in line: point(Vector3(p.x, p.y, z), Vector3(0, 0, 1), p, 0)
	for i in Geometry2D.triangulate_polygon(line): _i.append(o + i)

## Un disque à la hauteur z ; from et read : le rond qu'il lit sur la feuille peinte.
func disc(c: Vector2, r: float, z: float, from: Vector2, read: float, k: float, n := 28) -> void:
	var o := _v.size(); point(Vector3(c.x, c.y, z), Vector3(0, 0, 1), from, k)
	for i in n: var d := Vector2.from_angle(i * TAU / n); point(Vector3(c.x + d.x * r, c.y + d.y * r, z), Vector3(0, 0, 1), from + d * read, k); _i.append_array([o, o + 1 + i, o + 1 + (i + 1) % n])

## Tout ce qui précède devient un objet, qu'on peut ensuite déplacer.
func _done() -> MeshInstance3D:
	if _v.is_empty(): return null
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_CUSTOM0] = _a; a[Mesh.ARRAY_CUSTOM1] = _b; a[Mesh.ARRAY_INDEX] = _i
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = paper; o.extra_cull_margin = 40; root.add_child(o)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _u = PackedVector2Array(); _a = PackedFloat32Array(); _b = PackedFloat32Array(); _i = PackedInt32Array()
	return o

func lay(w: World) -> void:
	world = w; _r.seed = 8
	for n in root.get_children(): root.remove_child(n); n.queue_free()
	_trees = []; _trunks = []; _far_off = false; _named = []; _ropes = []; reapers = []; mails = []; young = []; panes = []; door = null
	paper.set_shader_parameter("world_size", w.size)
	paper.set_shader_parameter("wild", _woods()); _soil(); _hole(); _init_tree(); _colosseum(); _door(w.ground(w.exit.get_center()))
	for r: Array in w.ramps: _is = Vector4(7, 0, 0, 0); _of = Vector2.ZERO; _tint = 0; _cascade(r[0], r[1]); _done()
	for l in w.lamps: _lamp(l.at); _done()
	for q: Dictionary in w.harness: _fence(q.p, q.r); _done()
	for b in w.props: if not w.programs.any(func(q: World.Program) -> bool: return q.win == b): _shelter(b)
	for q in w.programs: _named.append([q, null, false])
	for r in w.ropes: _ropes.append([r, null, false])
	refresh(); _thicket(); _life(); _grass(); _canopy(); _ledge()

## Un programme vient d'être arrêté, ou relancé.
func refresh() -> void:
	for n: Array in _ropes:
		var r: World.Rope = n[0]
		if n[1] and n[2] == r.up: continue
		if n[1]: (n[1] as Node3D).queue_free()
		n[2] = r.up; _rope(r); n[1] = _done()
	for n: Array in _named:
		var q: World.Program = n[0]
		if n[1] and n[2] == q.dead: continue
		if n[1]: (n[1] as Node3D).queue_free()
		_r.seed = hash(q.name); n[2] = q.dead; var z := world.ground(q.at)
		_tree(q.at, z, q.r, WIDE, 150, q.r * 1.12, 96, DEAD if q.dead else Ground.tint_of(q.at)); n[1] = _done()

func _in_hole(p: Vector2) -> bool: return world.holes.any(func(h: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, h))

## Où l'on ne marche pas, une case sur deux, sans la Chute : le shader y plante le sous-bois.
func _woods() -> ImageTexture:
	var wide := world.nx / 2; var im := Image.create_empty(wide, world.ny / 2, false, Image.FORMAT_L8); var all := im.get_data()
	for i in all.size(): if world._wild[(i / wide * 2) * world.nx + i % wide * 2]: all[i] = 255
	im.set_data(wide, world.ny / 2, false, Image.FORMAT_L8, all)
	for h in world.holes:
		var r := Rect2(h[0], Vector2.ZERO); for p in h: r = r.expand(p)
		for y in range(int(r.position.y / 20), int(r.end.y / 20) + 1):      # par rangée : où le contour la coupe
			var cuts := []; var at_ := y * 20 + 10.0
			for i in h.size():
				var a := h[i]; var b := h[(i + 1) % h.size()]
				if (a.y > at_) != (b.y > at_): cuts.append(lerpf(a.x, b.x, (at_ - a.y) / (b.y - a.y)))
			cuts.sort()
			for k in range(0, cuts.size() - 1, 2): im.fill_rect(Rect2i(int(cuts[k] / 20) - 1, y, int(cuts[k + 1] / 20) - int(cuts[k] / 20) + 3, 1), Color.BLACK)
	return ImageTexture.create_from_image(im)

## Le sol, étage par étage, par morceaux d'un demi-écran ; puis les falaises.
func _soil() -> void:
	const OUT := 500.0; const PART := Vector2(800, 675)
	var y := -OUT
	while y < world.size.y + OUT:
		var x := -OUT
		while x < world.size.x + OUT:
			var all: Array[PackedVector2Array] = [PackedVector2Array(_corners(Rect2(Vector2(x, y), PART)))]
			_is = Vector4.ZERO; _of = Vector2.ZERO; _tint = 0
			for t: Array in world.tiers:
				var rest: Array[PackedVector2Array] = []
				for a in all: _floor(Geometry2D.intersect_polygons(a, t[0]), t[1]); rest.append_array(Geometry2D.clip_polygons(a, t[0]))
				all = rest
			_floor(all, 0); _done(); x += PART.x
		y += PART.y
	for l in world.edges: for i in l.size() - 1: _face(l[i], l[i + 1])
	_done()

func _floor(all: Array[PackedVector2Array], z: float) -> void:
	for h in world.holes:
		var rest: Array[PackedVector2Array] = []
		for a in all: rest.append_array(Geometry2D.clip_polygons(a, h))
		all = rest
	for a in all: if a.size() > 2 and not Geometry2D.is_polygon_clockwise(a): lid(a, z)

## La Chute : sa paroi, qui se perd dans le noir, et UPTIME tout au fond. Puis les ponts qui la passent.
func _hole() -> void:
	for h in world.holes:
		var turn := -1.0 if Geometry2D.is_polygon_clockwise(h) else 1.0; var box := Rect2(h[0], Vector2.ZERO); var run := 0.0
		for i in h.size():
			var a := h[i]; var b := h[(i + 1) % h.size()]; box = box.expand(a); var s := a.direction_to(b).orthogonal() * turn; var m := (a + b) / 2
			if _in_hole(m + s * 4): s = -s
			var z := world.ground(m + s * 6); _is = Vector4(1, 0, DEEP, z - DEEP); _of = Vector2.ZERO; _tint = 1
			quad([Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, b.y, DEEP), Vector3(a.x, a.y, DEEP)], Vector3(-s.x, -s.y, 0), [a, b, b, a], [1, 1, 0, 0]); run += a.distance_to(b)
			if i % 40 == 39: _done()
		_done(); _is = Vector4(15, 0, DEEP, 0); box = box.grow(700); lid(PackedVector2Array(_corners(box)), DEEP)
		for i in 1500:                       # les tours, serrées, de hauteurs inégales
			var p := (Vector2(_r.randf_range(box.position.x, box.end.x), _r.randf_range(box.position.y, box.end.y)) / 90).floor() * 90; var tall := 60 + 330 * pow(_r.randf(), 2.4)
			_is = Vector4(15, 0, DEEP, tall); _of = p; _tint = _r.randf(); _block(Vector3(p.x, p.y, DEEP), Vector3(_r.randf_range(44, 78), _r.randf_range(44, 78), tall))
			if i % 150 == 149: _done()
		_done()
	for b: Array in world.bridges: _bridge(b[0], b[1])

## Un pont est une barre de chargement : des fenêtres posées bout à bout.
func _bridge(b: Rect2, z: float) -> void:
	var along := b.size.x > b.size.y; var far := b.size.x if along else b.size.y; var n := ceili(far / 62); var wide := b.size.y if along else b.size.x; var part := far / n
	for i in n:
		var p := b.position + (Vector2(i * part, 0) if along else Vector2(0, i * part)); var s := Vector2(part - 4, wide) if along else Vector2(wide, part - 4)
		_is = Vector4(7, 0, z, 0); _of = Vector2.ZERO; _tint = 0
		_block(Vector3(p.x, p.y, z - 24), Vector3(s.x, s.y, 27), Rect2(Leaves.bar_at(i % 4), Vector2(Leaves.BAR * 3)), Rect2(Leaves.bar_at(5), Vector2(Leaves.BAR * 3)))
		_foot = z
		for k: float in [0.0, wide - 8]:     # le garde-corps
			var o := p + (Vector2(0, k) if along else Vector2(k, 0)); _box(Vector3(o.x, o.y, z), Vector3(8, 8, 26), Color("#5c6a90")); _box(Vector3(o.x, o.y, z + 22), Vector3(part if along else 6.0, 6.0 if along else part, 5), Color("#8fa4dc"), .18)
	_done()

## Le colisée du Gatekeeper, vu du dehors : trois étages d'arcades allumées, et par-dessus le mur, ses gradins. On y entre par la porte.
func _colosseum() -> void:
	if world.ring == Vector3.ZERO: return
	var c := Vector2(world.ring.x, world.ring.y); var r := world.ring.z - 90; const N := 44; const HIGH := 118.0; const LOW_Z := -4.0
	const WALL := [Color("#4a3f9c"), Color("#5a4bb0"), Color("#6b58c4")]; const GOLD := Color("#ffc55c"); const TOP_Z := LOW_Z + HIGH * 3
	var arc := func(k: float, wide: float, z: float) -> Vector3: var d := Vector2.from_angle(k * TAU / N) * wide; return Vector3(c.x + d.x, c.y + d.y, z)
	var pane := func(k0: float, k1: float, r0: float, z0: float, r1: float, z1: float, tint: Color, glow: float, inside := false) -> void:
		var m := Vector2.from_angle((k0 + k1) * PI / N) * (-1 if inside else 1); var n := Vector3(m.x, m.y, absf(r1 - r0) / maxf(1, absf(z1 - z0))).normalized() if z1 != z0 else Vector3(0, 0, 1)
		_foot = LOW_Z; _is = Vector4(9, 0, LOW_Z, glow); _of = Vector2(tint.r, tint.g); _tint = tint.b
		quad([arc.call(k0, r1, z1), arc.call(k1, r1, z1), arc.call(k1, r0, z0), arc.call(k0, r0, z0)], n, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 0, 0])
	for k in N:
		for i in 3:
			var z := LOW_Z + i * HIGH; var w := r - i * 14
			pane.call(k, k + 1, w, z, w, z + HIGH, WALL[i], .10)
			pane.call(k + .22, k + .78, w + 3, z + 12, w + 3, z + 74, Color("#1b1238"), 0.0)      # l'arcade, et la lumière au fond
			pane.call(k + .32, k + .68, w + 3, z + 74, w + 3, z + 86, Color("#1b1238"), 0.0)
			if (k * 5 + i * 3) % 7 < 4: pane.call(k + .32, k + .68, w + 5, z + 12, w + 5, z + 48, GOLD, .95)
			pane.call(k, k + 1, w + 9, z + HIGH - 12, w + 9, z + HIGH, Color("#8a78e0"), .25)
			pane.call(k, k + 1, w + 9, z + HIGH, w - 16, z + HIGH, Color("#a996f4"), .30)
		pane.call(k, k + 1, r - 28, TOP_Z, r - 74, TOP_Z, Color("#8a78e0"), .20)
		if k % 4 == 0:
			var p: Vector3 = arc.call(k + .5, r - 50, TOP_Z); _box(p - Vector3(4, 4, 0), Vector3(8, 8, 80), Color("#2c3448")); _box(p + Vector3(4, -1, 46), Vector3(44, 3, 30), Color("#d8324a"), .5)
	_done(); _pit(c, r - 74, TOP_Z)
	var e := world.exit; _foot = world.ground(e.get_center())      # le couloir, de la porte au mur
	_box(Vector3(e.end.x + 6, e.position.y - 10, _foot), Vector3(c.x - r - e.end.x + 40, e.size.y + 20, 128), WALL[0], .10)
	var long := c.x - r - e.end.x + 30; var south := e.end.y + 10
	for i in int(long / 42):
		var x := e.end.x + 20 + i * 42; _box(Vector3(x, south, _foot + 10), Vector3(26, 3, 70), Color("#1b1238")); _box(Vector3(x + 5, south, _foot + 80), Vector3(16, 3, 12), Color("#1b1238"))
		if i % 2 == 0: _box(Vector3(x + 5, south + 3, _foot + 10), Vector3(16, 2, 44), GOLD, .95)
		_box(Vector3(x - 14, e.position.y - 18, _foot + 140), Vector3(9, e.size.y + 36, 9), Color("#a996f4"), .3)
	_box(Vector3(e.end.x + 6, e.position.y - 18, _foot + 128), Vector3(c.x - r - e.end.x + 30, e.size.y + 36, 12), Color("#8a78e0"), .25); _done()

## La fosse, vue du balcon : la vraie arène (bowl.gd, socket.gd) en petit. Les gradins passent du rectangle de la piste au rond du dehors.
func _pit(c: Vector2, r: float, top: float) -> void:
	const N := 44; const S := .56; const TIERS := 5; const STEP := 34.0; const WALL := 60.0
	var half := Socket.PIT.size / 2 * S; var lip := top - TIERS * STEP; var bed := lip - WALL; _foot = bed
	var at := func(k: int, t: float) -> Vector2:      # t : 0, le mur de la piste ; 1, le rond
		var d := Vector2.from_angle(k * TAU / N); var on := d * minf(half.x / maxf(absf(d.x), .001), half.y / maxf(absf(d.y), .001))
		if k % N in [3, 19, 25, 41]: on = half * d.sign()
		return c + on.lerp(d * r, t)
	var side := func(a: Vector2, b: Vector2, z0: float, z1: float, tint: Color, glow := 0.0) -> void:      # tournée vers le milieu
		var n := (b - a).orthogonal().normalized(); if n.dot(c - a) < 0: n = -n
		_is = Vector4(9, 0, bed, glow); _of = Vector2(tint.r, tint.g); _tint = tint.b
		quad([Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0), Vector3(a.x, a.y, z0)], Vector3(n.x, n.y, 0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 0, 0])
	var flat := func(p: Array, z: float, tint: Color, glow := 0.0) -> void:
		_is = Vector4(9, 0, bed, glow); _of = Vector2(tint.r, tint.g); _tint = tint.b
		quad(p.map(func(q: Vector2) -> Vector3: return Vector3(q.x, q.y, z)), Vector3(0, 0, 1), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 1, 1])
	var dice := RandomNumberGenerator.new(); dice.seed = 4
	flat.call([c - half, c + half * Vector2(1, -1), c + half, c + half * Vector2(-1, 1)], bed, Color("#3a35c8"), .30)
	for i in range(1, 9): _box(Vector3(c.x - half.x + 8, c.y - half.y + i * half.y * 2 / 9, bed), Vector3(half.x * 2 - 16, 2, 1), Color("#5a58e0"), .3)      # les pistes
	for k in N:
		var a: Vector2 = at.call(k, 0); var b: Vector2 = at.call(k + 1, 0)
		if k in [43, 0, 21, 22]:             # les deux passages
			flat.call([a, b, at.call(k + 1, 1), at.call(k, 1)], bed, Color("#1f1c66"), .15); side.call(at.call(k, 1), at.call(k + 1, 1), bed, top, Color("#2a2358"), .05)
			continue
		side.call(a, b, bed, lip, Color("#4fb3dc"), .15); var bays := maxi(1, roundi(a.distance_to(b) / 27))
		for i in bays:
			var m := a.lerp(b, (i + .5) / bays); var d := a.direction_to(b); m += (c - m).normalized() * 2
			side.call(m - d * 8, m + d * 8, bed + 5, lip - 14, Color("#1b1238")); m += (c - m).normalized() * 2
			side.call(m - d * 5, m + d * 5, bed + 5, bed + [26, 14, 20][(k + i) % 3], Color("#ffd27a"), .9)
		for i in TIERS:
			var z := lip + i * STEP; var t := i / float(TIERS); var u := (i + 1) / float(TIERS)
			flat.call([at.call(k, t), at.call(k + 1, t), at.call(k + 1, u), at.call(k, u)], z, Color("#a348b4") if i % 2 else Color("#96409f"), .22)
			flat.call([at.call(k, t), at.call(k + 1, t), at.call(k + 1, t + .02), at.call(k, t + .02)], z + 1, Color("#d07be0") if i else Color("#c9f1ff"), .4)
			side.call(at.call(k, u), at.call(k + 1, u), z, z + STEP, Color("#6a2b80"), .12)
			if dice.randf() < .8:            # le public, écrans éteints
				var p: Vector2 = (at.call(k, t + .08) as Vector2).lerp(at.call(k + 1, t + .08), dice.randf_range(.2, .7)); _box(Vector3(p.x - 8, p.y - 5, z), Vector3(16, 10, 15), Color("#2c2450"), .1); _box(Vector3(p.x - 6, p.y + 5, z + 4), Vector3(12, 1, 8), [Color("#7d8fd0"), Color("#d8788a"), Color("#c9b070")][dice.randi() % 3], .35)
	for k: int in [1, 43, 21, 23]:           # le flanc des passages
		for i in TIERS: side.call(at.call(k, i / float(TIERS)), at.call(k, (i + 1.0) / TIERS), bed, lip + i * STEP, Color("#6b58c4"), .12)
		var p: Vector2 = at.call(k, 0); _box(Vector3(p.x - 9, p.y - 9, bed), Vector3(18, 18, WALL + 14), Color("#6b58c4"), .15); _box(Vector3(p.x - 6, p.y - 6, lip + 14), Vector3(12, 12, 14), Color("#ffd27a"), .9)
	var up := c.y - half.y                   # la loge
	_box(Vector3(c.x - 146, up - 40, lip - 14), Vector3(292, 46, 10), Color("#a8762f"), .2); _box(Vector3(c.x - 146, up - 40, lip - 4), Vector3(292, 46, 48), Color("#7a1626"), .25)
	_box(Vector3(c.x - 146, up + 6, lip + 18), Vector3(292, 2, 3), Color("#e8bd62"), .5); _box(Vector3(c.x - 150, up - 42, lip + 44), Vector3(300, 50, 6), Color("#e8bd62"), .4)
	for way: float in [1, -1]:               # les deux blocs : des ailettes, de la pointe à la base
		for i in 8:
			var t := (i + .7) / 8; var wide := 236 * S * t; var y := c.y + way * (137 - 136 + 204 * t) * S; var x := c.x - way * 270 * S
			_box(Vector3(x - wide / 2, y - 5, bed), Vector3(wide, 9, 30), Color("#a8233f"), .2); _box(Vector3(x - wide / 2, y - 5, bed + 30), Vector3(wide, 9, 3), Color("#ee5a72"), .4)
	# le socle, et lui à plat dedans, comme dans l'arène avant qu'il se réveille : contacts dorés, coins blindés, deux volets sur une fente couchée
	_box(Vector3(c.x - 80, c.y - 80, bed), Vector3(160, 160, 5), Color("#241d5e"), .1)
	for i in 13:
		for q: Vector2 in [Vector2(-72 + i * 12, -74), Vector2(-72 + i * 12, 74), Vector2(-74, -72 + i * 12), Vector2(74, -72 + i * 12)]: _box(Vector3(c.x + q.x - 3, c.y + q.y - 3, bed + 5), Vector3(6, 6, 2), Color("#e8bd62"), .5)
	if not world.beaten:
		_box(Vector3(c.x - 64, c.y - 64, bed + 5), Vector3(128, 128, 22), Color("#201c2a"), .15); var z := bed + 27
		for i in 9:
			for y: int in [-60, 57]: _box(Vector3(c.x - 38 + i * 9, c.y + y, z), Vector3(5, 4, 2), Color("#ffc557"), .6)
			for x: int in [-61, 57]: _box(Vector3(c.x + x, c.y - 38 + i * 9, z), Vector3(4, 5, 2), Color("#ffc557"), .6)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:      # chaque coin : trois ailettes de plus en plus courtes
			for i in 4: var long := 30.0 - i * 7; _box(Vector3(c.x + q.x * 62 - (long if q.x > 0 else 0.0), c.y + q.y * (58 - i * 7) - 3, z), Vector3(long, 5, 8 - i), Color("#d8324a") if i % 2 == 0 else Color("#6a6f80"), .3)
		_box(Vector3(c.x - 44, c.y - 42, z), Vector3(88, 84, 6), Color("#121018"), .05)
		for way: int in [-1, 1]:
			for i in 4: _box(Vector3(c.x - 38, c.y + way * (12 + i * 7) - 3, z + 6), Vector3(76, 6, 5 + i % 2), Color("#8a8f9e") if i % 2 else Color("#6d7282"), .3)
			_box(Vector3(c.x - 38, c.y + way * 6 - 2, z + 6), Vector3(76, 4, 7), Color("#c4602c"), .45)
	_done()

## La porte du Gatekeeper : deux piliers, un linteau, et des barreaux qui s'effacent quand elle a l'adresse.
func _door(z: float) -> void:
	_done(); var r := world.exit; var x := r.end.x - 34; var iron := Color("#2c3448"); var pale := Color("#5c6a90"); var amber := Color("#ffb648"); _foot = z
	for y: float in [r.position.y - 22, r.end.y - 14]:
		_box(Vector3(x - 8, y - 4, z), Vector3(52, 44, 14), pale); _box(Vector3(x, y, z + 14), Vector3(36, 36, 130), iron)
		for k in 4: _box(Vector3(x - 2, y - 2, z + 34 + k * 28), Vector3(40, 40, 5), amber, .8)
	_box(Vector3(x - 10, r.position.y - 30, z + 144), Vector3(56, r.size.y + 60, 22), pale); _box(Vector3(x - 2, r.position.y - 18, z + 166), Vector3(40, r.size.y + 36, 6), iron)
	for k in 5: _box(Vector3(x + 6, r.position.y + 2 + k * 36, z + 172), Vector3(24, 22, 3), amber, .9)
	_done()
	for k in 8: _box(Vector3(x + 12, r.position.y + 18 + k * 17, z), Vector3(9, 7, 140), amber.darkened(.35), .35)
	door = _done()

## Un câble rond le long d'une ligne en volume. g : tour, longueur.
func _cable(l: Array, r: Array, sides := 7, rope := false) -> void:
	_is = Vector4(3, 0, 0, 0); var run := 0.0
	for i in l.size() - 1:
		var a: Vector3 = l[i]; var b: Vector3 = l[i + 1]; var d := (b - a).normalized(); var s := d.cross(Vector3(0, 0, 1)); s = s.normalized() if s.length() > .05 else Vector3(1, 0, 0); var t := s.cross(d); var on := run + a.distance_to(b)
		_is.z = 300.0 if rope else (a.z + b.z) / 2; _is.w = r[i]      # 300 : une corde, pleine d'en bas comme d'en haut
		for k in sides:
			var u := k / float(sides); var v := (k + 1.0) / sides; var n := s * cos(u * TAU) + t * sin(u * TAU); var m := s * cos(v * TAU) + t * sin(v * TAU)
			quad([b + n * r[i + 1], b + m * r[i + 1], a + m * r[i], a + n * r[i]], (n + m).normalized(), [Vector2(u, on), Vector2(v, on), Vector2(v, run), Vector2(u, run)], [1, 1, 1, 1])
		run = on

## Une clôture : le faisceau de câbles couché que la règle ne laisse pas passer.
func _fence(p: PackedVector2Array, r: float) -> void:
	for q: Array in [[-.55, .50, 4.0], [.55, .50, 4.0], [0.0, .56, 16.0]]:
		var l := []; var w := []; var o := Ground._beside(p, q[0] * r)
		for i in o.size() - 1:
			var n := maxi(1, ceili(o[i].distance_to(o[i + 1]) / 90))
			for k in n + (1 if i == o.size() - 2 else 0): var c := o[i].lerp(o[i + 1], k / float(n)); l.append(Vector3(c.x, c.y, world.ground(c) + q[2])); w.append(r * q[1])
		_cable(l, w, 6)

## INIT, le premier programme, dressé dans le vide. Toute la forêt pend à ses racines.
func _init_tree() -> void:
	if world.init == Vector2.INF: return
	var c := world.init; const R := 150.0; const TOP := 175.0; const M := 16
	for j in M:
		var u := j / float(M); var v := (j + 1.0) / M
		_ring(c, 2, DEEP, R * (1 + 1.4 * pow(1 - u, 3)), lerpf(DEEP, TOP, u), .3 + .7 * u, R * (1 + 1.4 * pow(1 - v, 3)), lerpf(DEEP, TOP, v), .3 + .7 * v, 3)
	_done()
	for i in 13:                             # ses racines vont s'accrocher au bord
		var a := i * TAU / 13 + _r.randf_range(-.15, .15); var d := Vector2.from_angle(a); var p := c
		while _in_hole(p) and p.distance_to(c) < 2600: p += d * 20
		if p.distance_to(c) >= 2600: continue
		var from := Vector3(c.x, c.y, _r.randf_range(-420, -120)) + Vector3(d.x, d.y, 0) * R * .8; var to := Vector3(p.x, p.y, world.ground(p + d * 30) - 40); var l := []; var w := []; var bend := _r.randf_range(-90, 90)
		for k in 15: var u := k / 14.0; var q := from.lerp(to, u) - Vector3(0, 0, 260 * u * (1 - u)); var s := d.orthogonal() * bend * sin(u * PI * 1.6); l.append(q + Vector3(s.x, s.y, 0)); w.append(lerpf(44, 15, sqrt(u)))
		_cable(l, w, 8); _done()
	for q: Array in [[430.0, -40.0, .5], [330.0, 60.0, .5]]: _ring(c, 5, 0, q[0], TOP + q[1], 0, q[0] * .7, TOP + q[1] + 90, 1, 3.3)
	_crown(c, 0, TOP - 10, 400, 150, Leaves.crown_at(3), 88, 9, .34); _done()
	for k in 7:                              # une couronne faite de couronnes
		var a := k * TAU / 6; var p := c + (Vector2.from_angle(a + .3) * Vector2(250, 220) if k < 6 else Vector2.ZERO); _leaves(p, TOP + (10 if k < 6 else 70), 190, 100, [3, 1, 3, 0, 3, 2, 3][k], 0)
	for k in 5: _pane(c + Vector2(-260 + k * 130, 330 + 40 * sin(k * 2.0)), TOP - 60 + k % 2 * 40, k)
	_done()

## Un abri : sa place et son pied viennent de la règle.
func _shelter(b: Logic.Win) -> void:
	var c := Vector2(b.x + b.w / 2, b.y + b.h / 2); var r := b.w / 2; var z := world.ground(c); var tint := Ground.tint_of(c)
	if b.kind == "bush": _crown(c, z, z, r * 1.25, 34, Leaves.crown_at(tint), r * 1.7, 9); _done(); return
	var wide := maxf(84, r * 1.5) if r < 80 else r * 1.18
	var low := _veils(c)
	if r < 56 and tint % 2 == 0 and not low: _tree(c, z, r, FIR, 26, wide, 215, tint)
	else: _tree(c, z, r, WIDE, 56 if low else 132, wide * (.86 if low else 1.0), 56 if low else 74, tint)
	_trees.append(Vector4(c.x, c.y, z, z + (50 if low else 118))); _done()

## Au sud d'une lampe, un arbre haut cacherait la lumière qui brûle.
func _veils(c: Vector2) -> bool: return world.lamps.any(func(l: World.Lamp) -> bool: return absf(c.x - l.at.x) < l.r + 60 and c.y > l.at.y - 40 and c.y < l.at.y + l.r + 260)

## La même forêt, allégée, pour la prolonger au loin.
func copy(bare := false) -> Node3D:
	far_off(true); var o: Node3D = root.duplicate(); far_off(false)
	if bare: for m: Node in o.get_children(): if m is MeshInstance3D and not m.mesh in _light and m.mesh.get_aabb().get_longest_axis_size() < 500: o.remove_child(m); m.free()
	return o

## Les coins de la carte où rien ne pousse, parce que personne n'y va : d'en haut, ils se voient. Seulement loin de home.
func fill(home: Vector2) -> Node3D:
	var o := Node3D.new(); var g := RandomNumberGenerator.new(); g.seed = 5; var keys := _molds.keys(); var full := {}
	for w in world.woods: for i in 9: full[Vector2i(floori(w.x / 110) + i % 3, floori(w.y / 110) + i / 3)] = true
	for y in range(-420, 6200, 170): for x in range(-900, 10500, 170):
		var c := Vector2(x, y) + Vector2(g.randf_range(-60, 60), g.randf_range(-60, 60)); var turn := g.randi()
		if c.distance_to(home) < 1800 or full.has(Vector2i(floori(c.x / 110) + 1, floori(c.y / 110) + 1)) or _veils(c): continue
		if range(9).any(func(i: int) -> bool: var p := c + (Vector2.from_angle(i * TAU / 8) * 190 if i < 8 else Vector2.ZERO); return Rect2(Vector2.ZERO, world.size).has_point(p) and _walked(p) or _in_hole(p)): continue
		var near := keys.filter(func(k: Vector4i) -> bool: return k.y == Ground.tint_of(c)); if near.is_empty(): continue
		var m := MeshInstance3D.new(); m.mesh = _plain[_molds[near[turn % near.size()]]]; m.material_override = paper; m.extra_cull_margin = 40; m.position = Vector3(c.x, -c.y, world.ground(c)); m.scale = Vector3.ONE * g.randf_range(.9, 1.3); o.add_child(m)
	return o

## De très haut, la vraie forêt prend aussi ses arbres simples. Ne rien appeler d'autre pour l'en sortir : crossing.leave() le fait.
func far_off(on: bool) -> void:
	if on == _far_off: return
	_far_off = on
	if _trunks.is_empty(): for m: Node in root.get_children(): if m is MeshInstance3D and _plain.has(m.mesh): _trunks.append([m, m.mesh])
	for t: Array in _trunks: t[0].mesh = _plain[t[1]] if on else t[1]

## La forêt épaisse. Au sud d'un chemin, les arbres restent bas : ils ne cachent pas la marche.
func _thicket() -> void:
	const NOM := 70.0
	for i in world.woods.size():
		var w := world.woods[i]; var c := Vector2(w.x, w.y); var z := world.ground(c); var room := 300.0
		for h: float in [60, 120, 180, 240, 300]:
			if _walked(c - Vector2(0, h)) or _walked(c - Vector2(50, h)) or _walked(c - Vector2(-50, h)): room = h; break
		var tint := Ground.tint_of(c); var kind := FIR if (i * 7 + tint) % 5 < 3 else WIDE; var tall := 0 if room < 130 or _veils(c) else 1 if room < 250 else 2; var key := Vector4i(kind, tint, tall, i % 2)
		if not _molds.has(key):
			var made: Array[Mesh] = []
			for n: int in [24, 7]:
				_foot = 0; _r.seed = hash(key); _sides = n
				if kind == FIR: _tree(Vector2.ZERO, 0, 34, FIR, 24, 96, [130, 210, 290][tall], tint)
				else: _tree(Vector2.ZERO, 0, 32, WIDE, [56, 120, 180][tall], 92, [56, 70, 80][tall], tint)
				var o := _done(); made.append(o.mesh); root.remove_child(o); o.free()
			_sides = 24; _molds[key] = made[0]; _plain[made[0]] = made[1]; _light[made[1]] = true
		var m := MeshInstance3D.new(); m.mesh = _molds[key]; m.material_override = paper; m.extra_cull_margin = 40; var k := w.z / NOM; var high: float = ([24 + [130, 210, 290][tall], 0, 0] if kind == FIR else [[56, 120, 180][tall] + [56, 70, 80][tall] * 1.5, 0, 0])[0]; m.position = Vector3(c.x, -c.y, z)
		m.scale = Vector3(k, k, minf(clampf(k, .9, 1.05), (World.CANOPY - 60 - z) / high if _below(c) else 9.0)); root.add_child(m)
		_trees.append(Vector4(c.x, c.y, z, z + ([80, 125, 165][tall] if kind == FIR else [44, 106, 166][tall])))

func _walked(p: Vector2) -> bool: return not world.stone(p) and not _in_hole(p)

## Ceux qui y travaillent : les faucheurs près de quelques threads morts, le courrier sur ses fils, un arbre qu'on lance.
func _life() -> void:
	var spots := []; var near := _trees.duplicate()
	for t in world.trails: for i in range(1, t.size() - 1, 3): spots.append([t[i], t[i].direction_to(t[i + 1]).orthogonal()])
	_r.seed = 21; var taken: Array[Vector2] = []
	for q: Array in spots:
		if reapers.size() >= 6: break
		var c: Vector2 = q[0] + q[1] * 105.0
		if world.zone_at(c) > 0 or taken.any(func(p: Vector2) -> bool: return p.distance_to(c) < 1100) or near.any(func(t: Vector4) -> bool: return Vector2(t.x, t.y).distance_to(c) < 130) or _in_hole(c) or world.ground(c) != world.ground(q[0]): continue
		var z := world.ground(c); taken.append(c); _tree(c, z, 24, WIDE, 0, 0, 0, DEAD); _done(); var side: Vector2 = (q[1] as Vector2).orthogonal()
		reapers.append(_reaper([c, c + side * 58 + Vector2(0, 12), c + side * 190 - q[1] * 20.0]))
	for q: Array in spots:                   # l'arbre qui se charge, près du premier chemin libre
		var c: Vector2 = q[0] - q[1] * 100.0
		if c.distance_to(world.at) < 300 or world.zone_at(c) > 0 or near.any(func(t: Vector4) -> bool: return Vector2(t.x, t.y).distance_to(c) < 150) or _in_hole(c): continue
		_launch(c); break
	var lines := 0
	for i in near.size():
		if lines >= 16: break
		var a: Vector4 = near[i]; if hash(a) % 3: continue
		for b: Vector4 in near.slice(i + 1):
			var m := Vector2(a.x + b.x, a.y + b.y) / 2; var far := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y))
			if far < 320 or far > 560 or absf(a.z - b.z) > 1 or absf(a.w - b.w) > 40 or minf(a.w - a.z, b.w - b.z) < 100 or not _walked(m) or taken.any(func(p: Vector2) -> bool: return p.distance_to(m) < 500): continue
			_line(a, b); taken.append(m); lines += 1; break

## L'herbe : des brins debout, jamais sur le sentier. Et parmi eux, des curseurs de texte, qui attendent qu'on écrive.
func _grass() -> void:
	_r.seed = 5; const PART := 700.0; var paths := {}
	for t in world.trails: for i in t.size() - 1: for k in 4: var c := Vector2i(t[i].lerp(t[i + 1], k / 4.0) / 45); for y in range(-1, 2): for x in range(-1, 2): paths[c + Vector2i(x, y)] = true
	for j in ceili(world.size.y / PART): for i in ceili(world.size.x / PART):
		for n in 130:
			var c := Vector2(i + _r.randf(), j + _r.randf()) * PART; var kind := n % 26 == 0
			if paths.has(Vector2i(c / 45)) or _in_hole(c) or c.distance_to(Vector2(world.ring.x, world.ring.y)) < world.ring.z - 60 or world.stone(c, 14.0) and kind or world.ramps.any(func(q: Array) -> bool: return (q[0] as Rect2).grow(24).has_point(c)): continue
			var z := world.ground(c)
			if kind:
				if world.zone_at(c) > 0 or absf(world.ground(c + Vector2(0, 9)) - z) > 1: continue
				_foot = z; var beat := .5 + .5 * _r.randf(); for q: Array in [[-1.5, 0, 3, 33], [-6, 0, 12, 4], [-6, 33, 12, 4]]: _box(Vector3(c.x + q[0], c.y, z + q[1]), Vector3(q[2], 2, q[3]), Color(.92, 1, .90), beat, 12)
				continue
			_is = Vector4(8, 0, z, 0); _of = c; _tint = _r.randf()
			for k in 4:
				var x := c.x + (k - 1.5) * 4.5; var tip := x + (k - 1.5) * 3 + _r.randf_range(-3, 3); var o := _v.size(); var tall := _r.randf_range(16, 32)
				point(Vector3(x - 1.8, c.y, z), Vector3(0, 1, 0), c, 0); point(Vector3(x + 1.8, c.y, z), Vector3(0, 1, 0), c, 0); point(Vector3(tip, c.y, z + tall), Vector3(0, 1, 0), c, 1)
				_i.append_array([o, o + 1, o + 2])
		_done()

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
	const N := 5; var deep := b.size.y / N; var high: float = World.STEP / N
	for i in N:
		var y := b.end.y - i * deep; var x := b.position.x + (i - 2) * 2.0
		_block(Vector3(x, b.position.y, z), Vector3(b.size.x, y - b.position.y, (i + 1) * high - 5))
		_block(Vector3(x - 3, y - deep - 2, z + i * high), Vector3(b.size.x + 6, deep + 5, high), Rect2(Leaves.bar_at(i), Vector2(Leaves.BAR * 3)), Rect2(Leaves.bar_at(N), Vector2(Leaves.BAR * 3)))

## Un réverbère : un socle, un mât, une lanterne à quatre vitres, et la lumière qui tombe. L'ampoule est à la hauteur que dit la règle.
func _lamp(c: Vector2) -> void:
	var z: float = world.ground(c); var b: float = World.BULB; _foot = z; var iron := Color("#2c3448"); var pale := Color("#5c6a90")
	_box(Vector3(c.x - 11, c.y - 9, z), Vector3(22, 18, 5), iron); _box(Vector3(c.x - 7, c.y - 6, z + 5), Vector3(14, 12, 7), pale)
	_box(Vector3(c.x - 3.5, c.y - 3.5, z + 12), Vector3(7, 7, b - 24), iron); _box(Vector3(c.x - 6, c.y - 5, z + 40), Vector3(12, 10, 4), pale)
	_box(Vector3(c.x - 13, c.y - 11, z + b - 12), Vector3(26, 22, 4), pale)
	_box(Vector3(c.x - 11, c.y - 9, z + b - 8), Vector3(22, 18, 26), Color.BLACK, 0, 14)
	for x: float in [-13, 10]: for y: float in [-11, 8]: _box(Vector3(c.x + x, c.y + y, z + b - 8), Vector3(3, 3, 26), iron)
	for i in 4: var w := 34.0 - i * 9; _box(Vector3(c.x - w / 2, c.y - w * .44, z + b + 18 + i * 5), Vector3(w, w * .88, 5), pale if i == 0 else iron)
	_ring(c, 11, z, 74, z + 1, 0, 13, z + b - 12, 1, 0)

## Une fenêtre a poussé dans le feuillage.
func _pane(c: Vector2, z: float, what: int) -> void:
	_is = Vector4(10, 0, z, 0); _of = c; _tint = 0; var s := Vector2(Leaves.PANEL * 3) * Vector2(1, 1.25)
	var up := Vector3(0, 0, s.y); var a := Vector3(c.x - s.x / 2, c.y, z); var b := a + Vector3(s.x, 0, 0)
	quad([a + up, b + up, b, a], Vector3(0, 1, 0), _corners(Rect2(Leaves.panel_at(what), Vector2(Leaves.PANEL * 3))), [1, 1, 0, 0], s.y)

## Une feuille : une petite fenêtre debout, et son ombre juste derrière. lit : ce qu'elle reçoit de jour.
func _sheet(c: Vector2, z: float, from: Vector2, pts: Vector2, size: float, lit: float, base: float) -> void:
	_is = Vector4(13, 0, base, lit); _of = c; _tint = 0; var s := pts * 3 * size; s.y *= 1.25
	var up := Vector3(0, 0, s.y); var a := Vector3(c.x - s.x / 2, c.y, z); var b := a + Vector3(s.x, 0, 0); var o := Vector3(5, -1.5, -6)
	quad([a + up + o, b + up + o, b + o, a + o], Vector3(0, 1, 0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 0, 0], s.y)
	quad([a + up, b + up, b, a], Vector3(0, 1, 0), _corners(Rect2(from, pts * 3)), [1, 1, 0, 0], s.y)

## Un feuillage de fenêtres, en cascade sur un dôme : celles du bas dans l'ombre, celles du haut au jour.
func _leaves(c: Vector2, z: float, r: float, high: float, tint: int, base: float) -> void:
	var size := clampf(r / 78, .78, 1.2)
	for row: Array in [[.72, .80, 2, .92, -1.0], [-.22, .92, 4, .66, 1.0], [.12, 1.0, 5, .86, 1.0], [.48, .86, 4, 1.06, 1.0], [.84, .56, 3, 1.26, 1.0], [1.14, .12, 1, 1.5, 1.0]]:
		for i in row[2]:
			var a := lerpf(.10, PI - .10, (i + .5) / row[2] + _r.randf_range(-.05, .05)); var p: Vector2 = c + Vector2(cos(a), sin(a) * .72 * row[4]) * r * row[1]
			_sheet(p, z + (high + 34) * row[0] + _r.randf_range(-7, 7), Leaves.leaf_at(tint, 6 if _r.randf() < .10 else _r.randi_range(0, 5)), Vector2(Leaves.LEAF), size * _r.randf_range(.92, 1.12), row[3], base)

## L'arbre qu'on vient de lancer : il pousse fenêtre par fenêtre, puis il recommence.
func _launch(c: Vector2) -> void:
	var z: float = world.ground(c)
	for j in 4: _ring(c, 2, z, 9 - j * .8, z + j * 24, j / 4.0, 8.2 - j * .8, z + j * 24 + 24, (j + 1) / 4.0, 1)
	_done()
	for q: Array in [[-26, 70, .85], [24, 76, .9], [0, 92, 1.0], [-34, 104, 1.0], [32, 110, 1.05], [2, 126, 1.15], [-18, 146, 1.2], [18, 152, 1.25], [0, 176, 1.35]]:
		_sheet(c + Vector2(q[0], 14 - absf(q[0]) * .3), z + q[1], Leaves.leaf_at(1, young.size() % 7), Vector2(Leaves.LEAF), .82, q[2], z); young.append(_done())
	_sheet(c + Vector2(0, 26), z + 14, Leaves.LOADING, Vector2(34, 14), 1, 1.5, z); _done()
	_foot = 0; _box(Vector3(0, 0, 0), Vector3(90, 1, 10), Color("#7dffb0"), 1); var bar: Node3D = _done(); bar.position = Vector3(c.x - 45, -(c.y + 27.5), z + 18.5); young.append(bar)

## Un fil tendu d'un arbre à l'autre, et un message qui y court.
static func _hang(a: Vector3, b: Vector3, k: float) -> Vector3: return a.lerp(b, k) - Vector3(0, 0, a.distance_to(b) * .32 * k * (1 - k))
func _line(from: Vector4, to: Vector4) -> void:
	var e := [Vector3(from.x, from.y + 4, from.w), Vector3(to.x, to.y + 4, to.w)]
	for s: float in [0, 7]: for k in 18: 
		var p := _hang(e[0], e[1], k / 18.0) + Vector3(0, 0, s); var q := _hang(e[0], e[1], (k + 1) / 18.0) + Vector3(0, 0, s); var c := Color("#48d8c0") if s else Color("#e08a4a")
		_is = Vector4(9, 0, 0, .55); _of = Vector2(c.r, c.g); _tint = c.b; quad([p + Vector3(0, 0, 3), q + Vector3(0, 0, 3), q, p], Vector3(0, 1, 0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], [1, 1, 0, 0])
	_done(); _foot = 0
	_box(Vector3(-15, 0, -20), Vector3(30, 2, 21), Color("#fff4dc"), .75)
	for k in 5: for x: float in [-13.5 + k * 3, 10.5 - k * 3]: _box(Vector3(x, 2, -2.5 - k * 2.4), Vector3(3, 1, 3), Color("#8a6a58"), .5)
	_box(Vector3(-3, 3, -15), Vector3(6, 1, 6), Color("#ff5a4a"), 1); mails.append([_done(), e[0], e[1], mails.size() * .37])

## Un faucheur : une pèlerine, deux yeux, et les ciseaux de « Couper », plus grands que lui. q : [pied du thread mort, où il coupe, où il porte]. Rend [corps, lame, lame, arbre, travail, dépôt, hauteur, où il est, son heure].
func _reaper(q: Array) -> Array:
	var z: float = world.ground(q[1]); _foot = 0; var coat := Color("#b4a4d8"); var o := []
	for i in 4: var w := 34.0 - i * 4; _box(Vector3(-w / 2, -w * .36, i * 9), Vector3(w, w * .72, 9), coat.darkened(.34 - .1 * i), .22)
	_box(Vector3(-13, -10, 36), Vector3(26, 20, 19), coat.lightened(.10), .28); _box(Vector3(-9, -7, 55), Vector3(18, 13, 5), coat, .28); _box(Vector3(-4, -6, 60), Vector3(8, 8, 6), coat, .28); _box(Vector3(-9, 9, 38), Vector3(18, 2, 13), Color("#141020"))
	for x: float in [-6, 3]: _box(Vector3(x, 11, 42), Vector3(3.5, 1, 6), Color("#f4f0ff"), 1)
	for i in 5: _box(Vector3(-20 + i * 2, -14 + i, 20 + i * 5), Vector3(38, 3, 3), Color("#c8c8d0").darkened(i * .08))      # son fagot de fils
	o.append(_done())
	for s: float in [-1, 1]:
		_box(Vector3(0, -2.5, 0), Vector3(40, 5, 4), Color("#e4ecf4") if s > 0 else Color("#b8c4d4"), .4)
		for r: Array in [[-24, -s * 3 - 2, 24, 4], [-24, -s * 15 - 2, 16, 4], [-24, minf(-s * 3, -s * 15), 4, 12], [-11, minf(-s * 3, -s * 15), 4, 12]]: _box(Vector3(r[0], r[1], 0), Vector3(r[2], r[3], 5), Color("#f0a0e8"), .4)
		o.append(_done())
	return o + [q[0], q[1], q[2], z, q[1], 0.0]

## Ils coupent, portent, reviennent. dt n'y change rien : tout se lit dans l'heure.
func work(time: float) -> void:
	for q: Array in panes:                # à mi-chemin de la lampe : elle avance deux fois moins vite que son ombre
		var w: World.Weld = q[0]; var p: Vector2 = q[2] + w.a.direction_to(w.b) * (w.shade(world.time) - w.a.distance_to(w.b) / 2) / 2; (q[1] as Node3D).position = Vector3(p.x, -p.y, World.LEDGE + 6)
	if door: door.visible = world.pieces.size() < world.total()
	var grown := fposmod(time * .11 + .35, 1.25)
	for i in young.size() - 1: (young[i] as Node3D).visible = grown > (i + .6) / (young.size() - 1)
	(young[-1] as Node3D).scale = Vector3(clampf(floorf(grown * 15) / 15, .04, 1), 1, 1)
	for q: Array in mails:
		var k := pingpong(time * .10 + q[3], 1.0); var p := _hang(q[1], q[2], k); (q[0] as Node3D).position = Vector3(p.x, -p.y - 2, p.z); (q[0] as Node3D).rotation.y = .10 * sin(time * 3 + q[3] * 9)
	for i in reapers.size():
		var r: Array = reapers[i]; var t := fposmod(time + i * 3.7, 11.0); var k := smoothstep(4.0, 6.2, t) * (1 - smoothstep(8.4, 10.6, t)); var at: Vector2 = r[4].lerp(r[5], k)
		var moving := k > .01 and k < .99; var snip := absf(sin(t * 3.2)) if t < 3.6 else .12; var tree: Vector2 = r[3]; var hop := absf(sin(time * 9)) * 4 if moving else 0.0
		(r[0] as Node3D).position = Vector3(at.x, -at.y, r[6] + hop)
		var aim: float = (tree - at).angle() if t < 4 else (r[5] - r[4]).angle() if t < 8.4 else (r[4] - r[5]).angle(); var hold := at + Vector2.from_angle(aim) * 12 + Vector2(0, 14)
		for j in 2: var b: Node3D = r[1 + j]; b.position = Vector3(hold.x, -hold.y, r[6] + 26 + hop); b.scale = Vector3.ONE * 1.35; b.rotation.z = -aim + (.05 + .45 * snip) * (1 if j else -1)
		r[7] = at; r[8] = t

## Un arbre à threads, entier : des fils sortent de terre, se tressent en tronc, montent, et retombent. r : son pied, celui de la règle ;
## stem : la hauteur du tronc ; wide, tall : son feuillage.
func _tree(c: Vector2, z: float, r: float, kind: int, stem: float, wide: float, tall: float, tint: int) -> void:
	var M := 9 if _sides == 24 else 3; var dead := tint == DEAD; var high := 150.0 if dead else stem + 24; var thin := .40 if r < 60 else .55
	for j in M if _sides == 24 or dead else 0:      # d'en haut, le tronc est caché
		var u := j / float(M); var w := (j + 1) / float(M)
		_ring(c, 2, z, r * (thin + (1.04 - thin) * pow(1 - u, 4.0)), z + high * u, u, r * (thin + (1.04 - thin) * pow(1 - w, 4.0)), z + high * w, w, tint)
	if dead:                                 # quelques fils gris pendent encore, et une fenêtre qui ne répond plus
		var out := maxf(74, r * 1.05)
		for q: Array in [[.62, 74.0], [.40, 104.0]]: _ring(c, 5, z, out * q[0] + r * .2, z + q[1], 0, r * thin, z + 156, 1, 4.1)
		_pane(c + Vector2(0, 26 + r * .5), z + 92, Leaves.PANELS.size() - 1); return
	if kind == WIDE:
		for q: Array in [[1.0, -26.0, .34], [.90, 2.0, .52]]: _ring(c, 5, z, wide * q[0], z + stem + q[1], 0, wide * .80, z + stem + tall * q[2] + 8, 1, tint + .3)      # les fils retombent tout autour
		_crown(c, z + stem, z, wide * .86, tall * .9, Leaves.crown_at(tint), 88, 9 if _sides == 24 else 4, .34)      # le sombre entre les fenêtres
		_leaves(c, z + stem, wide, tall, tint, z)
		if _r.randf() < .5: _pane(c + Vector2(0, wide + 9), z + stem - 34, _r.randi() % (Leaves.PANELS.size() - 1))
		return
	const N := 6; var odd := _r.randi() % 2
	for j in N:                              # un sapin : des fenêtres de plus en plus petites, chacune avec sa frange de fils
		var u := j / float(N); var foot := z + stem + tall * u * .86; var w := wide * (1 - u * .86)
		_ring(c, 5, z, w * 1.04, foot, 0, w * .74, foot + tall * .15, 1, tint + .1 * j)
		w *= 1.72; var n := 0; for q in Leaves.WIDTHS.size(): if absf(Leaves.WIDTHS[q] * 3 - w) < absf(Leaves.WIDTHS[n] * 3 - w): n = q
		var x := c.x - w / 2 + _r.randf_range(-.07, .07) * w; var pts := Vector2(Leaves.WIDTHS[n], 8) * 3
		_is = Vector4(13, 0, z, .74 + .13 * j); _of = c; _tint = 0
		_block(Vector3(x, c.y - w * .36, foot + tall * .13), Vector3(w, w * .72, 25), Rect2(Leaves.tier_at(tint, n, (odd + j) % 2), pts), Rect2(Leaves.body_at(tint), Vector2(minf(w, 156), minf(w * .72, 108))))

# ---------- la cime ----------
## Un arbre assez près d'un câble ou d'un feuillage pour le cacher : il reste plus bas.
func _below(c: Vector2) -> bool:
	for q in world.decks: if c.distance_to(Vector2(q.x, q.y + 60)) < q.z + 160: return true
	for l in world.spans: for i in l.size() - 1: if c.distance_to(Geometry2D.get_closest_point_to_segment(c, l[i], l[i + 1])) < 200: return true
	return false

func _canopy() -> void:
	const Z := World.CANOPY; _r.seed = 31
	for l in world.spans: for i in l.size() - 1:      # deux mains courantes de fils de part et d'autre d'un gros câble
		var a := _edge(l[i], l[i + 1]); var b := _edge(l[i + 1], l[i]); var n := maxi(1, ceili(a.distance_to(b) / 60)); var side := a.direction_to(b).orthogonal()
		for q: Array in [[0.0, World.THREAD - 4, -World.THREAD + 6], [-World.THREAD - 2, 7.0, 4.0], [World.THREAD + 2, 7.0, 4.0]]:
			var p := []; var w := []
			for k in n + 1: var c: Vector2 = a.lerp(b, k / float(n)) + side * q[0]; p.append(Vector3(c.x, c.y, Z + q[2])); w.append(q[1])
			_cable(p, w, 9 if q[0] == 0 else 5)
		_done()
	for q in world.decks: _deck(Vector2(q.x, q.y), q.z, q.w); _done()

## Où un câble sort du feuillage qui le tient : dessus, il n'y a que le plancher.
func _edge(a: Vector2, b: Vector2) -> Vector2:
	var p := a
	while p.distance_to(b) > 8 and world.decks.any(func(q: Vector4) -> bool: var d := p.distance_to(Vector2(q.x, q.y)); return d < q.z - 14 and d > q.w - 4): p = p.move_toward(b, 6)
	return p

## Un feuillage : une cime dont les fils se sont tressés en plancher. Des feuilles debout au nord, qui retombent au sud : elles ne la cachent pas.
func _deck(c: Vector2, r: float, hole: float) -> void:
	const Z := World.CANOPY; var tint := Ground.tint_of(c)
	if hole == 0 and world._wild[world.cell(c)] and not _in_hole(c):
		var z := world.ground(c)
		for j in 8: var u := j / 8.0; var w := (j + 1) / 8.0; var thick := clampf(r * .2, 22, 40); _ring(c, 2, z, thick * (1 + .6 * pow(1 - u, 4)), lerpf(z, Z - 30, u), u, thick * (1 + .6 * pow(1 - w, 4)), lerpf(z, Z - 30, w), w, tint)
	_ring(c, 5, Z, r * 1.02, Z - 74, 0, r * .94, Z - 4, 1, tint + .3); _ring(c, 5, Z, r * .86, Z - 110, 0, r * .8, Z - 20, 1, tint + .5)
	_ring(c, 16, Z, r, Z, 0, hole, Z, 1, tint)
	if hole: _ring(c, 16, Z, hole + 3, Z - 26, 0, hole + 3, Z, .02, tint)
	var n := int(r * TAU / 46)
	for k in n:
		var a := (k + _r.randf_range(-.3, .3)) * TAU / n; var d := Vector2.from_angle(a); var p := c + d * r * _r.randf_range(.96, 1.05)
		if world.spans.any(func(l: PackedVector2Array) -> bool: return range(l.size() - 1).any(func(i: int) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])) < World.THREAD + 26)): continue
		var z := lerpf(Z - 4, Z - 58, smoothstep(-.55, .5, d.y)); _sheet(p, z, Leaves.leaf_at(tint, _r.randi_range(0, 6)), Vector2(Leaves.LEAF), _r.randf_range(.62, .92), lerpf(.95, .8, d.y * .5 + .5), Z)

## Une corde, deux fils et des barreaux. Roulée : un rouleau sous le feuillage, et un bout qui pend, trop haut.
func _rope(r: World.Rope) -> void:
	if r.to != Vector2.INF: _ladder(r); return
	const Z := World.CANOPY; var foot: float = world.ground(r.at) if not r.up else Z - 150; var pale := Color("#ffe2a8")
	for x: float in [-13, 13]:
		var p := []; var w := []; var n := ceili((Z + 30 - foot) / 40)
		for k in n + 1: p.append(Vector3(r.at.x + x, r.at.y, lerpf(foot, Z + 30, k / float(n)))); w.append(3.5)
		_cable(p, w, 5, true)
	for k in int((Z + 20 - foot) / 24): _foot = 300; _box(Vector3(r.at.x - 14, r.at.y - 2, foot + 10 + k * 24), Vector3(28, 4, 5), pale, .55)
	_foot = Z
	if r.up: _box(Vector3(r.at.x - 24, r.at.y - 10, Z + 2), Vector3(48, 22, 24), Color("#c98a4a"), .3); for k in 4: _box(Vector3(r.at.x - 26, r.at.y - 12, Z + 4 + k * 6), Vector3(52, 26, 2.5), pale, .5)
	else: for x: float in [-20, 16]: _box(Vector3(r.at.x + x, r.at.y - 2, Z), Vector3(5, 5, 34), pale, .4)

## Une échelle, du bord d'un pont à la corniche.
func _ladder(r: World.Rope) -> void:
	var top: float = world.ground(r.at); var y := lerpf(r.at.y, r.to.y, .62); var pale := Color("#ffe2a8")
	for x: float in [-15, 13]:
		_foot = 300; _box(Vector3(r.to.x + x, y, World.LEDGE), Vector3(4, 4, top - World.LEDGE + 16), pale, .4)
		_box(Vector3(r.to.x + x, minf(y, r.at.y), top + 2), Vector3(4, absf(y - r.at.y), 4), pale, .4)
	for k in int((top - World.LEDGE) / 24): _box(Vector3(r.to.x - 14, y - 1, World.LEDGE + 12 + k * 24), Vector3(28, 5, 5), pale, .5)

## La corniche : des touches et des bouts de fenêtres coincés en travers du trou. Plus bleue dans les niches ; les soudeurs, et leur fenêtre.
func _ledge() -> void:
	if world.ledges.is_empty(): return
	const S := 26.0; _r.seed = 12; _foot = World.LEDGE; var box := Rect2(world.ledges[0][0], Vector2.ZERO)
	for l in world.ledges: for p in l: box = box.expand(p)
	box = box.grow(110)
	for j in int(box.size.y / S): for i in int(box.size.x / S):
		var p := box.position + Vector2(i, j) * S; var c := p + Vector2(S, S) / 2
		if not world.on_ledge(c): continue
		var home := world.niches.any(func(q: Vector3) -> bool: return c.distance_to(Vector2(q.x, q.y)) < q.z)
		var deep := _r.randf_range(10, 34); _box(Vector3(p.x, p.y, World.LEDGE - deep), Vector3(S - 3, S - 3, deep), (Color("#4a68b4") if home else Color("#5c5a74")).darkened(_r.randf_range(0, .28)))
	_done()
	for w in world.welds:
		var d := w.a.direction_to(w.b); var side := d.orthogonal(); var mid := (w.a + w.b) / 2; var on := (w.lamp + mid) / 2; var long := w.a.distance_to(w.b) / 4 + 60; _foot = World.LEDGE + 1
		_box(Vector3(w.lamp.x - 13, w.lamp.y - 13, World.LEDGE + 58), Vector3(26, 26, 24), Color("#ffd890"), 1); _box(Vector3(w.lamp.x - 18, w.lamp.y - 18, World.LEDGE + 82), Vector3(36, 36, 8), Color("#8a7a58"), .2)
		_box(Vector3(w.lamp.x - 3, w.lamp.y - 3, World.LEDGE + 90), Vector3(6, 6, 500), Color("#6b5a40"), .15)
		_cable([Vector3(on.x - d.x * long, on.y - d.y * long, World.LEDGE + 76), Vector3(on.x + d.x * long, on.y + d.y * long, World.LEDGE + 76)], [3.5, 3.5], 5)
		_done(); var W := w.half
		_box(Vector3(-W / 2, -5, 0), Vector3(W, 10, 58), Color("#2c3a66"), .12); _box(Vector3(-W / 2, -7, 58), Vector3(W, 14, 14), Color("#5a86e0"), .5); _box(Vector3(W / 2 - 13, 6, 60), Vector3(9, 2, 9), Color("#ffe2a8"), .8)
		for k in 3: _box(Vector3(-W / 2 + 8, 5, 40 - k * 14), Vector3([58, 40, 50][k], 1.5, 5), Color("#9ab4e8"), .5)
		var o := _done(); o.rotation.z = -(d.angle() if d.x > 0 else (-d).angle()); panes.append([w, o, on])

## Un anneau de paroi, d'un cercle à l'autre.
func _ring(c: Vector2, kind: float, z: float, r0: float, z0: float, k0: float, r1: float, z1: float, k1: float, tint: float) -> void:
	_is = Vector4(kind, 0, z, r0); _of = c; _tint = tint; var N := _sides
	for k in N:
		var d := Vector2.from_angle(k * TAU / N); var e := Vector2.from_angle((k + 1) * TAU / N); var m := (d + e).normalized()
		quad([Vector3(c.x + d.x * r1, c.y + d.y * r1, z1), Vector3(c.x + e.x * r1, c.y + e.y * r1, z1), Vector3(c.x + e.x * r0, c.y + e.y * r0, z0), Vector3(c.x + d.x * r0, c.y + d.y * r0, z0)], Vector3(m.x, m.y, 0), [c, c, c, c], [k1, k1, k0, k0])

func _crown(c: Vector2, z: float, base: float, r: float, high: float, from: Vector2, read: float, n: int, low := 0.0) -> void:
	_is = Vector4(4, 0, base, r); _of = c; _tint = 0
	for i in n:
		var k := lerpf(low, 1, i / float(n - 1)); var wide := lerpf(.84, 1.0, minf(k / .22, 1)) * sqrt(maxf(0, 1 - .86 * pow(maxf(0, k - .22) / .78, 2)))
		disc(c, r * wide, z + high * k, from, read * .90, k, 28 if _sides == 24 else 10)

## La paroi d'une marche : là où le sol n'est pas à la même hauteur des deux côtés du trait.
func _face(a: Vector2, b: Vector2) -> void:
	_tint = 0
	var n := maxi(1, ceili(a.distance_to(b) / 10)); var d := a.direction_to(b); var s := d.orthogonal()
	for i in n:
		if _in_hole(a.lerp(b, (i + .5) / n)): continue
		var p := a.lerp(b, i / float(n)); var q := a.lerp(b, (i + 1) / float(n)); var m := d * .5
		var l := [world.ground(p + m + s * 1.5), world.ground(q - m + s * 1.5)]; var r := [world.ground(p + m - s * 1.5), world.ground(q - m - s * 1.5)]
		if absf(l[0] - r[0]) < 2 and absf(l[1] - r[1]) < 2: continue
		var out := -s if l[0] + l[1] > r[0] + r[1] else s; var top: Array = l if out == -s else r; var foot: Array = r if out == -s else l
		_is = Vector4(1, 0, foot[0], maxf(3, top[0] - foot[0]))
		quad([Vector3(p.x, p.y, top[0]), Vector3(q.x, q.y, top[1]), Vector3(q.x, q.y, foot[1]), Vector3(p.x, p.y, foot[0])], Vector3(out.x, out.y, 0), [p, q, q, p], [1, 1, 0, 0])
