extends Node2D
## Ce que lisent les volumes de la forêt (forest.gd, relief.gdshader) : les couronnes vues de dessus, puis l'alphabet, les fenêtres des arbres
## et les marches. Peint une seule fois, 600 × 566 points de 3 unités.

const SIZE := Vector2(600, 566)
const LETTERS := Vector2(452, 4)          # en points. Même place dans relief.gdshader
## Des lettres de 3 × 5 points : une rangée par chiffre. Les seize premières servent aux octets des falaises.
const GLYPHS := {"0": "75557", "1": "26227", "2": "61247", "3": "61216", "4": "55711", "5": "74616", "6": "34757", "7": "71222", "8": "75757", "9": "75716", "A": "25755", "B": "65656", "C": "34443", "D": "65556", "E": "74647", "F": "74644",
	"G": "34553", "H": "55755", "I": "72227", "J": "11152", "K": "55655", "L": "44447", "M": "57755", "N": "65555", "O": "25552", "P": "65644", "Q": "25563", "R": "65655", "S": "34216", "T": "72222", "U": "55557", "V": "55552", "W": "55775", "X": "55255", "Y": "55222", "Z": "71247",
	"{": "32623", "}": "62326", "(": "12221", ")": "42224", ";": "02024", "=": "07070", "<": "12421", ">": "42124", "/": "11244", "*": "52725", "+": "02720", "-": "00700", ".": "00002", ":": "02020", "_": "00007", "!": "22202", "?": "61202", "\\": "44211", ",": "00024", "'": "22000"}
const PANEL := Vector2i(34, 22)            # une fenêtre poussée dans un arbre, en points
const PANELS := ["MAIL", "PHOTOS", "RAIN", "NEWS", "CHESS", "SONGS", "CLOCK", "MAP", "CHAT", "NO REPLY"]
const STAIRS := ["FOREST", "FOREST/UP", "UP/UP", "UP/MORE", "TOP"]
const BAR := Vector2i(37, 7)

## Un arbre est un programme qui tourne : ses étages et ses feuilles sont des fenêtres. Une teinte par couleur d'arbre : sombre, moyenne, claire, encre.
const LEAF := Vector2i(20, 14)
const BODY := Vector2i(52, 36)
const WIDTHS := [52, 44, 36, 28, 20, 12]
const TINTS := [[Color("#4a2418"), Color("#a8562c"), Color("#f0a058"), Color("#ffdca0")], [Color("#0c3a42"), Color("#1f8a88"), Color("#5fe0cc"), Color("#c8fff0")], [Color("#2c1c52"), Color("#6f48b8"), Color("#b890ff"), Color("#ecdcff")], [Color("#143c20"), Color("#2f8a3c"), Color("#8ee060"), Color("#e4ffc0")]]
const NAMES := ["THREAD.EXE", "INIT", "GROW.EXE", "CRON", "PINE", "IDLE", "FERN.DLL", "ROOT"]
static func tier_at(tint: int, w: int, odd: int) -> Vector2: return Vector2(452 + [0, 53, 98, 0, 29, 50][w], 160 + tint * 36 + odd * 18 + (9 if w > 2 else 0)) * 3
static func body_at(tint: int) -> Vector2: return Vector2(452 + (tint % 2) * 54, 306 + tint / 2 * 38) * 3
static func leaf_at(tint: int, i: int) -> Vector2: return Vector2(452 + i * 21, 384 + tint * 15) * 3
const LOADING := Vector2(452, 460) * 3    # 34 × 14 points
const SHUT := Vector2(488, 460) * 3       # la pancarte des ponts pas encore ouverts, même taille
const EDGE := Vector2(452, 446) * 3       # la barre de titre des falaises, 140 × 13. Même place dans sol.gdshader

static func panel_at(i: int) -> Vector2: return Vector2(452 + (i % 4) * 36, 20 + (i / 4) * 24) * 3
static func bar_at(i: int) -> Vector2: return Vector2(452, 100 + i * 9) * 3
## Un arbre : sombre, moyen, clair, bout des fils.
const CROWNS := [[Color("#5c2f1c"), Color("#b0602c"), Color("#e59a4e"), Color("#ffd9a0")], [Color("#143f46"), Color("#23808a"), Color("#4fc4b8"), Color("#baffee")],
	[Color("#36205c"), Color("#6d43a8"), Color("#a878e0"), Color("#ead0ff")], [Color("#26401c"), Color("#54823a"), Color("#97b850"), Color("#eaffa8")]]

var _r := RandomNumberGenerator.new()

static func crown_at(i: int) -> Vector2: return Vector2(100 + (i % 6) * 190, 100 + (i / 6) * 190)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / 3); draw_rect(Rect2(Vector2.ZERO, SIZE * 3), Color.BLACK)
	for i in 8:                              # deux couronnes par couleur
		_r.seed = 100 + i; _tree(crown_at(i), 88, i % 4)
		for k in 9: _write(GLYPHS.keys()[_r.randi_range(16, 49)], crown_at(i) + Vector2.from_angle(k * 2.4) * 88 * _r.randf_range(.3, .85), CROWNS[i % 4][3])
	_plates()

func _write(text: String, at: Vector2, c: Color, size := 1, holes := 0.0) -> void:
	var o := (at / 3).floor()
	for i in text.length():
		if not GLYPHS.has(text[i]) or _r.randf() < holes: continue
		for y in 5:
			var row := int(GLYPHS[text[i]][y])
			for x in 3: if row >> (2 - x) & 1: draw_rect(Rect2((o + Vector2(i * 4 + x, y) * size) * 3, Vector2.ONE * 3 * size), c)
func _box(at: Vector2, x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(at + Vector2(x, y) * 3, Vector2(w, h) * 3), c)

## L'alphabet, les fenêtres des arbres, les marches.
func _plates() -> void:
	for i in GLYPHS.size(): _write(GLYPHS.keys()[i], (LETTERS + Vector2(i % 32 * 4, i / 32 * 6)) * 3, Color.WHITE)
	for i in PANELS.size():
		var o := panel_at(i); var dead: bool = i == PANELS.size() - 1; var ink := Color("#9a9aa2") if dead else Color("#4a4e78")
		_box(o, 0, 0, PANEL.x, PANEL.y, Color("#8d8d95") if dead else Color("#2b3560")); _box(o, 1, 8, PANEL.x - 2, PANEL.y - 9, Color("#d4d4d8") if dead else Color("#f0ead8"))
		_box(o, 1, 1, PANEL.x - 2, 7, Color("#b4b4bc") if dead else [Color("#3f6fc4"), Color("#2f8f86"), Color("#7a55b8"), Color("#4a7f3c")][i % 4]); _write(PANELS[i], o + Vector2(2, 2) * 3, Color.WHITE)
		if not dead: _box(o, PANEL.x - 5, 3, 3, 3, Color("#f0ead8"))
		match i:
			1: _box(o, 3, 10, 28, 10, Color("#8fc8f0")); _box(o, 3, 16, 28, 4, Color("#4a9a50")); _box(o, 8, 13, 9, 4, Color("#4a9a50")); _box(o, 24, 11, 3, 3, Color("#ffe070"))
			4: for y in 5: for x in 14: _box(o, 3 + x * 2, 10 + y * 2, 2, 2, Color("#5a5048") if (x + y) % 2 else Color("#e8d8b0"))
			5: for x in 9: var h: int = [3, 6, 9, 5, 8, 10, 6, 4, 7][x]; _box(o, 3 + x * 3, 20 - h, 2, h, Color("#7a55b8"))
			9: _box(o, 15, 11, 4, 1, ink); _box(o, 16, 12, 2, 5, ink); _box(o, 15, 17, 4, 1, ink)
			_: for y in 4: _box(o, 3, 10 + y * 3, [26, 19, 24, 12, 22][(y + i) % 5], 1, ink)
	for i in STAIRS.size():
		var o := bar_at(i); _box(o, 0, 0, BAR.x, BAR.y, Color("#2f57a8")); _box(o, 0, 0, BAR.x, 1, Color("#7fa8ec")); _box(o, 0, BAR.y - 1, BAR.x, 1, Color("#182c60")); _write(STAIRS[i], o + Vector2(2, 1) * 3, Color.WHITE)
		if STAIRS[i].length() < 8: for k in 3: _box(o, BAR.x - 12 + k * 4, 2, 3, 3, [Color("#e8dcc0"), Color("#e8dcc0"), Color("#ff9a5a")][k])
	var t := bar_at(STAIRS.size()); _box(t, 0, 0, BAR.x, BAR.y, Color("#d8ccb0")); _box(t, 0, BAR.y - 2, BAR.x, 2, Color("#fff6dc")); _box(t, 0, 0, BAR.x, 1, Color("#8a7c68"))
	for i in 40: _box(t, _r.randi_range(1, BAR.x - 2), _r.randi_range(1, BAR.y - 3), 1, 1, Color("#c4b698"))

	for c in 4:
		var q: Array = TINTS[c]
		for odd in 2: for w in WIDTHS.size():      # les étages d'un sapin : des barres de titre
			var o := tier_at(c, w, odd); var n: int = WIDTHS[w]; _box(o, 0, 0, n, 8, q[1].lerp(q[2], .30)); _box(o, 0, 0, n, 1, q[3]); _box(o, 0, 7, n, 1, q[0]); _box(o, 0, 0, 1, 8, q[2])
			var room := (n - (16 if n > 24 else 2)) / 4; var fit := NAMES.filter(func(t: String) -> bool: return t.length() <= room)
			if fit: _write(fit[(c * 3 + odd * 2 + w) % fit.size()], o + Vector2(3, 2) * 3, q[3])
			if n > 24: for k in 3: _box(o, n - 13 + k * 4, 2, 3, 3, q[3] if k < 2 else Color("#ff9a5a"))
		var b := body_at(c); _box(b, 0, 0, BODY.x, BODY.y, q[2]); _box(b, 1, 1, BODY.x - 2, BODY.y - 2, q[0].lerp(q[1], .22))
		for y in 8: _box(b, 4 + (y * 5) % 3 * 3, 4 + y * 4, _r.randi_range(12, 34), 1, q[1])
		for i in 7:                          # ses feuilles : de petites fenêtres. La dernière est allumée
			var o := leaf_at(c, i); var on := i == 6; var ink: Color = q[1] if on else q[2]; _box(o, 0, 0, LEAF.x, LEAF.y, q[0]); _box(o, 1, 1, LEAF.x - 2, 3, q[2] if i % 2 else q[1].lightened(.15)); _box(o, 1, 4, LEAF.x - 2, LEAF.y - 5, Color("#fff4d0") if on else q[0].lerp(q[1], [.35, .6, .85, .5, .7, .25][i]))
			_box(o, LEAF.x - 4, 2, 2, 1, q[3]); _box(o, 0, 0, LEAF.x, 1, q[2])
			match i:
				1: _write("{}", o + Vector2(3, 6) * 3, q[3]); _write(";", o + Vector2(13, 6) * 3, q[3])
				3: for x in 7: var h: int = [2, 4, 6, 3, 5, 7, 4][x]; _box(o, 3 + x * 2, 12 - h, 1, h, q[2])
				4: _write("OK", o + Vector2(6, 6) * 3, q[3])
				_: for y in 3: _box(o, 3, 6 + y * 2, [13, 8, 11, 6, 12][(y * 2 + i) % 5], 1, ink)
	_box(EDGE, 0, 0, 140, 13, Color("#2f57a8")); _box(EDGE, 0, 0, 140, 1, Color("#a4c4ff")); _box(EDGE, 0, 1, 140, 1, Color("#5a88dc")); _box(EDGE, 0, 12, 140, 1, Color("#142450"))
	_write("FOREST.EXE", EDGE + Vector2(4, 2) * 3, Color.WHITE, 2)
	for k in 3: _box(EDGE, 104 + k * 10, 3, 8, 7, Color("#e8dcc0") if k < 2 else Color("#ff9a5a")); _box(EDGE, 106 + k * 10, [8, 5, 6][k], 4, 1, Color("#2a2030"))
	_box(SHUT, 0, 0, 34, 14, Color("#5a2020")); _box(SHUT, 1, 1, 32, 12, Color("#c8a23c")); _write("NOT YET", SHUT + Vector2(3, 4) * 3, Color("#2a1a10"))
	_box(LOADING, 0, 0, 34, 14, Color("#1f6a3c")); _box(LOADING, 1, 1, 32, 7, Color("#2f8a3c")); _write("LOADING", LOADING + Vector2(3, 2) * 3, Color.WHITE); _box(LOADING, 1, 8, 32, 5, Color("#f0ead8")); _box(LOADING, 2, 9, 30, 3, Color("#24343c"))

## Un arbre à threads : des fils jaillissent du tronc, une bobine, et retombent en tournant. Leur bout luit.
func _tree(c: Vector2, r: float, tint: int) -> void:
	var t: Array = CROWNS[tint]
	var curl := (1.0 if _r.randf() < .5 else -1.0) * _r.randf_range(.55, 1.15)
	draw_circle(c, r * .95, (t[0] as Color) * .62)
	var n := int(r * 2.1)
	for i in n:
		var a := i * TAU * .618034 + _r.randf_range(-.05, .05)
		var far := r * (_r.randf_range(.80, 1.03) if i > n * .35 else _r.randf_range(.45, .85))
		var tone := _r.randf()
		var tip := _r.randf()
		var line := PackedVector2Array()
		var tints := PackedColorArray()
		for k in range(1, 8):
			var u := k / 7.0
			line.append(c + Vector2.from_angle(a + curl * pow(u, 1.4)) * far * u)
			tints.append((t[0] as Color).lerp(t[1] if tone < .6 else t[2], u) * (.80 + .35 * u * tone))
		draw_polyline_colors(line, tints, -1)
		if tip < .55: _box(line[-1].snapped(Vector2(3, 3)), 0, 0, 1, 1, t[3] if tip < .30 else t[2])
	draw_circle(c, r * .21, Color("#0f1216")); draw_circle(c, r * .17, t[1]); draw_circle(c, r * .10, Color("#0f1216")); draw_circle(c, r * .05, Color("#d9ad55"))
