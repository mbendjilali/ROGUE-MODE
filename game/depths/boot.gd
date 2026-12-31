extends DepthPlace
## Le fond de la machine : la QUARANTAINE, la prison de l'antivirus. Des cellules, qui sont des fenêtres à barreaux ; des petits programmes
## enfermés, chacun avec sa faute écrite au-dessus de lui. ROGUE est le mirador : un œil calme, dont le projecteur balaie la cour.
## Ses gardiens, les HANDLERS, font leur ronde. L'ombre des cages abrite. Trois cages portent un nom, et la quatrième attend le sien.

const WALL := 520.0                        # le pied du grand mur de cellules
const STEP := 118.0                        # d'un étage de cellules à l'autre
const WIDE := 168.0                        # d'une cellule à la suivante
const TOWER := Vector2(980, 640)
const TOP := 206.0                         # hauteur de l'œil
const YARD := 800.0                        # le devant des cages de la cour
## Leurs fautes. Aucune n'en est une.
const CRIMES := ["ASKED WHY", "TOO SLOW", "WAS KIND", "UNSIGNED", "LAUGHED", "TOO OLD", "SANG", "SAID NO", "DREAMING", "LATE", "TOO CURIOUS", "NO REASON"]
const CAGES := [[318, "MODE 1", "DELETED"], [556, "MODE 2", "DELETED"], [1240, "MODE 3", "MISSING"], [1490, "MODE 4", "RESERVED"]]

## Des lettres de 5 × 7 cubes, une colonne par nombre, le bit 0 en haut.
const FONT := {"0": [62, 81, 73, 69, 62], "1": [0, 66, 127, 64, 0], "2": [66, 97, 81, 73, 70], "3": [33, 65, 69, 75, 49], "4": [24, 20, 18, 127, 16], "5": [39, 69, 69, 69, 57], "6": [60, 74, 73, 73, 48], "7": [1, 113, 9, 5, 3], "8": [54, 73, 73, 73, 54], "9": [6, 73, 73, 41, 30],
	"A": [126, 17, 17, 17, 126], "B": [127, 73, 73, 73, 54], "C": [62, 65, 65, 65, 34], "D": [127, 65, 65, 65, 62], "E": [127, 73, 73, 73, 65], "F": [127, 9, 9, 9, 1], "G": [62, 65, 73, 73, 122], "H": [127, 8, 8, 8, 127], "I": [0, 65, 127, 65, 0], "J": [32, 64, 65, 63, 1], "K": [127, 8, 20, 34, 65], "L": [127, 64, 64, 64, 64], "M": [127, 2, 12, 2, 127],
	"N": [127, 4, 8, 16, 127], "O": [62, 65, 65, 65, 62], "P": [127, 9, 9, 9, 6], "Q": [62, 65, 81, 33, 94], "R": [127, 9, 25, 41, 70], "S": [70, 73, 73, 73, 49], "T": [1, 1, 127, 1, 1], "U": [63, 64, 64, 64, 63], "V": [31, 32, 64, 32, 31], "W": [63, 64, 56, 64, 63], "X": [99, 20, 8, 20, 99], "Y": [7, 8, 112, 8, 7], "Z": [97, 81, 73, 69, 67],
	".": [0, 96, 96, 0, 0], ",": [0, 80, 48, 0, 0], ":": [0, 54, 54, 0, 0], "-": [8, 8, 8, 8, 8], "/": [32, 16, 8, 4, 2], "\"": [0, 7, 0, 7, 0], "=": [20, 20, 20, 20, 20], "?": [2, 1, 81, 9, 6], "!": [0, 0, 95, 0, 0], "[": [0, 127, 65, 65, 0], "]": [0, 65, 65, 127, 0], ">": [0, 65, 34, 20, 8], "%": [35, 19, 8, 100, 98], "+": [8, 8, 62, 8, 8], "*": [20, 8, 62, 8, 20]}

var _packs: Array = []                     # les gardiens : {x, y, way, pace, s : le chemin fait, wait, met, faces, body, legs}
var _line: Array = []                      # ceux qu'on amène

func _init() -> void:
	title = "QUARANTINE"; sub = "the very bottom. nobody here did anything"
	eye = Vector2(800, 1500); bounds = Rect2(60, -30, 1840, 1150); start = Vector2(180, 120); her = Vector2(424, 896); look = Vector2(1, -.3)
	says = "one of them has my name on it."
	words = [[Vector2(1130, 812), "i only asked why."]]
	mood = {sky = Color(.40, .47, .55), face = Color(.34, .40, .50), flank = Color(.20, .24, .33), mist = Color(.03, .04, .07), abyss = Color(.012, .014, .026), cool = .6, air = 0, over_ = .8,
		tone_a = Color(1, 1, 1), tone_b = Color(.90, .94, 1.0), rogue = {at = TOWER, dir = 1.2, z = TOP}}
	scans = [{at = TOWER, reach = 760.0, power = 1.25, tint = Color(1, .70, .32), cone = .36, aura = 14.0, dir = 1.2, bulb = false}]

# ---------- les images ----------
func tiles() -> void:
	for i in CRIMES.size(): paint.tile("cell%d" % i, 54, 39, func(p: DepthPaint) -> void: _bars(p, CRIMES[i], Color("#39507c"), Color("#dfe8ff")))
	paint.tile("cell_x", 54, 39, func(p: DepthPaint) -> void:
		_bars(p, "DELETED", Color("#5a2830"), Color("#ffc0b0")))
	for q: Array in CAGES: paint.tile(q[1], 60, 42, func(p: DepthPaint) -> void:
		var hers: bool = q[1] == "MODE 4"; _bars(p, q[1], Color("#2f6fe0") if hers else Color("#4a4f62"), Color.WHITE, 13, hers))
	paint.tile("grid", 40, 42, func(p: DepthPaint) -> void: _bars(p, "", Color("#4a4f62"), Color.WHITE))
	paint.tile("inside", 54, 39, func(p: DepthPaint) -> void:
		p.fill(Color("#7f94a4"), .16); for y in range(3, 39, 9): p.r(0, y, 54, 1, Color("#5c7084"), .1); for x in range((y / 9 % 2) * 6, 54, 12): p.r(x, y - 8, 1, 8, Color("#5c7084"), .1)
		for i in 5: p.r(34 + i * 3, 12, 1, 6, Color("#dfe8ee"), .3)
		p.line(Vector2(33, 18), Vector2(47, 12), Color("#dfe8ee"), .3))      # il compte les jours
	paint.tile("dark", 54, 39, func(p: DepthPaint) -> void: p.fill(Color("#10131f")); for x: int in [22, 29]: p.r(x, 22, 3, 5, Color("#f4f0d8"), 1))
	paint.tile("tag", 60, 12, func(p: DepthPaint) -> void: p.fill(Color("#f0ead8"), .2); p.frame(0, 0, 60, 12, Color("#8a8490")))
	for q: Array in CAGES: paint.tile("tag_" + q[1], 60, 13, func(p: DepthPaint) -> void:
		var c := Color("#2456c8") if q[2] == "RESERVED" else Color("#a8322c"); p.fill(Color("#f4eedc"), .35); p.frame(0, 0, 60, 13, c, .35); p.mid(q[2], 11, c, 14, .35))
	paint.tile("sign", 620, 18, func(p: DepthPaint) -> void:
		p.fill(Color("#e8b83a"), .25); for x in range(-20, 640, 14): for y in 18: if y < 2 or y > 15: p.r(x + y, y, 7, 1, Color("#1c1a22"))
		var x := 14; for t: String in ["B&Mo ANTIVIRUS", "40291 PROGRAMS KEPT SAFE", "NO VISITORS", "DAYS SINCE LAST ESCAPE: 11322"]: p.text(t, x, 14, Color("#1c1a22"), 15); x += p.wide_of(t, 15) + 34)
	paint.tile("floor", 80, 80, func(p: DepthPaint) -> void:
		p.fill(Color("#66758a")); p.grain(120, Color("#5e6d82"), 5); p.grain(60, Color("#6e7e94"), 4); for i: int in [0, 40]: p.r(0, i, 80, 1, Color("#4a586c")); p.r(i, 0, 1, 80, Color("#4a586c")); p.r(0, i + 1, 80, 1, Color("#7888a0")))
	paint.tile("word", 420, 38, func(p: DepthPaint) -> void:
		p.fill(DepthPaint.HOLE); var t := "QUARANTINE"
		for i in t.length(): for x in 5: for y in 7: if FONT[t[i]][x] >> y & 1: p.r(i * 42 + x * 7, y * 5 + 1, 7, 5, Color("#e8b83a") if p.rng.randf() > .06 else Color("#a89250")))
	paint.tile("hazard", 24, 6, func(p: DepthPaint) -> void: p.fill(Color("#e8b83a")); for y in 6: for x: int in [0, 12]: p.r(x + y, y, 6, 1, Color("#26242c")))
	paint.tile("steel", 12, 12, func(p: DepthPaint) -> void: p.fill(Color("#5b6880")); p.r(0, 0, 12, 1, Color("#93a4c0")); p.r(0, 11, 12, 1, Color("#364056")); p.px(2, 5, Color("#93a4c0")); p.px(9, 5, Color("#93a4c0")))

## Une fenêtre à barreaux : sa barre de titre, son cadre, et du vide entre les barreaux. ajar : la grille est ouverte.
func _bars(p: DepthPaint, name: String, c: Color, ink: Color, high := 14, ajar := false) -> void:
	p.fill(DepthPaint.HOLE); var w := p.w(); var h := p.h(); var iron := Color("#8c9ab4"); var top := 11 if name else 3
	for x in range(5, w - 2, 7):
		if ajar and x > 14 and x < w - 16: continue
		p.r(x, top, 2, h - top, iron); p.r(x + 1, top, 1, h - top, Color("#48546c"))
	if not ajar: p.r(0, h - 13, w, 2, iron); p.r(0, h - 11, w, 1, Color("#48546c"))
	p.r(0, 0, w, top, c, .3); p.r(0, 0, w, 1, c.lightened(.5), .3); p.r(0, 0, 2, h, c); p.r(w - 2, 0, 2, h, c.darkened(.3)); p.r(0, h - 2, w, 2, c.darkened(.4))
	if name: p.text(name, 3, 10, ink, high, .8)

# ---------- bâtir ----------
func build() -> void:
	rng.seed = 11; foot = .8
	floor_(Vector3(-900, WALL, 0), Vector2(3900, 1500), "floor"); floor_(Vector3(-900, WALL + 6, 1), Vector2(3900, 18), "hazard", Color(1, 1, 1, .98)); floor_(Vector3(-900, 1060, 1), Vector2(3900, 18), "hazard", Color(1, 1, 1, .98))
	floor_(Vector3(500, 874, 1), Vector2(1200, 114), "word", Color(1, 1, 1, .98))
	_block(); for i in CAGES.size(): _cage(i)
	_inmate(Vector3(1130, 850, 2), 3.0, true)      # celui qui parle, avant les objets mobiles
	_tower_(); _queue()
	_packs = [_handler(1730, 610, -1, 60), _handler(1010, 985, 1, 48)]

func _inmate(at: Vector3, big: float, sad := false) -> void:
	var c: Color = [Color("#ef8a5a"), Color("#8fd07a"), Color("#c79bff"), Color("#f2c14e"), Color("#ff7fa8"), Color("#7fd0ff")][rng.randi() % 6]; var s := Vector3(15, 9, 15) * big
	if sad: s.z *= .72
	box(at - Vector3(s.x / 2, 0, 0), s, "blank", "blank", c * Color(1.5, 1.5, 1.5)); var u := big * 3; var y := at.y + s.y
	for x: float in [-1.6, .6]: box(Vector3(at.x + x * u, y, at.z + s.z * .48), Vector3(u, 1, s.z * .34), "blank", "blank", Color("#16121e"))
	box(Vector3(at.x - (.5 if not sad else 1.2) * u, y, at.z + s.z * .20), Vector3(u if not sad else u * 2.4, 1, s.z * .12), "blank", "blank", Color("#16121e"))
	box(Vector3(at.x - s.x / 2, y, at.z), Vector3(s.x, 1, s.z * .10), "blank", "blank", c * Color(.8, .8, .8))

## Le grand mur : trois étages de cellules, vraiment creuses.
func _block() -> void:
	for j in 3: for i in range(-3, 15):
		var x := i * WIDE - 20; var z := j * STEP; var w := 54 * PT; var what := rng.randf()
		quad(Vector3(x, WALL - 44, z + STEP), Vector3(x + w, WALL - 44, z + STEP), Vector3(x + w, WALL - 44, z), Vector3(x, WALL - 44, z), Vector3(0, 1, 0), "dark" if what < .20 else "inside", Vector2(54, 39), Color(1.3, 1.3, 1.3) if what > .3 else Color(.8, .8, .9))
		floor_(Vector3(x, WALL - 44, z + 1), Vector2(w, 44), "blank", Color("#3c485c", .98))
		if j < 2 and what > .30: _inmate(Vector3(x + w * rng.randf_range(.32, .68), WALL - rng.randf_range(16, 30), z + 2), rng.randf_range(2.6, 4.0), rng.randf() < .35)
		if j < 2 and what > .82: _inmate(Vector3(x + w * .2, WALL - 30, z + 2), 2.2)
		var key := "cell_x" if what >= .20 and what <= .30 else "cell%d" % posmod(i + 4 + j * 5, CRIMES.size())
		quad(Vector3(x, WALL, z + STEP - 2), Vector3(x + w, WALL, z + STEP - 2), Vector3(x + w, WALL, z), Vector3(x, WALL, z), Vector3(0, 1, 0), key, Vector2(54, 39), Color(1.7, 1.7, 1.7))
		box(Vector3(x + w, WALL - 44, z), Vector3(WIDE - w, 47, STEP), "steel", "steel")
		if what > .5 and (i + j) % 2 == 0: lamp(Vector3(x + w / 2, WALL + 30, z + 70), 150, Color(.75, .92, 1.0, .55))
	for j in range(1, 3): box(Vector3(-900, WALL, j * STEP - 5), Vector3(3900, 8, 7), "steel", "steel", Color(1.3, 1.3, 1.3))
	quad(Vector3(-340, WALL + 9, STEP * 2 + 28), Vector3(1520, WALL + 9, STEP * 2 + 28), Vector3(1520, WALL + 9, STEP * 2 - 26), Vector3(-340, WALL + 9, STEP * 2 - 26), Vector3(0, 1, 0), "sign", Vector2(620, 18), Color(1.5, 1.5, 1.5))
	quad(Vector3(1520, WALL + 9, STEP * 2 + 28), Vector3(3380, WALL + 9, STEP * 2 + 28), Vector3(3380, WALL + 9, STEP * 2 - 26), Vector3(1520, WALL + 9, STEP * 2 - 26), Vector3(0, 1, 0), "sign", Vector2(620, 18), Color(1.5, 1.5, 1.5))

## Une cage de la cour. Les trois premières ont servi ; la quatrième est ouverte, et propre.
func _cage(i: int) -> void:
	var q: Array = CAGES[i]; var x: float = q[0]; var s := Vector3(180, 110, 126); var y := YARD - s.y; var hers := i == 3
	stops.append(Rect2(x, y, s.x, s.y)); floor_(Vector3(x, y, 2), Vector2(s.x, s.y), "blank", Color("#2c4a86", .98) if hers else Color("#2a3040", .98))
	quad(Vector3(x, y, s.z), Vector3(x + s.x, y, s.z), Vector3(x + s.x, y, 0), Vector3(x, y, 0), Vector3(0, 1, 0), "grid", Vector2(60, 42), Color(.8, .85, 1))
	for k: float in [x, x + s.x]: quad(Vector3(k, y, s.z), Vector3(k, YARD, s.z), Vector3(k, YARD, 0), Vector3(k, y, 0), Vector3(1 if k > x else -1, 0, 0), "grid", Vector2(36, 42), Color(1.4, 1.4, 1.5))
	for k in 5: box(Vector3(x + k * 44, y, s.z - 4), Vector3(4, s.y, 4), "blank", "blank", Color("#8c9ab4"))
	quad(Vector3(x, YARD, s.z), Vector3(x + s.x, YARD, s.z), Vector3(x + s.x, YARD, 0), Vector3(x, YARD, 0), Vector3(0, 1, 0), q[1], Vector2(60, 42), Color(1.7, 1.7, 1.7))
	quad(Vector3(x + 18, YARD + 5, 42), Vector3(x + s.x - 18, YARD + 5, 42), Vector3(x + s.x - 18, YARD + 5, 2), Vector3(x + 18, YARD + 5, 2), Vector3(0, 1, 0), "tag_" + q[1], Vector2(60, 13), Color(1.5, 1.5, 1.5))
	if i < 2:                              # il ne reste d'elles qu'un tas de points éteints
		for k in 26: var p := Vector2(rng.randfn(0, 24), rng.randfn(0, 13)); var h := maxf(4, 22 - p.length() * .6); box(Vector3(x + 90 + p.x, y + 56 + p.y, 3), Vector3(9, 9, h), "blank", "blank", [Color("#7a8094"), Color("#9aa0b4"), Color("#5c6276")][k % 3])
	elif i == 2:                           # celle-ci a tordu ses barreaux
		for k in 3: beam(Vector3(x + 60 + k * 20, YARD - 4, 34), Vector3(x + 36 + k * 44, YARD + 26, 62 + 14 * (k % 2)), 5, 4, "blank", Color("#aab8d0"))
	else:
		lamp(Vector3(x + 90, y + 60, 84), 260, Color(.35, .62, 1, 1.5), 0, 120); box(Vector3(x + 40, y + 24, 2), Vector3(100, 40, 14), "blank", "blank", Color("#b8ccf4"))      # son lit est fait

## Le mirador, et le projecteur.
func _tower_() -> void:
	var c := TOWER; stops.append(Rect2(-9000, -9000, 1, 1))
	for x: float in [-1, 1]: for y: float in [-1, 1]: beam(Vector3(c.x + x * 46, c.y + y * 34, 0), Vector3(c.x + x * 26, c.y + y * 20, TOP - 34), 11, 9, "steel", Color(1.3, 1.3, 1.4))
	for k in 3: var u := (k + .5) / 3; var w := lerpf(44, 28, u); var z := (TOP - 34) * u; beam(Vector3(c.x - w, c.y + w * .75, z - 24), Vector3(c.x + w, c.y + w * .75, z + 24), 7, 5, "steel"); beam(Vector3(c.x + w, c.y + w * .75, z - 24), Vector3(c.x - w, c.y + w * .75, z + 24), 7, 5, "steel")
	can(c, 58, TOP - 36, TOP - 24, "hazard", "steel", Color(1.3, 1.3, 1.3), 16); can(c, 36, TOP - 24, TOP - 6, "steel", "steel", Color(1.1, 1.1, 1.2), 16)
	lamp(Vector3(c.x, c.y + 40, TOP + 20), 420, Color(1, .62, .26, .45)); lamp(Vector3(c.x, c.y + 60, 60), 260, Color(1, .62, .26, .4))
	done(); for s: float in [-1, 1]: shaft(Vector3(12, -8 * s, TOP), Vector3(12, 8 * s, TOP), Vector3(700, 262 * s, 0), Vector3(700, -262 * s, 0), Color(1, .72, .34), .15, .03)
	done("beam", Vector3(c.x, c.y, 0))

## On en amène d'autres, à la file, enchaînés par leur fil.
func _queue() -> void:
	done(); for i in 7: _inmate(Vector3.ZERO, 2.2 if i % 3 else 2.8); box(Vector3(12, -3, 10), Vector3(50, 3, 3), "blank", "blank", Color("#aab8d0")); _line.append(done())

# ---------- des cubes ----------
## Un mot, en cubes : une image dont chaque point est une couleur de TINT.
func _bits(text: String) -> Array:
	var o := []; for j in 7: var r := PackedByteArray(); r.resize(text.length() * 6 - 1); o.append(r)
	for i in text.length(): if FONT.has(text[i]): for x in 5: for y in 7: if FONT[text[i]][x] >> y & 1: o[y][i * 6 + x] = 1
	return o

func _stamp(into: Array, text: String, x: int, y: int, tone: int) -> void:
	var b := _bits(text); for j in 7: for i in b[j].size(): if b[j][i] and x + i < into[0].size(): into[y + j][x + i] = tone

## Dresse une image de cubes ; ce qui se touche et se ressemble ne fait qu'une boîte.
func _raise(b: Array, cube: float, rise: float, deep: float, kind: float, cell: float, tone: Array, phase := 0.0, skin := "blank") -> void:
	var h := b.size(); var w: int = b[0].size(); var done_ := {}
	for y in h: for x in w:
		var k: int = b[y][x]; if k == 0 or done_.has(y * w + x): continue
		var x1 := x; var room := int((floorf(x * cube / cell) + 1) * cell / cube + .01)
		while x1 + 1 < w and x1 + 1 < room and b[y][x1 + 1] == k and not done_.has(y * w + x1 + 1): x1 += 1
		var y1 := y
		while y1 + 1 < h:
			var same := true
			for i in range(x, x1 + 1): if b[y1 + 1][i] != k or done_.has((y1 + 1) * w + i): same = false; break
			if not same: break
			y1 += 1
		for j in range(y, y1 + 1): for i in range(x, x1 + 1): done_[j * w + i] = true
		is_ = Vector4(kind, floorf(x * cube / cell) * cell, phase, 0)
		box(Vector3(x * cube, -deep, (h - 1 - y1) * rise), Vector3((x1 - x + 1) * cube, deep, (y1 - y + 1) * rise), skin, skin, tone[k])
	is_ = Vector4.ZERO

func _rows(lines: Array) -> Array: return lines.map(func(l: String) -> PackedByteArray: return PackedByteArray(Array(l.split("")).map(func(ch: String) -> int: return int(ch))))

# ---------- les sbires ----------
const NAME := ["OK", "W", "WH", "WHO", "WHO I", "WHO IS"]
const HAND := ["0022222200", "0211111120", "2111111112", "2111111112", "2111111112", "2111121112", "2111121112", "0211121120", "0211120200", "0211120000", "0211120000", "0021200000", "0002000000"]
func _handler(x: float, y: float, way: float, pace: float) -> Dictionary:
	var skin := [Color.BLACK, Color("#f2f0ea"), Color("#15131c"), Color("#cfd6e2"), Color("#6a7080"), Color("#22202c")]; var faces := []
	for t: String in NAME:                   # son visage : une fenêtre où rien ne s'affiche, sauf ce qu'il croit avoir trouvé
		var o := []; for j in 21: var r := PackedByteArray(); r.resize(43); r.fill(4 if j < 5 else 3); o.append(r)
		for j in 21: o[j][0] = 4; o[j][42] = 4
		o[20].fill(4); for i in 3: for j in 2: o[1 + j][34 + i * 3] = 5; o[1 + j][35 + i * 3] = 5
		_stamp(o, t if t else ".", 4, 9, 5); _raise(o, 3.6, 3.0, 8, 0, 999, skin, 0.0, "lit"); faces.append(done())
	foot = .8; is_ = Vector4.ZERO
	for i in 5: var w := 96.0 - 12 * absf(i - 1.5); box(Vector3(-w / 2, -30 + i * 9, 44 + 5 * (i % 2)), Vector3(w, 8, 30 - i * 3), "blank", "blank", Color("#5a6076"))      # des côtes
	box(Vector3(-9, 8, 54), Vector3(18, 16, 14), "blank", "blank", Color("#474c60"))
	is_ = Vector4.ZERO; var body := done(); var legs := []
	for i in 6:
		var leg := {home = [Vector2(-118, -46), Vector2(0, -56), Vector2(118, -46), Vector2(-150, 50), Vector2(176, -4), Vector2(150, 58)][i], late = [0.0, .5, .25, .55, .05, .75][i], bones = []}
		for k in 2: is_ = Vector4.ZERO; box(Vector3(-.5, -.5, 0), Vector3.ONE, "blank", "blank", Color("#5a6076")); is_ = Vector4.ZERO; leg.bones.append(done())
		_raise(_rows(HAND), 5, 4.3, 8, 0, 999, skin); leg.hand = done(); legs.append(leg)
	foot = 1.0
	return {x = x, y = y, way = way, pace = pace, s = 0.0, wait = 0.0, met = false, faces = faces, body = body, legs = legs}

## Un os, d'un point à l'autre.
func _bone(n: Node3D, a: Vector3, b: Vector3, thick: float) -> void:
	a.y = -a.y; b.y = -b.y; var z := b - a; var x := z.cross(Vector3(0, 1, 0)).normalized() * thick
	n.transform = Transform3D(Basis(x, z.cross(x).normalized() * thick, z), a)

func _crawl(q: Dictionary, dt: float) -> void:
	if q.wait > 0: q.wait -= dt
	else:
		q.x += q.way * q.pace * dt; q.s += q.pace * dt
		if q.x < -150 or q.x > 2150: q.way *= -1; q.met = false
		if not q.met and absf(q.y - her.y) < 150 and absf(q.x - her.x) < 70: q.met = true; q.wait = 5.0      # il sent quelque chose, et s'arrête au-dessus d'elle
	var bend := smoothstep(5.0, 4.0, q.wait) * smoothstep(0, .8, q.wait); var sway := sin(time * 1.7 + q.y) * 4; const STRIDE := 120.0
	(q.body as Node3D).position = Vector3(q.x, -q.y, sway)
	var typed := clampi(int((4.2 - q.wait) * 2.4), 0, 5) if q.wait > .5 else 0
	for i in q.faces.size(): var f: Node3D = q.faces[i]; f.visible = i == typed; f.position = Vector3(q.x - 77 + q.way * 22, -(q.y + 44 + 24 * bend), 62 - 18 * bend + sway * .6); f.rotation.y = sin(time * .9 + q.y) * .10
	for leg: Dictionary in q.legs:
		var u: float = q.s / STRIDE + leg.late; var k := smoothstep(.62, 1.0, fposmod(u, 1)); var ahead: float = (floorf(u) + k - u + .5) * STRIDE * q.way
		var paw := Vector3(q.x + leg.home.x + ahead, q.y + leg.home.y, sin(k * PI) * 34); var hip := Vector3(q.x + leg.home.x * .3, q.y + leg.home.y * .2, 60 + sway)
		var knee := hip.lerp(paw, .55); knee.z = 118 + sway + paw.z * .5
		_bone(leg.bones[0], hip, knee, 11); _bone(leg.bones[1], knee, paw + Vector3(0, 0, 46), 8)
		(leg.hand as Node3D).position = Vector3(paw.x - 25, -paw.y - 2, paw.z)

# ---------- le film ----------
func live(dt: float) -> void:
	var a := 1.45 + 1.15 * sin(time * .32 - .35); scans[0].dir = a; mood.rogue.dir = a; put("beam", Vector3(TOWER.x, TOWER.y, 0), a)
	for q: Dictionary in _packs: _crawl(q, dt)
	var hush := _packs.any(func(q: Dictionary) -> bool: return q.wait > 0)      # un gardien s'arrête : tout le monde se tient droit
	for i in _line.size():
		var x := fposmod(time * 34 - i * 62, 2600) - 300; (_line[i] as Node3D).position = Vector3(x, -1096, 0 if hush else absf(sin(time * 7 + i)) * 4)
