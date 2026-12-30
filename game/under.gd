class_name Under
extends Node2D
## Sous la forêt, un étage plus bas : une ville de cartes et de puces, vue par les crevasses du sol. Peinte une seule fois, en deux
## moitiés côte à côte : les couleurs, puis ce que lit scene.gdshaderinc (rouge : hauteur ; vert : la circulation dans une rue, ou le
## numéro d'un immeuble ; bleu : ce qui luit). Un point vaut 3 unités, et l'image se répète. Décor : aucune règle n'en dépend.

const PT := 3.0
const SIZE := 640                          # côté de l'image, en points
const SPAN := SIZE * PT
const SLAB := .075                         # épaisseur du sol de la forêt, et profondeur de la ville : 1 = deux fois plus loin de l'œil
const DEEP := .72
const TALL := .40                          # le plus haut des immeubles
const EYE := Vector2(800, 700)             # le point de fuite, à l'écran : plus bas que le centre, on voit toujours la façade du fond
## Les crevasses : x, y, demi-largeur. À l'écart des arbres, des clôtures et des lampes : la lumière y serait illisible.
const CRACKS := [
	[[1655, 1700, 26], [1662, 1790, 38], [1656, 1900, 36], [1662, 2010, 40], [1690, 2090, 20]],
	[[2345, 1755, 14], [2420, 1850, 34], [2520, 1950, 40], [2560, 2060, 50], [2550, 2140, 40], [2570, 2200, 12]],
	[[2130, 1130, 24], [2220, 1090, 66], [2380, 1100, 106], [2560, 1100, 96], [2690, 1170, 110], [2740, 1290, 92], [2690, 1420, 62], [2650, 1470, 14]],
	[[930, 1090, 20], [1070, 1120, 88], [1220, 1130, 120], [1360, 1150, 96], [1400, 1300, 60], [1390, 1420, 14]],
	[[3080, 2370, 16], [3160, 2390, 56], [3270, 2380, 70], [3420, 2340, 84], [3520, 2420, 56], [3700, 2490, 52], [3860, 2470, 66], [3960, 2430, 22]],
	[[3900, 90, 24], [3950, 190, 82], [4000, 300, 80], [4070, 430, 40], [4220, 560, 74], [4400, 500, 60], [4500, 430, 18]]]
const DARK := [Color("#1d1440"), Color("#0f2c4c"), Color("#38163f"), Color("#0e3a3e"), Color("#28195a")]
const NEON := [Color("#ff8a3c"), Color("#38e0e8"), Color("#ff4f9a"), Color("#ffd257"), Color("#9a6bff"), Color("#6dffb0")]
const WORDS := ["RAM", "24H", "BAR", "NULL", "BYTES", "HOTEL", "EAT 0", "B&MO", "TILT", "REBOOT", "LOANS", "NOODLE"]
const FONT := preload("res://fonts/Jersey10.woff2")

@export var is_map := false
var roofs: Array = []                      # [rectangle en points, hauteur]
var _r := RandomNumberGenerator.new()

static var _edges := []
## Le contour de chaque crevasse, en lignes brisées.
static func edges() -> Array:
	if _edges: return _edges
	var r := RandomNumberGenerator.new(); r.seed = 7
	for c: Array in CRACKS:
		var left := PackedVector2Array(); var right := PackedVector2Array()
		for i in c.size() - 1:
			var a := Vector2(c[i][0], c[i][1]); var b := Vector2(c[i + 1][0], c[i + 1][1]); var side := a.direction_to(b).orthogonal(); var n := maxi(1, int(a.distance_to(b) / 34))
			for k in n:
				var u := k / float(n); var p := a.lerp(b, u); var w: float = lerpf(c[i][2], c[i + 1][2], u)
				left.append(((p + side * w * r.randf_range(.72, 1.05)) / 6).round() * 6); right.append(((p - side * w * r.randf_range(.72, 1.05)) / 6).round() * 6)
		right.reverse(); left.append_array(right); _edges.append(left)
	return _edges

func lay() -> void: _plan(); queue_redraw()

## Des pâtés de maisons, coupés en deux jusqu'à la bonne taille ; ce qui reste entre eux, ce sont les rues.
var _blocks: Array[Rect2i] = []
func _plan() -> void:
	_r.seed = 2019; _blocks = []; roofs = []
	_split(Rect2i(5, 5, SIZE - 10, SIZE - 10), 0)
	for b in _blocks: _lots(b)

func _split(b: Rect2i, deep: int) -> void:
	if maxi(b.size.x, b.size.y) < 84 or deep > 8: _blocks.append(b); return
	var gap := [15, 12, 10, 8, 7, 6, 6, 5, 5][deep] as int; var u := _r.randf_range(.36, .64)
	if b.size.x > b.size.y:
		var w := int(b.size.x * u); _split(Rect2i(b.position, Vector2i(w - gap / 2, b.size.y)), deep + 1); _split(Rect2i(b.position.x + w + gap / 2, b.position.y, b.size.x - w - gap / 2, b.size.y), deep + 1)
	else:
		var h := int(b.size.y * u); _split(Rect2i(b.position, Vector2i(b.size.x, h - gap / 2)), deep + 1); _split(Rect2i(b.position.x, b.position.y + h + gap / 2, b.size.x, b.size.y - h - gap / 2), deep + 1)

func _lots(b: Rect2i) -> void:
	if mini(b.size.x, b.size.y) < 14: return
	if maxi(b.size.x, b.size.y) > 34 or _r.randf() < .30 and maxi(b.size.x, b.size.y) > 22:
		var u := _r.randf_range(.38, .62)
		if b.size.x > b.size.y: var w := int(b.size.x * u); _lots(Rect2i(b.position, Vector2i(w - 1, b.size.y))); _lots(Rect2i(b.position.x + w + 1, b.position.y, b.size.x - w - 1, b.size.y))
		else: var h := int(b.size.y * u); _lots(Rect2i(b.position, Vector2i(b.size.x, h - 1))); _lots(Rect2i(b.position.x, b.position.y + h + 1, b.size.x, b.size.y - h - 1))
		return
	roofs.append([b, clampf(pow(_r.randf(), 1.5) * .85 + .15, 0, 1)])

func _box(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	if roofs.is_empty(): return
	_r.seed = 77
	_box(0, 0, SIZE, SIZE, Color(0, 0, 0) if is_map else Color("#170f26"))
	if not is_map:                         # les rues : une lueur orange ou rose qui monte des enseignes
		for i in 210:
			var c: Color = NEON[_r.randi_range(0, 3)]; var p := Vector2(_r.randf() * SIZE, _r.randf() * SIZE); var r := _r.randf_range(10, 34)
			for k in 4: draw_circle(p, r * (1 - k * .22), Color(c, .11))
	_r.seed = 78
	for y in range(3, SIZE, 7):            # des lampadaires, un peu partout ; les immeubles les couvrent
		for x in range(3, SIZE, 7):
			if _r.randf() < .5: continue
			_box(x, y, 1, 1, Color(0, 0, .9) if is_map else NEON[[0, 0, 3, 1][_r.randi_range(0, 3)]])
	for b in _blocks:                      # la circulation, tout autour de chaque pâté
		var r := Rect2(b).grow(2); var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]; var far := 0.0
		if not is_map: continue
		for i in 4:
			var d: float = (c[i] as Vector2).distance_to(c[i + 1]); var steps := maxi(1, int(d / 40))
			for k in steps:
				var a: Vector2 = (c[i] as Vector2).lerp(c[i + 1], k / float(steps)); var e: Vector2 = (c[i] as Vector2).lerp(c[i + 1], (k + 1.0) / steps)
				var f0 := fmod(far, 240) / 240; var f1 := f0 + d / steps / 240; far += d / steps
				draw_polyline_colors([a, e], [Color(0, .1 + .8 * minf(f0, 1), .2), Color(0, .1 + .8 * minf(f1, 1), .2)], 1)
	for i in roofs.size(): _r.seed = 900 + i; _roof(roofs[i][0], roofs[i][1], i)

func _roof(b: Rect2i, h: float, i: int) -> void:
	var x := b.position.x; var y := b.position.y; var w := b.size.x; var t := b.size.y; var id := .1 + .8 * fposmod(i * .618, 1.0)
	var what := _r.randf(); var c: Color = DARK[_r.randi_range(0, 4)].lightened(.04 + .10 * h); var hot: Color = NEON[_r.randi_range(0, 5)]
	if what < .16 and absi(w - t) < 12:    # un condensateur : une tour ronde
		var r := mini(w, t) / 2.0; var p := Vector2(x + w / 2.0, y + t / 2.0)
		if is_map: draw_circle(p, r, Color(h, id, 0)); draw_circle(p, r * .3, Color(h, id, .8)); return
		draw_circle(p, r, c.lightened(.25)); draw_circle(p, r - 2, c); draw_arc(p, r - 3, .3, 1.7, 9, c.lightened(.5), 1); draw_circle(p, r * .3, hot)
		return
	if is_map: _box(x, y, w, t, Color(h, id, 0))
	else: _box(x, y, w, t, c.lightened(.22)); _box(x + 1, y + 1, w - 2, t - 2, c)
	if what < .34:                         # un radiateur, en lames
		if not is_map: for k in range(3, w - 3, 3): _box(x + k, y + 3, 1, t - 6, c.lightened(.35))
		return
	if what < .70 and w > 18 and t > 12:   # une enseigne
		var s: String = WORDS[_r.randi_range(0, WORDS.size() - 1)]; var wide := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		if wide + 6 < w:
			var q := Vector2(x + int((w - wide) / 2.0), y + int(t / 2.0) + 3)
			if not is_map: _box(q.x - 3, q.y - 9, wide + 5, 12, Color("#120b1e")); draw_rect(Rect2(q.x - 2.5, q.y - 8.5, wide + 4, 11), hot, false, 1)
			else: draw_rect(Rect2(q.x - 2.5, q.y - 8.5, wide + 4, 11), Color(h, id, 1), false, 1)
			draw_string(FONT, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(h, id, 1) if is_map else hot.lightened(.35))
			return
	for k in _r.randi_range(1, 4):         # du bazar : ventilations, trappes, verrières allumées
		var s := Vector2(_r.randi_range(3, 7), _r.randi_range(3, 6)); var p := Vector2(x + _r.randi_range(2, maxi(2, w - 9)), y + _r.randi_range(2, maxi(2, t - 8))); var lit := _r.randf() < .4
		if is_map: _box(p.x, p.y, s.x, s.y, Color(minf(h + .05, 1), id, .7 if lit else 0.0))
		else: _box(p.x, p.y, s.x, s.y, hot if lit else c.darkened(.35)); if not lit: _box(p.x, p.y, s.x, 1, c.lightened(.4))
	if _r.randf() < .35: _box(x + w / 2, y + t / 2, 1, 1, Color(minf(h + .12, 1), id, 1) if is_map else Color("#ff3b30"))      # un feu d'antenne

## Les bricoleurs : sur les toits qu'on voit par une crevasse, et pendus à son bord par un fil. x, y (étage du dessous), profondeur, numéro (négatif : pendu).
func hands() -> Array[Vector4]:
	var o: Array[Vector4] = []; _r.seed = 5
	for c: Array in CRACKS:
		for q: Array in c.slice(1, -1):
			var at := Vector2(q[0], q[1]); var best := INF; var pick := Vector4.ZERO
			for f: Array in roofs:
				var h := DEEP - float(f[1]) * TALL; var p := (Vector2((f[0] as Rect2i).position) + Vector2(f[0].size) * Vector2(.5, .72)) * PT; var want := at - Vector2(0, EYE.y - 468) * h
				p += ((want - p) / SPAN).round() * SPAN
				var far := p.distance_to(want) + 200 * h + _r.randf() * 60
				if far < best: best = far; pick = Vector4(p.x, p.y, h, o.size() + 1)
			o.append(pick)
	for poly: PackedVector2Array in edges():
		for i in range(6, poly.size() - 6, 11):
			var p := poly[i]; var inside := p + Vector2(0, 26)
			if Geometry2D.is_point_in_polygon(inside, poly): o.append(Vector4(p.x, p.y + 9, _r.randf_range(.17, .30), -(o.size() + 1.0)))
	return o
