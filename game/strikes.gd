class_name Strikes
## Les attaques, peintes image par image au démarrage, en points de 3 unités, puis posées à chaque coup dans le sens de la frappe. Une
## ligne par dessin. Le Gatekeeper : la patte-lame de sa rafale (LANCE), le choc (HIT), la marque qui refroidit au sol (SCAR), son cadre
## qui éclate (BOOM, et LAND quand il retombe), l'air qu'il écrase en chargeant (BOW). Elle : le coup dans le dos et la riposte
## (THRUST), le coup chargé (WAVE). Et son épée, un curseur de souris volé, peinte dans 32 directions et trois tailles (BLADES).

const PT := 3
const LANCE := Vector2i(96, 26)
const HIT := Vector2i(46, 46)
const SCAR := Vector2i(24, 24)
const THRUST := Vector2i(74, 24)
const WAVE := Vector2i(98, 46)
const BOOM := Vector2i(196, 184)
const LAND := Vector2i(130, 124)
const BOW := Vector2i(44, 78)
const ROWS := [0, 26, 72, 96, 120, 166, 350, 474]      # où commence chaque ligne, dans l'ordre ci-dessus
const OFF := [-.62, .48, -.15, .74, -.44, .20, .60, -.76, .34, -.30, .70, 0.0]      # où tombe chaque coup, en travers du couloir
const FAR := [.90, 1.0, .74, .86, .98, .66, .92, .80, 1.0, .70, .94, 1.02]           # …et à quelle distance
const INK := Color("#1a0f16")
const HOT := [Color("#fffdf2"), Color("#ffe27a"), Color("#ffab3d"), Color("#e2562f"), Color("#7d2440")]
const COLD := [Color("#ffffff"), Color("#c9f4ff"), Color("#5cc8ff"), Color("#2b6bff"), Color("#2a2f9c")]      # les siennes
const POINTER := [Vector2(0, 0), Vector2(0, 17), Vector2(4, 13), Vector2(7, 20), Vector2(10, 19), Vector2(7, 12), Vector2(12, 12)]
const POINTS_TO := -1.982                # où regarde la pointe de ce dessin
const TURNS := 32
const BLADES := [[2.1, 17, 0], [2.85, 23, 34], [3.6, 28, 80]]      # taille, demi-case, début de la ligne
static var _sheet: ImageTexture
static var _blades: ImageTexture
static var _blade_image: Image
static var _image: Image
static var _task := -1

## Dans un fil à part, au lancement : un tiers de seconde.
static func warm() -> void: if _image == null and _task < 0: _task = WorkerThreadPool.add_task(func() -> void: _blade_image = _forge(); _image = _paint())

static func sheet() -> ImageTexture:
	if _sheet == null:
		if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		if _image == null: _blade_image = _forge(); _image = _paint()
		_sheet = ImageTexture.create_from_image(_image); _image = null
		_blades = ImageTexture.create_from_image(_blade_image); _blade_image = null
	return _sheet

static func _paint() -> Image:
	var r := RandomNumberGenerator.new(); r.seed = 4
	var o := Image.create_empty(BOOM.x * 6, ROWS[7] + BOW.y, false, Image.FORMAT_RGBA8)
	for f in 4: _lance(o, Vector2i(f * LANCE.x, 0), f, r)
	for f in 6: _hit(o, Vector2i(f * HIT.x, LANCE.y), f, r)
	for f in 4: _scar(o, Vector2i(f * SCAR.x, LANCE.y + HIT.y), f)
	for f in 5: _thrust(o, Vector2i(f * THRUST.x, ROWS[3]), f, r)
	for f in 7: _wave(o, Vector2i(f * WAVE.x, ROWS[4]), f, r)
	for f in 6: _boom(o, Vector2i(f * BOOM.x, ROWS[5]), BOOM, Vector2(78, 71), f, r); _boom(o, Vector2i(f * LAND.x, ROWS[6]), LAND, Vector2(47.5, 43.5), f, r)
	for f in 3: _bow(o, Vector2i(f * BOW.x, ROWS[7]), f, r)
	o.resize(o.get_width() * PT, o.get_height() * PT, Image.INTERPOLATE_NEAREST)
	return o

## L'épée : le contour noir, l'arête blanche du côté qui tranche, le corps bleu pâle, le dos plus sombre.
static func _forge() -> Image:
	var o := Image.create_empty(TURNS * 56, 136, false, Image.FORMAT_RGBA8)
	for b: Array in BLADES:
		var k: float = b[0] / PT; var half: int = b[1]
		for n in TURNS:
			var turn := n * TAU / TURNS - POINTS_TO
			for y in half * 2: for x in half * 2:
				var p := (Vector2(x - half + .5, y - half + .5) / k).rotated(-turn); var d := INF; var edge := 0
				for i in POINTER.size():
					var e := p.distance_to(Geometry2D.get_closest_point_to_segment(p, POINTER[i], POINTER[(i + 1) % POINTER.size()]))
					if e < d: d = e; edge = i
				var inside := Geometry2D.is_point_in_polygon(p, PackedVector2Array(POINTER)); d *= k
				if not inside and d > .95: continue
				o.set_pixel(n * half * 2 + x, b[2] + y, INK if not inside else COLD[0] if edge == 0 and d < 1.5 else COLD[2] if p.x > p.y * .42 + 1.5 or edge in [3, 4, 5] else COLD[1])
	o.resize(o.get_width() * PT, o.get_height() * PT, Image.INTERPOLATE_NEAREST)
	return o

static func _put(o: Image, at: Vector2i, box: Vector2i, p: Vector2, c: Color) -> void: if p.x >= 0 and p.y >= 0 and p.x < box.x and p.y < box.y: o.set_pixelv(at + Vector2i(p), c)

## Un estoc : une aiguille blanche au cœur, bleue au bord, qui s'étire puis se casse en éclats.
static func _thrust(o: Image, at: Vector2i, f: int, r: RandomNumberGenerator) -> void:
	var mid := THRUST.y / 2.0; var from: int = [30, 6, 0, 14, 34][f]; var to: int = [70, 74, 74, 74, 74][f]
	for x in range(from, to):
		var k := (x - from) / float(to - from); var w: float = [3.5, 6.5, 5.0, 3.2, 1.6][f] * pow(sin(PI * pow(k, 1.7)), .8) + .4
		for y in range(-int(w) - 1, int(w) + 2):
			var d := absf(y) / w
			if d > 1.15 or f > 2 and ((x / 3 + y) % 3 == 0 or r.randf() < .16 * (f - 2)): continue
			_put(o, at, THRUST, Vector2(x, mid + y), COLD[clampi(int(d * 3.2) + maxi(0, f - 1), 0, 4)])
	for i in [3, 9, 12, 10, 7][f]:       # l'air fendu, de part et d'autre
		var y := mid + r.randf_range(-10, 10); var x := r.randi_range(4, 52); var long := r.randi_range(5, 15)
		for j in long: _put(o, at, THRUST, Vector2(x + j, y), COLD[mini(4, 1 + f / 2 + (1 if j < long / 2 else 0))])

## Le coup chargé : un croissant qui file devant elle et s'ouvre, avec tout ce qu'il arrache.
static func _wave(o: Image, at: Vector2i, f: int, r: RandomNumberGenerator) -> void:
	var mid := WAVE.y / 2.0 - .5; var front: float = [34, 62, 84, 93, 96, 97, 97][f]; var tall: float = [9, 16, 20, 21.5, 22, 22, 21][f]; var fat: float = [12, 19, 18, 13, 8, 5, 3][f]
	for y in range(-int(tall), int(tall) + 1):
		var u := y / tall; var nose := front - 19 * u * u - 5 * absf(u); var thick := fat * pow(1 - u * u, .55)
		for i in int(thick) + 2:
			var k := i / maxf(1, thick)
			if f > 3 and (i + y + 40) % 2 == 0 or f > 4 and r.randf() < .4: continue
			_put(o, at, WAVE, Vector2(nose - i, mid + y), COLD[clampi(int(k * 3.4) + (1 if f > 3 else 0), 0, 4)] if i > 0 else COLD[1 if f < 4 else 3])
		if absi(y) % 5 == 2 and f < 5:   # des stries derrière lui
			var long := r.randi_range(10, 34) - f * 3
			for i in maxi(0, long): if i % 7 < 5: _put(o, at, WAVE, Vector2(nose - thick - 3 - i, mid + y), COLD[mini(4, 2 + i * 3 / maxi(1, long))])
	for i in [2, 8, 14, 16, 14, 9, 5][f]:       # des blocs, comme au bord des failles
		var p := Vector2(r.randf_range(maxf(2, front - 58), front - 6), mid + r.randf_range(-tall, tall)); var w := r.randi_range(2, 6)
		for x in w: for y in 2: _put(o, at, WAVE, p + Vector2(x, y), [COLD[0], COLD[2], COLD[3], Color("#8c33d9")][i % 4])

## Son cadre atteint sa taille : le bord claque, blanc, puis se brise vers l'extérieur. Le milieu reste vide : on le voit, lui.
static func _boom(o: Image, at: Vector2i, box: Vector2i, h: Vector2, f: int, r: RandomNumberGenerator) -> void:
	var mid := Vector2(box) / 2 - Vector2(.5, .5); var out: float = [0, 2, 5, 9, 13, 16][f]; var fat: float = [3, 7, 6, 4, 3, 2][f]
	for side in 4:
		var flat := side % 2 == 0; var long := h.x if flat else h.y; var way := -1.0 if side < 2 else 1.0
		for s in range(-int(long + out), int(long + out) + 1):
			var jag: float = absf(sin(s * .37 + side * 2) + .6 * sin(s * .91 + side)) * [0, 5, 7, 6, 4, 3][f]
			if f > 2 and posmod(s + side * 5, 13) < [0, 0, 0, 4, 7, 9][f]: continue
			for d in int(fat + jag):
				if f > 3 and (d + s) % 2: continue
				var q := (h.y if flat else h.x) + out - fat * .5 + d
				_put(o, at, box, mid + (Vector2(s, way * q) if flat else Vector2(way * q, s)), HOT[clampi(int(d / maxf(1, fat + jag) * 2.6) + [0, 0, 1, 2, 3, 3][f], 0, 4)])
			if f < 3 and s % 2 == 0:       # la lumière du choc rentre un peu dans le cadre, en trame
				for d in range(1, [6, 11, 7][f]): if (s / 2 + d) % 2 == 0: _put(o, at, box, mid + (Vector2(s, way * (h.y - d)) if flat else Vector2(way * (h.x - d), s)), HOT[mini(4, 2 + d / 4)])
	for i in [0, 18, 34, 40, 34, 22][f]:       # des dalles arrachées
		var a := r.randf() * TAU; var e := Vector2.from_angle(a); var k := minf((h.x + out) / maxf(absf(e.x), .01), (h.y + out) / maxf(absf(e.y), .01)); var p := mid + e * (k + r.randf_range(-3, 4 + f * 1.4)); var w := r.randi_range(1, 4 if f < 4 else 2)
		for x in w: for y in w: _put(o, at, box, p + Vector2(x, y), HOT[1] if y == 0 and f < 4 else Color("#2b2f8f") if i % 2 else HOT[3])

## Quand il charge : l'air qu'il pousse devant lui, en deux lames.
static func _bow(o: Image, at: Vector2i, f: int, r: RandomNumberGenerator) -> void:
	var mid := BOW.y / 2.0 - .5
	for blade in 2: for y in range(-36, 37):
		var u := y / 36.0; var nose := 42 - blade * 12 - 24 * u * u - f % 2 * 2
		for i in int((7 - blade * 2) * (1 - .6 * absf(u))):
			if (i + y + f) % (4 - blade) == 0 and i > 1 or posmod(y + f * 5 + blade * 3, 11) < 2: continue
			_put(o, at, BOW, Vector2(nose - i, mid + y), HOT[clampi(i / 2 + blade, 0, 4)])
	for i in 8:
		var y := mid + r.randf_range(-36, 36); var x := r.randi_range(0, 16)
		for j in r.randi_range(5, 14): _put(o, at, BOW, Vector2(x + j, y), HOT[3])

## Demi-largeur de la patte à x : un fût doré, une rotule, puis une lame barbelée qui s'effile.
static func _wide(x: int) -> float:
	if x < 34: return 2.4 + (1.2 if x % 9 < 2 else 0.0)
	if x < 42: return sqrt(maxf(0, 25 - pow(x - 37.5, 2)))
	var k := (x - 42) / 53.0
	return 6.2 * pow(1 - k, .72) + (1.6 if (x - 42) % 13 < 3 and k < .75 else 0.0)

static func _lance(o: Image, at: Vector2i, f: int, r: RandomNumberGenerator) -> void:
	var mid := LANCE.y / 2
	for row in 9 + f * 3:                # l'air derrière elle : des traits de vitesse, de plus en plus courts
		var y := r.randi_range(2, LANCE.y - 3); var x := r.randi_range(4, 60); var long := r.randi_range(14, 34) - f * 4
		if f == 0: continue
		for i in long: if x + i < LANCE.x - 4: o.set_pixel(at.x + x + i, at.y + y, HOT[mini(4, f + (1 if i < long / 3 else 0))])
	for x in LANCE.x:
		var w: float = _wide(x) * [1.0, 1.0, .62, .3][f]
		for y in range(-mid, mid):
			var d := absf(y + .5)
			if d > w + 1.2: continue
			var c := INK
			if d <= w:
				if x < 34: c = Color("#ffdf8c") if y == -2 else Color("#c98a34") if y < 1 else Color("#7a4520")
				elif x < 42: c = Color("#6bf2d1") if Vector2(x - 37.5, y + .5).length() < 2 else Color("#6b6076") if y < 0 else Color("#38303f")
				else: c = Color("#fffdf2") if y == -1 or y < 0 and d > w - 1 else Color("#d9d3e2") if y < 0 else Color("#8a8098") if d < w - 1 else Color("#ffcc42")
			if f == 1: c = HOT[0] if d < w * .45 else HOT[1] if d <= w else HOT[2]
			elif f == 2:
				if x < 26 or (x + y) % 2 == 0 and x < 62: continue
				c = HOT[1] if d < w * .5 else HOT[2]
			elif f == 3:
				if x < 46 or (x + y) % 2 == 0 or r.randf() < .35: continue
				c = HOT[3]
			o.set_pixel(at.x + x, at.y + mid + y, c)

static func _hit(o: Image, at: Vector2i, f: int, r: RandomNumberGenerator) -> void:
	var mid := Vector2(HIT) / 2 - Vector2(.5, .5)
	for y in HIT.y: for x in HIT.x:
		var p := Vector2(x, y) - mid; var d := p.length(); var a := p.angle()
		var spike := pow(absf(cos(a * 4 + .5)), 7) * (1.0 if absi(int(roundf((a + .125) / PI * 4))) % 2 else .62)      # huit pointes, une longue, une courte
		var edge: float = [7 + 15 * spike, 9 + 13 * spike, 13 + 9 * spike, 16 + 6 * spike, 19.0, 21.0][f]
		var hole: float = [0.0, 0.0, 7.0 + 3 * spike, 12.0 + 3 * spike, 16.0, 19.5][f]
		if d > edge or d < hole: continue
		var k := (d - hole) / maxf(1, edge - hole); var dots := (x + y) % 2 == 0
		var c: Color = HOT[clampi([0, 0, 1, 2, 3, 4][f] + (1 if k > .72 else 0) - (1 if k < .25 and f > 1 else 0), 0, 4)]
		if f >= 3 and dots and k > .5 or f >= 4 and (dots or sin(a * 7 + f) < -.1): continue
		o.set_pixel(at.x + x, at.y + y, c)
	for i in [0, 5, 9, 12, 9, 6][f]:       # des éclats de sol
		var p := mid + Vector2.from_angle(r.randf() * TAU) * (7 + f * 3 + r.randf() * 3); var big := r.randi_range(1, 3 if f < 4 else 2)
		for y in big: for x in big: if Rect2i(Vector2i.ZERO, HIT).has_point(Vector2i(p) + Vector2i(x, y)): o.set_pixelv(at + Vector2i(p) + Vector2i(x, y), HOT[1] if x + y == 0 and f < 4 else Color("#2b2f8f") if i % 2 else HOT[3])

## Un trou, et des fissures en équerre comme les pistes du circuit. Elles rougeoient, puis s'éteignent.
static func _scar(o: Image, at: Vector2i, f: int) -> void:
	var mid := SCAR / 2; var glow: Color = [HOT[1], HOT[2], HOT[3], INK][f]
	for y in range(-3, 3): for x in range(-5, 5): if absi(x) + absi(y) * 1.4 < 5.5: o.set_pixelv(at + mid + Vector2i(x, y), INK)
	for i in 6:
		var p := Vector2(mid); var a := i * TAU / 6 + .4
		for n in 9:
			p += Vector2.from_angle(snappedf(a + (.7 if n in [4, 5, 6] else 0.0) * (1 if i % 2 else -1), PI / 4))
			if n > 2 and Rect2i(Vector2i.ZERO, SCAR).has_point(Vector2i(p)): o.set_pixelv(at + Vector2i(p), glow if n < 8 - f else INK)

# ---------- posées à l'écran ----------
static var base := Vector2.ZERO          # ce que la hauteur du sol ajoute à l'écran, voir arena.gd (_on)

## Un coup : p, la pointe ; a, son angle ; t, son âge ; big : le dernier ; near : le bord du corps, d'où la patte sort.
static func lance(on: CanvasItem, p: Vector2, a: float, t: float, near: float, k := 1.0) -> void:
	var f := 0 if t < .030 else 1 if t < .055 else 2 if t < .090 else 3
	if t > .13: return
	var skip := clampi(int((LANCE.x * PT * k - near) / PT / k), 0, LANCE.x - 20)
	on.draw_set_transform(base + p - Vector2.from_angle(a) * maxf(0, 1 - t / .024) * 70, a, Vector2(k, k * (-1 if absf(a) > PI / 2 else 1)))
	on.draw_texture_rect_region(sheet(), Rect2(Vector2((skip - LANCE.x) * PT, -LANCE.y * PT / 2.0), Vector2(LANCE.x - skip, LANCE.y) * PT), Rect2(Vector2(f * LANCE.x + skip, 0) * PT, Vector2(LANCE.x - skip, LANCE.y) * PT))
	on.draw_set_transform(base)

## Une image d'une ligne, posée à p, tournée de a. pin : le point de l'image qui tombe sur p, de 0 à 1.
static func _lay(on: CanvasItem, row: int, box: Vector2i, f: int, p: Vector2, a: float, pin: Vector2, k := 1.0, alpha := 1.0) -> void:
	on.draw_set_transform(p + base, a, Vector2(k, k))
	on.draw_texture_rect_region(sheet(), Rect2(-Vector2(box) * PT * pin, box * PT), Rect2(Vector2(f * box.x, ROWS[row]) * PT, box * PT), Color(1, 1, 1, alpha))
	on.draw_set_transform(base)

static func thrust(on: CanvasItem, p: Vector2, a: float, t: float) -> void: if t < .20: _lay(on, 3, THRUST, int(t / .04), p, a, Vector2(.18, .5))
static func wave(on: CanvasItem, p: Vector2, a: float, t: float) -> void: if t < .245: _lay(on, 4, WAVE, int(t / .035), p, a, Vector2(.08, .5))
static func boom(on: CanvasItem, p: Vector2, t: float, landing: bool) -> void: if t > .045 and t < .315: _lay(on, 6 if landing else 5, LAND if landing else BOOM, int((t - .045) / .045), p, 0, Vector2(.5, .5))
static func bow(on: CanvasItem, p: Vector2, a: float, t: float) -> void: _lay(on, 7, BOW, int(t / .05) % 3, p, a, Vector2(.75, .5))

## at : la pointe, exactement ; l'angle, lui, tombe sur la plus proche des 32 images.
static func blade(on: CanvasItem, at: Vector2, a: float, size: int, tint: Color) -> void:
	sheet(); var b: Array = BLADES[size]; var side: int = b[1] * 2 * PT
	on.draw_texture_rect_region(_blades, Rect2(at - Vector2(side, side) / 2, Vector2(side, side)), Rect2(posmod(roundi(a / TAU * TURNS), TURNS) * side, b[2] * PT, side, side), tint)

## Au repos : un reflet remonte l'arête. t : le temps, de 0 à 2 s.
static func glint(on: CanvasItem, at: Vector2, a: float, t: float) -> void:
	if t > .20: return
	var turn := roundf(a / TAU * TURNS) * TAU / TURNS - POINTS_TO; var p := at + (Vector2(1.6, 16 - 14 * floorf(t / .04) / 4) * 2.1).rotated(turn)
	for q: Vector2 in [Vector2.ZERO, Vector2(PT, 0), Vector2(-PT, 0), Vector2(0, PT), Vector2(0, -PT)]: on.draw_rect(Rect2(p + q * 1.0 - Vector2(1.5, 1.5), Vector2(PT, PT)), COLD[0])

static func hit(on: CanvasItem, p: Vector2, a: float, t: float, k := 1.0) -> void:
	var f := int((t - .016) / .030)
	if t < .016 or f > 5: return
	on.draw_set_transform(p + base, a, Vector2(k, k))
	on.draw_texture_rect_region(sheet(), Rect2(-Vector2(HIT) * PT / 2, HIT * PT), Rect2(Vector2(f * HIT.x, LANCE.y) * PT, HIT * PT))
	on.draw_set_transform(base)

static func scar(on: CanvasItem, p: Vector2, t: float, k := 1.0) -> void:
	on.draw_texture_rect_region(sheet(), Rect2((p / PT).round() * PT - Vector2(SCAR) * PT * k / 2, SCAR * PT * k), Rect2(Vector2(mini(3, int(t / .22)) * SCAR.x, LANCE.y + HIT.y) * PT, SCAR * PT), Color(1, 1, 1, .9 if t < 1.2 else .55 if t < 1.5 else .25))
