class_name Desktop extends World
## Le bureau, tout au début. MODE 4 est une orbe : elle range les lettres. L'une n'a pas d'expéditeur, elle en garde une copie,
## et ROGUE la répare : sa lumière lui fait tout oublier. Le joueur, lui, se souvient. Il lui rend sa copie, la cache le temps
## d'un puzzle, puis choisit : la laisser réparer, ou l'aider à fuir. Alors elle s'éveille, et saute dans la corbeille.
## Mêmes gestes et mêmes règles que la grande carte ; desktop.json décrit le terrain, _then() déroule la scène.
## L'œil de ROGUE est ici une lampe fixe, la première, et le soleil du fond d'écran : éteinte (off) tant qu'il est tranquille.

enum { HELLO, SORT, STRANGE, REPAIR, LOST, TIDY, WAY, LETTER, BLOCKED, CHOICE, AWAKE, FLEE, BEHIND, CHASE, FALL }

const NEVER := 1e9
const TYPING := 17.0                     # lettres par seconde : la dernière s'écrit sous nos yeux
const HOLE := Vector2(60, 386)            # le trou de la corbeille : la sortie
const AJAR := .25                        # entrouverte, elle l'attend
const ENVELOPE := Vector2(56, 38)
const BOX := Rect2(440, 470, 520, 210)   # « Restore her? »
const RESTORE := Rect2(464, 622, 224, 40)
const CANCEL := Rect2(712, 622, 224, 40)
const ORBE := .38                        # ce qu'elle a déjà d'elle-même avant l'éveil : ses bords s'effritent
const LULL := 18.0                      # rien n'avance depuis tant de secondes : on l'aide
const PLUG := Vector2(330, 150)           # la fenêtre qu'il jette sur la corbeille
const PLUG_AT := Vector2(14, 308)
const ASIDE := 430.0                     # la souris est assez loin de la photo : l'œil regarde ailleurs
const COPYING := 3.4                     # le temps d'écrire sa copie
const FOUND := 4.0                       # dans le puits : l'œil l'a trouvée, puis il passe par le trou
const BREAKS := 4.9
const SCENE := 3.4                       # la petite scène d'une lettre rangée
const HIDES := 2.2                       # jeté, le cœur de Mum met ce temps à la rejoindre
const UNSURE := 4.4                       # elle hésite avant de ranger your_return.eml
const YIELDS := 3.5                      # puis elle obéit

class Plug:
	var at := Vector2.ZERO
	var fall := 0.0                      # 1 : posée
	var text := ""

class Mail:
	var id := ""
	var at := Vector2.ZERO
	var from := Vector2.ZERO             # d'où elle tombe
	var fall := 1.0                      # 1 : posée

var phase := HELLO
var stage := 0                           # où reprendre si l'on éteint : 0 les lettres, 1 oubliée, 2 le puzzle, 3 la lettre, 4 le choix, 5 la fuite, 6 la poursuite, 7 la chute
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
var mend := 0.0                          # depuis le début de la réparation, ou de l'éveil
var near := 0.0                          # 1 : l'image s'est approchée d'elle
var flare := 0.0                         # l'éclat de l'éveil
var depth := 0.0                         # la chute, de 0 à 1
var bin := 0.0                           # la corbeille : 1, grande ouverte
var thrown := -1.0                       # depuis qu'une lettre y tombe
var act := {}                            # la scène de la lettre qu'on vient de ranger : id, k (le dossier), t
var unsure := -1.0                        # depuis qu'elle hésite, et devant quel dossier
var _before := ""
var glance := -1.0                       # depuis que l'œil l'a regardée
var copied := -1.0                       # sa copie : 1, écrite
var chase: Chase                         # la poursuite ; _round, où la reprendre
var since := 0.0                         # depuis le début du moment en cours, passé derrière l'écran
var behind := 0.0                        # 1 : on regarde encore en arrière, vers le trou
var hurry := false                       # une touche tenue : la chute passe plus vite
var land := Vector2(800, 430)            # où elle arrive à l'écran, dans la forêt
var _round := 0
var _bin_to := 0.0
var offered := false                     # « Restore » s'allume, et la corbeille s'ouvre
var plugs: Array[Plug] = []              # ses fenêtres sur la corbeille ; la dernière est dessus
var _pull: Plug                          # celle que le joueur tire, et par où
var _by := Vector2.ZERO
var _begged := false                     # il a demandé qu'on lâche sa fenêtre
var _hinted := {}                        # parties de la poursuite déjà expliquées
var _cleared := 0.0                      # depuis que la corbeille est dégagée
var _steered := false                    # il a touché au clavier, dans le puits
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
	port = _v(_things.port); restored = 0; filed.clear(); waking = 0; _done = false; stage = 0; _round = 0
	_morning()
	for id: String in ["welcome", "mum", "returns"]: _drop(id, false)
	_todo = [["wait", null, 1.1], ["her", "hello", 2.0], ["her", "letters", 2.4], ["do", func() -> void: phase = SORT, 0.0], ["her", "click", 9.0]]

## Le bureau bien rangé d'un début de journée.
func _morning() -> void:
	phase = HELLO; mails.clear(); carry = ""; wild = 0; _wild_to = 0; heat = 0; hits = 41; strange = 0
	line = ""; order = ""; typed = 0; blocked = -1; halves = -1; offered = false; near = 0; flare = 0; plugs.clear(); _pull = null
	bin = 0; _bin_to = 0; thrown = -1; glance = -1; copied = -1; act = {}; unsure = -1
	depth = 0; since = 0; behind = 0; hurry = false
	exit = Rect2(1700, 0, 10, 10)        # hors de l'écran : ici, rien ne sort par là
	_slide = -1; _asked = false; _told_under = false; _lull = 0; _hold = 0; _until = Callable(); _todo.clear()
	for l in lamps: l.off = NEVER; _shine(l)
	var z := zones[1]
	z.knot = false; z.energy = 0; z.energy_max = 0
	for i in wins.size(): wins[i].x = _things.first[i][0]; wins[i].y = _things.first[i][1]

func total() -> int: return 0
func mood() -> int: return 2 if phase >= AWAKE else 0 if phase >= TIDY else 3
func threat() -> float: return 2.3 if phase in [BLOCKED, CHOICE, AWAKE, FLEE, BEHIND, CHASE] else .5 if phase in [REPAIR, TIDY, WAY, LETTER] else 0.0

## Le joueur ne commande pas pendant que la scène se joue.
func locked() -> bool: return phase in [STRANGE, REPAIR, TIDY, LETTER, BLOCKED, AWAKE, BEHIND, CHASE, FALL] or over or glance >= 0 or unsure >= 0

func news() -> int:
	var now := Time.get_time_dict_from_system()
	return hash([hits, filed, strange, phase, now.minute, mails.map(func(m: Mail) -> Array: return [m.id, m.fall >= 1]), pointed(pointer)])

## Les fenêtres disent où on en est.
func file(i: int) -> Array:
	match wins[i].kind:
		"inbox": return [2, Texts.T_INBOX, Texts.inbox(filed, carry == "wet" or mails.any(func(m: Mail) -> bool: return m.id == "wet"), phase >= WAY or stage >= 3)]
		"guard": return [1, Texts.T_REPORT, Texts.report(hits, filed.size(), strange)]
	return super(i)

# ---------- la scène ----------

func _then(steps: Array) -> void: _todo.append_array(steps)

func say(id: String, seconds := 3.0) -> void: line = Texts.named(Texts.DESK[id]); line_for = seconds; line_t = 0; spoken.emit(line)
func command(id: String, seconds := 3.2) -> void: order = Texts.named(Texts.ORDERS[id]); order_for = seconds; order_t = 0; spoken.emit("ROGUE: " + order); noise.emit(&"spot")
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
	m.id = id; m.at = _v(_things.letters[id]); m.from = folders.trash; m.fall = 0.0 if falling else 1.0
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
	match phase:
		FALL: _sink(dt); return
		CHASE: _chasing(dt); return
		BEHIND: _peering(dt); return
	_run(dt)
	_help(dt)
	wild = move_toward(wild, _wild_to, dt * (2.8 if phase in [AWAKE, REPAIR] else .5))
	near = move_toward(near, 1.0 if phase == REPAIR and mend < 2.5 or phase == AWAKE and mend < 3.9 or unsure >= 0 and unsure < YIELDS else 0.0, dt * 1.7)
	flare = maxf(0, flare - dt * .55)
	if waking > 0: waking = minf(1, waking + dt / 1.2)
	for m in mails:
		if m.fall >= 1: continue
		m.fall = minf(1, m.fall + dt / 1.9)
		if m.fall >= 1: noise.emit(&"drop_window"); call_to(m.at, true)      # personne ne le lui a demandé
	bin = move_toward(bin, _bin_to, dt * (1.5 if _bin_to else 2.4))
	if thrown >= 0:
		thrown += dt
		if thrown > 2.6: thrown = -1; _bin_to = 0
	if act: _acting(dt)
	if unsure >= 0: _doubting(dt)
	if glance >= 0: glance = glance + dt if glance < 1.7 else -1.0
	if copied >= 0 and copied < 1: _copying(dt)
	if _slide >= 0: _tidy(dt)
	if phase == LETTER: _type(dt)
	if phase >= LETTER: heat = maxf(0, heat - dt / 1.2)      # il lit, lui aussi : sa lumière redevient celle du soleil
	if blocked >= 0: blocked += dt
	if halves >= 0: halves += dt
	if over:
		burst = maxf(0, burst - dt * 2.2)
		gone = minf(1, gone + dt * .9); at = at.lerp(HOLE, minf(1, dt * 6)); _drag(dt)
		if gone >= 1: _behind()
		return
	if phase == REPAIR: _mending(dt); return
	if phase == AWAKE: _waking(dt); return
	if phase == FLEE: _fleeing(dt); return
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
		CHOICE: say("trash_way", 5); _tell(Texts.RIFT_TIP, 9)

## Au début, la petite lampe n'est pas encore là : elle n'arrête pas les fenêtres.
func _firm(l: Lamp) -> bool: return l == lamps[0] or heat > 0

## Le regard de ROGUE : la souris du joueur, puis elle.
func watching() -> Vector2: return pointer if phase < STRANGE or phase == LOST or phase == STRANGE and (carry == "" or copied >= 0) else at

# ---------- les lettres ----------

func _touch() -> void:
	if phase == WAY and at.distance_to(zones[1].goal) < 30: _reach(); return
	var letters := mails.map(func(m: Mail) -> Vector2: return m.at)
	for m in mails:
		if m.fall < 1 or at.distance_to(m.at) > 34 or m.id == "copy" and phase != LOST or _passing(m.at, letters): continue
		if carry:
			if line == "" and phase == SORT: say("one")
		elif not locked() and pick(m.at) >= 0 and _hidden(m.at):      # quand le joueur n'a pas la main, rien ne la retient
			if not _told_under: _told_under = true; _tell(Texts.UNDER_TIP, 4.5)
			if line == "": say("under")
		else: _take(m)
		return
	if carry in ["", "copy"] or phase not in [SORT, STRANGE] or unsure >= 0: return
	for k: String in folders:
		var near_: bool = carry == "returns" and target.distance_to(folders[k]) < 45
		if at.distance_to(folders[k]) >= (96.0 if near_ else 40.0) or _passing(folders[k], folders.values()): continue
		if carry == "returns" and not filed.has(carry): _hesitate(k)
		else: _file_in(k)
		return

## Elle ne fait que passer : c'est une autre lettre, un autre dossier, qu'on a cliqué.
func _passing(p: Vector2, others: Array) -> bool:
	return target != Vector2.INF and target.distance_to(p) >= 45 and others.any(func(o: Vector2) -> bool: return target.distance_to(o) < 45)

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

## « It was still warm. » Elle s'arrête avant de la lâcher, la regarde, nous regarde. Puis elle obéit : elle ne dit jamais non.
func _hesitate(k: String) -> void:
	unsure = 0; _before = k; target = Vector2.INF; _path.clear(); v = Vector2.ZERO; _todo.clear(); _hold = 0; line = ""; told.emit("", "", 0.0)
	held = -1; dragging = false; grip = null; noise.emit(&"stop")

func _doubting(dt: float) -> void:
	var was := unsure
	unsure += dt; v = Vector2.ZERO; target = Vector2.INF
	if was < .8 and unsure >= .8: say("warm", 2.5)
	waking = .85 * smoothstep(1.5, 2.1, unsure) * (1 - smoothstep(YIELDS - .2, YIELDS + .4, unsure))      # le soleil entrouvre l'œil : il l'a vue hésiter
	if was < 1.5 and unsure >= 1.5: strange = 1; noise.emit(&"blink")
	if was < YIELDS and unsure >= YIELDS: line = ""; noise.emit(&"step")
	if unsure < UNSURE: return
	unsure = -1; waking = 0; _file_in(_before)

## Les bruits de la petite scène d'une lettre ; letter_scenes.gd la dessine.
func _acting(dt: float) -> void:
	var was: float = act.t - LetterScenes.FLY; act.t += dt; var now := was + dt
	var hit := func(at_: float) -> bool: return was < at_ and now >= at_
	if act.id == "welcome" and act.k != "trash":
		if hit.call(.45) or hit.call(.9): noise.emit(&"bounce")
		if hit.call(1.35): noise.emit(&"blink")
	elif act.id == "mum":
		if act.k == "work" and hit.call(1.0): noise.emit(&"thud")
		if act.k == "home" and hit.call(.1): noise.emit(&"save")
		if act.k == "trash" and hit.call(HIDES): burst = .3; noise.emit(&"secret")
	if act.t > SCENE: act = {}

func _file_in(k: String) -> void:
	var id := carry
	carry = ""; noise.emit(&"drop_window")
	if filed.has(id): _hold = 0; return  # elle l'a déjà rangée : c'est sa liste qui a raison
	filed[id] = k; _todo.clear(); _hold = 0
	if k == "trash": thrown = 0; _bin_to = .6
	if id == "wet": _keep(k); return
	act = {id = id, k = k, t = 0.0, from = at + Vector2(0, -50)}; call_to(folders[k] + Vector2(430 if k == "trash" else 330 if id == "mum" and k == "work" else 200, 10), true)      # elle se pousse, pour regarder
	_then([["her", id + "_" + k, 2.2]])
	if filed.size() < 3: return
	_then([["wait", null, .5], ["do", _step_out, 0.0]])
	if id != "returns": _then([["her", "empty", 2.4]])      # elle vient d'hésiter : rien entre ça et le regard
	_first_look()

## Le premier oubli : le soleil ouvre un œil, la regarde, et elle retend une lettre déjà rangée. Puis la corbeille répond.
func _first_look() -> void:
	_then([["do", func() -> void: waking = .001; noise.emit(&"spot"), 1.3], ["do", func() -> void: glance = 0; _step_out(); noise.emit(&"day"), 1.9], ["until", _in_open, 3.0],
		["do", func() -> void: carry = "mum"; noise.emit(&"secret"), .2], ["her", "where", 2.2], ["until", func() -> bool: return carry == "", 2.6],
		["do", func() -> void: carry = "", 0.0], ["her", "did_that", 2.8], ["her", "looked", 3.0], ["rogue", "normal", 2.4],
		["do", func() -> void: phase = STRANGE; strange = 0; _bin_to = 1; noise.emit(&"open"), 1.5], ["her", "goes_down", 2.6], ["do", _arrival, 2.1], ["do", func() -> void: _bin_to = 0, .5], ["her", "no_sender", 3.0]])

## Loin des dossiers : la lettre qu'elle retend s'y rangerait toute seule, avant qu'on l'ait vue.
func _in_open() -> bool: return folders.values().all(func(p: Vector2) -> bool: return at.distance_to(p) > 90)
func _step_out() -> void: call_to(at if _in_open() else _bare(Vector2(700, 560)), true)

func _arrival() -> void: burst = .5; noise.emit(&"window"); _drop("wet", true)

## La lettre sans expéditeur : où qu'on l'envoie, elle en cache une copie sous la photo. L'œil suit la souris du joueur :
## tant qu'il l'éloigne de la photo, elle écrit. ROGUE l'a vue quand même.
func _keep(k: String) -> void:
	phase = STRANGE
	_then([["rogue", "thanks" if k == "trash" else "wrong", 1.9], ["do", func() -> void: carry = "copy"; _wild_to = ORBE; burst = .4; call_to(_photo(), true), .1],
		["until", func() -> bool: return at.distance_to(_photo()) < 34, 6.0], ["do", func() -> void: copied = 0; _lull = 0, 0.0], ["her", "busy", .1], ["until", func() -> bool: return copied >= 1, NEVER], ["do", _hide_copy, .3], ["her", "copy", 2.8], ["her", "secret", 1.6],
		["do", func() -> void: call_to(_bare(Vector2(700, 660)), true), .6], ["rogue", "kept", 2.1], ["rogue", "defect", 2.1], ["rogue", "restore", 2.4], ["do", _repair.bind(_forgotten), 0.0]])

## Sous le bord de la photo : un coin de la lettre dépasse.
func _photo() -> Vector2:
	for b in wins: if b.kind == "hall": return Vector2(b.x + b.w / 2, b.y + b.h - 8)
	return at

func _copying(dt: float) -> void:
	if at.distance_to(_photo()) > 34: call_to(_photo(), true)
	if aside(): copied = minf(1, copied + dt / COPYING); return
	_lull += dt
	if _lull > 3: _lull = -4; say("looks_here", 2.4); _tell(Texts.BUSY_TIP, 5)

func aside() -> bool: return pointer.distance_to(_photo()) > ASIDE

func _hide_copy() -> void:
	carry = ""; copied = -1; strange = 1; noise.emit(&"drop_window")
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
	phase = LOST; stage = 1; strange = 0; _told_under = true; _hold = 0; _todo.clear()
	_then([["her", "hello", 1.9], ["her", "letters_again", 2.2], ["rogue", "done", 2.2], ["her", "idle", 2.0], ["do", _tell.bind(Texts.LOST_TIP, 5.0), 9.0], ["do", _tell.bind(Texts.PHOTO_TIP, 8.0), 0.0]])

func _remember() -> void:
	phase = STRANGE; stage = 2; _todo.clear(); _hold = .4; strange = 2; _wild_to = ORBE; told.emit("", "", 0.0)
	_then([["do", func() -> void: carry = ""; burst = .5, 0.0], ["her", "forgot", 2.2], ["her", "hide", 2.4], ["rogue", "back", 2.2], ["do", _start_tidy, 0.0]])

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
	phase = LETTER; stage = 3; target = Vector2.INF; _path.clear(); v = Vector2.ZERO; typed = 0; burst = .5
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
	shake.emit(); noise.emit(&"shock")
	command("blocked", 2.4)              # il n'explique pas le reste : on le voit couper, et elle voit où ça tombe
	_then([["wait", null, 2.2], ["do", func() -> void: halves = 0; noise.emit(&"slash_heavy"), 2.5], ["her", "unfinished", 3.0], ["rogue", "ask", 2.8], ["do", _ask, 0.0]])

# ---------- le choix ----------

## « Restore her? » Le bouton marche vraiment. L'autre réponse n'est pas dans la fenêtre : c'est la corbeille, qui s'ouvre. Les deux
## s'ouvrent en même temps, quand elle a parlé : un clic déjà parti ne doit pas répondre à la place du joueur.
func _ask() -> void:
	phase = CHOICE; stage = 4; noise.emit(&"window"); call_to(_bare(Vector2(330, 760)), true)
	if restored: _then([["wait", null, .8], ["her", "please_again", 2.4], ["do", func() -> void: _offer(); burst = 1; noise.emit(&"open"), .4], ["her", "trash_way", 4.0]]); return
	_then([["wait", null, .8], ["her", "please", 2.6], ["her", "kept_all", 3.0], ["her", "kept_" + str(filed.get("mum", "home")), 3.0],
		["do", func() -> void: _offer(); burst = 1; noise.emit(&"open"), .4], ["her", "trash_way", 4.0]])

func _offer() -> void: offered = true; _bin_to = AJAR

## Le joueur l'a laissé réparer. Elle est comme neuve : elle dit bonjour, et cherche des lettres qu'elle a déjà rangées. Puis elle
## trouve seule sa copie, et se souvient. Il redemande. Le joueur a déjà fait ce chemin : on ne le lui refait pas jouer.
func _again() -> void:
	phase = STRANGE; typed = 0; halves = -1; target = Vector2.INF; _hold = 0; _todo.clear()
	_then([["her", "hello", 2.0], ["her", "letters_again", 1.6], ["do", func() -> void: call_to(_bare(Vector2(780, 640)), true), .2], ["rogue", "done", 2.0], ["her", "none_left", 2.2],
		["do", func() -> void: call_to(_photo(), true), .1], ["until", func() -> bool: return at.distance_to(_photo()) < 34, 6.0],
		["do", func() -> void: target = Vector2.INF; _path.clear(); v = Vector2.ZERO; carry = "copy"; noise.emit(&"secret"), .6], ["her", "my_hand", 2.6],
		["do", func() -> void: carry = ""; _wild_to = ORBE; burst = .5; noise.emit(&"ready"), .3], ["her", "forgot", 2.6], ["rogue", "ask_again", 2.6], ["do", _ask, 0.0]])

func _awaken() -> void:
	phase = AWAKE; mend = 0; _todo.clear(); line = ""; order = ""; target = Vector2.INF; _path.clear(); v = Vector2.ZERO
	told.emit("", "", 0.0); noise.emit(&"super")

## Tout s'arrête, elle s'enflamme : elle balaie les fenêtres de ROGUE. C'est le seul grand changement, rien d'autre ne bouge.
func _waking(dt: float) -> void:
	var was := mend
	mend += dt; _drag(dt); burst = maxf(0, burst - dt * 2.2)
	if was < .9 and mend >= .9: _wild_to = 1; flare = 1; burst = .5; blocked = -1; shake.emit(); noise.emit(&"ready")
	if was < 2.0 and mend >= 2.0: say("chosen_again" if restored else "chosen", 2.6)
	if mend >= 4.3: _block_way()

# ---------- la fuite ----------

## Il jette une fenêtre sur la corbeille ; le joueur la tire, comme toutes les autres, et elle plonge. On ne peut pas perdre.
func _block_way() -> void:
	phase = FLEE; stage = 5; mend = 0; _cleared = 0; _begged = false; _lull = 0; _todo.clear(); _hold = 0; call_to(_bare(Vector2(330, 620)), true)
	_then([["rogue", "stay", 1.6], ["her", "blocks", 2.2], ["rogue", "stay_2", 2.0]])

func _fleeing(dt: float) -> void:
	mend += dt
	if mend >= .5 and mend - dt < .5: var n := Plug.new(); n.at = PLUG_AT; n.text = Texts.PLUG; plugs.append(n); noise.emit(&"window")
	for p in plugs:
		if p.fall >= 1: continue
		p.fall = minf(1, p.fall + dt / .32)
		if p.fall >= 1: noise.emit(&"thud"); shake.emit()
	super._tick(dt)
	_lull += dt
	if _lull > 7: _lull = 0; say("pull", 4); _tell(Texts.PLUG_TIP, 6)
	_cleared = _cleared + dt if mend > .5 and not plugs.any(_over_hole) else 0.0
	if _cleared > .25: _pull = null; leave()

func _over_hole(p: Plug) -> bool: return Rect2(p.at, PLUG).intersects(Rect2(0, HOLE.y - 110, HOLE.x + 110, 220))
func _plug_at(p: Vector2) -> Plug:
	for i in range(plugs.size() - 1, -1, -1): if Rect2(plugs[i].at, PLUG).has_point(p): return plugs[i]
	return null

# ---------- derrière l'écran ----------

## Elle est passée : la poursuite (chase.gd) l'attend. from : la partie où on la reprend.
func _under(from: int) -> void:
	plugs.clear(); _pull = null; over = false; gone = 0; born = 0; burst = .4; blocked = -1; near = 0; flare = 0; wild = 1; _wild_to = 1; waking = 1; bin = 0; _bin_to = 0; _steered = false
	at = Vector2(800, 430); v = Vector2.ZERO; tail.fill(at); life = 1; hot = false
	_todo.clear(); _hold = 0; line = ""; order = ""; since = 0
	chase = Chase.new(); _round = from; chase.sunk = Crossing.START
	chase.noise.connect(func(n: StringName) -> void: noise.emit(n))
	chase.event.connect(_chased)
	_hinted.clear()

## Dans le puits, le temps d'un regard en arrière : au-dessus, le trou de la corbeille ; l'œil s'y colle, la cherche, la trouve.
func _behind() -> void:
	_under(0); phase = BEHIND; stage = 6; behind = 1; at = Vector2(800, 420); tail.fill(at); noise.emit(&"swallow")
	_then([["wait", null, 2.3], ["rogue", "come", 2.0], ["her", "hush", 1.2]])

func _peering(dt: float) -> void:
	_run(dt)
	var was := since
	since += dt; chase.sunk += Chase.SINK * dt * maxf(lerpf(1.6, .12, smoothstep(.3, 1.6, since)), smoothstep(BREAKS, BREAKS + .7, since)); born = minf(1, born + dt * 1.2); burst = maxf(0, burst - dt * 2.2)
	at = at.lerp(Vector2(610, 590) + Vector2(22 * sin(time * 1.3), 14 * sin(time * 2.1)), 1 - exp(-dt * 1.8)); v = Vector2.ZERO; _fall_tail(dt)
	if was < FOUND and since >= FOUND: burst = .5; noise.emit(&"alarm"); shake.emit()
	if was < BREAKS and since >= BREAKS: shake.emit(); noise.emit(&"smash")
	if since > BREAKS + .7: _dive()

## Elle tombe, et il plonge derrière elle.
func _dive() -> void: phase = CHASE; chase.at = at; stage = 6; since = 0; chase.begin(_round)

## Ce qui arrive pendant la poursuite : elle et lui le disent, mais la règle ne s'affiche que si le joueur hésite ou s'est fait prendre.
func _chased(what: StringName) -> void:
	match what:
		&"part":
			_round = chase.part; _todo.clear(); _hold = 0
			if chase.tries: _hint()
			_then([["wait", null, .7]])
			_then([[["her", "below", 2.4]], [["rogue", "look", 2.4]], [], [["rogue", "help_last" if filed.get("returns") == "trash" else "help", 3.0]], []][_round])
		&"caught": falls += 1; _todo.clear(); _hold = 0; line = ""; shake.emit(); command("got", 1.9)
		&"again": command("again", 1.8)
		&"heard": if not _hinted.has("heard"): _hinted.heard = true; _todo.clear(); _hold = 0; command("heard", 1.8)
		&"broke": burst = .35; shake.emit(); if chase.broken == 1: say("this_morning", 2.6)
		&"stop": _todo.clear(); _hold = 0; command("leaving", 8.0); if chase.tries: _then([["wait", null, 1.6], ["her", "gray", 4.5]])
		&"refused": shake.emit(); command("sure", 2.6)
		&"out": _fall(); burst = 1; shake.emit()

## Il hésite : il n'a touché à rien, la lumière la mange, ou elle n'a encore rien brisé.
func _lost_there() -> bool:
	match chase.part:
		Chase.MOVE: return chase.t > 1.0 and not _steered
		Chase.HIDE: return chase.lit > 0 and chase.life < .75
		Chase.DASH: return chase.t > 2.4 and chase.broken == 0
	return false

func _hint() -> void:
	if _round > Chase.ALL: return
	_hinted[_round] = true; _tell([Texts.MOVE_TIP, Texts.HIDE_TIP, Texts.DASH_TIP, Texts.ALL_TIP][_round], 6.0)

func _chasing(dt: float) -> void:
	_run(dt)
	born = minf(1, born + dt * 2); burst = maxf(0, burst - dt * 2.2); behind = maxf(0, behind - dt / 1.5)
	if steer: _steered = true
	chase.steer = steer
	chase.frame(dt)
	if phase != CHASE: return
	if not _hinted.has(chase.part) and _lost_there(): _hint()
	at = chase.at; v = chase.v; life = chase.life; _fall_tail(dt)

# ---------- la chute ----------

## Au-dessus de tout, puis dedans : crossing.gd tient la caméra. Personne ne parle avant que le titre soit passé.
func _fall() -> void:
	phase = FALL; stage = 7; since = 0; depth = 0; behind = 0; life = 1; _lull = 0; told.emit("", "", 0.0)
	_todo.clear(); _hold = 0; line = ""; order = ""; noise.emit(&"swallow")

func _sink(dt: float) -> void:
	_run(dt)
	if hurry and since > 2: dt *= 3.5
	var was := since
	since = minf(Crossing.END, since + dt); depth = since / Crossing.END; born = minf(1, born + dt * 2); burst = maxf(0, burst - dt * 2.2)
	if was < Crossing.THERE and since >= Crossing.THERE: say("there", 3.0)
	var free := 1 - smoothstep(Crossing.DOWN.x + 1, Crossing.END - 1, since)      # elle se dirige, puis la clairière l'attire
	v = v.lerp(steer * 330 * free, 1 - exp(-dt * 5))
	at = (at + v * dt).lerp(Vector2(800, 430).lerp(land, 1 - free), 1 - exp(-dt * lerpf(4.0, .5, free))); at = at.clamp(Vector2(160, 150), Vector2(1440, 800))
	_fall_tail(dt)
	if since >= Crossing.END and not _done: at = land; _done = true; ended.emit()

func _fall_tail(dt: float) -> void:
	var p := at
	for i in TAIL: tail[i] = tail[i].lerp(p, minf(1, dt * (40 if i == 0 else 15))); p = tail[i] - Vector2(0, 11)      # elle tombe : ce qui traîne est au-dessus
	tail[0] = at

# ---------- le joueur ----------

func pointed(p: Vector2) -> String:
	if phase == FLEE: return "plug" if _pull or _plug_at(p) else ""
	if phase == CHOICE: return "restore" if offered and RESTORE.has_point(p) else "cancel" if CANCEL.has_point(p) else "bin" if offered and p.distance_to(HOLE) < 160 else ""
	if phase >= AWAKE: return ""
	if carry: for k: String in folders: if Rect2(folders[k] - Vector2(28, 28), Vector2(56, 56)).has_point(p) and pick(p) < 0: return k      # contre un dossier, le clic range : il ne rouvre pas la lettre
	if phase == SORT and carry and Rect2(at - Vector2(34, 76), Vector2(68, 106)).has_point(p): return "her"
	for m in mails: if m.fall >= 1 and Rect2(m.at - ENVELOPE / 2, ENVELOPE).grow(6).has_point(p) and pick(p) < 0: return m.id
	for k: String in folders: if Rect2(folders[k] - Vector2(36, 36), Vector2(72, 84)).has_point(p) and pick(p) < 0: return k
	return ""

func pointing(p: Vector2) -> bool: return pointed(p) != ""

func press(p: Vector2) -> void:
	hits += 1
	if phase == FLEE:
		_pull = _plug_at(p)
		if _pull: _by = p - _pull.at; plugs.erase(_pull); plugs.append(_pull); _lull = 0; noise.emit(&"window")
		if _pull and not _begged: _begged = true; _todo.clear(); _hold = 0; command("stay_3", 2.6)
		return
	if locked(): return
	var id := pointed(p)
	if phase == CHOICE:
		match id:
			"restore": restored += 1; _todo.clear(); order = ""; blocked = -1; offered = false; _bin_to = 0; told.emit("", "", 0.0); carry = ""; _repair(_again)
			"cancel": command("cancel", 2.6); shake.emit(); noise.emit(&"locked")
			"bin": _awaken()
	elif id == "her": read.emit(carry)  # relire la lettre qu'elle porte
	elif folders.has(id): call_to(folders[id])      # sur le nom aussi
	else: super(p)

func move(p: Vector2, down: bool) -> void:
	if p.y > 0: pointer = p
	if phase == FLEE:
		if _pull: _pull.at = (p - _by).clamp(Vector2(-320, 40), Vector2(1520, 850))
		return
	if locked() or phase == CHOICE: hover = -1; return
	super(p, down)

## Elle fonce : ESPACE.
func lunge() -> void: if phase == CHASE: chase.dash()

func release() -> void:
	if _pull: _pull = null; noise.emit(&"drop_window"); return
	super()

func _move(dt: float) -> void:
	if locked() or phase in [CHOICE, FLEE]: steer = Vector2.ZERO
	super(dt)

## Reset : le puzzle recommence. Avant, les fenêtres reviennent à leur place.
func reset() -> void:
	if phase == WAY: super(); return
	if phase != SORT: return
	for i in wins.size(): wins[i].x = _things.first[i][0]; wins[i].y = _things.first[i][1]
	noise.emit(&"hiss")

func leave() -> void: super(); target = Vector2.INF

func memo() -> Dictionary: return {done = _done, filed = filed.duplicate(), restored = restored, stage = stage, part = _round}

## On a éteint pendant l'ouverture : la scène reprend à son dernier grand moment, pas au matin.
func recall(d: Dictionary) -> void:
	restored = int(d.get("restored", 0)); filed = d.get("filed", {}).duplicate(); stage = int(d.get("stage", 0))
	if stage == 0:
		filed.erase("wet")
		if filed.is_empty(): return
		mails = mails.filter(func(m: Mail) -> bool: return not filed.has(m.id))
		_todo.clear(); phase = SORT; _asked = true
		if mails: _then([["wait", null, 1.1], ["her", "click", 9.0]])
		else: _then([["wait", null, 1.1]]); _first_look()
		return
	mails.clear(); _todo.clear(); waking = 1; _told_under = true
	if restored > 0 and stage < 4: stage = 4      # une partie d'avant : Restore faisait tout recommencer
	if stage == 1: _hide_copy(); _forgotten(); return
	wild = ORBE; _wild_to = ORBE; strange = 2
	if stage == 2: phase = STRANGE; _then([["wait", null, .9], ["do", _start_tidy, 0.0]]); return
	strange = 99; _arrive(zones[1].goal)
	for i in wins.size(): wins[i].x = home[i].x; wins[i].y = home[i].y
	match stage:
		3: _reach()
		4:
			phase = BLOCKED
			if restored == 0: typed = 999; blocked = 0; halves = 9      # la lettre est là, son adresse n'y est plus
			_then([["wait", null, 1.4], ["do", _ask, 0.0]])
		5: wild = 1; _wild_to = 1; offered = true; bin = AJAR; _bin_to = AJAR; _block_way()
		6:
			var part := clampi(int(d.get("part", 0)), 0, Chase.CANCEL)
			if part: _under(part); _dive()
			else: _behind()
		7, 8: _under(0); _fall()           # 8 : une partie d'avant, au fil coupé
