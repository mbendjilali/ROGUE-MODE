extends SceneTree
## Tests du jeu, sans affichage : godot --headless --path game -s tests/test.gd [-- agree|play|forest|screen|night|stress|fight|guard|world]
## agree : mêmes règles que le solveur. play : les niveaux joués à la souris avec leur solution.
## forest : les lieux reliés, chaque traversée jouée à la souris. screen : carte, menus, plein écran.
## night : l'interrupteur et la lumière des fenêtres.
## fight : les règles du combat, puis souris et clavier dans l'arène.
## guard : la faille gardee du grand arbre, l'objet, et le chemin qu'il ouvre.
## world : la grande carte. Les puzzles joues a la souris avec la solution de threads.json, l'appel, le clavier, l'oeil, la poursuite, la sortie.
## stress : gestes au hasard ; bad = créature coincée, clear = passage en pleine lumière, les deux doivent valoir 0.

const SOLUTIONS := [
	[[2, 515, 462]],
	[[2, 508, 589], [99, 40, 557]],
	[[1, 489, 56], [99, 1558, 112], [99, 43, 278], [1, 1173, 194]],
	[[1, 245, 322], [2, 987, 613], [99, 241, 139]],
	[[], [2, 752, 157]],                 # [] : l'interrupteur
	[[], [2, 1123, 475], []],
	[[], [3, 720, 420], [3, 1240, 470], []],
	[[2, 1310, 190], [], []]]
const DT := 1.0 / 60
var failed := false

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "agree" in only: agree()
	if only.is_empty() or "play" in only: await play()
	if only.is_empty() or "forest" in only: await forest()
	if only.is_empty() or "screen" in only: await screen()
	if only.is_empty() or "night" in only: await night()
	if only.is_empty() or "fight" in only: await fight()
	if only.is_empty() or "guard" in only: await guard()
	if only.is_empty() or "world" in only: await world()
	if only.is_empty() or "stress" in only: stress(80)
	print("ECHEC" if failed else "TOUT EST BON")
	quit(1 if failed else 0)

func check(ok: bool, what: String) -> void:
	print("  ok     " if ok else "  ECHEC  ", what)
	if not ok: failed = true

func _hash(a: Variant) -> int:
	var h := 0
	for v: int in a: h = (h * 31 + v + 7) % 1000003
	return h

func agree() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/agreement.json"))
	var bad := 0
	for c: Dictionary in all:
		var s := Logic.Situation.new(levels[c.level], c.from, {root = true} if int(c.root) == 1 else {})
		s.lamp_x = c.lamp[0]; s.lamp_y = c.lamp[1]; s.night = int(c.night) == 1
		for i in s.wins.size(): s.wins[i].x = c.wins[i][0]; s.wins[i].y = c.wins[i][1]
		Logic.seek(s)
		var g := Logic.shade_grid(s)
		var m := s.start.get_center()
		var d := Logic.flood(g, [Logic.cell_of(m.x, m.y)])
		var same := int(s.open) == int(c.open) and _hash(g) == int(c.grid) and _hash(d) == int(c.reach) and Logic.rest(s, g, d) == int(c.rest)
		same = same and Array(Logic.exit_cells(s)) == c.exits.map(func(v: float) -> int: return int(v))
		for t: Array in c.tries: same = same and Logic.legal(s, s.wins[-1], t[0], t[1]) == (int(t[2]) == 1)
		if not same: bad += 1
	check(bad == 0, "regles identiques a celles du solveur : %d situations, %d ecarts" % [all.size(), bad])

func play() -> void:
	var main := await _open()
	var game: Game = main.game
	for level in SOLUTIONS.size():
		_travel(main, level)
		check(game.level == level, "niveau %d choisi sur la carte" % (level + 1))
		_solve(main, SOLUTIONS[level])
		check(game.modal and game.moves == game.par() and game.burns == 0, "niveau %d fini en %d coups, %d brulure" % [level + 1, game.moves, game.burns])
		check(game.has_medal(level), "medaille du niveau %d" % (level + 1))
	_mouse(main, Game.DLG.end - Vector2(94, 30)); _button(main, Game.DLG.end - Vector2(94, 30), true)
	check(game.level == game.desks and not game.modal, "apres le dernier niveau du bureau : la foret")
	main.queue_free()

## Le jeu complet, sans toucher aux vrais records ; le test fait avancer le temps lui-même.
func _open() -> Control:
	var main: Control = load("res://main.tscn").instantiate()
	main.records_path = ""
	root.add_child(main)
	await process_frame
	main.set_process(false)
	return main

## Touche WORLD, puis clic sur le lieu.
func _travel(main: Control, i: int) -> void:
	_click(main.facade.world_key.get_global_rect().get_center())
	var at: Vector2 = main.hud._tile(i).get_center()
	_mouse(main, at); _button(main, at, true); _button(main, at, false)

func forest() -> void:
	var main := await _open()
	var game: Game = main.game
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/forest.json"))
	game.items = {root = true}           # la faille cadenassee est ouverte, celle du grand arbre n'est plus gardee
	for k: String in routes:
		var i := int(k.left(-2)); var from := k[-2]; var to := k[-1]
		main.start(i, from)
		_solve(main, routes[k])
		var par: int = game.levels[i].par[from + to]
		check(game.done and game.door.side == to and game.moves == par and game.burns == 0, "%s : %d coups, sortie %s, %d brulure" % [k, game.moves, game.door.side if game.door else "-", game.burns])
		check(game.records.get(k) == par, "record de la traversee %s" % k)
		var next := game.door.to if game.door else -1
		for n in 90: main._process(DT)
		if next >= 0: check(game.level == next and game.s.from == {l = "r", r = "l", t = "b", b = "t"}[to] and not game.done and game.known(next), "la faille mene au lieu %d" % next)
		else: check(game.modal and game.level == i, "bout de la foret : dialogue de fin")
	check(game.secrets.has("12l") and game.merit(12) == 2, "la faille cachee est sur la carte")
	var s := Logic.Situation.new(game.levels[12], "t")
	check(not s.exits.any(func(e: Logic.Door) -> bool: return e.side == "l" and e.found) and Logic.seek(s) == null, "en arrivant a l'etang, la faille cachee ne se voit pas")
	s.night = true
	check(Logic.seek(s) == null, "la nuit, le champignon l'eclaire : elle ne se montre pas non plus")
	s = Logic.Situation.new(game.levels[10], "l")
	var b := s.bridges[0].get_center()
	check(Logic.wet(s, 661, 120) and not Logic.wet(s, b.x, b.y), "elle ne traverse l'eau que sur le pont")
	main.queue_free()

func screen() -> void:
	var main := await _open()
	var game: Game = main.game
	check(game.known(8) and not game.known(9), "au depart, la carte ne montre que le bureau et la lisiere")
	_travel(main, 9)
	check(main.hud.open == &"map" and game.level == 0, "un lieu dans le brouillard ne s'ouvre pas")
	var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.pressed = true
	root.push_input(e)
	check(main.hud.open == &"", "Echap ferme la carte")
	var tab := InputEventKey.new(); tab.keycode = KEY_TAB; tab.pressed = true
	root.push_input(tab)
	for k in [KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_ENTER]:
		var a := InputEventKey.new(); a.keycode = k; a.pressed = true
		root.push_input(a)
	check(game.level == 8, "carte au clavier : Tab, fleches, Entree")
	for full in [true, false]:
		_mouse(main, main.hud.FULL.get_center()); _button(main, main.hud.FULL.get_center(), true); _button(main, main.hud.FULL.get_center(), false)
		var w: float = main.facade.screen.size.x
		check(main.facade.full == full and main.facade.debug_key.visible != full and (w > main.size.x * .98 or w >= main.size.y * 16 / 9 * .98 or not full), "icone plein ecran : %s, image large de %.0f" % ["oui" if full else "non", w])
	_travel(main, 4)
	check(game.level == 4, "la carte marche encore apres le plein ecran")
	var before: int = game.energy
	_mouse(main, Vector2(1300, 18)); _button(main, Vector2(1300, 18), true); _mouse(main, Vector2(1300, 500)); _button(main, Vector2(1300, 500), false)
	main._process(DT)
	check(game.energy == before and main.hud._cells == before, "la batterie de l'interface suit celle du jeu : %d" % before)
	_mouse(main, Vector2(80, 18)); _button(main, Vector2(80, 18), true)
	_mouse(main, Vector2(100, 58)); _button(main, Vector2(100, 58), true)
	check(main.fight != null, "menu Applications : le combat")
	for i in 30: main._process(DT)
	var t: float = main.fight.time
	main.show_map()
	for i in 30: main._process(DT)
	check(t > 0 and main.fight.time == t, "la carte met le combat en pause")
	main.queue_free()

## Joue une suite de coups a la souris, en attendant chaque fois qu'elle s'arrete.
func _solve(main: Control, moves: Array) -> void:
	var game: Game = main.game
	for a: Array in moves:
		for i in 1500:
			main._process(DT)
			if _settled(game) and (not game.s.beam or game.scan_t < 3.5): break
		if a.is_empty():                 # l'interrupteur : un clic sur la lampe
			var on := Vector2(game.s.lamp_x, game.s.lamp_y)
			_mouse(main, on); _button(main, on, true); _button(main, on, false)
			continue
		var lamp := int(a[0]) == Game.LAMP
		var from := Vector2(game.s.lamp_x, game.s.lamp_y) if lamp else Vector2(game.s.wins[a[0]].x + 100, game.s.wins[a[0]].y + 14)
		var to := Vector2(a[1], a[2]) + (Vector2.ZERO if lamp else Vector2(100, 14))
		_mouse(main, from); _button(main, from, true)
		if not lamp:                     # une fenêtre ne traverse rien : on la fait passer là où il y a la place
			for p in _way(game.s, game.s.wins[a[0]], Vector2(a[1], a[2])): _mouse(main, p + Vector2(100, 14)); main._process(DT / 4)
		for i in range(1, 9): _mouse(main, (from if lamp else to).lerp(to, i / 8.0)); main._process(DT)
		_button(main, to, false)
	for i in 1500:
		main._process(DT)
		if main.fight or game.modal or game.done and game.is_place(game.level): break

## Un chemin de 10 en 10 pixels pour une fenêtre, d'où elle est jusqu'à la place voulue.
func _way(s: Logic.Situation, b: Logic.Win, to: Vector2) -> PackedVector2Array:
	var o := Vector2(fmod(b.x, 10), fmod(b.y, 10))
	var goal := Vector2i(((to - o) / 10).round())
	var first := Vector2i(((Vector2(b.x, b.y) - o) / 10).round())
	var came := {goal: goal}
	var todo: Array[Vector2i] = [goal]
	while todo and not came.has(first):      # à rebours, depuis l'arrivée
		var next: Array[Vector2i] = []
		for c in todo:
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				if not came.has(c + d) and Logic.legal(s, b, (c + d).x * 10 + o.x, (c + d).y * 10 + o.y): came[c + d] = c; next.append(c + d)
		todo = next
	var out := PackedVector2Array()
	var c := first
	while came.has(c) and c != goal: c = came[c]; out.append(Vector2(c) * 10 + o)
	return out

func night() -> void:
	var g := Game.new()
	g.levels.append({night = true, en = 3, par = 1, start = {x = 0, y = 400, w = 80, h = 130, e = "l"}, exit = {x = 1520, y = 400, w = 80, h = 130, e = "r"}, lamp = {x = 800, y = 800},
		cells = [], wins = [{kind = "notes", x = 600, y = 300, w = 200, h = 200, t = .4}, {kind = "image", x = 850, y = 300, w = 100, h = 200, t = .4}]})
	g.start(0)
	g.toggle()
	check(not g.s.night and g.moves == 0, "pas d'interrupteur dans les premiers niveaux")
	var s := Logic.Situation.new(g.levels[-1])
	var points := [[700, 400], [500, 400], [440, 400], [900, 400], [960, 400], [700, 160], [700, 140]]
	s.night = true
	check(points.map(func(p: Array) -> bool: return Logic.dark(s, p[0], p[1], 0)) == [false, false, true, true, true, false, true],
		"la nuit : une fenetre claire eclaire a 150 px, une fenetre sombre arrete sa lumiere")
	s.night = false
	check(Logic.dark(s, 700, 400) and Logic.dark(s, 900, 400) and not Logic.dark(s, 440, 400), "le jour : les deux abritent, le reste est eclaire")
	g.s = s; g.energy = 1; g.moves = 0; g.wait = 0
	g.press(800, 800); g.release(); g.frame(DT)
	check(g.s.night and g.energy == 0 and g.moves == 1, "un clic sur la lampe : la nuit, pour un coup")
	g.toggle()
	check(g.s.night and g.moves == 1, "batterie vide : l'interrupteur refuse")
	g.energy = 2; g.press(800, 800); g.move(900, 800); g.release()
	check(g.s.night and g.moves == 1 and g.s.lamp_x == 800, "tirer une lampe fixe ne l'eteint pas")
	g.x = 700; g.y = 400; g.frame(.5)
	check(g.hot and g.life < 1, "la nuit, elle brule sous une fenetre claire")
	var bad := 0
	for i in 300:                        # le calcul rapide de la grille donne la meme chose que le test case par case
		for b in s.wins: b.x = randf_range(0, 1300); b.y = randf_range(40, 650)
		s.night = i % 4 > 0; s.lamp_x = randf_range(40, 1560); s.lamp_y = randf_range(76, 860)
		var grid := Logic.shade_grid(s)
		for n in 200:
			var c := randi() % grid.size()
			if (grid[c] != 0) != Logic.dark(s, Logic.cell_x(c), Logic.cell_y(c)): bad += 1
	check(bad == 0, "grille et test exact : %d ecarts sur 60000 cases" % bad)

func _settled(g: Game) -> bool:
	return g.done or g.goal >= 0 and not g.can_exit and g.wait <= 0 and Vector2(g.vx, g.vy).length() < 2 \
		and Vector2(g.x - Logic.cell_x(g.goal), g.y - Logic.cell_y(g.goal)).length() < 14

## Coordonnées du jeu vers la fenêtre : l'inverse du galbe, par approches successives.
func _on_glass(main: Control, p: Vector2) -> Vector2:
	var v := p / Vector2(800, 450) - Vector2.ONE
	var s := v
	for i in 30: s = v / (Vector2.ONE + Vector2(.032 * s.y * s.y, .055 * s.x * s.x))
	return main.facade.screen.get_global_rect().position + (s * .5 + Vector2(.5, .5)) * main.facade.screen.size

func _send(e: InputEventMouse, at: Vector2) -> void:
	e.position = at
	e.global_position = e.position
	root.push_input(e, true)

func _mouse(main: Control, p: Vector2) -> void: _send(InputEventMouseMotion.new(), _on_glass(main, p))

func _button(main: Control, p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
	_send(e, _on_glass(main, p))

func _click(at: Vector2) -> void:
	_send(InputEventMouseMotion.new(), at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		_send(e, at)

## Une arène vide : MIA au centre, lampe à droite braquée sur elle, une Sentinelle à gauche si demandé.
func _duel(foe_state := -1) -> Fight:
	var f := Fight.new()
	f.start()
	f.panes.clear(); f._reopen = 99; f.pause = 99; f.safe_for = 0
	f.at = Vector2(800, 450); f.trail.fill(f.at)
	f.lamp_a = 0; f.lamp = Vector2(1515, 468); f.beam = (f.at - f.lamp).angle()
	if foe_state >= 0:
		var o := Fight.Foe.new()
		o.at = Vector2(520, 450); o.state = foe_state; o.dir = Vector2.RIGHT; o.left = Fight.CHARGE_LENGTH; o.clock = 9
		f.foes.append(o)
	return f

func _run(f: Fight, seconds: float) -> Fight:
	for i in int(seconds / DT): f.frame(DT)
	return f

func fight() -> void:
	var f := _run(_duel(), 1)
	check(f.light == 1 and f.ink < 85, "la lumiere epuise : %.0f d'encre apres une seconde" % f.ink)
	f = _duel(); f.aim_at = f.lamp; f.guard = true; _run(f, 1)
	check(f.light == 0 and f.ink == Fight.INK, "bouclier tourne vers la lampe : a l'ombre")
	f = _duel(Fight.CHARGE); f.aim_at = f.lamp; f.guard = true; _run(f, .5)
	check(f.ink < Fight.INK - Fight.HIT_COST + 1 and f.light == 0, "mais la charge passe dans le dos")
	f = _duel(Fight.CHARGE); f.aim_at = Vector2(520, 450); f.guard = true; f.guard_for = 1; _run(f, .5)
	check(f.foes[0].state != Fight.CHARGE and f.light > 0 and f.ink > 80, "bouclier tourne vers la Sentinelle : charge paree, mais eclairee")
	check(f.foes[0].poise <= 0, "une simple parade la repousse sans l'assommer")
	f = _duel(Fight.CHARGE); f.aim_at = Vector2(520, 450); _run(f, .12); f.guard = true; _run(f, .4)
	check(f.parries == 1 and f.lamp_off > 0, "bouclier leve au dernier moment : parade parfaite, la lampe s'eteint")
	f = _duel(Fight.CHARGE); f._open(Vector2(600, 380), 2, Vector2(120, 140)); f.panes[0].shown = 1; _run(f, .5)
	check(f.foes[0].state != Fight.STUNNED and f.foes[0].poise <= 0 and f.panes[0].hp == Fight.PANE_HP - 1, "la charge s'ecrase dans une fenetre, sans s'assommer")
	f = _duel(Fight.STUNNED); f._open(Vector2(640, 380), 2, Vector2(120, 140)); f.panes[0].shown = 1; f.aim_at = Vector2(520, 450); f.slash(); _run(f, .5)
	check(f.foes[0].hp == Fight.FOE_HP - 2, "fenetre lancee a l'epee : elle blesse la Sentinelle")
	f = _duel(); f._open(Vector2(1440, 400), 2, Vector2(140, 130)); f.panes[0].shown = 1; _run(f, 1.5)
	check(not f.panes[0].box.has_point(f.lamp), "une fenetre posee sur la lampe est repoussee")
	f = _duel(Fight.CHARGE); f._open(Vector2(600, 380), 1, Vector2(120, 140)); f.panes[0].shown = 1; _run(f, .5)
	check(f.foes[0].at.x < 600 and f.foes[0].poise <= 0 and f.panes[0].box.position == Vector2(600, 380), "une fenetre verrouillee arrete la charge sans bouger")
	f.aim_at = f.panes[0].box.get_center(); f.at = Vector2(760, 450); f.foes.clear(); f.slash(); _run(f, .4)
	check(f.panes[0].box.position == Vector2(600, 380), "et l'epee ne la deplace pas")
	f = _duel(); f.aim_at = f.lamp; f.guard = true; _run(f, 7)
	check(f.broken > 0 and not f.guarding and f.light > 0, "bouclier brule trop longtemps : brise")
	f.guard = false; f.lamp_off = 99; f.broken = Fight.SHIELD_BROKEN; f.shield = 0; _run(f, 4.8)
	var before := f.broken > 0; _run(f, .4)
	check(before and f.broken <= 0 and f.shield == Fight.SHIELD_HP, "brise : 5 secondes pour se refaire")
	f.shield = 1; _run(f, 2.8); before = f.shield < Fight.SHIELD_HP; _run(f, .4)
	check(before and f.shield == Fight.SHIELD_HP, "use mais pas brise : 3 secondes")
	f = _duel(Fight.CHARGE); f.lamp_off = 99; f.aim_at = Vector2(520, 450); f.guard = true; f.guard_for = 1; _run(f, .5)
	check(f.shield < 75 and f.shield > 65, "une charge arretee use le bouclier : %.0f" % f.shield)
	f = _duel(Fight.CHARGE); f.foes[0].big = true; f.foes[0].k = Fight.BIG; f.foes[0].at.x = 400; f._open(Vector2(560, 380), 2, Vector2(60, 140)); f.panes[0].shown = 1; _run(f, .5)
	check(f.panes[0].hp == Fight.PANE_HP - 1.5 and f.ink < Fight.INK - Fight.BIG_HIT + 1, "le super-sbire traverse une fenetre et touche MIA")
	f = _duel(Fight.STUNNED); f._stun(f.foes[0], 1); f._stun(f.foes[0], 1)
	check(f.foes[0].state == Fight.REST, "deux etourdissements de suite : elle resiste au second")
	f = _duel(Fight.STALK); f.lamp_off = 99; f.foes[0].at = f.at - Vector2(80, 0); _run(f, 1.2)
	check(f.ink < Fight.INK - Fight.SNAP_HIT + 3 and f.ink > Fight.INK - Fight.HIT_COST, "rester collee a une Sentinelle : elle mord")
	f = _duel(Fight.STALK); f.fury = Fight.FURY - 1; f.unleash(); _run(f, .4)
	check(f.rampage <= 0, "super-combo refuse tant que la barre n'est pas pleine")
	f.fury = Fight.FURY; f.foes[0].at = Vector2(560, 450); f.ink = 60; f.unleash(); _run(f, 1.6)
	check(f.foes.is_empty() and f.fury == 0 and f.ink >= 60, "super-combo : la Sentinelle est effacee, MIA indemne")
	f = _duel(); f.at = f.lamp + Vector2(70, 60); f.beam = PI; _run(f, .3)
	check(f.light > 0, "derriere la lampe, elle brule aussi")
	f = _duel(); f.at = Vector2(1400, 200); f.lamp = Vector2(1515, 468); f.beam = PI / 2; f.cone = .3; before = f.lamp.x > 800; _run(f, 1.3)
	check(before and f.lamp.x < 800, "a rester dans son dos, la lampe saute a l'oppose")
	f = _duel(Fight.STALK); f.foes[0].at = Vector2(720, 450); f.aim_at = f.foes[0].at; f.steer = Vector2.UP; f.slash(); f.frame(DT); before = f.foes[0].hold > 0; var y := f.at.y; f.frame(DT)
	check(before and f.at.y < y, "un coup fige la Sentinelle, pas le jeu")
	f = _duel(); f.steer = Vector2.UP; f.aim_at = Vector2(800, 100); f.rush(); _run(f, Fight.RUSH_TIME)
	check(f.at.y < 260 and absf(f.at.x - 800) < 1, "ruee vers la souris : %.0f px" % (450 - f.at.y))
	f = _duel(Fight.CHARGE); f.lamp_off = 99; f.foes[0].at = Vector2(650, 450); f.aim_at = Vector2(300, 450); f.rush(); _run(f, .3)
	check(f.ink == Fight.INK and f.foes[0].hp == Fight.FOE_HP - 1 and f.at.x < f.foes[0].at.x, "elle traverse une Sentinelle en pleine charge et la blesse, sans etre touchee")
	f = _duel(Fight.AIM); f.lamp_off = 99; f.foes[0].at = Vector2(650, 450); f.aim_at = Vector2(300, 450); f.rush(); _run(f, .2)
	check(f.foes[0].state == Fight.REST, "la ruee coupe une annonce")
	for first in ["espace", "clic"]:
		f = _duel(Fight.STALK); f.lamp_off = 99; f.foes[0].at = Vector2(640, 540); f._open(Vector2(760, 250), 2, Vector2(120, 100)); f.panes[0].shown = 1; f.aim_at = Vector2(300, 450)
		if first == "espace": f.rush(); _run(f, .05); f.slash()
		else: f.slash(); _run(f, .05); f.rush()
		_run(f, .16)
		check(f.smash_id == 1 and f.foes[0].hp <= Fight.FOE_HP - Fight.SMASH_HIT and f.foes[0].state == Fight.STUNNED and f.panes[0].v.length() > 300, "%s d'abord : la frappe tournoyante assomme et lance les fenetres" % first)
	f.rush(); _run(f, .1); before = f.rushing > 0; _run(f, Fight.SMASH_REST); f.rush(); _run(f, .05)
	check(not before and f.rushing > 0, "apres elle, la ruee se fait attendre")
	f = _duel(); f.lamp_off = 9; f.ink = 50; _run(f, 3)
	check(f.ink > 50 and f.ink < 58, "l'ombre soigne peu : %.0f d'encre en 3 secondes" % (f.ink - 50))
	f = _duel(Fight.CHARGE); f.at = Vector2(800, 800); f.foes[0].chain = 1; f.foes[0].left = 60; _run(f, .15)
	check(f.foes[0].state == Fight.AIM, "une charge dans le vide s'enchaine")
	f = _duel(Fight.STALK); f.lamp_off = 99; f.foes[0].at = Vector2(300, 450); f.at = Vector2(1300, 450); f._open(Vector2(700, 200), 1, Vector2(100, 500)); f.panes[0].shown = 1; f.panes[0].hp = 99; _run(f, 4)
	check(f.foes[0].at.x > 800, "une fenetre lui barre la route : elle la contourne")
	var bad := 0
	for i in 4000:                       # même ombre que dans les puzzles
		var l := Vector2(randf_range(0, 1600), randf_range(0, 900))
		var p := Vector2(randf_range(0, 1600), randf_range(0, 900))
		var w := Logic.Win.new()
		w.x = randf_range(0, 1200); w.y = randf_range(0, 600); w.w = randf_range(60, 400); w.h = randf_range(60, 300); w.t = randf_range(.3, 2)
		var r := Rect2(w.x, w.y, w.w, w.h)
		var planes := Fight.shadow_of(l, Fight._corners(r.get_center(), r.size / 2), w.t)
		var worst := -INF
		for k in planes: worst = maxf(worst, k.x * p.x + k.y * p.y + k.z)
		if absf(worst) > .01 and (worst < 0) != Logic.box_shade(w, l.x, l.y, p.x, p.y, 0): bad += 1
	check(bad == 0, "ombre du combat identique a celle des puzzles : %d ecarts sur 4000" % bad)
	f = _duel(); f.won = true; _run(f, 6)
	check(f.gone == 1, "victoire : elle sort par la faille")

	var main := await _open()
	_click(main.facade.debug_key.get_global_rect().get_center())
	check(main.fight != null and main.arena.visible, "touche DEBUG : l'arene s'ouvre")
	main.fight.won = true; main.fight.gone = 1; main._process(DT)
	_button(main, Game.DLG.end - Vector2(94, 30), true)
	check(not main.fight.won and main.fight.wave == 0, "bouton du dialogue de fin : le combat recommence")
	_button(main, Vector2(900, 400), true)
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE; e.physical_keycode = KEY_SPACE; e.pressed = true
	root.push_input(e)
	check(main.fight._slash_wish > 0 and main.fight._rush_wish > 0, "clic : epee, espace : ruee")
	e = InputEventKey.new(); e.keycode = KEY_E; e.pressed = true
	root.push_input(e)
	check(main.fight._super_wish > 0, "E : super-combo")
	for i in 90: main._process(DT)
	_travel(main, 1)
	check(main.fight == null and main.game.level == 1 and not main.arena.visible, "carte : retour au puzzle")
	main.queue_free()

func guard() -> void:
	var main := await _open()
	var game: Game = main.game
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/forest.json"))
	main.start(9, "l")
	check(game.s.locked.size() == 1 and not game.s.exits.any(func(e: Logic.Door) -> bool: return e.side == "t"), "la clairiere : une faille cadenassee, qui n'est pas une sortie")
	var lock := game.s.locked[0].get_center()
	_mouse(main, lock); _button(main, lock, true); _button(main, lock, false)
	check(game.message == Texts.DENIED[0], "un clic dessus : permission denied")
	for k in ["9lr", "9lb"]:
		main.start(9, "l"); _solve(main, routes[k])
		check(game.done and game.door.side == k[2] and game.moves == 3, "sans la cle, %s se traverse encore en %d coups" % [k, game.moves])
	main.start(13, "t"); _solve(main, routes["13tr"])
	var f: Fight = main.fight
	check(f != null and f.prize == "root" and not game.done and f.panes.size() == game.s.wins.size(), "le grand arbre : la faille est gardee, le combat commence")
	for i in int((Fight.TRAP + .2) / DT): main._process(DT)
	check(main.sound._war.playing and main.sound._fade == 1, "la musique de combat joue")
	check(f.trap <= 0 and f.at.distance_to(f.home) < 60 and f._clear(f.at, Fight.BODY) == f.at and f.ink > 95, "elle est repoussee, puis on la dirige")
	main._reset()
	check(main.fight == f and f.at == f.home, "Reset reprend la vague, pas le puzzle")
	f.foes.clear(); f.to_come = 9; f.pause = 99; f.lamp_off = 99
	var o := Fight.Foe.new(); var c := Vector2(620, 460)
	o.at = c + Vector2(260, 0); o.state = Fight.CHARGE; o.dir = Vector2.LEFT; o.left = 500; o.clock = 9; f.foes.append(o); f.at = c - Vector2(260, 0)
	_run(f, .4)
	check(o.at.x > c.x and o.state != Fight.CHARGE and f.ink > 95, "l'arbre arrete une charge")
	f.foes.clear(); f.lamp_off = 0; f.lamp = c + Vector2(400, 0); f.beam = PI; f.cone = 1; f.shades.clear()
	check(not f.lit(c - Vector2(180, 0)) and f.lit(c + Vector2(200, 0)), "et sa lumiere")
	f.at = c - Vector2(170, 0); f.aim_at = c + Vector2(500, 0); f.rush_rest = 0; f.rush(); _run(f, .25)
	check(f._clear(f.at, Fight.BODY) == f.at, "elle ne traverse pas le tronc, meme en se ruant")
	f.wave = f.waves.size() - 1; f.to_come = 0; f.foes.clear(); f.pause = 0
	for i in 90: main._process(DT)
	check(f.prize_at != Vector2.INF and f.dusk == 1 and not f.won, "la derniere tombee, la nuit revient et l'objet attend")
	f.at = f.prize_at
	for i in 10: main._process(DT)
	check(f.taken > 0 and main.hud._banner == Texts.PRIZES.root[0], "elle prend la cle root")
	for i in 700:
		main._process(DT)
		if game.modal: break
	check(main.fight == null and game.modal and game.items.has("root") and game.records.get("13tr") == 4 and not main.arena.visible, "la faille s'ouvre, la traversee est comptee")
	_button(main, Game.DLG.end - Vector2(94, 30), true)
	check(main.hud.open == &"map" and main.hud.picked == 9, "la carte montre ce que la cle ouvre")
	main.start(9, "l"); _solve(main, routes["9lt"])
	for i in 90: main._process(DT)
	check(game.level == 14 and game.known(14), "la faille du nord mene a l'oree de la foret")
	main.start(13, "l"); _solve(main, routes["13lr"])
	check(main.fight == null and game.done, "le grand arbre n'est plus garde")
	main.queue_free()

# ---------- la grande carte ----------

## Les cases sombres en ce moment, et celles qu'on y atteint depuis d'autres.
func _dark_cells(w: World) -> PackedByteArray:
	var g := PackedByteArray(); g.resize(w.nx * w.ny)
	for c in g.size(): g[c] = 1 if not w._stone[c] and not w._lit[c] else 0
	return g

func _spread(w: World, g: PackedByteArray, from: PackedInt32Array) -> PackedByteArray:
	var o := PackedByteArray(); o.resize(g.size())
	var q := PackedInt32Array()
	for c in from: if g[c] and not o[c]: o[c] = 1; q.append(c)
	var h := 0
	while h < q.size():
		var c := q[h]; h += 1
		for n: int in [c - 1, c + 1, c - w.nx, c + w.nx]: if n >= 0 and n < g.size() and g[n] and not o[n]: o[n] = 1; q.append(n)
	return o

func _cells(g: PackedByteArray) -> PackedInt32Array:
	var o := PackedInt32Array()
	for c in g.size(): if g[c]: o.append(c)
	return o

func _walk(main: Control, p: Vector2, seconds := 20.0) -> void:
	main.world.call_to(p)
	for i in int(seconds / DT):
		main._process(DT)
		if main.world.target == Vector2.INF or main.fight: break

## Joue un puzzle a la souris : entre deux gestes, on l'appelle la ou la suite reste possible.
func _untie(main: Control, k: int, moves: Array) -> void:
	var w: World = main.world
	var z := w.zones[k]
	var grids: Array[PackedByteArray] = [_dark_cells(w)]
	for m: Array in moves:               # l'etat de la lumiere apres chaque geste…
		var b := _win_of(w, k, m[0]); var was := Rect2(b.x, b.y, b.w, b.h)
		b.x = m[1]; b.y = m[2]; w._relight(was, Rect2(b.x, b.y, b.w, b.h)); grids.append(_dark_cells(w))
	var good: Array[PackedByteArray] = []      # …et d'ou le but reste possible, a rebours
	good.resize(grids.size())
	var from := PackedInt32Array([w.cell(z.goal)])
	for i in range(grids.size() - 1, -1, -1): good[i] = _spread(w, grids[i], from); from = _cells(good[i])
	w._arrive(z.entry); w.reset(); w.dazed = 1e6
	for i in 60: main._process(DT)
	for i in moves.size():
		var near := _spread(w, grids[i], [w.cell(w.at)])
		var best := -1; var bd := INF
		for c in near.size():            # une case bonne maintenant et apres, loin des bords
			if not near[c] or not good[i + 1][c]: continue
			var room := 0
			for d: int in [-2, 2, -2 * w.nx, 2 * w.nx]: if c + d >= 0 and c + d < near.size() and near[c + d] and good[i + 1][c + d]: room += 1
			var d := w.at.distance_to((Vector2(w._id(c)) + Vector2(.5, .5)) * World.CELL) - room * 400
			if d < bd: bd = d; best = c
		if best >= 0: _walk(main, (Vector2(w._id(best)) + Vector2(.5, .5)) * World.CELL)
		var b := _win_of(w, k, moves[i][0])
		var to := Vector2(moves[i][1], moves[i][2]) + Vector2(100, 14)
		_mouse(main, Vector2(b.x + 100, b.y + 14) - main.realm.cam); _button(main, Vector2(b.x + 100, b.y + 14) - main.realm.cam, true)
		for p in _glide_way(w, w.wins.find(b), Vector2(moves[i][1], moves[i][2])): _mouse(main, p + Vector2(100, 14) - main.realm.cam); main._process(DT / 4)
		_mouse(main, to - main.realm.cam); main._process(DT); _button(main, to - main.realm.cam, false)
	_walk(main, z.goal)
	for i in 30: main._process(DT)

func _win_of(w: World, k: int, i: int) -> Logic.Win:
	var n := -1
	for j in w.wins.size():
		if w.zone_of[j] == k: n += 1
		if n == i: return w.wins[j]
	return null

## Comme _way, avec les regles de la grande carte.
func _glide_way(w: World, i: int, to: Vector2) -> PackedVector2Array:
	var b := w.wins[i]
	var o := Vector2(fmod(b.x, 10), fmod(b.y, 10))
	var goal := Vector2i(((to - o) / 10).round())
	var first := Vector2i(((Vector2(b.x, b.y) - o) / 10).round())
	var came := {goal: goal}
	var todo: Array[Vector2i] = [goal]
	while todo and not came.has(first):
		var next: Array[Vector2i] = []
		for c in todo:
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				if not came.has(c + d) and w.legal(i, (c + d).x * 10 + o.x, (c + d).y * 10 + o.y): came[c + d] = c; next.append(c + d)
		todo = next
	var out := PackedVector2Array()
	var c := first
	while came.has(c) and c != goal: c = came[c]; out.append(Vector2(c) * 10 + o)
	return out

## Une place d'ou l'oeil voit p.
func _overlook(w: World, p: Vector2, r := 300.0) -> Vector2:
	for i in 72:
		var q := p + Vector2.from_angle(i * TAU / 72) * r
		if not w.shadowed(q, p, World.EYE_REACH) and Rect2(Vector2.ZERO, w.size).has_point(q): return q
	return p

func world() -> void:
	var main := await _open()
	main.start_world()
	var w: World = main.world
	var knots: Array = JSON.parse_string(FileAccess.get_file_as_string("res://threads.json")).knots
	check(w != null and w.at == w.saves[0] and not w.awake and main.scene == main._wide, "la grande carte s'ouvre, l'oeil dort encore")
	for i in range(1, w.zones.size()):
		var z := w.zones[i]
		var off: Vector2 = z.box.position
		w._arrive(z.entry); w.dazed = 1e6
		if z.piece:
			_walk(main, z.goal, 8)
			check(not w.pieces.has(z.piece) and w.zone_at(w.at) == i, "%s : impossible sans toucher aux fenetres, et elle n'en sort pas pour chercher" % z.name)
		_untie(main, i, knots[i - 1].solution)
		check(w.at.distance_to(z.goal) < 60 and w.falls == 0 and z.moves == int(knots[i - 1].par), "%s : denoue en %d gestes, batterie %d sur %d" % [z.name, z.moves, z.energy, z.energy_max])
		if z.piece: check(w.pieces.has(z.piece), "%s : le morceau d'adresse est pris" % z.name)
	check(w.pieces.size() == w.total() and w.total() == 2, "l'adresse est complete")
	# la carte se parcourt en entier, sans toucher a une fenetre
	var g := _spread(w, _dark_cells(w), [w.cell(w.saves[1])])
	var places: Array = w.saves.slice(1) + [w.exit.get_center() - Vector2(70, 0)]
	for z in w.zones: if z.piece: places.append(z.entry)
	check(places.all(func(p: Vector2) -> bool: return g[w.cell(p)]), "tout le terrain ouvert communique : %d places" % places.size())
	check(w.nodes.all(func(p: Vector2) -> bool: return w.zone_at(p) == 0), "l'oeil ne patrouille que dans le terrain ouvert")
	_treasures(main)
	# deux facons de la deplacer
	w._arrive(w.saves[1]); main.realm.follow(0, Vector2.ZERO, true)
	for i in 40: main._process(DT)
	var aim := w.saves[1] + Vector2(160, 40)
	_mouse(main, aim - main.realm.cam); _button(main, aim - main.realm.cam, true); _button(main, aim - main.realm.cam, false)
	check(w.target.distance_to(aim) < 3, "un clic au sol l'appelle")
	for i in 90: main._process(DT)
	check(w.at.distance_to(aim) < 16 and w.clicks > 0, "elle vient")
	var x := w.at.x
	for down in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = KEY_LEFT; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events()
		for i in 20: main._process(DT)
	check(w.at.x < x - 40 and w.keys > 0, "les fleches la dirigent aussi")
	var pane := w.wins[w.zone_of.find(0)]; var under := Vector2(pane.x + pane.w / 2, pane.y + pane.h / 2)
	w._arrive(under + Vector2(0, 260)); main.realm.follow(0, Vector2.ZERO, true)
	for i in 40: main._process(DT)
	_mouse(main, under - main.realm.cam); _button(main, under - main.realm.cam, true); _button(main, under - main.realm.cam, false)
	for i in 150: main._process(DT)
	check(Logic.under(pane, w.at.x, w.at.y) and w.target == Vector2.INF, "un clic sur une fenetre l'appelle dessous")
	# une fenetre d'un noeud ne se deplace pas du dehors, et ne sort pas de son noeud
	var far := _win_of(w, 2, 0)
	check(not w.reachable(w.wins.find(far)) and not w.legal(w.wins.find(far), w.zones[2].box.position.x - 40, far.y), "les fenetres d'un noeud y restent")
	# l'oeil
	w._arrive(w.saves[1]); w.dazed = 0; w.awake = true
	for q in w.patrols: q.away = 1e6
	for i in 40: main._process(DT)
	w.eye = _overlook(w, w.at); w.gaze = (w.at - w.eye).angle(); w.doubt = 0
	check(w.watched(w.at) and not w.watched(w.eye - Vector2.from_angle(w.gaze) * 200), "l'oeil voit devant lui, pas derriere")
	w.steer = Vector2.ZERO
	for i in 20: main._process(DT)
	check(w.doubt > .1 and main.fight == null and main.realm.alert == 0, "vue : un doute d'abord, l'oeil reste ambre")
	var from := w.at
	for i in 120: main._process(DT)
	check(main.fight == null and w.at.distance_to(from) > 30 and w.doubt < .5, "sans ordre, elle file a l'ombre")
	w._arrive(w.saves[1]); w.wait = 0; w.eye = _overlook(w, w.at); w.gaze = (w.at - w.eye).angle(); w.doubt = .97
	for i in 12: main._process(DT)
	var f: Fight = main.fight
	check(f != null and f.hunting and f.at.distance_to(w.saves[1]) < 60 and w.fights == 1, "il est sur : le combat commence sur place")
	for i in 60: main._process(DT)
	check(main.realm.alert == 1 and not f.foes.is_empty(), "l'oeil est rouge, les Sentinelles arrivent")
	var strays := 0
	for p: Vector2 in [Vector2(1790, 2240), Vector2(4600, 385), Vector2(120, 1100), Vector2(4650, 2480), Vector2(3330, 90)]:      # meme colle au bord de la carte
		var h := Fight.new(); w.at = p; h.hunt(w, Fight.HUNTS[0])
		var view := Rect2((p - Vector2(800, 468)).clamp(Vector2.ZERO, w.size - World.SCREEN) + Vector2(0, 36), Vector2(1600, 864))
		for i in 60:
			var q := h._landing(Fight.FOE)
			if w.zone_at(q) != 0 or w.shut(q) or not view.grow(-20).has_point(q) or h._blocked(q, Fight.FOE): strays += 1
		h.pause = 99
		for i in 300: h.lamp_off = 0; h.blind = 0; h._move_lamp(DT); if h._lamp_in == 1 and not view.has_point(h.lamp): strays += 1
	w.at = f.at
	check(strays == 0, "Sentinelles et oeil arrivent toujours a l'ecran, jamais derriere une cloture")
	check(f._blocked(Vector2(1600, 2240), Fight.BODY) and not f._blocked(f.at, Fight.BODY), "l'entree des noeuds est fermee")
	var nook := w._free(Vector2(700, 1650))
	f.at = nook; f.foes.clear(); f.to_come = 3; f.pause = 99; f.lamp = Vector2(3000, 400); f.lost = 0
	for i in 300:
		f.lamp = Vector2(3000, 400); f.pause = 99; main._process(DT)
		if main.fight == null: break
	check(main.fight == null and w.hides == 1 and w.at.distance_to(nook) < 60, "hors de vue assez longtemps, elle leur echappe")
	check(w.dazed > 3 and main.hud._banner == Texts.HID[0], "l'oeil reste ferme un moment")
	main._hunt(Fight.HUNTS[0], false); f = main.fight; f.foes.clear(); f.to_come = 0; f.wave = f.waves.size() - 1; f.pause = 0
	for i in 200:
		main._process(DT)
		if main.fight == null: break
	check(main.fight == null and main.hud._banner == Texts.BEATEN[0], "toutes detruites : l'exploration reprend")
	w.save = 1; main._hunt(Fight.HUNTS[0], false); f = main.fight
	for i in 60: main._process(DT)
	f.ink = 0; f.safe_for = 0; f.dead = .01
	for i in 30: main._process(DT)
	check(main.fight == null and w.falls == 1 and w.at.distance_to(w.saves[1]) < 40, "tombee : elle revient au dernier point d'arret")
	# la sortie
	w.pieces.clear(); w.dazed = 1e6; w._arrive(w.exit.get_center())
	for i in 60: main._process(DT)
	check(main.fight == null and main.hud._banner == Texts.SEALED[0], "sans l'adresse, la sortie reste fermee")
	w.pieces = {host = true, tail = true}
	for i in 6: main._process(DT)
	f = main.fight
	check(f != null and f.sealed and f.waves == Fight.GATE, "avec elle, ROGUE l'attend a la sortie")
	for i in 230: main._process(DT); if f.trap <= 0: break
	var sight := Rect2(main.realm.cam + Vector2(0, 36), Vector2(1600, 864))
	check(f.trap <= 0 and f.time < .05 and f.lamp_off <= 0 and sight.has_point(f.lamp) and f.foes.size() == 1 and f.boss() != null and f.foes.all(func(o: Fight.Foe) -> bool: return sight.has_point(o.at)), "a la sortie, tout est a l'ecran avant que le combat commence")
	_gatekeeper()
	f.foes.clear(); f.to_come = 0; f.wave = f.waves.size() - 1; f.pause = 0
	for i in 400:
		main._process(DT)
		if w.modal: break
	check(w.modal and main.fight == null, "gagne : elle sort, dialogue de fin")
	_button(main, Game.DLG.end - Vector2(94, 30), true); _button(main, Game.DLG.end - Vector2(94, 30), false)
	check(not w.modal and w.pieces.is_empty() and w.at == w.saves[0] and w.zones[2].energy == w.zones[2].energy_max, "« Again » recommence tout")
	# carte, sauvegarde, retour aux anciens niveaux
	_click(main.facade.world_key.get_global_rect().get_center())
	var t := w.time
	for i in 30: main._process(DT)
	check(main.hud.open == &"map" and w.time == t, "WORLD ouvre la carte de la foret, le temps s'arrete")
	main.hud.close(); w.pieces = {host = true}; w.save = 2; w.found = {chat = true, session = true}; w.stop(w.programs[1]); w.visited[70] = 1
	var other := World.new(); other.recall(JSON.parse_string(JSON.stringify(w.memo())))
	check(other.pieces.has("host") and other.at == w.saves[2], "la partie est retrouvee")
	check(other.found.size() == 2 and other.programs[1].dead and other.props.size() == w.props.size() and other.traces.size() == 3 and other.patrols.all(func(q: World.Patrol) -> bool: return q.carry == "") and other.visited == w.visited, "avec ses traces, ses programmes arretes et son brouillard")
	# ses dessins, a comparer en jouant
	var first: int = main.person; var e := InputEventKey.new(); e.keycode = KEY_C; e.pressed = true
	main._unhandled_key_input(e); check(main.person == (first + 1) % 4 and main.scene.get_shader_parameter("person") == main.person and main.hud._banner == Texts.PERSONS[main.person], "C change son dessin et dit lequel")
	for i in 3: main.next_person()
	check(main.person == first, "quatre dessins, puis on revient au premier")
	main._on_chosen(&"old", 0)
	for i in 30: main._process(DT)
	check(main.world == null and main.game.level == 0 and main.scene == main._flat and not main.realm.visible, "les anciens niveaux restent la")
	main._on_chosen(&"threads", 0)
	for i in 30: main._process(DT)
	check(main.world == w and w.pieces.has("host") and w.save == 2, "et on retrouve la foret ou on l'a laissee")
	main.queue_free()

## Le mini-boss de la sortie, hors de l'ecran.
func _gatekeeper() -> void:
	var w := World.new(); w.awake = true; w._arrive(w.exit.get_center() - Vector2(60, 0)); w.eye = World.POST
	var f := Fight.new(); f.hunt(w, Fight.GATE, true)
	for i in 400: f.frame(DT); if f.trap <= 0: break
	var o := f.boss(); var box := Fight.frame_of(o.at, Fight.MAX_SIZE)
	var blow := func(x: float) -> float:
		f.lamp_off = 99; f.safe_for = 0; f.ink = f.full; f.at = Vector2(x, o.at.y); f.v = Vector2.ZERO; f._swell(o, .03)
		for i in 20: f.frame(DT)
		return f.full - f.ink
	check(blow.call(box.position.x - 20) == 0 and o.frozen(), "hors du cadre, rien ne la touche, et le mini-boss se fige")
	var hp := o.hp; f._hurt(o, 1, Vector2.RIGHT, 0); check(hp - o.hp == Fight.BOSS_FROZEN, "fige, il prend triple")
	check(blow.call(box.position.x + 30) > Fight.MAX_HIT - 1 and not o.frozen(), "dans le cadre, elle est touchee, et il ne se fige pas")
	o.hp = Fight.BOSS_HP * 2 / 3 + 1; f.to_come = 0; f._hurt(o, 1, Vector2.RIGHT, 0)
	check(o.stage == 1 and o.frozen() and f.to_come == Fight.BOSS_CALL, "un cadenas saute : il se fige et appelle deux Sentinelles")
	# son dessin : les pieds suivent, deux voisins ne quittent jamais le sol ensemble, puis il reste une carcasse
	var k := Keeper.new(); var good := true; o.state = Fight.STALK; o.grown = Fight.BOSS
	for i in 120:
		o.v = Vector2(150, 60); o.at += o.v * DT; k.advance(o, f.at, DT)
		for n in 8: good = good and k.foot[n].distance_to(o.at) < 330 and (k._k[n] >= 1 or k._k[k._twin(n)] >= 1 or k.foot[n].distance_to(o.at + k._rest(n)) > 60)
	check(good, "ses huit pattes marchent")
	k.advance(null, f.at, DT); check(k.shown() and k.wreck > 2, "detruit, il reste par terre")
	for i in 160: k.advance(null, f.at, DT)
	check(not k.shown(), "puis il disparait")
	o.hp = 1; f._hurt(o, 1, Vector2.RIGHT, 0); check(f.foes.is_empty() and f.to_come == 0, "lui detruit, il ne reste personne")

func _pump(main: Control, seconds: float) -> void:
	for i in int(seconds / DT): main._process(DT)

## Ce qu'on trouve dans la foret, et ce qui y patrouille.
func _treasures(main: Control) -> void:
	var w: World = main.world
	var at := func(p: Vector2) -> Vector2: return p - main.realm.cam
	w.begin(); w.awake = true; w.dazed = 1e6; w._arrive(w.saves[1])
	for q in w.patrols: q.away = 1e6
	var g := _spread(w, _dark_cells(w), [w.cell(w.saves[1])])
	check(w.traces.size() == 4 and w.trace_count() == 5 and w.traces.all(func(t: World.Trace) -> bool: return not g[w.cell(t.at)]), "aucune trace ne se prend sans rien faire")
	check([w.links[0], w.links[1], w.links[2]].all(func(p: Vector2) -> bool: return g[w.cell(p)]) and not g[w.cell(w.links[3])] and g[w.cell(w.fuses[0].at)], "dossiers et fusible sont accessibles, la cache ne l'est que par un dossier")
	check(w.programs.all(func(q: World.Program) -> bool: return Texts.PROGRAMS.has(q.name)) and w.patrols.all(func(q: World.Patrol) -> bool: return not w.hushed(q.at)), "programmes et patrouilles ont leur place")
	# une fenetre deplacee a la souris couvre la premiere
	w._arrive(Vector2(2060, 1640)); main.realm.follow(0, Vector2.ZERO, true); _pump(main, .7)
	var b := w.wins[0]; var to := Vector2(2060, 1665); var grab := Vector2(100, 14)
	_mouse(main, at.call(Vector2(b.x, b.y) + grab)); _button(main, at.call(Vector2(b.x, b.y) + grab), true)
	for p in _glide_way(w, 0, to): _mouse(main, at.call(p + grab)); main._process(DT / 4)
	_button(main, at.call(Vector2(b.x, b.y) + grab), false)
	_walk(main, Vector2(2165, 1795), 5)
	check(w.found.has("mode1") and main.hud.open == &"read" and w.falls == 0, "une fenetre fait de l'ombre jusqu'a la premiere trace, qui s'ouvre")
	var t := w.time; var goal := w.target
	_pump(main, .7); check(w.time == t, "le temps s'arrete pendant qu'on lit")
	_button(main, Vector2(800, 450), true); _button(main, Vector2(800, 450), false)
	check(main.hud.open == &"" and w.target == goal, "un clic referme la page, sans l'appeler")
	# le fusible
	w._arrive(w.fuses[0].at + Vector2(70, 0)); _pump(main, .7); _walk(main, w.fuses[0].at, 2)
	check(w.fuses[0].lamp.off > 5 and w.lamps[-1].cells.is_empty(), "le fusible eteint sa lampe")
	_walk(main, Vector2(105, 1670), 4); main.hud.close()
	check(w.found.has("todo") and w.fuses[0].lamp.off > 2.2, "elle a le temps d'aller lire, et de revenir")
	_walk(main, w.fuses[0].at + Vector2(80, 0), 4); _pump(main, 4)
	check(w.fuses[0].lamp.off == 0 and not w.lamps[-1].cells.is_empty() and w.life == 1, "la lampe se rallume")
	# relire, depuis la barre du haut
	var tab := func(id: String) -> Vector2: return Vector2(main.hud.PAGES + Texts.TRACES.keys().find(id) * 20 + 6, 18)
	_button(main, tab.call("card"), true); _button(main, tab.call("card"), false); check(main.hud.open == &"", "une page pas encore trouvee ne s'ouvre pas")
	_button(main, tab.call("mode1"), true); _button(main, tab.call("mode1"), false); check(main.hud.open == &"read" and main.hud.page == "mode1", "un clic dans la barre du haut rouvre une page")
	main.hud.key(KEY_RIGHT); check(main.hud.page == "todo", "la fleche passe a la page suivante"); main.hud.key(KEY_RIGHT); check(main.hud.page == "mode1", "et revient a la premiere")
	main.hud.close()
	# un programme
	var lock: World.Program = w.programs.filter(func(q: World.Program) -> bool: return q.name == "lock_4")[0]
	w._arrive(Vector2(4050, 2400)); main.realm.follow(0, Vector2.ZERO, true); _pump(main, .7)
	check(w.shut(Vector2(4640, 2480)), "la piece du programme est fermee")
	_mouse(main, at.call(lock.at)); _button(main, at.call(lock.at), true); _pump(main, .15); _button(main, at.call(lock.at), false); _pump(main, 1)
	check(not lock.dead, "un simple clic ne l'arrete pas")
	w.dazed = 0; w.eye = w.nodes[0]; w._from = 1; w._to = 0
	_mouse(main, at.call(lock.at)); _button(main, at.call(lock.at), true); _pump(main, .6); check(not lock.dead and w.grip == lock, "il faut tenir"); _pump(main, .5); _button(main, at.call(lock.at), false)
	check(lock.dead and not w.shut(Vector2(4640, 2480)) and lock.win not in w.props and w._orders.has(5), "tenu, il s'arrete, la piece s'ouvre, et l'oeil l'a entendu")
	w.dazed = 1e6; _walk(main, Vector2(4640, 2480), 6); main.hud.close()
	check(w.found.has("chat"), "on y trouve une trace")
	# les dossiers relies
	w._arrive(w.links[2] + Vector2(60, 0)); _pump(main, .7); _walk(main, w.links[2], 2); _pump(main, .4)
	check(w.at.distance_to(w.links[3]) < 40, "un dossier mene a l'autre, sans aller-retour")
	_walk(main, Vector2(1865, 130), 3); main.hud.close()
	check(w.found.has("card") and w.found.size() == 4, "la cache est ouverte")
	# une patrouille
	var q: World.Patrol = w.patrols[2]
	w._send_back(q); q.asleep = 0; w._arrive(Vector2(3900, 640)); w.wait = 0; q.asleep = 0
	q.at = w.at + Vector2(-180, 60); q.dir = (w.at - q.at).angle()
	check(q.carry == "session" and w.patrol_sees(w.at, q) and not w.patrol_sees(q.at - Vector2.from_angle(q.dir) * 200, q), "une Sentinelle patrouille, elle voit devant elle")
	var core := w.wins[5]; var was := Vector2(core.x, core.y)
	core.x = q.at.x - 100; core.y = q.at.y - 60; for i in 6: w._walk(q, DT)
	check(q.stuck > 0 and not w.looking(q), "une fenetre posee sur elle l'aveugle")
	core.x = was.x; core.y = was.y; q.stuck = 0; q.doubt = .97
	main._process(.05)
	var f: Fight = main.fight
	check(f != null and w.fights == 1 and f.foes.size() == 1 and f.foes[0].carry == "session" and f.foes[0].at.distance_to(q.at) < 40, "sure d'elle, elle donne l'alerte et entre dans le combat")
	check(w.process() == World.PROCESS and f.full == Fight.INK + World.PROCESS and f.ink == f.full, "un programme arrete : dix de vie en plus au combat")
	f.pause = 99; f.to_come = 0; f._hurt(f.foes[0], 9, Vector2.RIGHT, 0); f.pause = 0
	for i in 200:
		main._process(DT)
		if main.fight == null: break
	check(main.fight == null and q.away > 0 and w.traces.size() == 1 and w.traces[0].id == "session" and main.hud._under == Texts.PRIZE_FALLS, "battue, elle laisse tomber sa trace")
	_walk(main, w.traces[0].at, 5); main.hud.close()
	check(w.found.size() == 5, "les cinq traces")
	q.away = .01; w._walk(q, DT); check(q.away == 0 and q.at.distance_to(w.at) > 400, "une autre prend sa place, loin d'elle")
	w.pieces = {host = true, tail = true}; w._arrive(w.saves[1]); w.eye = Vector2(3300, 1900); _pump(main, .2)
	check(w.posted and not w.eye_open() and w.eye == World.POST, "l'adresse complete : ROGUE va attendre a la sortie")
	w.begin(); check(not lock.dead and lock.win in w.props and w.shut(Vector2(4640, 2480)) and w.traces.size() == 4 and not w.posted, "tout se remet en place")
	w.dazed = 1e6; w.awake = true
	for k in w.patrols: k.away = 1e6

func stress(rounds: int) -> void:
	var g := Game.new()
	var bad := 0; var clear := 0; var wins := 0; var n := 0
	for k in rounds:
		if k % 4 == 3:                   # la forêt, par une porte où mène vraiment un passage
			var i := 8 + k / 4 % 6; var ways: Dictionary = g.levels[i].par
			g.start(i, ways.keys().pick_random()[0])
		else: g.start(k % 3 if k % 2 else 4 + k / 2 % 3)        # sans l'antivirus, qui la ferait fondre
		for turn in 4:
			var free := g.s.wins.filter(func(b: Logic.Win) -> bool: return not b.fixed)
			for q in 60:
				var b: Logic.Win = free.pick_random()
				var x := randf() * (Logic.W - b.w)
				var y := Logic.TOP + randf() * (Logic.H - Logic.TOP - b.h)
				if Logic.legal(g.s, b, x, y): b.x = x; b.y = y; break
			if g.s.can_night and randf() < .5: g.energy = 9; g.toggle()
			if g.s.can_move_lamp and randf() < .5: g.s.lamp_x = randf_range(60, 1540); g.s.lamp_y = randf_range(90, 840)
			g.dirty = true
			for i in 420:
				if g.done: break
				var x := g.x; var y := g.y; var burns := g.burns
				g.frame(.017)
				if not g.done and burns == g.burns and (x != g.x or y != g.y) and (not Logic.dark(g.s, g.x, g.y, 1) or Logic.wet(g.s, g.x, g.y)): clear += 1
			n += 1
			if g.done: wins += 1; break
			g.recalc()
			var pocket := Array(g.reach).filter(func(v: int) -> bool: return v >= 0).size()      # dans un recoin de quelques cases, elle n'a nulle part ou aller : rien d'anormal
			if Logic.dark(g.s, g.x, g.y, 1) and (g.goal < 0 and pocket > 60 or g.goal >= 0 and Vector2(g.vx, g.vy).length() < 1 and g.wait <= 0 and g.route[Logic.cell_of(g.x, g.y)] > 1): bad += 1
	check(bad == 0 and clear == 0, "gestes au hasard : %d gestes, %d victoires, bad %d, clear %d" % [n, wins, bad, clear])
