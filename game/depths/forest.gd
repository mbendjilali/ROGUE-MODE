extends DepthPlace
## Thread Forest : le processeur. Au bord du Creux, là où les racines d'init, le premier programme, ont percé le sol. Quatre étages
## se voient d'un coup : les cimes, le sol, la corniche des bricoleurs, et la ville tout en bas.

const CROWNS := [[Color("#5c2f1c"), Color("#b0602c"), Color("#e59a4e"), Color("#ffd9a0")], [Color("#143f46"), Color("#23808a"), Color("#4fc4b8"), Color("#baffee")],
	[Color("#36205c"), Color("#6d43a8"), Color("#a878e0"), Color("#ead0ff")], [Color("#26401c"), Color("#54823a"), Color("#97b850"), Color("#eaffa8")]]
const INIT := Vector2(1270, 500)
const LEDGE := -290.0
const BUTTS := -560.0

func _init() -> void:
	title = "THREAD FOREST"; sub = "the processor. the Drop, under the oldest tree"
	eye = Vector2(800, 930); bounds = Rect2(200, 120, 2050, 1330); start = Vector2(440, 330); her = Vector2(985, 905); look = Vector2(.9, -.3)
	says = "it goes down. a lot."; slide = 74
	mood = {sky = Color(.40, .50, .68), face = Color(.46, .48, .64), flank = Color(.25, .32, .46), mist = Color(.05, .12, .21), abyss = Color(.09, .19, .30), abyss_b = Color(.32, .11, .24), thick = 1.0, bottom = 1500.0, over_ = .50,
		tone_a = Color(.86, 1.12, .92), tone_b = Color(.86, .88, 1.22), warm_side = Color(.30, .13, .22), air = 5, air_tint = Color(.55, .95, .85), grade_low = Color(.008, .012, .026)}
	scans = [{at = Vector2(690, 780), reach = 290.0, power = 1.0, tint = Color(1, .70, .32)}]
	stops = [Vector3(600, 570, 120), Vector3(470, 1080, 130)]
	panes = [{box = Rect2(700, 850, 236, 118), title = "note.txt", lines = ["the first tree", "has no parent.", "it is pid 1."]}]

func tiles() -> void:
	city_tiles(); wood_tiles()
	paint.tile("ground", 800, 500, _ground)
	paint.tile("moss", 80, 80, func(p: DepthPaint) -> void:
		p.fill(Color("#46607a")); for i in 60: p.r(p.rng.randi() % 80, p.rng.randi() % 80, 4, 2, Color("#577492"))
		for i in 6: var x := p.rng.randi() % 80; p.r(x, 0, 1, 80, Color("#35c0b0"), .3)
		p.grain(40, Color("#2e4258"), 6); p.grain(16, Color("#e0b060"), 2))
	paint.tile("tent", 24, 24, func(p: DepthPaint) -> void: p.fill(Color("#b4553a")); for i in range(0, 24, 6): p.r(i, 0, 3, 24, Color("#d8b070")))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#3f6f72")); var r := p.rng
	for i in 90:                               # des paquets de pistes, coudées à 45 degrés
		var a := Vector2(r.randi() % 160, r.randi() % 100) * 5; var d := r.randi() % 8; var n := 1 + r.randi() % 5; var c := Color("#5f9a7a").lerp(Color("#5c8fae"), r.randf()); var l := PackedVector2Array([a])
		for k in 3 + r.randi() % 3: a += Vector2.from_angle(d * PI / 4) * (10 + r.randi() % 9 * 5); l.append(a); d += 1 if r.randf() < .5 else -1
		for k in n:
			var s := PackedVector2Array(); for q in l: s.append(q + Vector2(0, k * 4) if absf((l[1] - l[0]).x) > absf((l[1] - l[0]).y) else q + Vector2(k * 4, 0))
			p.way(s, c); p.r(s[0].x - 1, s[0].y - 1, 3, 3, Color("#d9ad55")); p.r(s[-1].x - 1, s[-1].y - 1, 3, 3, Color("#d9ad55"))
	for i in 420: p.r(r.randi() % 800, r.randi() % 500, 1 + r.randi() % 2, 1, Color("#7fb09c"))
	for i in 120:
		var x := r.randi() % 800; var y := r.randi() % 500
		if r.randf() < .5: p.r(x, y, 6, 3, Color("#d8d2c4")); p.r(x + 1, y, 4, 3, Color("#20262c"))
		else: p.r(x, y, 3, 6, Color("#d8d2c4")); p.r(x, y + 1, 3, 4, Color("#8a5c34"))
	for i in 26: p.r(r.randi() % 800, r.randi() % 500, 2, 2, [Color("#7dffd8"), Color("#ffb45e"), Color("#c79bff")][i % 3], 1)
	p.text("THE DROP", 196, 338, Color("#c3d2c2"), 20); p.text("CORE 0", 172, 208, Color("#a8bdb0"), 20); p.text("CORE 1 >", 590, 330, Color("#a8bdb0"), 20)

func build() -> void:
	rng.seed = 12
	var west := PackedVector2Array([Vector2(0, 0), Vector2(860, 0), Vector2(900, 150), Vector2(840, 300), Vector2(920, 400), Vector2(890, 560), Vector2(985, 690), Vector2(960, 800), Vector2(1080, 880), Vector2(1070, 990), Vector2(990, 1080), Vector2(1060, 1220), Vector2(1010, 1360), Vector2(1080, 1500), Vector2(0, 1500)])
	var east := PackedVector2Array([Vector2(2450, 0), Vector2(2450, 1500), Vector2(1560, 1500), Vector2(1630, 1330), Vector2(1560, 1200), Vector2(1640, 1050), Vector2(1580, 930), Vector2(1700, 800), Vector2(1640, 640), Vector2(1760, 520), Vector2(1700, 380), Vector2(1790, 230), Vector2(1730, 120), Vector2(1780, 0)])
	for d: PackedVector2Array in [west, east]:
		lid(d, 0, "ground", Color.WHITE, Vector2.ZERO); var l := d.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
		wall(l, 0, -78, "slab", Color.WHITE, true, .55)
	_roots([west, east]); _bridges(); _ledges(); _trunk(); skyline(-1500); _trees()
	folk(12, [Vector3(330, 880, 0), Vector3(700, 1010, 0), Vector3(1010, 935, 0), Vector3(1640, 960, 4), Vector3(1900, 1010, 0), Vector3(2150, 760, 0)], 84, [], .8); folk(7, [Vector3(600, 180, 0), Vector3(880, 215, 4), Vector3(1760, 215, 4), Vector3(2100, 300, 0)], 84, [], .8)
	for q: Array in [[[Vector2(300, 640), Vector2(560, 640), Vector2(700, 500), Vector2(860, 500)], Color("#5fffe0")], [[Vector2(300, 660), Vector2(570, 660), Vector2(715, 515), Vector2(870, 515)], Color("#5fffe0")], [[Vector2(1750, 640), Vector2(1900, 640), Vector2(2060, 480), Vector2(2300, 480)], Color("#c79bff")], [[Vector2(1700, 1120), Vector2(1850, 1120), Vector2(1960, 1230), Vector2(2300, 1230)], Color("#5fffe0")], [[Vector2(500, 1160), Vector2(760, 1160), Vector2(840, 1240), Vector2(960, 1240)], Color("#c79bff")]]: trace(q[0], 1, q[1], 26)

## Des câbles qui pendent du bord, et des lianes d'une rive à l'autre.
func _roots(banks: Array) -> void:
	for b: PackedVector2Array in banks:
		for i in b.size() - 1:
			if b[i].x < 700 or b[i].x > 1850 or b[i + 1].x < 700 or b[i + 1].x > 1850: continue
			var out := -1.0 if b == banks[1] else 1.0
			for k in 3:
				var p := b[i].lerp(b[i + 1], rng.randf_range(.1, .9)); var long := rng.randf_range(160, 620); var c: Color = [Color("#c8743a"), Color("#4f8f86"), Color("#8a62ac"), Color("#c9b46a")][rng.randi() % 4]
				tube([Vector3(p.x - out * 6, p.y, -40), Vector3(p.x + out * 9, p.y, -70), Vector3(p.x + out * 14, p.y + 5, -70 - long * .5), Vector3(p.x + out * 11, p.y, -70 - long)], 4, "blank", c, 4); if rng.randf() < .5: box(Vector3(p.x + out * 11 - 5, p.y - 5, -82 - long), Vector3(10, 10, 12), "lit", "lit", Color(1, .80, .45)); halo(Vector3(p.x + out * 11, p.y, -76 - long), 44, Color(1, .7, .35), .8)
	for q: Array in [[Vector3(900, 420, -30), Vector3(1700, 400, -30), 150], [Vector3(985, 700, -30), Vector3(1640, 650, -30), 230], [Vector3(1060, 1220, -30), Vector3(1560, 1210, -30), 110], [Vector3(860, 60, -30), Vector3(1740, 130, -30), 190]]: tube(sag(q[0], q[1], q[2], 14), 5, "blank", Color("#6d43a8") if rng.randf() < .5 else Color("#b0602c"), 5)

func _bridges() -> void:                   # deux nappes de câbles, posées en travers
	for q: Array in [[Vector3(1000, 935, 0), Vector3(1660, 960, 0), 96.0], [Vector3(830, 215, 0), Vector3(1800, 215, 0), 66.0]]:
		beam(q[0], q[1], q[2], 9, "ribbon", Color(1.25, 1.25, 1.25)); var n := 7
		for i in n: var c: Vector3 = (q[0] as Vector3).lerp(q[1], (i + .5) / n); box(Vector3(c.x - 7, c.y - q[2] / 2 - 7, -6), Vector3(14, q[2] + 14, 18), "blank", "blank", Color("#2a3038"))
		for s: float in [-1, 1]: for i in n * 2 + 1: var c: Vector3 = (q[0] as Vector3).lerp(q[1], i / (n * 2.0)); box(Vector3(c.x - 2, c.y + s * (q[2] / 2 + 5) - 2, 0), Vector3(4, 4, 30), "blank", "blank", Color("#8d97a8"))
		for s: float in [-1, 1]: tube([q[0] + Vector3(0, s * (q[2] / 2 + 5), 30), q[1] + Vector3(0, s * (q[2] / 2 + 5), 30)], 2.2, "blank", Color("#c8d0dc"), 4)

## Les corniches : l'étage des bricoleurs, puis un autre, plus bas. Une rampe tourne autour du tronc.
func _ledges() -> void:
	for q: Array in [[INIT, 260.0, LEDGE, Color(1.05, 1.0, 1.0)], [INIT + Vector2(30, 70), 370.0, BUTTS, Color(.95, .95, 1.1)]]:
		var l := ring(q[0], q[1], 14, .2, .92); for i in l.size(): l[i] = (q[0] as Vector2).lerp(l[i], rng.randf_range(.90, 1.08))
		lid(l, q[2], "moss", q[3], Vector2.ZERO); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
		wall(l, q[2], q[2] - 40, "slab", Color.WHITE, true, .5)
	# la rampe : de la rive ouest à la première corniche, puis à la seconde
	for q: Array in [[2.2, 5.6, 330.0, 270.0, -4.0, LEDGE], [5.9, 9.2, 300.0, 340.0, LEDGE, BUTTS]]:
		var n := 26; var last := Vector3.ZERO
		for i in n + 1:
			var u := i / float(n); var a := lerpf(q[0], q[1], u); var rad := lerpf(q[2], q[3], u); var p := Vector3(INIT.x + cos(a) * rad, INIT.y + sin(a) * rad * .92, lerpf(q[4], q[5], u))
			if i: beam(last, p, 62, 7, "plank", Color(1.15, 1.05, .95)); if i % 3 == 0: box(Vector3(p.x - 3, p.y - 3, p.z), Vector3(6, 6, 36), "blank", "lit" if i % 6 == 0 else "blank", Color("#e8b070")); if i % 6 == 0: lamp(p + Vector3(0, 0, 40), 130, Color(1, .62, .30, 1.0), .2, 40)
			last = p
	for q: Array in [[Vector3(1130, 590, LEDGE), 0], [Vector3(1420, 610, LEDGE), 1], [Vector3(1180, 380, LEDGE), 1], [Vector3(1060, 720, BUTTS), 0], [Vector3(1500, 720, BUTTS), 1], [Vector3(1300, 850, BUTTS), 0]]:      # leurs tentes
		var p: Vector3 = q[0]; for s: float in [-1, 1]: quad(p + Vector3(-34, 0, 42), p + Vector3(34, 0, 42), p + Vector3(34, s * 30, 0), p + Vector3(-34, s * 30, 0), Vector3(0, s * .7, .7), "tent", Vector2(23, 17))
		lamp(p + Vector3(0, 46, 24), 210, Color(1, .66, .32, 1.5), .25, 64); box(p + Vector3(-5, 40, 0), Vector3(10, 10, 9), "lit", "lit", Color(1, .8, .4))
	for q: Array in [[Vector3(1230, 700, LEDGE + 20), .0], [Vector3(1450, 480, LEDGE + 20), .37], [Vector3(1400, 830, BUTTS + 16), .7]]:      # une soudure
		is_ = Vector4(3, 5.3, .55, q[1]); box((q[0] as Vector3) - Vector3(4, 4, 4), Vector3(8, 8, 8), "lit", "lit", Color(.75, .92, 1)); is_ = Vector4.ZERO; lamp(q[0], 190, Color(.45, .75, 1.0, 1.6), .95, 70)
	for q: Array in [[INIT, 215.0, LEDGE], [INIT + Vector2(30, 70), 320.0, BUTTS]]:
		var way: Array = []; for i in 9: var a := .3 + i * .33; way.append(Vector3(q[0].x + cos(a) * q[1], q[0].y + sin(a) * q[1] * .9, q[2]))
		folk(7, way, 40)

## init, pid 1 : le premier programme, dont tous les autres descendent. Son tronc vient de tout en bas et sort par le haut de l'écran.
func _trunk() -> void:
	var tints: Array = [Color("#b0602c"), Color("#e59a4e"), Color("#7a4a2c"), Color("#4f8f86"), Color("#c9a45a"), Color("#8a5a3a"), Color("#6d4a88")]
	can(INIT, 74, -1500, 640, "coil", "", Color(.42, .38, .42), 12)
	for i in 15:
		var p := []; var a0 := i * TAU / 15
		for k in 17: var u := k / 16.0; var z := lerpf(-1500, 640, u); var a := a0 + z * .0021; var rad := 96 + 70 * pow(clampf(-z / 1500, 0, 1), 1.5) + 46 * pow(clampf((z - 200) / 440, 0, 1), 2.0); p.append(Vector3(INIT.x + cos(a) * rad, INIT.y + sin(a) * rad * .94, z))
		tube(p, 21, "bark", (tints[i % 7] as Color) * rng.randf_range(.9, 1.15), 5)
	for z: float in [-40, 150, 380]: can(INIT, 126 + maxf(0, z - 200) * .12, z, z + 20, "blank", "", Color("#20262e"), 15)      # ses colliers
	for i in 7: var a := i * .9 + .4; lamp(Vector3(INIT.x + cos(a) * 150, INIT.y + sin(a) * 140, -120 - i * 60), 190, Color(1, .74, .40, .8), 0, 0)
	quad(Vector3(INIT.x - 74, INIT.y + 112, 62), Vector3(INIT.x + 74, INIT.y + 112, 62), Vector3(INIT.x + 74, INIT.y + 140, 26), Vector3(INIT.x - 74, INIT.y + 140, 26), Vector3(0, .7, .7), "pid", Vector2(41, 13))

func _trees() -> void:
	for q: Array in [[Vector3(600, 570, 0), 150, 200, 1], [Vector3(330, 330, 0), 200, 320, 0], [Vector3(470, 1080, 0), 170, 210, 3], [Vector3(1930, 660, 0), 180, 210, 2], [Vector3(2180, 400, 0), 220, 330, 0], [Vector3(1880, 1200, 0), 190, 230, 1], [Vector3(2230, 1060, 0), 200, 330, 3], [Vector3(720, 1380, 0), 190, 260, 2], [Vector3(1930, 180, 0), 160, 210, 1], [Vector3(660, 200, 0), 140, 180, 2]]:
		if q[1] > 0: crown(q[0], q[1], q[2], CROWNS[q[3]])
	for q: Array in [[Vector3(1830, 900, 0), 36, 84], [Vector3(800, 440, 0), 28, 64], [Vector3(1880, 420, 0), 30, 76], [Vector3(900, 1200, 0), 34, 80], [Vector3(300, 760, 0), 34, 80], [Vector3(1740, 1330, 0), 30, 70]]:      # des condensateurs
		can(Vector2(q[0].x, q[0].y), q[1], 0, q[2], "cap_side", "cap_top", Color(1.0, 1.0, 1.1), 16)
		stops.append(Vector3(q[0].x, q[0].y, q[1]))

func live(dt: float) -> void: walk(dt)
