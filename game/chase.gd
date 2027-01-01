class_name Chase extends RefCounted
## La poursuite, sous le bureau : elle tombe, ROGUE plonge derrière elle, et les fenêtres fermées remontent à sa rencontre.
## Une fenêtre est d'abord un obstacle, qui la pousse vers l'œil, puis un abri, quand elle est passée dessous. Une règle par
## partie : bouger, se cacher, foncer, les trois ensemble, puis « Cancel ». Rien n'est tiré au sort. Ici les règles, sans écran ;
## desktop.gd la mène, desktop_view.gd la dessine.

signal noise(what: StringName)
signal event(what: StringName)           # &"part", &"look", &"caught", &"broke", &"stop", &"refused", &"out"

enum { MOVE, HIDE, DASH, ALL, CANCEL }
const R := 18.0                          # elle, contre une fenêtre
const SPEED := 470.0
const LUNGE := 1250.0                    # elle fonce : vitesse, durée, puis ce qu'il faut attendre
const LUNGE_T := .22
const AGAIN := .5
const WARN := 1.9                        # son regard s'annonce, puis brûle
const BLAZE := 1.7
const DIM := .26                         # sa lumière quand il cherche : elle ne brûle pas, mais montre déjà les ombres
const KILL := 1.15                       # secondes en plein regard avant d'être prise
const EYE_Y := 92.0
const TOUCH := 215.0                     # plus haut, il la prend
const CEIL := 265.0                      # elle ne monte pas plus haut d'elle-même : seule une fenêtre l'y pousse
const ASH := 205.0                       # plus haut, une fenêtre brûle et ne cache plus rien
const SINK := 420.0                      # le décor défile, en pixels par seconde
const SIZES := [Vector2(320, 214), Vector2(270, 180), Vector2(200, 196), Vector2(300, 150), Vector2(320, 150)]      # celles du bureau, puis RED
const RED := 4                           # une fenêtre de ROGUE : la seule qui se brise
const GATE := 5                          # la dernière, large comme l'écran : on ne heurte que sa rangée de boutons
const ROW := 96.0
const ASKED := 640.0                     # elle ne cède qu'une fois à l'écran : on a vu la question
const STOP_X := Vector2(200, 860)        # « Stop her » et « Cancel », d'un bord à l'autre
const CANCEL_X := Vector2(1010, 1330)
## Ce qui monte : quand, quoi, x, à quelle vitesse. Une colonne sur cinq tous les 320 px.
const RISE := [
	[[.8, 2, 180, 170], [1.6, 3, 1050, 170], [4.6, 0, 620, 170], [5.0, 1, 200, 190], [5.3, 2, 1230, 190], [6.8, 3, 560, 200], [7.0, 3, 930, 200]],
	[[1.5, 0, 560, 95], [7.7, 2, 300, 95], [7.7, 1, 1050, 95], [13.9, 2, 920, 95]],
	[[0, 4, 0, 110], [0, 4, 320, 110], [0, 4, 640, 110], [0, 4, 960, 110], [0, 4, 1280, 110],
		[5.6, 4, 0, 170], [5.6, 4, 320, 170], [5.6, 4, 640, 170], [5.6, 4, 960, 170], [5.6, 4, 1280, 170],
		[9.4, 4, 0, 210], [9.4, 0, 320, 210], [9.4, 0, 640, 210], [9.4, 0, 960, 210], [9.4, 4, 1280, 210]],
	[[0, 4, 0, 120], [0, 4, 320, 120], [0, 4, 640, 120], [0, 4, 960, 120], [0, 4, 1280, 120],
		[7.2, 0, 0, 125], [7.2, 4, 320, 125], [7.2, 0, 640, 125], [7.2, 4, 960, 125], [7.2, 0, 1280, 125],
		[14.4, 4, 0, 130], [14.4, 4, 320, 130], [14.4, 0, 640, 130], [14.4, 4, 960, 130], [14.4, 4, 1280, 130],
		[17.4, 0, 0, 130], [17.4, 4, 320, 130], [17.4, 4, 640, 130], [17.4, 4, 960, 130], [17.4, 0, 1280, 130]],
	[[0, 4, 0, 250], [0, 4, 320, 250], [0, 4, 640, 250], [0, 4, 960, 250], [0, 4, 1280, 250],
		[1.8, 4, 0, 250], [1.8, 0, 320, 250], [1.8, 4, 640, 250], [1.8, 0, 960, 250], [1.8, 4, 1280, 250],
		[3.6, 0, 0, 250], [3.6, 4, 320, 250], [3.6, 0, 640, 250], [3.6, 4, 960, 250], [3.6, 0, 1280, 250],
		[6.4, 5, 0, 92]]]
## Quand il annonce son regard.
const LOOKS := [[], [5.0, 11.2, 17.4], [], [1.9, 8.9, 16.0], []]
const LAST := [10.5, 22.0, 14.0, 23.5, 1e9]      # la durée de chaque partie

class Pane extends Logic.Win:
	var art := 0
	var v := 0.0
	var ash := 0.0                       # 1 : consumée
	var hit := 0.0                       # un coup qui ne la brise pas

var part := MOVE
var t := 0.0                             # depuis le début de la partie
var at := Vector2(800, 430)
var v := Vector2.ZERO
var aim := Vector2(800, 430)             # la souris
var steer := Vector2.ZERO                # les touches
var keys := false                        # les touches ont parlé en dernier
var eye := Vector2(800, -160)
var panes: Array[Pane] = []
var look := 0.0                          # 0 : il cherche ; jusqu'à WARN il annonce, puis il brûle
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
	part = p; t = 0; panes.clear(); look = 0; life = 1; lunge = 0; rest = 0; caught = 0; _done = 0; _looked = 0; lit = 0
	event.emit(&"part")

func blazing() -> bool: return look > WARN
func burnt(b: Pane) -> bool: return b.y < ASH

## À l'ombre d'une fenêtre ? La même règle que le dessin (shade_of dans scene.gdshaderinc).
func shaded(p: Vector2) -> bool: return panes.any(func(b: Pane) -> bool: return b.art != GATE and not burnt(b) and Logic.box_shade(b, eye.x, eye.y, p.x, p.y, 0.0))

func dash() -> void:
	if lunge > 0 or rest > 0 or caught > 0 or out: return
	var to := steer if steer else aim - at if not keys else Vector2.DOWN
	dir = to.normalized() if to.length() > 24 or steer else Vector2.DOWN
	lunge = LUNGE_T; rest = LUNGE_T + AGAIN; noise.emit(&"rush")

func frame(dt: float) -> void:
	if out: return
	if steer: keys = true
	if caught > 0:
		caught -= dt; glare = lerpf(glare, 1.5, minf(1, dt * 9)); at = at.lerp(eye + Vector2(0, 150), minf(1, dt * 2.5)); v = Vector2.ZERO
		if caught <= 0: at = Vector2(800, 430); begin(part)
		return
	t += dt; sunk += SINK * dt; rest = maxf(0, rest - dt); lunge = maxf(0, lunge - dt)
	var all: Array = RISE[part]
	while _done < all.size() and t >= all[_done][0]: _raise(all[_done]); _done += 1
	_gaze(dt)
	for b in panes:
		if b.art == GATE: b.v = 340.0 if b.y > ASKED else 52.0      # elle monte vite, puis laisse lire
		b.y -= b.v * dt; b.hit = maxf(0, b.hit - dt * 4)
		if burnt(b) and b.art != GATE: b.ash += dt / .5
	panes = panes.filter(func(b: Pane) -> bool: return b.ash < 1)
	_fall(dt)
	if out or caught > 0: return
	if at.y < TOUCH: _take(); return
	lit = 0.0
	if blazing(): for x: float in [-14, 0, 14]: if not shaded(at + Vector2(x, 0)): lit += 1 / 3.0
	life = clampf(life - lit * dt / KILL if lit > 0 else life + dt / 1.6, 0, 1)
	if life <= 0: _take(); return
	if t > LAST[part] and look == 0: begin(part + 1)

func _raise(a: Array) -> void:
	var b := Pane.new(); b.art = a[1]; b.x = a[2]; b.y = 900; b.v = a[3]; b.t = World.FAR
	var s: Vector2 = Vector2(1600, ROW) if b.art == GATE else SIZES[b.art]; b.w = s.x; b.h = s.y
	if b.art == GATE: b.y = 1060; event.emit(&"stop")      # au-dessus de ses boutons, son titre et sa question
	panes.append(b)
	if b.art >= RED and (_done == 0 or RISE[part][_done - 1][0] != a[0]): noise.emit(&"window")

## Il la cherche de gauche à droite ; dès qu'il annonce son regard, il ne bouge plus.
func _gaze(dt: float) -> void:
	eye.y = lerpf(eye.y, EYE_Y, 1 - exp(-dt * 2.2))
	if look > 0:
		var was := look; look += dt
		if was <= WARN and look > WARN: noise.emit(&"alarm")
		if look > WARN + BLAZE: look = 0
	else:
		eye.x += clampf(clampf(at.x, 300, 1300) - eye.x, -190 * dt, 190 * dt)
		if _looked < LOOKS[part].size() and t >= LOOKS[part][_looked]: _looked += 1; look = .0001; noise.emit(&"spot"); event.emit(&"look")
	var want := 1.3 if look > WARN else lerpf(DIM, .62, look / WARN) if look > 0 else DIM
	glare = lerpf(glare, want, 1 - exp(-dt * (16 if look > WARN else 5)))

func _fall(dt: float) -> void:
	if lunge > 0: v = dir * LUNGE
	else:
		var want := steer.normalized() * SPEED if keys else ((aim - at) * 6).limit_length(SPEED)
		v = v.lerp(want, 1 - exp(-dt * 10))
	for i in 4:
		var was := at.y; at += v * dt / 4; at.y = maxf(at.y, minf(was, CEIL)); _meet()      # en quatre pas : en fonçant, elle traverserait un bord
	at = at.clamp(Vector2(R, 60), Vector2(1600 - R, 862))

## Contre une fenêtre : elle est repoussée du côté le plus proche. Celles de ROGUE cèdent si elle fonce.
func _meet() -> void:
	for b: Pane in panes.duplicate():
		var r := Rect2(b.x, b.y, b.w, b.h).grow(R)
		if b.ash > 0 or not r.has_point(at): continue
		if lunge > 0 and b.art == RED:
			panes.erase(b); broken += 1; lunge = maxf(lunge, .10); noise.emit(&"smash"); event.emit(&"broke"); continue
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
