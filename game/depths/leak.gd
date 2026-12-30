extends DepthPlace
## Memory Leak : la mémoire vive, noyée. Les barrettes sont des récifs, les pointeurs des poissons, et l'épave d'une ancienne
## MODE dort au fond. Eau haute, on passe partout mais plus rien ne fait d'ombre ; eau basse, les murs et leurs ombres reviennent.

const WRECK := Vector3(1500, 560, -150)
const CORAL: Array[Color] = [Color("#ff6f91"), Color("#ff9a5a"), Color("#c77dff"), Color("#ffd166"), Color("#5ce0c0")]

func _init() -> void:
	title = "MEMORY LEAK"; sub = "the RAM, under water. what you stop looking at is forgotten"
	eye = Vector2(800, 1120); bounds = Rect2(150, 60, 2250, 1400); start = Vector2(400, 300); her = Vector2(748, 940); look = Vector2(.8, -.6)
	says = "it has my eyes."; slide = -72
	mood = {sky = Color(.22, .46, .58), face = Color(.22, .44, .58), flank = Color(.12, .28, .42), mist = Color(.03, .20, .30), abyss = Color(.02, .07, .17), abyss_b = Color(.05, .13, .24), thick = 2.1, bottom = 1100.0, over_ = .55,
		tone_a = Color(.95, 1.02, 1.0), tone_b = Color(.84, .98, 1.12), caustic = .24, air = 3, air_tint = Color(.55, 1.0, .95), grade_low = Color(0, .018, .036), grade_high = Color(.98, 1.0, 1.0), bleach = .45}
	scans = [{at = Vector2(1090, 700), reach = 310.0, power = .80, tint = Color(1.0, .86, .50)}]
	panes = [{box = Rect2(780, 760, 262, 118), title = "mode2.swp", lines = ["you look nice today.", "you look nice today.", "you look nice to"], dark = true}]

func tiles() -> void:
	wood_tiles()
	paint.tile("ground", 800, 500, _ground)
	paint.tile("dimm", 150, 60, func(p: DepthPaint) -> void:      # une barrette : son vernis, ses puces, ses contacts
		p.fill(Color("#2f8f78")); p.r(0, 0, 150, 2, Color("#7fe0c0")); p.grain(90, Color("#277a68"), 9); p.grain(40, Color("#4fb898"), 6)
		for i in 4: var x := 6 + i * 37; p.r(x, 9, 28, 34, Color("#1c2638")); p.r(x, 9, 28, 2, Color("#4a5a78")); p.r(x + 3, 15, 14, 1, Color("#8fa0c0")); p.r(x + 3, 19, 18, 1, Color("#62708f")); p.disc(x + 23, 37, 1.5, Color("#62708f")); for k in 8: p.r(x - 2, 11 + k * 4, 2, 2, Color("#d8d4c0")); p.r(x + 28, 11 + k * 4, 2, 2, Color("#d8d4c0"))
		for x in range(1, 150, 5): p.r(x, 51, 4, 9, Color("#e8b84a")); p.r(x, 51, 4, 1, Color("#fff0b0"))
		for i in 12: var x := p.rng.randi() % 140; p.disc(x, 58 - p.rng.randi() % 16, 1 + p.rng.randi() % 3, CORAL[i % 5].darkened(.1)))
	paint.tile("dimm_top", 60, 8, func(p: DepthPaint) -> void: p.fill(Color("#58c8a4")); p.r(0, 0, 60, 1, Color("#a8f8dc")); p.r(0, 6, 60, 2, Color("#2f8f78")); p.grain(14, Color("#e8ffd8"), 4); for i in 5: p.r(p.rng.randi() % 58, 1 + p.rng.randi() % 5, 3, 2, CORAL[i]))
	paint.tile("bank", 96, 60, func(p: DepthPaint) -> void:
		p.fill(Color("#5f8a86")); for j in 8: p.r(0, j * 8, 96, 2 + j % 3, [Color("#7aa89a"), Color("#4a6e74"), Color("#6f9a90")][j % 3])
		p.grain(70, Color("#456870"), 6, 2); p.grain(30, Color("#a8d0b8"), 4); for i in 9: p.disc(p.rng.randi() % 96, p.rng.randi() % 60, 2, CORAL[i % 5].darkened(.15)))
	paint.tile("skin", 200, 90, func(p: DepthPaint) -> void:      # la vieille MODE : une orbe morte, rouillée, couverte d'algues
		p.fill(Color("#6f9ab8")); for j in range(0, 90, 11): p.r(0, j, 200, 1, Color("#4d7490")); 
		for i in range(0, 200, 25): p.r(i, 0, 1, 90, Color("#4d7490")); p.px(i + 3, 14, Color("#b8dce8")); p.px(i + 3, 47, Color("#b8dce8"))
		p.grain(130, Color("#86b4cc"), 7, 2); p.grain(70, Color("#50788c"), 9, 2); p.grain(44, Color("#7fae6a"), 4, 4); for i in 16: p.disc(p.rng.randi() % 200, 50 + p.rng.randi() % 40, 2 + p.rng.randi() % 3, CORAL[i % 5].darkened(.2)))
	paint.tile("fish", 11, 7, func(p: DepthPaint) -> void:       # un pointeur : une flèche de souris
		p.fill(DepthPaint.HOLE); for i in 6: p.r(10 - i, 3 - i / 2, 1, 1 + i / 2 * 2, Color.WHITE)
		p.r(1, 3, 5, 1, Color(.85, .85, .85)); p.r(0, 2, 2, 3, Color(.7, .7, .7)); p.px(8, 3, Color("#10202c")))
	paint.tile("jelly", 18, 18, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.disc(9, 9, 8, Color("#c0509a"), .5); p.disc(9, 9, 6, Color("#e878c0"), .6); p.disc(9, 9, 3, Color("#ffc8ec"), .8); for i in 6: var d := Vector2.from_angle(i * TAU / 6) * 5; p.px(9 + d.x, 9 + d.y, Color("#ff5ab8"), 1))
	paint.tile("cracked", 24, 40, func(p: DepthPaint) -> void: p.fill(Color("#dff0f2"), .5))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#8fb8a4")); var r := p.rng
	for i in 160: var x := r.randi() % 800; var y := r.randi() % 500; for k in 4: p.r(x + k * 3, y + int(3 * sin(k)), 22, 1, Color("#a4ccb4") if i % 2 else Color("#7aa294"))
	for i in 50:
		var a := Vector2(r.randi() % 100, r.randi() % 62) * 8; var d := r.randi() % 8; var l := PackedVector2Array([a])
		for k in 3: a += Vector2.from_angle(d * PI / 4) * (16 + r.randi() % 6 * 8); l.append(a); d += 1 if r.randf() < .5 else -1
		p.way(l, Color("#6a9a94")); p.r(a.x - 1, a.y - 1, 3, 3, Color("#e6c870")); p.r(l[0].x - 1, l[0].y - 1, 3, 3, Color("#e6c870"))
	for i in 600: p.r(r.randi() % 800, r.randi() % 500, 1 + r.randi() % 2, 1, Color("#c4e8cc") if i % 2 else Color("#6a9088"))
	for i in 90: p.disc(r.randi() % 800, r.randi() % 500, 1 + r.randi() % 2, CORAL[r.randi() % 5].darkened(.12))
	p.text("BANK 0", 226, 372, Color("#d8f0dc"), 20); p.text("0x0000", 420, 420, Color("#b8d8c8"), 20)

func build() -> void:
	rng.seed = 21
	# deux bancs de sable, et la fosse entre eux
	var left := PackedVector2Array([Vector2(0, 0), Vector2(700, 0), Vector2(760, 180), Vector2(690, 330), Vector2(780, 470), Vector2(960, 560), Vector2(1140, 600), Vector2(1240, 720), Vector2(1220, 880), Vector2(1330, 980), Vector2(1500, 1010), Vector2(1600, 1120), Vector2(1580, 1280), Vector2(1680, 1500), Vector2(0, 1500)])
	var right := PackedVector2Array([Vector2(2500, 0), Vector2(2500, 1500), Vector2(2160, 1500), Vector2(2080, 1330), Vector2(2130, 1150), Vector2(2020, 1000), Vector2(1880, 930), Vector2(1840, 780), Vector2(1930, 640), Vector2(1900, 480), Vector2(2000, 330), Vector2(1960, 160), Vector2(2040, 0)])
	for d: PackedVector2Array in [left, right]:
		lid(d, 0, "ground", Color.WHITE, Vector2.ZERO); var l := d.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
		wall(l, 0, -260, "bank", Color.WHITE, true, .5)
	for q: Array in [[Vector2(980, 260), 380, 300, -260], [Vector2(1700, 1180), 420, 330, -330], [Vector2(1420, 640), 620, 420, -330], [Vector2(1560, 760), 900, 640, -620]]:      # des paliers, de plus en plus bas
		var l := ring(q[0], q[1], 15, .2, q[2] / float(q[1])); for i in l.size(): l[i] = (q[0] as Vector2).lerp(l[i], rng.randf_range(.86, 1.08))
		lid(l, q[3], "ground", Color(.9, .95, 1.0), Vector2(300, 100)); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
		wall(l, q[3], q[3] - 300, "bank", Color(.8, .9, 1.0), true, .5)
	floor_(Vector3(-600, -500, -1150), Vector2(3800, 2900), "ground", Color(.7, .8, 1.0))
	_dimms(); _wreck(); _weeds(); _swarm()
	folk(5, [Vector3(560, 1130, 0), Vector3(980, 1180, 0), Vector3(1240, 1080, 0)], 30, [Color("#9fe8ff"), Color("#c8b8ff")], .6)

## Les barrettes, en rangs, penchées par le courant ou couchées.
func _dimms() -> void:
	for q: Array in [[Vector3(470, 470, 0), 330, 190], [Vector3(410, 610, 0), 300, 150], [Vector3(560, 1000, 0), 200, 120], [Vector3(1250, 1180, 0), 260, 170], [Vector3(2010, 560, 0), 330, 200], [Vector3(2060, 760, 0), 330, 170], [Vector3(2120, 980, 0), 300, 220], [Vector3(860, 210, -260), 380, 210], [Vector3(780, 330, -260), 330, 170], [Vector3(1130, 330, -330), 330, 250], [Vector3(1560, 1180, -330), 400, 230], [Vector3(1700, 1010, -330), 330, 180], [Vector3(1000, 520, -620), 420, 240], [Vector3(1620, 330, -620), 420, 300], [Vector3(1250, 1060, -620), 420, 200], [Vector3(430, 1290, 0), 400, 170]]:
		var p: Vector3 = q[0]; var w: float = q[1]; var h: float = q[2]
		box(p, Vector3(w, 22, h), "dimm", "dimm_top", Color(1.0, 1.0, 1.05)); box(p - Vector3(16, 8, 0), Vector3(16, 38, h * .72), "slab", "blank", Color(.45, .65, .75)); box(p + Vector3(w, -8, 0), Vector3(16, 38, h * .72), "slab", "blank", Color(.45, .65, .75))
		if p.z == 0: stops.append(Rect2(p.x, p.y, w, 22))
	for q: Array in [[Vector3(1330, 1330, 0), Vector3(1560, 1400, 0)], [Vector3(200, 900, 0), Vector3(420, 870, 0)]]: beam(q[0], q[1], 120, 12, "dimm", Color(1.0, 1.0, 1.05))

## MODE 2 : une orbe géante échouée au bord de la fosse, ses deux yeux éteints.
func _wreck() -> void:
	dome(WRECK, 235, "skin", Color(1.12, 1.12, 1.15), .92, 26, 10); can(Vector2(WRECK.x, WRECK.y), 244, WRECK.z - 200, WRECK.z + 4, "skin", "", Color(.8, .85, .95), 26)
	for s: float in [-1, 1]:                 # ses yeux, sur la face qui nous regarde
		var pts := PackedVector3Array(); var o := WRECK
		for i in 14: var a := i * TAU / 14; var u := Vector2(s * .30 + cos(a) * .105, .56 + sin(a) * .25); var d := Vector3(u.x, sqrt(maxf(0, 1 - u.x * u.x - u.y * u.y)), u.y).normalized(); pts.append(o + Vector3(d.x, d.y, d.z * .92) * 246)
		for i in range(1, 13): quad(pts[0], pts[i], pts[i + 1], pts[i + 1], Vector3(0, .6, .6), "cracked", Vector2(4, 4), Color(.86, .95, 1.0) if s > 0 else Color(.50, .66, .76))
		var top := o + Vector3(s * .30, .50, .86) * 252; tube([top, top + Vector3(-14, 26, -40), top + Vector3(12, 40, -76), top + Vector3(-4, 52, -112)], 2.5, "blank", Color("#0d2438"), 4)      # une fêlure
	is_ = Vector4(3, .23, .5, .1); box(WRECK + Vector3(66, 190, 150), Vector3(9, 6, 9), "lit", "lit", Color(.5, .9, 1.0)); is_ = Vector4.ZERO      # l'un d'eux luit encore, de temps en temps
	tube([WRECK + Vector3(-150, -60, 170), WRECK + Vector3(-260, 40, 150), WRECK + Vector3(-330, 150, 20), WRECK + Vector3(-420, 200, -160)], 13, "bark", Color(.45, .55, .62), 6); lamp(WRECK + Vector3(0, 420, 190), 520, Color(.40, .85, 1.0, .9)); lamp(WRECK + Vector3(-260, 260, 60), 330, Color(1.0, .45, .75, .8))

func _weeds() -> void:                     # des câbles qui montent et se balancent
	for i in 70:
		var p := Vector3(rng.randf_range(300, 2300), rng.randf_range(150, 1450), 0); var in_ := Vector2(p.x, p.y)
		if in_.distance_to(her) < 210 or in_.distance_to(Vector2(1090, 700)) < 170 or absf(in_.x - 870) < 190 and absf(in_.y - 750) < 90: continue
		if in_.x > 760 and in_.x < 1900 and in_.y < 1000: p.z = -330.0 if rng.randf() < .5 else -620.0
		for k in 4 + rng.randi() % 5:
			var q := p + Vector3(rng.randf_range(-26, 26), rng.randf_range(-20, 20), 0); var high := rng.randf_range(70, 210); var a := rng.randf() * TAU; var pts := PackedVector3Array(); var c := PackedColorArray(); var t: Color = [Color("#3fae7a"), Color("#58c86a"), Color("#2f9a9a"), Color("#c86a9a")][(i + k / 5) % 4]
			for j in 8: var u := j / 7.0; pts.append(q + Vector3(cos(a) * 34 * u * u + sin(u * 7 + a) * 7, sin(a) * 26 * u * u, high * u)); var tt := t * (.5 + .7 * u); tt.a = .98; c.append(tt)
			strand(pts, 7, c, 16, a + i)
	for i in 46:                               # des coraux
		var p := Vector2(rng.randf_range(250, 1200), rng.randf_range(420, 1450)); if p.distance_to(her) < 130 or p.distance_to(Vector2(1090, 700)) < 120: continue
		var c := CORAL[rng.randi() % 5]; for k in 4: var q := p + Vector2(rng.randf_range(-16, 16), rng.randf_range(-12, 12)); box(Vector3(q.x, q.y, 0), Vector3(9, 9, rng.randf_range(10, 34)), "blank", "blank", c.darkened(rng.randf() * .25))

func _swarm() -> void:
	done()
	for i in 26:                               # un banc de pointeurs
		var t := _tile("fish"); quad(Vector3(-17, -11, 0), Vector3(17, -11, 0), Vector3(17, 11, 0), Vector3(-17, 11, 0), Vector3(0, 0, 1), "fish", Vector2(t.size), [Color(1.5, 1.35, .9, .97), Color(1.1, 1.5, 1.5, .97)][i % 2]); done("fish%d" % i)
	for i in 7: quad(Vector3(-27, -27, 0), Vector3(27, -27, 0), Vector3(27, 27, 0), Vector3(-27, 27, 0), Vector3(0, 0, 1), "jelly", Vector2(18, 18)); halo(Vector3.ZERO, 90, Color(1, .4, .8), .16); for k in 7: var a := k * TAU / 7; strand(PackedVector3Array([Vector3(cos(a) * 13, sin(a) * 13, -4), Vector3(cos(a) * 20, sin(a) * 16 + 12, -30), Vector3(cos(a) * 15, sin(a) * 15 + 30, -64)]), 3, PackedColorArray([Color("#ffb8e8", .98), Color("#e070c0", .98), Color("#8a4aa0", .98)]), 30, a); if k == 6: done("jelly%d" % i)

func live(dt: float) -> void:
	walk(dt)
	for i in 26:
		var u := time * (.20 if i % 2 else -.26) + i * .13 + (3.0 if i % 2 else 0.0); var r := Vector2(430 + i % 5 * 26, 250 + i % 7 * 18); var c := Vector2(1330, 640) if i % 2 else Vector2(1180, 760); var p := c + Vector2(cos(u) * r.x, sin(u) * r.y); var w := Vector2(-sin(u) * r.x, cos(u) * r.y) * (1 if i % 2 else -1)
		put("fish%d" % i, Vector3(p.x, p.y + sin(time * 5 + i) * 4, (60 if i % 2 else -190) + 26 * sin(i * 2.3 + time * .7)), w.angle())
	for i in 7: var a := time * .17 + i * 1.9; put("jelly%d" % i, Vector3([620, 1010, 1330, 1760, 1980, 760, 1420][i] + 40 * sin(a), [330, 470, 1090, 900, 400, 1210, 260][i] + 30 * cos(a * 1.3), [70, -190, 60, -260, 80, 60, -420][i] + 26 * sin(time * 1.1 + i)), sin(a) * .4)
