class_name Fight extends RefCounted
## Prototype de combat contre les Sentinelles. Aucun affichage ici : arena.gd dessine, main.gd transmet les commandes.
##
## Le dilemme : un seul bouclier pour deux menaces. Tourné vers la lampe il fait de l'ombre, tourné vers la Sentinelle
## il arrête sa charge. Les Sentinelles se placent exprès à l'opposé de la lampe.

signal noise(sound: StringName)
signal spoken(text: String)
signal spark(at: Vector2, dir: Vector2, kind: int, count: int)      # kind : 0 encre, 1 métal, 2 éclat de fenêtre

# ---------- réglages : tout ce qui change la sensation est ici ----------
const FIELD := Rect2(0, 36, 1600, 864)
const INK := 100.0                       # sa vie
const LIGHT_DRAIN := 21.0                # encre perdue par seconde en pleine lumière
const SHADE_GAIN := 8.0                  # encre rendue par seconde dans l'ombre
const HIT_COST := 26.0
const KILL_GAIN := 15.0
const SPEED := 340.0
const GUARD_SPEED := 175.0
const DASH_SPEED := 1080.0
const DASH_TIME := .16
const DASH_REST := .55
const REACH := 88.0                      # épée
const ARC := 1.15                        # demi-angle, en radians
const SWING := .15
const SWING_REST := .27
const SHIELD := Vector2(9, 46)           # demi-épaisseur, demi-largeur
const SHIELD_AT := 38.0
const SHADOW_T := 30.0                   # en combat une ombre va jusqu'au bord : plus lisible que l'ombre courte des puzzles
const GUARD_ANGLE := 1.0
const PERFECT := .2                      # bouclier levé depuis moins longtemps que ça : parade parfaite
const BODY := 17.0
const FOE := 25.0
const FOE_HP := 5
const FOE_SPEED := 175.0
const WARN := .62                        # annonce de la charge
const CHARGE_SPEED := 980.0
const CHARGE_LENGTH := 500.0
const RECOVER := .75
const STUN := 1.35
const PANE_DRAG := 3.0
const PANE_HP := 3
const CONE := .40                        # demi-angle du faisceau
## Par vague : sentinelles en tout, en même temps, charges simultanées, vitesse de rotation du faisceau.
const WAVES := [[1, 1, 1, .42], [2, 2, 1, .5], [4, 2, 1, .56], [5, 3, 1, .62], [6, 3, 2, .68], [8, 3, 2, .74], [10, 4, 2, .8]]

enum { ARRIVE, STALK, AIM, CHARGE, REST, STUNNED }

class Pane:                              # fenêtre : un abri qu'on peut pousser
	var box: Rect2
	var v := Vector2.ZERO
	var hp := PANE_HP
	var kind := 0
	var thrown := false                  # lancée à l'épée : elle blesse
	var struck := []
	var shown := 0.0

class Foe:
	var at: Vector2
	var v := Vector2.ZERO
	var hp := FOE_HP
	var state := ARRIVE
	var clock := .9
	var dir := Vector2.RIGHT
	var left := 0.0                      # longueur de charge restante
	var patience := 0.0
	var slot := 0
	var flash := 0.0
	var swing_seen := -1

var panes: Array[Pane] = []
var foes: Array[Foe] = []
var wave := 0
var to_come := 0
var pause := 0.0
var time := 0.0
var restarts := 0
var parries := 0
var won := false
var freeze := 0.0                        # arrêt sur image à l'impact
var burst := 0.0

# commandes
var steer := Vector2.ZERO
var aim_at := Vector2(1200, 450)
var guard := false

# MIA
var at := Vector2(260, 470)
var v := Vector2.ZERO
var aim := Vector2.RIGHT
var ink := INK
var light := 0.0                         # part de son corps éclairée, 0 à 1
var shade_for := 0.0
var dead := 0.0
var safe_for := 0.0                      # invulnérable après un coup
var dash := 0.0
var dash_rest := 0.0
var dash_dir := Vector2.RIGHT
var swing := 0.0
var swing_rest := 0.0
var swing_id := 0
var swing_side := 1.0
var combo := 0
var _combo_t := 0.0
var _slash_wish := 0.0
var _dash_wish := 0.0
var guarding := false
var guard_for := 0.0
var _scorch := 0.0
var trail: Array[Vector2] = []

# lampe
var lamp := Vector2(1380, 180)
var lamp_a := -.6
var beam := PI
var lamp_off := 0.0
var _seen := 0.0
var _slot := 0
var _reopen := 0.0

func start() -> void:
	time = 0; restarts = 0; parries = 0; won = false; wave = 0
	_begin_wave()

func restart_wave() -> void:
	if won: start()
	else: restarts += 1; _begin_wave()

func _begin_wave() -> void:
	foes.clear(); panes.clear()
	for p: Array in [[430, 330, 300, 186, 0], [1010, 180, 230, 150, 1], [900, 610, 260, 160, 2], [300, 660, 210, 130, 3]]: _open(p)
	for p in panes: p.shown = 1
	at = Vector2(250, 520); v = Vector2.ZERO; ink = INK; dead = 0; safe_for = 1; dash = 0; swing = 0; guard_for = 0
	trail.clear()
	for i in 7: trail.append(at)
	lamp_off = 0; _seen = 0; freeze = 0
	to_come = WAVES[wave][0]; pause = 1.4
	burst = .8
	noise.emit(&"hiss"); spoken.emit(Texts.wave(wave, WAVES.size()))

func _open(p: Array) -> void:
	var w := Pane.new()
	w.box = Rect2(p[0], p[1], p[2], p[3]); w.kind = p[4]
	panes.append(w)

# ---------- commandes instantanées, gardées un court instant pour ne jamais « avaler » un clic ----------

func slash() -> void: _slash_wish = .16
func dodge() -> void: _dash_wish = .14

# ---------- lumière ----------

## La fenêtre (rectangle droit) est-elle entre la lampe et ce point ? Même règle que les puzzles.
static func _blocks(l: Vector2, p: Vector2, r: Rect2, t: float) -> bool:
	var a := 1 / (1 + t)
	var c := 1.0
	var d := p - l
	for i in 2:
		var lo := r.position[i] - l[i]
		var hi := r.end[i] - l[i]
		if absf(d[i]) < 1e-4:
			if lo > 0 or hi < 0: return false
		else:
			a = maxf(a, minf(lo / d[i], hi / d[i])); c = minf(c, maxf(lo / d[i], hi / d[i]))
	return a <= c

func shield_center() -> Vector2: return at + aim * SHIELD_AT

func in_beam(p: Vector2) -> bool:
	return lamp_off <= 0 and absf(angle_difference(beam, (p - lamp).angle())) < CONE

func lit(p: Vector2) -> bool:
	if not in_beam(p): return false
	for w in panes:
		if w.shown > .5 and _blocks(lamp, p, w.box, SHADOW_T): return false
	for f in foes:
		if f.state != ARRIVE and _blocks(lamp, p, Rect2(f.at - Vector2(FOE, FOE), Vector2(FOE, FOE) * 2), SHADOW_T): return false
	if guarding:                         # le bouclier est incliné : on tourne le monde plutôt que lui
		var o := shield_center()
		var turn := -aim.angle()
		if _blocks((lamp - o).rotated(turn), (p - o).rotated(turn), Rect2(-SHIELD, SHIELD * 2), SHADOW_T): return false
	return true

func covered() -> Pane:                  # la fenêtre sous laquelle elle se cache, ou null
	for w in panes:
		if w.shown > .5 and w.box.has_point(at): return w
	return null

# ---------- déroulé ----------

func frame(dt: float) -> void:
	if freeze > 0: freeze -= dt; return
	var n := maxi(1, ceili(dt / .009))
	for i in n:
		_step(dt / n)
		if freeze > 0: break

func _step(dt: float) -> void:
	_move_lamp(dt)
	_move_panes(dt)
	if won: _drag_trail(dt); return
	if dead > 0:
		dead -= dt
		if dead <= 0: restart_wave()
		return
	time += dt
	_move_mia(dt)
	_swing(dt)
	for f in foes.duplicate(): _move_foe(f, dt)
	_expose(dt)
	_drag_trail(dt)
	_run_wave(dt)

func _run_wave(dt: float) -> void:
	_reopen -= dt
	if panes.size() < 4 and _reopen <= 0:
		_reopen = 5
		for i in 40:                     # une nouvelle fenêtre s'ouvre là où il y a de la place
			var s := Vector2(randf_range(200, 270), randf_range(130, 170))
			var r := Rect2(Vector2(randf_range(80, 1520 - s.x), randf_range(90, 840 - s.y)), s)
			if panes.any(func(w: Pane) -> bool: return w.box.grow(40).intersects(r)) or r.grow(60).has_point(at): continue
			_open([r.position.x, r.position.y, s.x, s.y, randi_range(1, 3)]); noise.emit(&"window")
			break
	if pause > 0: pause -= dt; return
	if to_come == 0 and foes.is_empty():
		if wave == WAVES.size() - 1:
			won = true; burst = 1; noise.emit(&"swallow"); spoken.emit(Texts.FIGHT_WON)
			return
		wave += 1; to_come = WAVES[wave][0]; pause = 2.6
		ink = minf(INK, ink + 45)
		noise.emit(&"wave"); spoken.emit(Texts.wave(wave, WAVES.size()))
	elif to_come > 0 and foes.size() < WAVES[wave][1]:
		var f := Foe.new()
		var a := (at - FIELD.get_center()).angle() + PI + randf_range(-1.1, 1.1)      # loin d'elle
		f.at = FIELD.get_center() + Vector2(cos(a) * 690, sin(a) * 340)
		_slot += 1; f.slot = _slot % 3
		foes.append(f); to_come -= 1; pause = .5
		noise.emit(&"alert")

# ---------- la lampe appartient à l'ennemi ----------

func _move_lamp(dt: float) -> void:
	lamp_off = maxf(0, lamp_off - dt)
	lamp_a += dt * .11
	lamp = FIELD.get_center() + Vector2(cos(lamp_a) * 715, sin(lamp_a) * 350)
	_seen = 1.6 if light > 0 else maxf(0, _seen - dt)
	var turn: float = WAVES[wave][3]
	var want := (at - lamp).angle()
	if _seen <= 0:                       # elle l'a perdue : elle balaie autour du centre
		want = (FIELD.get_center() - lamp).angle() + .85 * sin(time * .55)
		turn *= .9
	beam += clampf(angle_difference(beam, want), -turn * dt, turn * dt)

func _expose(dt: float) -> void:
	var side := (at - lamp).normalized().orthogonal() * BODY * .8
	light = (float(lit(at)) + float(lit(at + side)) + float(lit(at - side))) / 3
	if light > 0:
		shade_for = 0
		ink -= LIGHT_DRAIN * light * dt
		_scorch -= dt * light
		if _scorch <= 0: _scorch = .22; noise.emit(&"scorch"); spark.emit(at, (at - lamp).normalized(), 0, 2)
	else:
		shade_for += dt
		if shade_for > .35: ink = minf(INK, ink + SHADE_GAIN * dt)
	if ink <= 0: _die()

func _die() -> void:
	ink = 0; dead = 1.3; guarding = false; burst = 1; freeze = .12
	noise.emit(&"melt"); spoken.emit(Texts.MELTED[1]); spark.emit(at, Vector2.ZERO, 0, 40)

# ---------- fenêtres ----------

func _move_panes(dt: float) -> void:
	for w: Pane in panes.duplicate():
		w.shown = minf(1, w.shown + dt * 4)
		if w.hp <= 0:
			panes.erase(w); _reopen = 4
			spark.emit(w.box.get_center(), Vector2.ZERO, 2, 26); noise.emit(&"close")
			continue
		if w.box.grow(24).has_point(lamp):   # posée sur la lampe, elle éteindrait toute l'arène : la lampe la repousse
			w.v = w.v.lerp((FIELD.get_center() - lamp).normalized() * 420, 1 - exp(-dt * 6))
		if w.v.length() < 8: w.v = Vector2.ZERO; w.thrown = false; continue
		w.box.position += w.v * dt
		w.v *= exp(-PANE_DRAG * dt)
		for i in 2:                      # rebond sur les bords
			if w.box.position[i] < FIELD.position[i]: w.box.position[i] = FIELD.position[i]; w.v[i] = absf(w.v[i]) * .45
			if w.box.end[i] > FIELD.end[i]: w.box.position[i] = FIELD.end[i] - w.box.size[i]; w.v[i] = -absf(w.v[i]) * .45
		for o in panes:                  # une fenêtre en pousse une autre, comme au billard
			if o == w or not o.box.intersects(w.box): continue
			var cut := w.box.intersection(o.box).size
			var axis := 0 if cut.x < cut.y else 1
			var s := signf(o.box.get_center()[axis] - w.box.get_center()[axis])
			w.box.position[axis] -= s * cut[axis]
			if w.v[axis] * s > 0:
				o.v[axis] = w.v[axis] * .85; o.thrown = w.thrown; o.struck = w.struck.duplicate()
				w.v[axis] *= .1
				noise.emit(&"thud")
		if w.thrown and w.v.length() > 190:
			for f: Foe in foes.duplicate():
				if f.state != ARRIVE and f not in w.struck and w.box.grow(FOE + 8).has_point(f.at):
					w.struck.append(f); w.v *= .55
					_hurt(f, 2, w.v.normalized(), 520); _stun(f, 1.0)

func _shove(w: Pane, dir: Vector2, speed: float, thrown: bool) -> void:
	w.v = dir * speed; w.thrown = thrown; w.struck = []

# ---------- MIA ----------

func _move_mia(dt: float) -> void:
	safe_for -= dt; dash_rest -= dt; _dash_wish -= dt; _slash_wish -= dt
	if at.distance_to(aim_at) > 4: aim = at.direction_to(aim_at)
	guarding = guard and swing <= 0 and dash <= 0
	guard_for = guard_for + dt if guarding else 0.0
	if _dash_wish > 0 and dash_rest <= 0:
		_dash_wish = 0; dash = DASH_TIME; dash_rest = DASH_TIME + DASH_REST; swing = 0
		dash_dir = steer.normalized() if steer.length() > .1 else aim
		noise.emit(&"dash"); spark.emit(at, -dash_dir, 0, 8)
	if dash > 0:
		dash -= dt
		v = dash_dir * DASH_SPEED if dash > 0 else dash_dir * SPEED
	else:
		var goal := steer.limit_length(1) * (GUARD_SPEED if guarding else SPEED)
		v = v.lerp(goal, 1 - exp(-dt * (16 if v.length() < SPEED * 1.15 else 7)))
	at += v * dt
	at = at.clamp(FIELD.position + Vector2(BODY, BODY), FIELD.end - Vector2(BODY, BODY))

func _swing(dt: float) -> void:
	swing_rest -= dt; _combo_t -= dt
	if _slash_wish > 0 and swing_rest <= 0 and dash <= 0:
		_slash_wish = 0
		combo = (combo + 1) % 3 if _combo_t > 0 else 0
		_combo_t = .55
		swing = SWING; swing_rest = SWING_REST if combo < 2 else SWING_REST + .16
		swing_id += 1; swing_side = -swing_side
		v += aim * (240 if combo < 2 else 420)
		noise.emit(&"slash" if combo < 2 else &"slash_heavy")
	if swing <= 0: return
	swing -= dt
	var heavy := combo == 2
	var reach := REACH * (1.2 if heavy else 1.0)
	for f: Foe in foes.duplicate():
		if f.swing_seen == swing_id or f.state == ARRIVE: continue
		var d := f.at - at
		if d.length() < reach + FOE and (d.length() < FOE + BODY or absf(aim.angle_to(d)) < ARC):
			f.swing_seen = swing_id
			_hurt(f, (2 if heavy else 1) + (1 if f.state == STUNNED else 0), aim, 620 if heavy else 300)
	for w in panes:                      # l'épée lance aussi les fenêtres, même celle qui l'abrite
		if w.struck.has(-swing_id): continue
		var near := at.clamp(w.box.position, w.box.end)
		if w.box.has_point(at) or at.distance_to(near) < reach and absf(aim.angle_to(near - at)) < ARC * .8:
			_shove(w, aim, 1050 if heavy else 720, true)
			w.struck = [-swing_id]
			noise.emit(&"window"); spark.emit(near, aim, 1, 5)

func _drag_trail(dt: float) -> void:
	var p := at
	for i in trail.size():
		trail[i] = trail[i].lerp(p, minf(1, dt * (45 if i == 0 else 22)))
		p = trail[i]
	trail[0] = at

# ---------- Sentinelles ----------

func _hurt(f: Foe, damage: int, dir: Vector2, push: float) -> void:
	f.hp -= damage; f.flash = .12
	if f.state != CHARGE: f.v = dir * push
	freeze = maxf(freeze, .045 if damage < 2 else .08); burst = maxf(burst, .12)
	noise.emit(&"hit"); spark.emit(f.at, dir, 1, 9)
	if f.hp > 0: return
	foes.erase(f)
	ink = minf(INK, ink + KILL_GAIN); freeze = .11; burst = .35
	noise.emit(&"kill"); spark.emit(f.at, dir, 1, 34)

func _stun(f: Foe, seconds: float) -> void:
	f.state = STUNNED; f.clock = seconds

func _move_foe(f: Foe, dt: float) -> void:
	if f.hp <= 0: return
	f.clock -= dt; f.flash = maxf(0, f.flash - dt)
	var to := at - f.at
	match f.state:
		ARRIVE:
			if f.clock <= 0: f.state = STALK; f.clock = randf_range(.4, .9)
		STALK:
			# elle vise la place opposée à la lampe : MIA se retrouve entre la lumière et le coup
			var back := (at - lamp).normalized().rotated([0.0, .8, -.8][f.slot])
			var spot := (at + back * 270).clamp(FIELD.position + Vector2(45, 45), FIELD.end - Vector2(45, 45))
			var go := f.at.direction_to(spot) * FOE_SPEED * minf(1, f.at.distance_to(spot) / 40)
			for o in foes:
				if o != f and o.at.distance_to(f.at) < 90: go += (f.at - o.at).normalized() * 110
			f.v = f.v.lerp(go, 1 - exp(-dt * 5))
			f.dir = f.dir.slerp(to.normalized(), minf(1, dt * 8)) if to.length() > 1 else f.dir
			f.patience += dt
			var busy := foes.filter(func(o: Foe) -> bool: return o.state in [AIM, CHARGE]).size()
			var hidden := covered() != null
			if f.clock <= 0 and busy < WAVES[wave][2] and to.length() < 440 and (not hidden or f.patience > 2.2):
				f.state = AIM; f.clock = WARN; f.patience = 0
				noise.emit(&"warn")
		AIM:
			f.v *= exp(-dt * 9)
			if f.clock > .2: f.dir = f.dir.slerp(to.normalized(), minf(1, dt * 12)) if to.length() > 1 else f.dir
			if f.clock <= 0: f.state = CHARGE; f.left = CHARGE_LENGTH; noise.emit(&"charge")
		CHARGE:
			f.v = f.dir * CHARGE_SPEED
			f.left -= CHARGE_SPEED * dt
			if f.left <= 0: f.state = REST; f.clock = RECOVER
		REST, STUNNED:
			f.v *= exp(-dt * 6)
			if f.clock <= 0: f.state = STALK; f.clock = randf_range(.5, 1.2)
	f.at += f.v * dt
	var kept := f.at.clamp(FIELD.position + Vector2(FOE, FOE), FIELD.end - Vector2(FOE, FOE))
	if kept != f.at and f.state == CHARGE: _stun(f, .7); f.v = -f.dir * 200; noise.emit(&"thud"); burst = maxf(burst, .1)
	f.at = kept
	_bump_panes(f)
	if f.state == CHARGE: _charge_contacts(f)

func _bump_panes(f: Foe) -> void:
	for w in panes:
		if w.shown < .5 or f.state == ARRIVE: continue
		var near := f.at.clamp(w.box.position, w.box.end)
		var d := f.at - near
		if d.length() >= FOE: continue
		if f.state == CHARGE:            # elle s'écrase dans la fenêtre : l'abri a servi, mais il glisse et s'abîme
			_shove(w, f.dir, 560, false)
			w.hp -= 1
			_stun(f, STUN); f.v = -f.dir * 260
			freeze = .06; burst = maxf(burst, .2)
			noise.emit(&"crash"); spark.emit(near, -f.dir, 2, 14)
		if d == Vector2.ZERO:            # entièrement dedans : on sort par le côté le plus proche
			var c := f.at - w.box.get_center()
			var room := w.box.size / 2 - c.abs()
			var axis := 0 if room.x < room.y else 1
			f.at[axis] += (room[axis] + FOE) * (1.0 if c[axis] >= 0 else -1.0)
		else: f.at = near + d.normalized() * FOE

func _charge_contacts(f: Foe) -> void:
	for o in foes:                       # une charge mal placée renverse aussi ses semblables
		if o != f and o.state not in [ARRIVE, CHARGE] and o.at.distance_to(f.at) < FOE * 2:
			_hurt(o, 1, f.dir, 420); _stun(o, 1.0); _stun(f, .9); f.v = -f.dir * 200
			return
	var d := f.at - at
	if guarding and d.length() < SHIELD_AT + FOE + 14 and absf(aim.angle_to(d)) < GUARD_ANGLE:
		var perfect := guard_for < PERFECT
		_stun(f, STUN * (1.5 if perfect else 1.0)); f.v = d.normalized() * (560 if perfect else 380)
		v -= d.normalized() * (160 if perfect else 420)
		freeze = .1 if perfect else .06; burst = maxf(burst, .4 if perfect else .15)
		noise.emit(&"parry_perfect" if perfect else &"parry"); spark.emit(shield_center(), aim, 1, 22 if perfect else 10)
		if perfect: parries += 1; lamp_off = 1.8        # la lampe vacille : un moment d'ombre pour attaquer
		return
	if d.length() < FOE + BODY and dash <= 0 and safe_for <= 0 and covered() == null:
		ink -= HIT_COST; safe_for = .8; v = f.dir * 620
		freeze = .1; burst = maxf(burst, .6)
		noise.emit(&"hurt"); spark.emit(at, f.dir, 0, 20)
		if ink <= 0: _die()
