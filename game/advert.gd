class_name Advert
## La publicité de B&Mo, 1997, qui passe pendant l'installation de MODE 4. Six plans, peints en vrais points de 4 (240 × 135).
## frame(t) peint l'image ; CUES : ses bruits. Les phrases sont dans Texts.AD.

const W := 240
const H := 135
const LONG := 24.2
const CUTS := [0.0, 4.2, 7.0, 10.2, 14.8, 19.0]      # le début de chaque plan
const CUES := [[.5, &"drop_window"], [1.25, &"drop_window"], [1.75, &"drop_window"], [2.45, &"drop_window"], [3.15, &"thud"], [4.65, &"bounce"], [5.5, &"blink"], [7.0, &"hello"], [10.5, &"window"], [11.3, &"drop_window"], [12.0, &"window"], [13.1, &"drop_window"],
	[14.9, &"letter0"], [16.1, &"letter0"], [17.1, &"letter0"], [17.9, &"letter0"], [18.5, &"letter0"], [22.0, &"letter0"], [22.15, &"letter1"], [22.3, &"letter2"], [22.45, &"letter3"], [22.8, &"blink"]]
const M := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

const INK := Color("#160b10")
const PAPER := Color("#f4ead6")
const SHEET := Color("#cdbfa6")
const ORANGE := Color("#ec6a33")
const BLUE := Color("#28b9ff")
const SKIN := Color("#c98a62")
const HAIR := Color("#3a2018")
const SHIRT := Color("#3f7a5c")

var im := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
var tex := ImageTexture.create_from_image(im)
var _sets: Array[Image] = []             # les décors, peints une fois
var _homes: Array[Vector3i] = []         # les fenêtres de la ville : place, et quand elle s'allume

func _init() -> void: _sets = [_night(), _dusk_wall(), _stage(), _office(), _morning(), _town()]

func frame(t: float) -> void:
	var n := 0
	while n < 5 and t >= CUTS[n + 1]: n += 1
	im.blit_rect(_sets[n], Rect2i(0, 0, W, H), Vector2i.ZERO)
	[_mess, _parcel, _star, _sort, _days, _city][n].call(t - CUTS[n])
	tex.update(im)

# ---------- les outils ----------

func _r(x: float, y: float, w: float, h: float, c: Color) -> void: im.fill_rect(Rect2i(roundi(x), roundi(y), roundi(w), roundi(h)), c)
## Un aplat bordé de noir, clair en haut.
func _b(x: float, y: float, w: float, h: float, c: Color) -> void: _r(x - 1, y - 1, w + 2, h + 2, INK); _r(x, y, w, h, c); _r(x, y, w, 1, c.lightened(.25)); _r(x, y + h - 2, w, 2, c.darkened(.22))
func _disc(x: float, y: float, rx: float, ry: float, c: Color) -> void:
	for j in range(int(-ry), int(ry) + 1): var w := rx * sqrt(maxf(0, 1 - pow(j / (ry + .5), 2))); _r(x - w, y + j, w * 2, 1, c)
## Un dégradé tramé, de haut en bas ou autour d'un point.
static func _fade(ramp: Array, k: Callable) -> Image:
	var o := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	for y in H: for x in W: o.set_pixel(x, y, ramp[clampi(int(float(k.call(x, y)) * (ramp.size() - 1) + (M[y % 4 * 4 + x % 4] + .5) / 16), 0, ramp.size() - 1)])
	return o
static func _c(a: Array) -> Array: return a.map(func(s: String) -> Color: return Color(s))

## MODE 4, telle qu'on la vend : bien ronde, bien lisse.
func _orb(x: float, y: float, r: float, lids := 1.0, look := Vector2.ZERO) -> void:
	_disc(x, y, r + 1, r + 1, INK); _disc(x, y, r, r, Color("#0b3fc4")); _disc(x - r * .06, y - r * .08, r * .88, r * .86, Color("#0f66fa")); _disc(x - r * .16, y - r * .2, r * .66, r * .62, BLUE); _disc(x - r * .34, y - r * .44, r * .22, r * .16, Color("#8fe0ff"))
	var h := maxf(1, r * .55 * lids)
	for s: float in [-1, 1]: _r(x + s * r * .34 - r * .1 + look.x * r * .2, y - r * .12 - h / 2 + look.y * r * .15, maxf(1, r * .22), h, Color.WHITE)
func _sheet(x: float, y: float, tilt := 0) -> void:
	_r(x - 1, y - 1, 15, 11, INK)
	_r(x, y, 13, 9, PAPER); for i in 3: _r(x + 2, y + 2 + i * 2, [9, 7, 8][(i + tilt) % 3], 1, SHEET)
func _computer(x: float, y: float, glow: Color) -> void:
	_b(x + 6, y + 34, 34, 6, Color("#b9ab90")); _b(x, y, 46, 35, Color("#d8cbae")); _r(x + 4, y + 4, 38, 25, INK); _r(x + 5, y + 5, 36, 23, glow); _r(x + 38, y + 31, 3, 1, Color("#7dffd8"))
## Le client, de dos. slump : il s'affaisse.
func _client(x: float, y: float, slump := 0.0) -> void:
	_disc(x, y + 34 + slump, 25, 22, INK); _disc(x, y + 35 + slump, 24, 21, SHIRT); _disc(x - 3, y + 31 + slump, 17, 12, SHIRT.lightened(.12))
	_r(x - 5, y + 8 + slump * 1.3, 10, 9, SKIN.darkened(.2)); _disc(x, y + slump * 1.5, 13, 13, INK); _disc(x, y + slump * 1.5, 12, 12, HAIR); _disc(x - 3, y - 4 + slump * 1.5, 6, 4, HAIR.lightened(.14))
	for s: float in [-1, 1]: _disc(x + s * 12, y + 2 + slump * 1.5, 2, 3, SKIN)
## Le carré de B&Mo.
func _square(x: float, y: float, s: float, lids: Array) -> void:
	_r(x - 1, y - 1, s + 2, s + 2, INK); _r(x, y, s, s, ORANGE); _r(x + s * .2, y + s * .2, s * .6, s * .4, INK)
	for i in 2: var h := maxf(1, s * .2 * float(lids[i])); _r(x + s * [.32, .58][i], y + s * .38 - h / 2, maxf(1, s * .1), h, PAPER)

# ---------- les décors ----------

func _night() -> Image:                  # un bureau, le soir : une lampe, la pluie derrière la vitre
	im.copy_from(_fade(_c(["#1a1524", "#2a2032", "#45303c", "#6b4640", "#96643f"]), func(x: int, y: int) -> float: return 1.05 - Vector2((x - 176) / 120.0, (y - 46) / 92.0).length()))
	_b(20, 14, 58, 46, Color("#141a38")); _r(48, 14, 2, 46, INK); _r(20, 36, 58, 2, INK)
	for i in 9: _r(24 + i * 6 % 54, 17 + i * 17 % 40, 1, 3, Color("#4a5a90"))
	_r(0, 98, W, 37, INK); _r(0, 99, W, 36, Color("#5b3424")); for i in 6: _r(0, 101 + i * 6, W, 1, Color("#472619"))
	_r(0, 99, W, 2, Color("#8a5636"))
	_r(183, 62, 3, 37, INK); _disc(184, 97, 11, 2, INK)
	for i in 14: _r(184 - 7 - i * .7, 46 + i, 15 + i * 1.4, 1, Color("#f2b45a") if i % 5 else Color("#ffd98a"))
	return im.duplicate()

func _dusk_wall() -> Image:              # le même mur, de près
	im.copy_from(_fade(_c(["#2a2032", "#45303c", "#6b4640", "#96643f", "#c98a4a"]), func(x: int, y: int) -> float: return 1.0 - Vector2((x - 120) / 150.0, (y - 60) / 96.0).length()))
	_r(0, 104, W, 31, Color("#5b3424")); _r(0, 103, W, 1, INK); _r(0, 104, W, 2, Color("#8a5636")); for i in 4: _r(0, 110 + i * 7, W, 1, Color("#472619"))
	return im.duplicate()

func _stage() -> Image: return _fade(_c(["#ffd98a", "#f59a48", "#d8582c", "#8a2c30", "#4a1a34"]), func(x: int, y: int) -> float: return Vector2((x - 120) / 140.0, (y - 62) / 84.0).length())

func _office() -> Image:
	im.copy_from(_fade(_c(["#8fd0d8", "#a9dcd8", "#c9e8d8", "#eef0d8"]), func(_x: int, y: int) -> float: return y / 96.0))
	for i in 12: _r(i * 20, 0, 1, 98, Color("#9ad2d2"))
	_r(0, 97, W, 1, INK); _r(0, 98, W, 37, Color("#d99a4a")); _r(0, 98, W, 3, Color("#f2c27a"))
	for i in 3:
		var x := 32 + i * 72; var c: Color = [Color("#d8402c"), Color("#2f9e6a"), Color("#e0b030")][i]
		_b(x, 78, 32, 5, c.darkened(.3)); _b(x - 2, 84, 36, 28, c); _b(x + 8, 92, 16, 8, PAPER)
	return im.duplicate()

func _morning() -> Image:
	im.copy_from(_fade(_c(["#f7d7a0", "#f2c48c", "#e6ab7c", "#cc8c70"]), func(x: int, y: int) -> float: return Vector2((x - 62) / 190.0, (y - 40) / 110.0).length()))
	_r(0, 98, W, 1, INK); _r(0, 99, W, 36, Color("#a86a40")); _r(0, 99, W, 2, Color("#d89a60"))
	_b(22, 12, 76, 58, Color("#8fd6f2"))
	_hills(); _r(18, 71, 84, 5, Color("#f7e6c8")); _r(18, 76, 84, 1, INK)
	return im.duplicate()

func _hills() -> void: for x in range(22, 98): var h := 9 + 4 * sin(x * .07 - 1); _r(x, 70 - h, 1, h, Color("#5fae5a")); h = 6 + 4 * sin(x * .09 + 2.4); _r(x, 70 - h, 1, h, Color("#4a964e"))

func _town() -> Image:                   # la ville, de plus en plus serrée vers l'horizon
	im.copy_from(_fade(_c(["#0a0d24", "#141a3c", "#26285a", "#4a3a6c", "#7a4a66"]), func(_x: int, y: int) -> float: return y / 78.0))
	var g := RandomNumberGenerator.new(); g.seed = 1997
	for i in 46: im.set_pixel(g.randi() % W, g.randi() % 46, Color("#b8c0e8"))
	for row in 6:
		var s := 5 + row * 4; var foot := [60, 67, 77, 90, 108, 137][row] as int; var x := -g.randi() % s; var c := Color("#33264e").lerp(Color("#130d22"), row / 5.0)
		while x < W:
			var h := int(s * g.randf_range(1.0, 1.7)); var w := int(s * 1.5)
			_r(x - 1, foot - h - 1, w + 2, h + 40, INK); _r(x, foot - h, w, h + 40, c)
			for i in s / 2: _r(x + i, foot - h - i - 1, w - i * 2, 1, c.darkened(.25))
			var pane := Vector2i(3 + row * 2, 2 + row * 2)
			_r(x + (w - pane.x) / 2, foot - h + s / 3, pane.x, pane.y, c.darkened(.5))
			_homes.append(Vector3i(x + (w - pane.x) / 2, foot - h + s / 3, row)); x += w + 1 + g.randi() % 3
	return im.duplicate()

# ---------- les plans ----------

func _mess(t: float) -> void:            # les papiers montent ; la pile lui tombe dessus
	for i in 7: var y := fposmod(t * 90 + i * 31, 60.0); if y < 42: _r(22 + i * 8 % 54, 16 + y, 1, 3, Color("#7a8ac8"))
	var crash := smoothstep(3.0, 3.25, t); var low := 4 * smoothstep(1.0, 2.8, t)
	_computer(96, 60, Color("#5a8a6a") if fposmod(t, .9) > .08 else Color("#8ac89a"))
	for side in 2:
		var n := mini(12, int(t * 4.6) + 1)
		for i in n:
			var sway := sin(t * 3 + i * .3) * i * i * .035
			_sheet([66, 152][side] + sway + (i * 5 % 4) + [34, -26][side] * crash * i / 11.0, 92 - i * 5 + crash * i * i * .18, i)
	_client(120, 72 + 14 * crash, low)
	for i in 9:                          # ceux qui tombent encore
		var at := .3 + i * .3; if t < at or t > 3.1: continue
		_sheet(38 + i * 47 % 160 + 7 * sin(t * 5 + i), -12 + (t - at) * 76, i)
	if crash <= 0: return
	for i in 26: var k := clampf((t - 3.0 - i * .008) / .22, 0, 1); _sheet(72 + i * 37 % 88, lerpf(-14, 122 - i / 7 * 9 - 7 * sin((i * 37 % 88) / 88.0 * PI), k * k), i)
	var up := 15 * smoothstep(3.5, 3.7, t); if up > 1: _b(124, 96 - up, 5, 15, SKIN); _b(119, 88 - up, 14, 9, PAPER); _b(133, 90 - up, 3, 4, PAPER)      # une main, et son café
	if up > 14: for i in 3: _r(122 + i * 4 + sin(t * 9 + i), 69 - i % 2 * 2, 1, 3, PAPER)

func _parcel(t: float) -> void:          # un carton tombe sur le bureau, et nous regarde
	var k := clampf(t / .45, 0, 1); var y := lerpf(-70, 54, k * k); var flat := 5 * exp(-(t - .45) * 9) * absf(cos((t - .45) * 22)) if t > .45 else 0.0
	for i in 12:
		var d := Vector2.from_angle(PI + i * PI / 11); var u := maxf(0, t - .45)
		_sheet(114 + d.x * (20 + 150 * u), 98 + d.y * 130 * u + 150 * u * u if u > 0 else 99.0 - i % 3 * 3, i)
	var shake := sin(t * 60) * 1.5 * float(t > 2.2)
	_b(80 - flat + shake, y + flat, 80 + flat * 2, 56 - flat, Color("#c99a62")); _r(80 - flat + shake, y + 9 + flat, 80 + flat * 2, 1, Color("#8a6238")); _r(116 + shake, y + flat, 8, 10, Color("#e8d0a0"))
	var open := smoothstep(1.25, 1.4, t); _square(106 + shake, y + 18 + flat, 28, [open, open * (1 - float(t > 1.75 and t < 2.0))])
	if t > 2.2: for i in 5: _r(84 + i * 17, y - 3 - randi() % 5, 1, 4, Color("#8fe0ff"))

func _star(t: float) -> void:            # elle jaillit du carton, dans des rayons qui tournent
	for y in range(0, H): for x in range(y % 2, W, 2):
		var d := Vector2(x - 120, y - 62)
		if fposmod(d.angle() + t * .5, TAU / 10) < TAU / 20 and d.length() > 26: im.set_pixel(x, y, Color("#ffd98a"))
	var up := ease(clampf(t / .5, 0, 1), .3); var hop := absf(sin(maxf(0, t - .5) * 5)) * 5
	for i in 30:
		var u := clampf(t / 2.6, 0, 1); var a := i * 2.4; var far := 130 * ease(u, .35)
		_r(120 + cos(a) * far * (.5 + i % 5 * .14), 66 + sin(a) * far * .6 - 30 * sin(u * PI) + 60 * u * u, 3, 2 + i % 2, [BLUE, PAPER, Color("#ffd24a"), Color("#7dffd8")][i % 4])
	_orb(120, lerpf(130, 60, up) - hop, 27, 0.1 if t > 1.7 and t < 1.82 else 1.0, Vector2(sin(t * 2.4), 0) * float(t > .8))
	_b(74, 112, 92, 30, Color("#c99a62")); for s: float in [-1, 1]: _b(120 + s * 50 - 14, 107, 28, 6, Color("#dbb27a"))
	_square(112, 117, 15, [1, 1])

func _sort(t: float) -> void:            # elle attrape tout ce qui tombe, et ne s'arrête pas
	const BEAT := .30
	var n := int(t / BEAT); var k := fposmod(t, BEAT) / BEAT
	var spot := func(i: int) -> Vector2: return Vector2(48 + (i * 2 + i / 3) % 3 * 72, 34 + i * 5 % 12)
	var me: Vector2 = spot.call(n).lerp(spot.call(n + 1), ease(k, .25))
	for i in range(n + 1, n + 5): var p: Vector2 = spot.call(i); _sheet(p.x - 6, p.y - 4 - (i * BEAT - t) * 70, i)
	for i in range(maxi(0, n - 1), n + 1):
		var u := (t - i * BEAT) / (BEAT * 1.6); var p: Vector2 = spot.call(i)
		if u >= 0 and u < 1: _sheet(p.x - 6, lerpf(p.y, 74, u * u), i)
	for i in 3: var x := 32 + i * 72; var full := mini(5, n / 3); for j in full: _r(x + 2 + j % 2 * 2, 77 - j * 2, 26, 1, PAPER if j % 2 else SHEET)
	for i in 3: var back: Vector2 = spot.call(n).lerp(spot.call(n + 1), ease(maxf(0, k - .1 * (i + 1)), .25)); _disc(back.x, back.y, 11 - i * 3, 11 - i * 3, Color("#7cc8e8"))
	_orb(me.x, me.y, 13, 1, Vector2(signf(sin(n * 2.1)), .3))

func _days(t: float) -> void:            # le même matin, encore et encore, de plus en plus vite
	const AT := [0.0, 1.2, 2.2, 3.0, 3.6, 4.2]
	var d := 0
	while d < 4 and t >= AT[d + 1]: d += 1
	var u: float = (t - AT[d]) / (AT[d + 1] - AT[d]); var sun := lerpf(62, 24, ease(minf(1, u * 1.6), .4))
	if sun < 58: _disc(60, sun, 8, 8, Color("#fff0a8")); _disc(60, sun, 6, 6, Color("#ffd24a")); _hills()
	_r(59, 12, 2, 58, INK)
	_b(106, 86 - d * 3, 2, 12 + d * 3, Color("#4a964e")); for i in d + 1: _disc(107 + (3 if i % 2 else -4), 88 - i * 5, 4, 2, Color("#5fae5a")); _b(101, 92, 12, 9, Color("#c9603c"))      # la plante pousse, elle ne change pas
	_computer(150, 62, Color("#123a8a")); _orb(173, 78, 9, 1.0 if u > .12 else .1, Vector2(-.6, 0))
	_client(196, 92); var sip := 6 * sin(minf(1, u * 1.3) * PI); _b(166, 106 - sip, 9, 8, PAPER); _b(163, 108 - sip, 3, 4, PAPER)

func _city(t: float) -> void:            # une fenêtre s'allume, puis toutes ; elles clignent ensemble
	var shut := t > 3.75 and t < 3.95
	for i in _homes.size():
		var h := _homes[i]; var far := Vector2(h.x - 120, (h.y - 110) * 2.2).length()
		if t < .35 + far / 105.0: continue
		var w := 3 + h.z * 2; var tall := 2 + h.z * 2
		_r(h.x, h.y, w, tall, Color("#0f66fa") if h.z else BLUE); if h.z: _r(h.x, h.y, w, 1, BLUE)
		if h.z == 0 or shut: continue
		for s in 2: _r(h.x + w * [.22, .62][s], h.y + tall * .3, maxf(1, h.z * .5), maxf(1, tall * .5), Color.WHITE)
