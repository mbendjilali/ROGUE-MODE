extends "res://board.gd"
## Le sol de la clairière, sans aucun matériel : de la mousse, un sentier, et les fils des arbres qui courent dans la terre.
## Même principe que board.gd, deux passages (les couleurs, puis ce qui vit). À droite de la carte, les couronnes : l'arbre du jeu, trait pour trait.

const Carte := preload("carte.gd")
const SHEET := Vector2(3750, 1700)         # la carte, puis les couronnes
const MOSS := [Color("#3c7a54"), Color("#4a8c58"), Color("#5fa05a"), Color("#326a52")]
const EARTH := [Color("#b08a58"), Color("#c49c66"), Color("#96734c")]

static func crown_at(i: int) -> Vector2: return Vector2(2400 + 100 + (i % 6) * 190, 100 + (i / 6) * 190)

func _draw() -> void:
	_units(); _r.seed = 31
	if not is_map: _moss()
	_threads()
	if not is_map: _litter()
	var all := Carte.TREES.map(func(t: Array) -> Array: return [t[4], t[6]]) + Carte.BUSHES.map(func(b: Array) -> Array: return [b[1] * 1.7, b[2]])
	for i in all.size():
		var s := i * 100                     # la même graine aux deux passages, choisie pour sa couleur
		while true:
			_r.seed = s
			if _r.randi_range(0, 3) == all[i][1]: break
			s += 1
		_r.seed = s; _tree(crown_at(i), minf(all[i][0], 88))

func _moss() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), MOSS[0])
	for i in 2600:                           # des plaques, faites de touffes
		var p := Vector2(_r.randf() * Carte.SIZE.x, _r.randf() * Carte.SIZE.y); var c: Color = MOSS[_r.randi_range(0, 3)]
		for k in 9: _dot(p + Vector2(_r.randfn(0, 26), _r.randfn(0, 15)), _r.randi_range(1, 4), _r.randi_range(1, 2), c)
	for x in range(0, int(Carte.SIZE.x), 3): for y in range(400, 1500, 3):      # le sentier, usé au milieu, mangé par la mousse au bord
		var p := Vector2(x, y); var d := Carte.on_path(p - Carte.HERE) if _by_path(p) else 99.0
		if d < 25 + 9 * _r.randf() - 5 * sin(x * .05) * cos(y * .043): _dot(p, 1, 1, EARTH[2] if d > 22 else EARTH[1] if _r.randf() < .3 else EARTH[0])

func _by_path(p: Vector2) -> bool:
	var q := p - Carte.HERE
	for i in Carte.PATH.size() - 1: if Rect2(Carte.PATH[i], Vector2.ZERO).expand(Carte.PATH[i + 1]).grow(40).has_point(q): return true
	return false

## Les racines : de chaque tronc partent des fils de couleur. Certains vont jusqu'à l'arbre voisin, et un signal y court.
func _threads() -> void:
	for i in Carte.TREES.size():
		var t: Array = Carte.TREES[i]; var c: Vector2 = t[0] + Carte.HERE; var near: Array = []
		for j in Carte.TREES.size(): if j != i and (Carte.TREES[j][0] as Vector2).distance_to(t[0]) < 330: near.append(Carte.TREES[j][0] + Carte.HERE)
		for k in 9:
			var a := k * TAU / 9 + _r.randf_range(-.25, .25); var far: float = _r.randf_range(1.9, 3.6) * t[1]; var bend := _r.randf_range(-.9, .9)
			var to := c + Vector2.from_angle(a) * far; var linked := k < near.size() and k < 3
			if linked: to = near[k]
			var side := c.direction_to(to).orthogonal() * bend * far * (.5 if linked else .35); var line := PackedVector2Array()
			for s in 15: var u := s / 14.0; line.append(c.lerp(to, u) + side * sin(u * PI) + Vector2(_r.randf_range(-2, 2), _r.randf_range(-2, 2)))
			var n := 4 if linked else 5
			for q in n:
				var o := _beside(line, (q - (n - 1) / 2.0) * 3.4); var tint: Color = WIRES[(i + k + q) % WIRES.size()].lerp(Color("#7a5636"), .45); var lively := _r.randf() < .45
				if is_map:
					if not linked or not lively: continue
					var at := .03; var cols := PackedColorArray()
					for s in o.size(): at += o[s].distance_to(o[s - 1]) / 2400 if s else 0.0; cols.append(Color(at, .22, 0))
					draw_polyline_colors(o, cols, -1)
				else:
					var keep := o if linked else o.slice(0, 15 - q * 2)      # les bouts s'effilochent
					draw_polyline(keep, tint * (1.15 - .13 * absf(q - 1.5)), -1)

func _litter() -> void:
	for i in 900:
		var p := Vector2(_r.randf() * Carte.SIZE.x, _r.randf() * Carte.SIZE.y); var d := Carte.on_path(p - Carte.HERE); var what := _r.randf()
		if d < 40: if what < .3: _dot(p, 2, 1, Color("#d8c49a")); continue
		if what < .5: _dot(p, 2, 1, [Color("#d8904a"), Color("#c0643c"), Color("#e0b860")][i % 3])      # des feuilles : des bouts de fil tombés
		elif what < .62: for q: Vector2 in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]: _dot(p + q, 1, 1, [Color("#f0e8ff"), Color("#ffb8d8"), Color("#ffe48a")][i % 3]); _dot(p, 1, 1, Color("#ffd050"))
	for l in world.lamps: for i in 14: var p := l.at + Vector2.from_angle(i * TAU / 14) * 34; draw_circle(p, 8, Color("#2c3434")); draw_circle(p - Vector2(2, 3), 5, Color("#4c5856"))
