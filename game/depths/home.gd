extends DepthPlace
## Lost+Found : le fond de la corbeille. Ce qu'on jette tombe ici, et y reste un moment. ROGUE n'y regarde pas : pour lui, c'est
## déjà effacé. Le foyer du jeu, et le seul qui se remplisse avec ce que le joueur a jeté, arrêté ou fermé.

const C := Vector2(1200, 800)
const LEDS: Array[Color] = [Color("#ff6b5a"), Color("#ffd257"), Color("#6de08a"), Color("#5ad0ff"), Color("#c79bff")]

func _init() -> void:
	title = "LOST+FOUND"; sub = "the bottom of the trash. it never looks here"
	eye = Vector2(800, 760); bounds = Rect2(230, 130, 1940, 1320); start = Vector2(400, 256); her = Vector2(1092, 850); look = Vector2(.9, -.2)
	says = "nobody asks me anything here."
	words = [[Vector2(1420, 806), "are you the signal?"]]
	mood = {sky = Color(.30, .30, .54), face = Color(.34, .31, .52), flank = Color(.21, .20, .40), mist = Color(.10, .08, .18), abyss = Color(.06, .05, .12), thick = 1.0, over_ = .40,
		tone_a = Color(1.03, .99, .96), tone_b = Color(.96, .97, 1.06), air = 5, air_tint = Color(1.0, .85, .6), cool = .3, grade_low = Color(.016, .010, .028)}

func tiles() -> void:
	wood_tiles()
	paint.tile("ground", 800, 500, _ground)
	paint.tile("wire", 24, 24, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); for i in 24: p.r(i, i, 2, 2, Color("#c4d0ec")); p.r(23 - i, i, 2, 2, Color("#98a4c8")))
	paint.tile("paper", 40, 40, func(p: DepthPaint) -> void:
		p.fill(Color("#e6ddcc")); for i in 14: var a := Vector2(p.rng.randi() % 40, p.rng.randi() % 40); var b := a + Vector2(p.rng.randf_range(-18, 18), p.rng.randf_range(-18, 18)); p.line(a, b, Color("#b8ae9e")); p.line(a + Vector2(1, 1), b + Vector2(1, 1), Color("#fbf6ea"))
		for i in range(3, 40, 6): p.r(0, i, 40, 1, Color("#7f9ad0"))
		p.r(6, 0, 1, 40, Color("#e0807a")))
	paint.tile("letter", 34, 22, func(p: DepthPaint) -> void: p.fill(Color("#f3ead6")); p.frame(0, 0, 34, 22, Color("#b09a7c")); p.line(Vector2(0, 0), Vector2(17, 12), Color("#b09a7c")); p.line(Vector2(17, 12), Vector2(34, 0), Color("#b09a7c")); p.r(15, 9, 5, 5, Color("#d8483a")))
	paint.tile("win", 60, 40, func(p: DepthPaint) -> void:
		p.fill(Color("#e6e4f0")); p.r(0, 0, 60, 8, Color("#4a444e")); for i in 3: p.r(3 + i * 6, 2, 4, 4, Color("#e2673a") if i == 0 else Color("#8f8890"))
		for i in 5: p.r(5, 13 + i * 5, 20 + p.rng.randi() % 28, 1, Color("#6a6880")))
	paint.tile("win2", 60, 40, func(p: DepthPaint) -> void:
		p.fill(Color("#3a1a38")); p.r(0, 0, 60, 8, Color("#4a444e")); for i in 3: p.r(3 + i * 6, 2, 4, 4, Color("#e2673a") if i == 0 else Color("#8f8890"))
		for i in 5: p.r(5, 13 + i * 5, 16 + p.rng.randi() % 30, 1, Color("#e09a70"), .4))
	paint.tile("floppy", 30, 30, func(p: DepthPaint) -> void: p.fill(Color("#3f5a9a")); p.r(7, 0, 16, 11, Color("#c8ccd8")); p.r(17, 2, 4, 7, Color("#3f5a9a")); p.r(5, 16, 20, 14, Color("#efe8da")); p.r(7, 19, 14, 1, Color("#8a86a0")); p.r(7, 23, 11, 1, Color("#8a86a0")); p.hole(28, 0, 2, 2))
	paint.tile("folder", 36, 28, func(p: DepthPaint) -> void: p.fill(Color("#e88a44")); p.r(0, 0, 36, 5, Color("#c06a30")); p.r(0, 5, 36, 2, Color("#ffb878")); p.r(3, 18, 9, 8, Color("#f6ede2")))
	paint.tile("quilt", 40, 30, func(p: DepthPaint) -> void: for j in 3: for i in 4: p.r(i * 10, j * 10, 10, 10, LEDS[(i + j * 2) % 5].darkened(.15)); p.frame(i * 10, j * 10, 10, 10, LEDS[(i + j * 2) % 5].darkened(.4)))
	paint.tile("tv", 54, 44, func(p: DepthPaint) -> void: p.fill(Color("#b8ae98")); p.r(4, 4, 46, 33, Color("#0c2228")); p.r(5, 5, 44, 31, Color("#1f6a6c"), 1); p.mid("TRASH", 17, Color("#9ff0d8"), 18, 1); p.mid("71%", 32, Color("#ffd257"), 20, 1); p.r(42, 40, 5, 2, Color("#6de08a"), 1))
	paint.tile("board_", 92, 22, func(p: DepthPaint) -> void: p.fill(Color("#6a452c")); p.frame(0, 0, 92, 22, Color("#a8764a")); p.mid("LOST+FOUND", 16, Color("#ffe2b0"), 20, .7))
	paint.tile("shelf", 64, 30, func(p: DepthPaint) -> void:
		p.fill(Color("#5a3a28")); p.r(0, 13, 64, 2, Color("#a8764a")); p.r(0, 28, 64, 2, Color("#a8764a")); for i in 6: p.r(3 + i * 10, 4, 7, 9, LEDS[i % 5], .8); p.r(5 + i * 10, 6, 3, 3, Color.WHITE, 1)
		for i in 7: p.r(3 + i * 9, 18 + i % 3, 6, 10 - i % 3, [Color("#e6ddcc"), Color("#3f5a9a"), Color("#c06a30")][i % 3]))
	paint.tile("rug", 90, 90, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); for k in 9: p.disc(45, 45, 44 - k * 5, [Color("#3c4a86"), Color("#5a6cb0"), Color("#2e3468"), Color("#8a6ab0")][k % 4]))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#a8987f")); var r := p.rng
	for i in 420:                              # un tapis de papiers, de reçus, de brouillons
		var x := r.randi() % 800 - 10; var y := r.randi() % 500 - 8; var w := 14 + r.randi() % 26; var h := 9 + r.randi() % 16; var c: Color = [Color("#b8a88c"), Color("#c8bca4"), Color("#a89a90"), Color("#b4a498"), Color("#9c9298")][r.randi() % 5]
		p.r(x + 1, y + 1, w, h, Color("#75685f")); p.r(x, y, w, h, c); p.r(x, y, w, 1, c.lightened(.22)); if i % 3 == 0: for k in 3: p.r(x + 3, y + 3 + k * 3, w - 8, 1, c.darkened(.25))
	for i in 200: p.r(r.randi() % 800, r.randi() % 500, 2, 1, Color("#ded2bc"))

func build() -> void:
	rng.seed = 5
	lid(ring(C, 700, 34), 0, "ground", Color.WHITE, Vector2.ZERO)
	# la corbeille : son grillage s'évase jusqu'au-dessus de nous
	for i in 40:
		var a := i * TAU / 40; var b := (i + 1) * TAU / 40; var p := Vector2.from_angle(a); var q := Vector2.from_angle(b)
		for k in 3:
			var r0 := 690.0 + k * 34; var r1 := r0 + 34; var z0 := k * 120.0; quad(Vector3(C.x + q.x * r1, C.y + q.y * r1, z0 + 120), Vector3(C.x + p.x * r1, C.y + p.y * r1, z0 + 120), Vector3(C.x + p.x * r0, C.y + p.y * r0, z0), Vector3(C.x + q.x * r0, C.y + q.y * r0, z0), Vector3(-p.x, -p.y, 0), "wire", Vector2(36, 40), Color(1, 1, 1.05), .7)
		if i % 2 == 0: beam(Vector3(C.x + p.x * 690, C.y + p.y * 690, 0), Vector3(C.x + p.x * 800, C.y + p.y * 800, 380), 12, 8, "blank", Color("#8a94b0"))
	for z: Array in [[120, 726], [240, 760], [370, 800]]: annulus(C, z[1] - 9, z[1] + 9, z[0], "blank", Color("#b4c0dc"), 44)
	floor_(Vector3(-900, -900, -60), Vector2(4400, 3600), "blank", Color("#1c1830"))
	_heaps(); _camp(); _people(); _lights()
	for i in 5:                                # ce qu'on jette là-haut finit par arriver
		done(); var t: String = ["letter", "win", "floppy", "letter", "folder"][i]; var h := Vector2(_tile(t).size) * 1.5; quad(Vector3(-h.x, -h.y, 0), Vector3(h.x, -h.y, 0), Vector3(h.x, h.y, 0), Vector3(-h.x, h.y, 0), Vector3(0, 0, 1), t, h * 2 / 3, Color(1.3, 1.2, 1.15, .98)); done("fall%d" % i)

func _ball(p: Vector3, rad: float) -> void:   # une boule de papier froissé
	var tint: Color = [Color(1.22, 1.14, .96), Color(1.28, 1.10, .74), Color(1.05, 1.08, 1.10), Color(1.30, 1.0, .86)][rng.randi() % 4]; var o: Array = []
	for j in 4: for i in 7: var a := i * TAU / 7 + j * .4; var b := j * .52; o.append(p + Vector3(cos(a) * cos(b), sin(a) * cos(b), sin(b) + .25) * rad * rng.randf_range(.78, 1.12))
	for j in 3: for i in 7:
		var q := [o[(j + 1) * 7 + i], o[(j + 1) * 7 + (i + 1) % 7], o[j * 7 + (i + 1) % 7], o[j * 7 + i]]; var n: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[3] as Vector3) - q[0]).normalized(); if n.z < 0: n = -n
		var g := 1.24 + .46 * clampf(n.dot(Vector3(-.4, -.4, .8)), 0, 1); quad(q[0], q[1], q[2], q[3], n, "paper", Vector2(13, 10), Color(tint.r * g, tint.g * g, tint.b * g, .98), .9, Vector2(i * 13, j * 10))
	lid(PackedVector2Array(range(7).map(func(i: int) -> Vector2: return Vector2(o[21 + i].x, o[21 + i].y))), o[21].z, "paper", Color(tint, .98))

func _heaps() -> void:                     # tout autour, des montagnes : ce que l'utilisateur a jeté
	for i in 88:
		var a := i * 2.399; var k := sqrt((i % 44) / 44.0); var rad := 470 + 200 * k; var p := C + Vector2.from_angle(a) * rad; if p.distance_to(Vector2(1200, 1400)) < 150: continue
		if p.distance_to(Vector2(1650, 790)) < 150: continue
		var up := maxf(0, rad - 500) * rng.randf_range(.3, .9); _ball(Vector3(p.x, p.y, up), rng.randf_range(34, 70))
	for i in 44:                               # des fenêtres cassées, des disquettes, des dossiers, plantés dans le tas
		var a := i * 1.71 + .3; var rad := rng.randf_range(480, 640); var p := C + Vector2.from_angle(a) * rad; if p.distance_to(Vector2(1200, 1400)) < 150: continue
		if p.distance_to(Vector2(1650, 790)) < 140: continue
		var key: String = ["win", "win2", "floppy", "folder", "letter", "win"][rng.randi() % 6]; var t := _tile(key); var w := t.size.x * 3.0; var h := t.size.y * 3.0; var z := maxf(0, rad - 480) * .5 + 10; var tilt := rng.randf_range(.25, .9); var turn := rng.randf_range(-.45, .45)
		var u := Vector3(cos(turn), sin(turn), rng.randf_range(-.2, .2)) * w / 2; var v := Vector3(-sin(turn) * cos(tilt), cos(turn) * cos(tilt), -sin(tilt)) * h; var o := Vector3(p.x, p.y, z + h * sin(tilt))
		quad(o - u, o + u, o + u + v, o - u + v, Vector3(0, sin(tilt), cos(tilt)), key, Vector2(t.size), Color(1.15, 1.1, 1.1, .98)); quad(o - u + Vector3(4, 6, -5), o + u + Vector3(4, 6, -5), o + u + v + Vector3(4, 6, -5), o - u + v + Vector3(4, 6, -5), Vector3(0, sin(tilt), cos(tilt)), "blank", Vector2(t.size), Color("#3a3040", .98))

func _camp() -> void:
	floor_(Vector3(C.x - 135, C.y - 105, 3), Vector2(270, 270), "rug", Color(.95, .92, .95, .98))
	for i in 9: var a := i * TAU / 9; box(Vector3(C.x + cos(a) * 34 - 8, C.y + 30 + sin(a) * 30 - 7, 3), Vector3(16, 14, 11), "blank", "blank", Color("#7a7484"))      # le feu, dans un cercle de touches de clavier
	for i in 4: var a := i * .8; beam(Vector3(C.x - cos(a) * 24, C.y + 30 - sin(a) * 20, 8), Vector3(C.x + cos(a) * 24, C.y + 30 + sin(a) * 20, 14), 8, 7, "plank")
	is_ = Vector4(5, 8, 0, 0); for i in 5: var a := i * PI / 5; var e := Vector2.from_angle(a) * 27; quad(Vector3(C.x - 4, C.y + 26, 96 + i * 5), Vector3(C.x + 4, C.y + 26, 96 + i * 5), Vector3(C.x + e.x, C.y + 30 + e.y, 10), Vector3(C.x - e.x, C.y + 30 - e.y, 10), Vector3(0, 1, 0), "blank", Vector2(9, 22))
	is_ = Vector4.ZERO; lamp(Vector3(C.x, C.y + 40, 80), 520, Color(1, .60, .28, 1.9), .14, 190); lamp(Vector3(C.x, C.y + 20, 260), 950, Color(1, .56, .34, .62), .08)
	# une tente : une fenêtre pliée en deux
	for s: float in [-1, 1]: quad(Vector3(830, 610, 120), Vector3(1010, 610, 120), Vector3(1010, 610 + s * 88, 0), Vector3(830, 610 + s * 88, 0), Vector3(0, s * .8, .6), "win2" if s < 0 else "win", Vector2(60, 40), Color(1.05, 1.0, 1.02, .98))
	lamp(Vector3(1040, 625, 40), 150, Color(1, .8, .5, 1.0), 0, 0); floor_(Vector3(1015, 575, 4), Vector2(66, 80), "quilt")
	# l'établi des add-ons, la télé qui dit le pire, l'enseigne
	box(Vector3(1370, 540, 0), Vector3(192, 40, 92), "plank", "plank", Color(1.1, 1.0, .95), "shelf"); lamp(Vector3(1466, 620, 80), 210, Color(.6, .9, 1.0, .9), 0, 40)
	box(Vector3(1560, 690, 0), Vector3(162, 12, 104), "plank", "blank", Color(.62, .56, .52)); quad(Vector3(1560, 700, 112), Vector3(1722, 700, 112), Vector3(1722, 812, 40), Vector3(1560, 812, 40), Vector3(0, .5, .8), "tv", Vector2(54, 44), Color(1.1, 1.05, 1.0, 1.0)); lamp(Vector3(1630, 850, 60), 230, Color(.35, .95, .85, 1.0), .1, 60)
	for x: float in [1090, 1306]: box(Vector3(x, 506, 0), Vector3(12, 12, 190), "plank", "plank")
	quad(Vector3(1088, 520, 196), Vector3(1318, 520, 196), Vector3(1318, 522, 128), Vector3(1088, 522, 128), Vector3(0, 1, 0), "board_", Vector2(92, 22), Color(1.5, 1.4, 1.2)); lamp(Vector3(1203, 590, 170), 210, Color(1, .8, .5, 1.0))
	box(Vector3(850, 900, 0), Vector3(130, 60, 26), "folder", "quilt"); box(Vector3(850, 900, 26), Vector3(28, 60, 12), "blank", "blank", Color("#efe8da"))      # un lit
	for q: Array in [[Vector3(950, 1040, 0), .3], [Vector3(1010, 1080, 6), -.4], [Vector3(1360, 1030, 0), .2]]: var u := Vector3(cos(q[1]), sin(q[1]), 0) * 50; var v := Vector3(-sin(q[1]), cos(q[1]), 0) * 66; quad(q[0] - u + Vector3(0, 0, 4), q[0] + u + Vector3(0, 0, 4), q[0] + u + v + Vector3(0, 0, 4), q[0] - u + v + Vector3(0, 0, 4), Vector3(0, 0, 1), "letter", Vector2(34, 22), Color(1, 1, 1, .98))
	# la trappe du Bus : la seule sortie
	box(Vector3(1130, 1230, 0), Vector3(150, 110, 10), "blank", "blank", Color("#5a6080")); box(Vector3(1144, 1242, 10), Vector3(122, 86, 1), "", "blank", Color("#141024")); lamp(Vector3(1205, 1290, 30), 190, Color(.4, .8, 1, 1.0), 0, 90); for i in 4: box(Vector3(1150, 1250 + i * 20, 12), Vector3(110, 6, 3), "blank", "blank", Color("#aeb8d8"))

func _people() -> void:                    # ceux que le joueur a arrêtés dans la forêt, assis autour du feu
	for q: Array in [[Vector2(1324, 776), Color("#b79bff"), 2.7], [Vector2(1306, 896), Color("#8fd07a"), 2.3], [Vector2(1190, 950), Color("#ffb45e"), 2.2], [Vector2(1214, 706), Color("#7fd0ff"), 2.4]]:
		done(); _person(q[1], false, q[2]); done("", Vector3(q[0].x, q[0].y, 4))
	done(); box(Vector3(-22, -16, 0), Vector3(44, 32, 32), "body_side", "blank", Color("#9aa0b8"), "body_face"); box(Vector3(-30, -8, 6), Vector3(8, 16, 16), "blank", "blank", Color("#d8a850")); done("", Vector3(1420, 850, 0))
	folk(3, [Vector3(1480, 700, 0), Vector3(1440, 960, 0), Vector3(1080, 1130, 0)], 26, [], .4, 1.7)

func _lights() -> void:                    # des guirlandes de voyants
	for q: Array in [[Vector3(800, 480, 200), Vector3(1200, 446, 200)], [Vector3(1200, 446, 200), Vector3(1640, 560, 210)], [Vector3(800, 480, 200), Vector3(720, 1010, 190)], [Vector3(1640, 560, 210), Vector3(1700, 1050, 190)]]:
		var l := sag(q[0], q[1], 60, 14); tube(l, 1.6, "blank", Color("#4a4460"), 3); for i in range(1, 14): var c := LEDS[i % 5]; is_ = Vector4(3, .4, .12, i * .37); box((l[i] as Vector3) - Vector3(4, 4, 11), Vector3(8, 8, 10), "lit", "lit", c); is_ = Vector4.ZERO; halo((l[i] as Vector3) - Vector3(0, 0, 6), 26, c, .5); if i % 4 == 2: lamp((l[i] as Vector3) + Vector3(0, 0, -30), 170, Color(c, .55))
	for p: Vector2 in [Vector2(800, 480), Vector2(1640, 560), Vector2(720, 1010), Vector2(1700, 1050)]: tube([Vector3(p.x, p.y, 0), Vector3(p.x, p.y, 205)], 5, "plank", Color.WHITE, 5)

func live(dt: float) -> void:
	walk(dt)
	for i in 5:
		var k := fposmod(time * .06 + i * .21, 1.0); var p: Vector2 = [Vector2(880, 520), Vector2(1560, 470), Vector2(700, 960), Vector2(1380, 1120), Vector2(1650, 900)][i]
		put("fall%d" % i, Vector3(p.x + 50 * sin(time * .9 + i), p.y, 620 * (1 - k) + 14), sin(time * .7 + i * 2) * .8); var n: Node3D = movers["fall%d" % i]; n.rotation.x = .7 * sin(time * 1.1 + i); n.rotation.y = .7 * cos(time * .8 + i)
