class_name World extends RefCounted
## La grande carte : MODE 4 en exploration, le regard de ROGUE, les puzzles. Aucun affichage, seulement des signaux.
##
## Tout est sombre, donc sûr. La lumière est ce que ROGUE regarde : des lampes fixes, qui brûlent et ferment les puzzles
## (« nœuds »), et son œil, qui patrouille. S'il voit MODE 4, le combat commence sur place : voir Fight.hunt.
## Mêmes règles que tools/knots.js, qui cherche et vérifie les puzzles : changer l'un oblige à changer l'autre.

signal noise(sound: StringName)
signal spoken(text: String)
signal told(name: String, under: String, seconds: float)      # bandeau
signal shake
signal spotted                           # l'œil l'a vue : combat
signal guarded                           # elle atteint la sortie : combat, sans fuite possible
signal ended                             # elle est sortie

const CELL := 10
const INSET := 9.0                       # une case n'est sombre qu'à cette distance du bord d'une ombre
const FAR := 50.0                        # les ombres vont jusqu'au bout de la lumière
const BODY := 12.0
const TRUNK := -8.0                      # on entre un peu sous le bord d'un composant, comme en combat
const SCREEN := Vector2(1600, 900)
const TOP := 36.0
const SPEED := 300.0
const BURN := 1.15                       # une lampe fixe la dissout en ce temps
const GLIDE := 4.0
const TAIL := 7
# l'œil de ROGUE
const EYE_REACH := 620.0
const EYE_CONE := .40                    # demi-angle, en radians
const EYE_AURA := 78.0
const EYE_SPEED := 130.0
const EYE_TURN := 1.5
const DOUBT := .75                       # vue pendant ce temps, l'alerte est donnée
const DOUBT_BACK := .45                  # le doute retombe de tant par seconde
const DAZED := 6.0                       # après un combat, l'œil reste fermé
const CLOSER := .62                      # au carrefour, chance qu'il prenne la direction de MODE 4

class Lamp:
	var at: Vector2
	var r: float
	var cells := PackedInt32Array()      # cases qu'elle éclaire en ce moment

class Zone:                              # un nœud, ou le terrain ouvert (box vide)
	var name := ""
	var box: Rect2
	var knot := false
	var energy := 0
	var energy_max := 0
	var entry := Vector2.ZERO
	var goal := Vector2.ZERO
	var piece := ""                      # morceau d'adresse posé au bout
	var sill := PackedInt32Array()       # cases juste devant son entrée
	var moves := 0

var size := Vector2(4800, 2700)
var nx := 480
var ny := 270
var walls: Array[PackedFloat64Array] = []      # faisceaux de câbles : x1, y1, x2, y2, demi-largeur
var mouths: Array[PackedFloat64Array] = []     # entrées des nœuds, fermées pendant un combat
var harness: Array = []                  # les mêmes, en lignes brisées, pour le dessin
var props: Array[Logic.Win] = []
var lamps: Array[Lamp] = []
var wins: Array[Logic.Win] = []
var zone_of := PackedInt32Array()        # zone de chaque fenêtre
var home: Array[Vector2] = []            # place de départ de chaque fenêtre
var zones: Array[Zone] = []              # la zone 0 est le terrain ouvert
var saves: Array[Vector2] = []
var exit: Rect2
var nodes: Array[Vector2] = []           # carrefours de l'œil
var roads: Array = []                    # voisins de chaque carrefour
var pieces := {}                         # morceaux trouvés

# MODE 4
var at := Vector2.ZERO
var v := Vector2.ZERO
var tail: Array[Vector2] = []
var life := 1.0
var born := 0.0
var gone := 0.0
var wait := 0.0
var hot := false                         # brûlée par une lampe fixe
var seen := 0.0                          # part de son corps vue par l'œil
var doubt := 0.0                         # 1 : il est sûr
var steer := Vector2.ZERO                # clavier
var target := Vector2.INF                # là où on l'a appelée
var holding := false                     # elle s'arrête : l'œil éclaire la suite du chemin
var by_keys := false                     # dernière façon de la déplacer
var save := 0                            # dernier point d'arrêt touché
var _path := PackedVector2Array()
var _step_at := 0
var _walked := 0.0
var _warned := false
var _knocked := false                    # la sortie lui a déjà dit non

# l'œil
var eye := Vector2.ZERO
var gaze := 0.0
var dazed := 0.0
var awake := false                       # il n'arrive qu'une fois le premier nœud quitté
var _to := 0
var _from := 0
var _sway := 0.0

# objet tenu
var held := -1
var dragging := false
var hover := -1
var _refused := false
var _press := Vector2.ZERO
var _origin := Vector2.ZERO
var _paid := false

var over := false                        # sortie
var modal := false
var burst := 0.0
var time := 0.0
var fights := 0
var hides := 0
var falls := 0
var clicks := 0.0                        # secondes passées à marcher, appelée d'un clic
var keys := 0.0                          # …et au clavier
var visited := PackedByteArray()         # brouillard de la carte, 16 x 9
var _stone := PackedByteArray()          # composants, câbles et bords
var _lit := PackedByteArray()            # combien de lampes fixes éclairent chaque case
var _star := AStarGrid2D.new()

func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://threads.json"))
	size = _v(d.size)
	nx = int(size.x) / CELL; ny = int(size.y) / CELL
	for w: Dictionary in d.walls:
		var line := PackedVector2Array()
		for p: Array in w.p: line.append(_v(p))
		harness.append({r = float(w.r), p = line})
		for i in line.size() - 1: walls.append(PackedFloat64Array([line[i].x, line[i].y, line[i + 1].x, line[i + 1].y, w.r]))
	for p: Dictionary in d.props:
		var b := Logic.Win.new()
		b.kind = p.kind; b.round = true; b.fixed = true; b.t = .9
		b.x = p.x - p.r; b.y = p.y - p.r; b.w = p.r * 2; b.h = p.r * 2
		props.append(b)
	for l: Dictionary in d.lamps:
		var o := Lamp.new()
		o.at = Vector2(l.x, l.y); o.r = l.r
		lamps.append(o)
	zones.append(Zone.new())
	for w: Dictionary in d.wins: _add_win(w, 0)
	for k: Dictionary in d.knots:
		var z := Zone.new()
		z.name = k.name; z.knot = true; z.box = Rect2(_v(k.at), SCREEN); z.energy_max = int(k.en); z.energy = z.energy_max
		z.entry = _v(k.entry); z.goal = _v(k.goal); z.piece = k.get("piece", "")
		zones.append(z)
		for w: Dictionary in k.wins: _add_win(w, zones.size() - 1)
		for m: Array in k.mouths:
			mouths.append(PackedFloat64Array([m[0], m[1], m[2], m[3], 14]))
			var a := Vector2(m[0], m[1])
			var b := Vector2(m[2], m[3])
			var out := a.direction_to(b).orthogonal() * 5
			if z.box.has_point((a + b) / 2 + out): out = -out
			for i in int(a.distance_to(b) / 5): z.sill.append(cell(a + a.direction_to(b) * i * 5 + out))
	for p: Array in d.saves: saves.append(_v(p))
	exit = Rect2(d.exit[0], d.exit[1], d.exit[2], d.exit[3])
	for p: Array in d.eye.nodes: nodes.append(_v(p))
	for i in nodes.size(): roads.append([])
	for r: Array in d.eye.roads: roads[int(r[0])].append(int(r[1])); roads[int(r[1])].append(int(r[0]))
	visited.resize(16 * 9)
	_build()
	begin()

static func _v(a: Array) -> Vector2: return Vector2(a[0], a[1])

func _add_win(d: Dictionary, zone: int) -> void:
	var b := Logic.Win.new()
	b.kind = d.file; b.x = d.x; b.y = d.y; b.w = d.w; b.h = d.h; b.t = .5      # kind : une ligne de Texts.FILES
	wins.append(b); zone_of.append(zone); home.append(Vector2(d.x, d.y))

## Le jeu commence, ou recommence.
func begin() -> void:
	pieces.clear(); save = 0; time = 0; fights = 0; hides = 0; falls = 0; clicks = 0; keys = 0
	over = false; modal = false; gone = 0; awake = false; visited.fill(0)
	for z in zones: z.energy = z.energy_max; z.moves = 0
	for i in wins.size(): wins[i].x = home[i].x; wins[i].y = home[i].y
	for l in lamps: _shine(l)
	_from = 0; _to = roads[0][0]; eye = nodes[0]; dazed = 0
	_arrive(saves[0])

func _arrive(p: Vector2) -> void:
	at = p; v = Vector2.ZERO; life = 1; born = 0; wait = .5; hot = false; doubt = 0; seen = 0; burst = 1
	target = Vector2.INF; _path.clear(); holding = false; held = -1; dragging = false
	tail.clear()
	for i in TAIL: tail.append(p)

# ---------- terrain ----------

## Le point est-il pris par un composant ou un faisceau de câbles ?
func stone(p: Vector2, r := BODY) -> bool:
	if p.x < 14 or p.y < TOP or p.x > size.x - 14 or p.y > size.y - 14: return true
	for b in props: if p.distance_squared_to(Vector2(b.x + b.w / 2, b.y + b.h / 2)) < (b.w / 2 + TRUNK + r) ** 2: return true
	for a in walls: if _to_line(p, a) < a[4] + r: return true
	return false

static func _to_line(p: Vector2, a: PackedFloat64Array) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a[0], a[1]), Vector2(a[2], a[3])))

## Grille des obstacles, une fois pour toutes. Chaque obstacle ne remplit que les cases autour de lui.
func _build() -> void:
	_stone.resize(nx * ny); _lit.resize(nx * ny)
	for i in nx:
		for j: int in [0, 1, 2, 3, ny - 1]: _stone[j * nx + i] = 1
	for j in ny:
		for i: int in [0, nx - 1]: _stone[j * nx + i] = 1
	for b in props:
		var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
		var r := b.w / 2 + TRUNK + BODY
		_fill(Rect2(c, Vector2.ZERO).grow(r), func(p: Vector2) -> bool: return p.distance_squared_to(c) < r * r)
	for a in walls:
		var r := a[4] + BODY
		_fill(Rect2(Vector2(a[0], a[1]), Vector2.ZERO).expand(Vector2(a[2], a[3])).grow(r), func(p: Vector2) -> bool: return _to_line(p, a) < r)
	_star.region = Rect2i(0, 0, nx, ny)
	_star.cell_size = Vector2(CELL, CELL); _star.offset = Vector2(CELL, CELL) / 2
	_star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_star.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; _star.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_star.update()
	for c in nx * ny: if _stone[c]: _star.set_point_solid(_id(c))

func _fill(r: Rect2, inside: Callable) -> void:
	for j in range(maxi(0, int(r.position.y / CELL)), mini(ny, int(r.end.y / CELL) + 1)):
		for i in range(maxi(0, int(r.position.x / CELL)), mini(nx, int(r.end.x / CELL) + 1)):
			if inside.call(Vector2(i + .5, j + .5) * CELL): _stone[j * nx + i] = 1

@warning_ignore("integer_division")
func _id(c: int) -> Vector2i: return Vector2i(c % nx, c / nx)
func cell(p: Vector2) -> int: return clampi(int(p.y / CELL), 0, ny - 1) * nx + clampi(int(p.x / CELL), 0, nx - 1)
func dark(p: Vector2) -> bool: var c := cell(p); return not _stone[c] and not _lit[c]

## Refait ce qu'une lampe fixe éclaire. Ligne par ligne, l'ombre d'un objet est un seul intervalle : Logic._shadow_row
## le calcule sur une grille de 160 x 90, dont on place le milieu sur la lampe.
func _shine(l: Lamp) -> void:
	for c in l.cells: _lit[c] -= 1; if not _lit[c] and not _stone[c]: _star.set_point_solid(_id(c), false)
	l.cells.clear()
	var o := Vector2i((l.at / CELL).floor()) - Vector2i(80, 45)      # coin de cette grille, en cases
	var off := Vector2(o) * CELL
	var lx := l.at.x - off.x
	var ly := l.at.y - off.y
	var near: Array[Logic.Win] = []
	for all: Array[Logic.Win] in [wins, props]:
		for b in all:
			var d := (l.at.clamp(Vector2(b.x, b.y), Vector2(b.x + b.w, b.y + b.h)) - l.at).length()
			if d > l.r: continue
			var m := Logic.Win.new()
			m.x = b.x - off.x; m.y = b.y - off.y; m.w = b.w; m.h = b.h; m.round = b.round
			near.append(m)
	var r := l.r + INSET
	for j in range(maxi(0, floori((ly - r) / CELL)), mini(90, ceili((ly + r) / CELL))):
		var half := r * r - (j * CELL + 5.0 - ly) ** 2
		if half <= 0 or j + o.y < 0 or j + o.y >= ny: continue
		half = sqrt(half)
		var i0 := maxi(ceili((lx - half - 5) / CELL), -o.x)
		var i1 := mini(floori((lx + half - 5) / CELL), nx - 1 - o.x)
		var hidden: Array[Vector2i] = []
		for b in near: hidden.append(Logic._shadow_row(b, lx, ly, j, FAR, i0, i1))
		for i in range(i0, i1 + 1):
			var safe := false
			for h in hidden: if i >= h.x and i <= h.y: safe = true; break
			if safe: continue
			var c := (j + o.y) * nx + i + o.x
			l.cells.append(c)
			if not _lit[c] and not _stone[c]: _star.set_point_solid(_id(c))
			_lit[c] += 1

## Une fenêtre a bougé de a à b : seules les lampes qui la touchent sont à refaire.
func _relight(a: Rect2, b: Rect2) -> void:
	for l in lamps:
		for r: Rect2 in [a, b]:
			if l.at.distance_to(l.at.clamp(r.position, r.end)) < l.r + INSET: _shine(l); break

func zone_at(p: Vector2) -> int:
	for i in range(1, zones.size()): if zones[i].box.has_point(p): return i
	return 0

func here() -> Zone: return zones[zone_at(at)]

# ---------- lumière, point par point ----------

func shadowed(from: Vector2, p: Vector2, reach: float) -> bool:
	for all: Array[Logic.Win] in [wins, props]:
		for b in all:
			if absf(b.x + b.w / 2 - from.x) > reach + b.w or absf(b.y + b.h / 2 - from.y) > reach + b.h: continue
			if over_it(b, from): continue
			if Logic.box_shade(b, from.x, from.y, p.x, p.y, 0, FAR): return true
	return false

## L'œil flotte : au-dessus d'un objet, il l'éclaire sans en être gêné.
static func over_it(b: Logic.Win, p: Vector2) -> bool:
	var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
	return p.distance_to(c) < b.w / 2 + 20 if b.round else Rect2(b.x, b.y, b.w, b.h).grow(20).has_point(p)

func burnt(p: Vector2) -> bool:
	for l in lamps: if p.distance_to(l.at) < l.r and not shadowed(l.at, p, l.r): return true
	return false

func eye_open() -> bool: return awake and dazed <= 0

## L'œil éclaire-t-il ce point ?
func watched(p: Vector2) -> bool:
	if not eye_open(): return false
	var d := p.distance_to(eye)
	if d > EYE_REACH or d > EYE_AURA and absf(angle_difference(gaze, (p - eye).angle())) > EYE_CONE: return false
	return not shadowed(eye, p, EYE_REACH)

# ---------- déroulé ----------

func frame(dt: float) -> void:
	time += dt
	var n := maxi(1, ceili(dt / .017))
	for i in n: _tick(dt / n)

func _tick(dt: float) -> void:
	burst = maxf(0, burst - dt * 2.2)
	if over:
		gone = minf(1, gone + dt * 1.4); at = at.lerp(exit.get_center(), minf(1, dt * 6)); _drag(dt)
		if gone >= 1 and not modal: modal = true; ended.emit()
		return
	_patrol(dt)
	if wait > 0: wait -= dt; born = minf(1, born + dt * 2); _drag(dt); return
	born = minf(1, born + dt * 2)
	_look(dt)
	_move(dt)
	_drag(dt)
	_touch()

## Est-elle vue ? Est-elle brûlée ?
func _look(dt: float) -> void:
	var side := (at - eye).normalized().orthogonal() * 13
	seen = (float(watched(at)) + float(watched(at + side)) + float(watched(at - side))) / 3 if at.distance_to(eye) < EYE_REACH + 20 else 0.0
	if seen > 0:
		doubt += dt * seen / DOUBT
		if not _warned and doubt > .12: _warned = true; noise.emit(&"spot")
		if doubt >= 1: doubt = 1; held = -1; dragging = false; spotted.emit(); return
	else:
		doubt = maxf(0, doubt - dt * DOUBT_BACK)
		if doubt == 0: _warned = false
	if burnt(at):
		life -= dt / BURN
		if not hot: hot = true; noise.emit(&"burn")
		if life <= 0: _melt()
	else: hot = false; life = minf(1, life + dt * .7)

func _melt() -> void:
	var z := here()
	noise.emit(&"melt"); spoken.emit(Texts.MELTED[1])
	_arrive(z.entry if z.knot else saves[save])

## Où va-t-elle ? Le clavier passe avant l'appel. Prise dans la lumière de l'œil sans ordre, elle file à l'ombre d'elle-même.
func _move(dt: float) -> void:
	var goal := Vector2.ZERO
	var exposed := seen > 0 or hot
	holding = false
	if dragging and not exposed: pass    # elle se fige tant qu'on tient une fenêtre
	elif steer != Vector2.ZERO:
		target = Vector2.INF; by_keys = true; keys += dt
		goal = steer.limit_length(1) * SPEED
	elif seen > 0 and target == Vector2.INF: goal = _flee() * SPEED * 1.1
	elif target != Vector2.INF:
		by_keys = false; clicks += dt
		goal = _follow() * SPEED
		if goal and not exposed and (watched(at + goal * .10) or watched(at + goal * .20)): goal = Vector2.ZERO; holding = true
	v = v.lerp(goal, 1 - exp(-dt * 14))
	if v.length() < 3: v = Vector2.ZERO; return
	_slide_by(v * dt)

## Un pas. Elle n'entre jamais dans la lumière d'une lampe fixe ; contre un bord, elle glisse le long.
func _slide_by(d: Vector2) -> void:
	var stuck := not dark(at)
	for a: float in [0, .5, -.5, 1.0, -1.0, 1.35, -1.35]:
		var p := at + d.rotated(a) * cos(a)
		var c := cell(p)
		if _stone[c] and not (stuck and _stone[cell(at)]) or _lit[c] and not stuck: continue
		at = p; v = v.rotated(a) * (1.0 if a == 0 else .97)
		_walked += d.length()
		if _walked > 38: _walked = 0; noise.emit(&"step")
		return
	v = Vector2.ZERO

## Une direction vers l'ombre la plus proche.
func _flee() -> Vector2:
	for r: float in [30, 60, 100, 150, 210, 280]:
		var best := Vector2.ZERO
		var bd := -2.0
		for i in 20:
			var d := Vector2.from_angle(i * TAU / 20)
			var p := at + d * r
			if not dark(p) or watched(p) or not _clear(at, p): continue
			var k := d.dot((at - eye).normalized())
			if k > bd: bd = k; best = d
		if best: return best
	return (at - eye).normalized()

func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 8)
	for i in range(1, n + 1): if not dark(a.lerp(b, float(i) / n)): return false
	return true

# ---------- appel ----------

## Le joueur l'appelle ici. Elle va au plus près, par l'ombre.
func call_to(p: Vector2, quiet := false) -> void:
	target = p.clamp(Vector2(20, 20), size - Vector2(20, 20))
	_plan()
	if not quiet: noise.emit(&"call")

func _plan() -> void:
	_path.clear(); _step_at = 0
	var a := _near(at)
	if a.x < 0: return
	var z := zone_at(at)
	var shut := Array(zones[z].sill).filter(func(c: int) -> bool: return not _star.is_point_solid(_id(c))) if z and z == zone_at(target) else []
	for c: int in shut: _star.set_point_solid(_id(c))      # appelée dans son nœud, elle n'en sort pas pour chercher un détour
	_route(a)
	for c: int in shut: _star.set_point_solid(_id(c), false)

func _route(a: Vector2i) -> void:
	var b := _id(cell(target))
	if _star.is_point_solid(b):          # dans la lumière ou sous un composant : la case libre la plus proche de là
		var n := _near(target, 14)
		if n.x >= 0: b = n
	_path = _star.get_point_path(a, b, true)
	if _path.is_empty(): target = Vector2.INF

## La case libre la plus proche de p, à moins de reach cases ; x = -1 s'il n'y en a pas.
func _near(p: Vector2, reach := 4) -> Vector2i:
	var c := _id(cell(p))
	if not _star.is_point_solid(c): return c
	for r in range(1, reach + 1):
		var best := Vector2i(-1, -1)
		var bd := INF
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) != r or not _star.is_in_boundsv(q) or _star.is_point_solid(q): continue
				var d := p.distance_squared_to((Vector2(q) + Vector2(.5, .5)) * CELL)
				if d < bd: bd = d; best = q
		if best.x >= 0: return best
	return Vector2i(-1, -1)

func _follow() -> Vector2:
	if _path.is_empty(): return Vector2.ZERO
	while _step_at < _path.size() - 1 and at.distance_to(_path[_step_at]) < 14: _step_at += 1
	var k := _step_at
	for i in range(mini(_path.size() - 1, _step_at + 16), _step_at, -3):      # elle coupe au plus court quand la voie est libre
		if _clear(at, _path[i]): k = i; break
	if k > _step_at: _step_at = k
	var to := _path[_step_at] - at
	if _step_at == _path.size() - 1 and to.length() < 8: target = Vector2.INF; _path.clear(); return Vector2.ZERO
	return to.normalized() * minf(1, to.length() / 24 if _step_at == _path.size() - 1 else 1.0)

func path_left() -> PackedVector2Array: return _path.slice(_step_at) if target != Vector2.INF else PackedVector2Array()

func _drag(dt: float) -> void:
	var p := at
	for i in TAIL:
		tail[i] = tail[i].lerp(p, minf(1, dt * (40 if i == 0 else 15)))
		p = tail[i]
	tail[0] = at

# ---------- l'œil ----------

func _patrol(dt: float) -> void:
	if not awake: return
	if dazed > 0: dazed -= dt; return
	_sway += dt
	if seen > 0 or doubt > .3:           # un doute : il s'arrête et se tourne vers elle
		if seen > 0: gaze += clampf(angle_difference(gaze, (at - eye).angle()), -EYE_TURN * dt, EYE_TURN * dt)
		return
	var way := nodes[_to] - eye
	if way.length() < EYE_SPEED * dt * 2:
		var next := _choose()
		_from = _to; _to = next
		way = nodes[_to] - eye
	eye += way.normalized() * EYE_SPEED * dt
	var want := way.angle() + .95 * sin(_sway * .8)
	gaze += clampf(angle_difference(gaze, want), -EYE_TURN * dt, EYE_TURN * dt)

## Au carrefour : souvent la direction de MODE 4, jamais demi-tour s'il a le choix.
func _choose() -> int:
	var all: Array = roads[_to].filter(func(i: int) -> bool: return i != _from)
	if all.is_empty(): return _from
	if randf() < CLOSER:
		all.sort_custom(func(a: int, b: int) -> bool: return nodes[a].distance_to(at) < nodes[b].distance_to(at))
		return all[0]
	return all.pick_random()

## 0 à 1 : à quel point l'œil est proche. La musique s'en sert.
func threat() -> float: return 0.0 if not eye_open() else maxf(doubt, clampf(1.35 - at.distance_to(eye) / 900, 0, 1))

# ---------- ce qu'elle touche ----------

func _touch() -> void:
	var c := int(at.y / 300) * 16 + int(at.x / 300)
	for d: int in [0, -1, 1, -16, 16]: if c + d >= 0 and c + d < visited.size() and (absi(d) != 1 or (c + d) / 16 == c / 16): visited[c + d] = 1
	for i in range(1, saves.size()):
		if i != save and at.distance_to(saves[i]) < 44:
			save = i; burst = maxf(burst, .25); noise.emit(&"save")
	var z := here()
	if not awake and not z.knot: awake = true; told.emit(Texts.EYE_COMES[0], Texts.EYE_COMES[1], 6.0); noise.emit(&"spot")
	if z.piece and not pieces.has(z.piece) and at.distance_to(z.goal) < 40:
		pieces[z.piece] = true; burst = .5; noise.emit(&"item")
		var t: Array = Texts.PIECES[z.piece]
		told.emit(t[0], Texts.piece_help(pieces.size(), total()), 5.0); spoken.emit(t[0])
	if exit.grow(6).has_point(at):
		if pieces.size() == total(): guarded.emit()
		elif doubt == 0 and not _knocked: _knocked = true; told.emit(Texts.SEALED[0], Texts.SEALED[1], 3.0); noise.emit(&"locked")
	elif not exit.grow(60).has_point(at): _knocked = false

func total() -> int: return zones.filter(func(z: Zone) -> bool: return z.piece != "").size()

# ---------- le joueur ----------

func pick(p: Vector2) -> int:
	for i in range(wins.size() - 1, -1, -1): if Logic.under(wins[i], p.x, p.y): return i
	return -1

## Une fenêtre d'un nœud ne répond que si elle y est.
func reachable(i: int) -> bool: return zone_of[i] == 0 or zone_of[i] == zone_at(at)

func press(p: Vector2) -> void:
	if over: return
	var i := pick(p)
	if i < 0: call_to(p); return
	held = i; dragging = false; _refused = false
	_press = p; _origin = Vector2(wins[i].x, wins[i].y)

func move(p: Vector2, down: bool) -> void:
	if held < 0:
		hover = pick(p)
		if down and steer == Vector2.ZERO and p.distance_to(at) > 40 and (target == Vector2.INF or p.distance_to(target) > 30): call_to(p, true)      # bouton maintenu : elle suit
		return
	if _refused: return
	var d := p - _press
	var z := zones[zone_of[held]]
	if not dragging:
		if d.length() < 8: return
		if not reachable(held): _refused = true; noise.emit(&"locked"); return
		if z.knot and z.energy <= 0:
			_refused = true; noise.emit(&"empty"); shake.emit(); told.emit(Texts.EMPTY_BAR[0], Texts.EMPTY_BAR[1], 2.6)
			return
		dragging = true
		if z.knot: z.energy -= 1; z.moves += 1
		noise.emit(&"window")
		if v.length() > 30: noise.emit(&"freeze")
		target = Vector2.INF; _path.clear()
	_glide(held, _origin + d)

## Une fenêtre avance par petits pas vers le pointeur : elle bute, elle longe, mais ne traverse jamais.
func _glide(i: int, to: Vector2) -> void:
	var b := wins[i]
	while b.x != to.x or b.y != to.y:
		var px := move_toward(b.x, to.x, GLIDE)
		var py := move_toward(b.y, to.y, GLIDE)
		if legal(i, px, py): b.x = px; b.y = py
		elif px != b.x and legal(i, px, b.y): b.x = px
		elif py != b.y and legal(i, b.x, py): b.y = py
		else: return

func release() -> void:
	if held >= 0 and dragging:
		var b := wins[held]
		var was := Rect2(_origin, Vector2(b.w, b.h))
		var z := zones[zone_of[held]]
		if Vector2(b.x, b.y).distance_to(_origin) < 10:      # rendue à sa place : rien n'est payé
			b.x = _origin.x; b.y = _origin.y
			if z.knot: z.energy += 1; z.moves -= 1
			noise.emit(&"undo")
		else: noise.emit(&"drop_window")
		_relight(was, Rect2(b.x, b.y, b.w, b.h))
	elif held >= 0 and not _refused: call_to(_press)      # un simple clic sur une fenêtre : elle vient dessous
	held = -1; dragging = false; _refused = false

func refused() -> bool: return _refused and held >= 0

func legal(i: int, x: float, y: float) -> bool:
	var b := wins[i]
	var z := zones[zone_of[i]]
	var r := Rect2(x, y, b.w, b.h)
	if not (z.box if z.knot else Rect2(Vector2.ZERO, size)).grow_individual(-6, -TOP - 6, -6, -6).encloses(r): return false
	for k in wins.size(): if k != i and Logic._hit(x, y, b.w, b.h, wins[k].x, wins[k].y, wins[k].w, wins[k].h, 4): return false
	for l in lamps: if r.grow(34).has_point(l.at): return false
	for q in zones:
		if q.knot: for m: Vector2 in [q.entry, q.goal]: if r.grow(40).has_point(m): return false
		if q.knot and q != z and r.intersects(q.box): return false
	for o in props:
		var c := Vector2(o.x + o.w / 2, o.y + o.h / 2)
		if c.distance_to(c.clamp(r.position, r.end)) < o.w / 2 + 2: return false
	return not r.grow(20).intersects(exit)

## Reset : le nœud recommence, ou elle revient au dernier point d'arrêt.
func reset() -> void:
	if modal or over: begin(); noise.emit(&"hiss"); return
	var k := zone_at(at)
	if k:
		zones[k].energy = zones[k].energy_max; zones[k].moves = 0
		for i in wins.size(): if zone_of[i] == k: wins[i].x = home[i].x; wins[i].y = home[i].y
		for l in lamps: if zones[k].box.grow(l.r).has_point(l.at): _shine(l)
		_arrive(zones[k].entry)
	else: _arrive(saves[save])
	noise.emit(&"hiss")

# ---------- retour de combat ----------

## f est fini. how : &"won", &"hid" ou &"fell".
func resume(f: Fight, how: StringName) -> void:
	for p in f.panes:                    # les fenêtres restent où le combat les a laissées, si la place est bonne
		var b := wins[p.slot]
		b.x = p.box.position.x; b.y = p.box.position.y
	for i in wins.size():
		if zone_of[i] == 0 and (not f.panes.any(func(p: Fight.Pane) -> bool: return p.slot == i) or not legal(i, wins[i].x, wins[i].y)):
			wins[i].x = home[i].x; wins[i].y = home[i].y
	eye = f.lamp; gaze = f.beam; dazed = DAZED; doubt = 0; seen = 0; _warned = false
	var near := range(nodes.size())
	near.sort_custom(func(a: int, b: int) -> bool: return nodes[a].distance_to(eye) < nodes[b].distance_to(eye))
	_to = near[0]; _from = _to
	if how == &"fell":
		falls += 1; _arrive(saves[save])
		_to = near[-1]; eye = nodes[_to]; _from = _to      # il repart de loin
		return
	if how == &"hid": hides += 1
	at = f.at; v = f.v; life = 1; hot = false; target = Vector2.INF; _path.clear()
	tail = f.trail.duplicate()
	var c := _near(at, 12)
	if not dark(at) and c.x >= 0: at = (Vector2(c) + Vector2(.5, .5)) * CELL

func leave() -> void: over = true; burst = 1; noise.emit(&"swallow")

func memo() -> Dictionary: return {pieces = pieces.keys(), save = save, awake = awake}

func recall(d: Dictionary) -> void:
	for p: String in d.get("pieces", []): if Texts.PIECES.has(p): pieces[p] = true
	save = clampi(int(d.get("save", 0)), 0, saves.size() - 1); awake = d.get("awake", false)
	_arrive(saves[save])
