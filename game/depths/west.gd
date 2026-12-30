extends DepthPlace
## Legacy : les vieux connecteurs d'extension. Une rue de l'Ouest dont chaque façade est une carte plantée dans sa fente, et où
## vivent les pilotes de périphériques. Le soleil n'est pas à ROGUE, mais il brûle : c'est le joueur qui le fait tourner.

func _init() -> void:
	title = "LEGACY"; sub = "the old slots. the drivers still live here, and one bus a day"
	eye = Vector2(800, 1500); bounds = Rect2(120, 40, 2450, 1330); start = Vector2(500, 205); her = Vector2(1096, 872); look = Vector2(.3, -.9)
	says = "they are looking for me. nice picture."
	mood = {sky = Color(.40, .28, .46), face = Color(.42, .28, .44), flank = Color(.30, .19, .38), mist = Color(.42, .20, .24), abyss = Color(.07, .30, .36), thick = 1.1, bottom = 900.0, over_ = .8,
		tone_a = Color(1.04, .98, .92), tone_b = Color(.98, .92, .96), air = 2, air_tint = Color(1.0, .86, .60), cool = 0.0, bleach = .10, grade_low = Color(.02, .008, .02), grade_high = Color(1.0, .99, .96)}
	scans = [{at = Vector2(-2300, 2500), reach = 9000.0, power = 1.0, tint = Color(1.0, .72, .45), tall = .085, rings = 0.0, bulb = false}]

func _front(key: String, name_: String, small: String, base: Color, trim: Color, kind: int) -> void:
	paint.tile(key, 84, 62, func(p: DepthPaint) -> void:
		var dark := base.darkened(.32); p.fill(base)
		for x in range(0, 84, 7): p.r(x, 0, 1, 62, dark); p.r(x + 1, 0, 1, 62, base.lightened(.10))
		p.grain(36, base.darkened(.15), 2, 5)
		p.r(0, 0, 84, 3, trim); p.r(0, 3, 84, 1, trim.darkened(.4)); p.r(0, 26, 84, 2, trim); p.r(0, 28, 84, 1, dark)
		p.r(5, 6, 74, 17, Color("#f0dcae")); p.frame(5, 6, 74, 17, Color("#5a2f22")); p.mid(name_, 21, Color("#7a1f1a"), 20)
		if small: p.r(13, 24, 58, 10, Color("#3a2224")); p.mid(small, 33, Color("#ffd99a"), 13)
		for q: Array in [[7, 36], [63, 36]]:      # des fenêtres : ce sont des puces, avec leurs pattes
			p.r(q[0], q[1], 14, 14, Color("#2a1c2c")); p.r(q[0] + 2, q[1] + 2, 10, 10, Color("#ffcf74") if kind != 3 else Color("#7fe0d8"), .9); p.r(q[0] + 6, q[1] + 2, 1, 10, Color("#5a2f22")); p.r(q[0] + 2, q[1] + 6, 10, 1, Color("#5a2f22")); for i in 4: p.r(q[0] - 1, q[1] + 1 + i * 4, 1, 2, Color("#e8c060")); p.r(q[0] + 14, q[1] + 1 + i * 4, 1, 2, Color("#e8c060"))
		p.r(31, 36, 22, 26, Color("#2c1420")); p.r(32, 40, 9, 17, trim.darkened(.15)); p.r(43, 40, 9, 17, trim.darkened(.15)); for i in 5: p.r(32, 42 + i * 3, 9, 1, trim.darkened(.45)); p.r(43, 42 + i * 3, 9, 1, trim.darkened(.45))
		for x in range(1, 84, 4): p.r(x, 58, 3, 4, Color("#f2c14e")); p.r(x, 58, 3, 1, Color("#fff0b0")))      # les contacts dorés : la carte est plantée dans sa fente

func tiles() -> void:
	wood_tiles()
	paint.tile("cap_top", 60, 60, func(p: DepthPaint) -> void: p.fill(Color("#a8b4c8")); p.disc(30, 30, 21, Color("#c8d2e2")); p.r(29, 10, 2, 40, Color("#7f8ea8")); p.r(10, 29, 40, 2, Color("#7f8ea8")))
	_front("f_saloon", "SALOON", "16 bit piano", Color("#a8503a"), Color("#f0b060"), 0); _front("f_wire", "TELEGRAPH", "28.8", Color("#5a7a86"), Color("#e8e0c8"), 1); _front("f_sheriff", "SHERIFF", "irq 7", Color("#8a6a4a"), Color("#d8c090"), 2)
	_front("f_hotel", "HOTEL VGA", "640 beds", Color("#7a4a78"), Color("#f0a8a0"), 3); _front("f_store", "STORE", "lpt1", Color("#6a7a4a"), Color("#e8d898"), 0); _front("f_bank", "BANK 0", "closed", Color("#94683a"), Color("#ffe0a0"), 1)
	paint.tile("ground", 860, 480, _ground)
	paint.tile("planks", 48, 24, func(p: DepthPaint) -> void:
		p.fill(Color("#9a6440")); for i in range(0, 48, 6): p.r(i, 0, 1, 24, Color("#5e3828")); p.r(i + 1, 0, 1, 24, Color("#b8804e"))
		p.grain(16, Color("#7c4c30"), 1, 7))
	paint.tile("shingle", 24, 24, func(p: DepthPaint) -> void:
		p.fill(Color("#6e5a5c")); for j in range(0, 24, 4): p.r(0, j, 24, 1, Color("#94787a")); for i in range(0, 24, 8): p.r(i + (j / 4 % 2) * 4, j, 1, 4, Color("#483a42")))
	paint.tile("cliff", 96, 80, func(p: DepthPaint) -> void:
		p.fill(Color("#b8603c")); for j in 14: p.r(0, j * 6 + j % 3, 96, 2 + j % 3, [Color("#d88850"), Color("#8e4434"), Color("#c87044"), Color("#a04c38")][j % 4])
		p.grain(70, Color("#8a4032"), 7, 2); p.grain(40, Color("#e8a064"), 6))
	paint.tile("river", 80, 60, func(p: DepthPaint) -> void:
		p.fill(Color("#1f8f98"), .35); for i in 40: p.r(p.rng.randi() % 80, p.rng.randi() % 60, 5 + p.rng.randi() % 9, 1, Color("#7fe8dc") if i % 3 else Color("#e8fff4"), .8))
	paint.tile("tank", 40, 34, func(p: DepthPaint) -> void:
		p.fill(Color("#7f8ea8")); for i in range(0, 40, 5): p.r(i, 0, 1, 34, Color("#5c6880")); p.r(i + 1, 0, 1, 34, Color("#a4b2c8"))
		p.r(0, 6, 40, 2, Color("#4a5268")); p.r(0, 26, 40, 2, Color("#4a5268")); p.text("1000uF", 3, 21, Color("#fff4dc"), 13))
	paint.tile("wanted", 36, 46, func(p: DepthPaint) -> void: p.fill(Color("#f2dfb4")); p.frame(0, 0, 36, 46, Color("#8a6038")); p.mid("WANTED", 11, Color("#5a2418"), 13); p.disc(18, 23, 9, Color("#2a78e8")); p.disc(18, 23, 7, Color("#1a2f9a")); p.r(14, 20, 3, 6, Color.WHITE); p.r(20, 20, 3, 6, Color.WHITE); p.mid("MODE 4", 43, Color("#5a2418"), 13))
	paint.tile("wheel_", 14, 14, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.disc(7, 7, 6, Color("#5e3828")); p.disc(7, 7, 4, DepthPaint.HOLE); p.r(6, 1, 2, 12, Color("#7c4c30")); p.r(1, 6, 12, 2, Color("#7c4c30")))
	paint.tile("rails", 24, 16, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); for i in range(0, 24, 6): p.r(i, 1, 3, 14, Color("#6d4326")); p.r(i, 1, 3, 1, Color("#a06840"))
		p.r(0, 4, 24, 1, Color("#fff0dc")); p.r(0, 11, 24, 1, Color("#fff0dc")))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#d49a62")); var r := p.rng
	for i in 130: p.r(r.randi() % 860, r.randi() % 480, 10 + r.randi() % 40, 1 + r.randi() % 4, [Color("#c88c56"), Color("#e0a970"), Color("#cc9058")][i % 3])
	for i in 900: p.r(r.randi() % 860, r.randi() % 480, 1 + r.randi() % 2, 1, Color("#eabb84") if i % 2 else Color("#b87a4c"))
	for i in 26:                               # sous la poussière, le circuit
		var a := Vector2(r.randi() % 108, r.randi() % 60) * 8; var d := r.randi() % 8; var l := PackedVector2Array([a])
		for k in 3: a += Vector2.from_angle(d * PI / 4) * (16 + r.randi() % 5 * 8); l.append(a); d += 1 if r.randf() < .5 else -1
		p.way(l, Color("#7fa07a")); p.r(a.x - 1, a.y - 1, 3, 3, Color("#f2d080"))
	for y: int in [228, 236, 262, 270]:        # les ornières de la diligence
		for x in range(40, 700, 3): p.r(x, y + int(2 * sin(x * .05 + y)), 3, 1, Color("#b07448"))
	for i in 60: var x := r.randi() % 860; var y := r.randi() % 480; p.r(x, y, 3, 2, Color("#a8a0a0")); p.r(x, y, 3, 1, Color("#d8d0cc"))
	for i in 34: var x := r.randi() % 860; var y := r.randi() % 480; for k in 4: p.r(x + k - 2, y - (k * 7) % 4, 1, 3, Color("#7a8a4a"))

func build() -> void:
	rng.seed = 3
	var land := PackedVector2Array([Vector2(0, 0), Vector2(1840, 0), Vector2(1800, 170), Vector2(1860, 300), Vector2(1790, 430), Vector2(1840, 560), Vector2(1770, 700), Vector2(1810, 860), Vector2(1730, 980), Vector2(1790, 1130), Vector2(1700, 1260), Vector2(1750, 1450), Vector2(0, 1450)]); var far := PackedVector2Array([Vector2(2580, 0), Vector2(2580, 1450), Vector2(2330, 1450), Vector2(2260, 1200), Vector2(2330, 980), Vector2(2240, 760), Vector2(2320, 520), Vector2(2230, 300), Vector2(2300, 0)])
	for d: PackedVector2Array in [land, far]:
		lid(d, 0, "ground", Color.WHITE, Vector2.ZERO); var l := d.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
		wall(l, 0, -240, "cliff", Color(1.1, 1.05, 1.0), true, .75)
	for q: Array in [[1690, 2420, -240], [1770, 2330, -480]]:      # les marches du canyon
		floor_(Vector3(q[0], -100, q[2]), Vector2(200, 1700), "ground", Color(.95, .85, .85)); floor_(Vector3(q[1] - 150, -100, q[2]), Vector2(220, 1700), "ground", Color(.95, .85, .85))
		wall(PackedVector2Array([Vector2(q[0] + 200, 1600), Vector2(q[0] + 200 - 20, 1100), Vector2(q[0] + 206, 700), Vector2(q[0] + 180, 300), Vector2(q[0] + 200, -100)]), q[2], q[2] - 240, "cliff", Color(1, .92, .92), false, .7); wall(PackedVector2Array([Vector2(q[1] - 150, -100), Vector2(q[1] - 130, 300), Vector2(q[1] - 156, 800), Vector2(q[1] - 150, 1600)]), q[2], q[2] - 240, "cliff", Color(1, .92, .92), false, .7)
	is_ = Vector4(4, 3, 9, 0); floor_(Vector3(1600, -500, -720), Vector2(1100, 2400), "river", Color(1.2, 1.2, 1.2)); is_ = Vector4.ZERO; lamp(Vector3(2060, 700, -640), 900, Color(.25, .75, .80, 1.6))
	# la rue : les façades au nord, plus hautes que ce qu'elles cachent
	var x := 170.0
	for q: Array in [["f_store", 0], ["f_wire", 26], ["f_saloon", 54], ["f_sheriff", 10], ["f_hotel", 66], ["f_bank", 20]]:
		_house(Vector2(x, 420), q[0], q[1]); x += 272
	for q: Array in [[Vector2(150, 1130), 0], [Vector2(470, 1150), 24], [Vector2(1010, 1130), 40], [Vector2(1390, 1160), 8]]: _back(q[0], q[1])
	_tank(Vector2(850, 1010)); _fan(Vector2(1640, 1010)); _train(); _things()
	folk(3, [Vector3(300, 700, 0), Vector3(900, 690, 0), Vector3(1400, 760, 0)], 26, [Color("#c8603a"), Color("#4a7a8a"), Color("#8a5a8a")], 0, 1.5); folk(2, [Vector3(1600, 720, 0), Vector3(1250, 900, 0), Vector3(1180, 1040, 0)], 22, [Color("#d8b060")], 0, 1.5)

func _house(p: Vector2, key: String, more: float) -> void:
	var w := 252.0; var high := 150.0 + more; var t := _tile(key)
	box(Vector3(p.x + 8, p.y - 40, 0), Vector3(w - 16, 170, high - 52), "planks", "shingle", Color(.95, .9, .95))
	var s := 186.0 / 186 * (high / 186.0)      # la façade : une carte debout
	quad(Vector3(p.x, p.y + 136, high), Vector3(p.x + w, p.y + 136, high), Vector3(p.x + w, p.y + 136, 0), Vector3(p.x, p.y + 136, 0), Vector3(0, 1, 0), key, Vector2(t.size.x, t.size.y), Color.WHITE, .92)
	box(Vector3(p.x, p.y + 126, high - 2), Vector3(w, 10, 4), "planks", "planks", Color(1.2, 1.1, 1.0)); stops.append(Rect2(p.x, p.y - 30, w, 166))
	if s < 1.18: beam(Vector3(p.x, p.y + 172, 84), Vector3(p.x + w, p.y + 172, 84), 76, 5, "shingle", Color(1.05, 1.0, 1.0))      # l'auvent, et sa promenade
	for k in 4: box(Vector3(p.x + 8 + k * 78, p.y + 200, 0), Vector3(7, 7, 84), "blank", "", Color("#a86a44"))
	floor_(Vector3(p.x, p.y + 136, 6), Vector2(w, 74), "planks", Color(1.1, 1.0, .95)); quad(Vector3(p.x, p.y + 210, 6), Vector3(p.x + w, p.y + 210, 6), Vector3(p.x + w, p.y + 210, 0), Vector3(p.x, p.y + 210, 0), Vector3(0, 1, 0), "planks", Vector2(w / 3, 2))

func _back(p: Vector2, more: float) -> void:
	box(Vector3(p.x, p.y, 0), Vector3(290, 150, 100 + more), "planks", "shingle", Color(.95, .88, .92)); box(Vector3(p.x + 190, p.y + 30, 100 + more), Vector3(34, 34, 40), "slab", "blank", Color(.7, .5, .5)); stops.append(Rect2(p.x, p.y, 290, 150))

func _tank(p: Vector2) -> void:            # le château d'eau : un gros condensateur sur pattes
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: beam(Vector3(p.x + s.x * 56, p.y + s.y * 46, 0), Vector3(p.x + s.x * 40, p.y + s.y * 34, 130), 10, 9, "plank", Color(1.2, 1.1, 1.0)); beam(Vector3(p.x + s.x * 56, p.y - s.x * s.y * 46, 10), Vector3(p.x + s.x * 40 * -1, p.y + 34, 120), 5, 4, "plank")
	can(p, 66, 128, 236, "tank", "cap_top", Color(1.1, 1.1, 1.05), 18); can(p, 72, 126, 132, "plank", "", Color.WHITE, 18); stops.append(Vector3(p.x, p.y, 62))

func _fan(p: Vector2) -> void:             # l'éolienne : un ventilateur de boîtier
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: beam(Vector3(p.x + s.x * 40, p.y + s.y * 34, 0), Vector3(p.x + s.x * 8, p.y + s.y * 8, 210), 7, 6, "plank", Color(1.2, 1.1, 1.0))
	stops.append(Vector3(p.x, p.y, 20)); done()
	for i in 7: var a := i * TAU / 7; var e := Vector3(cos(a), 0, sin(a)); var f := Vector3(cos(a + .5), 0, sin(a + .5)); quad(e * 16, e * 82, f * 82 + Vector3(0, 12, 0), f * 16 + Vector3(0, 12, 0), Vector3(0, 1, .2), "blank", Vector2(22, 10), Color("#a8b0c4") if i % 2 else Color("#8890a8"))
	can(Vector2.ZERO, 14, -8, 8, "blank", "blank", Color("#e8c060"), 8); done("fan", Vector3(p.x, p.y + 22, 218))

func _train() -> void:                     # le pont de bois, et le train qui part vers la mine
	var a := Vector3(1540, 690, 0); var b := Vector3(2580, 745, 0); beam(a, b, 70, 6, "planks", Color(1.0, .95, .95)); beam(a + Vector3(0, 0, 7), b + Vector3(0, 0, 7), 50, 0, "rails")
	for i in 7: var p := a.lerp(b, .30 + i * .062); for s: float in [-1, 1]: beam(Vector3(p.x, p.y + s * 60, -720), Vector3(p.x, p.y + s * 26, -4), 12, 12, "plank", Color(1.0, .9, .9)); beam(Vector3(p.x, p.y - s * 58, -480), Vector3(p.x, p.y + s * 26, -40), 7, 7, "plank", Color(.9, .8, .8))
	for z: float in [-130, -330]: for s: float in [-1, 1]: beam(Vector3(1800, 703 + s * 32, z), Vector3(2310, 730 + s * 32, z), 8, 9, "plank", Color(1.0, .9, .9))
	done()
	can(Vector2.ZERO, 1, 0, 1, "blank", ""); var s := 18.0; box(Vector3(-70, -20, 10), Vector3(96, 40, 34), "tank", "blank", Color("#5a4a58")); box(Vector3(-116, -24, 10), Vector3(46, 48, 62), "planks", "shingle", Color(1.0, .7, .6)); can(Vector2(8, 0), 9, 44, 74, "blank", "blank", Color("#2a1c28"), 8); box(Vector3(26, -s, 6), Vector3(16, 36, 22), "planks", "blank", Color("#c8483a"))
	for i in 3: box(Vector3(-210 - i * 88, -21, 10), Vector3(78, 42, 32), "planks", "planks", Color(1.05, .95, .9)); for k in 6: box(Vector3(-204 - i * 88 + k % 3 * 23, -15 + k / 3 * 15, 42), Vector3(20, 14, 15), "blank", "blank", [Color("#4fb0ff"), Color("#ff5a4a"), Color("#6de08a"), Color("#ffd257")][(k + i) % 4])
	done("train")

func _things() -> void:
	for q: Array in [[Vector3(1012, 742, 0)], [Vector3(620, 640, 0)]]: box(q[0], Vector3(6, 6, 58), "blank", "", Color("#7c4c30")); quad(q[0] + Vector3(-51, 0, 104), q[0] + Vector3(57, 0, 104), q[0] + Vector3(57, 40, 8), q[0] + Vector3(-51, 40, 8), Vector3(0, 1, 0), "wanted", Vector2(36, 46))
	for q: Vector2 in [Vector2(530, 675), Vector2(1240, 672), Vector2(300, 990), Vector2(1330, 1090)]: can(q, 17, 0, 36, "planks", "coil", Color(1.05, .95, .9), 10); stops.append(Vector3(q.x, q.y, 15))
	for q: Vector2 in [Vector2(620, 960), Vector2(700, 960), Vector2(1310, 720)]: box(Vector3(q.x, q.y, 0), Vector3(70, 6, 5), "", "blank", Color("#7c4c30"))
	for q: Vector2 in [Vector2(1740, 560), Vector2(1700, 880), Vector2(1600, 1180), Vector2(2360, 420), Vector2(2380, 900), Vector2(230, 760)]:
		q += Vector2(rng.randf(), rng.randf()) * 9; can(q, 8, 0, 34 + rng.randf() * 26, "blank", "blank", Color("#5a8a4a"), 7); box(Vector3(q.x + 8, q.y - 4, 18), Vector3(16, 8, 8), "blank", "blank", Color("#5a8a4a")); box(Vector3(q.x + 18, q.y - 4, 18), Vector3(8, 8, 20), "blank", "blank", Color("#6a9a54"))      # des cactus
	done()
	for i in 90: var a := rng.randf() * TAU; var b := rng.randf_range(-1.4, 1.4); var e := Vector3(cos(a) * cos(b), sin(a) * cos(b), sin(b)) * rng.randf_range(15, 24); var f := e.rotated(Vector3(1, .3, .5).normalized(), .8); strand(PackedVector3Array([e, (e + f) * .62, f]), 3, PackedColorArray([Color("#c8b8a8", .98), Color("#a89890", .98), Color("#e8d8c4", .98)]), 0)
	done("fluff")                             # un mouton de poussière

func live(dt: float) -> void:
	walk(dt); (movers.fan as Node3D).rotation.y = time * 2.6
	var u := fposmod(time * 95, 1900.0); var a := Vector2(1540, 690); var d := a.direction_to(Vector2(2580, 745)); put("train", Vector3(a.x + d.x * u, a.y + d.y * u, 8), d.angle())
	var x := fposmod(time * 90 + 300, 1900.0); put("fluff", Vector3(x, 800 + 30 * sin(x * .008), 22 + absf(sin(time * 3.2)) * 20)); (movers.fluff as Node3D).rotation = Vector3(0, time * 3.4, 0)
