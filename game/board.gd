extends Node2D
## Le sol de Thread Forest, peint une seule fois. Un point vaut 3 unités. La forêt a poussé sur un vieux programme : la mousse est du code mis en
## commentaire, vert comme dans un éditeur, les sentiers sont pavés de boutons usés, et les fils des arbres courent dans la terre.
## Deux passages identiques : les couleurs, puis (is_map) ce qui vit : avancement des signaux, nature, lueur (voir relief.gdshader).

@export var is_map := false
const FONT := preload("res://fonts/Jersey10.woff2")
const Leaves := preload("res://leaves.gd")
const PT := 3.0
const WIRES := [Color("#c8743a"), Color("#e0a05a"), Color("#4f8f86"), Color("#7c5a94"), Color("#b8493c"), Color("#c9b46a"), Color("#5a7f9c"), Color("#8d8577")]
const SILK := Color("#d6ffc8")
const GOLD := Color("#d9ad55")
const MOSS := [Color("#3c7a54"), Color("#4a8c58"), Color("#5fa05a"), Color("#326a52")]
const EARTH := [Color("#b08a58"), Color("#c49c66"), Color("#96734c")]
const TRAIL := 36.0                       # demi-largeur d'un sentier
## Ce que disent les commentaires. Personne ne les a relus depuis longtemps.
const NOTES := ["/* THREAD FOREST. DO NOT DELETE. */", "// TODO: WATER THE TREES", "// NOBODY CALLS THIS ANYMORE", "// IT STILL GROWS", "// WHY DOES THIS WORK?", "// DO NOT TOUCH", "// OLD CODE. KEEP. JUST IN CASE.", "// IF (RAIN) GROW();", "// WHILE (TRUE) { WAIT(); }", "// NOT FIXED", "// FIXED? NO.",
	"// FOR (;;) LEAF = LEAF + 1;", "// RETURN; TO WHERE?", "/* SHADE IS A SIDE EFFECT */", "// LAST EDIT: 1994", "// WHO WROTE THIS?", "// I DID. SORRY.", "// ONE THREAD = ONE TREE", "// DEAD THREADS: SEE REAPER", "// PLEASE KNOCK"]

var world: World
var _r := RandomNumberGenerator.new()
static var _moss: ImageTexture             # la mousse et les sentiers : point par point, donc calculés à part, et gardés

func lay(w: World) -> void: world = w; queue_redraw()

func _draw() -> void:
	if world == null: return
	draw_set_transform(Vector2.ZERO)
	if not is_map:
		if _moss == null: _moss = ImageTexture.create_from_image(_grow())
		draw_texture(_moss, Vector2.ZERO)
		for s: Array in Texts.SIGNS: draw_string(FONT, (Vector2(s[1], s[2]) / PT).round(), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s[3], Color(SILK, .62))
	_r.seed = 1997; draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / PT)
	_threads(); _fireflies()
	for p in world.saves: _pad(p)
	for w: Dictionary in world.harness: _harness(w.p, w.r)
	for l in world.lamps: _socket(l.at)
	for b in world.props:                    # sous chaque pied, son ombre, et sa couleur : la carte (TAB) la montre
		var c := Vector2(b.x + b.w / 2, b.y + b.h / 2); var tone: Color = Leaves.CROWNS[tint_of(c)][1]
		if is_map: draw_circle(c, b.w / 2 + 6, Color.BLACK); continue
		draw_circle(c, b.w / 2 + 12, Color(.02, .05, .07, .38)); draw_circle(c, b.w / 2, tone.darkened(.3)); draw_circle(c, b.w * .36, tone)

static func tint_of(c: Vector2) -> int: return absi(hash(c)) % 4

func _snap(p: Vector2) -> Vector2: return (p / PT).floor() * PT
func _dot(p: Vector2, w: float, h: float, c: Color) -> void: draw_rect(Rect2(_snap(p), Vector2(w, h) * PT), c)

# ---------- la mousse et les sentiers ----------
## Le papier peint « FOREST.BMP » : quatre motifs de 8 × 8 points, répétés par plaques.
const PAPER := [["00100000", "01110000", "00100010", "00000111", "00000010", "01000000", "11100000", "01000000"], ["10000001", "01000010", "00100100", "00011000", "00011000", "00000000", "00000000", "00000000"], ["00000000", "00110000", "01111000", "00110110", "00001111", "00000110", "00000000", "00000000"], ["10001000", "00000000", "00100010", "00000000", "10001000", "00000000", "00100010", "00000000"]]
const TILE := 8                            # points
var _far := PackedFloat32Array()           # distance au sentier le plus proche, par tuile

func _grow() -> Image:
	var r := RandomNumberGenerator.new(); r.seed = 31; var n := Vector2i(world.size / PT); var o := Image.create(n.x, n.y, false, Image.FORMAT_RGBA8); var wide := n.x / TILE; var high := ceili(n.y / float(TILE))
	_far.resize(wide * high); _far.fill(1e4)
	for t: PackedVector2Array in world.trails: for i in t.size() - 1: for q in ceili(t[i].distance_to(t[i + 1]) / 12) + 1:
		var p := t[i].move_toward(t[i + 1], q * 12.0); var c := Vector2i(p / PT / TILE)
		for y in range(maxi(0, c.y - 3), mini(high, c.y + 4)): for x in range(maxi(0, c.x - 3), mini(wide, c.x + 4)): _far[y * wide + x] = minf(_far[y * wide + x], p.distance_to((Vector2(x, y) + Vector2(.5, .5)) * TILE * PT))
	var tiles: Array[Image] = []
	for k in 4:
		var m := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8); m.fill([MOSS[0], MOSS[3], MOSS[0].lerp(MOSS[1], .5), MOSS[0].lerp(MOSS[3], .5)][k]); tiles.append(m)
		for y in 8: for x in 8: if PAPER[k][y][x] == "1": m.set_pixel(x, y, [MOSS[1], MOSS[1], MOSS[2], MOSS[1]][k])
	var field := FastNoiseLite.new(); field.seed = 4; field.frequency = .0042; var all := Rect2i(0, 0, TILE, TILE)
	for j in high: for i in wide:
		var v := field.get_noise_2dv(Vector2(i, j) * TILE * PT + Vector2(r.randf(), r.randf()) * 14)
		o.blit_rect(tiles[0 if v < -.18 else 3 if v < .02 else 1 if v < .22 else 2], all, Vector2i(i, j) * TILE)
	for j in n.y / 9:                        # les commentaires, ligne après ligne, mangés par la mousse
		var x := r.randi_range(0, 60)
		while x < n.x:
			var t: String = NOTES[r.randi() % NOTES.size()]; _print(o, t, Vector2i(x, j * 9 + 2), Color("#b8f09a") if r.randf() < .4 else Color("#8fd884"), r, .04); x += t.length() * 4 + 4 * r.randi_range(34, 90)
	for i in 6500:                           # des feuilles : des bouts de fil tombés ; des fleurs : des cases à cocher, des croix pour fermer
		var p := Vector2i(r.randi_range(0, n.x - 6), r.randi_range(0, n.y - 6)); var what := r.randf()
		if what < .84: o.fill_rect(Rect2i(p, Vector2i(2, 1)), [Color("#d8904a"), Color("#c0643c"), Color("#e0b860")][i % 3]); continue
		var c: Color = [Color("#f0e8ff"), Color("#ffb8d8"), Color("#ffe48a")][i % 3]; o.fill_rect(Rect2i(p, Vector2i(5, 5)), c); o.fill_rect(Rect2i(p + Vector2i.ONE, Vector2i(3, 3)), Color("#24443c"))
		for q: Vector2i in [Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 2), Vector2i(1, 3), Vector2i(3, 3)] if i % 2 else [Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 1)]: o.set_pixelv(p + q, c)
	for j in n.y / 9: for i in n.x / 13:     # le sentier : des boutons usés, en quinconce
		var p := Vector2i(i * 13 + (j % 2) * 6, j * 9); var d := _far[mini((p.y + 4) / TILE, high - 1) * wide + mini((p.x + 6) / TILE, wide - 1)]
		if d > TRAIL + 6 or (d > TRAIL - 8 and r.randf() < .45): continue
		var c: Color = EARTH[r.randi_range(0, 2)].lightened(.12); var down := r.randf() < .25      # certains restent enfoncés
		for q: Array in [[0, 0, 12, 8, Color("#4a3a30")], [0, 0, 11, 7, c.darkened(.35) if down else c.lightened(.45)], [1, 1, 11, 7, c.lightened(.25) if down else c.darkened(.4)], [1, 1, 10, 6, c]]: o.fill_rect(Rect2i(p.x + q[0], p.y + q[1], q[2], q[3]), q[4])
		if r.randf() < .30: _print(o, [">", "OK", "UP", "<", "+", "GO", "..", "?"][r.randi() % 8], p + Vector2i(3, 1), c.darkened(.55), r)
	return o

func _print(o: Image, text: String, p: Vector2i, c: Color, r: RandomNumberGenerator, holes := 0.0) -> void:
	for i in text.length():
		if not Leaves.GLYPHS.has(text[i]) or r.randf() < holes: continue
		for y in 5:
			var row := int(Leaves.GLYPHS[text[i]][y]); if p.y + y >= o.get_height(): return
			for x in 3: if row >> (2 - x) & 1 and p.x + i * 4 + x < o.get_width(): o.set_pixel(p.x + i * 4 + x, p.y + y, c)

# ---------- les racines ----------
## De chaque tronc partent des fils de couleur. Certains vont jusqu'à l'arbre voisin, et un signal y court.
func _threads() -> void:
	var trees := world.props.filter(func(b: Logic.Win) -> bool: return b.kind == "tree").map(func(b: Logic.Win) -> Vector3: return Vector3(b.x + b.w / 2, b.y + b.h / 2, b.w / 2))
	for i in trees.size():
		var c := Vector2(trees[i].x, trees[i].y); var near := trees.filter(func(t: Vector3) -> bool: return t != trees[i] and Vector2(t.x, t.y).distance_to(c) < 560)
		for k in 9:
			var a := k * TAU / 9 + _r.randf_range(-.25, .25); var far: float = _r.randf_range(1.5, 2.5) * trees[i].z; var bend := _r.randf_range(-.9, .9)
			var to := c + Vector2.from_angle(a) * far; var linked := k < near.size() and k < 3
			if linked: to = Vector2(near[k].x, near[k].y); far = c.distance_to(to)
			var side := c.direction_to(to).orthogonal() * bend * far * (.18 if linked else .35); var line := PackedVector2Array()
			for s in 15: var u := s / 14.0; line.append(c.lerp(to, u) + side * sin(u * PI) + Vector2(_r.randf_range(-2, 2), _r.randf_range(-2, 2)))
			var n := 4 if linked else 5
			for q in n:
				var o := _beside(line, (q - (n - 1) / 2.0) * 3.4); var tint: Color = WIRES[(i + k + q) % WIRES.size()].lerp(Color("#7a5636"), .45); var lively := _r.randf() < .45
				if is_map:
					if linked and lively: _signal(o, .22)
				else:                          # les bouts s'effilochent
					draw_polyline(o if linked else o.slice(0, 15 - q * 2), tint * (1.15 - .13 * absf(q - 1.5)), -1)

func _signal(o: PackedVector2Array, kind: float) -> void:
	var at := .03; var c := PackedColorArray()
	for i in o.size(): at += o[i].distance_to(o[i - 1]) / 2400 if i else 0.0; c.append(Color(minf(at, 1), kind, 0))
	draw_polyline_colors(o, c, -1)

## Des voyants oubliés dans la mousse. Ils respirent.
func _fireflies() -> void:
	for i in 260:
		var p := Vector2(_r.randf() * world.size.x, _r.randf() * world.size.y)
		if is_map: _dot(p, 2, 2, Color(0, 0, 1))
		else: _dot(p - Vector2(3, 3), 4, 4, Color("#13201f")); _dot(p, 2, 2, [Color("#7dffd8"), Color("#ffb45e"), Color("#c79bff")][i % 3])

static func _beside(line: PackedVector2Array, off: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in line.size():
		var a := (line[i] - line[i - 1]).normalized() if i else (line[1] - line[0]).normalized()
		var b := (line[i + 1] - line[i]).normalized() if i < line.size() - 1 else a
		var n := (a.orthogonal() + b.orthogonal())
		o.append(line[i] + n / maxf(.5, n.length_squared() / 2) * off)
	return o

# ---------- ce qui est posé ----------
func _socket(p: Vector2) -> void:
	if is_map: draw_rect(Rect2(p - Vector2(42, 42), Vector2(84, 84)), Color.BLACK); return
	draw_rect(Rect2(p - Vector2(39, 39), Vector2(78, 78)), Color("#171b22"))
	draw_rect(Rect2(p - Vector2(33, 33), Vector2(66, 66)), Color("#3d434c"))
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: _dot(p + c * 27, 2, 2, Color("#a9adb0"))

func _pad(p: Vector2) -> void:
	if is_map: draw_circle(p, 48, Color.BLACK); return
	draw_circle(p, 45, Color("#13242c")); draw_circle(p, 39, GOLD * .85); draw_circle(p, 33, Color("#16303a"))

## Un faisceau de câbles : une dizaine de fils côte à côte, tenus par des colliers.
func _harness(line: PackedVector2Array, r: float) -> void:
	var dark := Color.BLACK if is_map else Color("#0d1114")
	for q in line: draw_circle(q, r + 6, dark)
	draw_polyline(line, dark, (r + 6) * 2)
	var n := int(r * 2 / PT)
	var first := _r.randi_range(0, 7)
	var live := _r.randi_range(2, n - 3)
	for k in n + 1:
		var u := k / float(n) * 2 - 1
		var o := _beside(line, u * r)
		if is_map:
			if k != live: continue
			var at := .03
			var c := PackedColorArray()
			for i in o.size():
				if i: at += o[i].distance_to(o[i - 1]) / 2400
				c.append(Color(minf(at, 1), .36, 0))
			draw_polyline_colors(o, c, -1)
			continue
		var tint: Color = WIRES[(first + k / 2) % WIRES.size()]
		draw_polyline(o, tint * (1.12 - .62 * u * u) * (1.0 if k % 2 else .80), -1)
	if is_map: return
	for i in line.size() - 1:                # colliers
		var d := line[i].direction_to(line[i + 1])
		var far := line[i].distance_to(line[i + 1])
		var at := 70.0
		while at < far - 30:
			var p := line[i] + d * at
			draw_line(p - d.orthogonal() * (r + 4), p + d.orthogonal() * (r + 4), Color("#12161a"), 9)
			draw_line(p - d.orthogonal() * r * .6 + d * 3, p - d.orthogonal() * r * .1 + d * 3, Color("#6b7580"), -1)
			at += 150
