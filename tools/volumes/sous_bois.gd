extends "res://board.gd"
## Le sol de la clairière. La forêt a poussé sur un vieux programme : la mousse est du code mis en commentaire, vert comme dans un éditeur,
## le sentier est pavé de boutons usés, et les fils des arbres courent dans la terre. Même principe que board.gd, deux passages (les couleurs,
## puis ce qui vit). À droite de la carte : les couronnes, puis l'alphabet, les fenêtres et les marches que sol.gdshader va lire.

const Carte := preload("carte.gd")
const SHEET := Vector2(4200, 1698)         # la carte, les couronnes, puis l'alphabet (LETTERS)
const LETTERS := Vector2(1252, 4)          # en points. Même place dans sol.gdshader
## Des lettres de 3 × 5 points : une rangée par chiffre. Les seize premières servent aux octets des falaises.
const GLYPHS := {"0": "75557", "1": "26227", "2": "61247", "3": "61216", "4": "55711", "5": "74616", "6": "34757", "7": "71222", "8": "75757", "9": "75716", "A": "25755", "B": "65656", "C": "34443", "D": "65556", "E": "74647", "F": "74644",
	"G": "34553", "H": "55755", "I": "72227", "J": "11152", "K": "55655", "L": "44447", "M": "57755", "N": "65555", "O": "25552", "P": "65644", "Q": "25563", "R": "65655", "S": "34216", "T": "72222", "U": "55557", "V": "55552", "W": "55775", "X": "55255", "Y": "55222", "Z": "71247",
	"{": "32623", "}": "62326", "(": "12221", ")": "42224", ";": "02024", "=": "07070", "<": "12421", ">": "42124", "/": "11244", "*": "52725", "+": "02720", "-": "00700", ".": "00002", ":": "02020", "_": "00007", "!": "22202", "?": "61202", "\\": "44211", ",": "00024", "'": "22000"}
## Ce que disent les commentaires. Personne ne les a relus depuis longtemps.
const NOTES := ["/* THREAD FOREST. DO NOT DELETE. */", "// TODO: WATER THE TREES", "// NOBODY CALLS THIS ANYMORE", "// IT STILL GROWS", "// WHY DOES THIS WORK?", "// DO NOT TOUCH", "// OLD CODE. KEEP. JUST IN CASE.", "// IF (RAIN) GROW();", "// WHILE (TRUE) { WAIT(); }", "// NOT FIXED", "// FIXED? NO.",
	"// FOR (;;) LEAF = LEAF + 1;", "// RETURN; TO WHERE?", "/* SHADE IS A SIDE EFFECT */", "// LAST EDIT: 1994", "// WHO WROTE THIS?", "// I DID. SORRY.", "// ONE THREAD = ONE TREE", "// DEAD THREADS: SEE REAPER", "// PLEASE KNOCK"]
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
static func tier_at(tint: int, w: int, odd: int) -> Vector2: return Vector2(1252 + [0, 53, 98, 0, 29, 50][w], 160 + tint * 36 + odd * 18 + (9 if w > 2 else 0)) * 3
static func body_at(tint: int) -> Vector2: return Vector2(1252 + (tint % 2) * 54, 306 + tint / 2 * 38) * 3
static func leaf_at(tint: int, i: int) -> Vector2: return Vector2(1252 + i * 21, 384 + tint * 15) * 3
const LOADING := Vector2(1252, 460) * 3    # 34 × 14 points
const EDGE := Vector2(1252, 446) * 3       # la barre de titre des falaises, 140 × 13. Même place dans sol.gdshader

static func panel_at(i: int) -> Vector2: return Vector2(1252 + (i % 4) * 36, 20 + (i / 4) * 24) * 3
static func bar_at(i: int) -> Vector2: return Vector2(1252, 100 + i * 9) * 3
const MOSS := [Color("#3c7a54"), Color("#4a8c58"), Color("#5fa05a"), Color("#326a52")]
const EARTH := [Color("#b08a58"), Color("#c49c66"), Color("#96734c")]

static func crown_at(i: int) -> Vector2: return Vector2(2400 + 100 + (i % 6) * 190, 100 + (i / 6) * 190)

func _draw() -> void:
	_units(); _r.seed = 31
	if not is_map: _moss()
	_threads()
	if not is_map: _litter()
	var all := Carte.TREES.map(func(t: Array) -> Array: return [t[4], t[6]]) + Carte.BUSHES.map(func(b: Array) -> Array: return [b[1] * 1.7, b[2]])
	for i in all.size():
		var s := i * 100                     # la même graine aux deux passages, choisie pour sa couleur
		while true:
			_r.seed = s
			if _r.randi_range(0, 3) == all[i][1]: break
			s += 1
		_r.seed = s; _tree(crown_at(i), minf(all[i][0], 88))
		if not is_map: for k in 9: var p := Vector2.from_angle(k * 2.4) * minf(all[i][0], 88) * _r.randf_range(.3, .85); _write(GLYPHS.keys()[_r.randi_range(16, 49)], crown_at(i) + p, CROWNS[all[i][1]][3])
	_plates()

# ---------- écrire ----------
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
	draw_rect(Rect2(3750, 0, 450, SHEET.y), Color.BLACK)
	if is_map: return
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
	_box(LOADING, 0, 0, 34, 14, Color("#1f6a3c")); _box(LOADING, 1, 1, 32, 7, Color("#2f8a3c")); _write("LOADING", LOADING + Vector2(3, 2) * 3, Color.WHITE); _box(LOADING, 1, 8, 32, 5, Color("#f0ead8")); _box(LOADING, 2, 9, 30, 3, Color("#24343c"))

## Le papier peint « FOREST.BMP » : quatre motifs de 8 × 8 points, répétés par plaques.
const PAPER := [["00100000", "01110000", "00100010", "00000111", "00000010", "01000000", "11100000", "01000000"], ["10000001", "01000010", "00100100", "00011000", "00011000", "00000000", "00000000", "00000000"], ["00000000", "00110000", "01111000", "00110110", "00001111", "00000110", "00000000", "00000000"], ["10001000", "00000000", "00100010", "00000000", "10001000", "00000000", "00100010", "00000000"]]
func _moss() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), MOSS[0])
	var field := FastNoiseLite.new(); field.seed = 4; field.frequency = .0042
	for j in range(12, 60): for i in range(12, 88):
		var o := Vector2(i, j) * 24; var v := field.get_noise_2dv(o + Vector2(_r.randf(), _r.randf()) * 14); var k := 0 if v < -.18 else 3 if v < .02 else 1 if v < .22 else 2
		draw_rect(Rect2(o, Vector2(24, 24)), [MOSS[0], MOSS[3], MOSS[0].lerp(MOSS[1], .5), MOSS[0].lerp(MOSS[3], .5)][k]); var ink: Color = [MOSS[1], MOSS[1], MOSS[2], MOSS[1]][k]
		for y in 8: for x in 8: if PAPER[k][y][x] == "1": draw_rect(Rect2(o + Vector2(x, y) * 3, Vector2(3, 3)), ink)
	for j in range(14, 48):                  # les commentaires, ligne après ligne, mangés par la mousse
		var x := 330.0 + _r.randi_range(0, 5) * 24
		while x < 2050:
			var t: String = NOTES[_r.randi() % NOTES.size()]; var c := Color("#b8f09a") if _r.randf() < .4 else Color("#8fd884")
			_write(t, Vector2(x, j * 27 + 6), c, 1, .04); x += t.length() * 12 + 12 * _r.randi_range(34, 90)
	for j in range(0, 40): for i in range(-1, 46):      # le sentier : des boutons usés, en quinconce
		var o := Vector2(330 + i * 39 + (j % 2) * 18, 420 + j * 27); var d := Carte.on_path(o + Vector2(18, 12) - Carte.HERE)
		if d > 36 or (d > 24 and _r.randf() < .45): continue
		var c: Color = EARTH[_r.randi_range(0, 2)].lightened(.12); var down := _r.randf() < .25      # certains restent enfoncés
		_box(o, 0, 0, 12, 8, Color("#4a3a30")); _box(o, 0, 0, 11, 7, c.darkened(.35) if down else c.lightened(.45)); _box(o, 1, 1, 11, 7, c.lightened(.25) if down else c.darkened(.4)); _box(o, 1, 1, 10, 6, c)
		if _r.randf() < .30: _write([">", "OK", "UP", "<", "+", "GO", "..", "?"][_r.randi() % 8], o + Vector2(3, 1) * 3, c.darkened(.55))

## Les racines : de chaque tronc partent des fils de couleur. Certains vont jusqu'à l'arbre voisin, et un signal y court.
func _threads() -> void:
	for i in Carte.TREES.size():
		var t: Array = Carte.TREES[i]; var c: Vector2 = t[0] + Carte.HERE; var near: Array = []
		for j in Carte.TREES.size(): if j != i and (Carte.TREES[j][0] as Vector2).distance_to(t[0]) < 330: near.append(Carte.TREES[j][0] + Carte.HERE)
		for k in 9:
			var a := k * TAU / 9 + _r.randf_range(-.25, .25); var far: float = _r.randf_range(1.9, 3.6) * t[1]; var bend := _r.randf_range(-.9, .9)
			var to := c + Vector2.from_angle(a) * far; var linked := k < near.size() and k < 3
			if linked: to = near[k]
			var side := c.direction_to(to).orthogonal() * bend * far * (.5 if linked else .35); var line := PackedVector2Array()
			for s in 15: var u := s / 14.0; line.append(c.lerp(to, u) + side * sin(u * PI) + Vector2(_r.randf_range(-2, 2), _r.randf_range(-2, 2)))
			var n := 4 if linked else 5
			for q in n:
				var o := _beside(line, (q - (n - 1) / 2.0) * 3.4); var tint: Color = WIRES[(i + k + q) % WIRES.size()].lerp(Color("#7a5636"), .45); var lively := _r.randf() < .45
				if is_map:
					if not linked or not lively: continue
					var at := .03; var cols := PackedColorArray()
					for s in o.size(): at += o[s].distance_to(o[s - 1]) / 2400 if s else 0.0; cols.append(Color(at, .22, 0))
					draw_polyline_colors(o, cols, -1)
				else:
					var keep := o if linked else o.slice(0, 15 - q * 2)      # les bouts s'effilochent
					draw_polyline(keep, tint * (1.15 - .13 * absf(q - 1.5)), -1)

func _litter() -> void:
	for i in 900:
		var p := Vector2(_r.randf() * Carte.SIZE.x, _r.randf() * Carte.SIZE.y); var d := Carte.on_path(p - Carte.HERE); var what := _r.randf()
		if d < 40: if what < .3: _dot(p, 2, 1, Color("#d8c49a")); continue
		if what < .5: _dot(p, 2, 1, [Color("#d8904a"), Color("#c0643c"), Color("#e0b860")][i % 3])      # des feuilles : des bouts de fil tombés
		elif what < .60:                     # des fleurs : des cases à cocher, des croix pour fermer
			var c: Color = [Color("#f0e8ff"), Color("#ffb8d8"), Color("#ffe48a")][i % 3]; p = (p / 3).floor() * 3
			_box(p, 0, 0, 5, 5, c); _box(p, 1, 1, 3, 3, Color("#24443c"))
			for q: Vector2 in [Vector2(1, 1), Vector2(3, 1), Vector2(2, 2), Vector2(1, 3), Vector2(3, 3)] if i % 2 else [Vector2(1, 2), Vector2(2, 3), Vector2(3, 1)]: _box(p, q.x, q.y, 1, 1, c)
	for d: int in Carte.DEAD: for i in 26:      # autour d'un thread mort, ce qu'on lui a déjà coupé
		var p: Vector2 = Carte.TREES[d][0] + Carte.HERE + Vector2(_r.randfn(0, 42), _r.randfn(12, 26)); draw_line(p, p + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(9, 30), Color("#9c9cac").darkened(_r.randf() * .4), 3)
	for l in world.lamps: draw_rect(Rect2(l.at - Vector2(21, 18), Vector2(42, 36)), Color("#262c34")); draw_rect(Rect2(l.at - Vector2(18, 15), Vector2(36, 27)), Color("#5c6670"))
