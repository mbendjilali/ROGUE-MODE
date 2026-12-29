class_name Logic
## Règles du jeu, sans affichage. Écran logique 1600 x 900, grille de 160 x 90 cases.
## Une fenêtre projette l'ombre comprise entre elle et son agrandissement 1+t vu de la lampe.
## Le solveur utilise les mêmes règles en JavaScript (logic.js) : changer l'un oblige à changer l'autre,
## et tests/test.gd vérifie qu'ils concordent.

const W := 1600
const H := 900
const TOP := 36
const CELL := 10
const NX := 160
const NY := 90
const INSET := 9.0                       # deux ombres ne communiquent que si elles se recouvrent vraiment. Ne pas réduire.
const GLOW := 150.0                      # la nuit, une fenêtre claire éclaire tout autour d'elle jusqu'à cette distance,
const FAR := 50.0                        # et une fenêtre sombre arrête cette lumière, aussi loin qu'elle porte
const LIGHTS := ["notes", "alert", "anti", "clock"]      # fenêtres claires. Les autres, "image" et "term", sont sombres
const LAMP_MIN := Vector2(40, 76)
const LAMP_MAX := Vector2(1560, 860)

class Win:                               # une fenêtre. Positions en double précision, d'où x et y séparés.
	var kind: String
	var x: float
	var y: float
	var w: float
	var h: float
	var t: float
	var fixed: bool
	var light: bool                      # claire : elle éclaire la nuit
	var glow := 0.0

class Situation:
	var wins: Array[Win] = []
	var cells: Array[Vector2] = []
	var start: Rect2
	var exit: Rect2
	var exit_side: String
	var lamp_x: float
	var lamp_y: float
	var can_move_lamp: bool
	var beam: bool
	var can_night: bool                  # la lampe a un interrupteur
	var night := false
	var open := true

	func _init(l: Dictionary) -> void:
		for d: Dictionary in l.wins:
			var b := Win.new()
			b.kind = d.kind; b.x = d.x; b.y = d.y; b.w = d.w; b.h = d.h; b.t = d.t; b.fixed = d.get("fixed", false)
			b.light = b.kind in LIGHTS
			wins.append(b)
		for c: Dictionary in l.cells: cells.append(Vector2(c.x, c.y))
		start = Rect2(l.start.x, l.start.y, l.start.w, l.start.h)
		exit = Rect2(l.exit.x, l.exit.y, l.exit.w, l.exit.h)
		exit_side = l.exit.e
		lamp_x = l.lamp.x; lamp_y = l.lamp.y
		can_move_lamp = l.get("move", false); beam = l.get("beam", false); can_night = l.get("night", false)

## Le segment entre le point et son image à la hauteur de la fenêtre la touche-t-il ? m : marge vers l'intérieur.
## t : hauteur de la fenêtre, la sienne si rien n'est précisé.
static func box_shade(b: Win, lx: float, ly: float, px: float, py: float, m: float, t := -1.0) -> bool:
	var a := 1.0 / (1.0 + (b.t if t < 0.0 else t))
	var c := 1.0
	var dx := px - lx
	var dy := py - ly
	var x0 := b.x + m - lx
	var x1 := b.x + b.w - m - lx
	var y0 := b.y + m - ly
	var y1 := b.y + b.h - m - ly
	if absf(dx) < 1e-6:
		if x0 > 0.0 or x1 < 0.0: return false
	else:
		a = maxf(a, minf(x0 / dx, x1 / dx)); c = minf(c, maxf(x0 / dx, x1 / dx))
	if absf(dy) < 1e-6:
		if y0 > 0.0 or y1 < 0.0: return false
	else:
		a = maxf(a, minf(y0 / dy, y1 / dy)); c = minf(c, maxf(y0 / dy, y1 / dy))
	return a <= c

static func within(r: Rect2, x: float, y: float) -> bool:
	return x > r.position.x and y > r.position.y and x < r.end.x and y < r.end.y

static func under(b: Win, x: float, y: float) -> bool:
	return x > b.x and y > b.y and x < b.x + b.w and y < b.y + b.h

## La nuit : le point est-il éclairé par une fenêtre claire ? Sa lumière part de son centre, seule une fenêtre sombre l'arrête.
static func glowing(s: Situation, x: float, y: float, m: float) -> bool:
	for b in s.wins:
		if not b.light or not _in_glow(b, x, y, m): continue
		var hidden := false
		for o in s.wins:
			if not o.light and box_shade(o, b.x + b.w / 2, b.y + b.h / 2, x, y, m, FAR): hidden = true; break
		if not hidden: return true
	return false

static func _in_glow(b: Win, x: float, y: float, m: float) -> bool:
	var dx := maxf(maxf(b.x - x, x - b.x - b.w), 0.0)
	var dy := maxf(maxf(b.y - y, y - b.y - b.h), 0.0)
	return dx * dx + dy * dy < (GLOW + m) * (GLOW + m)

static func shaded(s: Situation, x: float, y: float, m: float) -> bool:
	if s.night: return not glowing(s, x, y, m)
	for b in s.wins:
		if box_shade(b, s.lamp_x, s.lamp_y, x, y, m): return true
	return false

## Les cellules solaires alimentent la sortie : une seule sans lumière, et la faille se referme.
static func lit(s: Situation, c: Vector2) -> bool: return not shaded(s, c.x, c.y, -4.0)

static func dark(s: Situation, x: float, y: float, m := INSET) -> bool:
	return within(s.start, x, y) or (s.open and within(s.exit, x, y)) or shaded(s, x, y, m)

static func shade_grid(s: Situation) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(NX * NY)
	s.open = true
	for c in s.cells:
		if not lit(s, c): s.open = false
	if s.night:
		g.fill(1)
		for b in s.wins:
			if b.light: _fill_glow(g, s, b)
	else:
		for b in s.wins: _fill_shadow(g, b, s.lamp_x, s.lamp_y)
	_fill_rect(g, s.start)
	if s.open: _fill_rect(g, s.exit)
	return g

static func _fill_rect(g: PackedByteArray, r: Rect2) -> void:
	for j in range(maxi(0, int(r.position.y / CELL) - 1), mini(NY, int(r.end.y / CELL) + 1)):
		for i in range(maxi(0, int(r.position.x / CELL) - 1), mini(NX, int(r.end.x / CELL) + 1)):
			if within(r, i * CELL + 5, j * CELL + 5): g[j * NX + i] = 1

## Sur une ligne, l'ombre d'une fenêtre est un seul intervalle : on le calcule au lieu de tester les 160 cases.
## Ses deux bouts sont ensuite ajustés avec le test exact.
static func _fill_shadow(g: PackedByteArray, b: Win, lx: float, ly: float) -> void:
	for j in NY:
		var r := _shadow_row(b, lx, ly, j, b.t)
		for k in range(j * NX + r.x, j * NX + r.y + 1): g[k] = 1

## Première et dernière case à l'ombre de b sur la ligne j ; la première après la dernière s'il n'y en a pas.
static func _shadow_row(b: Win, lx: float, ly: float, j: int, t: float) -> Vector2i:
	var x0 := b.x + INSET - lx
	var x1 := b.x + b.w - INSET - lx
	var y0 := b.y + INSET - ly
	var y1 := b.y + b.h - INSET - ly
	var y := j * CELL + 5.0
	var dy := y - ly
	var a := 1.0 / (1.0 + t)
	var c := 1.0
	if absf(dy) < 1e-6:
		if y0 > 0.0 or y1 < 0.0: return Vector2i(0, -1)
	else:
		a = maxf(a, minf(y0 / dy, y1 / dy)); c = minf(c, maxf(y0 / dy, y1 / dy))
		if a > c: return Vector2i(0, -1)
	var i0 := clampi(ceili((lx + (x0 / c if x0 >= 0.0 else x0 / a) - 5.0) / CELL), 0, NX)
	var i1 := clampi(floori((lx + (x1 / a if x1 >= 0.0 else x1 / c) - 5.0) / CELL), -1, NX - 1)
	while i0 > 0 and box_shade(b, lx, ly, (i0 - 1) * CELL + 5.0, y, INSET, t): i0 -= 1
	while i0 <= i1 and not box_shade(b, lx, ly, i0 * CELL + 5.0, y, INSET, t): i0 += 1
	while i1 < NX - 1 and i1 >= i0 and box_shade(b, lx, ly, (i1 + 1) * CELL + 5.0, y, INSET, t): i1 += 1
	while i1 >= i0 and not box_shade(b, lx, ly, i1 * CELL + 5.0, y, INSET, t): i1 -= 1
	return Vector2i(i0, i1)

## La nuit : retire les cases éclairées par la fenêtre claire b, sauf celles qu'une fenêtre sombre protège.
static func _fill_glow(g: PackedByteArray, s: Situation, b: Win) -> void:
	var r := GLOW + INSET
	var lx := b.x + b.w / 2
	var ly := b.y + b.h / 2
	for j in range(maxi(0, floori((b.y - r) / CELL)), mini(NY, ceili((b.y + b.h + r) / CELL))):
		var y := j * CELL + 5.0
		var i0 := maxi(0, floori((b.x - r) / CELL))
		var i1 := mini(NX - 1, ceili((b.x + b.w + r) / CELL))
		while i0 <= i1 and not _in_glow(b, i0 * CELL + 5.0, y, INSET): i0 += 1
		while i1 >= i0 and not _in_glow(b, i1 * CELL + 5.0, y, INSET): i1 -= 1
		if i0 > i1: continue
		var hidden: Array[Vector2i] = []
		for o in s.wins:
			if not o.light: hidden.append(_shadow_row(o, lx, ly, j, FAR))
		for i in range(i0, i1 + 1):
			var safe := false
			for h in hidden:
				if i >= h.x and i <= h.y: safe = true
			if not safe: g[j * NX + i] = 0

static func cell_of(x: float, y: float) -> int:
	return clampi(int(y / CELL), 0, NY - 1) * NX + clampi(int(x / CELL), 0, NX - 1)

static func cell_x(c: int) -> float: return c % NX * CELL + 5.0
@warning_ignore("integer_division")
static func cell_y(c: int) -> float: return c / NX * CELL + 5.0

## Distances en pas depuis les cases données, dans l'ombre seulement. -1 : hors d'atteinte.
static func flood(g: PackedByteArray, from: PackedInt32Array) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(NX * NY)
	d.fill(-1)
	var q := PackedInt32Array()
	for c in from:
		if d[c] < 0: d[c] = 0; q.append(c)
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		var n := d[c] + 1
		var x := c % NX
		if x > 0 and g[c - 1] and d[c - 1] < 0: d[c - 1] = n; q.append(c - 1)
		if x < NX - 1 and g[c + 1] and d[c + 1] < 0: d[c + 1] = n; q.append(c + 1)
		if c >= NX and g[c - NX] and d[c - NX] < 0: d[c - NX] = n; q.append(c - NX)
		if c < NX * (NY - 1) and g[c + NX] and d[c + NX] < 0: d[c + NX] = n; q.append(c + NX)
	return d

## Les neuf cases au centre de la sortie, si elle est ouverte.
static func exit_cells(s: Situation) -> PackedInt32Array:
	var o := PackedInt32Array()
	if not s.open: return o
	var m := s.exit.get_center()
	for j in range(-1, 2):
		for i in range(-1, 2): o.append(cell_of(m.x + i * CELL, m.y + j * CELL))
	return o

## Son instinct : parmi les cases sombres qu'elle peut atteindre, celle qui est la plus proche de la sortie, sans coller à la lumière.
static func rest(s: Situation, g: PackedByteArray, d: PackedInt32Array) -> int:
	var m := s.exit.get_center()
	var mx: float = m.x
	var my: float = m.y
	var b := -1
	var bd := 1e18
	for c in range(NX * 4, NX * (NY - 1)):
		if d[c] < 0: continue
		var x := c % NX
		if x < 1 or x > NX - 2 or not g[c - 1] or not g[c + 1] or not g[c - NX] or not g[c + NX]: continue
		var dx := x * CELL + 5.0 - mx
		@warning_ignore("integer_division")
		var dy := c / NX * CELL + 5.0 - my
		var e := dx * dx + dy * dy
		if e < bd: bd = e; b = c
	return b

static func _hit(ax: float, ay: float, aw: float, ah: float, bx: float, by: float, bw: float, bh: float, p: float) -> bool:
	return ax < bx + bw + p and bx < ax + aw + p and ay < by + bh + p and by < ay + ah + p

## Une fenêtre reste à l'écran, sans recouvrir une autre fenêtre, une faille ni une cellule.
static func legal(s: Situation, b: Win, x: float, y: float) -> bool:
	if x < 0 or y < TOP or x + b.w > W or y + b.h > H: return false
	for o in s.wins:
		if o != b and _hit(x, y, b.w, b.h, o.x, o.y, o.w, o.h, 4.0): return false
	for r: Rect2 in [s.start, s.exit]:
		if _hit(x, y, b.w, b.h, r.position.x, r.position.y, r.size.x, r.size.y, 6.0): return false
	for c in s.cells:
		if _hit(x, y, b.w, b.h, c.x - 34, c.y - 34, 68, 68, 0.0): return false
	return true
