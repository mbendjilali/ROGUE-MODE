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
const LIGHTS := ["notes", "alert", "anti", "clock", "glow"]      # clairs : quatre fenêtres, et les champignons. Le reste est sombre
const LAMP_MIN := Vector2(40, 76)
const LAMP_MAX := Vector2(1560, 860)

class Win:                               # une fenêtre, ou un arbre, un rocher, des champignons (round). Positions en double précision, d'où x et y séparés.
	var kind: String
	var x: float
	var y: float
	var w: float
	var h: float
	var t: float
	var fixed: bool
	var light: bool                      # claire : elle éclaire la nuit
	var round := false                   # disque inscrit dans le rectangle
	var glow := 0.0

class Door:                              # une faille par laquelle elle peut sortir
	var box: Rect2
	var side: String                     # l, r, t, b
	var to := -1                         # lieu de l'autre côté ; -1 : fin du niveau
	var secret := false                  # invisible tant qu'aucune ombre ne l'a couverte
	var guard := ""                      # gardée par des Sentinelles, tant qu'elle n'a pas l'objet qu'elles gardent
	var found := true

class Situation:
	var wins: Array[Win] = []
	var props: Array[Win] = []           # arbres, rochers, champignons : ils font de l'ombre et arrêtent les fenêtres
	var water: Array[PackedFloat64Array] = []      # x1, y1, x2, y2, demi-largeur : elle ne peut pas y passer
	var bridges: Array[Rect2] = []       # sauf ici
	var cells: Array[Vector2] = []
	var start: Rect2
	var from := ""                       # côté par lequel elle est entrée
	var exits: Array[Door] = []
	var shut: Array[Rect2] = []          # portes qui ne servent qu'à entrer, ou cadenassées : elles arrêtent les fenêtres, rien de plus
	var locked: Array[Rect2] = []        # parmi elles, celles qui attendent une clé
	var lamp_x: float
	var lamp_y: float
	var can_move_lamp: bool
	var beam: bool
	var can_night: bool                  # la lampe a un interrupteur
	var night := false
	var open := true

	## side : côté par lequel elle entre. items : les objets qu'elle a, {root = true}.
	func _init(l: Dictionary, side := "", items := {}) -> void:
		for d: Dictionary in l.wins:
			var b := Win.new()
			b.kind = d.kind; b.x = d.x; b.y = d.y; b.w = d.w; b.h = d.h; b.t = d.t; b.fixed = d.get("fixed", false)
			b.light = b.kind in LIGHTS
			wins.append(b)
		for c: Dictionary in l.cells: cells.append(Vector2(c.x, c.y))
		for d: Dictionary in l.get("props", []):
			var b := Win.new()
			b.kind = d.kind; b.round = true; b.fixed = true; b.light = b.kind in LIGHTS
			b.x = d.x - d.r; b.y = d.y - d.r; b.w = d.r * 2; b.h = d.r * 2; b.t = d.t
			props.append(b)
		for a: Array in l.get("water", []): water.append(PackedFloat64Array(a))
		for d: Dictionary in l.get("bridges", []): bridges.append(_rect(d))
		if l.has("doors"):
			from = side if l.doors.has(side) else l.entry
			for k: String in l.doors:
				var d: Dictionary = l.doors[k]
				if k == from: start = _rect(d); continue
				var barred: bool = d.has("lock") and not items.has(d.lock)
				if barred: locked.append(_rect(d))
				if barred or d.get("closed", false): shut.append(_rect(d)); continue
				_add_exit(d, k)
		else:
			start = _rect(l.start)
			_add_exit(l.exit, l.exit.e)
		lamp_x = l.lamp.x; lamp_y = l.lamp.y
		can_move_lamp = l.get("move", false); beam = l.get("beam", false); can_night = l.get("night", false)

	static func _rect(d: Dictionary) -> Rect2: return Rect2(d.x, d.y, d.w, d.h)

	func _add_exit(d: Dictionary, k: String) -> void:
		var e := Door.new()
		e.box = _rect(d); e.side = k; e.to = d.get("to", -1); e.secret = d.get("secret", false); e.found = not e.secret; e.guard = d.get("guard", "")
		exits.append(e)

	## La sortie visible la plus proche.
	func nearest(x: float, y: float) -> Door:
		var best: Door = null
		var bd := 1e18
		for e in exits:
			var m := e.box.get_center()
			var d := (m.x - x) * (m.x - x) + (m.y - y) * (m.y - y)
			if e.found and d < bd: bd = d; best = e
		return best

## Le segment entre le point et son image à la hauteur de la fenêtre la touche-t-il ? m : marge vers l'intérieur.
## t : hauteur de la fenêtre, la sienne si rien n'est précisé.
static func box_shade(b: Win, lx: float, ly: float, px: float, py: float, m: float, t := -1.0) -> bool:
	var a := 1.0 / (1.0 + (b.t if t < 0.0 else t))
	if b.round: return _disc_shade(b, a, lx, ly, px, py, m)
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

## Même question pour un disque : le point du segment le plus proche du centre est-il dedans ?
static func _disc_shade(b: Win, a: float, lx: float, ly: float, px: float, py: float, m: float) -> bool:
	var r := b.w / 2 - m
	if r <= 0.0: return false
	var cx := b.x + b.w / 2 - lx
	var cy := b.y + b.h / 2 - ly
	var dx := px - lx
	var dy := py - ly
	var n := dx * dx + dy * dy
	var u := 1.0 if n < 1e-9 else minf(1.0, maxf(a, (cx * dx + cy * dy) / n))
	dx = dx * u - cx; dy = dy * u - cy
	return dx * dx + dy * dy <= r * r

static func within(r: Rect2, x: float, y: float) -> bool:
	return x > r.position.x and y > r.position.y and x < r.end.x and y < r.end.y

static func under(b: Win, x: float, y: float) -> bool:
	return x > b.x and y > b.y and x < b.x + b.w and y < b.y + b.h

## La nuit : le point est-il éclairé par une fenêtre claire ? Sa lumière part de son centre, seule une fenêtre sombre l'arrête.
static func glowing(s: Situation, x: float, y: float, m: float) -> bool:
	for all: Array[Win] in [s.wins, s.props]:
		for b in all:
			if b.light and _in_glow(b, x, y, m) and not _hidden(s, b, x, y, m): return true
	return false

static func _hidden(s: Situation, b: Win, x: float, y: float, m: float) -> bool:
	for all: Array[Win] in [s.wins, s.props]:
		for o in all:
			if not o.light and box_shade(o, b.x + b.w / 2, b.y + b.h / 2, x, y, m, FAR): return true
	return false

static func _in_glow(b: Win, x: float, y: float, m: float) -> bool:
	if b.round:
		var ex := x - b.x - b.w / 2
		var ey := y - b.y - b.h / 2
		return ex * ex + ey * ey < (GLOW + m + b.w / 2) * (GLOW + m + b.w / 2)
	var dx := maxf(maxf(b.x - x, x - b.x - b.w), 0.0)
	var dy := maxf(maxf(b.y - y, y - b.y - b.h), 0.0)
	return dx * dx + dy * dy < (GLOW + m) * (GLOW + m)

static func shaded(s: Situation, x: float, y: float, m: float) -> bool:
	if s.night: return not glowing(s, x, y, m)
	for b in s.wins:
		if box_shade(b, s.lamp_x, s.lamp_y, x, y, m): return true
	for b in s.props:
		if box_shade(b, s.lamp_x, s.lamp_y, x, y, m): return true
	return false

## Dans l'eau, l'encre se perdrait : même à l'ombre, elle n'y va pas.
static func wet(s: Situation, x: float, y: float) -> bool:
	for a in s.water:
		var vx := a[2] - a[0]
		var vy := a[3] - a[1]
		var n := vx * vx + vy * vy
		var u := 0.0 if n < 1e-9 else minf(1.0, maxf(0.0, ((x - a[0]) * vx + (y - a[1]) * vy) / n))
		var dx := x - a[0] - vx * u
		var dy := y - a[1] - vy * u
		if dx * dx + dy * dy < a[4] * a[4]:
			for r in s.bridges:
				if within(r, x, y): return false
			return true
	return false

## Là où elle peut aller : à l'ombre et au sec.
static func walk(s: Situation, x: float, y: float, m := INSET) -> bool: return dark(s, x, y, m) and not wet(s, x, y)

## Les cellules solaires alimentent la sortie : une seule sans lumière, et la faille se referme.
static func lit(s: Situation, c: Vector2) -> bool: return not shaded(s, c.x, c.y, -4.0)

static func dark(s: Situation, x: float, y: float, m := INSET) -> bool:
	if within(s.start, x, y): return true
	if s.open:
		for e in s.exits:
			if e.found and within(e.box, x, y): return true
	return shaded(s, x, y, m)

## Une faille cachée apparaît dès qu'une ombre la couvre.
static func seek(s: Situation) -> Door:
	for e in s.exits:
		if e.found: continue
		var m := e.box.get_center()
		if shaded(s, m.x, m.y, 0.0): e.found = true; return e
	return null

static func shade_grid(s: Situation) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(NX * NY)
	s.open = true
	for c in s.cells:
		if not lit(s, c): s.open = false
	if s.night:
		g.fill(1)
		for all: Array[Win] in [s.wins, s.props]:
			for b in all:
				if b.light: _fill_glow(g, s, b)
	else:
		for b in s.wins: _fill_shadow(g, b, s.lamp_x, s.lamp_y)
		for b in s.props: _fill_shadow(g, b, s.lamp_x, s.lamp_y)
	_fill_rect(g, s.start)
	if s.open:
		for e in s.exits:
			if e.found: _fill_rect(g, e.box)
	for a in s.water:
		var r := a[4]
		for j in range(maxi(0, floori((minf(a[1], a[3]) - r) / CELL)), mini(NY, ceili((maxf(a[1], a[3]) + r) / CELL))):
			for i in range(maxi(0, floori((minf(a[0], a[2]) - r) / CELL)), mini(NX, ceili((maxf(a[0], a[2]) + r) / CELL))):
				if g[j * NX + i] and wet(s, i * CELL + 5.0, j * CELL + 5.0): g[j * NX + i] = 0
	return g

static func _fill_rect(g: PackedByteArray, r: Rect2) -> void:
	for j in range(maxi(0, int(r.position.y / CELL) - 1), mini(NY, int(r.end.y / CELL) + 1)):
		for i in range(maxi(0, int(r.position.x / CELL) - 1), mini(NX, int(r.end.x / CELL) + 1)):
			if within(r, i * CELL + 5, j * CELL + 5): g[j * NX + i] = 1

## Sur une ligne, l'ombre d'une fenêtre est un seul intervalle : on le calcule au lieu de tester les 160 cases.
## Ses deux bouts sont ensuite ajustés avec le test exact.
static func _fill_shadow(g: PackedByteArray, b: Win, lx: float, ly: float) -> void:
	var j0 := 0
	var j1 := NY
	if b.round:                          # l'ombre d'un disque tient entre lui et son agrandissement
		var far := ly + (b.y - ly) * (1.0 + b.t)
		j0 = maxi(0, floori(minf(b.y, far) / CELL))
		j1 = mini(NY, ceili(maxf(b.y + b.h, far + b.h * (1.0 + b.t)) / CELL))
	for j in range(j0, j1):
		var r := _shadow_row(b, lx, ly, j, b.t)
		for k in range(j * NX + r.x, j * NX + r.y + 1): g[k] = 1

## Première et dernière case à l'ombre de b sur la ligne j ; la première après la dernière s'il n'y en a pas.
static func _shadow_row(b: Win, lx: float, ly: float, j: int, t: float, lo := 0, hi := NX - 1) -> Vector2i:
	if b.round:                          # l'ombre tient entre le disque et son agrandissement ; on avance des deux côtés jusqu'à elle
		var k := 1.0 + t
		var v := j * CELL + 5.0
		if v < minf(b.y, ly + (b.y - ly) * k) or v > maxf(b.y + b.h, ly + (b.y + b.h - ly) * k): return Vector2i(0, -1)
		lo = maxi(lo, floori(minf(b.x, lx + (b.x - lx) * k) / CELL))
		hi = mini(hi, ceili(maxf(b.x + b.w, lx + (b.x + b.w - lx) * k) / CELL))
		while lo <= hi and not box_shade(b, lx, ly, lo * CELL + 5.0, v, INSET, t): lo += 1
		while hi >= lo and not box_shade(b, lx, ly, hi * CELL + 5.0, v, INSET, t): hi -= 1
		return Vector2i(lo, hi)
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
	var near: Array[Win] = []            # seules les choses sombres assez proches comptent
	for all: Array[Win] in [s.wins, s.props]:
		for o in all:
			if not o.light and _hit(b.x, b.y, b.w, b.h, o.x, o.y, o.w, o.h, r): near.append(o)
	for j in range(maxi(0, floori((b.y - r) / CELL)), mini(NY, ceili((b.y + b.h + r) / CELL))):
		var y := j * CELL + 5.0
		var i0 := maxi(0, floori((b.x - r) / CELL))
		var i1 := mini(NX - 1, ceili((b.x + b.w + r) / CELL))
		if b.round:                      # déjà tout près du bord du disque
			var half := (r + b.w / 2) * (r + b.w / 2) - (y - ly) * (y - ly)
			if half <= 0.0: continue
			i0 = maxi(i0, floori((lx - sqrt(half)) / CELL) - 1)
			i1 = mini(i1, ceili((lx + sqrt(half)) / CELL))
		while i0 <= i1 and not _in_glow(b, i0 * CELL + 5.0, y, INSET): i0 += 1
		while i1 >= i0 and not _in_glow(b, i1 * CELL + 5.0, y, INSET): i1 -= 1
		if i0 > i1: continue
		var hidden: Array[Vector2i] = []
		for o in near: hidden.append(_shadow_row(o, lx, ly, j, FAR, i0, i1))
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

## Les neuf cases au centre d'une faille.
static func door_cells(e: Door) -> PackedInt32Array:
	var o := PackedInt32Array()
	var m := e.box.get_center()
	for j in range(-1, 2):
		for i in range(-1, 2): o.append(cell_of(m.x + i * CELL, m.y + j * CELL))
	return o

## Celles de chaque sortie visible, si elles sont ouvertes.
static func exit_cells(s: Situation) -> PackedInt32Array:
	var o := PackedInt32Array()
	if not s.open: return o
	for e in s.exits:
		if e.found: o.append_array(door_cells(e))
	return o

## Son instinct : parmi les cases sombres qu'elle peut atteindre, celle qui est la plus proche d'une sortie, sans coller à la lumière.
static func rest(s: Situation, g: PackedByteArray, d: PackedInt32Array) -> int:
	var ends := PackedFloat64Array()
	for e in s.exits:
		if e.found: ends.append(e.box.position.x + e.box.size.x / 2); ends.append(e.box.position.y + e.box.size.y / 2)
	var b := -1
	var bd := 1e18
	for c in range(NX * 4, NX * (NY - 1)):
		if d[c] < 0: continue
		var x := c % NX
		if x < 1 or x > NX - 2 or not g[c - 1] or not g[c + 1] or not g[c - NX] or not g[c + NX]: continue
		@warning_ignore("integer_division")
		var py := c / NX * CELL + 5.0
		for i in range(0, ends.size(), 2):
			var dx := x * CELL + 5.0 - ends[i]
			var dy := py - ends[i + 1]
			var e := dx * dx + dy * dy
			if e < bd: bd = e; b = c
	return b

static func _hit(ax: float, ay: float, aw: float, ah: float, bx: float, by: float, bw: float, bh: float, p: float) -> bool:
	return ax < bx + bw + p and bx < ax + aw + p and ay < by + bh + p and by < ay + ah + p

## Une fenêtre reste à l'écran, sans recouvrir une autre fenêtre, une faille, un arbre ni une cellule.
static func legal(s: Situation, b: Win, x: float, y: float) -> bool:
	if x < 0 or y < TOP or x + b.w > W or y + b.h > H: return false
	for o in s.wins:
		if o != b and _hit(x, y, b.w, b.h, o.x, o.y, o.w, o.h, 4.0): return false
	if _on_door(b, x, y, s.start): return false
	for r in s.shut:
		if _on_door(b, x, y, r): return false
	for e in s.exits:
		if not e.secret and _on_door(b, x, y, e.box): return false
	for o in s.props:
		var r := o.w / 2 + 2.0
		var dx := maxf(maxf(x - o.x - o.w / 2, o.x + o.w / 2 - x - b.w), 0.0)
		var dy := maxf(maxf(y - o.y - o.h / 2, o.y + o.h / 2 - y - b.h), 0.0)
		if dx * dx + dy * dy < r * r: return false
	for c in s.cells:
		if _hit(x, y, b.w, b.h, c.x - 34, c.y - 34, 68, 68, 0.0): return false
	return true

static func _on_door(b: Win, x: float, y: float, r: Rect2) -> bool:
	return _hit(x, y, b.w, b.h, r.position.x, r.position.y, r.size.x, r.size.y, 6.0)
