class_name Startup extends Node2D
## Avant le bureau : l'écran éteint, le démarrage du PC, le générique de B&Mo, son menu (celui du jeu), et l'installation de MODE 4.
## Rien ne s'y joue tout seul : on appuie, on tape, on coche. Ne décide de rien d'autre que sa page ; main.gd écoute chosen et ended.

signal lit                               # le joueur a appuyé : le tube s'allume
signal noise(what: StringName)
signal chosen(what: StringName, value: float)      # une ligne du menu
signal ended(name: String)               # MODE 4 est réveillée

enum { OFF, POST, LOGO, MENU, SETUP, GONE }
enum { HELLO, NAME, DEAL, COPY, READY, WAKE }

const TITLE := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
const INK := Color("#160b10")
const DARK := Color("#241620")
const PAPER := Color("#e9e2da")
const AMBER := Color("#ffc65a")
const Hud := preload("res://hud.gd")
const ORANGE := Color("#ec6a33")
const GREY := Color("#b9aca6")
const ROW := Rect2(440, 330, 720, 54)    # la première ligne du menu
const BOX := Rect2(350, 190, 900, 520)   # l'assistant d'installation
const SIDE := Rect2(374, 246, 260, 366)  # son image
const NEXT := Rect2(1026, 638, 200, 48)
const BACK := Rect2(870, 638, 140, 48)
const CHECK := Rect2(664, 566, 562, 40)
const FIELD := Rect2(664, 380, 562, 60)
const LONGEST := 12                      # lettres d'un nom
const CALM := .35                        # un double clic ne saute pas une page
const BOOT := 3.0                        # le démarrage, en secondes
const SHOW := 5.6                        # le générique
const LAND := [.45, .95, 1.25]           # le carré tombe, rebondit, se pose
const SLIDE := 2.75                      # il se pousse pour laisser sortir les lettres
const LETTER := .24                      # une lettre
const CHORD := 4.15                      # l'accord, et le clin d'œil
const BIG := Rect2(290, 74, 1020, 706)   # la même, pendant la publicité
const FILM := Rect2(320, 124, 960, 540)
const WIDEN := .3
const PASS := .8                         # avant, une touche ne la passe pas : elle était pour le contrat
const DESK := Vector2(300, 600)          # où elle se pose : sa place au matin (desktop.json)
const PX := 7.0                          # un point d'elle, dans la fenêtre

var state := GONE
var page := HELLO
var t := 0.0                             # depuis le début de la page
var saved := ""                          # où mène Continue ; vide : aucune partie
var full := false
var volume := .7
var typed := ""
var agreed := false
var sel := 0
var _sure := false                       # effacer une partie demande un second clic
var _at := Vector2(-1, -1)
var _ticks := 0
var _back: ImageTexture
var _ad: Advert

func on() -> bool: return state != GONE

func _ready() -> void:                   # un fond aubergine, tramé
	texture_filter = TEXTURE_FILTER_NEAREST
	var im := Image.create_empty(267, 150, false, Image.FORMAT_RGB8)
	const M := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for y in 150: for x in 267:
		var k := 1 - Vector2((x - 133) / 150.0, (y - 66) / 95.0).length()
		im.set_pixel(x, y, [Color("#1b0e18"), Color("#271321"), Color("#351a2b"), Color("#45223a")][clampi(int(k * 3 + (M[y % 4 * 4 + x % 4] + .5) / 16), 0, 3)])
	_back = ImageTexture.create_from_image(im)

## L'écran s'éteint, ou n'est pas encore allumé.
func off() -> void: _go(OFF)
func menu() -> void: sel = 0; _sure = false; _go(MENU)
func install() -> void: typed = ""; agreed = false; page = HELLO; _go(SETUP)
func _go(s: int) -> void: state = s; t = 0; _ticks = 0; visible = true; modulate.a = 1; queue_redraw()
func _turn(p: int) -> void: page = p; t = 0; _ticks = 0; noise.emit(&"window" if p < WAKE else &"call")
func close() -> void: state = GONE; visible = false

func _light() -> void: _go(POST); noise.emit(&"lamp"); noise.emit(&"hiss"); lit.emit()

func advance(dt: float) -> void:
	t += dt
	if state == GONE:                    # le bureau apparaît dessous
		modulate.a = maxf(0, modulate.a - dt * 1.3); visible = modulate.a > 0
	elif state == POST:
		var n := int(t / .30)
		if n > _ticks: _ticks = n; if n < 8: noise.emit(&"tick")
		if t > BOOT: _go(LOGO)
	elif state == LOGO:
		_sing(t - dt)
		if t > SHOW: menu()
	elif state == SETUP and page == COPY:
		while _ticks < Advert.CUES.size() and t >= Advert.CUES[_ticks][0]: noise.emit(Advert.CUES[_ticks][1]); _ticks += 1
		if t > Advert.LONG: _copied()
	elif state == SETUP and page == WAKE and t > 2.1:
		state = GONE; ended.emit(typed.strip_edges())
	queue_redraw()

# ---------- le joueur ----------

func rows() -> Array: return ([&"go"] if saved else []) + [&"new", &"full", &"volume", &"quit"]
func _row(i: int) -> Rect2: return Rect2(ROW.position + Vector2(0, i * ROW.size.y), ROW.size)
func _bar() -> Rect2: var r := _row(rows().find(&"volume")); return Rect2(r.position + Vector2(400, 14), Vector2(290, 26))

func _primary() -> bool: return page not in [COPY, WAKE] and (page != DEAL or agreed)
func _can_back() -> bool: return page in [HELLO, NAME, DEAL]

func pointing() -> bool:
	if _corner() or state == SETUP and page == COPY: return true
	match state:
		OFF: return true
		MENU: return rows().any(func(id: StringName) -> bool: return _row(rows().find(id)).has_point(_at))
		SETUP: return _primary() and NEXT.has_point(_at) or _can_back() and BACK.has_point(_at) or page == DEAL and CHECK.has_point(_at)
	return false

## Sur l'icône du plein écran, à sa place dans tout le jeu.
func _corner() -> bool: return state in [MENU, SETUP] and Hud.FULL.has_point(_at)

func pointer(kind: String, p: Vector2) -> void:
	_at = p
	if state == MENU: for i in rows().size(): if _row(i).has_point(p) and kind != "out": _select(i)
	if kind != "down": return
	if _corner(): chosen.emit(&"full", 0); return
	match state:
		OFF: _light()
		POST, LOGO: if t > .4 and saved: menu()      # la première fois, on les regarde
		MENU:
			if not pointing(): return
			if rows()[sel] == &"volume": chosen.emit(&"volume", clampf((p.x - _bar().position.x) / _bar().size.x, 0, 1))
			else: _choose()
		SETUP:
			if page == COPY: _pass()
			elif _primary() and NEXT.has_point(p): _next()
			elif _can_back() and BACK.has_point(p): _previous()
			elif page == DEAL and CHECK.has_point(p): _agree()

func _select(i: int) -> void: if i != sel: sel = i; _sure = false; noise.emit(&"tick")

func _choose() -> void:
	var id: StringName = rows()[sel]
	if t < CALM: return
	if id == &"volume": return
	if id == &"new" and saved and not _sure: _sure = true; noise.emit(&"locked"); return
	noise.emit(&"window"); chosen.emit(id, 0.0)

func _copied() -> void: _turn(READY); noise.emit(&"save")
func _pass() -> void: if t > PASS: _copied()

func _agree() -> void: agreed = not agreed; noise.emit(&"tick")

func _next() -> void:
	if t < CALM: return
	_turn(page + 1)
	if page == DEAL: typed = typed.strip_edges()

func _previous() -> void:
	if page == HELLO: menu()
	else: _turn(page - 1)

func key(e: InputEventKey) -> void:
	var enter := e.keycode in [KEY_ENTER, KEY_KP_ENTER]
	if e.keycode in [KEY_ALT, KEY_SHIFT, KEY_CTRL, KEY_META, KEY_PRINT]: return      # Alt + Tab ne répond à rien
	if e.echo and not (state == SETUP and page == NAME and e.keycode == KEY_BACKSPACE): return
	match state:
		OFF: _light()
		POST, LOGO: if t > .4 and saved: menu()      # la première fois, on les regarde
		MENU:
			var n := rows().size()
			if e.keycode == KEY_DOWN: _select((sel + 1) % n)
			elif e.keycode == KEY_UP: _select((sel + n - 1) % n)
			elif e.keycode in [KEY_LEFT, KEY_RIGHT] and rows()[sel] == &"volume": chosen.emit(&"volume", clampf(volume + (.1 if e.keycode == KEY_RIGHT else -.1), 0, 1)); noise.emit(&"tick")
			elif enter: _choose()
		SETUP:
			if page == COPY: _pass()
			elif enter and _primary(): _next()
			elif e.keycode == KEY_ESCAPE and _can_back(): _previous()
			elif page == DEAL and e.keycode == KEY_SPACE: _agree()
			elif page == NAME and e.keycode == KEY_BACKSPACE: typed = typed.left(-1)
			elif page == NAME and e.unicode > 31 and typed.length() < LONGEST and MONO.has_char(e.unicode): typed += char(e.unicode); noise.emit(&"tick")

# ---------- l'image ----------

func _say(s: String, p: Vector2, c: Color, size := 30, font: Font = MONO) -> void: draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
func _mid(s: String, r: Rect2, c: Color, size := 30) -> void:
	_say(s, r.position + Vector2((r.size.x - TITLE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) / 2, r.size.y / 2 + size * .31), c, size, TITLE)

func _draw() -> void:
	match state:
		OFF: draw_rect(Rect2(0, 0, 1600, 900), Color.BLACK)
		POST: _post()
		LOGO: _film()
		MENU: _menu()
		SETUP, GONE: _setup()
	if state in [MENU, SETUP]: Hud.corners(self, ORANGE if _corner() else Color("#e8dfd3"), full)

func _logo(p: Vector2, k: float) -> void:
	draw_rect(Rect2(p, Vector2(40, 40) * k), ORANGE); draw_rect(Rect2(p + Vector2(8, 8) * k, Vector2(24, 15) * k), INK)
	for s: float in [13, 23]: draw_rect(Rect2(p + Vector2(s, 11) * k, Vector2(4, 8) * k), PAPER)
	_say(Texts.MAKER, p + Vector2(54, 33) * k, PAPER, int(46 * k), TITLE)

func _post() -> void:
	draw_rect(Rect2(0, 0, 1600, 900), Color("#0d070b"))
	_logo(Vector2(1240, 90), 1.5)
	var lines := Texts.post(mini(32768, int(t * 26000) / 512 * 512))
	for i in mini(lines.size(), int(t / .30) + 1): _say(lines[i], Vector2(110, 130 + i * 42), AMBER if i == 0 else GREY, 34)
	if int(t * 4) % 2 == 0: draw_rect(Rect2(110, 130 + mini(lines.size(), int(t / .30) + 1) * 42 - 22, 16, 26), GREY)

## Le générique : le carré de B&Mo tombe, ouvre les yeux, cherche qui regarde, puis les lettres sortent de derrière lui.
func _sing(was: float) -> void:
	var hit := func(at: float, what: StringName) -> void: if was < at and t >= at: noise.emit(what)
	hit.call(LAND[0], &"bounce"); hit.call(LAND[1], &"bounce"); hit.call(1.35, &"blink")
	for i in 4: hit.call(SLIDE + .25 + i * LETTER, StringName("letter%d" % i))
	hit.call(CHORD, &"hello")

func _film() -> void:
	draw_rect(Rect2(0, 0, 1600, 900), Color.BLACK)
	draw_texture_rect(_back, Rect2(0, 0, 1600, 900), false, Color(1, 1, 1, smoothstep(0, 1.2, t)))
	const K := 5.0; const FLOOR := 530.0
	var side := 40 * K; var ink := TITLE.get_string_size(Texts.MAKER, HORIZONTAL_ALIGNMENT_LEFT, -1, 230).x
	var x := lerpf(800, 800 - ink / 2 - 35, ease(clampf((t - SLIDE) / .35, 0, 1), .3))      # le milieu du carré
	var up := 0.0; var flat := 0.0
	if t < LAND[0]: up = 700 * (1 - pow(t / LAND[0], 2))
	else:
		for i in 2:
			var a: float = LAND[i]; var b: float = LAND[i + 1]
			if t >= a and t < b: up = [90, 22][i] * 4 * (t - a) * (b - t) / pow(b - a, 2)
			if t >= a: flat = maxf(flat, [.30, .14][i] * exp(-(t - a) * 11))
	if t > CHORD: flat = .10 * exp(-(t - CHORD) * 9)
	var box := Rect2(x - side * (1 + flat) / 2, FLOOR - up - side * (1 - flat), side * (1 + flat), side * (1 - flat))
	draw_rect(Rect2(x - side * .5 * (1 - up / 900), FLOOR + 6, side * (1 - up / 900), 10), Color(0, 0, 0, .45))
	for i in mini(4, int((t - SLIDE - .25) / LETTER) + 1 if t > SLIDE + .25 else 0):      # les lettres, chacune avec son petit saut
		var k := t - SLIDE - .25 - i * LETTER
		var at := x + side / 2 + 70 + TITLE.get_string_size(Texts.MAKER.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 230).x
		_say(Texts.MAKER[i], Vector2(at, FLOOR - 14 - 46 * sin(minf(1, k / .22) * PI) - (10 * sin(clampf((t - CHORD - i * .05) / .2, 0, 1) * PI))), PAPER, 230, TITLE)
	draw_rect(box, ORANGE)
	var open := smoothstep(1.3, 1.42, t)
	if open <= 0: return
	var u := box.size / 40
	draw_rect(Rect2(box.position + Vector2(8, 8 + 7.5 * (1 - open)) * u, Vector2(24, 15 * open) * u), INK)
	var look := -3.0 if t > 1.7 and t < 2.1 else 3.0 if t > 2.1 and t < 2.5 or t > SLIDE and t < CHORD - .3 else 0.0
	for s in 2:
		var shut := 1.0 if s == 1 and t > CHORD and t < CHORD + .38 or t > 2.52 and t < 2.62 else 0.0      # il cligne, puis fait un clin d'œil
		draw_rect(Rect2(box.position + Vector2([13, 23][s] + look, 11 + 3 * shut) * u, Vector2(4, lerpf(8, 2, shut)) * u), PAPER)
	var line := Texts.SLOGAN.left(int((t - CHORD) * 40))
	if t > CHORD: _say(line, Vector2(800 - MONO.get_string_size(Texts.SLOGAN, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 2, FLOOR + 92), GREY, 40)

func _menu() -> void:
	draw_texture_rect(_back, Rect2(0, 0, 1600, 900), false)
	_logo(Vector2(440, 190), 1.7)
	var all := rows()
	draw_rect(Rect2(ROW.position - Vector2(6, 16), Vector2(ROW.size.x + 12, all.size() * ROW.size.y + 32)).grow(4), Color(ORANGE, .8))
	draw_rect(Rect2(ROW.position - Vector2(6, 16), Vector2(ROW.size.x + 12, all.size() * ROW.size.y + 32)), INK)
	for i in all.size():
		var r := _row(i); var id: StringName = all[i]; var ink := INK if i == sel else PAPER
		if i == sel: draw_rect(r, AMBER)
		_say(Texts.BOOT_MENU[id], r.position + Vector2(24, 38), ink, 38, TITLE)
		var more: String = {&"go": saved, &"new": Texts.SURE if _sure else Texts.INSTALL, &"full": Texts.YES if full else Texts.NO}.get(id, "")
		_say(more, r.position + Vector2(400, 36), ink if i == sel else GREY, 30)
		if id == &"volume":
			for k in 10: draw_rect(Rect2(_bar().position + Vector2(k * 29, 0), Vector2(22, 26)), Color(ink, 1.0 if k < roundi(volume * 10) else .22))
	_say(Texts.BOOT_HELP, Vector2(440, ROW.position.y + all.size() * ROW.size.y + 62), GREY, 28)

func _setup() -> void:
	draw_texture_rect(_back, Rect2(0, 0, 1600, 900), false)
	var waking := page == WAKE
	var fold := 1 - clampf((t - .9) / .25, 0, 1) if waking else 1.0      # la fenêtre se referme derrière elle
	if state == GONE: fold = 0
	if fold > 0:
		draw_set_transform(Vector2(0, BOX.get_center().y * (1 - fold)), 0, Vector2(1, fold))
		_window(); draw_set_transform(Vector2.ZERO)
	var heart := SIDE.get_center()
	if page == READY: _orb(heart, PX, 1, .18, Vector2.ZERO)
	elif waking:
		var k := clampf((t - .9) / .9, 0, 1) if state != GONE else 1.0
		var p := heart.lerp(DESK, k) - Vector2(0, 260 * sin(k * PI))
		_orb(p.round(), lerpf(PX, 3, k), 1, clampf((t - .25) * 6, .18, 1), (_at - p).limit_length(1) if _at.x >= 0 else Vector2.ZERO)

func _window() -> void:
	var wide := ease(clampf(t / WIDEN, 0, 1), .4); wide = wide if page == COPY else 1 - wide if page == READY else 0.0
	var box := Rect2(BOX.position.lerp(BIG.position, wide).round(), BOX.size.lerp(BIG.size, wide).round())
	draw_rect(Rect2(box.position + Vector2(12, 14), box.size), Color(0, 0, 0, .4)); draw_rect(box.grow(4), INK); draw_rect(box, PAPER)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 36)), Color("#5a2440")); _say(Texts.SETUP_TITLE, box.position + Vector2(16, 27), Color("#ffd2b0"), 28, TITLE)
	if page == COPY: if wide >= 1: _advert(); return
	if wide > 0 and page == READY: return
	draw_rect(SIDE.grow(3), INK); draw_rect(SIDE, Color("#2a1526"))
	_picture()
	var p := Vector2(664, 282)
	_say(Texts.SETUP[page][0], p, Color("#a8401c"), 44, TITLE)
	var y := p.y + 50
	for s: String in Texts.SETUP[page][1]: _say(s, Vector2(p.x, y), DARK, 28); y += 31
	match page:
		NAME:
			draw_rect(FIELD.grow(3), INK); draw_rect(FIELD, Color.WHITE)
			var s := typed if typed else Texts.NOBODY
			_say(s, FIELD.position + Vector2(16, 43), DARK if typed else Color("#b9b0a8"), 42)
			if int(t * 2.5) % 2 == 0: draw_rect(Rect2(FIELD.position + Vector2(18 + MONO.get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x, 12), Vector2(4, 38)), ORANGE)
		DEAL:
			var b := Rect2(CHECK.position + Vector2(0, 6), Vector2(28, 28))
			draw_rect(b.grow(3), ORANGE if CHECK.has_point(_at) or not agreed and t > 3 and int(t * 2) % 2 == 0 else INK); draw_rect(b, Color.WHITE)
			if agreed: draw_polyline([b.position + Vector2(5, 14), b.position + Vector2(12, 22), b.position + Vector2(24, 5)], DARK, 5)
			_say(Texts.AGREE, b.position + Vector2(42, 23), DARK, 28)
	if page != WAKE: _button(NEXT, Texts.SETUP[page][2], _primary())
	if _can_back(): _button(BACK, Texts.BACK, true)

## La publicité, sous-titrée, avec les défauts d'une cassette ; dessous, ce qu'on copie pendant ce temps.
func _advert() -> void:
	if _ad == null: _ad = Advert.new()
	_ad.frame(t)
	draw_rect(FILM.grow(4), INK); draw_texture_rect(_ad.tex, FILM, false)
	var o := FILM.position; var end := t - Advert.CUTS[5]
	if page == COPY and t > Advert.CUTS[4] and end < 0:
		var d := 0
		while d < 4 and t - Advert.CUTS[4] >= [1.2, 2.2, 3.0, 3.6][d]: d += 1
		var leaf := Rect2(o + Vector2(440, 40), Vector2(116, 104))      # le calendrier, et sa phrase, toujours la même
		draw_rect(leaf.grow(4), INK); draw_rect(leaf, PAPER); draw_rect(Rect2(leaf.position, Vector2(116, 28)), Color("#d8402c")); _mid(Texts.AD_DAYS[d], Rect2(leaf.position + Vector2(0, 30), Vector2(116, 72)), DARK, 60)
		var bubble := Rect2(o + Vector2(600, 150), Vector2(280, 60))
		draw_rect(bubble.grow(4), INK); draw_rect(bubble, Color.WHITE); draw_rect(Rect2(bubble.position + Vector2(92, 60), Vector2(16, 12)), INK); draw_rect(Rect2(bubble.position + Vector2(96, 56), Vector2(8, 12)), Color.WHITE); _mid(Texts.AD_HELLO, bubble, Color("#0b3fc4"), 40)
	if end > 2.9:
		var k := clampf((end - 2.9) / .3, 0, 1); draw_rect(Rect2(o + Vector2(0, 36), Vector2(FILM.size.x, 190 * k)), Color(INK, .86))
		if k >= 1: _logo(o + Vector2(312, 62), 2.1); _say(Texts.SLOGAN, o + Vector2((960 - MONO.get_string_size(Texts.SLOGAN, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x) / 2, 200), AMBER, 36)
	for s: Array in Texts.AD:
		if t < s[0] or t > s[1]: continue
		var wide := TITLE.get_string_size(s[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x; var p := o + Vector2((FILM.size.x - wide) / 2, 510)
		draw_rect(Rect2(p + Vector2(-20, -46), Vector2(wide + 40, 60)), Color(INK, .82)); _say(s[2], p, Color("#fff3cf"), 60, TITLE)
	for y in range(0, 540, 8): draw_rect(Rect2(o + Vector2(0, y), Vector2(960, 4)), Color(0, 0, 0, .10))
	var roll := fposmod(t * 70, 900.0); if roll < 524: draw_rect(Rect2(o + Vector2(0, roll), Vector2(960, 12)), Color(1, 1, 1, .09))
	var n := Texts.COPYING.size(); var done := clampf(t / (Advert.LONG - 1), 0, 1); var i := mini(n - 1, int(done * n)); var f: Array = Texts.COPYING[i]
	_say(f[0], Vector2(320, 704), DARK, 28)
	if done * n - i > .45: _say(f[1] if f[1] else Texts.COPIED, Vector2(490, 704), Color("#7a6c66"), 28)
	if t > PASS: _say(Texts.AD_SKIP, Vector2(1280 - MONO.get_string_size(Texts.AD_SKIP, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x, 704), Color("#a8401c"), 28)
	var bar := Rect2(320, 726, 960, 26)
	draw_rect(bar.grow(3), INK); draw_rect(bar, Color.WHITE)
	for j in int(done * 48): draw_rect(Rect2(bar.position + Vector2(2 + j * 20, 3), Vector2(16, 20)), ORANGE)

func _button(r: Rect2, s: String, alive: bool) -> void:
	draw_rect(r.grow(3), INK if alive else Color("#b8b0a8")); draw_rect(r, AMBER if alive and r.has_point(_at) else Color("#f6f1ea") if alive else Color("#d8d1c9"))
	_mid(s, r, DARK if alive else Color("#a39b93"), 32)

## L'image de gauche : sa boîte, une étiquette à remplir, le contrat, puis elle.
func _picture() -> void:
	var c := SIDE.get_center()
	match page:
		HELLO:
			draw_rect(Rect2(c + Vector2(-88, -128), Vector2(190, 262)), INK); draw_rect(Rect2(c + Vector2(-96, -136), Vector2(176, 256)), Color("#f0c9a0")); draw_colored_polygon([c + Vector2(80, -136), c + Vector2(98, -122), c + Vector2(98, 130), c + Vector2(80, 120)], Color("#a8643c"))
			draw_rect(Rect2(c + Vector2(-96, -136), Vector2(176, 44)), ORANGE); _mid(Texts.NAME, Rect2(c + Vector2(-96, -136), Vector2(176, 44)), INK, 36)
			_orb(c + Vector2(-8, -12), 6, 1, 1, Vector2.ZERO)
			for i in Texts.PITCH.size(): _mid(Texts.PITCH[i], Rect2(c + Vector2(-96, 58 + i * 26), Vector2(176, 26)), DARK, 24)
		NAME:
			draw_rect(Rect2(c + Vector2(-104, -66), Vector2(208, 132)), INK); draw_rect(Rect2(c + Vector2(-100, -62), Vector2(200, 124)), PAPER); draw_rect(Rect2(c + Vector2(-100, -62), Vector2(200, 34)), ORANGE)
			draw_circle(c + Vector2(0, -84), 12, GREY); draw_rect(Rect2(c + Vector2(-4, -182), Vector2(8, 92)), Color("#6b3a58"))
			_mid(Texts.TAG, Rect2(c + Vector2(-100, -62), Vector2(200, 34)), INK, 28); _mid(typed if typed else "...", Rect2(c + Vector2(-100, -22), Vector2(200, 76)), DARK, 40)
		DEAL:
			draw_rect(Rect2(c + Vector2(-82, -122), Vector2(172, 250)), INK); draw_rect(Rect2(c + Vector2(-90, -130), Vector2(172, 250)), PAPER)
			for i in 11: draw_rect(Rect2(c + Vector2(-72, -108 + i * 15), Vector2(136 - 37 * (i * 7 % 4) / 3.0, 5)), GREY)
			if agreed: draw_circle(c + Vector2(42, 84), 26, ORANGE); draw_circle(c + Vector2(42, 84), 17, Color("#a8401c"))
			else: draw_rect(Rect2(c + Vector2(-72, 92), Vector2(136, 3)), DARK)

## MODE 4, en points de px. k : ce qu'on en a déjà copié ; lids : 0 sans yeux, 1 grands ouverts.
func _orb(c: Vector2, px: float, k: float, lids: float, look: Vector2) -> void:
	for y in range(-8, 9): for x in range(-8, 9):
		var d := Vector2(x, y).length()
		if d > 8.3 or fposmod(sin(x * 12.99 + y * 78.23) * 437.5, 1.0) >= k * 1.001: continue
		var b := Vector2(x + 2.5, y + 3).length()
		draw_rect(Rect2(c + (Vector2(x, y) - Vector2(.5, .5)) * px, Vector2(px, px) * 1.02), Color("#0b3fc4") if d > 7.4 else Color("#8fe0ff") if b < 2.2 else Color("#28b9ff") if b < 5 else Color("#0f66fa"))
	if lids <= 0: return
	for s: float in [-2.9, 2.9]:
		var h := maxf(.8, 4.6 * lids)
		draw_rect(Rect2(c + (Vector2(s - .9, -1.2 - h / 2) + look * Vector2(1.6, 1.2) * float(lids > .5)) * px, Vector2(1.8, h) * px), Color.WHITE if lids > .2 else INK)    # fermés : un trait sombre, le blanc se perdait dans son reflet
