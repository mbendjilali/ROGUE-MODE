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
signal spotted                           # l'œil ou une patrouille l'a vue : combat
signal repaint                           # un programme arrêté ou relancé : le sol est à refaire
signal stopped(q: Program)
signal jumped                            # passée d'un dossier à l'autre
signal read(id: String)                  # elle a trouvé une trace
signal guarded                           # elle passe la porte : le colisée
signal ended                             # elle est sortie

const CELL := Logic.CELL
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
const EYE_REACH := 700.0
const EYE_CONE := .62                    # demi-angle, en radians
const EYE_AURA := 90.0
const EYE_SPEED := 150.0
const EYE_HURRY := 1.9                   # un bruit : il y va plus vite
const EYE_TURN := 1.6
const DOUBT := .60                       # vue pendant ce temps, l'alerte est donnée
const MERCY := 3.5
const DOUBT_BACK := .45                  # le doute retombe de tant par seconde
const DAZED := 6.0                       # après un combat, l'œil reste fermé
const CLOSER := .72                      # au carrefour, chance qu'il prenne la direction de MODE 4
# les patrouilles : des Sentinelles, chacune avec sa petite lumière. Leur alerte réveille ROGUE.
const WATCH_REACH := 350.0
const WATCH_CONE := .52
const WATCH_AURA := 60.0
const WATCH_SPEED := 105.0
const WATCH_TURN := 2.4
const WATCH_PAUSE := 1.7                 # au bout de chaque ligne, elle regarde autour d'elle
const AWAY := 70.0                       # battue, une autre prend sa place après ce temps
const STUCK := 7.0                       # une fenêtre posée sur elle l'aveugle et la retient
# ce qu'on trouve
const HOLD := .9                         # bouton maintenu sur un programme : il s'arrête
const FUSE := 6.0                        # un fusible éteint sa lampe pendant ce temps
const PROCESS := 10.0                    # ce qu'elle prend à un programme arrêté : autant de vie en plus au combat
const POST := Vector2(4130, 560)         # l'adresse complète, l'œil va l'attendre ici, fermé

class Lamp:
	var at: Vector2
	var r: float
	var off := 0.0                       # éteinte par son fusible : temps restant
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

class Patrol:
	var way := PackedVector2Array()
	var loop := false
	var at := Vector2.ZERO
	var dir := 0.0
	var i := 1                           # point suivant
	var on := 1                          # sens de la marche
	var pause := 0.0
	var doubt := 0.0
	var seen := 0.0
	var asleep := 0.0                    # œil fermé
	var away := 0.0                      # battue : temps avant la suivante
	var stuck := 0.0                     # retenue sous une fenêtre depuis…
	var freed := 0.0                     # …puis elle s'en dégage
	var heed := 0.0                      # elle a entendu quelque chose
	var heed_at := Vector2.ZERO
	var carry := ""                      # la trace qu'elle a mise en quarantaine

class Program:                           # un arbre qui a un nom. Le joueur peut l'arrêter.
	var win: Logic.Win
	var name := ""
	var at := Vector2.ZERO
	var r := 0.0
	var dead := false
	var since := 99.0                    # depuis qu'il est arrêté

class Trace:
	var id := ""
	var at := Vector2.ZERO

class Fuse:
	var at := Vector2.ZERO
	var lamp: Lamp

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
var patrols: Array[Patrol] = []
var programs: Array[Program] = []
var traces: Array[Trace] = []            # celles qui restent à prendre
var found := {}                          # …et celles qu'elle a
var links: Array[Vector2] = []           # dossiers reliés, deux par deux
var fuses: Array[Fuse] = []
var rooms: Array = []                    # pièces fermées : [rectangle, programme qui en tient l'entrée]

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
var busy := false                        # un combat a commencé
var caller: Patrol = null                # la patrouille qui a donné l'alerte ; null : l'œil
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
var _port := Vector2.INF                 # dossier d'où elle vient de sortir
var _seen_from := Vector2.ZERO

# l'œil
var eye := Vector2.ZERO
var gaze := 0.0
var dazed := 0.0
var awake := false                       # il n'arrive qu'une fois le premier nœud quitté
var _to := 0
var _from := 0
var _sway := 0.0
var posted := false                      # il l'attend à la sortie, fermé
var _orders: Array[int] = []             # un bruit : les carrefours jusque-là
var _linger := 0.0
var _heard := Vector2.ZERO

# objet tenu
var held := -1
var dragging := false
var hover := -1
var grip: Program = null                 # programme sur lequel on tient le bouton
var grip_t := 0.0
var _fresh := 0.0                        # elle sort d'un combat : tenir le bouton était un coup chargé, il n'arrête pas un programme
var hover_program: Program = null
var _refused := false
var _press := Vector2.ZERO
var _origin := Vector2.ZERO

var over := false                        # sortie
var modal := false
var swarm: Swarm                         # les petits programmes au travail ; seulement dans la forêt
var mercy := 0.0                         # le tout premier regard hésite ce temps-là : elle apprend ce que veut dire « ils se figent »
var burst := 0.0
var time := 0.0
var fights := 0
var hides := 0
var falls := 0
var duels := 0                           # entrées dans le colisée
var clicks := 0.0                        # secondes passées à marcher, appelée d'un clic
var keys := 0.0                          # …et au clavier
var visited := PackedByteArray()         # brouillard de la carte, 16 x 9
var _stone := PackedByteArray()          # composants, câbles et bords
var _lit := PackedByteArray()            # combien de lampes fixes éclairent chaque case
var _star := AStarGrid2D.new()
var _things := {}                        # threads.json, pour tout remettre en place

func _init(map := "res://threads.json") -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(map))
	size = _v(d.size)
	nx = int(size.x) / CELL; ny = int(size.y) / CELL
	for w: Dictionary in d.walls:
		var line := PackedVector2Array()
		for p: Array in w.p: line.append(_v(p))
		harness.append({r = float(w.r), p = line})
		for i in line.size() - 1: walls.append(PackedFloat64Array([line[i].x, line[i].y, line[i + 1].x, line[i + 1].y, w.r]))
	for p: Dictionary in d.props:
		var b := Logic.Win.new()
		b.kind = p.kind; b.round = true; b.t = .9
		b.x = p.x - p.r; b.y = p.y - p.r; b.w = p.r * 2; b.h = p.r * 2
		props.append(b)
		if not p.has("name"): continue
		var q := Program.new()
		q.win = b; q.name = p.name; q.at = Vector2(p.x, p.y); q.r = p.r
		programs.append(q)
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
	for l: Dictionary in d.links: links.append(_v(l.a)); links.append(_v(l.b))
	for b: Dictionary in d.breakers:
		var f := Fuse.new()
		f.at = _v(b.at); f.lamp = lamps[int(b.lamp)]
		fuses.append(f)
	for r: Dictionary in d.rooms: rooms.append([Rect2(r.box[0], r.box[1], r.box[2], r.box[3]), r.by])
	_things = d
	for k: Dictionary in d.patrols:
		var q := Patrol.new()
		for p: Array in k.p: q.way.append(_v(p))
		q.loop = k.has("loop")
		patrols.append(q)
	for p: Array in d.eye.nodes: nodes.append(_v(p))
	for i in nodes.size(): roads.append([])
	for r: Array in d.eye.roads: roads[int(r[0])].append(int(r[1])); roads[int(r[1])].append(int(r[0]))
	visited.resize(16 * 9)
	_build()
	begin()
	if d.has("lanes"): swarm = Swarm.new(self, d)

static func _v(a: Array) -> Vector2: return Vector2(a[0], a[1])

func _add_win(d: Dictionary, zone: int) -> void:
	var b := Logic.Win.new()
	b.kind = d.file; b.x = d.x; b.y = d.y; b.w = d.w; b.h = d.h; b.t = .5      # kind : une ligne de Texts.FILES
	wins.append(b); zone_of.append(zone); home.append(Vector2(d.x, d.y))

## Le jeu commence, ou recommence.
func begin() -> void:
	pieces.clear(); found.clear(); _lay_out(); save = 0; time = 0; fights = 0; hides = 0; falls = 0; duels = 0; clicks = 0; keys = 0
	over = false; modal = false; gone = 0; awake = false; mercy = 0; visited.fill(0)
	for z in zones: z.energy = z.energy_max; z.moves = 0
	for i in wins.size(): wins[i].x = home[i].x; wins[i].y = home[i].y
	for l in lamps: l.off = 0; _shine(l)
	if nodes: _from = 0; _to = roads[0][0]; eye = nodes[0]
	dazed = 0; posted = false; _orders.clear(); _linger = 0
	_arrive(saves[0])

## Programmes relancés, traces et patrouilles à leur place.
func _lay_out() -> void:
	var again := false
	for q in programs:
		if q.dead: q.dead = false; props.append(q.win); _retouch(q); again = true
		q.since = 99
	if again: repaint.emit()
	traces.clear()
	for t: Dictionary in _things.traces: _lay(t.id, _v(t.at))
	for i in patrols.size():
		var q := patrols[i]
		q.at = q.way[0]; q.i = 1; q.on = 1; q.dir = q.way[0].angle_to_point(q.way[1]); q.carry = _things.patrols[i].get("carry", "")
		q.pause = 0; q.doubt = 0; q.asleep = 0; q.away = 0; q.stuck = 0; q.freed = 0; q.heed = 0

func _lay(id: String, p: Vector2) -> void:
	var t := Trace.new()
	t.id = id; t.at = p
	traces.append(t)

func _arrive(p: Vector2) -> void:
	busy = false; at = p; v = Vector2.ZERO; life = 1; born = 0; wait = .5; hot = false; doubt = 0; seen = 0; burst = 1
	target = Vector2.INF; _path.clear(); holding = false; held = -1; dragging = false; grip = null; _port = Vector2.INF
	for q in patrols: q.doubt = 0; if q.at.distance_to(p) < 520: q.asleep = maxf(q.asleep, 3)      # elle ne réapparaît pas sous un regard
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

## Un programme vient de s'arrêter, ou de repartir : les cases sous lui changent.
func _retouch(q: Program) -> void:
	var near := walls.filter(func(a: PackedFloat64Array) -> bool: return _to_line(q.at, a) < q.r + a[4] + 40)
	var r := q.r + TRUNK + BODY
	for j in range(int((q.at.y - r) / CELL), int((q.at.y + r) / CELL) + 1):
		for i in range(int((q.at.x - r) / CELL), int((q.at.x + r) / CELL) + 1):
			var p := Vector2(i + .5, j + .5) * CELL
			var c := j * nx + i
			_stone[c] = 1 if not q.dead and p.distance_squared_to(q.at) < r * r or near.any(func(a: PackedFloat64Array) -> bool: return _to_line(p, a) < a[4] + BODY) else 0
			_star.set_point_solid(Vector2i(i, j), _stone[c] == 1 or _lit[c] > 0)
	for l in lamps: if l.at.distance_to(q.at) < l.r + q.r + Logic.INSET: _shine(l)

## Une pièce encore fermée ?
func shut(p: Vector2) -> bool:
	for r: Array in rooms:
		if r[0].has_point(p) and (r[1] == "" or programs.any(func(q: Program) -> bool: return q.name == r[1] and not q.dead)): return true
	return false

@warning_ignore("integer_division")
func _id(c: int) -> Vector2i: return Vector2i(c % nx, c / nx)
func cell(p: Vector2) -> int: return clampi(int(p.y / CELL), 0, ny - 1) * nx + clampi(int(p.x / CELL), 0, nx - 1)
func dark(p: Vector2) -> bool: var c := cell(p); return not _stone[c] and not _lit[c]

## Refait ce qu'une lampe fixe éclaire. Ligne par ligne, l'ombre d'un objet est un seul intervalle : voir Logic.shadow_row.
func _shine(l: Lamp) -> void:
	for c in l.cells: _lit[c] -= 1; if not _lit[c] and not _stone[c]: _star.set_point_solid(_id(c), false)
	l.cells.clear()
	if l.off > 0: return
	var lx := l.at.x
	var ly := l.at.y
	var near: Array[Logic.Win] = []
	for all: Array[Logic.Win] in [wins, props]:
		for b in all:
			if l.at.distance_to(l.at.clamp(Vector2(b.x, b.y), Vector2(b.x + b.w, b.y + b.h))) <= l.r: near.append(b)
	var r := l.r + Logic.INSET
	for j in range(maxi(0, floori((ly - r) / CELL)), mini(ny, ceili((ly + r) / CELL))):
		var half := r * r - (j * CELL + 5.0 - ly) ** 2
		if half <= 0: continue
		half = sqrt(half)
		var i0 := maxi(ceili((lx - half - 5) / CELL), 0)
		var i1 := mini(floori((lx + half - 5) / CELL), nx - 1)
		var hidden: Array[Vector2i] = []
		for b in near: hidden.append(Logic.shadow_row(b, lx, ly, j, FAR, i0, i1))
		for i in range(i0, i1 + 1):
			var safe := false
			for h in hidden: if i >= h.x and i <= h.y: safe = true; break
			if safe: continue
			var c := j * nx + i
			l.cells.append(c)
			if not _lit[c] and not _stone[c]: _star.set_point_solid(_id(c))
			_lit[c] += 1

## Une fenêtre a bougé de a à b : seules les lampes qui la touchent sont à refaire.
func _relight(a: Rect2, b: Rect2) -> void:
	for l in lamps:
		for r: Rect2 in [a, b]:
			if l.at.distance_to(l.at.clamp(r.position, r.end)) < l.r + Logic.INSET: _shine(l); break

func zone_at(p: Vector2) -> int:
	for i in range(1, zones.size()): if zones[i].box.has_point(p): return i
	return 0

## Ce que montre une fenêtre : une ligne de Texts.FILES.
func file(i: int) -> Array: return Texts.FILES[wins[i].kind]
## Ce qui a changé dans les fenêtres : elles sont repeintes quand cette valeur change.
func news() -> int: return 0
## Quelque chose à cliquer sous la souris ?
func pointing(_p: Vector2) -> bool: return hover_program != null

func here() -> Zone: return zones[zone_at(at)]

# ---------- lumière, point par point ----------

func shadowed(from: Vector2, p: Vector2, reach: float, inset := 0.0) -> bool:
	for all: Array[Logic.Win] in [wins, props]:
		for b in all:
			if absf(b.x + b.w / 2 - from.x) > reach + b.w or absf(b.y + b.h / 2 - from.y) > reach + b.h: continue
			if over_it(b, from): continue
			if Logic.box_shade(b, from.x, from.y, p.x, p.y, inset, FAR): return true
	return false

## L'œil flotte : au-dessus d'un objet, il l'éclaire sans en être gêné.
static func over_it(b: Logic.Win, p: Vector2) -> bool:
	var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
	return p.distance_to(c) < b.w / 2 + 20 if b.round else Rect2(b.x, b.y, b.w, b.h).grow(20).has_point(p)

## Une case où elle a le droit de marcher ne brûle jamais, même quand elle en longe le bord.
func burnt(p: Vector2) -> bool: return _lit[cell(p)] > 0 and in_light(p)

## La lumière des lampes fixes, telle que world.gdshader la dessine : elle passe un peu sous le bord des fenêtres (INSET).
func in_light(p: Vector2) -> bool: return lamps.any(func(l: Lamp) -> bool: return l.off <= 0 and p.distance_to(l.at) < l.r and not shadowed(l.at, p, l.r, Logic.INSET))

func eye_open() -> bool: return awake and dazed <= 0 and not posted

## Leur regard s'arrête aux clôtures : dans un puzzle ou dans une cache, seules les lampes fixes la menacent.
func hushed(p: Vector2) -> bool: return zone_at(p) > 0 or rooms and rooms[0][0].has_point(p)      # la première pièce est la cache

func _sees(from: Vector2, dir: float, reach: float, cone: float, aura: float, p: Vector2) -> bool:
	var d := p.distance_to(from)
	if d > reach or d > aura and absf(angle_difference(dir, (p - from).angle())) > cone or hushed(p): return false
	return not shadowed(from, p, reach)

func eye_sees(p: Vector2) -> bool: return eye_open() and _sees(eye, gaze, EYE_REACH, EYE_CONE, EYE_AURA, p)
func looking(q: Patrol) -> bool: return awake and q.away <= 0 and q.asleep <= 0 and q.stuck <= 0
func patrol_sees(p: Vector2, q: Patrol) -> bool: return looking(q) and _sees(q.at, q.dir, WATCH_REACH, WATCH_CONE, WATCH_AURA, p)

## Ce point est-il éclairé par l'œil ou par une patrouille ?
func watched(p: Vector2) -> bool:
	if eye_sees(p): return true
	for q in patrols: if patrol_sees(p, q): return true
	return false

## Le doute le plus fort.
func worry() -> float:
	var k := doubt
	for q in patrols: k = maxf(k, q.doubt)
	return k

# ---------- déroulé ----------

func frame(dt: float) -> void:
	time += dt
	var n := maxi(1, ceili(dt / .017))
	for i in n: if not busy: _tick(dt / n)

func _tick(dt: float) -> void:
	burst = maxf(0, burst - dt * 2.2)
	if over:
		gone = minf(1, gone + dt * 1.4); at = at.lerp(exit.get_center(), minf(1, dt * 6)); _drag(dt)
		if gone >= 1 and not modal: modal = true; ended.emit()
		return
	_patrol(dt)
	for q in patrols: _walk(q, dt)
	_fade(dt)
	if wait > 0: wait -= dt; born = minf(1, born + dt * 2); _drag(dt); return
	born = minf(1, born + dt * 2)
	_look(dt)
	_move(dt)
	_drag(dt)
	_touch()

## Est-elle vue ? Est-elle brûlée ?
func _look(dt: float) -> void:
	seen = _part(eye, EYE_REACH, eye_sees)
	_seen_from = eye
	doubt = _wonder(doubt, seen, dt)
	if doubt >= 1: _alarm(null); return
	for q in patrols:
		q.seen = _part(q.at, WATCH_REACH, patrol_sees.bind(q)) if looking(q) else 0.0
		q.doubt = _wonder(q.doubt, q.seen, dt)
		if q.seen > seen: seen = q.seen; _seen_from = q.at
		if q.doubt >= 1: _alarm(q); return
	var k := worry()
	if mercy > 0 and (k > 0 or swarm and swarm.hush > 5): mercy -= dt
	if not _warned and k > .12: _warned = true; noise.emit(&"spot")
	if k == 0: _warned = false
	if burnt(at):
		life -= dt / BURN
		if not hot: hot = true; noise.emit(&"burn")
		if life <= 0: _melt()
	else: hot = false; life = minf(1, life + dt * .7)

## Part de son corps que voit quelqu'un placé en from.
func _part(from: Vector2, reach: float, sees: Callable) -> float:
	if at.distance_to(from) > reach + 20: return 0.0
	var side := (at - from).normalized().orthogonal() * 13
	return (float(sees.call(at)) + float(sees.call(at + side)) + float(sees.call(at - side))) / 3

static func _wonder(k: float, part: float, dt: float) -> float: return minf(1, k + dt * part / DOUBT) if part > 0 else maxf(0, k - dt * DOUBT_BACK)

func _alarm(who: Patrol) -> void:
	if mercy > 0: doubt = minf(doubt, .7); for q in patrols: q.doubt = minf(q.doubt, .7)
	if mercy > 0: return
	caller = who; busy = true; held = -1; dragging = false; grip = null
	spotted.emit()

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
			var k := d.dot((at - _seen_from).normalized())
			if k > bd: bd = k; best = d
		if best: return best
	return (at - _seen_from).normalized()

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
	if pieces.size() == total() and not posted and at.distance_to(eye) > 1100 and at.distance_to(POST) > 1000:
		posted = true; eye = POST; gaze = PI; doubt = 0; _orders.clear()
		told.emit(Texts.WAITING[0], Texts.WAITING[1], 5.0)
	if posted: return
	if dazed > 0: dazed -= dt; return
	_sway += dt
	if seen > 0 or doubt > .3:           # un doute : il s'arrête et se tourne vers elle
		if seen > 0: gaze += clampf(angle_difference(gaze, (at - eye).angle()), -EYE_TURN * dt, EYE_TURN * dt)
		return
	if _linger > 0:                      # il est venu voir d'où venait le bruit
		_linger -= dt
		gaze += clampf(angle_difference(gaze, (_heard - eye).angle() + .8 * sin(_sway * 1.7)), -EYE_TURN * 1.4 * dt, EYE_TURN * 1.4 * dt)
		return
	var speed := EYE_SPEED * (EYE_HURRY if _orders else 1.0)
	var way := nodes[_to] - eye
	if way.length() < speed * dt * 2:
		var had := not _orders.is_empty()
		if had and _orders[0] == _to: _orders.pop_front()
		if had and _orders.is_empty(): _linger = 3.5; return
		var next: int = _orders[0] if _orders else _choose()
		_from = _to; _to = next
		way = nodes[_to] - eye
	eye += way.normalized() * speed * dt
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

## Un bruit : l'œil vient voir, les patrouilles proches se tournent.
func lure(p: Vector2) -> void:
	if not awake or posted: return
	_heard = p; _linger = 0
	var goal := 0
	for i in nodes.size(): if nodes[i].distance_to(p) < nodes[goal].distance_to(p): goal = i
	var came := {_to: -1}
	var todo: Array[int] = [_to]
	while todo:
		var n: int = todo.pop_front()
		for k: int in roads[n]: if not came.has(k): came[k] = n; todo.append(k)
	_orders.clear()
	var n := goal
	while n != -1: _orders.push_front(n); n = came.get(n, -1)
	for q in patrols: if q.at.distance_to(p) < 800: q.heed = 3; q.heed_at = p

## Une patrouille va et vient. Une fenêtre posée sur elle l'aveugle un moment.
func _walk(q: Patrol, dt: float) -> void:
	if not awake: return
	if q.away > 0:
		q.away -= dt
		if q.away <= 0: _send_back(q)
		return
	q.freed -= dt
	var under := wins.any(func(b: Logic.Win) -> bool: return Logic.under(b, q.at.x, q.at.y))
	if under and q.freed <= 0:
		if q.stuck <= 0: noise.emit(&"locked")
		q.stuck += dt
		if q.stuck < STUCK: return
		q.freed = 5
	if not under: q.stuck = 0
	if q.asleep > 0: q.asleep -= dt; return
	var turn := WATCH_TURN * dt
	if q.seen > 0 or q.doubt > .3:
		if q.seen > 0: q.dir += clampf(angle_difference(q.dir, (at - q.at).angle()), -turn, turn)
		return
	if q.heed > 0:
		q.heed -= dt; q.dir += clampf(angle_difference(q.dir, (q.heed_at - q.at).angle()), -turn, turn)
		return
	var way := q.way[q.i] - q.at
	if q.pause > 0:
		q.pause -= dt
		var look := way.angle() + 1.25 * sin((WATCH_PAUSE - q.pause) / WATCH_PAUSE * TAU)
		q.dir += clampf(angle_difference(q.dir, look), -turn, turn)
		return
	if way.length() < WATCH_SPEED * dt * 2:
		if q.loop: q.i = (q.i + 1) % q.way.size()
		else:
			if q.i + q.on < 0 or q.i + q.on >= q.way.size(): q.on = -q.on
			q.i += q.on
		q.pause = WATCH_PAUSE
		return
	q.at += way.normalized() * WATCH_SPEED * dt
	q.dir += clampf(angle_difference(q.dir, way.angle() + .35 * sin(time * 1.3)), -turn, turn)

## La suivante arrive au bout du chemin le plus éloigné d'elle.
func _send_back(q: Patrol) -> void:
	var best := 0
	for i in q.way.size(): if q.way[i].distance_to(at) > q.way[best].distance_to(at): best = i
	q.at = q.way[best]; q.away = 0; q.asleep = .8; q.doubt = 0; q.stuck = 0; q.pause = 0
	q.i = (best + 1) % q.way.size() if q.loop or best < q.way.size() - 1 else best - 1
	q.on = 1 if q.i > best else -1

## La musique d'ici, dans l'ordre de sound.MOODS : la forêt, et la nuit dans un puzzle.
func mood() -> int: return 1 if here().knot else 2

## 0 à 1 : à quel point le danger est proche. La musique s'en sert.
func threat() -> float:
	var k := worry()
	if eye_open(): k = maxf(k, clampf(1.35 - at.distance_to(eye) / 900, 0, 1))
	elif posted: k = clampf(1.35 - at.distance_to(eye) / 800, 0, .8)
	for q in patrols: if looking(q): k = maxf(k, clampf(1.2 - at.distance_to(q.at) / 420, 0, .6))
	return k

# ---------- ce qu'on trouve ----------

func program_at(p: Vector2) -> Program:
	for q in programs: if not q.dead and p.distance_to(q.at) < q.r: return q
	return null

## Le joueur arrête un programme : le passage s'ouvre, l'ombre disparaît, et ROGUE l'a entendu.
func stop(q: Program, quiet := false) -> void:
	q.dead = true; q.since = 99.0 if quiet else 0.0
	props.erase(q.win); _retouch(q)
	if quiet: return
	noise.emit(&"stop"); stopped.emit(q); repaint.emit(); lure(q.at)
	told.emit(Texts.TAKEN_TIP[0], Texts.TAKEN_TIP[1], 4.5)
	if target != Vector2.INF: _plan()

func _fade(dt: float) -> void:
	for q in programs: if q.dead: q.since += dt
	_fresh -= dt
	if grip:
		grip_t += dt
		if grip_t >= HOLD: var q := grip; grip = null; stop(q)
	for f in fuses:
		if f.lamp.off <= 0: continue
		var was := f.lamp.off
		f.lamp.off -= dt
		if f.lamp.off <= 0: f.lamp.off = 0; _shine(f.lamp); noise.emit(&"day")
		elif int(was * (2 if was < 3 else 1)) != int(f.lamp.off * (2 if was < 3 else 1)): noise.emit(&"tick")

func _reach_out() -> void:
	for t: Trace in traces.duplicate():
		if at.distance_to(t.at) < 34:
			traces.erase(t); found[t.id] = true; burst = .4
			noise.emit(&"secret"); read.emit(t.id)
	for f in fuses:
		if f.lamp.off <= 0 and at.distance_to(f.at) < 30:
			f.lamp.off = FUSE; _shine(f.lamp); noise.emit(&"night")
			if target != Vector2.INF: _plan()
	if _port != Vector2.INF and at.distance_to(_port) > 64: _port = Vector2.INF
	for i in links.size():
		if _port != Vector2.INF or at.distance_to(links[i]) > 24: continue
		_port = links[i ^ 1]; at = _port; v = Vector2.ZERO; tail.fill(at); target = Vector2.INF; _path.clear()
		doubt = 0; wait = .12; burst = .7
		noise.emit(&"passage"); jumped.emit()

## Le monde dont on raconte le voyage à la fin : celui-ci, ou la forêt, vue du colisée.
func trip() -> World: return self

## Le « glitched process » accumulé : les ressources des programmes arrêtés.
func process() -> float: return PROCESS * programs.filter(func(q: Program) -> bool: return q.dead).size()

func trace_count() -> int: return _things.traces.size() + _things.patrols.filter(func(k: Dictionary) -> bool: return k.has("carry")).size()

# ---------- ce qu'elle touche ----------

func _touch() -> void:
	var c := int(at.y / 300) * 16 + int(at.x / 300)
	for d: int in [0, -1, 1, -16, 16]: if c + d >= 0 and c + d < visited.size() and (absi(d) != 1 or (c + d) / 16 == c / 16): visited[c + d] = 1
	for i in range(1, saves.size()):
		if i != save and at.distance_to(saves[i]) < 44:
			save = i; burst = maxf(burst, .25); noise.emit(&"save")
	_reach_out()
	var z := here()
	if not awake and not z.knot: awake = true; mercy = MERCY; told.emit(Texts.EYE_COMES[0], Texts.EYE_COMES[1], 6.0); noise.emit(&"spot")
	if z.piece and not pieces.has(z.piece) and at.distance_to(z.goal) < 40:
		pieces[z.piece] = true; burst = .5; noise.emit(&"item")
		var t: Array = Texts.PIECES[z.piece]
		told.emit(t[0], Texts.piece_help(pieces.size(), total()), 5.0); spoken.emit(t[0])
	if exit.grow(6).has_point(at):
		if pieces.size() == total(): busy = true; guarded.emit()
		elif worry() == 0 and not _knocked: _knocked = true; told.emit(Texts.SEALED[0], Texts.SEALED[1], 3.0); noise.emit(&"locked")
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
	if i < 0:
		grip = program_at(p) if _fresh <= 0 else null; grip_t = 0; _press = p
		if grip == null: call_to(p)
		return
	held = i; dragging = false; _refused = false
	_press = p; _origin = Vector2(wins[i].x, wins[i].y)

func move(p: Vector2, down: bool) -> void:
	if held < 0:
		hover = pick(p)
		hover_program = program_at(p) if hover < 0 else null
		if grip and hover_program != grip: grip = null
		if grip: return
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
	if grip and grip_t < .3: call_to(_press)      # un simple clic : elle s'en approche
	grip = null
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

## Une lampe arrête les fenêtres, même éteinte.
func _firm(_l: Lamp) -> bool: return true

func legal(i: int, x: float, y: float) -> bool:
	var b := wins[i]
	var z := zones[zone_of[i]]
	var r := Rect2(x, y, b.w, b.h)
	if not (z.box if z.knot else Rect2(Vector2.ZERO, size)).grow_individual(-6, -TOP - 6, -6, -6).encloses(r): return false
	for k in wins.size(): if k != i and Logic.hit(x, y, b.w, b.h, wins[k].x, wins[k].y, wins[k].w, wins[k].h, 4): return false
	for l in lamps: if _firm(l) and r.grow(34).has_point(l.at): return false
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
	for q in patrols:
		q.doubt = 0; q.seen = 0
		if q in f.joined and how == &"won":
			q.away = AWAY
			if q.carry: _lay(q.carry, _free(f.dropped)); q.carry = ""
		elif q.at.distance_to(f.at) < 700: q.asleep = DAZED
	caller = null; busy = false; _fresh = 1.2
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
		_to = near[-1]; eye = POST if posted else nodes[_to]; _from = _to      # il repart de loin
		return
	if how == &"hid": hides += 1
	_orders.clear(); _linger = 0
	at = f.at; v = f.v; life = 1; hot = false; target = Vector2.INF; _path.clear()
	tail = f.trail.duplicate()
	at = _free(at)

func _free(p: Vector2) -> Vector2:
	var c := _near(p, 30)
	return p if dark(p) or c.x < 0 else (Vector2(c) + Vector2(.5, .5)) * CELL

## Partie par un menu au milieu d'un combat : on la retrouve là où elle était, ou devant la porte.
func rest() -> void:
	_arrive(_free(Vector2(exit.position.x - 130, exit.get_center().y) if exit.grow(40).has_point(at) else at)); dazed = maxf(dazed, 4)

func leave() -> void: over = true; burst = 1; noise.emit(&"swallow")

func memo() -> Dictionary:
	return {pieces = pieces.keys(), save = save, awake = awake, traces = found.keys(), stopped = programs.filter(func(q: Program) -> bool: return q.dead).map(func(q: Program) -> String: return q.name),
		fog = Marshalls.raw_to_base64(visited)}

func recall(d: Dictionary) -> void:
	for p: String in d.get("pieces", []): if Texts.PIECES.has(p): pieces[p] = true
	for id: String in d.get("traces", []):
		if not Texts.TRACES.has(id): continue
		found[id] = true
		traces = traces.filter(func(t: Trace) -> bool: return t.id != id)
		for q in patrols: if q.carry == id: q.carry = ""
	for q in programs: if q.name in d.get("stopped", []) and not q.dead: stop(q, true)
	var fog := Marshalls.base64_to_raw(d.get("fog", ""))
	if fog.size() == visited.size(): visited = fog
	save = clampi(int(d.get("save", 0)), 0, saves.size() - 1); awake = d.get("awake", false)
	_arrive(saves[save])
