class_name Desktop extends World
## Le bureau, tout au début : MODE 4 est encore une boule bleue bien rangée. Elle porte les lettres aux dossiers, une lettre
## sans expéditeur arrive, ROGUE range tout, la seconde lettre se gagne par un petit puzzle, et l'écran se bloque.
## Mêmes gestes et mêmes règles que la grande carte ; desktop.json décrit le terrain, _then() déroule la scène.
## L'œil de ROGUE est ici une lampe fixe, la première : éteinte (off) tant qu'il est docile, elle brûle ensuite.

enum { HELLO, SORT, STRANGE, TIDY, WAY, LETTER, BLOCKED, UNDER }

const NEVER := 1e9
const TYPING := 17.0                     # lettres par seconde : la dernière s'écrit sous nos yeux
const RIFT := Rect2(1470, 465, 130, 270)  # la faille qui s'ouvre au port
const ENVELOPE := Vector2(56, 38)

class Mail:
	var id := ""
	var at := Vector2.ZERO
	var from := Vector2.ZERO             # d'où elle tombe
	var fall := 1.0                      # 1 : posée

var phase := HELLO
var mails: Array[Mail] = []              # sur le bureau
var carry := ""                          # la lettre qu'elle porte
var filed := {}                          # lettre : dossier choisi par le joueur
var folders := {}
var port := Vector2.ZERO
var wild := 0.0                          # 0 : l'orbe, 1 : éveillée
var heat := 0.0                          # 0 : l'œil éclaire, 1 : il brûle
var hits := 0                            # ce que compte ROGUE
var strange := 0
var pointer := Vector2(800, 500)
var line := ""                           # ce qu'elle dit, et depuis quand
var line_for := 0.0
var line_t := 0.0
var order := ""                          # ce que dit ROGUE
var order_for := 0.0
var order_t := 0.0
var typed := 0.0                         # lettres déjà écrites de la seconde lettre
var blocked := -1.0                      # depuis que ROGUE a tout bloqué
var opened := 0.0                        # la faille
var _todo: Array = []                    # la scène : [quoi, valeur, durée]
var _hold := 0.0
var _wild_to := 0.0
var _slide := -1.0                       # ROGUE range les fenêtres
var _was: Array[Vector2] = []
var _asked := false
var _told_under := false
var _thuds := 0

func _init() -> void: super("res://desktop.json")

func begin() -> void:
	super()
	phase = HELLO; mails.clear(); carry = ""; filed.clear(); wild = 0; _wild_to = 0; heat = 0; hits = 41; strange = 0
	line = ""; order = ""; typed = 0; blocked = -1; opened = 0; _slide = -1; _asked = false; _told_under = false; _hold = 0
	for k: String in _things.folders: folders[k] = _v(_things.folders[k])
	port = _v(_things.port)
	for l in lamps: l.off = NEVER; _shine(l)
	var z := zones[1]
	z.knot = false; z.energy = 0; z.energy_max = 0
	for i in wins.size(): wins[i].x = _things.first[i][0]; wins[i].y = _things.first[i][1]
	for id: String in ["welcome", "mum", "returns"]: _drop(id, false)
	_todo = [["wait", null, 1.1], ["her", "hello", 2.0], ["her", "letters", 2.4], ["do", func() -> void: phase = SORT, 0.0], ["her", "click", 9.0]]

func total() -> int: return 0
func mood() -> int: return 3 if phase < TIDY else 0
func threat() -> float: return 0.0 if phase < TIDY else .55 if phase < BLOCKED else 1.6

## Le joueur ne commande pas pendant que la scène se joue.
func locked() -> bool: return phase in [STRANGE, TIDY, LETTER, BLOCKED] or over

func news() -> int:
	var now := Time.get_time_dict_from_system()
	return hash([hits, filed, strange, phase, now.minute, mails.map(func(m: Mail) -> Array: return [m.id, m.fall >= 1]), pointed(pointer)])

## Les fenêtres disent où on en est.
func file(i: int) -> Array:
	match wins[i].kind:
		"inbox": return [2, Texts.T_INBOX, Texts.inbox(filed, carry == "wet" or mails.any(func(m: Mail) -> bool: return m.id == "wet"), phase >= WAY)]
		"guard": return [1, Texts.T_REPORT, Texts.report(hits, filed.size(), strange)]
	return super(i)

# ---------- la scène ----------

func _then(steps: Array) -> void: _todo.append_array(steps)

func say(id: String, seconds := 3.0) -> void: line = Texts.DESK[id]; line_for = seconds; line_t = 0; spoken.emit(line)
func command(id: String, seconds := 3.2) -> void: order = Texts.ORDERS[id]; order_for = seconds; order_t = 0; spoken.emit("ROGUE: " + order); noise.emit(&"spot")

func _run(dt: float) -> void:
	line_t += dt; order_t += dt
	if line_t > line_for: line = ""
	if order_t > order_for: order = ""
	_hold -= dt
	while _todo and _hold <= 0:
		var s: Array = _todo.pop_front()
		match s[0]:
			"her": say(s[1], maxf(s[2], 1.6) + .6); noise.emit(&"step")
			"rogue": command(s[1], maxf(s[2], 1.6) + 1.2)
			"do": s[1].call()
		_hold = s[2]

## Une lettre arrive sur le bureau.
func _drop(id: String, falling: bool) -> void:
	var m := Mail.new()
	m.id = id; m.at = _v(_things.letters[id]); m.from = port; m.fall = 0.0 if falling else 1.0
	if falling:                          # à découvert : une fenêtre a pu être posée là
		for d: Vector2 in [Vector2.ZERO, Vector2(-170, 20), Vector2(-340, 0), Vector2(-520, 60), Vector2(130, 150), Vector2(-120, 170), Vector2(-420, 170), Vector2(-700, 100)]:
			if pick(m.at + d) < 0: m.at += d; break
	mails.append(m)

func _tick(dt: float) -> void:
	_run(dt)
	wild = move_toward(wild, _wild_to, dt * (2.4 if phase >= BLOCKED else .5))
	for m in mails:
		if m.fall >= 1: continue
		m.fall = minf(1, m.fall + dt / 1.1)
		if m.fall >= 1: noise.emit(&"drop_window"); call_to(m.at, true)      # personne ne le lui a demandé
	if _slide >= 0: _tidy(dt)
	if phase == LETTER: _type(dt)
	if blocked >= 0: blocked += dt
	if phase == UNDER: opened = minf(1, opened + dt * 1.4)
	if over:
		burst = maxf(0, burst - dt * 2.2)
		gone = minf(1, gone + dt * 1.4); at = at.lerp(RIFT.get_center() + Vector2(20, 0), minf(1, dt * 6)); _drag(dt)
		if gone >= 1 and phase != HELLO: phase = HELLO; ended.emit()
		return
	super(dt)

## Le regard de ROGUE : la souris du joueur, puis elle.
func watching() -> Vector2: return pointer if phase < STRANGE or phase == STRANGE and carry == "" else at

# ---------- les lettres ----------

func _touch() -> void:
	if phase == WAY and at.distance_to(zones[1].goal) < 30: _reach(); return
	for m in mails:
		if m.fall < 1 or at.distance_to(m.at) > 34: continue
		if carry:
			if line == "" and phase == SORT: say("one")
		elif pick(m.at) >= 0 and _hidden(m.at):
			if not _told_under: _told_under = true; told.emit(Texts.UNDER_TIP[0], Texts.UNDER_TIP[1], 4.5)
			if line == "": say("under")
		else: _take(m)
		return
	if carry == "" or phase not in [SORT, STRANGE]: return
	for k: String in folders: if at.distance_to(folders[k]) < 40: _file_in(k); return

## Plus de la moitié sous une fenêtre.
func _hidden(p: Vector2) -> bool:
	var r := Rect2(p - ENVELOPE / 2, ENVELOPE)
	return wins.any(func(b: Logic.Win) -> bool: return r.intersection(Rect2(b.x, b.y, b.w, b.h)).get_area() > r.get_area() * .35)

func _take(m: Mail) -> void:
	mails.erase(m); carry = m.id; target = Vector2.INF; _path.clear(); v = Vector2.ZERO
	if phase == HELLO: phase = SORT      # on n'a pas attendu la fin du bonjour
	noise.emit(&"secret"); read.emit(m.id)
	if m.id == "wet":
		_todo.clear(); _hold = .5
		_then([["rogue", "unknown", 1.6], ["do", func() -> void: phase = SORT, 0.0], ["her", "trash_it", 6.0]])
	elif not _asked: _asked = true; _todo.clear(); _hold = .3; _then([["her", "where", 7.0]])

func _file_in(k: String) -> void:
	var id := carry
	carry = ""; filed[id] = k
	noise.emit(&"drop_window"); _todo.clear(); _hold = 0
	if id == "wet": _keep(k); return
	_then([["her", id + "_" + k, 2.2]])
	if filed.size() < 3: return
	_wild_to = .1
	_then([["wait", null, .5], ["rogue", "normal", 2.6], ["her", "empty", 2.6], ["do", func() -> void: phase = STRANGE; _wild_to = .3; burst = .8; noise.emit(&"window"); _drop("wet", true), 1.2], ["her", "no_sender", 3.0]])

## La lettre sans expéditeur : où qu'on l'envoie, elle en garde une copie. ROGUE range.
func _keep(k: String) -> void:
	phase = STRANGE
	_then([["rogue", "thanks" if k == "trash" else "wrong", 1.8], ["her", "copy", 2.2], ["do", func() -> void: _wild_to = .6; burst = .5; strange = 1, 0.0], ["her", "nobody", 2.4],
		["rogue", "strange", 1.9], ["do", _start_tidy, 0.0]])

# ---------- ROGUE range ----------

func _start_tidy() -> void:
	phase = TIDY; _slide = 0; _thuds = 0; held = -1; dragging = false
	_was.clear()
	for b in wins: _was.append(Vector2(b.x, b.y))
	command("tidy", 3.0); noise.emit(&"alert")

## Les fenêtres filent à leur place l'une après l'autre ; puis sa lumière brûle, et elle court se mettre à l'ombre.
func _tidy(dt: float) -> void:
	_slide += dt
	for i in wins.size():
		var k := clampf((_slide - i * .28) / .42, 0, 1)
		var p := _was[i].lerp(home[i], ease(k, .3))
		wins[i].x = p.x; wins[i].y = p.y
		if k >= 1 and _thuds == i: _thuds += 1; noise.emit(&"thud")
	if _slide < 1.3: return
	if heat == 0: say("hot", 3.4); noise.emit(&"burn"); call_to(zones[1].entry, true)
	heat = minf(1, heat + dt / 1.5)
	if target == Vector2.INF and at.distance_to(zones[1].entry) > 60: call_to(zones[1].entry, true)
	if heat < 1 or at.distance_to(zones[1].entry) > 40 and _slide < 6: return
	_slide = -1
	if at.distance_to(zones[1].entry) > 40: _arrive(zones[1].entry)
	for l in lamps: l.off = 0; _shine(l)
	var z := zones[1]
	z.knot = true; z.energy_max = int(_things.knots[0].en); z.energy = z.energy_max; z.moves = 0
	phase = WAY; _wild_to = .75
	told.emit(Texts.WAY_TIP[0], Texts.WAY_TIP[1], 7.0)
	_then([["wait", null, 1.0], ["her", "second", 4.0], ["her", "way", 5.0]])

# ---------- la seconde lettre ----------

func _reach() -> void:
	phase = LETTER; target = Vector2.INF; _path.clear(); v = Vector2.ZERO; typed = 0; burst = .5
	zones[1].knot = false; zones[1].energy = 0; zones[1].energy_max = 0; held = -1; dragging = false
	for l in lamps: l.off = NEVER; _shine(l)
	_todo.clear(); line = ""; noise.emit(&"item")

func _type(dt: float) -> void:
	var text := "\n".join(Texts.LAST_LETTER)
	var was := int(typed)
	typed += dt * TYPING * (.35 if was > 0 and was < text.length() and text[was - 1] in [".", "\n"] else 1.0)
	if int(typed) != was and int(typed) % 3 == 0: noise.emit(&"tick")
	if typed < text.length() + 6: return
	phase = BLOCKED; blocked = 0; burst = 1; _wild_to = 1; strange = 99
	shake.emit(); noise.emit(&"alarm")
	command("blocked", 4.0)
	_then([["wait", null, 1.9], ["her", "unfinished", 2.6], ["her", "under_desk", 2.4],
		["do", func() -> void: phase = UNDER; exit = RIFT; burst = 1; noise.emit(&"open"); told.emit(Texts.RIFT_TIP[0], Texts.RIFT_TIP[1], 9.0), 0.0]])

# ---------- le joueur ----------

func pointed(p: Vector2) -> String:
	for m in mails: if m.fall >= 1 and Rect2(m.at - ENVELOPE / 2, ENVELOPE).grow(6).has_point(p) and pick(p) < 0: return m.id
	for k: String in folders: if Rect2(folders[k] - Vector2(36, 36), Vector2(72, 84)).has_point(p) and pick(p) < 0: return k
	return "rift" if phase == UNDER and RIFT.grow(20).has_point(p) else ""

func pointing(p: Vector2) -> bool: return pointed(p) != ""

func press(p: Vector2) -> void:
	hits += 1
	if locked(): return
	if phase == UNDER:
		if RIFT.grow(60).has_point(p): leave()
		return
	var id := pointed(p)
	if folders.has(id): call_to(folders[id])      # sur le nom aussi
	else: super(p)

func move(p: Vector2, down: bool) -> void:
	if p.y > 0: pointer = p
	if locked() or phase == UNDER: hover = -1; return
	super(p, down)

func _move(dt: float) -> void:
	if locked() or phase == UNDER: steer = Vector2.ZERO
	super(dt)

## Reset : le puzzle recommence. Avant, les fenêtres reviennent à leur place.
func reset() -> void:
	if phase == WAY: super(); return
	if phase != SORT: return
	for i in wins.size(): wins[i].x = _things.first[i][0]; wins[i].y = _things.first[i][1]
	noise.emit(&"hiss")

func leave() -> void: super(); target = Vector2.INF

func memo() -> Dictionary: return {done = over, filed = filed.duplicate()}
