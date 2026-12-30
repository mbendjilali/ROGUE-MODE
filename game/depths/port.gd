extends DepthPlace
## The Port : le modem. Une jetée au bord d'une mer de lumière, là où la bouteille est arrivée, et par où l'on part. L'aube n'est
## pas un regard : ici, pour la première fois, la lumière ne brûle pas.

func _init() -> void:
	title = "THE PORT"; sub = "the modem. it is light, and it does not burn"
	eye = Vector2(800, 1250); bounds = Rect2(200, 40, 2000, 1360); start = Vector2(420, 250); her = Vector2(1210, 706); look = Vector2(0, -1)
	says = "it does not burn."
	mood = {sky = Color(.50, .42, .62), face = Color(.62, .44, .60), flank = Color(.38, .29, .52), mist = Color(.30, .26, .50), abyss = Color(.24, .24, .50), thick = .3, bottom = 600.0, over_ = .7,
		tone_a = Color(1.0, 1.0, 1.0), tone_b = Color(1.0, .98, 1.02), air = 6, air_tint = Color(1.0, .92, .75), cool = 0.0, grade_low = Color(.03, .014, .03)}

func tiles() -> void:
	wood_tiles()
	paint.tile("sea", 200, 120, func(p: DepthPaint) -> void:
		p.fill(Color("#6a78c0")); for i in 420: var c: Color = [Color("#7a8ad0"), Color("#5a68b0"), Color("#8c90d2"), Color("#6078b8")][i % 4]; p.r(p.rng.randi() % 200, p.rng.randi() % 120, 6 + p.rng.randi() % 16, 1, c)
		for i in 60: p.r(p.rng.randi() % 200, p.rng.randi() % 120, 3 + p.rng.randi() % 7, 1, Color("#f0b8c0")))
	paint.tile("glint", 60, 120, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); for y in range(0, 120, 2): var k := 1 - absf(p.rng.randf_range(-1, 1)) * .6; var w := int(8 + 40 * p.rng.randf() * k); p.r(30 - w / 2 + p.rng.randi() % 9 - 4, y, w, 1, Color("#ffe6a8") if y % 4 else Color("#ffc890"), .95))
	paint.tile("glint2", 180, 120, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); for i in 130: var x := int(90 + p.rng.randfn(0, 34)); p.r(clampi(x, 4, 160), p.rng.randi() % 60 * 2, 4 + p.rng.randi() % 14, 1, [Color("#ffd29a"), Color("#ffb08a"), Color("#ffe8b8")][i % 3], .8))
	paint.tile("deck", 48, 96, func(p: DepthPaint) -> void:
		p.fill(Color("#a87858")); for y in range(0, 96, 6): p.r(0, y, 48, 1, Color("#5e4048")); p.r(0, y + 1, 48, 1, Color("#d8a47a")); p.px(3, y + 3, Color("#4a3440")); p.px(44, y + 3, Color("#4a3440"))
		p.grain(30, Color("#8c6250"), 9))
	paint.tile("stone", 60, 40, func(p: DepthPaint) -> void: p.fill(Color("#8a7a98")); for j in 4: for i in 4: p.r(i * 16 - (j % 2) * 8, j * 10, 15, 9, [Color("#9a8aa6"), Color("#827492"), Color("#a894a8")][(i + j * 2) % 3]))
	paint.tile("ground", 800, 500, func(p: DepthPaint) -> void:
		p.fill(Color("#b09098")); for i in 260: p.r(p.rng.randi() % 800, p.rng.randi() % 500, 6 + p.rng.randi() % 20, 2, Color("#c0a0a0") if i % 2 else Color("#9c8090"))
		for i in 300: p.r(p.rng.randi() % 800, p.rng.randi() % 500, 2, 1, Color("#dcc0b0"))
		p.text("COM 1", 250, 390, Color("#f4dcc8"), 20))
	paint.tile("tower_", 60, 60, func(p: DepthPaint) -> void: p.fill(Color("#e8dccb")); p.r(0, 14, 60, 12, Color("#d8594a")); p.r(0, 40, 60, 12, Color("#d8594a")); for i in 5: p.r(4 + i * 12, 30, 5, 6, Color("#5a4460")))
	paint.tile("modem", 70, 26, func(p: DepthPaint) -> void: p.fill(Color("#d8cdb8")); p.r(0, 0, 70, 2, Color("#fff4e0")); p.r(0, 22, 70, 4, Color("#9a8c84")); p.text("28.8", 4, 14, Color("#6a5460"), 13); for i in 6: p.r(26 + i * 7, 8, 4, 4, [Color("#ff5a40"), Color("#ffce50"), Color("#6de08a")][i % 3], 1); p.r(26 + i * 7, 14, 4, 1, Color("#8a7a80")))
	paint.tile("hull", 40, 14, func(p: DepthPaint) -> void: p.fill(Color("#f6ecdc")); p.r(0, 12, 40, 2, Color("#c8b0b0")); for i in 5: p.r(3 + i * 8, 5, 5, 1, Color("#8a86a8")))

func build() -> void:
	rng.seed = 9
	is_ = Vector4(4, 1.2, 1.6, 0); floor_(Vector3(-900, -1400, -70), Vector2(4300, 4300), "sea"); is_ = Vector4(4, 0, 2.4, 0); floor_(Vector3(1120, -1400, -69), Vector2(180, 2300), "glint"); is_ = Vector4(4, 0, 1.7, 0); floor_(Vector3(940, -1400, -69.5), Vector2(540, 2300), "glint2"); is_ = Vector4.ZERO
	for i in 5: lamp(Vector3(1210, -160 + i * 210, 120), 760 - i * 60, Color(1, .62 + i * .03, .36, 1.05 - i * .13))
	# le quai, puis la jetée
	var quay := PackedVector2Array([Vector2(0, 1080), Vector2(620, 1080), Vector2(690, 1010), Vector2(1080, 1010), Vector2(1340, 1010), Vector2(1700, 1010), Vector2(1790, 1090), Vector2(2500, 1090), Vector2(2500, 1700), Vector2(0, 1700)])
	lid(quay, 0, "ground", Color.WHITE, Vector2.ZERO); var l := quay.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
	wall(l, 0, -90, "stone", Color(1.05, 1, 1.05), true, .6)
	for y: float in [640, 780, 900]: for s: float in [-1, 1]: box(Vector3(1210 + s * 62 - 9, y, -90), Vector3(18, 18, 118), "plank", "plank", Color(1.1, 1.0, 1.05))
	box(Vector3(1138, 620, -14), Vector3(144, 392, 14), "plank", "deck", Color(1.05, 1.0, 1.0)); box(Vector3(1080, 560, -14), Vector3(260, 84, 14), "plank", "deck", Color(1.05, 1.0, 1.0))
	for q: Vector2 in [Vector2(1086, 566), Vector2(1322, 566), Vector2(1086, 626), Vector2(1322, 626)]: box(Vector3(q.x, q.y, -90), Vector3(14, 14, 126), "plank", "blank", Color("#c89878"))
	# la ligne : un câble qui s'en va au large, et ce qui y passe
	var line_: Array = [Vector3(700, 1040, 6), Vector3(760, 960, -40)]; for i in 16: line_.append(Vector3(790 + 26 * sin(i * .8) - i * 6, 900 - i * 120, -66))
	tube(line_, 7, "blank", Color("#4a3a5c"), 5); for i in range(2, 17): is_ = Vector4(3, .55, .72, -i * .13); box((line_[i] as Vector3) + Vector3(-9, -9, 2), Vector3(18, 18, 9), "lit", "lit", Color("#ff8a5a")); is_ = Vector4.ZERO; halo((line_[i] as Vector3) + Vector3(0, 0, 14), 44, Color(1, .6, .4), .45)
	_tower(); _boats(); _things()
	folk(5, [Vector3(500, 1190, 0), Vector3(900, 1130, 0), Vector3(1500, 1120, 0), Vector3(2000, 1240, 0)], 24, [], .5, 1.3)

func _tower() -> void:                     # le phare, posé sur le modem
	box(Vector3(1470, 850, -90), Vector3(330, 210, 90), "stone", "stone", Color(1.0, .95, 1.05)); box(Vector3(1500, 870, 0), Vector3(270, 150, 70), "modem", "blank", Color(.98, .92, .88), "modem")
	can(Vector2(1590, 940), 46, 70, 226, "tower_", "", Color(1.05, 1.0, 1.0), 16); can(Vector2(1590, 940), 58, 226, 236, "plank", "plank", Color(1.1, 1, 1), 16); can(Vector2(1590, 940), 30, 236, 270, "lit", "", Color(1, .95, .75), 12); can(Vector2(1590, 940), 40, 270, 282, "plank", "blank", Color("#d8594a"), 12); halo(Vector3(1590, 965, 270), 150, Color(1, .86, .56), .7)
	for k: float in [0, 1]: tube([Vector3(1690 + k * 56, 890, 70), Vector3(1694 + k * 60, 880, 210)], 5, "blank", Color("#5a4a68"), 5)

func _boats() -> void:                     # des lettres pliées en bateaux
	done()
	for i in 4:
		var s := [1.7, 1.35, 1.1, .9][i] as float
		for k: float in [-1, 1]:
			quad(Vector3(-62, 0, 34) * s, Vector3(62, 0, 34) * s, Vector3(38, k * 22, 0) * s, Vector3(-38, k * 22, 0) * s, Vector3(0, k * .8, .4), "hull", Vector2(40, 14), Color(1.5, 1.45, 1.35, .98) if k > 0 else Color(1.0, .92, 1.05, .98)); quad(Vector3(-4, 0, 74) * s, Vector3(4, 0, 74) * s, Vector3(26, k * 9, 16) * s, Vector3(-26, k * 9, 16) * s, Vector3(0, k * .8, .4), "hull", Vector2(20, 20), Color(1.6, 1.5, 1.4, .98) if k > 0 else Color(1.1, 1.0, 1.1, .98))
		halo(Vector3(0, 26, 10), 34 * s, Color(1, .8, .5), .4); done("boat%d" % i)
	# la bouteille
	tube([Vector3(-20, 0, 4), Vector3(12, 0, 6)], 9, "blank", Color("#8fe0b0"), 7); tube([Vector3(12, 0, 6), Vector3(27, 0, 8)], 4, "blank", Color("#a8f0c8"), 6); box(Vector3(26, -4, 4), Vector3(6, 8, 8), "blank", "blank", Color("#b8784a")); box(Vector3(-13, -4, 6), Vector3(18, 8, 9), "blank", "blank", Color("#fff4dc")); done("bottle")

func _things() -> void:
	for q: Vector2 in [Vector2(720, 1060), Vector2(1030, 1050), Vector2(1400, 1050), Vector2(560, 1130), Vector2(1960, 1140)]: can(q, 13, 0, 30, "plank", "blank", Color("#6a5068"), 9)
	for q: Array in [[Vector2(880, 1100), Vector3(70, 50, 44)], [Vector2(950, 1120), Vector3(52, 44, 36)], [Vector2(890, 1112), Vector3(46, 40, 78)], [Vector2(1470, 1130), Vector3(74, 54, 50)], [Vector2(480, 1190), Vector3(80, 60, 56)]]: box(Vector3(q[0].x, q[0].y, 0), q[1], "plank", "plank", Color(1.1, 1.0, 1.0))
	for q: Vector2 in [Vector2(1110, 1030), Vector2(1306, 1030), Vector2(700, 1160), Vector2(1560, 1050)]: tube([Vector3(q.x, q.y, 0), Vector3(q.x, q.y, 104)], 4, "blank", Color("#5a4460"), 5); box(Vector3(q.x - 9, q.y - 9, 100), Vector3(18, 18, 18), "lit", "lit", Color(1, .88, .60)); halo(Vector3(q.x, q.y + 8, 110), 60, Color(1, .8, .5), .6)
	for i in 16: var p := Vector3(rng.randf_range(100, 2300), rng.randf_range(-200, 520), -70); if absf(p.x - 1210) > 180: dome(p, rng.randf_range(18, 46), "stone", Color(.75, .68, .82), .6, 8, 3)

func live(dt: float) -> void:
	walk(dt)
	for i in 4: var p: Vector2 = [Vector2(960, 540), Vector2(1500, 460), Vector2(640, 380), Vector2(1330, 250)][i]; put("boat%d" % i, Vector3(p.x + 14 * sin(time * .3 + i), p.y - fposmod(time * 6, 60) * .2, -66 + 3 * sin(time * 1.3 + i)), .5 - i * .4 + .06 * sin(time * .8 + i)); (movers["boat%d" % i] as Node3D).rotation.y = .06 * sin(time * 1.1 + i * 2)
	put("bottle", Vector3(1040 + 6 * sin(time * .5), 716 + 4 * cos(time * .4), -64 + 2 * sin(time * 1.7)), .4 + .2 * sin(time * .6))
