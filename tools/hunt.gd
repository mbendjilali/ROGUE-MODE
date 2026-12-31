extends SceneTree
## Joue les poursuites de la forêt, sans image et sans la sauvegarde : 21 combats, avec un robot qui fonce, un habile, un qui se cache sous
## la fenêtre la plus proche, ou un qui fuit sans jamais frapper. plan : la composition, de 0 à 3 (Fight.HUNTS).
##   godot --headless --path game -s "$PWD/tools/hunt.gd" -- <fonceur|habile|cache|fuyard> <plan> [lieu, de 0 à 6 : lui seul]
## Repère, le 31 décembre 2026, plans 1 et 3, sur 21 : fonceur 15 et 11 victoires, habile 18 et 19 (plus 2 fuites chaque fois), le fuyard
## s'échappe 11 et 5 fois. Le robot « cache » perd toujours au lieu 5, où il n'y a aucune fenêtre. Un combat qui ne finit pas compte dans
## « sans fin » : il doit rester à 0 (avec un seul lieu choisi, les 18 combats non joués y sont comptés).

const DT := 1 / 60.0
const LAG := .22                         # son temps de réaction
const TRIES := 21

var f: Fight
var how := ""
var _seen := []                          # ce qu'il a vu, avec un temps de retard
var _t := 0.0
var _go := Vector2.ZERO
var _turn := 0.0
var _way := PackedVector2Array()         # le chemin du fuyard
var _end := Vector2.INF

func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); how = a[0]; var plan := int(a[1])
	var w := World.new(); var got := {won = 0, hid = 0, fell = 0}; var sum := 0.0; var ink := 0.0
	var spots := [w.saves[1], w.saves[2], w.saves[3], w.saves[4], w.saves[5], Vector2(5900, 4250), Vector2(4300, 4600), w.saves[7], w.saves[8], w.saves[9], Vector2(6250, 5760)]
	var only := int(a[2]) if a.size() > 2 else -1; var here := []; here.resize(spots.size()); here.fill("")
	for i in TRIES:
		if only >= 0 and i % spots.size() != only: continue
		seed(100 + i); w.awake = true; w.dazed = 0
		w._arrive(spots[i % spots.size()]); w.at = (Vector2(w._near(spots[i % spots.size()], 12)) + Vector2(.5, .5)) * 10; w.tail.fill(w.at)
		w.eye = w.at + Vector2.from_angle(randf() * TAU) * 350
		f = Fight.new(); f.hunt(w, Fight.HUNTS[plan]); _seen.clear(); _t = 0; _go = Vector2.ZERO; _turn = 0; _way = []; _end = Vector2.INF
		while _t < 90 and f.outcome == &"":
			if how == "fuyard": _flee()
			else: _fight()
			if how == "cache": _hide()
			f.frame(DT); _t += DT
		if f.outcome != &"": got[String(f.outcome)] += 1
		here[i % spots.size()] += {won = "V", hid = "F", fell = "x"}.get(String(f.outcome), "?")
		sum += _t; ink += maxf(0, f.ink)
	print("%s, plan %d : %d victoires, %d fuites, %d chutes, %d sans fin, sur %d ; %.0f s par combat, %.0f de vie a la fin" % [how, plan, got.won, got.hid, got.fell, TRIES - got.won - got.hid - got.fell, TRIES, sum / TRIES, ink / TRIES])
	print("   par lieu (V victoire, F fuite, x chute) : ", here)
	quit()

## Il suit un vrai chemin vers l'endroit où on le verra le moins, en change toutes les demi-secondes si besoin, et fonce quand une charge arrive.
func _flee() -> void:
	var w := f._world; _turn -= DT; w.at = f.at
	if _turn <= 0:
		_turn = .5; var best := -1e9; var way := PackedVector2Array(); var last := _end
		for k in 13:                     # douze places au hasard, et celle où il allait
			if k == 12 and last == Vector2.INF: continue
			var p := last if k == 12 else f.at + Vector2.from_angle((k + randf()) * TAU / 12) * randf_range(250, 700)
			if not w.dark(p.clamp(Vector2(20, 40), w.size - Vector2(20, 20))): continue
			w.call_to(p, true); var path := w._path.duplicate(); var long := 0.0
			for i in path.size() - 1: long += path[i].distance_to(path[i + 1])
			if path.size() < 2 or path[-1].distance_to(p) > 60 or long > 1300: continue
			var s := (80.0 if k == 12 else 0.0) - (300.0 if f.lit(p) else 0.0) - long * .2; var soon := path[mini(path.size() - 1, 20)]
			for o in f.foes: s += minf(700, o.at.distance_to(p)) / maxi(1, f.foes.size()) + (0.0 if f._sight(o.at, p) else 250.0) - (200.0 if o.at.distance_to(soon) < 130 else 0.0)
			if s > best: best = s; way = path; _end = p
		if way.size() > 1: _way = way; _go = f.at.direction_to(way[mini(way.size() - 1, 4)])
	while _way.size() > 1 and f.at.distance_to(_way[0]) < 40: _way.remove_at(0)
	if _way: _go = f.at.direction_to(_way[0]) if f.at.distance_to(_way[0]) > 12 else Vector2.ZERO
	f.steer = _go; f.aim_at = f.at + _go * 200
	if f.rush_rest <= 0 and f.foes.any(func(o: Fight.Foe) -> bool: return o.state == Fight.CHARGE and o.at.distance_to(f.at) < 300): f.rush()

## Il reste sous la fenêtre la plus proche, et frappe ce qui s'approche.
func _hide() -> void:
	var best: Fight.Pane = null; var near: Fight.Foe = null; var nd := 150.0
	for w in f.panes: if best == null or f.at.distance_to(w.box.get_center()) < f.at.distance_to(best.box.get_center()): best = w
	if best == null: return
	for o in f.foes: if o.there() and o.at.distance_to(f.at) < nd: nd = o.at.distance_to(f.at); near = o
	f.guard = false; f._rush_wish = 0
	var to := best.box.get_center() - f.at; f.steer = to.normalized() if to.length() > 25 else Vector2.ZERO
	f._slash_wish = 0
	if near: f.aim_at = near.at; if near.state in [Fight.REST, Fight.STUNNED, Fight.STALK] and nd < 118: f.slash(); f.release()

func _fight() -> void:
	_seen.append({t = _t, foes = f.foes.map(func(o: Fight.Foe) -> Dictionary: return {at = o.at, state = o.state, dir = o.dir, clock = o.clock})})
	while _seen.size() > 1 and _seen[0].t < _t - LAG: _seen.pop_front()
	f.guard = false; f.steer = Vector2.ZERO
	var best := {}; var danger := {}; var bd := 1e9
	for o: Dictionary in _seen[0].foes:
		if o.state in [Fight.ARRIVE, Fight.AWAY]: continue
		var d: float = o.at.distance_to(f.at) - (250 if o.state in [Fight.STUNNED, Fight.REST] else 0)
		if d < bd: bd = d; best = o
		if o.state in [Fight.AIM, Fight.CHARGE] and o.at.distance_to(f.at) < 520: danger = o
	if best.is_empty():
		if how != "fonceur": _shade()
		return
	f.aim_at = best.at; var to: Vector2 = best.at - f.at; var d := to.length()
	if f.fury >= Fight.FURY:              # l'habile attend d'en avoir deux dans le cadre
		var held := 0
		for o in f.foes: if o.state != Fight.ARRIVE and Rect2(f.at - Fight.SUPER_BOX, Fight.SUPER_BOX * 2).has_point(o.at): held += 3 if o.big else 1
		if held >= (1 if how == "fonceur" else 2): f.unleash()
	if how == "fonceur":
		f.steer = to.normalized() if d > 60 else Vector2.ZERO
		if d < 105: _strike()
		if danger and danger.state == Fight.CHARGE and randf() < .06: f.rush()
		if f.rush_rest <= 0 and d < 300 and d > 110 and randf() < .10: f.rush(); _strike()
	elif d < 290 and f.rush_rest <= 0 and f.ink > 30 and (best.state in [Fight.REST, Fight.STUNNED, Fight.STALK] or danger and danger.clock > .25) and _dash(best.at, d): pass
	elif danger:
		f.aim_at = danger.at
		if f.broken > 0:
			f.steer = danger.dir.orthogonal(); f.aim_at = f.at + f.steer * 300
			if danger.state == Fight.CHARGE and randf() < .3: f.rush()
		elif danger.state == Fight.CHARGE or danger.clock < .3: f.guard = true
		else: _shade()
	elif best.state in [Fight.STUNNED, Fight.REST]:
		f.steer = to.normalized() if d > 60 else Vector2.ZERO
		if d < 105: _strike()
	elif f.ink < 45: _shade()
	elif d < 105: _strike()
	else:
		f.steer = to.normalized() * .8
		if f.light > .3: _shade()

func _strike() -> void: f.slash(); f.release()

## Une ruée, ou la frappe tournoyante quand elles sont au moins deux ensemble.
func _dash(p: Vector2, d: float) -> bool:
	var close := 0
	for o in f.foes: if o.state != Fight.ARRIVE and o.at.distance_to(p) < 190: close += 2 if o.big else 1
	if close >= 2 and randf() < .25: f.rush(); _strike(); return true
	if d > 130 and randf() < .06: f.rush(); return true
	return false

## Vers l'ombre la plus proche.
func _shade() -> void:
	if f.light == 0 and not f.in_beam(f.at): return
	var best := Vector2.ZERO; var bd := 1e9
	for i in 24:
		for r: float in [60, 140, 240]:
			var p := f.at + Vector2.from_angle(i * TAU / 24) * r
			if f.field.grow(-20).has_point(p) and r < bd and not f.lit(p) and not f._blocked(p, 14) and not f._blocked(f.at.lerp(p, .5), 14): bd = r; best = p - f.at
	if best: f.steer = best.normalized()
