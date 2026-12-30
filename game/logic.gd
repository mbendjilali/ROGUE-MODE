class_name Logic
## La règle de l'ombre, sans affichage. Écran logique 1600 x 900.
## Une fenêtre projette l'ombre comprise entre elle et son agrandissement 1 + t vu de la lampe.
## tools/knots.js, qui cherche et vérifie les puzzles, applique les mêmes règles : changer l'un oblige à changer l'autre.

const TOP := 36
const CELL := 10
const INSET := 9.0                       # deux ombres ne communiquent que si elles se recouvrent vraiment. Ne pas réduire.

class Win:                               # une fenêtre, ou un composant (round). Positions en double précision, d'où x et y séparés.
	var kind: String
	var x: float
	var y: float
	var w: float
	var h: float
	var t: float
	var round := false                   # disque inscrit dans le rectangle
	var glow := 0.0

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

static func under(b: Win, x: float, y: float) -> bool: return x > b.x and y > b.y and x < b.x + b.w and y < b.y + b.h

## Sur la ligne de cases j, l'ombre d'une fenêtre est un seul intervalle : on le calcule au lieu de tester chaque case.
## Ses deux bouts sont ensuite ajustés avec le test exact. Rend la première et la dernière case, entre lo et hi ;
## la première après la dernière s'il n'y en a pas.
static func shadow_row(b: Win, lx: float, ly: float, j: int, t: float, lo: int, hi: int) -> Vector2i:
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
	var i0 := clampi(ceili((lx + (x0 / c if x0 >= 0.0 else x0 / a) - 5.0) / CELL), lo, hi + 1)
	var i1 := clampi(floori((lx + (x1 / a if x1 >= 0.0 else x1 / c) - 5.0) / CELL), lo - 1, hi)
	while i0 > lo and box_shade(b, lx, ly, (i0 - 1) * CELL + 5.0, y, INSET, t): i0 -= 1
	while i0 <= i1 and not box_shade(b, lx, ly, i0 * CELL + 5.0, y, INSET, t): i0 += 1
	while i1 < hi and i1 >= i0 and box_shade(b, lx, ly, (i1 + 1) * CELL + 5.0, y, INSET, t): i1 += 1
	while i1 >= i0 and not box_shade(b, lx, ly, i1 * CELL + 5.0, y, INSET, t): i1 -= 1
	return Vector2i(i0, i1)

## Deux rectangles se touchent-ils, à p près ?
static func hit(ax: float, ay: float, aw: float, ah: float, bx: float, by: float, bw: float, bh: float, p: float) -> bool:
	return ax < bx + bw + p and bx < ax + aw + p and ay < by + bh + p and by < ay + ah + p
