extends World
## Essai : la vraie forêt et ses vraies règles, sur un seul écran, avec trois hauteurs de sol. La carte du jeu n'est pas touchée :
## on la charge, on ferme les bords de l'écran, on ajoute des marches, des rampes et une lampe.
##
## Une marche fait de l'ombre comme une fenêtre qu'on ne peut pas bouger : ce qui est derrière elle, vu de la lampe, est à l'abri.
## Une ampoule est plus basse qu'une marche (BULB < STEP) : la lumière ne monte jamais d'un étage. Dans l'autre sens, le pied de la
## marche reste noir, puis la lumière retombe plus loin. Même calcul dans sol.gdshader (stair) : changer l'un oblige à changer l'autre.

const HERE := Vector2(1600, 1550)        # le coin de l'écran sur la carte
const STEP := 90.0
const BULB := 72.0                       # hauteur d'une ampoule au-dessus de son sol
const FAR_OUT := 420.0                   # le décor continue hors de l'écran
## Le bord de l'étage du bas, puis celui du haut : d'un bout à l'autre, dans l'écran.
const LOW_EDGE := [Vector2(-420, 430), Vector2(300, 430), Vector2(360, 400), Vector2(890, 400), Vector2(890, 660), Vector2(942, 760), Vector2(942, 1320)]
const HIGH_EDGE := [Vector2(850, -420), Vector2(850, 160), Vector2(808, 186), Vector2(1014, 398), Vector2(1014, 950), Vector2(1014, 1320)]
## Une rampe : son rectangle, le sens de la montée, la hauteur en bas et en haut.
const RAMPS := [[Rect2(60, 430, 70, 110), Vector2.UP, -STEP, 0.0], [Rect2(672, 400, 84, 110), Vector2.UP, -STEP, 0.0], [Rect2(780, 594, 110, 56), Vector2.RIGHT, -STEP, 0.0],
	[Rect2(1014, 744, 110, 62), Vector2.RIGHT, 0.0, STEP]]

static var tall := 1.0                   # 0 : le même écran, à plat
static var _low := PackedVector2Array()
static var _high := PackedVector2Array()
static var _stairs: Array = []           # [a, b, hauteur du haut en a, en b], dans l'écran
var _sheltered := {}                     # lampe -> cases que les marches lui cachent. Rien n'y bouge : calculé une fois

static func low_side() -> PackedVector2Array: plan(); return _low
static func high_side() -> PackedVector2Array: plan(); return _high
static func stairs() -> Array: plan(); return _stairs

static func plan() -> void:
	if _low: return
	_low = PackedVector2Array(LOW_EDGE + [Vector2(-420, 1320)])
	_high = PackedVector2Array(HIGH_EDGE + [Vector2(2020, 1320), Vector2(2020, -420)])
	for q: Array in [[LOW_EDGE, 0.0], [HIGH_EDGE, STEP]]: for i in q[0].size() - 1: _stairs.append([q[0][i], q[0][i + 1], q[1], q[1]])
	for r: Array in RAMPS:               # les flancs d'une rampe montent avec elle ; creusée dans l'étage, ce sont ceux de l'étage
		var b: Rect2 = r[0]; var cut := b.position.x > 1000
		var side: Array = [[b.position, Vector2(b.position.x, b.end.y)], [Vector2(b.end.x, b.position.y), b.end]] if r[1] == Vector2.UP else [[Vector2(b.end.x, b.position.y), b.position], [b.end, Vector2(b.position.x, b.end.y)]]
		for s: Array in side: _stairs.append([s[0], s[1], r[3], r[3] if cut else r[2]])
	# creusée dans l'étage, elle ouvre son bord
	_stairs = _stairs.filter(func(s: Array) -> bool: return not (s[0] == Vector2(1014, 398) and s[1] == Vector2(1014, 950)))
	_stairs.append_array([[Vector2(1014, 398), Vector2(1014, 744), STEP, STEP], [Vector2(1014, 806), Vector2(1014, 950), STEP, STEP], [Vector2(1124, 744), Vector2(1124, 806), STEP, STEP]])

## Hauteur du sol, en un point de la carte.
static func ground(p: Vector2) -> float:
	plan(); var q := p - HERE
	for r: Array in RAMPS:
		if not (r[0] as Rect2).has_point(q): continue
		var k: float = (q.x - r[0].position.x) / r[0].size.x if r[1] == Vector2.RIGHT else 1 - (q.y - r[0].position.y) / r[0].size.y
		return lerpf(r[2], r[3], k) * tall
	if Geometry2D.is_point_in_polygon(q, _low): return -STEP * tall
	if Geometry2D.is_point_in_polygon(q, _high): return STEP * tall
	return 0.0

## Une marche cache-t-elle p à la lumière placée en from ?
static func behind_a_step(from: Vector2, p: Vector2) -> bool:
	if tall == 0: return false
	var zf := ground(from) + BULB; var zp := ground(p)
	if zp >= zf: return true
	var f := from - HERE; var d := p - from
	for s: Array in stairs():
		var e: Vector2 = s[1] - s[0]; var den := d.cross(e)
		if absf(den) < 1e-4: continue
		var w: Vector2 = s[0] - f; var u := w.cross(e) / den; var v := w.cross(d) / den
		if u <= 0 or u > 1 or v < 0 or v > 1: continue
		if u >= (zf - lerpf(s[2], s[3], v)) / (zf - zp): return true
	return false

func _init() -> void:
	super()
	var l := Lamp.new(); l.at = HERE + Vector2(715, 552); l.r = 178; lamps.append(l)
	for i in nx: for j in ny:
		var p := Vector2(i + .5, j + .5) * CELL
		if _stone[j * nx + i]: continue
		if not Rect2(HERE, SCREEN).grow_individual(-20, -46, -20, -20).has_point(p) or _on_a_step(p): _stone[j * nx + i] = 1; _star.set_point_solid(Vector2i(i, j))
	saves[0] = HERE + Vector2(190, 690)
	traces.clear(); _lay("chat", HERE + Vector2(1235, 420))
	for q in lamps: _shine(q)
	_arrive(saves[0])

## Trop près du bord d'une marche, hors des rampes.
static func _on_a_step(p: Vector2) -> bool:
	if tall == 0: return false
	var q := p - HERE
	for r: Array in RAMPS: if (r[0] as Rect2).grow_individual(-11 if r[1] == Vector2.UP else 14, 14 if r[1] == Vector2.UP else -11, -11 if r[1] == Vector2.UP else 14, 14 if r[1] == Vector2.UP else -11).has_point(q): return false
	for s: Array in stairs(): if q.distance_to(Geometry2D.get_closest_point_to_segment(q, s[0], s[1])) < 11: return true
	return false

func _shine(l: Lamp) -> void:
	super(l)
	if not Rect2(HERE, SCREEN).grow(300).has_point(l.at): return
	if not _sheltered.has(l):
		var dark_ := {}
		for j in range(int((l.at.y - l.r) / CELL) - 1, int((l.at.y + l.r) / CELL) + 2): for i in range(int((l.at.x - l.r) / CELL) - 1, int((l.at.x + l.r) / CELL) + 2):
			if behind_a_step(l.at, Vector2(i + .5, j + .5) * CELL): dark_[j * nx + i] = true
		_sheltered[l] = dark_
	var hid: Dictionary = _sheltered[l]; var left := PackedInt32Array()
	for c in l.cells:
		if not hid.has(c): left.append(c); continue
		_lit[c] -= 1
		if not _lit[c] and not _stone[c]: _star.set_point_solid(_id(c), false)
	l.cells = left

func shadowed(from: Vector2, p: Vector2, reach: float, inset := 0.0) -> bool: return behind_a_step(from, p) or super(from, p, reach, inset)
## Un essai de décor et d'ombre : ni œil, ni patrouilles, ni combat.
func eye_open() -> bool: return false
func looking(_q: Patrol) -> bool: return false
func _touch() -> void: awake = false; _reach_out()
