extends World
## Essai : les vraies règles du jeu, dans une clairière à trois hauteurs de sol (carte.gd). La carte du jeu n'est pas touchée.
##
## Une marche fait de l'ombre comme une fenêtre qu'on ne peut pas bouger : ce qui est derrière elle, vu de la lampe, est à l'abri.
## Une ampoule est plus basse qu'une marche (BULB < STEP) : la lumière ne monte jamais d'un étage. Dans l'autre sens, le pied de la
## marche reste noir, puis la lumière retombe plus loin. Même calcul dans sol.gdshader (stair) : changer l'un oblige à changer l'autre.

const Carte := preload("carte.gd")
const HERE := Carte.HERE
const STEP := 110.0
const BULB := 80.0                       # hauteur d'une ampoule au-dessus de son sol
## Le bord de l'étage du milieu, puis celui du haut : d'un bout à l'autre, de gauche à droite. Le bas de l'écran est le plus bas.
const LOW_EDGE := [Vector2(-420, 668), Vector2(60, 668), Vector2(130, 690), Vector2(260, 690), Vector2(310, 662), Vector2(400, 650), Vector2(590, 650), Vector2(650, 682), Vector2(850, 690), Vector2(900, 664), Vector2(1060, 664), Vector2(1120, 690), Vector2(1240, 690), Vector2(1290, 650), Vector2(1470, 650), Vector2(1530, 676), Vector2(2020, 676)]
const HIGH_EDGE := [Vector2(-420, 410), Vector2(70, 410), Vector2(140, 386), Vector2(270, 386), Vector2(330, 412), Vector2(500, 412), Vector2(560, 384), Vector2(700, 370), Vector2(860, 370), Vector2(920, 396), Vector2(1060, 410), Vector2(1250, 410), Vector2(1310, 384), Vector2(1440, 384), Vector2(1500, 414), Vector2(2020, 414)]
## Un escalier : son rectangle, posé contre la paroi, et la hauteur de son pied. On le monte vers le haut de l'écran.
const RAMPS := [[Rect2(430, 650, 110, 110), -STEP], [Rect2(1320, 650, 110, 110), -STEP], [Rect2(1100, 410, 110, 110), 0.0]]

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
	_low = PackedVector2Array(LOW_EDGE + [Vector2(2020, 1320), Vector2(-420, 1320)])
	_high = PackedVector2Array(HIGH_EDGE + [Vector2(2020, -420), Vector2(-420, -420)])
	for q: Array in [[LOW_EDGE, 0.0], [HIGH_EDGE, STEP]]: for i in q[0].size() - 1: _stairs.append([q[0][i], q[0][i + 1], q[1], q[1]])
	for r: Array in RAMPS:               # les flancs d'un escalier montent avec lui
		var b: Rect2 = r[0]
		for x: float in [b.position.x, b.end.x]: _stairs.append([Vector2(x, b.position.y), Vector2(x, b.end.y), r[1] + STEP, r[1]])

## Hauteur du sol, en un point de la carte.
static func ground(p: Vector2) -> float:
	plan(); var q := p - HERE
	for r: Array in RAMPS: if (r[0] as Rect2).has_point(q): return (r[1] + STEP * (1 - (q.y - r[0].position.y) / r[0].size.y)) * tall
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
	super(Carte.write("user://essai_hauteurs.json"))
	for i in nx: for j in ny:
		var p := Vector2(i + .5, j + .5) * CELL
		if _stone[j * nx + i]: continue
		if not Rect2(HERE, SCREEN).grow_individual(-20, -196, -20, -50).has_point(p) or _on_a_step(p): _stone[j * nx + i] = 1; _star.set_point_solid(Vector2i(i, j))
	for q in lamps: _shine(q)
	_arrive(saves[0])

## Trop près du bord d'une marche, hors des escaliers.
static func _on_a_step(p: Vector2) -> bool:
	if tall == 0: return false
	var q := p - HERE
	for r: Array in RAMPS: if (r[0] as Rect2).grow_individual(-11, 14, -11, 14).has_point(q): return false
	for s: Array in stairs(): if q.distance_to(Geometry2D.get_closest_point_to_segment(q, s[0], s[1])) < 11: return true
	return false

func _shine(l: Lamp) -> void:
	super(l)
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
