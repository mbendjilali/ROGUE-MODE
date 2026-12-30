extends DepthPlace
## Metrocity : la carte mère. Une ville de puces, vue depuis ses toits ; le Bus passe au-dessus, et son ombre avec lui.

const RAIL_A := Vector2(-300, 380)
const RAIL_B := Vector2(2700, 760)
const HIGH := 190.0

func _init() -> void:
	title = "METROCITY"; sub = "the mainboard. everyone works, nobody looks up"
	eye = Vector2(800, 1010); bounds = Rect2(150, 60, 2150, 1300); start = Vector2(400, 330); her = Vector2(668, 892); look = Vector2(.8, .3)
	says = "that is me. on their roof."; slide = -96
	mood = {sky = Color(.50, .47, .70), face = Color(.56, .44, .66), flank = Color(.28, .26, .46), mist = Color(.07, .11, .25), abyss = Color(.10, .20, .32), abyss_b = Color(.36, .10, .25), thick = 1.05, bottom = 1100.0, over_ = .42,
		tone_a = Color(.90, .98, 1.02), tone_b = Color(1.0, .90, 1.10), air = 1, air_tint = Color(.55, .75, 1.0), grade_low = Color(.012, .010, .030), grade_high = Color(1.02, 1.0, 1.02)}
	scans = [{at = Vector2(1040, 690), reach = 340.0, power = 1.05, tint = Color(1, .68, .30)}]
	stops = [Rect2(1090, 780, 96, 70)]
	panes = [{box = Rect2(706, 730, 250, 118), title = "tonight.txt", lines = ["the last Bus: 03:12", "nobody comes back", "from Drive C:"]}]

func tiles() -> void:
	city_tiles()
	paint.tile("ground", 800, 500, _ground)
	paint.tile("edge", 64, 15, func(p: DepthPaint) -> void:
		p.fill(Color("#6b5a34")); p.r(0, 0, 64, 2, Color("#7fd9c4")); p.r(0, 2, 64, 2, Color("#e79a45")); p.r(0, 8, 64, 1, Color("#b8763a")); p.r(0, 13, 64, 2, Color("#2a2236")); p.grain(40, Color("#8a7444")); p.grain(20, Color("#4a3a28")))
	paint.tile("rail", 16, 11, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); p.r(0, 0, 16, 2, Color("#8f9ac8")); p.r(0, 5, 16, 1, Color("#56608c")); p.r(0, 0, 2, 11, Color("#6d78a8")))
	paint.tile("train_roof", 64, 24, func(p: DepthPaint) -> void: p.fill(Color("#c9cde6")); p.r(0, 0, 64, 2, Color("#eef0ff")); p.r(0, 22, 64, 2, Color("#8087ac")); p.r(6, 6, 18, 12, Color("#9298bd")); for i in 8: p.r(7 + i * 2, 7, 1, 10, Color("#6a7096")); p.r(40, 6, 18, 12, Color("#9298bd")); p.r(30, 0, 3, 24, Color("#ff8a3c")))
	paint.tile("train_side", 64, 20, func(p: DepthPaint) -> void:
		p.fill(Color("#b6bbd8")); p.r(0, 11, 64, 3, Color("#ff7a33")); p.r(0, 17, 64, 3, Color("#4a4f72"))
		for i in 6: p.r(3 + i * 10, 3, 7, 6, Color("#ffe2a0"), 1); p.r(4 + i * 10 + (i * 7) % 4, 5, 2, 4, Color("#5a3a4a"), 0))
	paint.tile("tie", 8, 24, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.r(0, 0, 3, 24, Color("#4a4d70")); p.r(0, 3, 8, 2, Color("#c8cdee")); p.r(0, 19, 8, 2, Color("#c8cdee")); p.r(0, 0, 8, 1, Color("#6f749c")); p.r(0, 23, 8, 1, Color("#6f749c")))
	paint.tile("truss", 16, 10, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.r(0, 0, 16, 2, Color("#7a80ac")); p.r(0, 8, 16, 2, Color("#565b86")); p.line(Vector2(0, 9), Vector2(8, 1), Color("#666b98")); p.line(Vector2(8, 1), Vector2(16, 9), Color("#666b98")))
	paint.tile("poster", 118, 66, func(p: DepthPaint) -> void:
		p.fill(Color("#0d2a78"), .85); p.r(0, 40, 118, 26, Color("#1449b8"), .9); p.frame(0, 0, 118, 66, Color("#d8f4ff"), 1)
		p.disc(32, 34, 23, Color("#1c6cf0"), 1); p.disc(29, 30, 18, Color("#3c9cff"), 1); p.disc(20, 20, 5, Color("#b8ecff"), 1)
		for x: int in [29, 41]: p.r(x - 2, 28, 5, 13, Color("#06206a"), 1); p.r(x - 1, 27, 4, 13, Color("#ffffff"), 1)
		p.text("MODE 4", 62, 26, Color("#ffffff"), 20, 1); p.text("in every", 63, 41, Color("#bfe9ff"), 13, 1); p.text("home", 63, 53, Color("#bfe9ff"), 13, 1); p.r(62, 56, 44, 4, Color("#ff8a3c"), 1))
	for q: Array in [["NOODLE", 0], ["TILT", 2], ["LOANS", 3], ["EAT 0", 1]]:
		paint.tile("shop_" + q[0], 56, 26, func(p: DepthPaint) -> void:
			var c: Color = NEON[q[1]]; p.fill(Color("#3c3358")); p.r(0, 0, 56, 12, Color("#1b1030")); p.mid(q[0], 10, c.lightened(.3), 13, 1); p.r(0, 11, 56, 1, c, 1); p.r(3, 14, 32, 9, Color("#ffd99a"), .95); for i in 4: p.r(5 + i * 8, 17, 4, 6, Color("#6a3a3a"), 0)
			p.r(40, 14, 12, 12, Color("#2a2140")); p.r(42, 16, 8, 6, c, .8))
	paint.tile("awning", 24, 12, func(p: DepthPaint) -> void: p.fill(Color("#e8e0f0")); for i in 3: p.r(i * 8, 0, 4, 12, Color("#e2553a")))
	paint.tile("holo", 90, 90, func(p: DepthPaint) -> void: p.fill(DepthPaint.HOLE); p.disc(45, 45, 40, Color("#ff9a3c"), 1); p.disc(45, 45, 33, Color("#40180c"), .6); p.disc(45, 45, 25, Color("#ffb648"), 1); p.disc(45, 45, 11, Color("#2a0c08"), 0); p.disc(39, 38, 3, Color("#fff2d0"), 1); for j in range(0, 90, 3): p.hole(0, j, 90, 1))

func _ground(p: DepthPaint) -> void:
	p.fill(Color("#554c84")); var r := p.rng
	for i in 46:                               # des dalles
		var a := Vector2(r.randi() % 26, r.randi() % 16) * 32; var s := Vector2(1 + r.randi() % 3, 1 + r.randi() % 2) * 32
		p.r(a.x, a.y, s.x, s.y, [Color("#4e467c"), Color("#5f5590"), Color("#4a4f86"), Color("#5a4680")][r.randi() % 4])
	for x in range(0, 800, 32): p.r(x, 0, 1, 500, Color("#3b3464"))
	for y in range(0, 500, 32): p.r(0, y, 800, 1, Color("#3b3464"))
	for i in 34:                               # des pistes de cuivre, sous le vernis
		var a := Vector2(r.randi() % 100, r.randi() % 62) * 8; var l := PackedVector2Array([a]); var d := r.randi() % 8
		for k in 4: a += Vector2.from_angle(d * PI / 4) * (24 + r.randi() % 5 * 16); l.append(a); d += 1 if r.randf() < .5 else -1
		var live := r.randf() < .3; p.way(l, Color("#59d6d0") if live else Color("#8678b4"), .55 if live else 0.0); p.disc(l[0].x, l[0].y, 2, Color("#e6b45c")); p.disc(a.x, a.y, 2, Color("#e6b45c"))
	for i in 260: p.r(r.randi() % 800, r.randi() % 500, 2, 1, Color("#8478b8"))
	for i in 90: p.r(r.randi() % 800, r.randi() % 500, 3, 2, Color("#d8d2e4")); 
	for i in 26:                               # des flaques, où l'enseigne d'en face se reflète
		var a := Vector2(r.randi() % 780, r.randi() % 480); var c := NEON[r.randi() % 6]
		for k in 7: p.r(a.x + r.randi() % 6 - k % 3 * 4, a.y + k * 2, 14 + r.randi() % 18, 1, c.lerp(Color("#3a3468"), .35), .42)
	p.text("BUS 0", 214, 306, Color("#cfe0ff"), 20); p.text(">", 262, 306, Color("#ffb45e"), 20); p.text("SECTOR 9", 556, 200, Color("#9fb8dc"), 20); p.text("DO NOT STOP", 210, 90, Color("#9fb8dc"), 13)
	for i in 10: p.r(186 + i * 6, 318, 3, 3, Color("#ffc94e"))

func build() -> void:
	rng.seed = 41
	# les toits où l'on marche : une place, une gare, et deux chemins entre elles
	var decks := [PackedVector2Array([Vector2(520, 600), Vector2(560, 560), Vector2(1130, 560), Vector2(1180, 610), Vector2(1180, 700), Vector2(1560, 700), Vector2(1560, 800), Vector2(1180, 800), Vector2(1180, 940), Vector2(1130, 990), Vector2(840, 990), Vector2(840, 1240), Vector2(740, 1240), Vector2(740, 990), Vector2(560, 990), Vector2(520, 950), Vector2(520, 820), Vector2(330, 820), Vector2(330, 730), Vector2(520, 730)]),
		PackedVector2Array([Vector2(1560, 560), Vector2(1600, 520), Vector2(2010, 520), Vector2(2050, 560), Vector2(2050, 860), Vector2(2010, 900), Vector2(1840, 900), Vector2(1840, 1260), Vector2(1740, 1260), Vector2(1740, 900), Vector2(1600, 900), Vector2(1560, 860)]),
		PackedVector2Array([Vector2(700, 150), Vector2(1120, 150), Vector2(1120, 210), Vector2(1720, 210), Vector2(1720, 520), Vector2(1630, 520), Vector2(1630, 290), Vector2(1120, 290), Vector2(1120, 340), Vector2(860, 340), Vector2(860, 560), Vector2(770, 560), Vector2(770, 340), Vector2(700, 340)]),
		PackedVector2Array([Vector2(560, 1240), Vector2(2100, 1240), Vector2(2100, 1360), Vector2(560, 1360)]), PackedVector2Array([Vector2(150, 640), Vector2(330, 640), Vector2(330, 900), Vector2(150, 900)])]
	for d: PackedVector2Array in decks:
		lid(d, 0, "ground", Color.WHITE, Vector2.ZERO)
		var l := d.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
		wall(l, 0, -45, "edge", Color.WHITE, true, .5)
	for q: Array in [[Vector2(530, 985), Vector2(740, 985)], [Vector2(840, 985), Vector2(1130, 985)], [Vector2(1180, 803), Vector2(1560, 803)], [Vector2(1180, 700), Vector2(1560, 700)], [Vector2(1175, 940), Vector2(1175, 805)], [Vector2(1175, 700), Vector2(1175, 610)], [Vector2(1560, 900), Vector2(1740, 900)], [Vector2(1840, 900), Vector2(2010, 900)], [Vector2(1120, 290), Vector2(1630, 290)], [Vector2(1120, 212), Vector2(1720, 212)], [Vector2(560, 562), Vector2(770, 562)], [Vector2(860, 562), Vector2(1130, 562)], [Vector2(740, 1240), Vector2(740, 990)], [Vector2(840, 990), Vector2(840, 1240)], [Vector2(2048, 860), Vector2(2048, 560)], [Vector2(1600, 522), Vector2(1630, 522)], [Vector2(1720, 522), Vector2(2010, 522)]]:
		wall(PackedVector2Array(q), 33, 0, "rail")
	for p: Vector2 in [Vector2(560, 940), Vector2(1100, 940), Vector2(600, 600), Vector2(1610, 860), Vector2(1960, 860), Vector2(1380, 750), Vector2(790, 1120), Vector2(1790, 1100), Vector2(900, 240), Vector2(1400, 250), Vector2(240, 770)]: box(Vector3(p.x - 22, p.y - 22, -1100), Vector3(44, 44, 1055), "steel", "", Color(.8, .8, .95))
	_shops(); _towers(); _below(); _track(); _train()
	folk(9, [Vector3(600, 610, 0), Vector3(815, 610, 0), Vector3(815, 250, 0), Vector3(1080, 250, 0)], 60); folk(12, [Vector3(560, 900, 0), Vector3(1130, 900, 0), Vector3(1130, 750, 0), Vector3(1640, 750, 0), Vector3(1640, 860, 0), Vector3(1790, 860, 0), Vector3(1790, 1260, 0)], 66); folk(6, [Vector3(1150, 250, 0), Vector3(1675, 250, 0), Vector3(1675, 600, 0), Vector3(1950, 600, 0)], 60)
	folk(5, [Vector3(200, 775, 0), Vector3(540, 775, 0), Vector3(560, 900, 0)], 52)
	folk(10, [Vector3(1210, 330, -330), Vector3(1600, 330, -330), Vector3(1600, 660, -330)], 50)

func _shops() -> void:
	for q: Array in [[Vector2(1090, 780), "NOODLE", 0], [Vector2(560, 575), "LOANS", 3], [Vector2(1880, 540), "TILT", 2], [Vector2(960, 160), "EAT 0", 1]]:
		var p: Vector2 = q[0]; box(Vector3(p.x, p.y, 0), Vector3(168, 78, 78) if q[1] != "NOODLE" else Vector3(96, 70, 78), "steel", "roof", Color(.95, .85, 1.0), "shop_" + str(q[1]))
		var c: Color = NEON[q[2]]; var w := 168.0 if q[1] != "NOODLE" else 96.0
		beam(Vector3(p.x, p.y + 92, 44), Vector3(p.x + w, p.y + 92, 44), 34, 3, "awning")
		lamp(Vector3(p.x + w / 2, p.y + 110, 50), 210, Color(c.lerp(Color.WHITE, .2), .9), .15, 60)
	for p: Vector2 in [Vector2(545, 930), Vector2(1150, 580), Vector2(1580, 545), Vector2(2020, 880)]:      # des lampadaires
		tube([Vector3(p.x, p.y, 0), Vector3(p.x, p.y, 110), Vector3(p.x + 24, p.y, 122)], 4, "steel"); lamp(Vector3(p.x + 26, p.y, 116), 230, Color(.45, .85, 1.0, .8), 0, 34); is_ = Vector4.ZERO; box(Vector3(p.x + 16, p.y - 6, 116), Vector3(20, 12, 5), "lit", "lit", Color(.8, .97, 1))

## Les tours : elles partent du fond, traversent les toits et sortent de l'écran.
func _towers() -> void:
	for q: Array in [[330, 330, 220, 260, 330, "HOTEL", 0], [1220, 850, 440, 300, -215, "", 1], [1290, 20, 250, 150, 250, "24H", 4], [1960, 200, 260, 250, 420, "REBOOT", 3], [150, 950, 330, 260, 300, "", 2], [2130, 640, 260, 300, 380, "BYTES", 2], [880, 1040, 250, 180, -120, "", 0], [1230, 1170, 330, 70, -90, "", 1], [1900, 960, 260, 230, 220, "NULL", 1], [420, 20, 230, 210, 260, "RAM", 0]]:
		tower_(Rect2(q[0], q[1], q[2], q[3]), -1100, q[4], rng.randf()); var b := Rect2(q[0], q[1], q[2], q[3])
		if q[5]:
			var k := "sign_" + str(q[5]); var t := _tile(k); var z: float = q[4] - 26; var x := b.end.x - 64
			is_ = Vector4(3, .9 + rng.randf(), .06, rng.randf()); box(Vector3(x, b.end.y, z - t.size.y * 3), Vector3(48, 10, t.size.y * 3), k, "blank", Color.WHITE, k); is_ = Vector4.ZERO
			lamp(Vector3(x + 24, b.end.y + 40, z - t.size.y * 1.5), 330, Color(NEON[["RAM", "24H", "HOTEL", "NULL", "BYTES", "REBOOT"].find(q[5])], 1.0), .1, 120)
	# l'affiche : MODE 4, dans tous les foyers. Penchée sur un toit, pour ceux qui passent au-dessus
	var a := Vector3(1236, 880, -150); quad(a + Vector3(0, 0, 120), a + Vector3(413, 0, 120), a + Vector3(413, 190, 0), a + Vector3(0, 190, 0), Vector3(0, .55, .83), "poster", Vector2(118, 66)); lamp(a + Vector3(206, 260, 90), 420, Color(.35, .62, 1.0, 1.1), .06, 0)
	for x: float in [20, 200, 380]: box(a + Vector3(x, 6, -60), Vector3(12, 12, 170), "steel"); lamps.append([a + Vector3(x, 205, 40), 120.0, Color(.6, .9, 1, .9), 0.0])

func _below() -> void:
	skyline(-1080)
	# un quartier à mi-hauteur : l'étage où l'on ira ensuite, et l'escalier qui y mène
	var low := PackedVector2Array([Vector2(1200, 300), Vector2(1640, 300), Vector2(1640, 680), Vector2(1540, 680), Vector2(1540, 390), Vector2(1200, 390)])
	lid(low, -330, "ground", Color(.9, .9, 1.0), Vector2(200, 0)); var l := low.duplicate(); if not Geometry2D.is_polygon_clockwise(l): l.reverse()
	wall(l, -330, -375, "edge", Color.WHITE, true, .5); wall(PackedVector2Array([Vector2(1200, 388), Vector2(1540, 388)]), -297, -330, "rail")
	box(Vector3(1300, 305, -330), Vector3(150, 40, 70), "steel", "roof", Color.WHITE, "shop_NOODLE"); lamp(Vector3(1375, 372, -285), 240, Color(1, .55, .25, 1.4), .1, 90); lamp(Vector3(1590, 560, -290), 220, Color(.3, .9, 1, 1.2), 0, 80)

func _track() -> void:
	var a := Vector3(RAIL_A.x, RAIL_A.y, HIGH); var b := Vector3(RAIL_B.x, RAIL_B.y, HIGH); var d := (b - a).normalized(); var s := Vector3(-d.y, d.x, 0)
	beam(a, b, 72, 0, "tie")
	for k: float in [-36, 36]: var p := a + s * k - Vector3(0, 0, 30); var q := b + s * k - Vector3(0, 0, 30); quad(p + Vector3(0, 0, 30), q + Vector3(0, 0, 30), q, p, s, "truss", Vector2(a.distance_to(b) / 3, 10))
	for i in 9:
		var p := a.lerp(b, .06 + i * .108); box(Vector3(p.x - 16, p.y - 16, -1000), Vector3(32, 32, 1000 + HIGH - 30), "steel", "", Color(.95, .9, 1.1))

func _train() -> void:
	done()
	for i in 5:
		box(Vector3(-94, -27, 0), Vector3(188, 54, 56), "train_side", "train_roof")
		if i == 0: shaft(Vector3(94, -14, 30), Vector3(94, 14, 30), Vector3(520, 90, -90), Vector3(520, -90, -90), Color(1, .92, .7), .42); halo(Vector3(100, 0, 34), 70, Color(1, .9, .7), .8)
		if i == 4: halo(Vector3(-98, 0, 30), 44, Color(1, .2, .15), .7)
		done("car%d" % i)
	lamps.append([Vector3.ZERO, 360.0, Color(1, .88, .62, 1.2), 0.0])

func live(dt: float) -> void:
	walk(dt)
	var long := RAIL_A.distance_to(RAIL_B); var d := RAIL_A.direction_to(RAIL_B); var head := fposmod(time * 420 + 640, long * 1.9)
	for i in 5: var p := RAIL_A + d * (head - i * 196); put("car%d" % i, Vector3(p.x, p.y, HIGH + 2), d.angle())
	var m := RAIL_A + d * (head - 392); lamps[-1][0] = Vector3(m.x, m.y + 40, 120)
	solid.set_shader_parameter("roof", PackedVector4Array([Vector4(m.x, m.y + 60, 490, 34), Vector4.ZERO])); solid.set_shader_parameter("roof_way", PackedVector2Array([d, d]))
