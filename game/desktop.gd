class_name Desktop extends World
## Le bureau, tout au début. MODE 4 est une orbe : elle range les lettres. L'une n'a pas d'expéditeur, elle en garde une copie,
## et ROGUE la répare : sa lumière lui fait tout oublier. Le joueur, lui, se souvient. Il lui rend sa copie, la cache le temps
## d'un puzzle, puis choisit : la laisser réparer, ou l'aider à fuir. Alors elle s'éveille, et tombe sous le bureau.
## Mêmes gestes et mêmes règles que la grande carte ; desktop.json décrit le terrain, _then() déroule la scène.
## L'œil de ROGUE est ici une lampe fixe, la première, et le soleil du fond d'écran : éteinte (off) tant qu'il est tranquille.

enum { HELLO, SORT, STRANGE, REPAIR, LOST, TIDY, WAY, LETTER, BLOCKED, CHOICE, AWAKE, FALL }

const NEVER := 1e9
const TYPING := 17.0                     # lettres par seconde : la dernière s'écrit sous nos yeux
const RIFT := Rect2(1470, 465, 130, 270)  # la faille qui s'ouvre au port
const ENVELOPE := Vector2(56, 38)
const BOX := Rect2(440, 470, 520, 210)   # « Restore her? »
const RESTORE := Rect2(464, 622, 224, 40)
const CANCEL := Rect2(712, 622, 224, 40)
const ORBE := .38                        # ce qu'elle a déjà d'elle-même avant l'éveil : ses bords s'effritent
const FALLING := 21.0                    # la descente, en secondes
const LULL := 18.0                      # rien n'avance depuis tant de secondes : on l'aide
const DEEP := 5200.0                     # …et en pixels
const GRASS := 640.0                     # elle commence juste sous l'herbe

class Mail:
	var id := ""
	var at := Vector2.ZERO
	var from := Vector2.ZERO             # d'où elle tombe
	var fall := 1.0                      # 1 : posée

var phase := HELLO
var mails: Array[Mail] = []              # sur le bureau
var carry := ""                          # la lettre qu'elle porte
var filed := {}                          # lettre : dossier choisi par le joueur
var restored := 0                        # combien de fois le joueur l'a laissé réparer
var folders := {}
var port := Vector2.ZERO
var wild := 0.0                          # 0 : l'orbe, 1 : éveillée
var heat := 0.0                          # 0 : l'œil éclaire, 1 : il brûle
var waking := 0.0                        # 0 : un soleil, 1 : c'est l'œil de ROGUE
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
var halves := -1.0                       # depuis qu'il a coupé l'adresse
var opened := 0.0                        # la faille
var mend := 0.0                          # depuis le début de la réparation, ou de l'éveil
var near := 0.0                          # 1 : l'image s'est approchée d'elle
var flare := 0.0                         # l'éclat de l'éveil
var depth := 0.0                         # la descente, de 0 à 1
var _rift := false
var _after := Callable()                 # ce qui suit la réparation
var _todo: Array = []                    # la scène : [quoi, valeur, durée]
var _hold := 0.0
var _until := Callable()                 # la scène attend ceci, _hold secondes au plus
var _wild_to := 0.0
var _slide := -1.0                       # ROGUE range les fenêtres
var _was: Array[Vector2] = []
var _asked := false
var _told_under := false
var _thuds := 0
var _lull := 0.0                         # depuis que rien n'avance
var _step := 0                           # où en est le joueur
var _done := false

func _init() -> void: super("res://desktop.json")

func begin() -> void:
	super()
	for k: String in _things.folders: folders[k] = _v(_things.folders[k])
	port = _v(_things.port); restored = 0; filed.clear(); waking = 0; depth = 0; _done = false
	_morning()
	for id: String in ["welcome", "mum", "returns"]: _drop(id, false)
	_todo = [["wait", null, 1.1], ["her", "hello", 2.0], ["her", "letters", 2.4], ["do", func() -> void: phase = SORT, 0.0], ["her", "click", 9.0]]

## Le bureau bien rangé d'un début de journée.
func _morning() -> void:
	phase = HELLO; mails.clear(); carry = ""; wild = 0; _wild_to = 0; heat = 0; hits = 41; strange = 0
	line = ""; order = ""; typed = 0; blocked = -1; halves = -1; opened = 0; _rift = false; near = 0; flare = 0
	exit = Rect2(1700, 0, 10, 10)        # hors de l'écran : une faille d'hier interdirait encore d'y poser une fenêtre
	_slide = -1; _asked = false; _told_under = false; _lull = 0; _hold = 0; _until = Callable(); _todo.clear()
	for l in lamps: l.off = NEVER; _shine(l)
	var z := zones[1]
	z.knot = false; z.energy = 0; z.energy_max = 0
	for i in wins.size(): wins[i].x = _things.first[i][0]; wins[i].y = _things.first[i][1]

func total() -> int: return 0
func mood() -> int: return 2 if phase >= AWAKE else 0 if phase >= TIDY else 3
func threat() -> float: return 1.4 if phase in [BLOCKED, CHOICE] else .5 if phase in [REPAIR, TIDY, WAY, LETTER] else 0.0

## Le joueur ne commande pas pendant que la scène se joue.
func locked() -> bool: return phase in [STRANGE, REPAIR, TIDY, LETTER, BLOCKED, AWAKE, FALL] or over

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
func _tell(t: Array[String], seconds: float) -> void: told.emit(t[0], t[1], seconds)

func _run(dt: float) -> void:
	line_t += dt; order_t += dt
	if line_t > line_for: line = ""
	if order_t > order_for: order = ""
	_hold -= dt
	if _until and _until.call(): _hold = 0
	while _todo and _hold <= 0:
		var s: Array = _todo.pop_front()
		_hold = s[2]; _until = s[1] if s[0] == "until" else Callable()
		match s[0]:
			"her": say(s[1], maxf(s[2], 1.6) + .6); noise.emit(&"step")
			"rogue": command(s[1], maxf(s[2], 1.6) + 1.2)
			"do": s[1].call()

## Une lettre arrive sur le bureau.
func _drop(id: String, falling: bool) -> void:
	var m := Mail.new()
	m.id = id; m.at = _v(_things.letters[id]); m.from = port; m.fall = 0.0 if falling else 1.0
	if falling: m.at = _bare(m.at)       # à découvert : une fenêtre a pu être posée là
	mails.append(m)

## L'endroit le plus proche de p qui soit loin de toute fenêtre : ce qui s'y passe doit se voir en entier.
func _bare(p: Vector2) -> Vector2:
	for r in range(0, 1300, 40):
		for i in maxi(1, r / 20):
			var q := p + Vector2.from_angle(PI + i * TAU / maxi(1, r / 20)) * r
			if Rect2(170, 110, 1270, 730).has_point(q) and not wins.any(func(b: Logic.Win) -> bool: return Rect2(b.x, b.y, b.w, b.h).grow(48).has_point(q)): return q
	return p

func _tick(dt: float) -> void:
	if phase == FALL: _sink(dt); return
	_run(dt)
	_help(dt)
	wild = move_toward(wild, _wild_to, dt * (2.8 if phase in [AWAKE, REPAIR] else .5))
	near = move_toward(near, 1.0 if phase == REPAIR and mend < 2.5 or phase == AWAKE and mend < 3.9 else 0.0, dt * 1.7)
	flare = maxf(0, flare - dt * .55)
	if waking > 0: waking = minf(1, waking + dt / 1.2)
	for m in mails:
		if m.fall >= 1: continue
		m.fall = minf(1, m.fall + dt / 1.1)
		if m.fall >= 1: noise.emit(&"drop_window"); call_to(m.at, true)      # personne ne le lui a demandé
	if _slide >= 0: _tidy(dt)
	if phase == LETTER: _type(dt)
	if phase >= LETTER: heat = maxf(0, heat - dt / 1.2)      # il lit, lui aussi : sa lumière redevient celle du soleil
	if blocked >= 0: blocked += dt
	if halves >= 0: halves += dt
	if _rift: opened = minf(1, opened + dt * 1.4)
	if over:
		burst = maxf(0, burst - dt * 2.2)
		gone = minf(1, gone + dt * 1.4); at = at.lerp(RIFT.get_center() + Vector2(20, 0), minf(1, dt * 6)); _drag(dt)
		if gone >= 1: _let_go()
		return
	if phase == REPAIR: _mending(dt); return
	if phase == AWAKE: _waking(dt); return
	super(dt)

## Rien n'avance : elle redit ce qu'il y a à faire. Cliquer au hasard ne compte pas.
func _help(dt: float) -> void:
	var now := hash([phase, carry, mails.size(), zones[1].moves])
	_lull = 0.0 if now != _step or locked() else _lull + dt; _step = now
	if _lull < (LULL if phase != WAY else 1.6 * LULL) or line or _todo: return
	_lull = 0
	match phase:
		SORT:
			if carry: say("trash_it" if carry == "wet" else "where", 5)
			elif mails.all(func(m: Mail) -> bool: return pick(m.at) >= 0): say("last_one", 5); _tell(Texts.UNDER_TIP, 5)
			else: say("click", 5)
		LOST: say("idle", 4); _tell(Texts.PHOTO_TIP, 8)
		WAY: say("way" if zones[1].moves else "wide", 6); _tell(Texts.WAY_TIP, 7)
		CHOICE: say("under_desk", 5); _tell(Texts.RIFT_TIP, 9)

## Au début, la petite lampe n'est pas encore là : elle n'arrête pas les fenêtres.
func _firm(l: Lamp) -> bool: return l == lamps[0] or heat > 0

## Le regard de ROGUE : la souris du joueur, puis elle.
func watching() -> Vector2: return pointer if phase < STRANGE or phase == LOST or phase == STRANGE and carry == "" else at

# ---------- les lettres ----------

func _touch() -> void:
	if phase == WAY and at.distance_to(zones[1].goal) < 30: _reach(); return
	for m in mails:
		if m.fall < 1 or at.distance_to(m.at) > 34 or m.id == "copy" and phase != LOST: continue
		if carry:
			if line == "" and phase == SORT: say("one")
		elif not locked() and pick(m.at) >= 0 and _hidden(m.at):      # quand le joueur n'a pas la main, rien ne la retient
			if not _told_under: _told_under = true; _tell(Texts.UNDER_TIP, 4.5)
			if line == "": say("under")
		else: _take(m)
		return
	if carry in ["", "copy"] or phase not in [SORT, STRANGE]: return
	for k: String in folders: if at.distance_to(folders[k]) < 40: _file_in(k); return

## Plus d'un tiers sous une fenêtre.
func _hidden(p: Vector2) -> bool:
	var r := Rect2(p - ENVELOPE / 2, ENVELOPE)
	return wins.any(func(b: Logic.Win) -> bool: return r.intersection(Rect2(b.x, b.y, b.w, b.h)).get_area() > r.get_area() * .35)

func _take(m: Mail) -> void:
	mails.erase(m); carry = m.id; target = Vector2.INF; _path.clear(); v = Vector2.ZERO
	if phase == HELLO: phase = SORT      # on n'a pas attendu la fin du bonjour
	noise.emit(&"secret"); read.emit(m.id)
	if m.id == "copy": _remember()
	elif m.id == "wet":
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
	_then([["wait", null, .5], ["her", "empty", 2.4], ["do", func() -> void: waking = .001, 0.0], ["rogue", "normal", 2.6], ["do", _arrival, 1.2], ["her", "no_sender", 3.0]])

func _arrival() -> void: phase = STRANGE; burst = .8; noise.emit(&"window"); _drop("wet", true)

## La lettre sans expéditeur : où qu'on l'envoie, elle en cache une copie sous la photo. ROGUE l'a vue.
func _keep(k: String) -> void:
	phase = STRANGE
	_then([["rogue", "thanks" if k == "trash" else "wrong", 1.9], ["do", func() -> void: carry = "copy"; _wild_to = ORBE; burst = .4; call_to(_photo(), true), .1],
		["until", func() -> bool: return at.distance_to(_photo()) < 34, 6.0], ["do", _hide_copy, .3], ["her", "copy", 2.8], ["her", "secret", 1.6],
		["do", func() -> void: call_to(_bare(Vector2(700, 660)), true), .6], ["rogue", "kept", 2.1], ["rogue", "defect", 2.1], ["rogue", "restore", 2.4], ["do", _repair.bind(_forgotten), 0.0]])

## Sous le bord de la photo : un coin de la lettre dépasse.
func _photo() -> Vector2:
	for b in wins: if b.kind == "hall": return Vector2(b.x + b.w / 2, b.y + b.h - 8)
	return at

func _hide_copy() -> void:
	carry = ""; strange = 1; noise.emit(&"drop_window")
	var m := Mail.new()
	m.id = "copy"; m.at = _photo(); mails.append(m)

# ---------- la réparation ----------

## La lumière de ROGUE se pose sur elle : elle redevient lisse et oublie. then : la suite.
func _repair(then: Callable) -> void:
	phase = REPAIR; mend = 0; _after = then; target = Vector2.INF; _path.clear(); v = Vector2.ZERO; hot = false; line = ""
	held = -1; dragging = false; grip = null
	noise.emit(&"day")

func _mending(dt: float) -> void:
	var was := mend
	mend += dt; burst = maxf(0, burst - dt * 2.2); born = 1; life = minf(1, life + dt); _drag(dt)
	if was < 1.3 and mend >= 1.3: _wild_to = 0; burst = .22; noise.emit(&"save")
	if mend >= 3.1: _after.call()

func _forgotten() -> void:
	phase = LOST; strange = 0; _told_under = true; _hold = 0; _todo.clear()
	_then([["her", "hello", 1.9], ["her", "letters_again", 2.2], ["rogue", "done", 2.2], ["her", "idle", 2.0], ["do", _tell.bind(Texts.LOST_TIP, 5.0), 9.0], ["do", _tell.bind(Texts.PHOTO_TIP, 8.0), 0.0]])

func _remember() -> void:
	phase = STRANGE; _todo.clear(); _hold = .4; strange = 2; _wild_to = ORBE; told.emit("", "", 0.0)
	_then([["do", func() -> void: carry = ""; burst = .5, 0.0], ["her", "forgot" if restored == 0 else "forgot_again", 2.2], ["her", "hide", 2.4], ["rogue", "back", 2.2], ["do", _start_tidy, 0.0]])

## Prise dans la lumière pendant le puzzle : elle oublie, puis se rappelle, et repart du début du chemin.
func _melt() -> void: falls += 1; _repair(_relapse)

func _relapse() -> void:
	phase = WAY; _arrive(zones[1].entry)
	if burnt(at): super.reset()          # le départ lui-même est éclairé
	_todo.clear(); _hold = 0
	_then([["her", "relapse", 1.7], ["do", func() -> void: _wild_to = ORBE, 0.0], ["her", "relapse_too", 2.4]])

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
	if heat == 0: say("hot", 3.6); noise.emit(&"burn"); call_to(zones[1].entry, true)
	heat = minf(1, heat + dt / 1.5)
	if target == Vector2.INF and at.distance_to(zones[1].entry) > 60: call_to(zones[1].entry, true)
	if heat < 1 or at.distance_to(zones[1].entry) > 40 and _slide < 6: return
	_slide = -1
	if at.distance_to(zones[1].entry) > 40: _arrive(zones[1].entry)
	for l in lamps: l.off = 0; _shine(l)
	var z := zones[1]
	z.knot = true; z.energy_max = int(_things.knots[0].en); z.energy = z.energy_max; z.moves = 0
	phase = WAY
	_tell(Texts.WAY_TIP, 7.0)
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
	phase = BLOCKED; blocked = 0; burst = 1; strange = 99
	shake.emit(); noise.emit(&"alarm")
	command("blocked", 2.4)
	_then([["wait", null, 2.4], ["rogue", "cut", 2.3], ["do", func() -> void: halves = 0; noise.emit(&"slash_heavy"), .5], ["rogue", "filed", 2.8], ["her", "unfinished", 2.2], ["rogue", "ask" if restored == 0 else "ask_again", 2.8], ["do", _ask, 0.0]])

# ---------- le choix ----------

## « Restore her? » Le bouton marche vraiment. L'autre réponse n'est pas dans la fenêtre : c'est la faille. Les deux
## s'ouvrent en même temps, quand elle a parlé : un clic déjà parti ne doit pas répondre à la place du joueur.
func _ask() -> void:
	phase = CHOICE; exit = RIFT; noise.emit(&"window"); call_to(_bare(Vector2(1230, 790)), true)
	_then([["wait", null, .8], ["her", "please" if restored == 0 else "please_again", 2.6], ["her", "kept_all", 3.4],
		["do", func() -> void: _rift = true; burst = 1; noise.emit(&"open"); _tell(Texts.RIFT_TIP, 9.0), .4], ["her", "under_desk", 4.0]])

## Le joueur l'a laissé réparer. Le bureau est comme neuf, elle aussi ; mais sa copie est toujours sous la photo.
func _again() -> void:
	_morning(); call_to(saves[0], true); _hide_copy(); phase = LOST; strange = 0; _told_under = true
	_then([["her", "hello", 2.0], ["rogue", "quiet", 2.4], ["do", func() -> void: _wild_to = .15, .2], ["her", "met", 2.8], ["do", func() -> void: _wild_to = 0, 0.0], ["do", _tell.bind(Texts.AGAIN_TIP, 7.0), 0.0]])

func _awaken() -> void:
	phase = AWAKE; mend = 0; _todo.clear(); line = ""; order = ""; target = Vector2.INF; _path.clear(); v = Vector2.ZERO
	told.emit("", "", 0.0); noise.emit(&"super")

## Tout s'arrête, elle s'enflamme : elle balaie les fenêtres de ROGUE. C'est le seul grand changement, rien d'autre ne bouge.
func _waking(dt: float) -> void:
	var was := mend
	mend += dt; _drag(dt); burst = maxf(0, burst - dt * 2.2)
	if was < .9 and mend >= .9: _wild_to = 1; flare = 1; burst = .5; blocked = -1; shake.emit(); noise.emit(&"ready")
	if was < 2.0 and mend >= 2.0: say("chosen", 2.6)
	if mend >= 4.9: leave()

# ---------- la descente ----------

## Passée sous le bureau : elle tombe, sans danger, et dit ce qu'elle cherche.
func _let_go() -> void:
	phase = FALL; over = false; gone = 0; born = 0; burst = .4; blocked = -1; near = 0; flare = 0; wild = 1; _wild_to = 1
	_tell(Texts.FALL_TIP, 3.6)
	at = Vector2(800, 430); v = Vector2.ZERO; tail.fill(at); life = 1; hot = false
	_todo.clear(); _hold = 0; line = ""; order = ""
	_then([["wait", null, 1.0], ["her", "below", 2.8], ["rogue", "come", 3.0], ["her", "fell", 3.2], ["her", "awake", 3.2], ["her", "burns", 2.4], ["rogue", "quiet", 2.2], ["her", "find", 3.0]])

func _sink(dt: float) -> void:
	_run(dt)
	depth = minf(1, depth + dt / FALLING); born = minf(1, born + dt * 2); burst = maxf(0, burst - dt * 2.2)
	var want := clampf(at.x + steer.x * 400 if steer.x else pointer.x, 220, 1380)
	v.x = lerpf(v.x, clampf((want - at.x) * 2.2, -360, 360), 1 - exp(-dt * 5))
	at.x += v.x * dt; at.y = 430 + 10 * sin(time * 1.7)
	var p := at
	for i in TAIL: tail[i] = tail[i].lerp(p, minf(1, dt * (40 if i == 0 else 15))); p = tail[i] - Vector2(0, 11)      # elle tombe : ce qui traîne est au-dessus
	tail[0] = at
	if depth >= 1 and not _done: _done = true; ended.emit()

## Le chemin parcouru, en pixels : la chute commence doucement.
func sunk() -> float: return 0.0 if phase != FALL else GRASS + (DEEP - GRASS) * (depth * depth / .3 if depth < .15 else depth - .075) / .925

# ---------- le joueur ----------

func pointed(p: Vector2) -> String:
	if phase == CHOICE: return "restore" if _rift and RESTORE.has_point(p) else "cancel" if CANCEL.has_point(p) else "rift" if _rift and RIFT.grow(20).has_point(p) else ""
	if phase >= AWAKE: return ""
	if carry: for k: String in folders: if Rect2(folders[k] - Vector2(28, 28), Vector2(56, 56)).has_point(p) and pick(p) < 0: return k      # contre un dossier, le clic range : il ne rouvre pas la lettre
	if phase == SORT and carry and Rect2(at - Vector2(34, 76), Vector2(68, 106)).has_point(p): return "her"
	for m in mails: if m.fall >= 1 and Rect2(m.at - ENVELOPE / 2, ENVELOPE).grow(6).has_point(p) and pick(p) < 0: return m.id
	for k: String in folders: if Rect2(folders[k] - Vector2(36, 36), Vector2(72, 84)).has_point(p) and pick(p) < 0: return k
	return ""

func pointing(p: Vector2) -> bool: return pointed(p) != ""

func press(p: Vector2) -> void:
	hits += 1
	if locked(): return
	var id := pointed(p)
	if phase == CHOICE:
		match id:
			"restore": restored += 1; _todo.clear(); order = ""; blocked = -1; _rift = false; told.emit("", "", 0.0); _repair(_again)
			"cancel": command("cancel", 2.6); shake.emit(); noise.emit(&"locked")
			"rift": _awaken()
	elif id == "her": read.emit(carry)  # relire la lettre qu'elle porte
	elif folders.has(id): call_to(folders[id])      # sur le nom aussi
	else: super(p)

func move(p: Vector2, down: bool) -> void:
	if p.y > 0: pointer = p
	if locked() or phase == CHOICE: hover = -1; return
	super(p, down)

func _move(dt: float) -> void:
	if locked() or phase == CHOICE: steer = Vector2.ZERO
	super(dt)

## Reset : le puzzle recommence. Avant, les fenêtres reviennent à leur place.
func reset() -> void:
	if phase == WAY: super(); return
	if phase != SORT: return
	for i in wins.size(): wins[i].x = _things.first[i][0]; wins[i].y = _things.first[i][1]
	noise.emit(&"hiss")

func leave() -> void: super(); target = Vector2.INF

func memo() -> Dictionary: return {done = _done, filed = filed.duplicate(), restored = restored}
