class_name Strikes
## La rafale du Gatekeeper, peinte image par image au démarrage, en points de 3 unités, puis posée à chaque coup dans le sens de la
## frappe. Une ligne par dessin : la patte-lame qui part et se défait (LANCE), le choc (HIT), la marque qui refroidit au sol (SCAR).

const PT := 3
const LANCE := Vector2i(96, 26)
const HIT := Vector2i(46, 46)
const SCAR := Vector2i(24, 24)
const OFF := [-.62, .48, -.15, .74, -.44, .20, .60, -.76, .34, -.30, .70, 0.0]      # où tombe chaque coup, en travers du couloir
const FAR := [.90, 1.0, .74, .86, .98, .66, .92, .80, 1.0, .70, .94, 1.02]           # …et à quelle distance
const INK := Color("#1a0f16")
const HOT := [Color("#fffdf2"), Color("#ffe27a"), Color("#ffab3d"), Color("#e2562f"), Color("#7d2440")]
static var _sheet: ImageTexture

static func sheet() -> ImageTexture:
	if _sheet == null:
		var o := _paint(); o.resize(o.get_width() * PT, o.get_height() * PT, Image.INTERPOLATE_NEAREST); _sheet = ImageTexture.create_from_image(o)
	return _sheet

static func _paint() -> Image:
	var r := RandomNumberGenerator.new(); r.seed = 4
	var o := Image.create_empty(LANCE.x * 4, LANCE.y + HIT.y + SCAR.y, false, Image.FORMAT_RGBA8)
	for f in 4: _lance(o, Vector2i(f * LANCE.x, 0), f, r)
	for f in 6: _hit(o, Vector2i(f * HIT.x, LANCE.y), f, r)
	for f in 4: _scar(o, Vector2i(f * SCAR.x, LANCE.y + HIT.y), f)
	return o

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

## Un coup : p, la pointe ; a, son angle ; t, son âge ; big : le dernier ; near : le bord du corps, d'où la patte sort.
static func lance(on: CanvasItem, p: Vector2, a: float, t: float, near: float, k := 1.0) -> void:
	var f := 0 if t < .030 else 1 if t < .055 else 2 if t < .090 else 3
	if t > .13: return
	var skip := clampi(int((LANCE.x * PT * k - near) / PT / k), 0, LANCE.x - 20)
	on.draw_set_transform(p - Vector2.from_angle(a) * maxf(0, 1 - t / .024) * 70, a, Vector2(k, k * (-1 if absf(a) > PI / 2 else 1)))
	on.draw_texture_rect_region(sheet(), Rect2(Vector2((skip - LANCE.x) * PT, -LANCE.y * PT / 2.0), Vector2(LANCE.x - skip, LANCE.y) * PT), Rect2(Vector2(f * LANCE.x + skip, 0) * PT, Vector2(LANCE.x - skip, LANCE.y) * PT))
	on.draw_set_transform(Vector2.ZERO)

static func hit(on: CanvasItem, p: Vector2, a: float, t: float, k := 1.0) -> void:
	var f := int((t - .016) / .030)
	if t < .016 or f > 5: return
	on.draw_set_transform(p, a, Vector2(k, k))
	on.draw_texture_rect_region(sheet(), Rect2(-Vector2(HIT) * PT / 2, HIT * PT), Rect2(Vector2(f * HIT.x, LANCE.y) * PT, HIT * PT))
	on.draw_set_transform(Vector2.ZERO)

static func scar(on: CanvasItem, p: Vector2, t: float, k := 1.0) -> void:
	on.draw_texture_rect_region(sheet(), Rect2((p / PT).round() * PT - Vector2(SCAR) * PT * k / 2, SCAR * PT * k), Rect2(Vector2(mini(3, int(t / .22)) * SCAR.x, LANCE.y + HIT.y) * PT, SCAR * PT), Color(1, 1, 1, .9 if t < 1.2 else .55 if t < 1.5 else .25))
