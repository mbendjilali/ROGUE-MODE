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

func _moss() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), MOSS[0])
	for i in 2600:                           # des plaques, faites de touffes
		var p := Vector2(_r.randf() * Carte.SIZE.x, _r.randf() * Carte.SIZE.y); var c: Color = MOSS[_r.randi_range(0, 3)]
		for k in 9: _dot(p + Vector2(_r.randfn(0, 26), _r.randfn(0, 15)), _r.randi_range(1, 4), _r.randi_range(1, 2), c)
	for j in range(14, 48):                  # les commentaires, ligne après ligne, mangés par la mousse
		var x := 330.0 + _r.randi_range(0, 5) * 24
		while x < 2050:
			var t: String = NOTES[_r.randi() % NOTES.size()]; var c := Color("#8fd884") if _r.randf() < .3 else Color("#6fb870")
			_write(t, Vector2(x, j * 27 + 6), c, 1, .04); x += t.length() * 12 + 12 * _r.randi_range(5, 22)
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
