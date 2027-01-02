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
signal slashed(p: Vector2)                # elle tranche, hors d'un combat
signal uttered(line: String)             # elle dit ceci
signal met                               # la première Sentinelle

const CELL := Logic.CELL
const FAR := 50.0                        # les ombres vont jusqu'au bout de la lumière
const BODY := 12.0
const TRUNK := -8.0                      # on entre un peu sous le bord d'un composant, comme en combat
const SCREEN := Vector2(1600, 900)
const STEP := 110.0                      # d'un étage à l'autre
const CANOPY := 400.0                    # hauteur de la cime, la même partout
const BALCONY := 5                       # celui des feuillages d'où l'on voit l'arène
const THREAD := 32.0                     # demi-largeur d'un câble où l'on marche
const BULB := 80.0                       # hauteur d'une ampoule, ou du regard d'une patrouille, au-dessus de son sol
const KERB := 4.0
const TOP := 36.0
const SPEED := 300.0
const BURN := 1.15                       # une lampe fixe la dissout en ce temps
const GLIDE := 4.0
const TAIL := 7
# l'œil de ROGUE
const EYE_REACH := 700.0
const EYE_CONE := .62                    # demi-angle, en radians
const EYE_AURA := 90.0
const LEDGE := -230.0                    # hauteur de la corniche, sous les ponts
const NARROW := 38.0                     # sa demi-largeur
const WELD := .55                        # la lampe d'un soudeur la dissout en ce temps
const CAREFUL := .6                      # son allure sur la corniche : un peu plus que l'ombre
const TIGHTROPE := .7                    # son allure sur un câble
const EYE_SPEED := 150.0
const AFAR := Vector2(480, -215)         # à l'éveil, il s'ouvre là, vu d'elle : au loin, entre les arbres, à l'écran
const EYE_HURRY := 1.9                   # un bruit : il y va plus vite
const EYE_TURN := 1.6
const DOUBT := .60                       # vue pendant ce temps, l'alerte est donnée
const MERCY := 3.5
const DOUBT_BACK := .45                  # le doute retombe de tant par seconde
const DAZED := 6.0                       # après un combat, l'œil reste fermé
const QUIET := 150.0         # autour d'un point d'arrêt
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
const PLOT := 300.0                      # une case du brouillard de la carte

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

	var high := false                    # à la cime, ou sur la corniche
	var low := false                     # sur la corniche

class Rope:                              # d'en bas à la cime, et retour
	var at := Vector2.ZERO
	var up := false                      # roulée : elle ne se déroule que d'en haut
	var barred := false                  # …et elle l'est au début
	var to := Vector2.INF                # une échelle, d'un pont à la corniche : où elle arrive

## Un soudeur, sous les ponts : une lampe fixe, et une fenêtre qui glisse devant. Son ombre va et vient sur la corniche.
class Weld:
	const PACE := 110.0
	const REST := 1.4
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var lamp := Vector2.ZERO
	var halt := false                    # elle s'arrête aussi à mi-chemin
	var half := 85.0                     # demi-largeur de l'ombre
	## Où est le milieu de l'ombre, depuis a.
	func shade(t: float) -> float:
		var way := a.distance_to(b) - 80; var go := way / PACE; var stop := 1.2 if halt else 0.0
		var k := fmod(t, 2 * (go + stop + REST)); if k > go + stop + REST: k = 2 * (go + stop + REST) - k - REST      # le retour, à l'envers
		k = clampf(k, 0, go + stop)
		return 40 + PACE * (k if k < go / 2 else maxf(go / 2, k - stop))
	func lit(p: Vector2, t: float) -> bool:
		var s := (p - a).dot(a.direction_to(b))
		return s > 0 and s < a.distance_to(b) and absf(s - shade(t)) > half - 6 and absf((p - a).cross(a.direction_to(b))) < 90

class Fuse:
	var at := Vector2.ZERO
	var lamp: Lamp

var size := Vector2(4800, 2700)
var nx := 480
var ny := 270
var walls: Array[PackedFloat64Array] = []      # faisceaux de câbles : x1, y1, x2, y2, demi-largeur
var mouths: Array[PackedFloat64Array] = []     # entrées des nœuds, fermées pendant un combat
var tiers: Array = []                    # les étages : [polygone, hauteur]
var edges: Array[PackedVector2Array] = []      # leurs bords
var ramps: Array = []                    # les escaliers : [rectangle, hauteur du pied], montés vers le haut de l'écran
var stairs: Array = []                   # ce qui arrête la lumière : [a, b, hauteur du haut en a, en b]
var _sheltered := {}                     # lampe -> cases que les marches lui cachent. Rien n'y bouge : calculé une fois
var harness: Array = []                  # les mêmes, en lignes brisées, pour le dessin
var trails: Array[PackedVector2Array] = []      # les sentiers, pour le dessin
var holes: Array[PackedVector2Array] = []      # le bord de la Chute
var ring := Vector3.ZERO                 # le colisée vu du dehors : x, y, rayon
var bridges: Array = []                  # [rectangle, hauteur]
var woods: Array[Vector3] = []           # la forêt épaisse, tout autour : x, y, rayon du pied. Personne n'y va
var init := Vector2.INF                  # INIT, dressé dans le trou
var post := Vector2.INF                  # l'adresse complète, l'œil va l'attendre ici, fermé
var shores: Array[PackedFloat64Array] = []     # le bord de ce où l'on marche, en lignes : pour les combats
var quiet: Array[Rect2] = []             # leur regard n'y entre pas : nœuds, cache
var havens: Array[Vector2] = []          # ni dans ces cercles : les points d'arrêt, en combat aussi [D]
var decks: Array[Vector4] = []           # les feuillages de la cime : x, y, rayon, rayon du vide au milieu
var spans: Array[PackedVector2Array] = []      # ses câbles
var ropes: Array[Rope] = []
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
var aloft := false                       # elle n'est pas au sol : à la cime…
var below := false                       # …ou, si below, sur la corniche
var welds: Array[Weld] = []
var ledges: Array[PackedVector2Array] = []
var niches: Array[Vector3] = []          # x, y, rayon : aucune lampe n'y vient
var _niche := Vector2.ZERO               # la dernière où elle s'est tenue : elle y revient si elle fond
var _low := PackedByteArray()
var _low_star := AStarGrid2D.new()
var _sunk := false                       # on lui a dit ce qu'est la corniche
var _tight := false                       # elle est sur un câble
var fell := false                        # …et vient d'en tomber, vue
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
var aim := Vector2.RIGHT                 # vers la souris
var guarding := false                    # le bouclier est levé…
var guard_for := 0.0                     # …depuis
var threshold: Threshold = null          # la sortie de la clairière, tant qu'elle n'est pas franchie
var _scrap := false                      # elle sait que son bouclier ne vaut rien contre une lampe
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
var _warn := 0.0                         # l'aide qui suit son réveil
var mercy := 0.0                         # le tout premier regard hésite ce temps-là : elle apprend ce que veut dire « ils se figent »
var burst := 0.0
var time := 0.0
var fights := 0
var hides := 0
var falls := 0
var beat := 0                            # les combats gagnés : gardés dans la sauvegarde, c'est eux qui durcissent la suite
var riled := false                       # il vient de monter de plus d'un cran : on le dit au combat suivant
var beaten := false                      # le Gatekeeper est vaincu : on ne le refait pas
var duels := 0                           # entrées dans le colisée
var clicks := 0.0                        # secondes passées à marcher, appelée d'un clic
var keys := 0.0                          # …et au clavier
var visited := PackedByteArray()         # brouillard de la carte, par cases de PLOT
var plots := Vector2i(16, 9)
var _dense := PackedByteArray()          # parmi elles, celles d'un tronc de la forêt épaisse : le regard s'y arrête
var _wild := PackedByteArray()           # cases où il n'y a pas de sol : la forêt épaisse et le trou
var _stone := PackedByteArray()          # composants, câbles et bords
var _lit := PackedByteArray()            # combien de lampes fixes éclairent chaque case
var _star := AStarGrid2D.new()
var _air := PackedByteArray()            # la cime : 1 là où il n'y a rien sous elle
var _air_star := AStarGrid2D.new()
var _climbed := false                    # elle sait déjà ce que valent les feuillages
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
	_raise(d); _survey(d)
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
	quiet.assign(zones.slice(1).map(func(z: Zone) -> Rect2: return z.box) + rooms.slice(0, 1).map(func(r: Array) -> Rect2: return r[0]))
	for p in saves: if zone_at(p) == 0: havens.append(p)
	for p: Array in d.eye.nodes: nodes.append(_v(p))
	for i in nodes.size(): roads.append([])
	for r: Array in d.eye.roads: roads[int(r[0])].append(int(r[1])); roads[int(r[1])].append(int(r[0]))
	plots = Vector2i(ceili(size.x / PLOT), ceili(size.y / PLOT)); visited.resize(plots.x * plots.y)
	_build(); _hoist(d.get("sky", {})); _deepen(d.get("under", {}))
	begin()

## Les étages et leurs escaliers. Le bord d'une marche arrête MODE 4 comme une clôture, sauf à un escalier.
func _raise(d: Dictionary) -> void:
	for a: Dictionary in d.get("ramps", []): ramps.append([Rect2(a.box[0], a.box[1], a.box[2], a.box[3]), float(a.z)])
	for t: Dictionary in d.get("tiers", []):
		var line := PackedVector2Array(); var top := maxf(0, t.z)
		for p: Array in t.edge: line.append(_v(p))
		edges.append(line)
		for i in line.size() - 1:
			stairs.append([line[i], line[i + 1], top, top]); _kerb(line[i], line[i + 1])
		var all := line.duplicate()
		for p: Array in t.back: all.append(_v(p))
		tiers.append([all, float(t.z)])
	for a: Array in ramps:               # les flancs d'un escalier montent avec lui
		var b: Rect2 = a[0]
		for x: float in [b.position.x, b.end.x]:
			stairs.append([Vector2(x, b.position.y), Vector2(x, b.end.y), a[1] + STEP, a[1]])
			walls.append(PackedFloat64Array([x, b.position.y, x, b.end.y, KERB]))

## Où l'on marche. Le reste, forêt épaisse et trou, l'arrête comme une clôture, et laisse passer la lumière et le regard.
func _survey(d: Dictionary) -> void:
	for a: Array in d.get("trails", []): trails.append(PackedVector2Array(a.map(_v)))
	for a: Array in d.get("holes", []): holes.append(PackedVector2Array(a.map(_v)))
	for b: Dictionary in d.get("bridges", []): bridges.append([Rect2(b.box[0], b.box[1], b.box[2], b.box[3]), float(b.z)])
	for a: Array in d.get("woods", []): woods.append(Vector3(a[0], a[1], a[2]))
	if d.has("init"): init = _v(d.init)
	if d.has("ring"): ring = Vector3(d.ring[0], d.ring[1], d.ring[2])
	if d.has("post"): post = _v(d.post)
	_wild.resize(nx * ny)
	if not d.has("land"): return
	_wild.fill(1); var high: int = d.land.size(); var plot := int(size.y) / high; var wide := int(size.x) / plot; var n := plot / CELL      # une rangée de d.land : n cases de haut
	var rough := PackedByteArray(); rough.resize((wide + 2) * (high + 2)); rough.fill(1)      # bordé de forêt, pour lire les voisins sans précaution
	for j in high: for s in range(0, d.land[j].size(), 2):
		for i in range(int(d.land[j][s]), int(d.land[j][s + 1])): rough[(j + 1) * (wide + 2) + i + 1] = 0
		for y in n: for i in range(int(d.land[j][s]) * n, int(d.land[j][s + 1]) * n): _wild[(j * n + y) * nx + i] = 0
	_dense.resize(nx * ny); _dense.fill(0)
	for t in woods:
		var r := t.z + 20; var at_ := Vector2(t.x, t.y)
		for y in range(maxi(0, int((t.y - r) / CELL)), mini(ny, int((t.y + r) / CELL) + 1)): for i in range(maxi(0, int((t.x - r) / CELL)), mini(nx, int((t.x + r) / CELL) + 1)):
			if _wild[y * nx + i] and Vector2(i + .5, y + .5).distance_to(at_ / CELL) * CELL < r: _dense[y * nx + i] = 1
	for k in 2:                          # les bords, d'un trait tant qu'ils sont droits : lignes, puis colonnes
		var step_ := 1 if k else wide + 2; var along := wide + 2 if k else 1
		for a_ in (wide if k else high) + 1:
			var from := -1; var side := 0; var c := (a_ + 1) * step_ + along
			for b in (high if k else wide) + 1:
				var here_ := rough[c] - rough[c - step_]; c += along
				if here_ == side: continue
				if side: shores.append(PackedFloat64Array([a_ * plot, from * plot, a_ * plot, b * plot, 1.0] if k else [from * plot, a_ * plot, b * plot, a_ * plot, 1.0]))
				from = b; side = here_

## Un bord droit, ouvert là où un escalier s'y pose.
func _kerb(a: Vector2, b: Vector2) -> void:
	var gaps: Array = ramps.filter(func(r: Array) -> bool: return a.y == b.y and a.y == r[0].position.y and r[0].position.x > a.x and r[0].end.x < b.x)
	gaps.sort_custom(func(p: Array, q: Array) -> bool: return p[0].position.x < q[0].position.x)
	var from := a
	for r: Array in gaps: walls.append(PackedFloat64Array([from.x, a.y, r[0].position.x, a.y, KERB])); from = Vector2(r[0].end.x, a.y)
	walls.append(PackedFloat64Array([from.x, from.y, b.x, b.y, KERB]))

## Hauteur du sol, en un point de la carte.
func ground(p: Vector2) -> float:
	for r: Array in ramps: if (r[0] as Rect2).has_point(p): return r[1] + STEP * (1 - (p.y - r[0].position.y) / r[0].size.y)
	for t: Array in tiers: if Geometry2D.is_point_in_polygon(p, t[0]): return t[1]
	return 0.0

## Une marche fait de l'ombre comme une fenêtre qu'on ne peut pas bouger. Une ampoule est plus basse qu'une marche (BULB < STEP) :
## la lumière ne monte jamais d'un étage ; dans l'autre sens, le pied de la marche reste noir, puis elle retombe plus loin.
## Même calcul dans relief.gdshader (stair) : changer l'un oblige à changer l'autre.
func behind_a_step(from: Vector2, p: Vector2) -> bool:
	if tiers.is_empty(): return false
	var zf := ground(from) + BULB; var zp := ground(p); var d := p - from
	if zp >= zf: return true
	var box := Rect2(from, Vector2.ZERO).expand(p)
	for s: Array in stairs:
		var a: Vector2 = s[0]; var b: Vector2 = s[1]
		if maxf(a.x, b.x) < box.position.x or minf(a.x, b.x) > box.end.x or maxf(a.y, b.y) < box.position.y or minf(a.y, b.y) > box.end.y: continue
		var e := b - a; var den := d.cross(e)
		if absf(den) < 1e-4: continue
		var w := a - from; var u := w.cross(e) / den; var v_ := w.cross(d) / den
		if u > 0 and u <= 1 and v_ >= 0 and v_ <= 1 and u >= (zf - lerpf(s[2], s[3], v_)) / (zf - zp): return true
	return false

## La cime : des feuillages, et des câbles de l'un à l'autre. Sa propre grille ; rien n'y bouge.
func _hoist(d: Dictionary) -> void:
	if d.is_empty(): return
	for a: Array in d.decks: decks.append(Vector4(a[0], a[1], a[2], a[3]))
	for a: Array in d.lines: spans.append(PackedVector2Array(a.map(_v)))
	for a: Array in d.ropes: var r := Rope.new(); r.at = Vector2(a[0], a[1]); r.barred = a[2] == 1; ropes.append(r)
	_air.resize(nx * ny); _air.fill(1); _blank(_air_star)
	var open := func(box: Rect2, inside: Callable) -> void:
		for j in range(int(box.position.y / CELL), int(box.end.y / CELL) + 1): for i in range(int(box.position.x / CELL), int(box.end.x / CELL) + 1):
			if _air[j * nx + i] and inside.call(Vector2(i + .5, j + .5) * CELL): _air[j * nx + i] = 0; _air_star.set_point_solid(Vector2i(i, j), false)
	for q in decks: open.call(Rect2(q.x, q.y, 0, 0).grow(q.z), func(p: Vector2) -> bool: return _in_leaves(p, q, BODY))
	for l in spans: for i in l.size() - 1:
		open.call(Rect2(l[i], Vector2.ZERO).expand(l[i + 1]).grow(THREAD), func(p: Vector2) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])) < THREAD - BODY * .5 and not decks.any(func(q: Vector4) -> bool: return p.distance_to(Vector2(q.x, q.y)) < q.w + BODY))

## Une grille où il n'y a encore rien à fouler.
func _blank(star: AStarGrid2D) -> void:
	star.region = Rect2i(0, 0, nx, ny); star.cell_size = Vector2(CELL, CELL); star.offset = Vector2(CELL, CELL) / 2
	star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	star.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; star.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	star.update(); star.fill_solid_region(star.region)

## La corniche, sous les ponts. L'œil n'y voit pas ; les lampes des soudeurs, si.
func _deepen(d: Dictionary) -> void:
	if d.is_empty(): return
	for a: Array in d.lines: ledges.append(PackedVector2Array(a.map(_v)))
	for a: Array in d.niches: niches.append(Vector3(a[0], a[1], a[2]))
	for a: Array in d.ropes: var r := Rope.new(); r.at = Vector2(a[0], a[1]); r.to = Vector2(a[2], a[3]); ropes.append(r)
	for a: Array in d.welds:
		var w := Weld.new(); w.a = Vector2(a[0], a[1]); w.b = Vector2(a[2], a[3]); w.halt = a[5] == 1; w.half = a[6]
		w.lamp = (w.a + w.b) / 2 + w.a.direction_to(w.b).orthogonal() * a[4]; welds.append(w)
	_low.resize(nx * ny); _low.fill(1); _blank(_low_star)
	var box := Rect2(ledges[0][0], Vector2.ZERO)
	for l in ledges: for p in l: box = box.expand(p)
	box = box.grow(120)
	for j in range(int(box.position.y / CELL), int(box.end.y / CELL)): for i in range(int(box.position.x / CELL), int(box.end.x / CELL)):
		if on_ledge(Vector2(i + .5, j + .5) * CELL, BODY * .5): _low[j * nx + i] = 0; _low_star.set_point_solid(Vector2i(i, j), false)

func on_ledge(p: Vector2, edge := 0.0) -> bool:
	for q in niches: if p.distance_to(Vector2(q.x, q.y)) < q.z - edge: return true
	for l in ledges: for i in l.size() - 1: if p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])) < NARROW - edge: return true
	return false

## Où l'on prend cette corde, vu de là où elle est.
func hold_of(r: Rope) -> Vector2: return r.to if below else r.at
## Cette corde mène-t-elle quelque part, d'ici ?
func offers(r: Rope) -> bool: return r.to != Vector2.INF if below else not (aloft and r.to != Vector2.INF)
func _void(c: int) -> bool: return _low[c] == 1 if below else _air[c] == 1

static func _in_leaves(p: Vector2, q: Vector4, edge := 0.0) -> bool: var d := p.distance_to(Vector2(q.x, q.y)); return d < q.z - edge and (q.w == 0 or d > q.w + edge)
## À la cime, l'abri : un feuillage.
func leafy(p: Vector2) -> bool: return decks.any(func(q: Vector4) -> bool: return _in_leaves(p, q))
## Y a-t-il de quoi marcher, à la cime, au-dessus de ce point ?
func roofed(p: Vector2) -> bool: return not _air.is_empty() and Rect2(Vector2.ZERO, size).has_point(p) and not _air[cell(p)]

static func _v(a: Array) -> Vector2: return Vector2(a[0], a[1])

func _add_win(d: Dictionary, zone: int) -> void:
	var b := Logic.Win.new()
	b.kind = d.file; b.x = d.x; b.y = d.y; b.w = d.w; b.h = d.h; b.t = .5      # kind : une ligne de Texts.FILES
	wins.append(b); zone_of.append(zone); home.append(Vector2(d.x, d.y))

## Le jeu commence, ou recommence.
func begin() -> void:
	if threshold: patrols.erase(threshold.scout)
	pieces.clear(); found.clear(); _lay_out(); save = 0; time = 0; fights = 0; hides = 0; falls = 0; beat = 0; duels = 0; beaten = false; clicks = 0; keys = 0
	over = false; modal = false; gone = 0; awake = false; mercy = 0; _warn = 0; visited.fill(0)
	for z in zones: z.energy = z.energy_max; z.moves = 0
	for i in wins.size(): wins[i].x = home[i].x; wins[i].y = home[i].y
	for l in lamps: l.off = 0; _shine(l)
	if nodes: _from = 0; _to = roads[0][0]; eye = nodes[0]
	dazed = 0; posted = false; _orders.clear(); _linger = 0; _scrap = false; guarding = false
	clear_thorns(); threshold = Threshold.new(_things.threshold) if _things.has("threshold") else null
	if threshold: _grow()
	_arrive(saves[0])

## Les ronces prennent leurs cases, puis les rendent.
func _grow() -> void:
	var a := threshold.thorns; var r := a[4] + BODY
	for j in range(int((a[1] - r) / CELL), int((a[3] + r) / CELL) + 1): for i in range(int((a[0] - r) / CELL), int((a[2] + r) / CELL) + 1):
		var c := j * nx + i
		if _stone[c] or _to_line(Vector2(i + .5, j + .5) * CELL, a) > r: continue
		_stone[c] = 1; _star.set_point_solid(Vector2i(i, j)); threshold.cells.append(c)

func clear_thorns() -> void:
	if threshold == null: return
	for c in threshold.cells: _stone[c] = 0; _star.set_point_solid(_id(c), _lit[c] > 0)
	threshold.cells.clear()

## Tout est ouvert : une partie déjà avancée.
func open_up() -> void: clear_thorns(); threshold = null

## La première Sentinelle : un combat sans ROGUE.
func meet(q: Patrol) -> void:
	patrols.append(q); caller = q; busy = true; held = -1; dragging = false; grip = null; guarding = false; met.emit()

## Le bouclier, hors d'un combat.
func brace(up: bool, toward: Vector2, dt: float) -> void:
	if at.distance_to(toward) > 8: aim = at.direction_to(toward)
	var was := guarding; guarding = up and (threshold == null or threshold.shielded() and threshold.lifting < 0) and not aloft and not over and not dragging and wait <= 0
	guard_for = guard_for + dt if guarding else 0.0


## Où elle revient quand elle fond.
func _back() -> Vector2: return threshold.back if threshold and threshold.stage else saves[save]

## Programmes relancés, traces et patrouilles à leur place.
func _lay_out() -> void:
	var again := false
	for q in programs:
		if q.dead: q.dead = false; props.append(q.win); _retouch(q); again = true
		q.since = 99
	if again: repaint.emit()
	traces.clear()
	for t: Dictionary in _things.traces: _lay(t.id, _v(t.at))
	for t: Dictionary in _things.get("sky", {}).get("traces", []): _lay(t.id, _v(t.at)); traces[-1].high = true
	for t: Dictionary in _things.get("under", {}).get("traces", []): _lay(t.id, _v(t.at)); traces[-1].high = true; traces[-1].low = true
	for r in ropes: r.up = r.barred
	for i in patrols.size():
		var q := patrols[i]
		q.at = q.way[0]; q.i = 1; q.on = 1; q.dir = q.way[0].angle_to_point(q.way[1]); q.carry = _things.patrols[i].get("carry", "")
		q.pause = 0; q.doubt = 0; q.asleep = 0; q.away = 0; q.stuck = 0; q.freed = 0; q.heed = 0

func _lay(id: String, p: Vector2) -> void:
	var t := Trace.new()
	t.id = id; t.at = p
	traces.append(t)

func _arrive(p: Vector2) -> void:
	busy = false; aloft = false; below = false; at = p; v = Vector2.ZERO; life = 1; born = 0; wait = .5; hot = false; doubt = 0; seen = 0; burst = 1
	target = Vector2.INF; _path.clear(); holding = false; held = -1; dragging = false; grip = null; _port = Vector2.INF
	for q in patrols: q.doubt = 0; if q.at.distance_to(p) < 520: q.asleep = maxf(q.asleep, 3)      # elle ne réapparaît pas sous un regard
	tail.clear()
	for i in TAIL: tail.append(p)

# ---------- terrain ----------

## Le point est-il pris par un composant ou un faisceau de câbles ?
func stone(p: Vector2, r := BODY) -> bool:
	if p.x < 14 or p.y < TOP or p.x > size.x - 14 or p.y > size.y - 14: return true
	if _wild[cell(p)] or r > 0 and (_wild[cell(p + Vector2(r, 0))] or _wild[cell(p - Vector2(r, 0))] or _wild[cell(p + Vector2(0, r))] or _wild[cell(p - Vector2(0, r))]): return true
	for b in props: if p.distance_squared_to(Vector2(b.x + b.w / 2, b.y + b.h / 2)) < (b.w / 2 + TRUNK + r) ** 2: return true
	for a in walls: if _to_line(p, a) < a[4] + r: return true
	return false

## La forêt épaisse est-elle entre ces deux points ?
func thick(a: Vector2, b: Vector2) -> bool:
	if _dense.is_empty(): return false
	var n := ceili(a.distance_to(b) / CELL)
	for i in range(1, n): if _dense[cell(a.lerp(b, float(i) / n))]: return true
	return false

static func _to_line(p: Vector2, a: PackedFloat64Array) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a[0], a[1]), Vector2(a[2], a[3])))

## Grille des obstacles, une fois pour toutes. Chaque obstacle ne remplit que les cases autour de lui.
func _build() -> void:
	_stone = _wild.duplicate(); _lit.resize(nx * ny)
	for a in shores: _fill(Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1]).grow(BODY - 1), func(_p: Vector2) -> bool: return true)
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
			_stone[c] = 1 if _wild[c] or not q.dead and p.distance_squared_to(q.at) < r * r or near.any(func(a: PackedFloat64Array) -> bool: return _to_line(p, a) < a[4] + BODY) else 0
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
func dark(p: Vector2) -> bool: var c := cell(p); return not _void(c) if aloft else not _stone[c] and not _lit[c]
func _grid() -> AStarGrid2D: return (_low_star if below else _air_star) if aloft else _star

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
	if not _sheltered.has(l): _sheltered[l] = _shelter(l)
	var steps: Dictionary = _sheltered[l]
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
			var c := j * nx + i
			if safe or steps.has(c): continue
			l.cells.append(c)
			if not _lit[c] and not _stone[c]: _star.set_point_solid(_id(c))
			_lit[c] += 1

func _shelter(l: Lamp) -> Dictionary:
	var out := {}; var r := l.r + Logic.INSET + CELL
	var near := func(t: Array) -> bool:
		for i in t[0].size(): if l.at.distance_to(Geometry2D.get_closest_point_to_segment(l.at, t[0][i - 1], t[0][i])) < r: return true
		return false
	if not tiers.any(near): return out
	for j in range(maxi(0, int((l.at.y - r) / CELL)), mini(ny, int((l.at.y + r) / CELL) + 1)): for i in range(maxi(0, int((l.at.x - r) / CELL)), mini(nx, int((l.at.x + r) / CELL) + 1)):
		if behind_a_step(l.at, Vector2(i + .5, j + .5) * CELL): out[j * nx + i] = true
	return out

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

func here() -> Zone: return zones[0 if aloft else zone_at(at)]

# ---------- lumière, point par point ----------

func shadowed(from: Vector2, p: Vector2, reach: float, inset := 0.0) -> bool:
	for all: Array[Logic.Win] in [wins, props]:
		for b in all:
			if absf(b.x + b.w / 2 - from.x) > reach + b.w or absf(b.y + b.h / 2 - from.y) > reach + b.h: continue
			if not inset and over_it(b, from): continue
			if Logic.box_shade(b, from.x, from.y, p.x, p.y, inset, FAR): return true
	return false

## L'œil flotte : au-dessus d'un objet, il l'éclaire sans en être gêné. Pas une lampe fixe (inset), posée au sol.
static func over_it(b: Logic.Win, p: Vector2) -> bool:
	var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
	return p.distance_to(c) < b.w / 2 + 20 if b.round else Rect2(b.x, b.y, b.w, b.h).grow(20).has_point(p)

## Une case où elle a le droit de marcher ne brûle jamais, même quand elle en longe le bord.
func burnt(p: Vector2) -> bool: return welds.any(func(w: Weld) -> bool: return w.lit(p, time)) if below else not aloft and _lit[cell(p)] > 0 and in_light(p)

## La lumière des lampes fixes, telle que world.gdshader la dessine : elle passe un peu sous le bord des fenêtres (INSET).
func in_light(p: Vector2) -> bool: return lamps.any(func(l: Lamp) -> bool: return l.off <= 0 and p.distance_to(l.at) < l.r and not behind_a_step(l.at, p) and not shadowed(l.at, p, l.r, Logic.INSET))

func eye_open() -> bool: return awake and dazed <= 0 and not posted

## Leur regard s'arrête aux clôtures : dans un puzzle ou dans une cache, seules les lampes fixes la menacent.
## Un point d'arrêt aussi est à l'abri d'eux : on doit pouvoir y poser la souris.
func hushed(p: Vector2) -> bool: return havens.any(func(c: Vector2) -> bool: return c.distance_squared_to(p) < QUIET * QUIET) or quiet.any(func(r: Rect2) -> bool: return r.has_point(p))

func _sees(from: Vector2, dir: float, reach: float, cone: float, aura: float, p: Vector2) -> bool:
	var d := p.distance_to(from)
	if below: return false
	if d > reach or d > aura and absf(angle_difference(dir, (p - from).angle())) > cone or (leafy(p) if aloft else hushed(p)): return false
	return aloft or not shadowed(from, p, reach)      # à la cime, rien ne fait de l'ombre : les feuillages, ou rien

func eye_sees(p: Vector2) -> bool: return eye_open() and _sees(eye, gaze, EYE_REACH, EYE_CONE, EYE_AURA, p)
func looking(q: Patrol) -> bool: return awake and q.away <= 0 and q.asleep <= 0 and q.stuck <= 0
func patrol_sees(p: Vector2, q: Patrol) -> bool: return not aloft and looking(q) and _sees(q.at, q.dir, WATCH_REACH, WATCH_CONE, WATCH_AURA, p) and not behind_a_step(q.at, p)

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
	if threshold and threshold.taking(self, dt): _drag(dt); return
	if wait > 0: wait -= dt; born = minf(1, born + dt * 2); _drag(dt); return
	born = minf(1, born + dt * 2)
	_look(dt)
	_move(dt)
	_drag(dt)
	_touch()
	if threshold: threshold.frame(self, dt)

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
	if mercy > 0 and k > 0: mercy -= dt
	if not _warned and k > .12: _warned = true; noise.emit(&"spot")
	if k == 0: _warned = false
	var scan := threshold != null and threshold.lit(self, at) and not threshold.safe(self, at)
	if scan or burnt(at):
		life -= dt / (WELD if below else Threshold.BURN if scan else BURN)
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
	if below: doubt = 0; return
	if aloft: _tumble()
	caller = who; busy = true; held = -1; dragging = false; grip = null
	spotted.emit()

## Vue sur un câble, elle tombe : au sol le plus proche d'où l'on peut repartir, jamais dans un puzzle.
func _tumble() -> void:
	aloft = false; fell = true; at = _landing(at); v = Vector2.ZERO; tail.fill(at); burst = 1; target = Vector2.INF; _path.clear(); _port = Vector2.INF
	noise.emit(&"drop_window")

func _landing(p: Vector2) -> Vector2:
	var home_ := _near(saves[maxi(save, 1)], 10)
	for r in range(0, 1600, 40): for i in maxi(1, r / 12):
		var q := p + Vector2.from_angle(i * TAU / maxi(1, r / 12)) * r
		if not Rect2(Vector2.ZERO, size).grow(-60).has_point(q) or not dark(q) or not dark(q + Vector2(20, 0)) or not dark(q - Vector2(20, 0)) or zone_at(q) or shut(q) or exit.grow(80).has_point(q): continue
		if not _star.get_id_path(_id(cell(q)), home_).is_empty(): return q
	return saves[save]

func _melt() -> void:
	var z := here()
	noise.emit(&"melt"); spoken.emit(Texts.MELTED[1])
	if below: at = _niche; _port = at; v = Vector2.ZERO; tail.fill(at); target = Vector2.INF; _path.clear(); life = 1; hot = false; wait = .6; burst = 1; return
	_arrive(z.entry if z.knot else _back())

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
	if below: goal *= CAREFUL
	elif aloft and not leafy(at): goal *= TIGHTROPE
	v = v.lerp(goal, 1 - exp(-dt * 14))
	if v.length() < 3: v = Vector2.ZERO; return
	_slide_by(v * dt)

## Un pas. Elle n'entre jamais dans la lumière d'une lampe fixe ; contre un bord, elle glisse le long.
func _slide_by(d: Vector2) -> void:
	var stuck := not dark(at)
	for a: float in [0, .5, -.5, 1.0, -1.0, 1.35, -1.35]:
		var p := at + d.rotated(a) * cos(a)
		var c := cell(p)
		if _void(c) if aloft else _stone[c] and not (stuck and _stone[cell(at)]) or _lit[c] and not stuck:
			if a == 0 and guarding and not aloft and _lit[c] and not _scrap: _scrap = true; uttered.emit(Texts.TOO_BIG)
			continue
		if threshold and threshold.bars(self, p): continue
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
	if ropes.any(func(r: Rope) -> bool: return hold_of(r) == _port and _port.distance_to(p) < 45): _port = Vector2.INF      # rappelée sur la corde qu'elle vient de prendre
	_plan()
	if not quiet: noise.emit(&"call")

func _plan() -> void:
	_path.clear(); _step_at = 0
	var a := _near(at)
	if a.x < 0: return
	if aloft: _route(a); return
	var z := zone_at(at)
	var shut := Array(zones[z].sill).filter(func(c: int) -> bool: return not _star.is_point_solid(_id(c))) if z and z == zone_at(target) else []
	for c: int in shut: _star.set_point_solid(_id(c))      # appelée dans son nœud, elle n'en sort pas pour chercher un détour
	_route(a)
	for c: int in shut: _star.set_point_solid(_id(c), false)

func _route(a: Vector2i) -> void:
	var b := _id(cell(target)); var star := _grid()
	if star.is_point_solid(b):          # dans la lumière ou sous un composant : la case libre la plus proche de là
		var n := _near(target, 40 if aloft else 14)
		if n.x >= 0: b = n
	_path = star.get_point_path(a, b, true)
	if _path.is_empty(): target = Vector2.INF

## La case libre la plus proche de p, à moins de reach cases ; x = -1 s'il n'y en a pas.
func _near(p: Vector2, reach := 4) -> Vector2i:
	var c := _id(cell(p)); var star := _grid()
	if not star.is_point_solid(c): return c
	for r in range(1, reach + 1):
		var best := Vector2i(-1, -1)
		var bd := INF
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) != r or not star.is_in_boundsv(q) or star.is_point_solid(q): continue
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
	if _warn > 0:
		_warn -= dt
		if _warn <= 0: told.emit(Texts.EYE_COMES[0], Texts.EYE_COMES[1], 6.0)
	if pieces.size() == total() and not posted and at.distance_to(eye) > 1100 and post.is_finite() and at.distance_to(post) > 1000:
		posted = true; eye = post; gaze = PI; doubt = 0; _orders.clear()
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

## Le combat de la clairière est fini : il ouvre l'œil, au loin mais à l'écran, et s'éloigne en balayant les arbres.
func rouse() -> void:
	threshold = null; awake = true; mercy = MERCY; _from = 0; _to = 5; eye = at + AFAR; gaze = -PI * .6
	told.emit(Texts.T_ROGUE, Texts.named(Texts.ROUSED), 3.2); noise.emit(&"spot"); _warn = 3.4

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
	for q in patrols: if looking(q) and not aloft: k = maxf(k, clampf(1.2 - at.distance_to(q.at) / 420, 0, .6))
	return k

# ---------- ce qu'on trouve ----------

func program_at(p: Vector2) -> Program:
	if aloft: return null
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
	for l in lamps:                      # deux fusibles peuvent tenir la même lampe
		if l.off <= 0: continue
		var was := l.off
		l.off -= dt
		if l.off <= 0: l.off = 0; _shine(l); noise.emit(&"day")
		elif l.off < FUSE and int(was * (2 if was < 3 else 1)) != int(l.off * (2 if was < 3 else 1)): noise.emit(&"tick")

func _reach_out() -> void:
	for t: Trace in traces.duplicate():
		if t.high == aloft and t.low == below and at.distance_to(t.at) < 34:
			traces.erase(t); found[t.id] = true; burst = .4
			noise.emit(&"secret"); read.emit(t.id)
	if _port != Vector2.INF and at.distance_to(_port) > (64 if aloft else 120 if ropes.any(func(r: Rope) -> bool: return r.up and r.at == _port) else 64): _port = Vector2.INF
	for r in ropes.filter(offers):       # elle ne la prend que si on l'y envoie, ou si elle s'y arrête : passer devant ne suffit pas
		if _port == Vector2.INF and at.distance_to(hold_of(r)) < (90 if r.up and not aloft else 26) and (target.distance_to(hold_of(r)) < 45 if target != Vector2.INF else v.length() < 30 or r.up and not aloft): _climb(r); return
	if aloft: return
	for f in fuses:
		if f.lamp.off <= 0 and at.distance_to(f.at) < 30:
			f.lamp.off = FUSE; _shine(f.lamp); noise.emit(&"night")
			if target != Vector2.INF: _plan()
	for i in links.size():
		if _port != Vector2.INF or at.distance_to(links[i]) > 24: continue
		_port = links[i ^ 1]; at = _port; v = Vector2.ZERO; tail.fill(at); target = Vector2.INF; _path.clear()
		doubt = 0; wait = .12; burst = .7
		noise.emit(&"passage"); jumped.emit()

## Une corde : elle la prend en passant, comme un dossier. En montant, elle la fait grincer.
func _climb(r: Rope) -> void:
	_port = hold_of(r)
	if r.up and not aloft: noise.emit(&"locked"); told.emit(Texts.ROPE_UP[0], Texts.ROPE_UP[1], 3.0); return
	if r.up: r.up = false; noise.emit(&"secret"); told.emit(Texts.ROPE_DOWN[0], Texts.ROPE_DOWN[1], 3.5); repaint.emit()
	else: noise.emit(&"passage")
	aloft = not aloft; below = aloft and r.to != Vector2.INF; at = hold_of(r); _port = at; v = Vector2.ZERO; target = Vector2.INF; _path.clear(); hover = -1; hover_program = null; grip = null; doubt = 0; wait = .7
	if not aloft: return
	if below:
		_niche = at
		if not _sunk: _sunk = true; told.emit(Texts.BELOW[0], Texts.BELOW[1], 6.0)
		return
	lure(r.at)
	if not _climbed: _climbed = true; told.emit(Texts.ABOVE[0], Texts.ABOVE[1], 6.0)

## Le monde dont on raconte le voyage à la fin : celui-ci, ou la forêt, vue du colisée.
func trip() -> World: return self

## Ce que ROGUE envoie : un cran par combat gagné, un tous les deux programmes arrêtés, puisqu'ils la renforcent. Perdre ou fuir ne durcit rien.
## Ce que le Gatekeeper a appris d'elle, de 0 à 1 ; chaque entrée perdue dans le colisée l'adoucit.
func grim() -> float: return clampf((anger() - 2 * duels) / 7.0, 0, 1)
const INTACT := [60.0, 85.0]             # vie qui reste en fin de combat
func anger() -> int: return beat + int(process() / PROCESS) / 2

## Le « glitched process » accumulé : les ressources des programmes arrêtés.
func process() -> float: return PROCESS * programs.filter(func(q: Program) -> bool: return q.dead).size()

func trace_count() -> int: return _things.traces.size() + _things.get("sky", {}).get("traces", []).size() + _things.get("under", {}).get("traces", []).size() + _things.patrols.filter(func(k: Dictionary) -> bool: return k.has("carry")).size()

# ---------- ce qu'elle touche ----------

func _touch() -> void:
	var plot := Vector2i(at / PLOT)
	for j in range(-2, 3): for i in range(-2, 3):
		var c := plot + Vector2i(i, j)
		if i * i + j * j < 6 and Rect2i(Vector2i.ZERO, plots).has_point(c): visited[c.y * plots.x + c.x] = 1
	if below:
		for q in niches: if at.distance_to(Vector2(q.x, q.y)) < q.z and not burnt(at): _niche = Vector2(q.x, q.y)
		_reach_out(); return
	if aloft:
		if _tight == leafy(at): _tight = not _tight; if _tight: lure(at); noise.emit(&"creak")      # un câble grince sous elle
		_reach_out(); return
	for i in range(1, saves.size()):
		if i != save and at.distance_to(saves[i]) < 44:
			save = i; burst = maxf(burst, .25); noise.emit(&"save")
	_reach_out()
	var z := here()
	if not awake and not z.knot and threshold == null: awake = true; mercy = MERCY; told.emit(Texts.EYE_COMES[0], Texts.EYE_COMES[1], 6.0); noise.emit(&"spot")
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
	if aloft: return -1
	for i in range(wins.size() - 1, -1, -1): if Logic.under(wins[i], p.x, p.y): return i
	return -1

## Une fenêtre d'un nœud ne répond que si elle y est.
func reachable(i: int) -> bool: return zone_of[i] == 0 or zone_of[i] == zone_at(at)

func press(p: Vector2) -> void:
	if over: return
	var i := pick(p)
	if i < 0:
		if threshold and threshold.press(self, p): return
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
		if grip or threshold and threshold.wants: return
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
	var k := 0 if aloft else zone_at(at)
	if k:
		zones[k].energy = zones[k].energy_max; zones[k].moves = 0
		for i in wins.size(): if zone_of[i] == k: wins[i].x = home[i].x; wins[i].y = home[i].y
		for l in lamps: if zones[k].box.grow(l.r).has_point(l.at): _shine(l)
		_arrive(zones[k].entry)
	else: _arrive(_back())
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
	var first := threshold != null
	if first: threshold.settle(self, how != &"fell")
	for p in f.panes:                    # les fenêtres restent où le combat les a laissées, si la place est bonne
		var b := wins[p.slot]
		b.x = p.box.position.x; b.y = p.box.position.y
	for i in wins.size():
		if zone_of[i] == 0 and (not f.panes.any(func(p: Fight.Pane) -> bool: return p.slot == i) or not legal(i, wins[i].x, wins[i].y)):
			wins[i].x = home[i].x; wins[i].y = home[i].y
	for l in lamps: _shine(l)            # des fenêtres ont bougé, ou celle qu'il tenait est restée en route : l'ombre est à refaire
	eye = f.lamp; gaze = f.beam; dazed = DAZED; doubt = 0; seen = 0; _warned = false
	var near := range(nodes.size())
	near.sort_custom(func(a: int, b: int) -> bool: return nodes[a].distance_to(eye) < nodes[b].distance_to(eye))
	_to = near[0]; _from = _to
	if first: _from = 0; _to = roads[0][0]; eye = nodes[0]; dazed = 0      # ROGUE n'y était pas
	if how == &"fell":
		falls += 1; beat = maxi(0, beat - 1); _arrive(_back())
		if first: return
		_to = near[-1]; eye = post if posted else nodes[_to]; _from = _to      # il repart de loin
		return
	if how == &"hid": hides += 1
	elif not first:                      # peu touchée, elle l'inquiète davantage : le combat suivant monte de deux ou trois crans
		riled = f.ink >= INTACT[0]
		beat += 1 + INTACT.filter(func(k: float) -> bool: return f.ink >= k).size()
	_orders.clear(); _linger = 0
	at = f.at; v = f.v; life = 1; hot = false; target = Vector2.INF; _path.clear()
	tail = f.trail.duplicate()
	at = _free(at)
	# un combat traverse la lumière : il peut finir dans une poche fermée par une lampe
	var a := _near(at); var b := _near(f.dropped, 30)
	if a.x >= 0 and b.x >= 0 and _star.get_id_path(a, b).is_empty(): at = _free(f.dropped); v = Vector2.ZERO; tail.fill(at)

func _free(p: Vector2) -> Vector2:
	var c := _near(p, 30)
	return p if dark(p) or c.x < 0 else (Vector2(c) + Vector2(.5, .5)) * CELL

## Partie par un menu au milieu d'un combat : on la retrouve là où elle était, ou devant la porte.
func rest() -> void:
	if threshold: threshold.settle(self, false); _arrive(_back()); return
	_arrive(_free(Vector2(exit.position.x - 130, exit.get_center().y) if exit.grow(40).has_point(at) else at)); dazed = maxf(dazed, 4)

func leave() -> void: over = true; burst = 1; noise.emit(&"swallow")

func memo() -> Dictionary:
	return {pieces = pieces.keys(), beaten = beaten, beat = beat, save = save, awake = awake, threshold = threshold.stage if threshold else -1, traces = found.keys(), stopped = programs.filter(func(q: Program) -> bool: return q.dead).map(func(q: Program) -> String: return q.name),
		ropes = range(ropes.size()).filter(func(i: int) -> bool: return ropes[i].barred and not ropes[i].up), fog = Marshalls.raw_to_base64(visited)}

func recall(d: Dictionary) -> void:
	for p: String in d.get("pieces", []): if Texts.PIECES.has(p): pieces[p] = true
	for id: String in d.get("traces", []):
		if not Texts.TRACES.has(id): continue
		found[id] = true
		traces = traces.filter(func(t: Trace) -> bool: return t.id != id)
		for q in patrols: if q.carry == id: q.carry = ""
	for q in programs: if q.name in d.get("stopped", []) and not q.dead: stop(q, true)
	beaten = d.get("beaten", false); beat = int(d.get("beat", 0))
	for i in d.get("ropes", []): if int(i) < ropes.size(): ropes[int(i)].up = false
	_climbed = not d.get("ropes", []).is_empty()
	var fog := Marshalls.base64_to_raw(d.get("fog", "")); var wide := fog.size() / plots.y      # une ancienne carte, moins large, garde ce qu'on y a vu
	if wide > 0 and wide <= plots.x and wide * plots.y == fog.size():
		visited.fill(0)
		for i in fog.size(): visited[i / wide * plots.x + i % wide] = fog[i]
	save = clampi(int(d.get("save", 0)), 0, saves.size() - 1); awake = d.get("awake", false)
	var k := int(d.get("threshold", 0))      # une partie d'avant le seuil l'a déjà franchi, sauf si elle n'était pas sortie
	if save or awake or k < 0 or k > 2: open_up()
	elif k: clear_thorns(); threshold.stage = k
	_arrive(_back())
