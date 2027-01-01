extends SceneTree
## Joue le colisée tout seul, sans toucher à la sauvegarde.
## Avec photos : de la porte de la forêt à la fin, une défaite puis des essais jusqu'à la victoire, et ce qui s'affiche dans recit.txt.
##   godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/arena.gd" -- <dossier absolu>
## Pour régler la difficulté, sans image : combien de victoires sur 24, avec un robot qui recule, qui court en rond, qui martèle
## ESPACE et le clic sans rien regarder, moyen ou habile.
##   godot --headless --path game -s "$PWD/tools/arena.gd" -- robot <recule|tourne|martele|moyen|habile> [graine]

const DT := 1 / 60.0

## Il réagit avec un temps de retard, vise mal le moment de sa ruée, et n'ose pas toujours.
class Robot:
	var f: Fight
	var dares := .8                      # part des attaques qu'il traverse ; 0 : il recule et n'attaque que figé
	var round_ := false                  # il court en rond sans jamais frapper
	var mash := false                    # il fonce et appuie sur tout, sans rien regarder
	var slack := .05                     # erreur sur le moment, en secondes (écart-type)
	const LAG := .22
	var _was := -1
	var _dare := false
	var _when := 0.0
	var _n := 0

	func act() -> void:
		var b := f.boss()
		f.steer = Vector2.ZERO; f.guard = false; f.release()
		if round_: _circle(); return
		if mash: _mash(b); return
		for o in f.foes:                 # une Sentinelle charge : le bouclier
			if not o.boss and o.state in [Fight.AIM, Fight.CHARGE] and o.clock < Fight.WARN - LAG and o.at.distance_to(f.at) < 420 and (b == null or not _busy(b)):
				f.aim_at = o.at; f.guard = f.broken <= 0 and o.clock < .3; return
		if b == null or b.state == Fight.ARRIVE: return
		if b.state != _was:
			_was = b.state
			if _busy(b) and b.state not in [Fight.BLOW, Fight.STAB, Fight.CHARGE]: _dare = randf() < dares; _when = .13 + randfn(0, slack)
		if _busy(b): _dodge(b); return
		var to := b.at - f.at
		var prey := b
		for o in f.foes: if o.there() and o.at.distance_to(f.at) < 150 and not b.frozen(): prey = o
		f.aim_at = prey.at
		if prey != b: f.slash(); return
		if b.frozen() or dares > 0:
			if to.length() > 95: f.steer = to.normalized()
			if to.length() < 150: f.slash()
			if b.frozen() and f.fury >= Fight.FURY: f.unleash()
		else: f.steer = to.normalized() * clampf((to.length() - 300) / 40, -1, 1)
		if f.light > 0 and not b.frozen() and f.ink < f.full * .6: _flee()

	func _circle() -> void:
		var a := ((f.at - Socket.CENTER) / Vector2(540, 235)).angle() + .35
		f.steer = f.at.direction_to(Socket.CENTER + Vector2.from_angle(a) * Vector2(540, 235))

	func _mash(b: Fight.Foe) -> void:
		_n += 1
		if b == null: return
		f.aim_at = b.at
		if b.at.distance_to(f.at) > 90: f.steer = f.at.direction_to(b.at)
		if _n % 10 == 0: f.slash()
		if _n % 20 == 5 + _n / 600 % 2 * 5: f.rush()      # tantôt entre deux clics, tantôt en même temps
		if f.fury >= Fight.FURY: f.unleash()

	func _flee() -> void:                # vers l'ombre la plus proche
		for r: float in [60, 140, 240]:
			for i in 16:
				var p := f.at + Vector2.from_angle(i * TAU / 16) * r
				if not f._blocked(p, 14) and not f.lit(p): f.steer = f.at.direction_to(p); return

	func _busy(b: Fight.Foe) -> bool: return b.state in [Fight.SWELL, Fight.BLOW, Fight.AWAY, Fight.POINT, Fight.STAB, Fight.AIM, Fight.CHARGE]

	func _hit(b: Fight.Foe, p: Vector2) -> bool:
		if b.state in [Fight.SWELL, Fight.AWAY, Fight.BLOW]: return Fight.frame_of(b.spot if b.state == Fight.AWAY else b.at, Fight.LAND_SIZE if b.last == Fight.AWAY else Fight.MAX_SIZE).grow(24).has_point(p)
		var q := Fight.ahead_of(b, p); var burst := b.state in [Fight.POINT, Fight.STAB]
		return q.x > -60 and q.x < (Fight.lane_of(b) + 20 if burst else Fight.BIG_LENGTH + 90) and absf(q.y) < (Fight.STAB_HALF if burst else Fight.FOE * b.k) + 26

	func _dodge(b: Fight.Foe) -> void:
		var late := b.state in [Fight.BLOW, Fight.STAB, Fight.CHARGE]
		f.aim_at = b.at
		if f.rushing > 0: return
		if not _hit(b, f.at + (b.at.direction_to(f.at) * 60 if _dare and not late else Vector2.ZERO)):
			if _dare and not late and b.clock > _when and b.state != Fight.AIM: f.steer = f.at.direction_to(b.at)      # il entre exprès dans le cadre
			return
		if not late and b.warn - b.clock < LAG: return
		var best := 1e9; var way := Vector2.ZERO
		for k in 16:
			var d := Vector2.from_angle(k * TAU / 16); var n := 0.0
			while n < 900 and _hit(b, f.at + d * n): n += 20
			if f._blocked(f.at + d * minf(n, 120), 16): n += 400
			if n < best: best = n; way = d
		if not _dare or late: f.steer = way
		elif b.clock <= _when and f.rush_rest <= 0: f.steer = way; f.aim_at = f.at + way * 300; f.rush()

func _init() -> void: _go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 1 and a[0] == "robot": _count(a[1], int(a[2]) if a.size() > 2 else 1, float(a[3]) if a.size() > 3 else 0.0)
	else: await _play(a[0])
	quit()

func _robot(f: Fight, what: String) -> Robot:
	var r := Robot.new(); r.f = f
	r.round_ = what == "tourne"; r.mash = what == "martele"
	r.dares = {recule = 0.0, tourne = 0.0, martele = 0.0, moyen = .5, habile = .8}[what]; r.slack = .08 if what == "moyen" else .05
	return r

func _count(what: String, from: int, grim: float) -> void:
	var won := 0; var time := 0.0; var life := 0.0; var forest := World.new(); forest.open_up()
	for i in 24:
		seed(from + i)
		var w := Socket.new(forest); w._arrive(Socket.START)
		var f := Fight.new(); f.duel(w, false, grim); f.trap = DT
		var r := _robot(f, what)
		while f.outcome == &"" and f.time < 180: r.act(); f.frame(DT)
		won += int(f.won); time += f.time; life += f.ink / 24
	print("%s : %d victoires sur 24, %.0f s par combat, %.0f de vie a la fin" % [what, won, time / 24, life])

# ---------- avec photos ----------

var main: Control
var out := ""
var n := 0
var banner := ""
var story: PackedStringArray = []

func note(t: String) -> void: story.append(t); print(t)

func tick(dt := DT) -> void:
	main.away = false; main._process(dt)      # le joueur a le droit de travailler dans une autre fenêtre
	var now: String = main.hud._banner if main.hud._banner_t > 0 else ""
	if now != banner:
		banner = now
		if now: note("[bandeau] %s / %s" % [now, main.hud._under])

func until(seconds: float, done := func() -> bool: return false) -> void:
	for i in int(seconds / DT):
		if done.call(): return
		tick()
		if i % 3 == 0: await process_frame

func shot(what: String) -> void:
	n += 1; note("--- photo %02d : %s" % [n, what])
	await process_frame; await process_frame
	await RenderingServer.frame_post_draw
	main.view.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, what]))

func _play(dir: String) -> void:
	out = dir; seed(5)
	main = load("res://main.tscn").instantiate(); main.records_path = ""; root.add_child(main); await process_frame
	root.size = Vector2i(1600, 900); main.facade.full = true; main._layout(); main.set_process(false)
	main.start_world(); main.world.open_up(); main.power = 1; main._tips.clear(); main.hud.announce("", "")
	var w: World = main.world; w.awake = true; w.dazed = 1e6; w.pieces.merge({host = true, tail = true})
	for q in w.patrols: q.away = 1e6
	w._arrive(w._free(w.exit.get_center() - Vector2(300, 0))); main.realm.follow(0, Vector2.ZERO, true)
	await until(1); await shot("porte")
	var ways := ["recule", "habile", "habile", "habile"]
	for i in ways.size():
		w.call_to(w.exit.get_center()); await until(8, func() -> bool: return main.world is Socket)
		if i == 0: await until(.9); await shot("entree"); await until(2.2); await shot("public"); await until(1.6); await shot("arrivee")
		var f: Fight = main.fight
		await until(6, func() -> bool: return f.trap <= 0)
		await _fight(f, ways[i], i < 2)
		note("combat %d : %s en %.0f s" % [i + 1, f.outcome, f.time])
		if f.won: break
		await until(3, func() -> bool: return main.world == w); await until(1); await shot("dehors")
	await until(2.5); await shot("apres"); await until(2.5); await shot("gradins")
	main.world.call_to(main.world.exit.get_center()); await until(9, func() -> bool: return main.world.modal); await until(.8); await shot("fin")
	FileAccess.open(out.path_join("recit.txt"), FileAccess.WRITE).store_string("\n".join(story))

func _fight(f: Fight, what: String, photos: bool) -> void:
	var r := _robot(f, what); var seen := {}; var t := 0.0
	while f.outcome == &"" and t < 150:
		r.act(); f.frame(DT); t += DT; f.burst = maxf(0, f.burst - DT * 2.2)
		main.realm.advance(DT); main.realm.step(DT); main.hud.advance(DT); main.time += DT; tick(0.0)      # la souris et le clavier, eux, ne pilotent pas : zéro seconde
		if int(t / DT) % 6 == 0: await process_frame
		var b := f.boss()
		if b == null or not photos: continue
		var now: String = "cadenas_%d" % b.stage if b.stage and not seen.has("cadenas_%d" % b.stage) else "fige" if b.frozen() else {Fight.SWELL: "maximize_annonce", Fight.BLOW: "coup", Fight.AWAY: "minimize_annonce", Fight.POINT: "burst_annonce", Fight.STAB: "burst", Fight.AIM: "charge_annonce"}.get(b.state, "")
		if not now or seen.has(now) or b.state in [Fight.SWELL, Fight.AWAY, Fight.POINT, Fight.AIM] and b.clock > b.warn * .4: continue
		seen[now] = true; await shot(now)
