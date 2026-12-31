class_name Swarm extends RefCounted
## La vie de Thread Forest : de petits programmes au travail. Des porteurs filent sur leurs pistes, en boucle, un bloc sur la
## tête ; des trieuses rangent des colonnes. Aucun affichage, et aucun effet sur MODE 4, les puzzles ou les combats.
##
## Ils servent d'alarme : ils se figent dès qu'un regard de ROGUE approche, un peu avant qu'il n'arrive.
## Et ils ont un prix : arrêter un programme arrête ceux qui travaillaient pour lui, donc l'alarme à cet endroit.
## Ce qui est loin de l'écran ne bouge pas : personne ne le voit.

const STEP := 4.0                        # un point de piste tous les…
const SPAN := 18.0                       # d'un porteur à celui de devant
const SIDE := 8.0                        # chacun tient sa droite
const PACE := 400.0                      # MODE 4 marche à 300
const FULL := 24                         # une pile pleine est avalée d'un coup
const NEAR := 58.0                       # ils contournent MODE 4 d'aussi loin, et le pointeur de la moitié
const EARLY := Vector2(150, .26)         # de combien ils devancent un regard : portée, angle
const HELD := .45                        # le regard passé, ils attendent encore un peu
const SORT := 330.0

class Pile:
	var at := Vector2.ZERO
	var n := 0
	var tint := 0
	var flash := 0.0                     # elle vient d'être avalée

class Lane:
	var who: World.Program               # celui qui les fait travailler ; null : personne
	var way := PackedVector2Array()      # l'aller et le retour, bout à bout : une boucle
	var long := 0.0
	var box := Rect2()
	var piles: Array[Pile] = [Pile.new(), Pile.new()]      # au début, et à mi-chemin
	var pace := PACE
	var gate := 0.0                      # une file d'attente : un seul passe à chaque fois que ce temps s'écoule
	var lazy := false                    # ils dorment
	var back := false                    # ils ramènent tout au point de départ, puis recommencent
	var tint := -1                       # leur couleur ; -1 : chacun la sienne
	var dead := false
	var since := 99.0
	var _next := 0.0
	# les porteurs, du dernier au premier : i + 1 est juste devant i
	var s := PackedFloat32Array()        # chemin fait
	var load := PackedInt32Array()       # couleur du bloc ; -1 : rien
	var nap := PackedFloat32Array()      # figé encore ce temps
	var off := PackedVector2Array()      # écart, pour contourner quelqu'un
	var luck := PackedFloat32Array()     # un nombre à chacun, pour qu'ils ne fassent pas tout ensemble
	var on := PackedByteArray()          # 1 : il avance ; 2 : il s'est figé parce qu'un regard approche
	func spot(i: int) -> Vector2: return way[int(s[i] / STEP) % way.size()] + off[i]
	func heading(i: int) -> Vector2: var k := int(s[i] / STEP); return way[k % way.size()].direction_to(way[(k + 2) % way.size()])

class Hand:                              # une petite main de la trieuse
	var at := Vector2.ZERO
	var i := -1                          # la colonne qu'elle va échanger avec la suivante
	var t := 0.0
	var luck := 0.0

class Sorter:
	var box := Rect2()
	var v := PackedInt32Array()          # hauteur des colonnes, 1 à 9
	var hands: Array[Hand] = []
	var done := 0.0                      # tout est rangé, depuis…
	var still := 0.0
	func column(i: int) -> Vector2: return Vector2(box.position.x + (i + .5) * box.size.x / v.size(), box.end.y)

var quiet: Array[Rect2] = []             # les puzzles et la cache : aucun regard n'y entre (World.hushed)
var lanes: Array[Lane] = []
var sorters: Array[Sorter] = []
var litter: Array[Vector3] = []          # blocs lâchés : x, y, couleur
var scare := 0.0                         # combat : 1, ils ont tous disparu
var bustle := 0.0                        # combien courent à l'écran, de 0 à 1 : le bruit de leurs pas
var hush := 0                            # combien se sont figés près de MODE 4
var words := ""                          # ce que dit l'un d'eux
var words_at := Vector2.ZERO
var words_t := 0.0
var _who: Lane
var _who_i := 0
var _wait := 4.0
var _turn := 0
var _r := RandomNumberGenerator.new()

func _init(w: World, d: Dictionary) -> void:
	_r.seed = 12
	for z in w.zones.slice(1): quiet.append(z.box)
	quiet.append(w.rooms[0][0])
	for l: Dictionary in d.lanes: _lay(l, w.programs)
	for b: Array in d.sorters:
		var o := Sorter.new()
		o.box = Rect2(b[0], b[1], b[2], b[3])
		for i in int(b[2] / 20): o.v.append(1)
		_mess(o)
		for i in o.v.size() / 2 - 1: var h := Hand.new(); h.at = o.column(i * 2) + Vector2(0, 12); h.luck = _r.randf(); o.hands.append(h)
		sorters.append(o)

func _lay(d: Dictionary, programs: Array[World.Program]) -> void:
	var l := Lane.new()
	var line := PackedVector2Array()
	for p: Array in d.p: line.append(Vector2(p[0], p[1]))
	if d.has("loop"): line.append(line[0]); l.way = _even(line)
	else:
		line = _round(line)
		var there := _beside(line, SIDE); line.reverse()
		there.append_array(_beside(line, SIDE)); there.append(there[0]); l.way = _even(there)
	l.long = l.way.size() * STEP
	l.box = Rect2(l.way[0], Vector2.ZERO)
	for p in l.way: l.box = l.box.expand(p)
	var half := l.way.size() / 2
	for k in 2:                          # les piles sont au-delà des bouts, ou au bord de la ronde
		var here := l.way[half * k]
		l.piles[k].at = here + (l.box.get_center().direction_to(here) * 22 if d.has("loop") else l.way[posmod(half * k - 8, l.way.size())].direction_to(l.way[posmod(half * k - 4, l.way.size())]) * 30)
		l.piles[k].n = _r.randi_range(0, FULL - 4); l.piles[k].tint = _r.randi_range(0, 5)
	for q in programs: if q.name == d.by: l.who = q
	var n := int(l.long / 48)
	if l.who == null: l.pace = [PACE, 560.0, 300.0][lanes.size() % 3]      # des pressés, et des très pressés
	var close := 26.0
	if l.who and lanes.size() < programs.size():      # la ronde d'un programme a ses habitudes
		match l.who.name:
			"idle_0": l.lazy = true; l.pace = 70; n = 13; l.tint = 0
			"counter": l.pace = 330; l.tint = 1; n = 18
			"wait_17": l.gate = 1.1; l.tint = 2; n = 17
			"zombie_9": l.back = true; l.pace = 120; l.tint = 3; n = 16; l.piles[0].n = FULL; l.piles[1].n = 0
			"shade_d": l.pace = 210; l.tint = 4; n = 16
			"lock_4": l.pace = 300; l.tint = 5; n = 12
	elif l.who: l.tint = {counter = 1, wait_17 = 2, zombie_9 = 3, shade_d = 4, lock_4 = 5}[l.who.name]
	var at := 0.0
	for i in n:                          # par petits groupes
		at += close if i % 6 else maxf(close, l.long / n * 6 - close * 5)
		l.s.append(fmod(at, l.long)); l.load.append(-1 if l.lazy or l.back or _r.randf() < .25 else _r.randi_range(0, 5))
		l.nap.append(_r.randf_range(1, 14) if l.lazy else 0.0); l.off.append(Vector2.ZERO); l.luck.append(_r.randf()); l.on.append(1)
	lanes.append(l)

## Les coudes s'arrondissent.
static func _round(p: PackedVector2Array) -> PackedVector2Array:
	for turn in 2:
		var o := PackedVector2Array([p[0]])
		for i in range(1, p.size() - 1):
			var a := p[i].direction_to(p[i - 1]) * minf(26.0 / (turn * 2 + 1), p[i].distance_to(p[i - 1]) * .3); var b := p[i].direction_to(p[i + 1]) * minf(26.0 / (turn * 2 + 1), p[i].distance_to(p[i + 1]) * .3)
			o.append(p[i] + a); o.append(p[i] + b)
		o.append(p[-1]); p = o
	return p

static func _beside(p: PackedVector2Array, by: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in p.size():
		var a := (p[i] - p[i - 1]).normalized() if i else (p[1] - p[0]).normalized()
		var b := (p[i + 1] - p[i]).normalized() if i < p.size() - 1 else a
		o.append(p[i] - (a.orthogonal() + b.orthogonal()).normalized() * by)
	return o

## La même ligne, avec un point tous les STEP.
static func _even(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array(); var left := 0.0
	for i in p.size() - 1:
		var far := p[i].distance_to(p[i + 1])
		while left < far: o.append(p[i].move_toward(p[i + 1], left)); left += STEP
		left -= far
	return o

func _mess(o: Sorter) -> void:
	o.done = 0
	for i in o.v.size(): o.v[i] = _r.randi_range(1, 9)

# ---------- une image ----------

## her : MODE 4 ; pointer : la souris, sur la carte ; view : ce que montre l'écran ; hunted : un combat est en cours.
func step(w: World, dt: float, her: Vector2, pointer: Vector2, view: Rect2, hunted := false) -> void:
	scare = move_toward(scare, 1.0 if hunted else 0.0, dt * (2.4 if hunted else .45))
	_turn += 1; hush = 0
	var eyes := _eyes(w); var seen := view.grow(60); var run := 0
	for l in lanes:
		if l.who and l.who.dead != l.dead: _close(l)
		if l.box.grow(20).intersects(seen): run += _run(l, dt, her, pointer, seen, eyes, w.grip_t / World.HOLD if l.who and w.grip == l.who else 0.0)
	for o in sorters: if o.box.grow(60).intersects(seen): run += _sort(o, dt, eyes)
	bustle = lerpf(bustle, minf(1, run / 60.0) * (1 - scare), 1 - exp(-dt * 7))
	_talk(dt, her, view)

## Un programme vient de s'arrêter, ou de repartir. Les siens lâchent tout.
func _close(l: Lane) -> void:
	l.dead = l.who.dead; l.since = l.who.since
	if l.dead: return
	litter.clear()                       # tout recommence
	for i in l.s.size(): l.nap[i] = _r.randf_range(1, 14) if l.lazy else 0.0

## Ce qui regarde en ce moment : place, direction, portée, angle, halo.
func _eyes(world: World) -> Array[PackedFloat32Array]:
	var o: Array[PackedFloat32Array] = []
	if world.eye_open(): o.append(PackedFloat32Array([world.eye.x, world.eye.y, world.gaze, World.EYE_REACH, World.EYE_CONE, World.EYE_AURA]))
	for q in world.patrols: if world.looking(q): o.append(PackedFloat32Array([q.at.x, q.at.y, q.dir, World.WATCH_REACH, World.WATCH_CONE, World.WATCH_AURA]))
	return o

## Un regard approche-t-il de p ? Ils n'attendent pas d'être éclairés, et une ombre ne les rassure pas.
func dread(p: Vector2, eyes: Array[PackedFloat32Array]) -> bool:
	for e in eyes:
		var d := p - Vector2(e[0], e[1]); var far := d.length()
		if far > e[3] + EARLY.x or far > e[5] + 50 and absf(angle_difference(e[2], d.angle())) > e[4] + EARLY.y: continue
		return not quiet.any(func(r: Rect2) -> bool: return r.has_point(p))
	return false

func _run(l: Lane, dt: float, her: Vector2, pointer: Vector2, seen: Rect2, eyes: Array[PackedFloat32Array], pull: float) -> int:      # pull : on tient le bouton sur leur programme, ils s'arrêtent un à un
	var n := l.s.size(); var run := 0; var soft := 1 - exp(-dt * 12)
	l.since += dt; l._next = maxf(0, l._next - dt)
	for p in l.piles: p.flash = maxf(0, p.flash - dt * 3)
	for i in range(n - 1, -1, -1):
		var p := l.way[int(l.s[i] / STEP) % l.way.size()]; var here := seen.has_point(p); var luck := l.luck[i]
		if here:                         # il s'écarte, puis revient dans sa file
			var want := Vector2.ZERO
			for q: Array in [[her, NEAR], [pointer, NEAR * .5]]:
				var d: Vector2 = p + l.off[i] * .5 - q[0]; var far := d.length()
				if far < q[1]: want += (d / maxf(far, 1) if far > 1 else Vector2.UP) * (q[1] - far)
			l.off[i] = l.off[i].lerp(want, soft)
			if (i + _turn) % 4 == 0 and not l.lazy and not l.dead and dread(p, eyes): l.nap[i] = HELD + .5 * luck; l.on[i] = 2
		if l.on[i] == 2 and p.distance_squared_to(her) < 176400: hush += 1
		var pace := l.pace * (1 + scare)
		if l.dead:
			if l.lazy or l.back or i:
				if l.since < .15 + luck * .9: pace *= .5
				else:
					l.on[i] = 0
					if l.load[i] >= 0: litter.append(Vector3(p.x + l.off[i].x + 14 * cos(luck * 40), p.y + l.off[i].y + 10 * sin(luck * 40), l.load[i])); l.load[i] = -1
					continue
			else: pace = 46              # un seul continue. personne ne lui a dit
		elif l.nap[i] > 0:
			l.nap[i] -= dt
			if l.nap[i] <= 0: l.on[i] = 1
			elif l.on[i] != 2: l.on[i] = 0
			if l.lazy and l.nap[i] <= 0: l.nap[i] = 0
			continue
		elif pull > luck: l.on[i] = 0; continue
		elif l.lazy and _r.randf() < dt * .7: l.nap[i] = _r.randf_range(5, 16); continue
		l.on[i] = 1
		var room := fposmod(l.s[(i + 1) % n] - l.s[i], l.long) - SPAN if n > 1 else l.long
		var go := clampf(room, 0, pace * dt)
		if go <= 0: l.on[i] = 0; continue
		var was := l.s[i]; var to := was + go; var half := l.long / 2
		if l.gate and to >= l.long:
			if l._next > 0: l.on[i] = 0; continue
			l._next = l.gate
		l.s[i] = fmod(to, l.long)
		if to >= l.long: _station(l, i, 0)
		elif was < half and to >= half: _station(l, i, 1)
		if here: run += 1
	return run

## Au bout de la piste : il pose son bloc, et en prend un autre.
func _station(l: Lane, i: int, k: int) -> void:
	var p := l.piles[k]
	if l.dead: return
	if l.back:                           # d'une pile à l'autre, puis dans l'autre sens. Depuis 1994
		if p.tint == 0 and l.load[i] < 0 and p.n > 0: p.n -= 1; l.load[i] = 3
		elif p.tint != 0 and l.load[i] >= 0: p.n += 1; l.load[i] = -1
		if p.tint != 0 and p.n >= FULL: p.tint = 0; l.piles[1 - k].tint = 1
		return
	if l.lazy: return
	if l.load[i] >= 0:
		p.n += 1; p.tint = l.load[i]; l.load[i] = -1
		if p.n > FULL: p.n = 0; p.flash = 1
	if _r.randf() < .8: l.load[i] = _r.randi_range(0, 5)

## Deux colonnes voisines mal rangées : on les échange. Quand tout est rangé, tout s'écroule, et on recommence.
func _sort(o: Sorter, dt: float, eyes: Array[PackedFloat32Array]) -> int:
	if _turn % 4 == 0 and dread(o.box.get_center(), eyes): o.still = HELD
	o.still = maxf(0, o.still - dt)
	if o.still > 0: return 0
	if o.done > 0:
		o.done += dt
		if o.done > 1.6: _mess(o)
		return o.hands.size()
	var left := false
	for h in o.hands:
		if h.i >= 0:
			var to := (o.column(h.i) + o.column(h.i + 1)) / 2 + Vector2(0, 12)
			h.at = h.at.move_toward(to, SORT * dt); left = true
			if h.at.distance_to(to) > 1: continue
			h.t += dt
			if h.t < .09: continue
			var a := o.v[h.i]; o.v[h.i] = o.v[h.i + 1]; o.v[h.i + 1] = a; h.i = -1; h.t = 0
			continue
		var best := -1
		for i in o.v.size() - 1:
			if o.v[i] <= o.v[i + 1] or o.hands.any(func(q: Hand) -> bool: return q.i >= 0 and absi(q.i - i) < 2): continue
			if best < 0 or absf(o.column(i).x - h.at.x) < absf(o.column(best).x - h.at.x): best = i
		if best >= 0: h.i = best; left = true
	if not left: o.done = .001
	return o.hands.size()

## De temps en temps, quelques mots. Un seul à la fois, et jamais quand ROGUE doute.
func _talk(dt: float, her: Vector2, view: Rect2) -> void:
	if words_t > 0:
		words_t -= dt; words_at = _who.spot(_who_i)
		if scare > 0 or not view.has_point(words_at): words_t = 0
		return
	_wait -= dt
	if _wait > 0 or scare > 0 or lanes.is_empty(): return
	_wait = .5
	for turn in 12:
		var l := lanes[_r.randi_range(0, lanes.size() - 1)]; var i := _r.randi_range(0, l.s.size() - 1); var p := l.spot(i)
		if not view.grow(-80).has_point(p) or p.distance_to(her) > 330: continue
		var all: Array = Texts.MUTTER.lost if l.dead else Texts.MUTTER.asleep if l.lazy else Texts.MUTTER.hush if l.on[i] == 2 else Texts.MUTTER.work
		_who = l; _who_i = i; words = all[_r.randi_range(0, all.size() - 1)]; words_t = 2.0; words_at = p; _wait = _r.randf_range(3.5, 8)
		return
