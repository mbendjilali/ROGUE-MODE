extends DepthPlace
## Le fond de la machine : le démarrage. Il ne reste des choses que les mots qui les décrivent, debout sur une page grise et éclairée.
## ROGUE la relit ligne par ligne ; ce qu'il a relu se couche et devient noir, donc sûr. MODE 4 avance dans son dos.
## La page défile comme celle d'un terminal : une ligne relue, tout monte d'un cran, et le film ne finit jamais.
## Ses sbires patrouillent, dans le noir comme dans la lumière : les HANDLERS. Une fenêtre vide pour visage, six mains de curseur pour marcher.
## Ils cherchent un nom. Leur visage éclaire un peu le sol : c'est la seule chose à craindre dans le noir.

const LINE := 72.0                         # d'une ligne à la suivante
const CELL := 36.0                         # une lettre et son blanc
const CUBE := 6.0                          # un cube de lettre, deux points de large
const RISE := 4.6                          # et sa hauteur : vu d'en haut, il paraît carré
const LAMP := 420.0                        # hauteur de l'œil de ROGUE : plus il est haut, plus les ombres sont courtes
const EDGE := 396.0                        # le haut de la ligne qu'il relit
const LEFT := 60.0                         # il lit de là…
const WIDE := 1830.0                       # …jusqu'ici
const READ := 12.0                         # secondes par ligne
const BACK := 1.1                          # et pour revenir au début de la suivante

## Des lettres de 5 × 7 cubes, une colonne par nombre, le bit 0 en haut.
const FONT := {"0": [62, 81, 73, 69, 62], "1": [0, 66, 127, 64, 0], "2": [66, 97, 81, 73, 70], "3": [33, 65, 69, 75, 49], "4": [24, 20, 18, 127, 16], "5": [39, 69, 69, 69, 57], "6": [60, 74, 73, 73, 48], "7": [1, 113, 9, 5, 3], "8": [54, 73, 73, 73, 54], "9": [6, 73, 73, 41, 30],
	"A": [126, 17, 17, 17, 126], "B": [127, 73, 73, 73, 54], "C": [62, 65, 65, 65, 34], "D": [127, 65, 65, 65, 62], "E": [127, 73, 73, 73, 65], "F": [127, 9, 9, 9, 1], "G": [62, 65, 73, 73, 122], "H": [127, 8, 8, 8, 127], "I": [0, 65, 127, 65, 0], "J": [32, 64, 65, 63, 1], "K": [127, 8, 20, 34, 65], "L": [127, 64, 64, 64, 64], "M": [127, 2, 12, 2, 127],
	"N": [127, 4, 8, 16, 127], "O": [62, 65, 65, 65, 62], "P": [127, 9, 9, 9, 6], "Q": [62, 65, 81, 33, 94], "R": [127, 9, 25, 41, 70], "S": [70, 73, 73, 73, 49], "T": [1, 1, 127, 1, 1], "U": [63, 64, 64, 64, 63], "V": [31, 32, 64, 32, 31], "W": [63, 64, 56, 64, 63], "X": [99, 20, 8, 20, 99], "Y": [7, 8, 112, 8, 7], "Z": [97, 81, 73, 69, 67],
	".": [0, 96, 96, 0, 0], ",": [0, 80, 48, 0, 0], ":": [0, 54, 54, 0, 0], "-": [8, 8, 8, 8, 8], "/": [32, 16, 8, 4, 2], "\"": [0, 7, 0, 7, 0], "=": [20, 20, 20, 20, 20], "?": [2, 1, 81, 9, 6], "!": [0, 0, 95, 0, 0], "[": [0, 127, 65, 65, 0], "]": [0, 65, 65, 127, 0], ">": [0, 65, 34, 20, 8], "%": [35, 19, 8, 100, 98], "+": [8, 8, 62, 8, 8], "*": [20, 8, 62, 8, 20]}
const TINT: Array[Color] = [Color.BLACK, Color("#55555f"), Color("#4a4550"), Color("#ece4d2"), Color("#e2673a"), Color("#a49ca6"), Color("#ecebf4")]      # 1 lettre, 2 barre de titre, 3 son titre, 4 bouton rouge, 5 les deux autres, 6 texte d'une fenêtre

## La page : [ligne, colonne, texte, taille]. Ce que la machine contenait, en mots.
const ROWS := 24
const PAGE: Array = [
	[0, 3, "TREE", 1], [0, 12, "TREE", 1], [0, 30, "LAMP", 1], [0, 41, "3F", 1],
	[1, 6, "TREE", 1], [1, 22, "FOLDER", 1], [1, 36, "RAIN", 1],
	[2, 2, "DOOR", 1], [2, 8, "TREE", 1], [2, 35, "0A 7C", 1], [2, 46, "TREE", 1],
	[3, 8, "KEY", 1], [3, 34, "STREET", 1], [3, 43, "BUS 0", 1],
	[4, 4, "LETTER", 1], [4, 40, "RAIN", 1],
	[5, 6, "RAIN", 1], [5, 14, "KEY", 1], [5, 40, "FOLDER", 1],
	[6, 2, "DOOR", 1], [6, 34, "MODE 1 EMPTY", 1],
	[7, 34, "MODE 2 EMPTY", 1],
	[8, 2, "LAMP", 1], [8, 34, "MODE 3 LOST", 1],
	[9, 5, "TREE", 1], [9, 34, "MODE 4", 1],
	[10, 1, "9B", 1], [10, 43, "STREET", 1],
	[11, 4, "DUST", 1], [11, 47, "00", 1],
	[12, 34, "HOME", 3], [12, 9, "RAIN", 1],
	[13, 3, "FOLDER", 1], [13, 23, "TREE", 1],
	[14, 14, "KEY", 1], [14, 34, "LETTER", 1], [14, 41, "BUS 0", 1],
	[15, 3, "STREET", 1], [15, 11, "RAIN", 1], [15, 35, "LAMP", 1], [15, 47, "7E", 1],
	[16, 1, "TREE", 1], [16, 12, "4C", 1], [16, 35, "TREE", 1], [16, 42, "FOLDER", 1],
	[17, 6, "RAIN", 1], [17, 17, "STAIRS", 1], [17, 37, "KEY", 1],
	[18, 26, "CLOCK", 2], [18, 46, "RAIN", 1],
	[19, 5, "SEA", 3], [19, 41, "TREE", 1],
	[20, 3, "TREE", 1], [20, 44, "FF", 1],
	[21, 12, "LETTER", 1], [21, 44, "TREE", 1],
	[22, 4, "RAIN", 1], [22, 42, "TREE TREE", 1],
	[23, 9, "LAMP", 1], [23, 26, "RAIN", 1], [23, 42, "KEY", 1],
]
## Les fenêtres : [ligne, colonne, titre, lignes]. La même image, quatre fois : d'une relecture à l'autre, quelqu'un s'est rapproché.
const WINDOWS: Array = [[4, 17, "HALLWAY.BMP", ["A HALLWAY.", "SOMEONE, FAR.", "SHADOW: YES"]], [10, 16, "HALLWAY.BMP", ["A HALLWAY.", "SOMEONE, NEAR.", "SHADOW: YES"]],
	[16, 17, "HALLWAY.BMP", ["A HALLWAY.", "SOMEONE, HERE.", "SHADOW: YES"]], [22, 19, "HALLWAY.BMP", ["A HALLWAY.", "BEHIND YOU.", "SHADOW: YES"]]]

var _words: Array = []                     # {node, x, y, spot}
var _ink := Image.create_empty(640, 640, false, Image.FORMAT_R8)
var _pen := Vector2i(1, 1)
var _tall := 0
var _runs: Array = []                      # les petits programmes : {node, cry : le même, qui crie, word : ce qu'il en reste, x, late, stay}
var _read := 0.0
var _slip := 0.0
var _beat := 0.0                           # le temps des petits programmes : il s'arrête quand un sbire est tout près
var _packs: Array = []                     # les sbires : {x, y, way, pace, s : le chemin fait, wait, met, faces, body, legs}

func _init() -> void:
	title = "SELF TEST"; sub = "the very bottom. only the words are left"
	eye = Vector2(800, 1900); bounds = Rect2(60, -30, 1840, 1150); start = Vector2(180, -30); her = Vector2(620, 380); look = Vector2(1, .25)
	says = "don't say your name."
	mood = {abyss = Color(.012, .012, .022), cool = .55, air = 0, rogue = {at = Vector2(1000, 430), dir = .5}}

# ---------- fabriquer un mot ----------
## Un mot, en cubes : une image dont chaque point est une couleur de TINT.
func _bits(text: String) -> Array:
	var o := []; for j in 7: var r := PackedByteArray(); r.resize(text.length() * 6 - 1); o.append(r)
	for i in text.length(): if FONT.has(text[i]): for x in 5: for y in 7: if FONT[text[i]][x] >> y & 1: o[y][i * 6 + x] = 1
	return o

func _stamp(into: Array, text: String, x: int, y: int, tone: int) -> void:
	var b := _bits(text); for j in 7: for i in b[j].size(): if b[j][i] and x + i < into[0].size(): into[y + j][x + i] = tone

## Une fenêtre debout : sa barre et ses boutons, son cadre, et les lignes qui la décrivent.
func _window(name: String, lines: Array) -> Array:
	var wide := name.length() * 6 + 26; for s: String in lines: wide = maxi(wide, s.length() * 6 + 7)
	var o := []; for j in 14 + lines.size() * 9: var r := PackedByteArray(); r.resize(wide); o.append(r)
	for j in 11: o[j].fill(2)
	for i in 3: for x in 4: for y in 5: if not ((x == 0 or x == 3) and (y == 0 or y == 4)): o[3 + y][3 + i * 6 + x] = 4 if i == 0 else 5
	_stamp(o, name, 22, 2, 3)
	for j in range(11, o.size()): o[j][0] = 2; o[j][wide - 1] = 2
	o[o.size() - 1].fill(2)
	for i in lines.size(): _stamp(o, lines[i], 4, 13 + i * 9, 6)
	return o

## Dresse une image de cubes ; ce qui se touche et se ressemble ne fait qu'une boîte.
func _raise(b: Array, cube: float, rise: float, deep: float, kind: float, cell: float, tone: Array, phase := 0.0) -> void:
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
		box(Vector3(x * cube, -deep, (h - 1 - y1) * rise), Vector3((x1 - x + 1) * cube, deep, (y1 - y + 1) * rise), "blank", "blank", tone[k])
	is_ = Vector4.ZERO

func _word(row: int, col: float, b: Array, size: float, solid_ := false) -> void:
	var w: int = b[0].size(); var h := b.size()
	if _pen.x + w + 1 > _ink.get_width(): _pen = Vector2i(1, _pen.y + _tall + 1); _tall = 0
	for y in h: for x in w: if b[y][x]: _ink.set_pixel(_pen.x + x, _pen.y + y, Color.WHITE)
	_raise(b, CUBE * size, RISE * size, 9.0, 10, CELL * size, TINT)
	var k := -1.0 if solid_ else 1.0
	_words.append({node = done(), x = col * CELL, y = row * LINE + 60, wide = w * CUBE * size, high = h * RISE * size, spot = Vector4(_pen.x, _pen.y, k / (CUBE * size), 1 / (RISE * size))})
	_pen.x += w + 1; _tall = maxi(_tall, h)

func _rows(lines: Array) -> Array: return lines.map(func(l: String) -> PackedByteArray: return PackedByteArray(Array(l.split("")).map(func(ch: String) -> int: return int(ch))))

func build() -> void:
	solid.shader = preload("res://depths/boot.gdshader"); foot = 1.0; rng.seed = 4
	floor_(Vector3(-900, -700, 0), Vector2(3900, 2700), "blank"); done()
	for q: Array in PAGE: _word(q[0], q[1], _bits(q[2]), q[3])
	for q: Array in WINDOWS: _word(q[0], q[1], _window(q[2], q[3]), 1, true)
	solid.set_shader_parameter("ink", ImageTexture.create_from_image(_ink)); solid.set_shader_parameter("ink_size", Vector2(_ink.get_size())); solid.set_shader_parameter("line", LINE)
	# les petits programmes ne sont plus que des caractères : ils suivent eux aussi, et l'un d'eux sort toujours trop tôt
	var face := _rows(["0111110", "1121211", "1121211", "1111111", "1112111", "1112111", "0111110"]); var cry := _rows(["0111110", "1221221", "1221221", "1111111", "1122211", "1122211", "1122211", "1122211", "0111110"])
	for i in 5:
		var tone: Array = [Color.BLACK, Color("#d8d2cc") if i % 2 else Color("#c6c4d0"), Color("#3a2430")]
		_raise(face, 6, 4.8, 7, 11, 999, tone); var body := done()
		_raise(cry, 6, 4.8, 7, 11, 999, tone); var scream := done()
		_raise(_bits("EMPTY"), 4, 3.6, 5, 11, 999, [Color.BLACK, Color("#55555f")]); var word := done()
		_runs.append({node = body, cry = scream, word = word, x = [260.0, 372.0, 316.0, 236.0, 430.0][i], late = i * 1.7, stay = i > 2})

	_packs = [_handler(1500, 296, -1, 74), _handler(1060, 792, 1, 44)]

# ---------- les sbires ----------
const NAME := ["", "M", "MO", "MOD", "MODE", "MODE ?"]
const HAND := ["0022222200", "0211111120", "2111111112", "2111111112", "2111111112", "2111121112", "2111121112", "0211121120", "0211120200", "0211120000", "0211120000", "0021200000", "0002000000"]
func _handler(x: float, y: float, way: float, pace: float) -> Dictionary:
	var skin := [Color.BLACK, Color("#f2f0ea"), Color("#15131c"), Color("#cfd6e2"), Color("#6a7080"), Color("#22202c")]; var faces := []
	for t: String in NAME:                   # son visage : une fenêtre où rien ne s'affiche, sauf ce qu'il croit avoir trouvé
		var o := []; for j in 21: var r := PackedByteArray(); r.resize(43); r.fill(4 if j < 5 else 3); o.append(r)
		for j in 21: o[j][0] = 4; o[j][42] = 4
		o[20].fill(4); for i in 3: for j in 2: o[1 + j][34 + i * 3] = 5; o[1 + j][35 + i * 3] = 5
		_stamp(o, t if t else ".", 4, 9, 5); _raise(o, 3.6, 3.0, 8, 13, 999, skin); faces.append(done())
	foot = .8; is_ = Vector4(12, 0, 0, 0)
	for i in 5: var w := 96.0 - 12 * absf(i - 1.5); box(Vector3(-w / 2, -30 + i * 9, 44 + 5 * (i % 2)), Vector3(w, 8, 30 - i * 3), "blank", "blank", Color("#191722"))      # des côtes
	box(Vector3(-9, 8, 54), Vector3(18, 16, 14), "blank", "blank", Color("#2a2734"))
	is_ = Vector4.ZERO; var body := done(); var legs := []
	for i in 6:
		var leg := {home = Vector2([-118, 0, 118][i % 3] + (18 if i > 2 else 0), -46 if i < 3 else 58), late = [0.0, .5, .25, .55, .05, .75][i], bones = []}
		for k in 2: is_ = Vector4(12, 0, 0, 0); box(Vector3(-.5, -.5, 0), Vector3.ONE, "blank", "blank", Color("#191722")); is_ = Vector4.ZERO; leg.bones.append(done())
		_raise(_rows(HAND), 5, 4.3, 8, 12, 999, skin); leg.hand = done(); legs.append(leg)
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
	for i in q.faces.size(): var f: Node3D = q.faces[i]; f.visible = i == typed; f.position = Vector3(q.x - 77 + q.way * 22, -(q.y + 24 + 30 * bend), 62 - 18 * bend + sway * .6); f.rotation.y = sin(time * .9 + q.y) * .10
	for leg: Dictionary in q.legs:
		var u: float = q.s / STRIDE + leg.late; var k := smoothstep(.62, 1.0, fposmod(u, 1)); var ahead: float = (floorf(u) + k - u + .5) * STRIDE * q.way
		var paw := Vector3(q.x + leg.home.x + ahead, q.y + leg.home.y, sin(k * PI) * 34); var hip := Vector3(q.x + leg.home.x * .3, q.y + leg.home.y * .2, 60 + sway)
		var knee := hip.lerp(paw, .55); knee.z = 118 + sway + paw.z * .5
		_bone(leg.bones[0], hip, knee, 11); _bone(leg.bones[1], knee, paw + Vector3(0, 0, 46), 8)
		(leg.hand as Node3D).position = Vector3(paw.x - 25, -paw.y - 2, paw.z)

# ---------- le film ----------
func live(dt: float) -> void:
	var one := READ + BACK; var all := time + READ * .22; var n := floorf(all / one); var t := fposmod(all, one)
	for q: Dictionary in _packs: _crawl(q, dt)
	var hush := _packs.any(func(q: Dictionary) -> bool: return absf(q.y - her.y) < 150 and absf(q.x - her.x) < 210)
	if not hush: _beat += dt
	var k := smoothstep(0, 1, (t - READ) / BACK)      # 0 : il lit ; de 0 à 1 : tout monte d'une ligne, et il revient au début de la suivante
	var x := LEFT + WIDE * minf(t / READ, 1.0); _read = floorf(x / CELL) * CELL if k <= 0 else 1e5
	var edge := EDGE - LINE * k; _slip = n * LINE + LINE * k
	var at := Vector2(lerpf(minf(x, LEFT + WIDE), LEFT, k), EDGE + 34)
	var to := maxf(at.x - 330, 520) if k <= 0 or k > .5 else 1500.0      # elle reste dans son dos, sur la ligne d'avant, toute noire
	if not hush or dt == 0: her = Vector2(minf(to, 1500) if dt == 0 else move_toward(her.x, minf(to, 1500), dt * 270), EDGE - 30)
	look = Vector2(1, .3) if hush or her.x < to + 40 else Vector2(-1, .3)
	mood.rogue.at = at; mood.rogue.dir = .45 if k <= 0 else PI - .3
	var box_ := PackedVector4Array(); var is__ := PackedVector4Array(); var long := ROWS * LINE
	for w: Dictionary in _words:
		var y := fposmod(w.y - _slip + 420, long) - 420; (w.node as Node3D).position = Vector3(w.x, -y, 0)
		if y > edge and y < 1500 and box_.size() < 96: box_.append(Vector4(w.x, y, w.wide, w.high)); is__.append(w.spot)
	var face := PackedVector3Array()
	for q: Dictionary in _packs: face.append(Vector3(q.x + q.way * 22, q.y + 96, 1)); if q.y > edge and box_.size() < 96: box_.append(Vector4(q.x - 66, q.y, 132, 104)); is__.append(Vector4(0, 0, -1, 1))
	var nw := box_.size(); box_.resize(96); is__.resize(96)
	for q: Array in [["eye_at", Vector3(at.x, at.y, LAMP)], ["edge", edge], ["read_x", _read], ["nw", nw], ["word_at", box_], ["word_is", is__], ["slip", _slip], ["beat", time], ["face", face]]: solid.set_shader_parameter(q[0], q[1])
	for q: Dictionary in _runs: _run(q, edge, hush)

## Un petit programme : il attend dans le noir, sort trop tôt. La lumière le fige, il crie sans un bruit, et ROGUE le remplace par un mot.
func _run(q: Dictionary, edge: float, hush: bool) -> void:
	var t := fposmod(_beat + q.late, 6.3); var p := Vector2(q.x, EDGE - 14); var hop := 0.0 if hush else absf(sin(time * 11 + q.x)) * (2 if q.stay else 5); var big := 1.0; var gone := 0.0
	if not q.stay:
		if t > 6.0: big = (t - 6.0) / .3
		else: p += Vector2(22, 150) * clampf((t - .7) / 1.3, 0, 1); gone = smoothstep(3.3, 3.7, t); big = 1 - gone
	var lit := p.y > (edge + LINE if _read > p.x else edge) and t < 6.0
	var body: Node3D = q.node; var cry: Node3D = q.cry; var word: Node3D = q.word
	if lit: hop = 0; p.x += 1.5 * sin(time * 60)
	body.visible = not lit; cry.visible = lit and gone < 1; word.visible = lit and gone > 0
	for b: Node3D in [body, cry]: b.scale = Vector3(1, 1, maxf(.01, big)) if lit else Vector3.ONE * maxf(.01, big); b.position = Vector3(p.x, -p.y, hop)
	word.position = Vector3(p.x - 36, -p.y, 0); word.scale = Vector3(1, 1, maxf(.01, gone * (1 - smoothstep(5.6, 6.0, t))))
