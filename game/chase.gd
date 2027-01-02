class_name Chase extends RefCounted
## La poursuite, sous le bureau : elle tombe, ROGUE plonge derrière elle, et les fenêtres fermées remontent à sa rencontre.
## Une fenêtre est d'abord un obstacle, qui la pousse vers l'œil, puis un abri, quand elle est passée dessous. Une règle par
## partie : bouger, se cacher, foncer, les trois ensemble, puis « Cancel ». Rien n'est tiré au sort. Ici les règles, sans écran ;
## desktop.gd la mène, desktop_view.gd la dessine.

signal noise(what: StringName)
signal event(what: StringName)           # &"part", &"look", &"again", &"heard", &"caught", &"broke", &"stop", &"refused", &"out"

enum { MOVE, HIDE, DASH, ALL, CANCEL }
const R := 18.0                          # elle, contre une fenêtre
const SPEED := 470.0
const LUNGE := 1250.0                    # elle fonce : vitesse, durée, puis ce qu'il faut attendre
const LUNGE_T := .22
const AGAIN := .5
const WARN := 1.9                        # son regard s'annonce, puis brûle
const WARN_AGAIN := 1.1                  # la seconde fois, l'annonce est plus courte
const BLAZE := 1.7
const HEARD := Vector2(1.4, 1.1)         # il a entendu briser : l'annonce laisse à la rangée le temps de monter, et il regarde moins longtemps
const DIM := .26                         # sa lumière quand il cherche : elle ne brûle pas, mais montre déjà les ombres
const KILL := [1.25, 1.25, 1.0, .5, .8]                      # secondes en plein regard avant d'être prise
const EYE_Y := 92.0
const TOUCH := 215.0                     # plus haut, il la prend
const CEIL := 265.0                      # elle ne monte pas plus haut d'elle-même : seule une fenêtre l'y pousse
const ASH := 205.0                       # plus haut, une fenêtre brûle et ne cache plus rien
const SINK := 420.0                      # le décor défile, en pixels par seconde
const SIZES := [Vector2(320, 214), Vector2(270, 180), Vector2(200, 196), Vector2(300, 150), Vector2(320, 150)]      # celles du bureau, puis RED
const RED := 4                           # une fenêtre de ROGUE : la seule qui se brise
const GATE := 5                          # la dernière, large comme l'écran : on ne heurte que sa rangée de boutons
const ROW := 96.0
const DEPTH := 600.0                     # une fenêtre surgit de plus bas que l'écran, vite, puis ralentit : on la voit venir de loin
const RUSH := 500.0
const ASKED := 640.0                     # elle ne cède qu'une fois à l'écran : on a vu la question
const STOP_X := Vector2(200, 860)        # « Stop her » et « Cancel », d'un bord à l'autre
const CANCEL_X := Vector2(1010, 1330)
## Ce qui monte : quand, quoi, x, à quelle vitesse. Une colonne sur cinq tous les 320 px.
const RISE := [
	[[.8, 2, 180, 170], [1.6, 3, 1050, 170], [4.6, 0, 620, 185], [5.0, 1, 200, 205], [5.3, 2, 1230, 205], [6.8, 3, 560, 220], [7.0, 3, 930, 220]],
	[[1.5, 0, 560, 95], [7.7, 3, 300, 95], [7.7, 1, 1050, 95], [13.9, 0, 920, 95], [17.6, 0, 420, 95]],
	[[0, 4, 0, 130], [0, 4, 320, 130], [0, 4, 640, 130], [0, 4, 960, 130], [0, 4, 1280, 130],
		[4.8, 4, 0, 210], [4.8, 0, 320, 210], [4.8, 4, 640, 210], [4.8, 0, 960, 210], [4.8, 4, 1280, 210],
		[8.0, 4, 0, 260], [8.0, 0, 320, 260], [8.0, 0, 640, 260], [8.0, 0, 960, 260], [8.0, 4, 1280, 260]],
	[[0, 4, 0, 160], [0, 4, 320, 160], [0, 4, 640, 160], [0, 4, 960, 160], [0, 4, 1280, 160],
		[3.3, 0, 0, 160], [3.3, 4, 320, 160], [3.3, 0, 640, 160], [3.3, 4, 960, 160],
		[6.6, 4, 0, 160], [6.6, 0, 320, 160], [6.6, 0, 640, 160], [6.6, 4, 960, 160], [6.6, 4, 1280, 160],
		[9.9, 0, 320, 160], [9.9, 4, 640, 160], [9.9, 0, 960, 160], [9.9, 0, 1280, 160],
		[13.2, 0, 0, 160], [13.2, 4, 320, 160], [13.2, 0, 640, 160], [13.2, 0, 960, 160], [13.2, 4, 1280, 160]],
	[[0, 4, 0, 250], [0, 4, 320, 250], [0, 4, 640, 250], [0, 4, 960, 250], [0, 4, 1280, 250],
		[1.8, 4, 0, 250], [1.8, 0, 320, 250], [1.8, 4, 640, 250], [1.8, 0, 960, 250], [1.8, 4, 1280, 250],
		[3.6, 0, 0, 250], [3.6, 4, 320, 250], [3.6, 0, 640, 250], [3.6, 4, 960, 250], [3.6, 0, 1280, 250],
		[6.4, 5, 0, 92]]]
## Dans ALL, briser s'entend : il regarde aussitôt par le trou. Une rangée sur deux a aussi un passage ouvert, à un bord : plus
## loin, mais silencieux. Le joueur choisit. Une rangée toutes les 3,3 s : il y a toujours une ombre à gagner quand il brûle.
## Quand il annonce son regard ; et lesquels de ces regards il recommence aussitôt, de l'autre côté : l'ombre a tourné.
const LOOKS := [[], [5.0, 11.2, 17.4], [], [], [1.6]]
const TWICE := [[], [2], [], [], []]
const LAST := [10.5, 25.0, 12.6, 17.4, 1e9]      # la durée de chaque partie
const PITY := 4                          # reprise tant de fois dans une partie, il ne recommence plus ses regards, et les fait plus courts quand il entend briser ; prise encore, elle passe à la suite

class Pane extends Logic.Win:
	var art := 0
	var v := 0.0
	var ash := 0.0                       # 1 : consumée
	var hit := 0.0                       # un coup qui ne la brise pas
	var top := 900.0                     # d'ici, elle monte à sa vitesse

var part := MOVE
var t := 0.0                             # depuis le début de la partie
var at := Vector2(800, 430)
var v := Vector2.ZERO
var steer := Vector2.ZERO                # les touches
var eye := Vector2(800, -160)
var panes: Array[Pane] = []
var look := 0.0                          # 0 : il cherche ; jusqu'à `warn` il annonce, puis il brûle
var warn := WARN
var blaze := BLAZE
var side := 0.0                          # où il file pour regarder une seconde fois
var twice := false
var tries := 0                           # combien de fois reprise dans cette partie
var glare := 0.0                         # l'éclat de sa lumière
var life := 1.0
var lit := 0.0                           # la part d'elle en plein regard
var lunge := 0.0
var rest := 0.0
var dir := Vector2.DOWN
var caught := 0.0                        # il la tient : tout s'arrête, puis la partie reprend
var out := false                         # Cancel
var sunk := 0.0
var broken := 0
var _done := 0                           # ce qui est déjà monté de la partie
var _looked := 0

func begin(p: int) -> void:
	tries = tries + 1 if p == part and t > 0 else 0
	part = p; t = -DEPTH / RUSH; side = 0; twice = false; warn = WARN; panes.clear(); look = 0; life = 1; lunge = 0; rest = 0; caught = 0; _done = 0; _looked = 0; lit = 0
	event.emit(&"part")

func blazing() -> bool: return look > warn
func burnt(b: Pane) -> bool: return b.y < ASH

## À l'ombre d'une fenêtre ? La même règle que le dessin (shade_of dans scene.gdshaderinc).
func shaded(p: Vector2) -> bool: return panes.any(func(b: Pane) -> bool: return b.art != GATE and not burnt(b) and Logic.box_shade(b, eye.x, eye.y, p.x, p.y, 0.0))

func dash() -> void:
	if lunge > 0 or rest > 0 or caught > 0 or out: return
	dir = steer.normalized() if steer else Vector2.DOWN
	lunge = LUNGE_T; rest = LUNGE_T + AGAIN; noise.emit(&"rush")

func frame(dt: float) -> void:
	if out: return
	if caught > 0:
		caught -= dt; glare = lerpf(glare, 1.5, minf(1, dt * 9)); at = at.lerp(eye + Vector2(0, 150), minf(1, dt * 2.5)); v = Vector2.ZERO
		if caught <= 0:
			at = Vector2(800, 430)
			if tries < PITY: begin(part)
			elif part < CANCEL: begin(part + 1)      # prise et reprise : la suite vient quand même, personne ne reste au fond du puits
			else: out = true; noise.emit(&"smash"); event.emit(&"out")
		return
	t += dt; sunk += SINK * dt; rest = maxf(0, rest - dt); lunge = maxf(0, lunge - dt)
	var all: Array = RISE[part]
	while _done < all.size() and t >= all[_done][0] - DEPTH / RUSH: _raise(all[_done]); _done += 1
	_gaze(dt)
	for b in panes:
		if b.art == GATE: b.v = 340.0 if b.y > ASKED else 52.0      # elle monte vite, puis laisse lire
		b.y -= (RUSH if b.y > b.top else b.v) * dt; b.hit = maxf(0, b.hit - dt * 4)
		if burnt(b) and b.art != GATE: b.ash += dt / .5
	panes = panes.filter(func(b: Pane) -> bool: return b.ash < 1)
	_fall(dt)
	if out or caught > 0: return
	if at.y < TOUCH: _take(); return
	lit = 0.0
	if blazing(): for x: float in [-14, 0, 14]: if not shaded(at + Vector2(x, 0)): lit += 1 / 3.0
	life = clampf(life - lit * dt / KILL[part] if lit > 0 else life + dt / 1.6, 0, 1)
	if life <= 0: _take(); return
	if t > LAST[part] and look == 0 and side == 0: begin(part + 1)

func _raise(a: Array) -> void:
	var b := Pane.new(); b.art = a[1]; b.x = a[2]; b.v = a[3]; b.t = World.FAR
	var s: Vector2 = Vector2(1600, ROW) if b.art == GATE else SIZES[b.art]; b.w = s.x; b.h = s.y
	if b.art == GATE: b.top = 1060; event.emit(&"stop")      # au-dessus de ses boutons, son titre et sa question
	b.y = b.top + DEPTH; panes.append(b)
	if b.art >= RED and (_done == 0 or RISE[part][_done - 1][0] != a[0]): noise.emit(&"window")

## Il la cherche de gauche à droite ; dès qu'il annonce son regard, il ne bouge plus.
func _gaze(dt: float) -> void:
	eye.y = lerpf(eye.y, EYE_Y, 1 - exp(-dt * 2.2))
	if look > 0:
		var was := look; look += dt
		if was <= warn and look > warn: noise.emit(&"alarm")
		if look > warn + blaze:
			look = 0
			if twice: twice = false; side = 300.0 if eye.x > 800 else 1300.0; warn = WARN_AGAIN; blaze = BLAZE; event.emit(&"again")
	elif side > 0:
		eye.x = move_toward(eye.x, side, 1500 * dt)
		if eye.x == side: side = 0; look = .0001; noise.emit(&"spot")
	else:
		eye.x += clampf(clampf(at.x, 300, 1300) - eye.x, -190 * dt, 190 * dt)
		if _looked < LOOKS[part].size() and t >= LOOKS[part][_looked]: twice = _looked in TWICE[part] and tries < PITY; _looked += 1; warn = WARN; blaze = BLAZE; look = .0001; noise.emit(&"spot"); event.emit(&"look")
	var want := 1.3 if look > warn else lerpf(DIM, .62, look / warn) if look > 0 else DIM
	glare = lerpf(glare, want, 1 - exp(-dt * (16 if look > warn else 5)))

func _fall(dt: float) -> void:
	if lunge > 0: v = dir * LUNGE
	else:
		v = v.lerp(steer.normalized() * SPEED, 1 - exp(-dt * 10))
	for i in 4:
		var was := at.y; at += v * dt / 4; at.y = maxf(at.y, minf(was, CEIL)); _meet()      # en quatre pas : en fonçant, elle traverserait un bord
	at = at.clamp(Vector2(R, 60), Vector2(1600 - R, 862))

## Contre une fenêtre : elle est repoussée du côté le plus proche. Celles de ROGUE cèdent si elle fonce.
func _meet() -> void:
	for b: Pane in panes.duplicate():
		var r := Rect2(b.x, b.y, b.w, b.h).grow(R)
		if b.ash > 0 or not r.has_point(at): continue
		if lunge > 0 and b.art == RED:
			panes.erase(b); broken += 1; lunge = maxf(lunge, .10); noise.emit(&"smash"); event.emit(&"broke")
			if part == ALL and look == 0 and side == 0: side = clampf(b.x + b.w / 2, 300, 1300); warn = HEARD.x; blaze = HEARD.y * (.5 if tries >= PITY else 1.0); event.emit(&"heard")      # il l'a entendue
			continue
		if b.art == GATE:
			at.y = minf(at.y, r.position.y)
			if lunge > 0 and b.y <= ASKED and at.x > CANCEL_X.x - R and at.x < CANCEL_X.y + R: out = true; panes.erase(b); noise.emit(&"smash"); event.emit(&"out"); return
			if lunge > 0 and b.y > ASKED and at.x > CANCEL_X.x - R and at.x < CANCEL_X.y + R: lunge = 0; rest = 0; v = Vector2(0, -260); noise.emit(&"thud"); continue      # trop tôt : elle peut recommencer aussitôt
			if lunge > 0: lunge = 0; b.hit = 1; v = Vector2(0, -260); noise.emit(&"locked"); event.emit(&"refused")
			continue
		var up := at.y - r.position.y; var down := r.end.y - at.y; var left := at.x - r.position.x; var right := r.end.x - at.x
		var least := minf(minf(up, down), minf(left, right))
		if least == up: at.y = r.position.y; v.y = minf(v.y, 0)
		elif least == down: at.y = r.end.y; v.y = maxf(v.y, 0)
		elif least == left: at.x = r.position.x
		else: at.x = r.end.x
		if lunge > 0: lunge = 0; b.hit = 1; noise.emit(&"thud")

func _take() -> void: caught = 1.3; life = 0; look = 0; noise.emit(&"hurt"); event.emit(&"caught")
