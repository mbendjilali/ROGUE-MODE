extends DepthPlace
## Data Mine : le disque dur, creusé en terrasses. Chaque terrasse est un plateau, chaque wagon porte des blocs, et la lumière
## tourne au milieu, au bout de l'axe : pour descendre, on aligne l'ombre des wagons.

const C := Vector2(1290, 640)
const STEP := [[560.0, 0.0], [440.0, -130.0], [330.0, -290.0], [225.0, -480.0], [135.0, -700.0]]      # rayon du bord, altitude au-dessus
const BLOCKS: Array[Color] = [Color("#4fb0ff"), Color("#ff5a4a"), Color("#ffffff"), Color("#6de08a"), Color("#ffd257"), Color("#b98aff")]

func _init() -> void:
	title = "DATA MINE"; sub = "the hard disk. everything ever saved is still down there"
	eye = Vector2(800, 980); bounds = Rect2(150, 60, 2250, 1400); start = Vector2(310, 300); her = Vector2(572, 912); look = Vector2(.9, -.3)
	says = "who saved all this?"
	mood = {sky = Color(.50, .43, .56), face = Color(.56, .42, .46), flank = Color(.30, .24, .36), mist = Color(.15, .08, .17), abyss = Color(.62, .13, .06), thick = .85, bottom = 1500.0, over_ = .40,
		tone_a = Color(1.05, .96, .90), tone_b = Color(.90, .90, 1.10), warm_side = Color(.36, .10, .04), air = 2, air_tint = Color(1.0, .80, .55), grade_low = Color(.020, .010, .022)}
	scans = [{at = C, reach = 940.0, power = 1.25, tint = Color(.98, .96, .86), cone = .30, aura = 0.0, dir = 2.2, bulb = false}]

func tiles() -> void:
	wood_tiles()
	paint.tile("ground", 800, 500, _ground)
	paint.tile("rock", 96, 54, func(p: DepthPaint) -> void:
		p.fill(Color("#7a5a58"))
		for j in 9: var y := j * 6; p.r(0, y, 96, 1 + j % 2, [Color("#8d6a60"), Color("#5e444c"), Color("#94705a")][j % 3]); p.grain(6, Color("#5a4048"), 14)
		p.grain(60, Color("#6a4c50"), 6, 2); p.grain(22, Color("#a88468"), 5)
		for i in 9: p.r(p.rng.randi() % 94, p.rng.randi() % 52, 2, 2, BLOCKS[i % 6], .9))
	paint.tile("platter", 120, 36, func(p: DepthPaint) -> void:      # un plateau : des pistes, des secteurs, des blocs rangés
		p.fill(Color("#7d6c86")); for j in range(0, 36, 4): p.r(0, j, 120, 1, Color("#93839c")); p.r(0, j + 2, 120, 1, Color("#6a5a74"))
		for i in range(0, 120, 40): p.r(i, 0, 1, 36, Color("#4d4058"))
		for i in 26: var x := p.rng.randi() % 29; var y := 1 + p.rng.randi() % 3; p.r(x * 4 + 1, 21 + y * 4, 3, 3, BLOCKS[p.rng.randi() % 6] * .92, .30))
	paint.tile("rails", 24, 16, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); for i in range(0, 24, 6): p.r(i, 1, 3, 14, Color("#6d4326")); p.r(i, 1, 3, 1, Color("#8f5c36"))
		p.r(0, 4, 24, 1, Color("#e6dcd2")); p.r(0, 11, 24, 1, Color("#e6dcd2")))
	paint.tile("wood", 32, 16, func(p: DepthPaint) -> void:
		p.fill(Color("#80512f")); for j in range(0, 16, 4): p.r(0, j, 32, 1, Color("#b07a44")); p.r(0, j + 3, 32, 1, Color("#4a2c1e"))
		p.grain(10, Color("#653c24"), 7))
	paint.tile("gallery", 34, 30, func(p: DepthPaint) -> void:      # l'entrée d'une galerie, étayée, une lanterne au fond
		p.fill(Color("#2a1722")); p.r(7, 9, 20, 21, Color("#4a2620"), .25); p.r(11, 13, 12, 17, Color("#8a4a24"), .6); p.r(14, 17, 6, 13, Color("#ffb458"), 1); p.r(0, 0, 34, 5, Color("#9a6438")); p.r(0, 0, 34, 1, Color("#d09858")); p.r(0, 4, 5, 26, Color("#8a5830")); p.r(29, 4, 5, 26, Color("#8a5830")); p.r(4, 5, 3, 25, Color("#52301e")); p.r(27, 5, 2, 25, Color("#52301e")))
	paint.tile("cart", 24, 12, func(p: DepthPaint) -> void: p.fill(Color("#8a93a8")); p.r(0, 0, 24, 2, Color("#c8d0e0")); p.r(0, 10, 24, 2, Color("#4a4f60")); for i in range(3, 24, 6): p.r(i, 3, 1, 6, Color("#5f667a")); p.px(i + 2, 3, Color("#dfe6f2")))
	paint.tile("cell", 6, 6, func(p: DepthPaint) -> void: p.fill(Color(.92, .92, .92), .55); p.r(0, 0, 6, 1, Color.WHITE, .9); p.r(0, 5, 6, 1, Color(.55, .55, .6), .2); p.r(5, 0, 1, 6, Color(.6, .6, .65), .3))
	paint.tile("arm", 60, 24, func(p: DepthPaint) -> void: p.fill(Color("#a7a2b8")); p.r(0, 0, 60, 2, Color("#e4e0f0")); p.r(0, 22, 60, 2, Color("#5c566e")); p.hole(10, 7, 14, 10); p.hole(36, 7, 14, 10); p.r(9, 6, 16, 1, Color("#6a647c")); p.r(35, 6, 16, 1, Color("#6a647c")); p.r(28, 0, 2, 24, Color("#787290")))
	paint.tile("hut", 60, 30, func(p: DepthPaint) -> void:
		p.fill(Color("#80512f")); for j in range(0, 30, 5): p.r(0, j, 60, 1, Color("#573420"))
		p.r(4, 3, 52, 10, Color("#1d1422")); p.mid("DRIVE C:", 12, Color("#ffd99a"), 13, 1); p.r(8, 17, 10, 8, Color("#ffcf7a"), 1); p.r(26, 15, 11, 15, Color("#2a1820")); p.r(44, 17, 10, 8, Color("#ffcf7a"), 1); p.r(48, 17, 1, 8, Color("#573420")); p.r(12, 17, 1, 8, Color("#573420")))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#76595e")); var r := p.rng; var c := C / PT
	for i in 120: p.r(r.randi() % 800, r.randi() % 500, 8 + r.randi() % 26, 2 + r.randi() % 5, [Color("#6c5058"), Color("#806266"), Color("#725a68")][i % 3])
	for k in 26: draw_ring(p, c, 192 + k * 11, Color("#8a6e72") if k % 3 else Color("#5c444e"))
	for k in 14: var d := Vector2.from_angle(k * TAU / 14 + .1); p.line(c + d * 190, c + d * 520, Color("#5c444e"))
	for i in 700: p.r(r.randi() % 800, r.randi() % 500, 1 + r.randi() % 3, 1, Color("#927478") if i % 2 else Color("#5e4650"))
	for i in 60: p.r(r.randi() % 800, r.randi() % 500, 3, 3, BLOCKS[r.randi() % 6] * .85, .25)
	p.text("TRACK 0", 208, 400, Color("#d8c0b0"), 20); p.text("BAD SECTOR", 560, 440, Color("#d8a090"), 20)

func draw_ring(p: DepthPaint, c: Vector2, rad: float, col: Color) -> void: p.draw_arc(c, rad, 0, TAU, 120, p.ink(col), -1)

func build() -> void:
	rng.seed = 7
	# le bord : le sol, percé d'un grand rond
	var hole := ring(C, STEP[0][0], 40); var n := hole.size()
	for i in n:
		var a := hole[i]; var b := hole[(i + 1) % n]; var da := a - C; var db := b - C
		for k in 5: lid(PackedVector2Array([C + da * (1 + k * .55), C + db * (1 + k * .55), C + db * (1 + (k + 1) * .55), C + da * (1 + (k + 1) * .55)]), 0, "ground", Color.WHITE, Vector2.ZERO)
	for k in STEP.size():
		var z: float = STEP[k][1]; var low: float = STEP[k + 1][1] if k + 1 < STEP.size() else -2400.0; var rad: float = STEP[k][0]
		well(C, rad, z, low, "rock", Color(1.08, 1.0, .98) if k < 4 else Color(1, .7, .6), 40, .5)
		annulus(C, rad - 13, rad + 9, z + 4, "plank", Color(1.05, 1.05, 1.0), 40)
		if k + 1 < STEP.size(): annulus(C, STEP[k + 1][0], rad, low, "platter", Color(1.0, .95, 1.02), 40); annulus(C, (rad + STEP[k + 1][0]) / 2 - 24, (rad + STEP[k + 1][0]) / 2 + 24, low + 2, "rails", Color.WHITE, 48)
		for i in 22 - k * 3:                   # les étais
			var a := i * TAU / (22 - k * 3) + k; var p := C + Vector2.from_angle(a) * (rad - 8); if k < 4: box(Vector3(p.x - 6, p.y - 6, low), Vector3(12, 12, z - low + 8), "wood")
	_galleries(); _stairs(); _spindle(); _yard(); _carts(); _arm()
	folk(6, _round(500, -130, 3.3, 6.0), 44, [Color("#ffc94e"), Color("#ff9a3c")], .8); folk(5, _round(385, -290, .2, 2.8), 44, [Color("#ffc94e"), Color("#ff9a3c")], .8); folk(4, _round(280, -480, 3.0, 6.2), 40, [Color("#ffc94e")], .8)
	folk(7, [Vector3(560, 1220, 0), Vector3(760, 1010, 0), Vector3(700, 700, 0), Vector3(640, 520, 0)], 50, [Color("#ffc94e"), Color("#ff9a3c")], .9)

func _round(rad: float, z: float, a0: float, a1: float) -> Array:
	var o := []
	for i in 13: var a := lerpf(a0, a1, i / 12.0); o.append(Vector3(C.x + cos(a) * rad, C.y + sin(a) * rad, z))
	return o

func _galleries() -> void:                 # dans les parois qui nous font face
	for q: Array in [[0, -1.95], [0, -1.30], [0, -2.55], [0, -.72], [1, -1.62], [1, -2.35], [1, -.95], [2, -1.9], [2, -1.25], [3, -1.57]]:
		var rad: float = STEP[q[0]][0] - 3; var z: float = STEP[q[0] + 1][1]; var a: float = q[1]; var p := C + Vector2.from_angle(a) * rad; var s := Vector2.from_angle(a).orthogonal() * -52.0; var inn := -Vector2.from_angle(a)
		quad(Vector3(p.x - s.x, p.y - s.y, z + 90), Vector3(p.x + s.x, p.y + s.y, z + 90), Vector3(p.x + s.x, p.y + s.y, z), Vector3(p.x - s.x, p.y - s.y, z), Vector3(inn.x, inn.y, 0), "gallery", Vector2(34, 30))
		lamp(Vector3(p.x + inn.x * 40, p.y + inn.y * 40, z + 40), 170, Color(1, .60, .26, 1.5), .15, 70)

func _stairs() -> void:
	for q: Array in [[0, 2.62, 3.25], [1, .30, 1.05], [2, 3.5, 4.5], [3, 1.2, 2.6]]:
		var z0: float = STEP[q[0]][1]; var z1: float = STEP[q[0] + 1][1]; var r0: float = STEP[q[0]][0] - 22; var last := Vector3.ZERO
		for i in 15:
			var u := i / 14.0; var a := lerpf(q[1], q[2], u); var p := Vector3(C.x + cos(a) * r0, C.y + sin(a) * r0, lerpf(z0, z1, u)); if i: beam(last, p, 44, 5, "wood", Color(1.35, 1.25, 1.1)); if i % 4 == 0: box(Vector3(p.x - 4, p.y - 4, z1), Vector3(8, 8, p.z - z1 + 34), "wood", "lit", Color(1.2, 1, .8)); lamp(p + Vector3(0, 0, 40), 120, Color(1, .66, .32, 1.0), .15, 36)
			last = p

## L'axe : une tour qui monte du fond, et sa lampe qui tourne.
func _spindle() -> void:
	can(C, 46, -2400, -330, "arm", "", Color(.62, .56, .70), 14); can(C, 60, -330, -300, "arm", "arm", Color(.95, .9, 1.0), 14); can(C, 30, -300, -60, "arm", "", Color(.8, .76, .9), 12); can(C, 44, -60, -46, "arm", "arm", Color(1.1, 1.05, 1.1), 14)
	box(Vector3(C.x - 20, C.y - 20, -46), Vector3(40, 40, 34), "lit", "lit", Color(1, .97, .86)); can(C, 34, -12, -4, "arm", "arm", Color(1.0, .95, 1.0), 12); lamp(Vector3(C.x, C.y, -30), 460, Color(1, .95, .80, .75), 0, 150)
	lamp(Vector3(C.x, C.y + 50, -1100), 760, Color(1, .28, .10, 2.4), .12, 0); halo(Vector3(C.x, C.y, -1500), 420, Color(1, .32, .10), .9)

func _carts() -> void:
	done()
	for i in 14:
		var ring_: int = [0, 0, 0, 1, 1, 1, 2, 2, 3, -1, -1, -1, -1, -1][i]; box(Vector3(-36, -20, 8), Vector3(72, 40, 34), "cart", "", Color(1.1, 1.0, 1.0))
		for k in 10: box(Vector3(-32 + k % 5 * 13, -15 + k / 5 * 15, 30 + rng.randf() * 7), Vector3(12, 13, 14), "cell", "cell", BLOCKS[(i * 2 + rng.randi() % 2) % 6])
		done("cart%d" % i)
	for i in 5: stops.append(Rect2(0, 0, 1, 1))

func live(dt: float) -> void:
	walk(dt)
	for i in 9:
		var k: int = [0, 0, 0, 1, 1, 1, 2, 2, 3][i]; var rad: float = (STEP[k][0] + STEP[k + 1][0]) / 2; var a := i * 2.1 + time * (.16 if k % 2 else -.13) * (1 + k * .2); put("cart%d" % i, Vector3(C.x + cos(a) * rad, C.y + sin(a) * rad, STEP[k + 1][1]), a + PI / 2)
	for i in 5:                             # sur le bord, à notre étage : ceux-là font de l'ombre
		var a: float = [2.30, 2.78, 1.62, .95, 3.35][i]; var rad := 650.0; var p := C + Vector2.from_angle(a) * rad; put("cart%d" % (9 + i), Vector3(p.x, p.y, 0), a + PI / 2); stops[i] = Rect2(p - Vector2(32, 32), Vector2(64, 64))
	scans[0].dir = 2.32 + .62 * sin(time * .35)
	(movers.arm as Node3D).rotation.z = -.40 + .09 * sin(time * .5); (movers.wheel as Node3D).rotation.y = time * 1.4

## Le bras de lecture : au-dessus de tout, il va et vient d'une piste à l'autre.
func _arm() -> void:
	done(); var long := 900.0
	for s: float in [-1, 1]: beam(Vector3(0, s * 62, 0), Vector3(-long, s * 16, 0), 26, 26, "arm", Color(.80, .74, .92))
	for i in 7: var u := (i + .5) / 7; beam(Vector3(-long * u, lerpf(-60, -16, u), 8), Vector3(-long * u - 60, lerpf(60, 16, u), 8), 10, 8, "arm", Color(.8, .76, .9))
	can(Vector2.ZERO, 96, -30, 40, "arm", "arm", Color(1.0, .96, 1.1), 18); box(Vector3(-long - 52, -26, -46), Vector3(76, 52, 60), "arm", "arm", Color(1.15, 1.1, 1.2)); box(Vector3(-long - 44, -16, -62), Vector3(56, 32, 16), "lit", "lit", Color(.70, .95, 1.0)); halo(Vector3(-long - 20, 30, -70), 90, Color(.5, .85, 1.0), .7)
	done("arm", Vector3(2130, 1010, 170)); can(Vector2(2130, 1010), 70, 0, 140, "cart", "arm", Color(.9, .85, 1.0), 16); lamp(Vector3(1330, 640, 60), 330, Color(.5, .8, 1.0, 1.2), 0, 0)

## Le carreau de la mine : le chevalement, la cabane, des tas de blocs, une voie qui s'en va.
func _yard() -> void:
	var p := Vector2(520, 570)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: beam(Vector3(p.x + s.x * 95, p.y + s.y * 75, 0), Vector3(p.x + s.x * 26, p.y + s.y * 22, 140), 14, 12, "wood", Color(1.3, 1.15, 1.0))
	for z: float in [45, 95]: var k := 1 - z / 193; for s: float in [-1, 1]: beam(Vector3(p.x - 95 * k, p.y + s * 75 * k, z), Vector3(p.x + 95 * k, p.y + s * 75 * k, z), 9, 9, "wood", Color(1.3, 1.15, 1.0)); beam(Vector3(p.x + s * 95 * k, p.y - 75 * k, z), Vector3(p.x + s * 95 * k, p.y + 75 * k, z), 9, 9, "wood", Color(1.3, 1.15, 1.0))
	box(Vector3(p.x - 42, p.y - 34, 0), Vector3(84, 68, 6), "", "blank", Color("#1a0f18")); tube([Vector3(p.x, p.y, 0), Vector3(p.x, p.y, 150)], 2.5, "blank", Color("#d8ccd8"), 4)
	box(Vector3(620, 1150, 0), Vector3(180, 110, 90), "wood", "wood", Color(1.15, 1.05, 1.0), "hut"); beam(Vector3(610, 1185, 92), Vector3(810, 1185, 92), 90, 10, "wood", Color(1.3, 1.15, 1.0)); lamp(Vector3(710, 1290, 50), 260, Color(1, .70, .36, 1.4), .1, 80)
	for q: Array in [[Vector2(390, 760), 4], [Vector2(2010, 1010), 6], [Vector2(1960, 720), 4], [Vector2(1120, 1370), 4], [Vector2(360, 1140), 4]]:      # des tas de blocs
		for k in q[1]: for i in (q[1] - k) * 2: for j in q[1] - k: if rng.randf() < .9: box(Vector3(q[0].x + (i - (q[1] - k)) * 19 + rng.randf() * 4, q[0].y + (j - (q[1] - k) / 2.0) * 19 + rng.randf() * 4, k * 17), Vector3(18, 18, 17), "cell", "cell", BLOCKS[(rng.randi() % 2 + int(q[0].x)) % 6] if rng.randf() < .8 else BLOCKS[rng.randi() % 6])
		lamp(Vector3(q[0].x, q[0].y + 60, 60), 170, Color(.75, .85, 1.0, .7))
	annulus(C, 626, 674, 2, "rails", Color.WHITE, 60)
	for q: Array in [[Vector3(150, 1010, 2), Vector3(690, 920, 2)], [Vector3(1880, 880, 2), Vector3(2450, 960, 2)]]: beam(q[0], q[1], 48, 0, "rails")
	for q: Vector3 in [Vector3(800, 900, 0), Vector3(1010, 1300, 0), Vector3(1560, 1290, 0), Vector3(1930, 820, 0), Vector3(760, 330, 0), Vector3(400, 960, 0)]: box(q - Vector3(5, 5, 0), Vector3(10, 10, 74), "wood"); box(q + Vector3(-9, -9, 74), Vector3(18, 18, 16), "lit", "lit", Color(1, .80, .46)); lamp(q + Vector3(0, 12, 76), 250, Color(1, .62, .28, 1.1), .12, 60)
	done(); for i in 12: var a := i * TAU / 12; beam(Vector3(cos(a) * 44, 0, sin(a) * 44), Vector3(cos(a + TAU / 12) * 44, 0, sin(a + TAU / 12) * 44), 14, 6, "arm"); if i % 2 == 0: beam(Vector3(0, 0, 0), Vector3(cos(a) * 44, 0, sin(a) * 44), 6, 4, "wood", Color(1.4, 1.2, 1.0))
	done("wheel", Vector3(p.x, p.y, 158))
