extends Node2D
## Le sol de la forêt de threads, vu de dessus : un circuit imprimé, peint une seule fois. Un point vaut 3 unités.
## Deux passages identiques : les couleurs, puis (is_map) ce qui vit : avancement des signaux, nature, lueur (voir scene.gdshaderinc).

@export var is_map := false
const FONT := preload("res://fonts/Jersey10.woff2")
const PT := 3.0
const WIRES := [Color("#c8743a"), Color("#e0a05a"), Color("#4f8f86"), Color("#7c5a94"), Color("#b8493c"), Color("#c9b46a"), Color("#5a7f9c"), Color("#8d8577")]
## Un arbre : sombre, moyen, clair, bout des fils.
const CROWNS := [[Color("#5c2f1c"), Color("#b0602c"), Color("#e59a4e"), Color("#ffd9a0")], [Color("#143f46"), Color("#23808a"), Color("#4fc4b8"), Color("#baffee")],
	[Color("#36205c"), Color("#6d43a8"), Color("#a878e0"), Color("#ead0ff")], [Color("#26401c"), Color("#54823a"), Color("#97b850"), Color("#eaffa8")]]
const SILK := Color("#c3d2c2")
const GOLD := Color("#d9ad55")

var world: World
var _one := -1                             # le numéro d'un programme : ce nœud ne dessine que lui
var _down := false                        # il est dessiné arrêté
var _r := RandomNumberGenerator.new()

## Chaque programme a son propre nœud : en arrêter un ne redessine que lui, le reste du circuit garde ses traits (270 ms, sinon).
func lay(w: World) -> void:
	world = w; queue_redraw()
	for c in get_children(): remove_child(c); c.queue_free()
	for i in w.programs.size():
		var c: Node2D = get_script().new()
		c.world = w; c.is_map = is_map; c._one = i; add_child(c)

func touch_up() -> void: for c in get_children(): if world.programs[c._one].dead != c._down: c.queue_redraw()

func _draw() -> void:
	if world == null: return
	if _one >= 0:
		var q := world.programs[_one]
		_down = q.dead; _units(); _r.seed = hash(q.at)
		if _down: _stump(q.at, q.r)
		else: _tree(q.at, q.r)
		return
	_r.seed = 1997
	_units()
	for i in 118: _bus()
	for i in 34: _footprint()
	for i in 1500: _speck()
	_signs()
	_units()
	if world.swarm and is_map: for q: PackedVector2Array in Under.edges(): draw_colored_polygon(q, Color(0, .6, 0))      # les crevasses : le shader creuse
	if world.swarm: for l in world.swarm.lanes: _track(l)
	for p in world.saves: _pad(p)
	for w: Dictionary in world.harness: _harness(w.p, w.r)
	for l in world.lamps: _socket(l.at)
	for b in world.props:
		if world.programs.any(func(q: World.Program) -> bool: return q.win == b): continue
		_r.seed = hash(Vector2(b.x, b.y))
		var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
		match b.kind:
			"tree": _tree(c, b.w / 2)
			"cap": _capacitor(c, b.w / 2)
			"coil": _coil(c, b.w / 2)

func _units() -> void: draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / PT)
func _snap(p: Vector2) -> Vector2: return (p / PT).floor() * PT
func _dot(p: Vector2, w: float, h: float, c: Color) -> void: draw_rect(Rect2(_snap(p), Vector2(w, h) * PT), c)

func _busy(p: Vector2, r: float) -> bool:
	if world.stone(p, r) or world.programs.any(func(q: World.Program) -> bool: return q.at.distance_to(p) < q.r + r): return true
	return world.lamps.any(func(l: World.Lamp) -> bool: return l.at.distance_to(p) < r + 50) or world.saves.any(func(q: Vector2) -> bool: return q.distance_to(p) < r + 60)

# ---------- pistes ----------

## Un paquet de pistes parallèles, coudées à 45 degrés, qui finissent par des trous dorés.
func _bus() -> void:
	var p := Vector2(_r.randi_range(2, 158), _r.randi_range(2, 88)) * 30
	var dir := _r.randi_range(0, 7)
	var line := PackedVector2Array([p])
	for i in _r.randi_range(3, 7):
		p += Vector2.from_angle(dir * PI / 4) * _r.randi_range(4, 17) * 30
		line.append(p)
		dir += 1 if _r.randf() < .5 else -1
	var n := _r.randi_range(1, 6)
	var tint := Color("#4f8a62").lerp(Color("#4d7f95"), _r.randf()) * _r.randf_range(.9, 1.15)
	var kind := .36 if _r.randf() < .3 else .22
	for k in n:
		var o := _beside(line, (k - (n - 1) / 2.0) * 12)
		var live := _r.randf() < .55          # toutes les pistes ne portent pas un signal ; les deux passages tirent autant de nombres
		var at := .02 + _r.randf() * .08
		if is_map:
			if not live: continue
			var c := PackedColorArray()
			for i in o.size():
				if i: at += o[i].distance_to(o[i - 1]) / 2400
				c.append(Color(minf(at, 1), kind, 0))
			draw_polyline_colors(o, c, -1)
		else:
			draw_polyline(o, tint, -1)
			for q: Vector2 in [o[0], o[-1]]: draw_circle(q, 7.5, GOLD); draw_circle(q, 3, Color("#10181a"))

static func _beside(line: PackedVector2Array, off: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in line.size():
		var a := (line[i] - line[i - 1]).normalized() if i else (line[1] - line[0]).normalized()
		var b := (line[i + 1] - line[i]).normalized() if i < line.size() - 1 else a
		var n := (a.orthogonal() + b.orthogonal())
		o.append(line[i] + n / maxf(.5, n.length_squared() / 2) * off)
	return o

## La piste des porteurs : un sillon clair bordé d'or, des chevrons dans le sens de la marche, et une place pour chaque pile.
func _track(l: Swarm.Lane) -> void:
	if is_map: draw_polyline(l.way, Color.BLACK, 36); return      # un pont, au-dessus d'une crevasse
	draw_polyline(l.way, GOLD * .9, 24); draw_polyline(l.way, Color("#4d8d7c"), 18)
	for i in range(12, l.way.size() - 6, 22):
		var p := _snap(l.way[i]); var d := l.way[i].direction_to(l.way[i + 2])
		for s: float in [-1, 1]: draw_line(p, p - d * 6 + d.orthogonal() * 5 * s, Color("#9fdcc2"), -1)
	if l.lazy: return
	for q in l.piles: draw_rect(Rect2(_snap(q.at) - Vector2(48, 36), Vector2(96, 48)), GOLD * .62); draw_rect(Rect2(_snap(q.at) - Vector2(45, 33), Vector2(90, 42)), Color("#25453f"))

# ---------- petites choses ----------

## L'empreinte d'une puce absente : ses pattes dorées, son contour, son nom.
func _footprint() -> void:
	var s := Vector2(_r.randi_range(4, 9), _r.randi_range(3, 7)) * 24
	var p := _snap(Vector2(_r.randf_range(80, world.size.x - 300), _r.randf_range(80, world.size.y - 250)))
	var name := "U%d" % _r.randi_range(2, 99)
	for c: Vector2 in [p, p + s, p + Vector2(s.x, 0), p + Vector2(0, s.y), p + s / 2]: if _busy(c, 46): return
	if is_map: return
	draw_rect(Rect2(p, s), Color("#0f2a2c", .30))
	var a := p
	for q: Vector2 in [Vector2(s.x, 0), Vector2(0, s.y), Vector2(-s.x, 0), Vector2(0, -s.y)]: draw_line(a, a + q, Color(SILK, .55), -1); a += q
	for i in int(s.x / 18):
		for y: float in [-9, s.y + 3]: _dot(p + Vector2(9 + i * 18, y), 2, 2, GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_string(FONT, ((p + Vector2(9, 33)) / PT).round(), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(SILK, .7))
	_units()

## L'herbe d'ici : résistances, petits condensateurs, trous, et quelques voyants.
func _speck() -> void:
	var p := Vector2(_r.randf_range(20, world.size.x - 20), _r.randf_range(20, world.size.y - 20))
	var what := _r.randf()
	var tilt := _r.randf() < .5
	if _busy(p, 16): return
	if what > .955:
		var c: Color = [Color("#7dffd8"), Color("#ffb45e"), Color("#c79bff")][int(what * 1000) % 3]
		if is_map: _dot(p, 2, 2, Color(0, 0, 1))
		else: _dot(p - Vector2(3, 3), 4, 4, Color("#13201f")); _dot(p, 2, 2, c)
		return
	if is_map: return
	if what < .38: _dot(p, 1, 1, GOLD * .8)
	elif what < .72:
		_dot(p, 5 if not tilt else 2, 2 if not tilt else 5, Color("#d8d2c4"))
		_dot(p + (Vector2(3, 0) if not tilt else Vector2(0, 3)), 3 if not tilt else 2, 2 if not tilt else 3, Color("#181c22") if what < .55 else Color("#9c6a3c"))
	else: _dot(p, 2, 1, Color("#8fae8c"))

func _signs() -> void:
	if is_map: return
	draw_set_transform(Vector2.ZERO)
	for s: Array in Texts.SIGNS:
		draw_string(FONT, (Vector2(s[1], s[2]) / PT).round(), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s[3], Color(SILK, .62))

func _socket(p: Vector2) -> void:
	if is_map: draw_rect(Rect2(p - Vector2(42, 42), Vector2(84, 84)), Color.BLACK); return
	draw_rect(Rect2(p - Vector2(39, 39), Vector2(78, 78)), Color("#171b22"))
	draw_rect(Rect2(p - Vector2(33, 33), Vector2(66, 66)), Color("#3d434c"))
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: _dot(p + c * 27, 2, 2, Color("#a9adb0"))

func _pad(p: Vector2) -> void:
	if is_map: draw_circle(p, 48, Color.BLACK); return
	draw_circle(p, 45, Color("#13242c")); draw_circle(p, 39, GOLD * .85); draw_circle(p, 33, Color("#16303a"))

# ---------- obstacles ----------

## Un faisceau de câbles : une dizaine de fils côte à côte, tenus par des colliers.
func _harness(line: PackedVector2Array, r: float) -> void:
	var dark := Color.BLACK if is_map else Color("#0d1114")
	for q in line: draw_circle(q, r + 6, dark)
	draw_polyline(line, dark, (r + 6) * 2)
	var n := int(r * 2 / PT)
	var first := _r.randi_range(0, 7)
	var live := _r.randi_range(2, n - 3)
	for k in n + 1:
		var u := k / float(n) * 2 - 1
		var o := _beside(line, u * r)
		if is_map:
			if k != live: continue
			var at := .03
			var c := PackedColorArray()
			for i in o.size():
				if i: at += o[i].distance_to(o[i - 1]) / 2400
				c.append(Color(minf(at, 1), .36, 0))
			draw_polyline_colors(o, c, -1)
			continue
		var tint: Color = WIRES[(first + k / 2) % WIRES.size()]
		draw_polyline(o, tint * (1.12 - .62 * u * u) * (1.0 if k % 2 else .80), -1)
	if is_map: return
	for i in line.size() - 1:                # colliers
		var d := line[i].direction_to(line[i + 1])
		var far := line[i].distance_to(line[i + 1])
		var at := 70.0
		while at < far - 30:
			var p := line[i] + d * at
			draw_line(p - d.orthogonal() * (r + 4), p + d.orthogonal() * (r + 4), Color("#12161a"), 9)
			draw_line(p - d.orthogonal() * r * .6 + d * 3, p - d.orthogonal() * r * .1 + d * 3, Color("#6b7580"), -1)
			at += 150

func _shadow(c: Vector2, r: float) -> void:
	draw_circle(c, r + 12, Color(.02, .05, .07, .38)); draw_circle(c, r + 5, Color(.02, .05, .07, .55))

## Un arbre à threads : des fils jaillissent du tronc, une bobine, et retombent en tournant. Leur bout luit.
func _tree(c: Vector2, r: float) -> void:
	var t: Array = CROWNS[_r.randi_range(0, 3)]
	var curl := (1.0 if _r.randf() < .5 else -1.0) * _r.randf_range(.55, 1.15)
	if is_map: draw_circle(c, r * 1.02, Color.BLACK)
	else: _shadow(c, r); draw_circle(c, r * .95, (t[0] as Color) * .62)
	var n := int(r * 2.1)
	for i in n:
		var a := i * TAU * .618034 + _r.randf_range(-.05, .05)
		var far := r * (_r.randf_range(.80, 1.03) if i > n * .35 else _r.randf_range(.45, .85))
		var tone := _r.randf()
		var tip := _r.randf()
		var line := PackedVector2Array()
		var tints := PackedColorArray()
		for k in range(1, 8):
			var u := k / 7.0
			line.append(c + Vector2.from_angle(a + curl * pow(u, 1.4)) * far * u)
			tints.append((t[0] as Color).lerp(t[1] if tone < .6 else t[2], u) * (.80 + .35 * u * tone))
		if is_map:
			if tip < .30: _dot(line[-1], 1, 1, Color(0, 0, 1))
			continue
		draw_polyline_colors(line, tints, -1)
		if tip < .55: _dot(line[-1], 1, 1, t[3] if tip < .30 else t[2])
	if is_map: draw_circle(c, r * .2, Color.BLACK); return
	draw_circle(c, r * .21, Color("#0f1216")); draw_circle(c, r * .17, t[1]); draw_circle(c, r * .10, Color("#0f1216")); draw_circle(c, r * .05, GOLD)

## Ce qui reste d'un programme arrêté : sa place, et quelques fils par terre.
func _stump(c: Vector2, r: float) -> void:
	_r.seed = hash(c)
	if is_map: draw_circle(c, r * .3, Color.BLACK); return
	draw_circle(c, r * .96, Color(.03, .06, .07, .30))
	draw_arc(c, r * .94, 0, TAU, 60, Color(SILK, .28), -1)
	for i in 46:
		var a := _r.randf() * TAU
		var p := c + Vector2.from_angle(a) * r * _r.randf_range(.2, .95)
		draw_line(p, p + Vector2.from_angle(a + _r.randf_range(-1.4, 1.4)) * _r.randf_range(8, 30), Color("#5a4a44").lerp(Color("#3c4a50"), _r.randf()), -1)
	draw_circle(c, r * .21, Color("#0f1216")); draw_circle(c, r * .15, Color("#2a3338")); draw_circle(c, r * .06, GOLD * .6)

## Un condensateur : manchon sombre, dessus d'aluminium entaillé, bande du pôle négatif.
func _capacitor(c: Vector2, r: float) -> void:
	var a := _r.randf() * TAU
	var tint: Color = [Color("#232a4a"), Color("#3a1f33"), Color("#1d3a3a")][_r.randi_range(0, 2)]
	if is_map: draw_circle(c, r, Color.BLACK); return
	_shadow(c, r)
	draw_circle(c, r, tint * .7); draw_circle(c, r - 4, tint * 1.5)
	draw_arc(c, r - 7, a - .55, a + .55, 14, Color("#b9c0c8"), 12)
	draw_circle(c, r - 14, Color("#6d757c")); draw_circle(c - Vector2(3, 3), r - 18, Color("#9aa3a9")); draw_circle(c - Vector2(6, 6), (r - 18) * .72, Color("#aab3b8"))
	for i in 3:
		var d := Vector2.from_angle(a + i * TAU / 3) * (r - 20)
		draw_line(c, c + d, Color("#4d555c"), 4)

## Une bobine : du fil de cuivre enroulé sur un anneau.
func _coil(c: Vector2, r: float) -> void:
	if is_map: draw_circle(c, r, Color.BLACK); return
	_shadow(c, r)
	draw_circle(c, r, Color("#3a1c12"))
	var n := int(r * 1.5)
	for i in n:
		var d := Vector2.from_angle(i * TAU / n)
		draw_line(c + d.rotated(.10) * r * .44, c + d * (r - 2), [Color("#d98a48"), Color("#a85a2a"), Color("#7c3d1e")][i % 3], 4)
	draw_circle(c, r * .46, Color("#15110f")); draw_circle(c, r * .36, Color("#1c3230"))
