extends DepthPlace
## Hell BIOS : la puce du démarrage, sous son radiateur. Rien ne s'y déplace, tout y est en lecture seule. ROGUE regarde de
## plusieurs côtés à la fois ; il ne reste que l'ombre des pales, et les secteurs qu'il ne regarde pas.

const ROGUE := Vector2(1200, 440)
const FAN := Vector2(640, 800)

func _init() -> void:
	title = "HELL BIOS"; sub = "read only. nothing moves here but its eye"
	eye = Vector2(800, 1130); bounds = Rect2(150, 0, 2150, 1300); start = Vector2(400, 80); her = Vector2(1066, 764); look = Vector2(.25, -1)
	says = "it is only a program. like me."
	mood = {sky = Color(.34, .27, .44), face = Color(.46, .26, .36), flank = Color(.28, .17, .30), mist = Color(.42, .07, .05), abyss = Color(.80, .22, .05), thick = 1.5, bottom = 700.0, over_ = .35, warm_side = Color(.75, .20, .06),
		tone_a = Color(1.05, .94, .95), tone_b = Color(.94, .88, 1.06), air = 4, cool = 0.0, bleach = .70, grade_low = Color(.030, .006, .016), grade_high = Color(1.02, .97, .97)}
	for i in 3: scans.append({at = ROGUE, reach = 900.0, power = .92, tint = Color(1.05, .22, .10), cone = .15, aura = 74.0, dir = 1.2, bulb = false})

const FIRE := [800,45, 850,200, 950,155, 1100,165, 1170,130, 1235,70, 1225,130, 1150,200, 1030,240, 990,300, 1060,290, 1120,255, 1245,240, 1200,300, 1080,350, 1030,395, 1150,400, 1230,470, 1300,530, 1430,545, 1380,585, 1250,570, 1150,520, 1030,500, 1110,570, 1200,700, 1365,750, 1330,775, 1180,775, 1080,690, 980,600, 930,660, 1000,720, 1035,800, 980,770, 850,740, 805,690, 720,765, 590,755, 640,710, 695,690, 640,655, 540,670, 400,690, 270,625, 380,635, 480,550, 565,525, 540,445, 500,450, 420,485, 290,475, 190,375, 290,415, 390,420, 480,320, 560,330, 605,290, 560,215, 420,190, 365,130, 395,60, 420,130, 520,160, 680,190, 700,140, 790,90]

func tiles() -> void:
	wood_tiles()
	paint.tile("ground", 800, 500, _ground)
	paint.tile("rogue", 226, 118, func(p: DepthPaint) -> void:      # d'après le dessin de Moussa
		p.fill(DepthPaint.HOLE); var l := PackedVector2Array(); for i in range(0, FIRE.size(), 2): l.append(Vector2(FIRE[i], FIRE[i + 1]) / 7.0)
		p.poly(l, Color("#ed1c24"), 1); var out := l.duplicate(); out.append(l[0]); p.way(out, Color("#880015"), .9, 4.0)
		for i in 12: var y := 34 + i * 6; var w := 12 + p.rng.randi() % 16; p.r(112 - w, y, w - 4, 1, Color("#1a0004")); p.r(118, y, 8 + p.rng.randi() % 16, 1, Color("#1a0004"))
		p.poly(PackedVector2Array([Vector2(84, 84), Vector2(96, 74), Vector2(116, 71), Vector2(134, 74), Vector2(143, 82), Vector2(132, 84), Vector2(114, 82), Vector2(98, 84)]), Color("#140004"), 1)
		for q: Array in [[90, 75, 6, 14], [99, 70, 7, 15], [108, 72, 8, 22], [118, 61, 6, 22], [128, 72, 8, 22], [138, 72, 5, 11]]: p.poly(PackedVector2Array([Vector2(q[0] - q[2] / 2.0, q[1]) if q[0] != 118 else Vector2(114, 83), Vector2(q[0] + q[2] / 2.0, q[1]) if q[0] != 118 else Vector2(122, 83), Vector2(q[0], q[1] + q[3]) if q[0] != 118 else Vector2(119, 60)]), Color.WHITE, 1)
		p.poly(PackedVector2Array([Vector2(113, 28), Vector2(117, 42), Vector2(116, 66), Vector2(113, 74), Vector2(110, 66), Vector2(109, 42)]), Color("#0c0003"), 1); p.r(113, 34, 1, 34, Color("#a01020"), 1))
	paint.tile("flame", 60, 30, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE)
		for q in 3: for y in 30:
			var k := y / 29.0; var w := int(1 + 9 * sin(minf(k * 1.9, 1.57)) * (1.0 if k < .8 else 1.0)); var o := int(3 * sin(y * .45 + q * 2) * (1 - k)); p.r(q * 20 + 10 + o - w, y, w * 2, 1, Color.WHITE))
	paint.tile("fin", 60, 60, func(p: DepthPaint) -> void: p.fill(Color("#8a5a6c")); p.r(0, 0, 60, 2, Color("#e8a8a0")); for j in range(4, 60, 8): p.r(0, j, 60, 1, Color("#744a5e")); p.grain(20, Color("#9c6a78"), 12))
	paint.tile("fin_top", 8, 40, func(p: DepthPaint) -> void: p.fill(Color("#c08890")); p.r(0, 0, 2, 40, Color("#f0c0b4")); p.r(6, 0, 2, 40, Color("#7c5064")))
	paint.tile("brick", 40, 30, func(p: DepthPaint) -> void: p.fill(Color("#c8541e"), .45); for j in 5: for i in 5: p.r(i * 10 - (j % 2) * 5, j * 6 + 1, 9, 5, [Color("#7a2028"), Color("#8c2a2a"), Color("#682030")][(i * 3 + j) % 3]); p.r(i * 10 - (j % 2) * 5, j * 6 + 1, 9, 1, Color("#b8443a")))
	paint.tile("void", 80, 80, func(p: DepthPaint) -> void: p.fill(Color("#160a18")); p.frame(0, 0, 80, 80, Color("#2a1428")); p.grain(30, Color("#22101f"), 14))
	paint.tile("grate", 16, 16, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.r(0, 0, 16, 3, Color("#6c4654")); p.r(0, 0, 3, 16, Color("#6c4654")); p.r(0, 0, 16, 1, Color("#a87480")))
	paint.tile("blade", 50, 30, func(p: DepthPaint) -> void: p.fill(Color("#5c4058")); for i in range(0, 50, 7): p.r(i, 0, 1, 30, Color("#7a5a74")); p.r(0, 0, 50, 2, Color("#b088a0")))
	paint.tile("chain", 8, 6, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.r(0, 1, 5, 4, Color("#b89098")); p.r(1, 2, 3, 2, DepthPaint.HOLE); p.r(5, 2, 3, 2, Color("#80606c")))
	paint.tile("chip", 90, 60, func(p: DepthPaint) -> void: p.fill(Color("#4a3040")); p.frame(0, 0, 90, 60, Color("#7a5466")); p.disc(9, 9, 4, Color("#2a1824")); p.text("B&Mo BIOS", 18, 22, Color("#f0c8b0"), 20); p.text("READ ONLY", 18, 38, Color("#d09888"), 13); p.r(18, 44, 54, 2, Color("#ff7a30"), 1))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#8a5a68")); var r := p.rng
	for y in range(0, 500, 40): for x in range(-20, 800, 60):
		var o := (y / 40 % 2) * 30; p.r(x + o, y, 59, 39, [Color("#845462"), Color("#92606c"), Color("#7e5264"), Color("#8c5a62")][r.randi() % 4]); p.r(x + o, y, 59, 1, Color("#ac7880")); p.r(x + o, y + 39, 60, 1, Color("#553240")); p.r(x + o + 59, y, 1, 40, Color("#553240"))
	for i in 46:                               # des fêlures, où passe le feu
		var a := Vector2(r.randi() % 800, r.randi() % 500); var l := PackedVector2Array([a])
		for k in 5: a += Vector2(r.randf_range(-16, 16), r.randf_range(-13, 13)); l.append(a)
		p.way(l, Color("#ff7a28"), 1); if i % 3 == 0: p.way(l, Color("#ffc850"), 1)
	for i in 500: p.r(r.randi() % 800, r.randi() % 500, 1 + r.randi() % 3, 1, Color("#a46e78") if i % 2 else Color("#6c4454"))
	for q: Array in [["KEYBOARD ERROR", 414, 262], ["PRESS F1", 440, 284]]: p.text(q[0], q[1], q[2], Color("#e8b0a0"), 20)
	p.text("0xF000", 560, 330, Color("#d8a098"), 20)

func build() -> void:
	rng.seed = 66
	# la chaussée de céramique, et le feu partout autour
	var road := PackedVector2Array([Vector2(370, 500), Vector2(905, 500), Vector2(905, 700), Vector2(985, 700), Vector2(985, 500), Vector2(1450, 500), Vector2(1450, 600), Vector2(1400, 640), Vector2(1400, 700), Vector2(1500, 700), Vector2(1560, 640), Vector2(1960, 640), Vector2(1960, 960), Vector2(1600, 960), Vector2(1540, 1020), Vector2(1390, 1020), Vector2(1330, 1100), Vector2(1330, 1500), Vector2(985, 1500), Vector2(985, 820), Vector2(905, 820), Vector2(905, 1180), Vector2(370, 1180)])
	var hole := ring(FAN, 236, 26)
	var far := ring(FAN, 262, 26); for i in 26: lid(PackedVector2Array([hole[i], hole[(i + 1) % 26], far[(i + 1) % 26], far[i]]), 1, "ground", Color(.8, .75, .85), Vector2.ZERO)
	_with_hole(road, ring(FAN, 250, 26))
	var l := road.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
	wall(l, 0, -120, "brick", Color(.9, .8, .85), true, .9); well(FAN, 236, 0, -260, "fin", Color(.9, .8, .85), 26, .8)
	is_ = Vector4(5, 1.2, 0, 0); floor_(Vector3(-700, -600, -330), Vector2(4000, 3000), "blank", Color(.92, .80, .80)); is_ = Vector4.ZERO
	floor_(Vector3(-700, -900, -318), Vector2(4000, 1335), "void", Color(.9, .8, 1.0)); for i in 5: is_ = Vector4(5, 1.0, 0, 0); floor_(Vector3(-200 + i * 620, -700, -316), Vector2(44, 1130), "blank", Color(.62, .5, .5))      # derrière le mur, le noir
	is_ = Vector4.ZERO
	for i in 26: lamp(Vector3(280 + i % 7 * 300, 300 + i / 7 * 330, -260), 420, Color(1, .34, .10, 1.0), .1)
	_fins(); _wall_of_fire(); _fan(); _things()
	folk(8, [Vector3(1040, 1400, 0), Vector3(1250, 1060, 0), Vector3(1240, 860, 0), Vector3(1470, 780, 0), Vector3(1900, 800, 0)], 44, [Color("#e23a2e"), Color("#c02a3a")], .5, 1.6); folk(4, [Vector3(420, 1120, 0), Vector3(860, 1110, 0), Vector3(890, 750, 0), Vector3(1180, 620, 0)], 40, [Color("#e23a2e")], .5, 1.6)

## Un sol percé d'un rond : deux moitiés cousues le long du diamètre.
func _with_hole(road: PackedVector2Array, hole: PackedVector2Array) -> void:
	for s in 2:
		var half := PackedVector2Array([Vector2(-900, -900 if s == 0 else FAN.y), Vector2(3300, -900 if s == 0 else FAN.y), Vector2(3300, FAN.y if s == 0 else 3000.0), Vector2(-900, FAN.y if s == 0 else 3000.0)])
		for a in Geometry2D.intersect_polygons(road, half): for b in Geometry2D.clip_polygons(a, hole): lid(b, 0, "ground", Color.WHITE, Vector2.ZERO)

## Le radiateur : des lames hautes comme des immeubles.
func _fins() -> void:
	for q: Array in [[Vector2(150, 230), 9, 190, 0], [Vector2(1640, 190), 11, 380, 0], [Vector2(1520, 1100), 12, 330, 0], [Vector2(130, 1260), 12, 260, 0]]:
		for i in q[1]:
			var x: float = q[0].x + i * 62; var h := 190.0 + 60 * sin(i * 1.3 + q[0].y); if q[0].x + i * 62 > 1500 and q[0].y > 1000: h = 90
			box(Vector3(x, q[0].y, -330), Vector3(20, q[2], 330 + h), "fin", "fin_top", Color(1.0, .92, .98))
	box(Vector3(1640, 780, 0), Vector3(190, 116, 44), "fin", "blank", Color(.9, .8, .9)); quad(Vector3(1640, 780, 45), Vector3(1830, 780, 45), Vector3(1830, 896, 45), Vector3(1640, 896, 45), Vector3(0, 0, 1), "chip", Vector2(90, 60), Color(1.1, 1.0, 1.0)); stops.append(Rect2(1640, 780, 190, 116))
	for q: Rect2 in [Rect2(1010, 690, 118, 26), Rect2(1300, 660, 100, 26), Rect2(1240, 900, 130, 26), Rect2(1010, 960, 110, 26)]: box(Vector3(q.position.x, q.position.y, 0), Vector3(q.size.x, q.size.y, 74), "fin", "fin_top", Color(1.05, .95, 1.0)); stops.append(q)      # quelques lames plus basses, derrière quoi se cacher

## Le firewall, au sens propre ; ROGUE est au milieu.
func _wall_of_fire() -> void:
	box(Vector3(300, 430, -330), Vector3(600, 50, 330 + 70), "brick", "brick", Color(1.1, 1.0, 1.0)); box(Vector3(1500, 430, -330), Vector3(900, 50, 330 + 70), "brick", "brick", Color(1.1, 1.0, 1.0)); box(Vector3(900, 400, -330), Vector3(600, 80, 330 + 20), "brick", "brick", Color(1.0, .9, .9))
	is_ = Vector4(5, 5, 0, 0)
	for i in 64:                              # les flammes : des langues qui montent
		var x := 190 + i * 33.0
		if absf(x + 30 - ROGUE.x) < 300: continue
		var low := absf(x - ROGUE.x) < 290; var h := (46.0 if low else 74.0) + rng.randf() * 60; var z := 20.0 if low else 70.0; var w := 54 + rng.randf() * 40; var y := 432.0 + rng.randf() * 30
		quad(Vector3(x, y - 30, z + h), Vector3(x + w, y - 30, z + h), Vector3(x + w, y, z), Vector3(x, y, z), Vector3(0, 1, 0), "flame", Vector2(20, 30), Color(1.0, .92, .92), 1.0, Vector2(20 * (i % 3), 0))
	is_ = Vector4.ZERO
	quad(Vector3(ROGUE.x - 330, 318, 150), Vector3(ROGUE.x + 330, 318, 150), Vector3(ROGUE.x + 330, 474, 34), Vector3(ROGUE.x - 330, 474, 34), Vector3(0, .8, .2), "rogue", Vector2(226, 118)); halo(Vector3(ROGUE.x, 420, 90), 460, Color(1, .18, .08), .30)
	lamp(Vector3(ROGUE.x, 560, 120), 430, Color(1, .26, .12, .8), .15)
	lamp(Vector3(ROGUE.x, 640, 200), 620, Color(1, .26, .12, 1.0), .15)

func _fan() -> void:
	for a: float in [0, PI / 2]: beam(Vector3(FAN.x - cos(a) * 240, FAN.y - sin(a) * 240, 6), Vector3(FAN.x + cos(a) * 240, FAN.y + sin(a) * 240, 6), 14, 8, "fin", Color(1.1, 1, 1))
	for k: float in [90, 165, 236]: annulus(FAN, k - 5, k + 5, 14, "fin", Color(1.15, 1, 1), 30)
	can(FAN, 40, 4, 26, "fin", "fin", Color(.9, .8, .9), 14); lamp(Vector3(FAN.x, FAN.y, -170), 520, Color(1, .42, .12, 2.0), .1, 230)
	done()
	for i in 7:
		var a := i * TAU / 7; var p0 := Vector2.from_angle(a) * 44; var p1 := Vector2.from_angle(a + .22) * 224; var q1 := Vector2.from_angle(a + .72) * 224; var q0 := Vector2.from_angle(a + .55) * 44
		quad(Vector3(p0.x, p0.y, 0), Vector3(p1.x, p1.y, 0), Vector3(q1.x, q1.y, -46), Vector3(q0.x, q0.y, -30), Vector3(0, .3, .9), "blade", Vector2(50, 30), Color(1.1, .95, 1.0))
	can(Vector2.ZERO, 50, -50, 4, "blade", "blade", Color.WHITE, 14); done("fan", Vector3(FAN.x, FAN.y, -40))

func _things() -> void:
	for q: Array in [[Vector3(400, 520, 20), Vector3(330, 340, 170), 60], [Vector3(1950, 660, 20), Vector3(2040, 420, 190), 60], [Vector3(900, 1170, 20), Vector3(700, 1330, 200), 60], [Vector3(1450, 610, 20), Vector3(1680, 440, 190), 40]]: tube(sag(q[0], q[1], q[2], 9), 8, "chain", Color(1.2, 1.0, 1.0), 4)
	for q: Vector2 in [Vector2(1010, 545), Vector2(1425, 545), Vector2(400, 1140), Vector2(1590, 935), Vector2(1370, 840), Vector2(1010, 1130)]:      # des braseros
		can(q, 15, 0, 40, "fin", "", Color(.9, .8, .9), 8); is_ = Vector4(5, 8, 0, 0); for a: float in [0, 1.57]: var e := Vector2.from_angle(a) * 15; quad(Vector3(q.x - 3, q.y, 96), Vector3(q.x + 3, q.y, 96), Vector3(q.x + e.x, q.y + e.y, 38), Vector3(q.x - e.x, q.y - e.y, 38), Vector3(0, 1, 0), "blank", Vector2(8, 18)); is_ = Vector4(5, 8, 0, 0)
		is_ = Vector4.ZERO; lamp(Vector3(q.x, q.y + 10, 70), 230, Color(1, .48, .16, 1.3), .25, 60)

func live(dt: float) -> void:
	walk(dt); (movers.fan as Node3D).rotation.z = -time * 1.3
	for i in 3: scans[i].dir = PI / 2 + (i - 1) * .88 + (.14 if i == 1 else .22) * sin(time * .55 + i * .6)
