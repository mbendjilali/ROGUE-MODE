extends SceneTree
## Tests du jeu, sans affichage : godot --headless --path game -s tests/test.gd [-- rules|start|desk|chase|mess|screen|fight|knots|finds|eye|gate|life|high|ledge|arrive|door|stress]
## rules : l'ombre, ligne par ligne et point par point. desk : le bureau du début, joué à la souris jusqu'à la forêt.
## chase : la poursuite, sans écran, jouée par des robots. mess : le même, au hasard. start : l'écran éteint, le menu du jeu, l'installation.
## screen : menus, plein écran, carte, nouvelle partie. fight : les règles du combat, puis souris et clavier dans l'arène.
## knots : les puzzles de la grande carte, joués à la souris avec la solution de threads.json. finds : traces, fusible,
## programmes, dossiers, patrouille. eye : l'appel, le clavier, l'œil, la poursuite. gate : la sortie, le mini-boss, la sauvegarde.
## high : la cime, ses cordes, ses cables. ledge : la corniche et son ombre qui marche. life : les petits programmes de la forêt. arrive : sa chute dans la forêt, et ce qu'ils se disent. stress : gestes au hasard ; elle ne doit jamais marcher en pleine lumière ni rester coincée.

const DT := 1.0 / 60
var failed := false

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var only := OS.get_cmdline_user_args()
	var all := {rules = rules, start = start, desk = desk, chase = chase, mess = mess, screen = screen, fight = fight, knots = knots, finds = finds, eye = eye, gate = gate, life = life, high = high, ledge = ledge, arrive = arrive, door = door, stress = stress}
	for k: String in all: if only.is_empty() or k in only: await all[k].call()
	print("ECHEC" if failed else "TOUT EST BON")
	quit(1 if failed else 0)

func check(ok: bool, what: String) -> void:
	print("  ok     " if ok else "  ECHEC  ", what)
	if not ok: failed = true

## Le jeu complet, sans toucher aux vrais records ; le test fait avancer le temps lui-même.
func _open() -> Control:
	var main: Control = load("res://main.tscn").instantiate()
	main.records_path = ""
	root.add_child(main)
	await process_frame
	main.set_process(false)
	return main

func rules() -> void:
	var bad := 0; var n := 0
	for i in 500:                        # fenêtres et composants, sur toute la grande carte
		var b := Logic.Win.new()
		b.round = i % 3 == 0; b.x = randf_range(0, 4400); b.y = randf_range(0, 2300); b.w = randf_range(60, 330); b.h = b.w if b.round else randf_range(60, 260); b.t = [.3, .9, World.FAR][i % 3]
		var l := Vector2(b.x + randf_range(-400, 700), b.y + randf_range(-400, 700))
		if Rect2(b.x, b.y, b.w, b.h).grow(4).has_point(l): continue
		for k in 6:
			var j := int(l.y / 10) + randi_range(-40, 40)
			var r := Logic.shadow_row(b, l.x, l.y, j, b.t, maxi(0, int(l.x / 10) - 60), mini(479, int(l.x / 10) + 60))
			for c in range(maxi(0, int(l.x / 10) - 60), mini(479, int(l.x / 10) + 60) + 1):
				n += 1
				if Logic.box_shade(b, l.x, l.y, c * 10 + 5.0, j * 10 + 5.0, Logic.INSET) != (c >= r.x and c <= r.y): bad += 1
	check(bad == 0, "l'ombre d'une ligne est celle de chacune de ses cases : %d ecarts sur %d" % [bad, n])
	var w := World.new(); bad = 0
	for i in 4000:                       # la grille et la lumière point par point disent la même chose, à INSET près
		var p := Vector2(randf_range(20, w.size.x - 20), randf_range(40, w.size.y - 20))
		if not w._stone[w.cell(p)] and not w._lit[w.cell(p)] and w.in_light((Vector2(w._id(w.cell(p))) + Vector2(.5, .5)) * 10): bad += 1
	check(bad == 0, "une case sombre n'est jamais eclairee")
	w.wins[0].x += 4                     # …et l'inverse : ce qui l'arrête se voit. in_light et le shader font le même calcul
	for l in w.lamps: w._shine(l)
	var held := 0; bad = 0
	for c in w._lit.size():
		var p := (Vector2(w._id(c)) + Vector2(.5, .5)) * 10
		if not w._lit[c] or w._stone[c] or w.lamps.any(func(l: World.Lamp) -> bool: return absf(p.distance_to(l.at) - l.r) < 10): continue
		held += 1; if not w.in_light(p): bad += 1
	check(bad == 0 and held > 1000, "une case interdite est toujours dans une lumiere qui se voit : %d ecarts sur %d" % [bad, held])

## Avant le bureau : rien ne bouge tant qu'on n'appuie pas, et rien ne s'efface avant la fin de l'installation.
func start() -> void:
	var told := str(Texts.post(0), Texts.PITCH, Texts.SETUP, Texts.COPYING, Texts.AD, Texts.BOOT_MENU)
	check(not ["MODE 3", "ROGUE", "forget", "memory.sys", "no.exe"].any(func(s: String) -> bool: return s in told), "avant le bureau, rien de l'intrigue")
	var main := await _open()
	var s: Startup = main.startup
	var click := func(p: Vector2) -> void: _pump(main, .4); _mouse(main, p); _button(main, p, true); _button(main, p, false)
	var key := func(k: int, letter := "") -> void: _pump(main, .4); var e := InputEventKey.new(); e.keycode = k; e.pressed = true; e.unicode = letter.unicode_at(0) if letter else 0; root.push_input(e)
	var row := func(id: StringName) -> Vector2: return s._row(s.rows().find(id)).get_center()
	check(not s.on() and main.world is Desktop, "sans sauvegarde a lire, les outils commencent sur le bureau")
	main._kept = {}; main._turn_off(); _pump(main, 4)
	check(s.state == Startup.OFF and main.power == 0 and not main.hud.visible, "le jeu s'ouvre sur un ecran eteint")
	main.facade.power.emit(); _pump(main, .5)
	main.facade.power.emit(); check(s.state == Startup.POST, "POWER l'allume, un double clic aussi"); _pump(main, 3.2)
	check(s.state == Startup.LOGO, "le PC demarre, puis le generique de B&Mo"); _pump(main, 9)
	check(s.state == Startup.MENU and main.sound._mood[4] == 1 and main.sound._gain[0] > .9 and s.rows()[0] == &"new", "puis son menu, en musique ; rien a continuer")
	click.call(row.call(&"volume") + Vector2(208, 0)); check(absf(main.facade.volume.value - 58) < 3, "le volume se regle : %d" % main.facade.volume.value)
	key.call(KEY_UP); key.call(KEY_UP); key.call(KEY_ENTER); _pump(main, .2)
	check(s.state == Startup.SETUP and s.page == Startup.HELLO, "New game : l'installation, au clavier")
	for i in 2: var was: bool = main.facade.full; click.call(Vector2(1574, 18)); check(main.facade.full != was and s.page == Startup.HELLO, "le plein ecran se change pendant l'installation")
	main.facade.power_key.grab_focus()      # comme apres un vrai clic sur POWER
	var up := InputEventKey.new(); up.keycode = KEY_ENTER; key.call(KEY_ENTER); root.push_input(up); s._next(); check(s.state == Startup.SETUP, "Entree valide le nom, sans appuyer sur POWER"); check(s.page == Startup.NAME, "un double clic ne saute pas la page du nom")
	for c in "Mia1": key.call(KEY_A, c)
	key.call(KEY_BACKSPACE); for i in 20: key.call(KEY_M, "m")
	check(s.typed.length() == Startup.LONGEST and s.typed.begins_with("Miam") and main.facade.volume.value > 0, "le nom s'ecrit, douze lettres au plus")
	for i in 9: key.call(KEY_BACKSPACE)
	click.call(Startup.NEXT.get_center()); click.call(Startup.NEXT.get_center()); key.call(KEY_ENTER)
	check(s.page == Startup.DEAL, "sans cocher, on n'accepte pas le contrat")
	click.call(Startup.CHECK.get_center()); click.call(Startup.NEXT.get_center()); check(s.page == Startup.COPY, "coche : la suite"); key.call(KEY_ENTER); check(s.page == Startup.COPY, "une touche deja partie ne passe pas la publicite"); _pump(main, 23); check(s.page == Startup.COPY, "la publicite va jusqu'au bout"); _pump(main, 2)
	check(s.page == Startup.READY and s.on(), "elle attend qu'on la reveille"); click.call(Startup.NEXT.get_center()); _pump(main, 2.4)
	check(not s.on() and main.world is Desktop and main._kept.name == "Mia" and main.power == 1, "puis le bureau")
	_pump(main, 1.5); check(not s.visible and main.world.line == "Good morning, Mia!" and "To: Mia" in Texts.page("welcome")[2], "elle dit bonjour par son nom")
	main._kept.desk = {done = true, filed = {}, restored = 0}; main.facade.power.emit(); _pump(main, 1)
	check(s.state == Startup.OFF and main.power == 0, "POWER eteint pendant la partie"); key.call(KEY_SPACE); _pump(main, .5); key.call(KEY_SPACE)
	check(s.state == Startup.MENU and s.rows()[0] == &"go", "une partie existe : une touche passe le demarrage, Continue est en haut")
	click.call(row.call(&"new")); check(s.state == Startup.MENU and main._kept.has("desk"), "New game demande confirmation")
	click.call(row.call(&"new")); _pump(main, .1); key.call(KEY_ESCAPE); check(s.state == Startup.MENU and main._kept.has("desk"), "renoncer ne perd rien")
	key.call(KEY_ENTER); _pump(main, 1.5)
	check(not s.on() and main.world is not Desktop and main.hud.visible, "Continue : la foret")
	main.facade.debug.emit(); _pump(main, .5); main.facade.power.emit(); _pump(main, .5); check(main.fight == null and s.state == Startup.OFF, "POWER arrete aussi un combat")
	key.call(KEY_ENTER); _pump(main, .5); key.call(KEY_ENTER); key.call(KEY_ENTER); _pump(main, 1.5); check(main.world != null and not s.on(), "et l'on revient")
	for stage in 8:                      # éteinte pendant l'ouverture : elle reprend au même moment
		main._kept.erase("desk"); main._kept.desk = {done = false, filed = {welcome = "work", mum = "home", returns = "trash", wet = "home"}, restored = 0, stage = stage}
		main._before(s.menu); key.call(KEY_ENTER); _pump(main, 3.5)
		var w: Desktop = main.world
		check(w.phase in [[Desktop.SORT, Desktop.STRANGE], [Desktop.LOST], [Desktop.TIDY], [Desktop.LETTER], [Desktop.CHOICE], [Desktop.FLEE], [Desktop.BEHIND], [Desktop.FALL]][stage], "reprise %d : phase %d" % [stage, w.phase])
		main._save_records(); check(int(main._kept.desk.stage) == stage and await _finish(main, w), "et l'ouverture se finit")
	for k in 120:                        # n'importe quoi : jamais d'erreur, et l'on arrive toujours quelque part
		if not s.on(): main._turn_off()
		var bye: int = s.rows().find(&"quit")    # « Shut down » fermerait le test
		if s.state == Startup.MENU and s.sel == bye: key.call(KEY_UP)
		if randf() < .5: click.call(s._row(randi() % bye).get_center() if s.state == Startup.MENU else [Startup.NEXT, Startup.BACK, Startup.CHECK].pick_random().get_center())
		else: key.call([KEY_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT].pick_random())
		_pump(main, randf() * .5); await process_frame
	check(true, "cent vingt gestes au hasard"); Texts.player = ""
	main.queue_free()

## Le bureau du début, à la souris.
func desk() -> void:
	var main := await _open()
	var w: Desktop = main.world
	var click := func(p: Vector2) -> void: _mouse(main, p); _button(main, p, true); _button(main, p, false)
	var until := func(f: Callable, most := 14.0) -> bool:
		for i in int(most / DT):
			if f.call(): return true
			main._process(DT)
		return f.call()
	check(w != null and w.wild == 0 and main.scene == main._wide and main.realm == main.get_node("View/Desktop"), "une premiere partie s'ouvre sur le bureau : elle est une orbe")
	var frames := [w.lamps.all(func(l: World.Lamp) -> bool: return l.cells.is_empty()), w.zones[1].knot]
	check(frames == [true, false], "la lumiere ne brule pas encore, et deplacer une fenetre ne coute rien")
	check(until.call(func() -> bool: return w.phase == Desktop.SORT), "elle dit bonjour")
	var ticks := [0]; var hear := func(n: StringName) -> void: ticks[0] += int(n == &"tick")
	w.noise.connect(hear); _pump(main, 12); w.noise.disconnect(hear); check(ticks[0] == 0, "au calme, aucun clic regulier : %d" % ticks[0])      # les lampes éteintes comptaient comme un fusible
	var reading := func() -> bool: return main.hud.open == &"read"
	for step: Array in [["welcome", "home"], ["mum", "trash"], ["returns", "work"]]:
		if step[0] == "returns":
			click.call(Vector2(1160, 366)); _pump(main, 4)
			check(w.carry == "" and main.hud._banner == Texts.UNDER_TIP[0], "une lettre sous une fenetre ne se prend pas")
			_mouse(main, Vector2(1100, 184)); _button(main, Vector2(1100, 184), true)
			for i in 20: _mouse(main, Vector2(1100, 184).lerp(Vector2(760, 480), (i + 1) / 20.0)); main._process(DT)
			_button(main, Vector2(760, 480), false)
		if not reading.call(): click.call(w._v(w._things.letters[step[0]]))
		var ok: bool = until.call(reading) and w.carry == step[0]
		_pump(main, .6); click.call(Vector2(800, 850)); _pump(main, .1)
		click.call(w.folders[step[1]]); if step[0] == "returns":
			check(until.call(func() -> bool: return w.unsure > 1) and w.locked() and not w.filed.has("returns"), "elle hesite devant la lettre encore chaude")
			for i in 9: click.call(w.folders.values().pick_random())
		check(ok and until.call(func() -> bool: return w.filed.get(step[0]) == step[1]) and w.act.id == step[0], "%s : lue, puis rangee dans %s, et le bureau repond" % step)
	check(until.call(func() -> bool: return w.glance >= 0, 20.0) and w.locked() and until.call(func() -> bool: return w.carry == "mum"), "l'oeil la regarde : elle retend une lettre deja rangee")
	click.call(w.folders.work); check(until.call(func() -> bool: return w.carry == "" and w.glance < 0, 8.0) and w.filed.mum == "trash" and w.phase <= Desktop.STRANGE, "ou qu'on la range, sa liste a raison : la lettre etait deja rangee")
	check(until.call(func() -> bool: return w.bin > .9), "la corbeille s'ouvre")
	check(until.call(reading, 20.0) and w.carry == "wet" and w.filed.size() == 3, "la lettre sans expediteur : elle va la chercher sans qu'on le demande")
	_pump(main, 2.5); click.call(Vector2(800, 850))
	check(until.call(func() -> bool: return not w.locked()), "et attend qu'on decide")
	click.call(w.at); check(reading.call(), "un clic sur elle : on relit la lettre qu'elle porte"); _pump(main, 2.5); click.call(Vector2(800, 850)); _pump(main, .1)
	click.call(w.folders.trash)
	check(until.call(func() -> bool: return w.copied >= 0, 20.0), "elle se met a ecrire une copie"); _mouse(main, w._photo()); _pump(main, 8)
	check(w.copied < 1 and w.strange == 0, "tant que la souris attire l'oeil pres d'elle, elle n'ecrit pas"); _mouse(main, Vector2(100, 850))
	check(until.call(func() -> bool: return w.strange == 1) and w.mails.size() == 1 and w._hidden(w.mails[0].at), "meme jetee, elle en cache une copie sous la photo")
	check(until.call(func() -> bool: return w.phase == Desktop.REPAIR, 20.0) and until.call(func() -> bool: return w.phase == Desktop.LOST) and w.wild == 0 and w.strange == 0, "ROGUE la repare : elle est lisse, et a tout oublie")
	_pump(main, 20); click.call(w.mails[0].at); _pump(main, 4)
	check(w.phase == Desktop.LOST and w.carry == "", "rien n'avance tant que la photo cache la copie")
	var find := func(to: Vector2) -> void:      # le joueur déplace la photo et rend la copie
		var hall: Logic.Win = w.wins.filter(func(b: Logic.Win) -> bool: return b.kind == "hall")[0]
		var grab := Vector2(hall.x + 60, hall.y + 14)
		_mouse(main, grab); _button(main, grab, true)
		for i in 20: _mouse(main, grab.lerp(to, (i + 1) / 20.0)); main._process(DT)
		_button(main, to, false); _pump(main, .1)
		if w.mails: click.call(w.mails[0].at)      # sinon, elle attendait à côté et l'a déjà prise
	find.call(Vector2(1200, 130))
	check(until.call(reading) and w.carry == "copy", "le joueur deplace la photo, elle relit sa copie")
	_pump(main, .6); click.call(Vector2(800, 850)); check(reading.call(), "un clic deja parti ne la referme pas")
	_pump(main, 1.8); click.call(Vector2(800, 850)); check(until.call(func() -> bool: return w.phase == Desktop.TIDY), "elle se souvient, ROGUE recommence")
	check(until.call(func() -> bool: return w.phase == Desktop.WAY) and w.zones[1].knot and not w.lamps[0].cells.is_empty() and w.dark(w.at) and w.at.distance_to(w.zones[1].entry) < 60, "il range tout ; sa lumiere brule, elle est a l'ombre")
	var same := range(w.wins.size()).all(func(i: int) -> bool: return Vector2(w.wins[i].x, w.wins[i].y) == w.home[i])
	click.call(Vector2(1480, 600)); _pump(main, 5)
	check(same and w.phase == Desktop.WAY, "sans toucher aux fenetres, elle n'atteint pas le port")
	_untie(main, 1, w._things.knots[0].solution.slice(0, 2)); var used := w.zones[1].moves; main._reset(); _pump(main, .2)
	check(used == 2 and w.phase == Desktop.WAY and w.zones[1].moves == 0 and w.zones[1].energy == w.zones[1].energy_max and w.dark(w.at), "R remet le puzzle au depart, sans rejouer la scene")
	w.at = Vector2(800, 700); w.target = Vector2.INF
	var lost: bool = until.call(func() -> bool: return w.phase == Desktop.REPAIR, 3.0)
	check(lost and until.call(func() -> bool: return w.phase == Desktop.WAY) and w.wild < .3 and w.dark(w.at) and w.falls == 1 and w.life == 1, "en pleine lumiere elle ne brule pas : elle oublie, et repart du debut du chemin")
	_pump(main, 4); check(w.wild == Desktop.ORBE, "puis se rappelle")
	_untie(main, 1, w._things.knots[0].solution)
	check(until.call(func() -> bool: return w.phase == Desktop.LETTER) and w.zones[1].moves == int(w._things.knots[0].par), "denoue en %d gestes : la seconde lettre s'ecrit" % w.zones[1].moves)
	check(until.call(func() -> bool: return w.phase == Desktop.CHOICE, 30.0) and w.wild < 1 and main.realm.alert == 1 and w.halves > 0, "ROGUE coupe l'adresse en deux, sans un mot, puis demande s'il doit la reparer")
	click.call(Desktop.RESTORE.get_center()); check(w.phase == Desktop.CHOICE and w.restored == 0, "un clic trop rapide ne repond pas a la place du joueur")
	click.call(Desktop.CANCEL.get_center()); _pump(main, .3); check(w.phase == Desktop.CHOICE and w.order == Texts.ORDERS.cancel, "Cancel ne marche pas")
	until.call(func() -> bool: return w.offered)
	click.call(Desktop.RESTORE.get_center())
	check(until.call(func() -> bool: return w.phase == Desktop.STRANGE, 5.0) and w.restored == 1 and w.wild < .3 and w.filed.size() == 4 and w.locked(), "Restore marche : elle est comme neuve")
	var clicks := [0.0]; check(until.call(func() -> bool:
		clicks[0] += DT; if int(clicks[0] * 60) % 20 == 0: click.call(Vector2(randf() * 1600, 60 + randf() * 800))
		return w.carry == "copy", 20.0) and until.call(func() -> bool: return w.phase == Desktop.CHOICE, 12.0), "elle trouve sa copie toute seule, et il redemande, meme si l'on clique partout")
	until.call(func() -> bool: return w.offered); click.call(Desktop.RESTORE.get_center())
	check(w.restored == 2 and until.call(func() -> bool: return w.offered, 40.0) and w.phase == Desktop.CHOICE and w.typed == 0 and not w.zones[1].knot, "encore Restore : la scene revient au choix, jamais en arriere")
	click.call(Desktop.HOLE)
	check(until.call(func() -> bool: return w.wild == 1, 3.0) and w.phase == Desktop.AWAKE, "la corbeille : elle s'eveille, et seulement la")
	check(until.call(func() -> bool: return w.phase == Desktop.FLEE) and until.call(func() -> bool: return w.plugs.size() == 1), "il jette une fenetre sur la corbeille")
	_pump(main, 20); check(w.phase == Desktop.FLEE and not w.over, "sans le joueur, elle ne passe pas")
	var asleep: bool = _clear(main, w) and until.call(func() -> bool: return w.phase == Desktop.BEHIND, 4.0)
	check(asleep and until.call(func() -> bool: return w.phase == Desktop.CHASE, 8.0) and main.realm.alert > .5, "dans la corbeille : l'oeil s'y colle, la trouve, et plonge derriere elle")
	var hung := w.at; _mouse(main, Vector2(300, 800)); click.call(Vector2(300, 800)); _pump(main, .5)
	check(w.at.distance_to(hung) < 5 and w.chase.broken == 0, "la souris ne la bouge pas")
	w.chase.t = 3.0; var stuck: bool = w._lost_there(); Diver.keys(Vector2.LEFT); _pump(main, .1); Diver.keys(Vector2.ZERO)
	check(stuck and not w._lost_there() and w._hinted.is_empty(), "les aides se taisent, sauf pour qui ne bouge pas")
	check(["home", "work", "trash"].all(func(f: String) -> bool: return Texts.DESK.has("kept_" + f)), "au moment du choix, elle rappelle ou l'on a range la lettre de Mum")
	main.away = true; var then: float = w.chase.t; _pump(main, 1); var still: bool = w.chase.t == then; main.away = false
	main.facade.debug.emit(); main.show_map(); _pump(main, .2)
	check(still and main.fight == null and main.world == w and main.hud._banner != Texts.NO_MAP[0], "fenetre quittee : elle attend ; DEBUG et TAB ne coupent pas la poursuite")
	var parts := {}; asleep = until.call(func() -> bool:
		if w.phase == Desktop.CHASE: parts[w.chase.part] = true; Diver.under(w)
		return w.phase == Desktop.FALL, 150.0) and parts.size() == 5 and w.chase.broken >= 3
	check(asleep and w.memo().stage == 7 and w.life == 1, "au clavier : elle se cache, brise ses fenetres, et Cancel cede (%d brisees)" % w.chase.broken)
	Diver.keys(Vector2.LEFT); _pump(main, 5); var left := w.at.x; Diver.keys(Vector2.ZERO)
	check(left < 500, "elle se dirige dans la chute")
	check(until.call(func() -> bool: return main.world is not Desktop, 30.0) and main.world.at == main.world.saves[0] and main._kept.desk.done and main._kept.desk.filed.wet == "trash" and main._kept.desk.restored == 2 and main.world.born == 1, "elle sort : la foret, et ses choix sont retenus")
	_pump(main, 1.5); check(main._veil == 0 and main.scene.get_shader_parameter("indoor") == 0.0 and main.scene.get_shader_parameter("gate_k") == -1.0 and main.post.get_shader_parameter("zoom") == Vector3(800, 450, 1) and main.post.get_shader_parameter("sun") == 0.0 and main.realm.power() == 0, "rien du bureau ne reste a l'ecran")
	main.start_desk(); w = main.world; click.call(w._v(w._things.letters.welcome))      # sans attendre qu'elle ait fini de dire bonjour
	until.call(func() -> bool: return w.carry == "welcome"); _pump(main, .6); click.call(Vector2(800, 850)); _pump(main, .1); click.call(w.folders.work)
	check(until.call(func() -> bool: return w.filed.has("welcome")), "une lettre prise des la premiere seconde se range aussi")
	main.start_desk(); w = main.world; _pump(main, 6); click.call(w._v(w._things.letters.mum))
	check(until.call(func() -> bool: return w.carry != "") and w.carry == "mum", "Mum d'abord : elle ne ramasse pas celle qui est sur son chemin")
	for c: Array in [["returns", Vector2(260, 650), "work"], ["returns", Vector2(460, 650), "work"], ["mum", Vector2(260, 650), "home"]]:
		main.start_desk(); w = main.world; _pump(main, 6); w.mails.clear(); w._arrive(c[1]); w.wait = 0; w.carry = c[0]; click.call(w.folders[c[2]])
		check(until.call(func() -> bool: return w.filed.has(c[0])) and w.filed[c[0]] == c[2], "%s va dans %s, le dossier clique, pas celui qu'elle frole" % [c[0], c[2]])
	main.start_desk(); w = main.world; _pump(main, 7); w.mails.clear(); w.filed = {welcome = "work", mum = "home", returns = "work"}
	w.phase = Desktop.STRANGE; w._drop("wet", true); _pump(main, .5); w.wins[0].x = w.mails[0].at.x - 150; w.wins[0].y = w.mails[0].at.y - 100
	check(until.call(func() -> bool: return w.carry == "wet"), "une fenetre posee sur la lettre mouillee ne bloque pas la scene")
	main.start_desk(); w = main.world; _pump(main, 20); check(w.line == "" and until.call(func() -> bool: return w.line == Texts.DESK.click, 20.0), "le joueur qui ne fait rien : elle redit quoi faire")
	w.held = -1; var free := range(4).all(func(i: int) -> bool: return w.legal(i, w.wins[i].x + 10, w.wins[i].y) or w.legal(i, w.wins[i].x - 10, w.wins[i].y))
	check(free, "les quatre fenetres se deplacent des le debut")
	main.queue_free()

## La poursuite : un joueur attentif passe d'où qu'il parte ; celui qui attend, ou qui fonce sans regarder, non.
func chase() -> void:
	for kind in 3:
		var outs := 0; var most := 0.0; var falls := [0]; var at_part := []
		for s in 3:
			var c := Chase.new(); var t := 0.0
			c.event.connect(func(e: StringName) -> void: falls[0] += int(e == &"caught"))
			c.begin(0); c.at.x = [800, 300, 1300][s]
			while not c.out and t < 120:
				t += DT
				match kind:
					0: if Diver.play(c): c.dash()
					1: c.steer = Vector2.ZERO
					2: c.steer = Vector2.DOWN; if int(t * 60) % 20 == 0: c.dash()
				c.frame(DT)
			outs += int(c.out); most = maxf(most, t); at_part.append(c.part)
		if kind == 0: check(outs == 3 and most < 100 and falls[0] <= 3, "l'attentif sort trois fois sur trois, en %d s au plus, repris %d fois" % [most, falls[0]])
		else: check(outs == 0, "%s ne passe pas (parties %s)" % [["", "attendre", "foncer tout droit"][kind], at_part])
	var g := Chase.new(); g.begin(Chase.CANCEL); g.panes.clear(); g._raise([0, Chase.GATE, 0, 92]); g._done = 99; g.panes[0].y = 500; g.at = Vector2(500, 440); g.dir = Vector2.DOWN; g.lunge = .2
	for i in 20: g.frame(DT)
	var held := not g.out and g.at.y < 500
	g.at = Vector2(1170, 400); g.rest = 0; g.dash()
	for i in 20: g.frame(DT)
	check(held and g.out, "la grande fenetre : « Stop her » la repousse, « Cancel » cede")
	var up := Chase.new(); var took := [0]; up.event.connect(func(e: StringName) -> void: took[0] += int(e == &"caught"))
	up.begin(Chase.DASH); up._done = 99; up.steer = Vector2.UP
	for i in 180: up.frame(DT); if i % 40 == 0: up.dash()
	check(took[0] == 0, "vers le haut : elle ne se jette pas dans l'oeil")
	g = Chase.new(); g.begin(Chase.CANCEL); g.panes.clear(); g._raise([0, Chase.GATE, 0, 92]); g._done = 99; g.panes[0].y = 800; g.at = Vector2(1170, 760)
	var said := [0]; g.event.connect(func(e: StringName) -> void: said[0] += int(e == &"refused")); g.dash()
	for i in 10: g.frame(DT)
	check(not g.out and said[0] == 0 and g.rest < .1, "trop tot sur Cancel : rien n'est refuse, on peut recommencer")
	for pity in 2:                       # il regarde deux fois, d'un bord puis de l'autre ; sauf si elle a trop souvent été prise
		var l := Chase.new(); l.begin(Chase.HIDE); l.tries = Chase.PITY * pity; l._looked = 2; l.t = 17.4; l._done = 99
		var burns := []; var was := false
		for i in 480:
			l.life = 1; l.at = Vector2(1000, 600); l.frame(DT)
			if l.blazing() and not was: burns.append(l.eye.x)
			was = l.blazing()
		check(burns.size() == 2 - pity and (pity or absf(burns[1] - burns[0]) > 400), ["son second regard vient de l'autre cote", "reprise quatre fois : il ne regarde plus qu'une fois"][pity])
	var idle := Chase.new(); idle.begin(Chase.MOVE); var times := [0, 0, 0, 0, 0]
	idle.event.connect(func(e: StringName) -> void: times[idle.part] += int(e == &"caught"))
	for i in 60 * 600: if not idle.out: idle.frame(DT)
	check(idle.out and times.max() <= Chase.PITY + 1, "celui qui ne touche a rien finit par tomber (prises par partie : %s)" % [times])
	var heard := []                      # les trois ensemble : la vitre s'entend, le passage ouvert non
	for x: float in [640, 1280]:
		var d := Chase.new(); d.begin(Chase.ALL); d._raise([0, Chase.RED, 640, 100]); d._done = 99; d.panes[0].y = 500; d.at = Vector2(x + 160, 430); d.dash()
		for i in 90: d.frame(DT)
		heard.append([d.broken, d.look > 0 and absf(d.eye.x - 800) < 1])
	check(heard == [[1, true], [0, false]], "briser une fenetre attire son regard au-dessus du trou ; le passage ouvert, non %s" % [heard])
	var q := Chase.new(); q.begin(Chase.MOVE); q.at = Vector2(800, 430); q._raise([0, 0, 640, 100]); q._done = 99; q.panes[0].y = 460; q.dash()
	for i in 20: q.frame(DT)
	check(q.at.y < q.panes[0].y and q.broken == 0, "une fenetre du bureau ne se brise pas")

## Le bureau encore, par quelqu'un qui n'écoute rien : d'où qu'il en soit, la scène doit toujours pouvoir se finir.
func mess() -> void:
	var main := await _open()
	var w: Desktop
	var click := func(p: Vector2) -> void: _mouse(main, p); _button(main, p, true); _button(main, p, false)
	var bad := 0; var last := []; var done := 0
	for turn in 4:                       # n'importe quoi, n'importe quand, mais souvent sur ce qui compte
		main.start_desk(); w = main.world
		for i in [20, 60, 100, 140][turn]:
			if main.world != w: break
			var some: Array = w.folders.values() + w._things.letters.values().map(func(a: Array) -> Vector2: return w._v(a)) + [w.port, Desktop.HOLE, Desktop.CANCEL.get_center(), w._photo()] + w.mails.map(func(m: Desktop.Mail) -> Vector2: return m.at) + ([Desktop.RESTORE.get_center()] if randf() < .2 else [])
			var p: Vector2 = some.pick_random() if randf() < .75 else Vector2(randf_range(5, 1595), randf_range(40, 890))
			if randf() < .75: click.call(p)
			else:
				var b: Logic.Win = w.wins.pick_random(); if randf() < .6: p = Vector2(b.x + 60, b.y + 12)
				_mouse(main, p); _button(main, p, true); _mouse(main, p + Vector2(randf_range(-300, 300), randf_range(-300, 300))); _button(main, p, false)
			_pump(main, randf_range(0, 1.5) if randf() < .4 else 5.0)
			await process_frame               # sans cela, tout ce qui attend une vraie image s'accumule, et Godot met une minute à fermer
			if w.phase == Desktop.WAY and randf() < .06: _untie(main, 1, w._things.knots[0].solution)
			if main.world == w and (not Rect2(0, 36, 1600, 864).has_point(w.at) or w.carry and w.filed.has(w.carry) and w.carry != "mum" or w.phase == Desktop.WAY and w.zones[1].energy < 0): bad += 1
		last.append(w.phase if main.world == w else 99); done += int(await _finish(main, w))
	check(bad == 0 and done == 4, "apres des gestes au hasard, la scene se finit toujours : %d fois sur 4 (arretes aux etapes %s)" % [done, last])
	main.queue_free()

## La fuite : tire les fenêtres de ROGUE loin de la corbeille.
func _clear(main: Control, w: Desktop) -> bool:
	for i in 24:
		_pump(main, .4)
		for p: Desktop.Plug in w.plugs.filter(w._over_hole):
			if p.fall < 1: continue
			var hand: Vector2 = Vector2(1590, 890).min(p.at + Desktop.PLUG - Vector2(20, 20)); while w._plug_at(hand) != p and hand.x > p.at.x: hand -= Vector2(40, 15)
			if w._plug_at(hand) != p: continue
			_mouse(main, hand); _button(main, hand, true); var there := hand - Vector2(500, 0) if i % 2 else Vector2(1595, hand.y)      # à gauche, ou hors de l'écran
			_mouse(main, there); _button(main, there, false); _pump(main, .1)
		if w.over or w.phase != Desktop.FLEE: return true
	return false

## Finit l'ouverture depuis n'importe où, comme un joueur qui a compris.
func _finish(main: Control, w: Desktop) -> bool:
	var click := func(p: Vector2) -> void: _mouse(main, p); _button(main, p, true); _button(main, p, false)
	for i in 160:
		await process_frame
		if main.world != w: return true
		if main.hud.open == &"read": _pump(main, 2.5); click.call(Vector2(800, 850)); _pump(main, .1); continue
		_pump(main, 1)
		if w.phase == Desktop.CHASE: w._fall()      # la poursuite a son propre test
		if w.locked() or main.world != w: continue
		match w.phase:
			Desktop.WAY: _untie(main, 1, w._things.knots[0].solution)
			Desktop.FLEE: _clear(main, w)
			Desktop.CHOICE: if w.offered: click.call(Desktop.HOLE)
			_:
				if w.carry: click.call(w.folders[["work", "home", "trash"].filter(func(k: String) -> bool: return w.pick(w.folders[k]) < 0)[0]]); _pump(main, 3)
				elif w.mails:
					var over := w.pick(w.mails[0].at)
					if over >= 0:            # une fenêtre la couvre : la tirer ailleurs, n'importe où ; coincée entre les autres, en tirer une autre
						if i % 4 == 3: over = randi() % w.wins.size()
						var from := Vector2(w.wins[over].x + 60, w.wins[over].y + 14)
						_mouse(main, from); _button(main, from, true)
						var to := Vector2(randf_range(80, 1300), randf_range(60, 700))
						for k in 20: _mouse(main, from.lerp(to, (k + 1) / 20.0)); main._process(DT)
						_button(main, to, false)
					else: click.call(w.mails[0].at); _pump(main, 3)
	print("         bloquee : etape %d, porte %s, lettres %s, elle en %s, cible %s" % [w.phase, w.carry, w.mails.map(func(m: Desktop.Mail) -> Array: return [m.id, m.at, w.pick(m.at)]), w.at, w.target])
	return false

func screen() -> void:
	var quiet: Node = load("res://sound.gd").new(); root.add_child(quiet)
	check(range(16).all(func(i: int) -> bool: return quiet._mix.get_sync_stream_volume(i) < -60) and range(5).all(func(i: int) -> bool: return quiet._war_mix.get_sync_stream_volume(i) < -60), "au lancement, aucune musique ne part avant qu'on sache laquelle jouer")
	var f := Fight.new(); f.duel(Socket.new(World.new())); f.trap = 0; var b := f.boss(); quiet._mob = {}
	for k in ["roar", "groan", "boo", "yay", "tease"]: quiet._mob[k] = [AudioStreamWAV.new(), AudioStreamWAV.new()]
	var hush := func(state: int, seconds: float) -> int:      # combien de fois la foule parle
		var from: int = quiet._turn; var said := 0; b.state = state
		for i in int(seconds / DT):
			quiet._crowd(f, DT)
			if quiet._turn != from: said += 1; from = quiet._turn
		return said
	check(hush.call(Fight.STAB, 10) == 0 and hush.call(Fight.SWELL, 10) == 0, "la foule retient son souffle quand le Gatekeeper attaque")
	f.roar = 1; check(hush.call(Fight.STAB, .2) == 0 and hush.call(Fight.STAB, .5) == 2, "elle reagit apres le coup, un gradin puis l'autre")
	check(hush.call(Fight.STALK, 10) >= 2, "elle parle quand il tourne autour d'elle")
	quiet.free()
	var main := await _open()
	var click := func(p: Vector2) -> void: _mouse(main, p); _button(main, p, true); _button(main, p, false)
	var key := func(k: int) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; root.push_input(e)
	key.call(KEY_TAB); check(main.hud.open == &"" and main.hud._banner == Texts.NO_MAP[0], "sur le bureau, pas encore de carte")
	click.call(Vector2(170, 18)); check(main.hud.open == &"menu" and main.hud.menu == 1, "menu Places")
	click.call(Vector2(200, 36 + 6 + 32 * 2 + 16)); _pump(main, 1.5)
	check(main.world is not Desktop and main.fight == null, "Thread Forest")
	var w: World = main.world
	key.call(KEY_TAB); var t := w.time; _pump(main, .5)
	check(main.hud.open == &"map" and w.time == t, "Tab ouvre la carte, le temps s'arrete")
	key.call(KEY_ESCAPE); check(main.hud.open == &"", "Echap la ferme")
	for full in [true, false]:
		click.call(main.hud.FULL.get_center())
		var wide: float = main.facade.screen.size.x
		check(main.facade.full == full and main.facade.debug_key.visible != full and (wide > main.size.x * .98 or wide >= main.size.y * 16 / 9 * .98 or not full), "icone plein ecran : %s, image large de %.0f" % ["oui" if full else "non", wide])
	click.call(Vector2(80, 18)); click.call(Vector2(100, 58))
	check(main.fight != null and main.world == null and main.arena.visible and not main.realm.visible, "menu Applications : le combat")
	_pump(main, .5); t = main.fight.time
	click.call(Vector2(80, 18)); _pump(main, .5); check(t > 0 and main.fight.time == t, "un menu met le combat en pause")
	main.hud.close(); main._on_chosen(&"threads", 0); _pump(main, 1.5)
	check(main.world == w and main.fight == null and not main.arena.visible, "et l'on retrouve la foret")
	w.pieces = {host = true, tail = true}; w.save = 2
	click.call(Vector2(240, 18)); click.call(Vector2(260, 36 + 6 + 32 * 3 + 16))
	_pump(main, .3); check(main.hud.open == &"menu" and main.world == w, "New game demande confirmation")
	click.call(Vector2(260, 36 + 6 + 32 * 3 + 16)); _pump(main, 1.5)
	check(main.startup.state == Startup.SETUP and main._kept.has("threads"), "puis MODE 4 se reinstalle ; rien n'est encore efface")
	main.startup._turn(Startup.WAKE); _pump(main, 4)
	check(main.world is Desktop and not main._kept.has("threads") and main._kept.desk.stage == 0 and main._kept.desk.filed.is_empty(), "et tout recommence"); Texts.player = ""
	main._on_chosen(&"threads", 0); _pump(main, 1.5)
	check(main.world != w and main.world.pieces.is_empty(), "la foret aussi")
	main.queue_free()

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

## Une arène vide : elle au centre, lampe à droite braquée sur elle, une Sentinelle à gauche si demandé.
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
	check(f.panes[0].hp == Fight.PANE_HP - 1.5 and f.ink < Fight.INK - Fight.BIG_HIT + 1, "le super-sbire traverse une fenetre et la touche")
	f = _duel(Fight.STUNNED); f._stun(f.foes[0], 1); f._stun(f.foes[0], 1)
	check(f.foes[0].state == Fight.REST, "deux etourdissements de suite : elle resiste au second")
	f = _duel(Fight.STALK); f.lamp_off = 99; f.foes[0].at = f.at - Vector2(80, 0); _run(f, 1.2)
	check(f.ink < Fight.INK - Fight.SNAP_HIT + 3 and f.ink > Fight.INK - Fight.HIT_COST, "rester collee a une Sentinelle : elle mord")
	f = _duel(Fight.STALK); f.fury = Fight.FURY - 1; f.unleash(); _run(f, .4)
	check(f.rampage <= 0, "super-combo refuse tant que la barre n'est pas pleine")
	f.fury = Fight.FURY; f.foes[0].at = Vector2(560, 450); f.ink = 60; f.unleash(); _run(f, 1.6)
	check(f.foes.is_empty() and f.fury == 0 and f.ink >= 60, "super-combo : la Sentinelle est effacee, elle est indemne")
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
	# enchaîner
	f = _duel(Fight.STALK); f.lamp_off = 99; f.foes[0].clock = 9; f.foes[0].hp = 9; f.foes[0].at = Vector2(700, 450); f.aim_at = Vector2(300, 450); f.rush(); _run(f, .19 + .16); var hp := f.foes[0].hp; before = f.at.x < f.foes[0].at.x - 60; f.slash(); f.release(); _run(f, .14)
	check(before and f.kind == Fight.STAB_BACK and hp - f.foes[0].hp == 2 and f.cut_dir.x > .8, "apres l'avoir traverse, un clic le frappe dans le dos, sans viser")
	check(str(f.line) == str([&"rush", &"backstab"]), "et l'enchainement s'ecrit : %s" % [f.line])
	f = _duel(Fight.CHARGE); f.lamp_off = 99; f.foes[0].hp = 9; f.aim_at = Vector2(520, 450); f.guard = true; f.guard_for = 1; _run(f, .28); hp = f.foes[0].hp; f.guard = false; f.aim_at = Vector2(800, 100); f.slash(); f.release(); _run(f, .16)
	check(hp == 9 and hp - f.foes[0].hp == 2 and f.kind == Fight.COUNTER, "apres une parade, un clic part aussitot vers elle : %d" % (hp - f.foes[0].hp))
	var parry := func(first: float, press: float) -> Fight:      # un clic a l'instant first, le bouclier leve a l'instant press, la charge arrive vers .27 s
		var g := _duel(Fight.CHARGE); g.lamp_off = 99; g.foes[0].hp = 9; g.foes[0].at = Vector2(420, 450); g.aim_at = Vector2(300, 450); g.guard = press < 0
		if press < 0: g.guard_for = 1
		for i in 40:
			if absf(i * DT - first) < DT * .5: g.slash(); g.release()
			g.guard = press < 0 or i * DT >= press
			g.frame(DT)
			if g.foes[0].state != Fight.CHARGE: break
		return g
	f = parry.call(.05, -1.0); check(f.ink == Fight.INK and f.parries == 0 and f._prey_t <= 0, "bouclier tenu et epee martelee : le coup est arrete, sans parade parfaite ni riposte")
	f = parry.call(-1.0, .14); check(f.parries == 1 and f._prey_t > 0, "bouclier leve au dernier moment : parade parfaite, et riposte")
	var fill := func(moves: Array) -> float:
		var g := _duel()
		for i in moves.size(): g._land(moves[i], i + 1); g._charge_fury(Fight.FURY_HIT * g._gain)
		return g.fury
	check(fill.call([&"cut", &"rush", &"backstab", &"heavy", &"cut"]) > fill.call([&"cut", &"cut", &"cut", &"cut", &"cut"]) * 2, "varier remplit la barre deux fois plus vite que repeter")
	# le coup charge
	var hold := func(seconds: float, far: float, way := Vector2.ZERO) -> Fight:
		var g := _duel(Fight.STALK); g.lamp_off = 99; g.foes[0].hp = 99; g.foes[0].clock = 9; g.foes[0].hold = 9; g.foes[0].at = Vector2(800 - far, 450); g.aim_at = Vector2(100, 450); g.steer = way; g.slash(); _run(g, seconds); g.release(); g.steer = Vector2.ZERO; _run(g, .2); return g
	f = hold.call(Fight.WIND + .05, 230.0)
	check(99 - f.foes[0].hp == Fight.HEAVY_SMALL and Fight.HEAVY_SMALL < Fight.FOE_HP and f.foes[0].state == Fight.STUNNED, "clic tenu une demi-seconde, puis relache : un grand coup, de loin, qui assomme sans tuer")
	check((hold.call(Fight.WIND - .1, 230.0) as Fight).heavy_id == 0, "relache trop tot : rien de plus que le clic")
	check(absf((hold.call(1.5, 700.0, Vector2.UP) as Fight).at.y - 450) < Fight.SPEED * 1.5 * .72, "elle est lente tant qu'elle charge")
	f = _duel(); f.slash(); _run(f, .7); f.guard = true; _run(f, .05); before = f.wind == 0 and f.guarding; f.guard = false; _run(f, .7); f.rush(); _run(f, .05)
	check(before and f.wind > 0 and f.rushing > 0, "le bouclier annule la charge, pas la ruee")
	f.release(); _run(f, Fight.RUSH_TIME + .1); check(f.heavy_id == 1 and f.at.distance_to(f.heavy_from) < 200, "relachee pendant la ruee, le coup part a l'arrivee")
	f = _duel(); f.slash(); f.rush(); _run(f, .1); f.release(); _run(f, .5); check(f.heavy_id == 0, "une ruee et un simple clic ne donnent pas un coup charge")
	f = _duel(); f.lamp_off = 9; f.ink = 50; _run(f, 3)
	check(f.ink > 50 and f.ink < 58, "l'ombre soigne peu : %.0f d'encre en 3 secondes" % (f.ink - 50))
	f = _duel(Fight.CHARGE); f.at = Vector2(800, 800); f.foes[0].chain = 1; f.foes[0].left = 60; _run(f, .15)
	check(f.foes[0].state == Fight.AIM, "une charge dans le vide s'enchaine")
	f = _duel(Fight.STALK); f.lamp_off = 99; f.foes[0].at = Vector2(300, 450); f.at = Vector2(1300, 450); f._open(Vector2(700, 200), 1, Vector2(100, 500)); f.panes[0].shown = 1; f.panes[0].hp = 99; _run(f, 4)
	check(f.foes[0].at.x > 800, "une fenetre lui barre la route : elle la contourne")
	f = _duel(Fight.STALK); f.lamp_off = 99; f._open(Vector2(700, 380), 2, Vector2(200, 140)); f.panes[0].shown = 1; f.foes[0].clock = .1; f.foes[0].at = Vector2(480, 450)
	var charged := false; var shoved := false
	for i in 180: f.frame(DT); charged = charged or f.foes[0].state in [Fight.AIM, Fight.CHARGE] and f.covered() != null; shoved = shoved or f.foes[0].state == Fight.SHOVE; if f.covered() == null: break
	check(shoved and not charged and not f.panes[0].box.has_point(f.at) and f.ink == Fight.INK, "sous une fenetre : elle ne charge pas dedans, elle vient la pousser")
	f = _duel(Fight.STALK); f.lamp_off = 99; f._open(Vector2(700, 380), 1, Vector2(200, 140)); f.panes[0].shown = 1; f.foes[0].at = Vector2(480, 450); f.foes[0].clock = .1
	var crept := false
	for i in 600: f.frame(DT); crept = crept or f.foes[0].under and f.foes[0].state == Fight.AIM; if f.ink < Fight.INK: break
	check(crept and f.ink < Fight.INK and f.panes[0].hp == Fight.PANE_HP, "une fenetre verrouillee n'est pas un abri pour toujours : elle passe dessous, sans la casser")
	f = _duel(Fight.STALK); f.lamp_off = 99; f._open(Vector2(700, 300), 1, Vector2(60, 300)); f.panes[0].shown = 1; f.panes[0].fixed = false; f.at = Vector2(860, 450); f.foes[0].at = Vector2(480, 450); f.foes[0].clock = .1
	for i in 360: f.frame(DT); if f.foes[0].state == Fight.CHARGE: break
	check(f.foes[0].state == Fight.CHARGE and f.panes[0].hp == Fight.PANE_HP and f._open_way(f.foes[0].at, f.at), "derriere une fenetre : elle fait le tour avant de charger, sans la toucher")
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
	_button(main, main.hud.BUTTON.get_center(), true)
	check(not main.fight.won and main.fight.wave == 0, "bouton du dialogue de fin : le combat recommence")
	_button(main, Vector2(900, 400), true)
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE; e.physical_keycode = KEY_SPACE; e.pressed = true
	root.push_input(e)
	check(main.fight._slash_wish > 0 and main.fight._rush_wish > 0 and main.fight.hold, "clic : epee, espace : ruee"); _button(main, Vector2(900, 10), false)
	check(not main.fight.hold, "relacher le clic au-dessus de la barre du haut compte aussi")
	e = InputEventKey.new(); e.keycode = KEY_E; e.pressed = true
	root.push_input(e)
	check(main.fight._super_wish > 0, "E : super-combo")
	for i in 90: main._process(DT)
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
		_take(main, w.wins.find(b))
		for p in _glide_way(w, w.wins.find(b), Vector2(moves[i][1], moves[i][2])): _mouse(main, _pane(main, w.wins.find(b), p + Vector2(100, 14))); main._process(DT / 4)
		for j in 8: _mouse(main, _pane(main, w.wins.find(b), to)); main._process(DT / 4)
		_button(main, _pane(main, w.wins.find(b), to), false)
	_walk(main, z.goal)
	for i in 30: main._process(DT)

## Ou l'on voit un point du sol, et un point d'une fenetre, dans l'ecran.
func _spot(main: Control, p: Vector2) -> Vector2: return p + main.realm.lift(p) - main.realm.cam
func _pane(main: Control, i: int, p: Vector2) -> Vector2:
	var b: Logic.Win = main.world.wins[i]; var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
	return p - main.realm.cam if main.realm.forest == null else p - c + main.realm.forest.seen(c, main.realm._tall.get(i, main.world.ground(c)))
func _take(main: Control, i: int) -> void:
	var b: Logic.Win = main.world.wins[i]; var p := _pane(main, i, Vector2(b.x + 100, b.y + 14)); _mouse(main, p); _button(main, p, true)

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

## Ses premiers pas dans la forêt : elle tombe, elle parle, on répond. Les aides ne viennent que si l'on est perdu.
func arrive() -> void:
	var main := await _forest(false); var w: World = main.world; var a: Arrival = main.realm.arrival; var shown := []
	a.cue.connect(func(name: String, _u: String, _s: float) -> void: shown.append(name))
	var asks := func() -> bool: return not a.choices.is_empty()
	var pick := func(i: int) -> void: var p: Vector2 = a.boxes(main.realm._on_screen(), main.realm.MONO)[i].get_center(); _mouse(main, p); _button(main, p, true); _button(main, p, false)
	_pump(main, .3); check(a.height() > 100 and w.wait > 0, "elle tombe, rien ne bouge")
	_pump(main, 1.0); check(a.height() == 0 and shown.is_empty() and a.line == "", "atterrie : ni bandeau, ni parole")
	check(_until(main, 8, asks) and shown == [Texts.THREADS], "elle pose une question, un seul bandeau : le nom du lieu")
	var stood := w.at; pick.call(1); _pump(main, .5)
	check(a.line == Texts.ARRIVAL[0][2][1] and w.target == Vector2.INF and w.at == stood, "on lui repond, et le clic ne la fait pas marcher")
	check(_until(main, 12, func() -> bool: return main._kept.has("arrived")) and main._kept.arrived == "hope" and not a.busy(), "puis elle parle de l'adresse ; sa reponse est gardee")
	check(shown.size() == 1 and _until(main, 12, func() -> bool: return shown.size() == 2) and shown[1] == Texts.INTRO[0], "il ne bouge pas : on lui dit comment marcher")
	w.noise.emit(&"melt"); _pump(main, .1); check(a.line == Texts.ARRIVAL_BURNT and shown[-1] == Texts.LAMP_TIP[0], "brulee : alors seulement, les lampes s'expliquent")
	main.realm.recall_answer("hope")
	check(main.realm._says == Texts.SAYS.half_hope, "a la premiere moitie de l'adresse, elle s'en souvient")
	for s: String in ["", "yet", "little", "with"]: check(Texts.SAYS.has("half_" + s), "chaque reponse a son echo")
	main.queue_free(); await process_frame
	main = await _forest(false); w = main.world; a = main.realm.arrival
	check(_until(main, 8, func() -> bool: return not a.choices.is_empty()) and _until(main, 16, func() -> bool: return a.choices.is_empty()) and a.line == Texts.ARRIVAL_QUIET and _until(main, 12, func() -> bool: return not a.busy()), "sans reponse, elle n'insiste pas")
	w.awake = true; var old := w.memo(); main.queue_free(); await process_frame
	main = await _open(); main._kept.threads = old; main.start_world(); check(main.realm.arrival == null, "une partie deja commencee : elle ne retombe pas"); main.queue_free()

## Les cases qu'on atteint depuis `from`, ronces et scanner du seuil compris.
func _dark(w: World, from: Vector2) -> PackedByteArray:
	var open := PackedByteArray(); open.resize(w.nx * w.ny)
	for c in open.size(): open[c] = int(not w._stone[c] and not (w.threshold and w.threshold.lit(w, Vector2(c % w.nx, c / w.nx) * 10 + Vector2(5, 5))))
	return _spread(w, open, [w.cell(from)])

## La sortie de la clairiere : les ronces, le scanner, la premiere Sentinelle.
func door() -> void:
	var main := await _forest(true, false); var w: World = main.world; var wood: SubViewport = main.get_node("Forest")
	var plain := func() -> int: return wood.root.get_children().filter(func(m: Node) -> bool: return m is MeshInstance3D and wood._light.has(m.mesh)).size()
	wood.far_off(true); var some: int = plain.call(); wood.lay(w); var none: int = plain.call(); wood.far_off(true)
	check(some > 500 and none == 0 and plain.call() == some, "de tres haut, arbres simples, meme quand la foret a ete refaite"); wood.far_off(false); check(plain.call() == 0, "et les vrais au retour")
	var t := w.threshold; var said := []; var v: Node2D = main.realm
	w.uttered.connect(func(s: String) -> void: said.append(s))
	var g: PackedByteArray = _dark(w, t.back); check(not g[w.cell(Vector2(1900, 4240))] and not g[w.cell(w.saves[1])], "les ronces ferment la clairiere, le scanner barre la suite")
	w._arrive(Vector2(1900, 4240)); w.wait = 0; v.follow(0, Vector2.ZERO, true); var spot := _spot(main, Vector2(2010, 4240))
	check(v.cam.x + 1600 > 2100, "on les voit en s'approchant")
	w.steer = Vector2.RIGHT; for i in 60: w.frame(.02)
	check(w.at.x < 1990 and t.stage == 0, "on n'y passe pas")
	w.begin(); t = w.threshold; said.clear(); v.follow(0, Vector2.ZERO, true)
	w.steer = Vector2.ZERO; w._arrive(Vector2(1700, 4240)); w.wait = 0; v.follow(0, Vector2.ZERO, true); spot = _spot(main, Vector2(2010, 4240))
	_mouse(main, spot); _button(main, spot, true); _button(main, spot, false)
	check(not t.armed() and _until(main, 6, func() -> bool: return t.lifting >= 0) and t.stage == 0, "un clic de loin : elle y va, et prend l'epee")
	w.steer = Vector2.LEFT; var stood := w.at; check(_until(main, 4, func() -> bool: return t.lifting < 0) and w.at.distance_to(stood) < 12 and said == [Texts.FOUND_IT[0]], "rien d'autre ne bouge"); w.steer = Vector2.ZERO
	spot = _spot(main, Vector2(2010, 4240)); _mouse(main, spot); _button(main, spot, true); _button(main, spot, false)
	check(_until(main, 3, func() -> bool: return t.stage == 1) and said[-1] == Texts.IT_CUTS, "un second clic : elle tranche")
	g = _dark(w, t.back); check(g[w.cell(Vector2(1900, 4240))] and not g[w.cell(w.saves[1])], "les ronces ouvertes, le scanner barre toujours")
	w._arrive(Vector2(1900, 4240)); w.wait = 0; w.brace(true, t.lamp, .02); check(not w.guarding, "pas de bouclier avant de l'avoir trouve")
	w.steer = Vector2.RIGHT; for i in 300: w.frame(.02)
	check(t.shielded() and t.lifting < 0 and said[-1] == Texts.FOUND_IT[1] and w.life == 1, "tout droit : elle trouve le bouclier avant la lumiere")
	w._arrive(t.back); w.wait = 0; w.steer = Vector2(1, .1); for i in 100: w.frame(.02)
	check(t.stage == 1 and not t.lit(w, w.at) and w.life == 1, "a decouvert, elle n'entre pas dans sa lumiere")
	for i in 20: w.brace(true, w.at + Vector2.LEFT * 90, .02); w.frame(.02)
	check(t.stage == 1 and not t.lit(w, w.at), "bouclier tourne de l'autre cote : non plus")
	for i in 20: w.brace(true, t.lamp, .02); w.steer = w.at.direction_to(t.lamp); w.frame(.02)
	check(t.lit(w, w.at) and w.life == 1 and said[-1] == Texts.IT_STOPS, "bouclier devant : elle avance dans la lumiere sans bruler")
	w.brace(false, t.lamp, .02); w.steer = Vector2.ZERO; for i in 40: w.frame(.02)
	check(w.at.distance_to(t.back) < 30 and w.life > .5, "baisse : elle fond, et revient juste avant")
	w.wait = 0; for i in 200: if t.stage == 1: w.brace(true, t.lamp, .02); w.steer = w.at.direction_to(t.lamp); w.frame(.02)
	check(t.stage == 2 and not w.awake, "elle traverse, il s'eteint ; ROGUE dort encore")
	w.brace(false, t.lamp, .02); w.steer = Vector2.ZERO; var memo := w.memo(); var other := World.new(); other.recall(JSON.parse_string(JSON.stringify(memo)))
	check(other.threshold.stage == 2 and other.at == t.back and other.threshold.cells.is_empty(), "quittee la, on la retrouve la")
	memo.erase("threshold"); memo.save = 1; other = World.new(); other.recall(memo); check(other.threshold == null and not other._stone[other.cell(Vector2(2014, 4240))], "une ancienne partie ne refait pas le seuil")
	for i in 70: if t.heard < 0: w.steer = Vector2.RIGHT; w.frame(.02)
	check(t.heard >= 0 and main.fight == null, "la Sentinelle l'entend, et se retourne d'abord")
	w.steer = Vector2.ZERO; check(_until(main, 4, func() -> bool: return main.fight != null) and main.fight.lone and main.fight.foes.size() == 1 and main.fight.to_come == 0, "puis elle se bat, seule")
	var f: Fight = main.fight; f.drain = 0; check(f.lesson == &"block" and v.hint == Texts.FIRST_BLOWS[0], "on propose de parer")
	f._learn(); check(f.lesson == &"cut" and v.hint == Texts.FIRST_BLOWS[1], "puis de frapper")
	f.ink = 0; f._die(); check(_until(main, 8, func() -> bool: return main.fight == null) and t.stage == 2 and w.at.distance_to(t.back) < 200 and not t.scout in w.patrols, "tombee : elle revient devant, et la Sentinelle a son poste")
	w._arrive(Vector2(2380, 4350)); check(_until(main, 6, func() -> bool: return main.fight != null), "elle la retrouve")
	f = main.fight; for foe in f.foes.duplicate(): f._hurt(foe, 99, Vector2.RIGHT, 0)
	check(_until(main, 8, func() -> bool: return main.fight == null) and t.stage == 3 and said[-1] == Texts.TAKE_BACK and not w.awake and w.beat == 0, "battue : elle dit pourquoi ; la suite n'en est pas plus dure")
	check(_until(main, 8, func() -> bool: return w.threshold == null and w.awake), "alors seulement, ROGUE ouvre l'oeil")
	check(w.eye.distance_to(w.at) > 450 and absf(w.eye.x - w.at.x) < 780 and main.hud._banner == Texts.T_ROGUE and w.seen == 0, "au loin, a l'ecran, sans la voir d'abord")
	w.begin(); w.clear_thorns(); w.threshold.stage = 2; w.threshold.since = 1; w.at = Vector2(2560, 4620); w.threshold.frame(w, .02)
	check(w.threshold.heard >= 0, "passee par le sud, elle est entendue quand meme")
	w.save = 3; w.threshold = null; w.awake = true; main._save_records(); main._fresh = true; main._make(v, World.new()); main._kept.desk = {done = true}; main._resume()
	check(main.world.save == 3 and main.world.awake, "New, puis Back, puis Continue : la partie d'avant est intacte")
	w = main.world; w.begin(); check(w.threshold != null and w.threshold.stage == 0 and w._stone[w.cell(Vector2(2014, 4240))] == 1, "une nouvelle partie remet tout"); main.queue_free()

## past : la sortie de la clairière déjà franchie.
func _forest(landed := true, past := true) -> Control:
	var main := await _open()
	main.start_world()
	if landed: main.realm.arrival = null
	if landed and past: main.world.open_up()
	return main

func knots() -> void:
	var main := await _forest()
	var w: World = main.world
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://threads.json")).knots
	check(w != null and w.at == w.saves[0] and not w.awake and main.scene == main._woods, "la grande carte s'ouvre, l'oeil dort encore")
	for i in range(1, w.zones.size()):
		var z := w.zones[i]
		var off: Vector2 = z.box.position
		if i == 2: w.open_up()
		w._arrive(z.entry); w.dazed = 1e6
		if z.piece:
			_walk(main, z.goal, 8)
			check(not w.pieces.has(z.piece) and w.zone_at(w.at) == i, "%s : impossible sans toucher aux fenetres, et elle n'en sort pas pour chercher" % z.name)
		_untie(main, i, all[i - 1].solution)
		check(w.at.distance_to(z.goal) < 60 and w.falls == 0 and z.moves == int(all[i - 1].par), "%s : denoue en %d gestes, batterie %d sur %d" % [z.name, z.moves, z.energy, z.energy_max])
		if z.piece: check(w.pieces.has(z.piece), "%s : le morceau d'adresse est pris" % z.name)
	check(w.pieces.size() == w.total() and w.total() == 2, "l'adresse est complete")
	# la carte se parcourt en entier, sans toucher a une fenetre
	for l in w.lamps.slice(10): l.off = INF; w._shine(l)      # les lampes libres s'ouvrent : c'est « finds » qui le prouve
	var g := _spread(w, _dark_cells(w), [w.cell(w.saves[1])])
	var places: Array = w.saves.slice(1) + [w.exit.get_center() - Vector2(70, 0)]
	for z in w.zones: if z.piece: places.append(z.entry)
	var kept: Array = w.traces.filter(func(t: World.Trace) -> bool: return not t.high and not g[w.cell(t.at)])
	check(kept.size() == 1 and kept[0].id == "chat" and w.shut(kept[0].at), "lock_4 garde sa trace, on n'y entre pas")
	w.stop(w.programs.filter(func(q: World.Program) -> bool: return q.name == "lock_4")[0], true); g = _spread(w, _dark_cells(w), [w.cell(w.saves[1])])
	check(w.traces.all(func(t: World.Trace) -> bool: return t.high or g[w.cell(t.at)]) and w.links.all(func(p: Vector2) -> bool: return g[w.cell(p)]), "traces et dossiers se trouvent a pied : %s" % [w.links.filter(func(p: Vector2) -> bool: return not g[w.cell(p)])])
	check(places.all(func(p: Vector2) -> bool: return g[w.cell(p)]), "tout le terrain ouvert communique : %d places" % places.size())
	check(w.nodes.all(func(p: Vector2) -> bool: return w.zone_at(p) == 0), "l'oeil ne patrouille que dans le terrain ouvert")
	# une fenetre d'un noeud ne se deplace pas du dehors, et ne sort pas de son noeud
	w._arrive(w.saves[1])
	var far := _win_of(w, 2, 0)
	check(not w.reachable(w.wins.find(far)) and not w.legal(w.wins.find(far), w.zones[2].box.position.x - 40, far.y), "les fenetres d'un noeud y restent")
	main.queue_free()

func eye() -> void:
	var main := await _forest()
	var w: World = main.world
	w.open_up()
	w.awake = true; w.dazed = 1e6
	for q in w.patrols: q.away = 1e6
	# deux facons de la deplacer
	w._arrive(w.saves[1]); main.realm.follow(0, Vector2.ZERO, true)
	for i in 40: main._process(DT)
	var aim := w.saves[1] + Vector2(60, 40)
	var seen := _spot(main, aim); _mouse(main, seen); _button(main, seen, true); _button(main, seen, false)
	check(w.target.distance_to(aim) < 3, "un clic au sol l'appelle")
	for i in 90: main._process(DT)
	check(w.at.distance_to(aim) < 16 and w.clicks > 0, "elle vient")
	# pendant qu'elle marche, tout ce qui est dessine suit la camera de la meme image : sinon l'ecran saccade
	var late := 0; var woods: SubViewport = main.get_node("Forest")
	w.steer = Vector2.LEFT
	for i in 40:
		main._process(DT); late += int(woods.cam != main.realm.cam or (main._woods.get_shader_parameter("slip") as Vector2) != woods.slip)
	w.steer = Vector2.ZERO; check(late == 0, "le sol et ce qui est pose dessus bougent ensemble : %d images decalees" % late); w._arrive(aim); w.wait = 0
	var x := w.at.x
	for down in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = KEY_LEFT; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events()
		for i in 20: main._process(DT)
	check(w.at.x < x - 40 and w.keys > 0, "les fleches la dirigent aussi")
	var pane := w.wins[w.zone_of.find(0)]; var under := Vector2(pane.x + pane.w / 2, pane.y + pane.h / 2)
	w._arrive(under + Vector2(0, 260)); main.realm.follow(0, Vector2.ZERO, true)
	for i in 40: main._process(DT)
	seen = _spot(main, under); _mouse(main, seen); _button(main, seen, true); _button(main, seen, false)
	for i in 150: main._process(DT)
	check(Logic.under(pane, w.at.x, w.at.y) and w.target == Vector2.INF, "un clic sur une fenetre l'appelle dessous")
	# l'oeil
	var near := w._free(w.saves[5] + Vector2(-260, 60))                 # un abri a deux pas
	w._arrive(near); w.dazed = 0; w.awake = true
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
	w._arrive(near); w.wait = 0; w.eye = _overlook(w, w.at); w.gaze = (w.at - w.eye).angle(); w.doubt = .97
	for i in 12: main._process(DT)
	var f: Fight = main.fight
	check(f != null and f.hunting and f.at.distance_to(near) < 60 and w.fights == 1, "il est sur : le combat commence sur place")
	for i in 60: main._process(DT)
	check(main.realm.alert == 1 and not f.foes.is_empty(), "l'oeil est rouge, les Sentinelles arrivent")
	var slip := InputEventKey.new(); slip.keycode = KEY_R; slip.pressed = true; f.ink = 41; main._unhandled_key_input(slip)
	check(f.ink == 41 and f.restarts == 0, "R ne recommence pas un combat : la touche est a cote de E")
	var strays := 0
	for p: Vector2 in [Vector2(2100, 4240), Vector2(4300, 4600), Vector2(120, 1100), Vector2(5800, 3400), Vector2(3000, 120)]:      # meme colle au bord de la carte, ou de la Chute
		var h := Fight.new(); w.at = p; h.hunt(w, Fight.HUNTS[0])
		var view := Rect2((p - Vector2(800, 468)).clamp(Vector2.ZERO, w.size - World.SCREEN) + Vector2(0, 36), Vector2(1600, 864))
		for i in 60:
			var q := h._landing(Fight.FOE)
			if w.zone_at(q) != 0 or w.shut(q) or not view.grow(-20).has_point(q) or h._blocked(q, Fight.FOE): strays += 1
		h.pause = 99
		for i in 300: h.lamp_off = 0; h.blind = 0; h._move_lamp(DT); if h._lamp_in == 1 and not view.has_point(h.lamp): strays += 1
	# au bord de la Chute : rien n'arrive dans le vide ni de l'autre cote, et aucune ruee n'y tombe
	var lost := 0; var fell := 0; var void_at := func(p: Vector2) -> bool: return w.holes.any(func(l: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, l)) and w.stone(p, 0)
	for p: Vector2 in [w.saves[2], Vector2(4300, 4600)]:
		var ground := AStarGrid2D.new(); var box := Rect2i(Vector2i((p - Vector2(800, 440)) / 20), Vector2i(80, 44)); ground.region = box; ground.update()
		var h := Fight.new(); w.at = p; h.hunt(w, Fight.HUNTS[0])
		for gy in range(box.position.y, box.end.y): for gx in range(box.position.x, box.end.x): ground.set_point_solid(Vector2i(gx, gy), h._blocked(Vector2(gx, gy) * 20, Fight.FOE * .8))
		for i in 60:
			var q := h._landing(Fight.FOE); var c := Vector2i(q / 20)
			if void_at.call(q) or not [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE].any(func(o: Vector2i) -> bool: return box.has_point(c + o) and not ground.get_id_path(Vector2i(p / 20), c + o).is_empty()): lost += 1
		for i in 24:
			h.at = p; h.pause = 0; h.safe_for = 9; h.rush_rest = 0; h.ink = 100; h.aim_at = p + Vector2.from_angle(i * TAU / 24) * 400; h.steer = Vector2.from_angle(i * TAU / 24); h.rush()
			for j in 40: h.frame(DT)
			if void_at.call(h.at): fell += 1
	w.at = f.at
	check(lost == 0 and fell == 0, "au bord de la Chute, personne n'arrive hors d'atteinte ni ne tombe")
	check(strays == 0, "Sentinelles et oeil arrivent toujours a l'ecran, jamais derriere une cloture")
	w.at = w.saves[1]; var beside := Fight.new(); beside.hunt(w, Fight.HUNTS[0]); w.at = f.at
	check(beside._blocked(Vector2(2000, 4240), Fight.BODY) and not f._blocked(f.at, Fight.BODY), "l'entree des noeuds est fermee")
	var nook := w._free(Vector2(700, 2900))
	f.at = nook; f.foes.clear(); f.to_come = 3; f.pause = 99; f.lamp = Vector2(3000, 1600); f.lost = 0
	for i in 300: f.lamp = Vector2(3000, 1600); f.pause = 99; main._process(DT)
	check(main.fight == f and f.lost == 0, "se cacher ne finit pas un combat avant que la premiere Sentinelle n'arrive")
	var far_off := Fight.Foe.new(); far_off.state = Fight.STALK; f.foes.append(far_off)
	for i in 300:
		far_off.at = Vector2(3000, 1600); f.lamp = Vector2(3000, 1600); f.pause = 99; main._process(DT)
		if main.fight == null: break
	check(main.fight == null and w.hides == 1 and w.at.distance_to(nook) < 60, "hors de vue assez longtemps, elle leur echappe")
	check(w.dazed > 3 and main.hud._banner == Texts.HID[0], "l'oeil reste ferme un moment")
	# une lecon par combat, jusqu'a ce qu'elle soit apprise
	var lesson := func() -> StringName: main._hunt(Fight.HUNTS[0]); return main.fight.lesson
	main._kept.erase("moves"); var told := [lesson.call(), lesson.call(), lesson.call()]
	check(str(told) == str([&"cut", &"cut", &"backstab"]), "un geste pas reussi revient une fois, puis cede la place : %s" % [told])
	main.fight._land(&"cut", 7); var kept: StringName = main.fight.lesson; main.fight._land(&"backstab", 8)
	check(kept == &"backstab" and main.fight.lesson == &"" and main._kept.moves.backstab == -1, "reussi, il ne revient plus")
	# il change de fenetre
	f = main.fight; f.slash(); main._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); var still := f.time
	for i in 30: main._process(DT)
	check(f.time == still and not f.hold, "le joueur est parti dans une autre fenetre : le combat l'attend"); main._notification(NOTIFICATION_APPLICATION_FOCUS_IN); main._process(DT)
	check(f.time > still, "et reprend avec lui")
	main._hunt(Fight.HUNTS[0]); f = main.fight; f.foes.clear(); f.to_come = 0; f.wave = f.waves.size() - 1; f.pause = 0
	for i in 200:
		main._process(DT)
		if main.fight == null: break
	check(main.fight == null and main.hud._banner == Texts.BEATEN[0], "toutes detruites : l'exploration reprend")
	var tree: World.Program = w.programs.filter(func(q: World.Program) -> bool: return not q.dead)[0]; var spot := Vector2(tree.at.x, tree.at.y)
	w.press(spot); var early := w.grip; w.release(); w._fresh = 0; w.press(spot)
	check(early == null and w.grip == tree, "un clic encore tenu a la fin d'un combat n'arrete pas un programme"); w.release()
	w.save = 1; main._hunt(Fight.HUNTS[0]); f = main.fight
	for i in 60: main._process(DT)
	f.ink = 0; f.safe_for = 0; f.dead = .01
	for i in 30: main._process(DT)
	check(main.fight == null and w.falls == 1 and w.at.distance_to(w.saves[1]) < 40, "tombee : elle revient au dernier point d'arret")
	main.queue_free()

func gate() -> void:
	var main := await _forest()
	var w: World = main.world
	w.open_up()
	w.awake = true
	for q in w.patrols: q.away = 1e6
	w.pieces.clear(); w.dazed = 1e6; w._arrive(w.exit.get_center())
	for i in 60: main._process(DT)
	check(main.fight == null and main.hud._banner == Texts.SEALED[0], "sans l'adresse, la sortie reste fermee")
	w.pieces = {host = true, tail = true}
	_until(main, 3, func() -> bool: return main.world is Socket)
	var pit := main.world as Socket; var f: Fight = main.fight
	check(pit != null and f != null and f.sealed and w.duels == 1, "avec elle, la porte mene au colisee")
	_until(main, 7, func() -> bool: return f.trap <= 0)
	check(f.time < .05 and f.lamp_off <= 0 and f.foes.size() == 1 and f.boss() != null and [f.lamp, f.boss().at, f.at].all(func(p: Vector2) -> bool: return Rect2(0, 36, 1600, 864).has_point(p)), "tout est a l'ecran avant que le combat commence")
	_pump(main, .1); check(main.scene.get_shader_parameter("keep_at") == 0, "le shader sait lequel est le mini-boss")
	main.show_map(); check(main.hud.open == &"" and main.hud._banner == Texts.NO_MAP_HERE[0], "pas de carte dans le colisee")
	_gatekeeper()
	# partie par un menu : la foret la rend, devant la porte
	main.start_world(); _pump(main, .2); check(main.fight == null and main.world == w and not w.busy and w.at.distance_to(w.exit.get_center()) < 300, "quitter l'arene par un menu : elle est devant la porte, libre")
	w._arrive(w.exit.get_center()); _until(main, 3, func() -> bool: return main.world is Socket); pit = main.world; f = main.fight; _until(main, 7, func() -> bool: return f.trap <= 0)
	# tombee : dehors, devant la porte, sans y retomber
	f.ink = 0; f.safe_for = 0; f.dead = .01; _until(main, 3, func() -> bool: return main.world == w); _pump(main, 2)
	check(main.world == w and main.fight == null and w.falls == 1 and w.at.distance_to(w.exit.get_center()) < 300 and w.pieces.size() == 2 and main.hud._banner == Texts.THROWN[0], "tombee : elle se retrouve devant la porte")
	check(main.hud._under == Texts.THROWN_SHY, "il ne s'est jamais fige : on lui redit la regle, pas d'aller chercher des process")
	w._arrive(w.exit.get_center()); _until(main, 3, func() -> bool: return main.world is Socket); pit = main.world; f = main.fight
	check(f != null and f.trap_long == Fight.TRAP_AGAIN and w.duels == 3 and pit.fallen.is_empty() and pit.blocks.size() == 2, "elle y retourne : une entree plus courte, et des blocs neufs")
	_until(main, 4, func() -> bool: return f.boss() != null and f.boss().there()); f._hurt(f.boss(), 9999, Vector2.RIGHT, 0)
	_until(main, 5, func() -> bool: return main.fight == null)
	check(main.fight == null and main.world == pit and not pit.modal and main.realm.keeper.shown(), "gagne : elle est libre dans l'arene, la carcasse reste")
	check(main.scene.get_shader_parameter("keep_at") == -1, "et le shader l'oublie : une patrouille ne perd plus son dessin")
	# partie avant de sortir, ou le jeu quitté : il reste vaincu
	check(JSON.parse_string(JSON.stringify(main._kept.threads)).get("beaten", false), "la victoire est enregistree tout de suite")
	main.start_world(); _pump(main, .2); w._arrive(w.exit.get_center()); _until(main, 3, func() -> bool: return main.world is Socket); pit = main.world; _pump(main, 1)
	check(main.fight == null and main.world == pit and main.realm.way_out > .5 and main.realm.keeper.shown(), "elle revient : pas de second combat, la sortie est ouverte")
	_pump(main, 2); pit.call_to(pit.exit.get_center()); _until(main, 9, func() -> bool: return pit.modal)
	check(pit.modal and w.time > 5, "elle sort par la porte d'en face, dialogue de fin")
	var space := InputEventKey.new(); space.keycode = KEY_SPACE; space.physical_keycode = KEY_SPACE; space.pressed = true; root.push_input(space); _pump(main, .3)
	check(main.world == pit and pit.modal, "ESPACE, martelee pendant le combat, n'efface pas tout")
	_button(main, main.hud.BUTTON.get_center(), true); _button(main, main.hud.BUTTON.get_center(), false); _until(main, 3, func() -> bool: return main.world == w)
	check(not w.modal and w.pieces.is_empty() and w.at == w.saves[0] and w.zones[2].energy == w.zones[2].energy_max and not w.beaten, "« Again » recommence tout")
	# carte, sauvegarde
	_click(main.facade.world_key.get_global_rect().get_center())
	var t := w.time
	for i in 30: main._process(DT)
	check(main.hud.open == &"map" and w.time == t, "WORLD ouvre la carte de la foret, le temps s'arrete")
	main.hud.close(); w.pieces = {tail = true}; w.save = 2; w.found = {todo = true, session = true}; w.stop(w.programs[1]); w.visited[70] = 1
	var other := World.new(); other.recall(JSON.parse_string(JSON.stringify(w.memo())))
	check(other.pieces.has("tail") and other.at == w.saves[2], "la partie est retrouvee")
	check(other.found.size() == 2 and other.programs[1].dead and other.props.size() == w.props.size() and other.traces.size() == 5 and other.patrols.all(func(q: World.Patrol) -> bool: return q.carry == "") and other.visited == w.visited, "avec ses traces, ses programmes arretes et son brouillard")
	var narrow := PackedByteArray(); narrow.resize(21 * 22); narrow[21 * 5 + 7] = 1      # la carte de l'ouest seul : 6200 x 6600
	other.recall({fog = Marshalls.raw_to_base64(narrow)})
	check(other.visited[other.plots.x * 5 + 7] == 1 and other.visited.count(1) <= 10, "une carte d'avant l'est garde ce qu'on y a explore")
	main.start_desk(); main.start_world()
	check(main.world == w and w.pieces.has("tail") and w.save == 2, "on retrouve la foret ou on l'a laissee")
	main._kept = {"3": 2, "seen": {"9": "l"}}; main._save_records()
	check(main._kept.has("3") and main._kept.has("seen") and main._kept.threads.save == 2, "les anciens records restent dans la sauvegarde")
	main.queue_free()

## Laisse passer le temps jusqu'a ce que ce soit vrai.
func _until(main: Control, seconds: float, done: Callable) -> bool:
	for i in int(seconds / DT):
		if done.call(): return true
		main._process(DT)
	return done.call()

## Les regles du mini-boss, hors de l'ecran.
func _gatekeeper() -> void:
	var w := Socket.new(World.new()); w._arrive(Socket.START)
	var f := Fight.new(); f.duel(w); f.trap = .01; f.frame(DT)
	var o := f.boss()
	check(o.at == Socket.CENTER and f.foes.size() == 1 and Fight.pins_out(0) == 0 and Fight.pins_out(Fight.TORN) == 8 and Fight.waking(o) > .9, "il dormait dans le processeur, et s'en arrache")
	f.won = true; f.restart_wave(); check(f.outcome == &"", "RESET ne change pas une victoire en defaite"); f.won = false
	o.at = Socket.CENTER; o.clock = 9; f.pause = 99; f.lamp_off = 1e6
	# place : ou elle est ; rush : vers ou elle file, au dernier moment ; block : bouclier leve ce temps avant le coup
	var face := func(state: int, place: Vector2, rush := Vector2.ZERO, block := -1.0) -> float:
		o.at = Socket.CENTER; o.dir = Vector2.LEFT; o.open = false; o.beat = 0; o.chain = 0; o.poise = 0; o.last = Fight.SWELL if state == Fight.SWELL else Fight.STAB; o.state = state; o.warn = .23; o.clock = .23; o.v = Vector2.ZERO
		f.safe_for = 0; f.rush_rest = 0; f.rushing = 0; f.shield = Fight.SHIELD_HP; f.broken = 0; f.ink = f.full; f.at = o.at + place; f.v = Vector2.ZERO; f.steer = Vector2.ZERO; f.guard = false; f.aim_at = o.at
		var filed := false
		for i in 90:
			if rush and not filed and o.clock < .1 and o.state == state: filed = true; f.aim_at = f.at + rush * 500; f.rush()
			if block >= 0 and o.clock <= block and o.state == state: f.guard = true
			f.frame(DT)
			if o.state in [Fight.REST, Fight.STUNNED, Fight.STALK]: break
		return f.full - f.ink
	var half := Fight.FOE_BOX * Fight.MAX_SIZE
	check(face.call(Fight.SWELL, Vector2(-half.x - 25, 0)) == 0 and not o.frozen(), "s'eloigner : rien ne la touche, mais le mini-boss ne se fige pas")
	check(face.call(Fight.SWELL, Vector2(30 - half.x, 0)) > Fight.MAX_HIT - 2 and not o.frozen(), "dans le cadre, elle est touchee")
	check(face.call(Fight.SWELL, Vector2(60 - half.x, 0), Vector2.LEFT) == 0 and o.frozen() and f.lamp_off > 0, "une ruee au dernier moment : il se fige, et l'oeil se ferme")
	var hp := o.hp; f._hurt(o, 1, Vector2.RIGHT, 0); check(hp - o.hp == Fight.BOSS_FROZEN, "fige, il prend triple")
	check(face.call(Fight.POINT, Vector2(-180, 0)) >= Fight.STAB_HIT * 3 and not o.frozen(), "rafale : rester devant coute cher")
	check(face.call(Fight.POINT, Vector2(-180, 0), Vector2.UP) == 0 and o.frozen(), "une ruee de cote l'evite, et il se fige")
	check(face.call(Fight.POINT, Vector2(-180, 0), Vector2.ZERO, .1) == 0 and o.frozen() and o.state == Fight.STUNNED, "le premier coup se pare")
	check(face.call(Fight.POINT, Vector2(-180, 0), Vector2.ZERO, .23) == 0 and not o.frozen() and f.shield < Fight.SHIELD_HP - Fight.STAB_SHIELD * 2, "bouclier leve trop tot : il encaisse, sans le figer")
	o.beat = 0; var same := true; var edge := Fight.STAB_HALF + Fight.BODY * .4
	for y: float in [0.0, edge - 3, edge + 3]: same = same and (face.call(Fight.POINT, Vector2(-180, y)) > 0) == (y < edge)
	check(same and Fight.STAB_LOCK * Fight.SPEED > edge, "son couloir est celui qu'on voit, et on en sort en courant")
	check(face.call(Fight.SWELL, Vector2(60 - half.x, 0), Vector2.RIGHT) == 0 and o.frozen(), "filer vers lui ne la punit pas : le coup traverse ne touche plus")
	# les conseils : au contact, on ne lui reproche pas de s'éloigner
	var tips := []; f.cue.connect(func(t: String, _u: String, _s: float) -> void: tips.append(t))
	for far: float in [120, 420]: f.at = o.at + Vector2(far, 0); f.shy = Fight.SHY; o.state = Fight.STALK; o.clock = 0; o.last = Fight.AWAY; o.patience = 3; f._command(o, DT)
	check(tips == [Texts.BOSS_NEAR[0], Texts.BOSS_SHY[0]], "les conseils suivent ce qu'elle fait : %s" % [tips])
	f.roar = 0; face.call(Fight.SWELL, Vector2(30 - half.x, 0)); var before := f.roar == 1; f._freeze(o, Fight.STUNNED, .1)
	check(before and f.roar == -1, "la foule exulte quand elle est touchee, et gronde quand il se fige")
	# le coup chargé, contre lui : une annonce se coupe tant qu'elle est turquoise, une fois
	var cleave := func(clock: float) -> bool:
		o.at = Socket.CENTER; o.state = Fight.SWELL; o.warn = Fight.MAX_WARN; o.clock = clock; o.open = false; f.at = o.at + Vector2(-260, 0); f.v = Vector2.ZERO; f.rush_rest = 0; f.rushing = 0; f.safe_for = 9; f.aim_at = o.at; f.heavy = 0; f.slash(); f.wind = 9; f.release()
		for i in 3: f.frame(DT)
		return o.state != Fight.SWELL
	o.poise = 0; check(not cleave.call(.15) and cleave.call(.8), "un coup charge coupe son annonce, tant qu'elle n'est pas jaune")
	check(not cleave.call(.8) and o.poise > 0, "mais pas deux fois de suite")
	o.open = false; o.state = Fight.STALK; o.clock = 9; o.poise = 0
	# marteler ESPACE : elle passe, il ne se fige pas
	o.dared = -1; f._spammed = true; f._since_rush = 0; f._dare(o, true); before = not o.open; f._spammed = false; f._dare(o, true)
	check(before and o.open, "marteler ESPACE ne compte pas comme une audace"); o.open = false
	# les blocs
	var b := f.blocks[0]; var bad := 0
	for i in 3000:
		var l := Vector2(randf_range(200, 1400), 92) if i % 2 else Vector2(randf_range(200, 1400), randf_range(180, 760)); var p := Vector2(randf_range(180, 1420), randf_range(180, 760))
		if b.reach(l) < 5 or absf(b.reach(p)) < 2: continue
		var cut := b.has(p)
		for j in 3: cut = cut or Geometry2D.segment_intersects_segment(l, p, b.shape[j], b.shape[(j + 1) % 3]) != null
		var out := Fight.shadow_of(l, b.shape, 1e6).slice(0, 6); var worst := -INF
		for q in out: worst = maxf(worst, q.x * p.x + q.y * p.y + q.z)
		if (worst < 0) != cut and not (b.has(p) and worst < 2) and absf(worst) > 1: bad += 1
	check(bad == 0, "l'ombre d'un bloc est exacte : %d ecarts sur 3000" % bad)
	for turn in 2:
		o.at = b.at + Vector2(290, 0); o.dir = Vector2.LEFT; o.open = false; o.snap = false; o.state = Fight.CHARGE; o.left = 400; f.at = Vector2(1200, 700); f.guard = false
		for i in 40: f.frame(DT); if o.state == Fight.REST: break
		if turn == 0: check(o.frozen() and b.hp == 1 and f.blocks.size() == 2, "sa charge fend un bloc, et il se fige")
	check(o.frozen() and f.blocks.size() == 1 and w.blocks.size() == 1 and w.fallen.has(b), "la suivante le brise")
	f.shy = Fight.SHY; var calm := f.bored(); f.shy = Fight.SHY * 2; check(calm == 0 and f.bored() == 1, "courir en rond finit par enerver le projecteur"); f.shy = 0
	# il ne se repete pas
	var last := -1; var again := 0; var seen := {}
	o.state = Fight.STALK; o.clock = 0
	for i in 60 * 60:
		f.ink = f.full; f.dead = 0; f.steer = Vector2.from_angle(i * .01); f.frame(DT)
		if o.state in [Fight.SWELL, Fight.AWAY, Fight.POINT, Fight.AIM] and o.clock >= o.warn - DT * 1.5 and o.chain == 0: if o.last == last: again += 1
		if o.state in [Fight.REST, Fight.STUNNED]: last = o.last
		if o.state == Fight.STALK: last = o.last
		seen[o.last] = true
		if i % 600 == 0: o.chain = 0
	check(again == 0 and seen.size() >= 3, "jamais deux fois de suite la meme attaque")
	o.state = Fight.STALK; o.clock = 9; o.poise = 0; o.hp = Fight.BOSS_HP * 2 / 3 + 1; f.to_come = 0; f._hurt(o, 1, Vector2.RIGHT, 0)
	check(o.stage == 1 and o.frozen() and f.to_come == Fight.BOSS_CALL, "un cadenas saute : il se fige et appelle une Sentinelle")
	# son dessin : les pieds suivent, deux voisins ne quittent jamais le sol ensemble, puis il reste une carcasse
	var k := Keeper.new(); var good := true; o.state = Fight.STALK; o.grown = Fight.BOSS
	for i in 120:
		o.v = Vector2(150, 60); o.at += o.v * DT; k.advance(o, f.at, DT)
		for j in 8: good = good and k.foot[j].distance_to(o.at) < 330 and (k._k[j] >= 1 or k._k[k._twin(j)] >= 1 or k.foot[j].distance_to(o.at + k._rest(j)) > 60)
	check(good, "ses huit pattes marchent")
	k.advance(null, f.at, DT); check(k.shown() and k.wreck > 2, "detruit, il reste par terre")
	o.hp = 1; f._hurt(o, 1, Vector2.RIGHT, 0); check(f.foes.is_empty() and f.to_come == 0, "lui detruit, il ne reste personne")

func _pump(main: Control, seconds: float) -> void:
	for i in int(seconds / DT): main._process(DT)

## Les cases sombres qu'on atteint depuis `from` sans sortir de `box`.
func _near(w: World, from: int, box: Rect2i) -> Dictionary:
	var o := {from: true}; var q := [from]
	while q:
		var c: int = q.pop_back()
		for d in [1, -1, w.nx, -w.nx]:
			var n: int = c + d
			if not (o.has(n) or w._stone[n] or w._lit[n]) and box.has_point(Vector2i(n % w.nx, n / w.nx)): o[n] = true; q.append(n)
	return o

## Ce qu'on trouve dans la foret, et ce qui y patrouille.
func finds() -> void:
	var main := await _forest()
	var w: World = main.world
	w.begin(); w.open_up(); w.awake = true; w.dazed = 1e6; w._arrive(w.saves[1])
	for q in w.patrols: q.away = 1e6
	var stuck := range(w.wins.size()).filter(func(i: int) -> bool: var b := w.wins[i]; return w.zone_of[i] == 0 and not (w.legal(i, b.x, b.y) and [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN].any(func(d: Vector2) -> bool: return range(10, 60, 5).all(func(k: int) -> bool: return w.legal(i, b.x + d.x * k, b.y + d.y * k)))))
	check(stuck.is_empty(), "toutes les fenetres de la foret se deplacent %s" % [stuck])
	check(w.traces.size() == 6 and w.trace_count() == 7, "sept traces, dont une que porte une Sentinelle, une a la cime et une sur la corniche")
	check(w.programs.all(func(q: World.Program) -> bool: return Texts.PROGRAMS.has(q.name)) and w.patrols.all(func(q: World.Patrol) -> bool: return not w.hushed(q.at)), "programmes et patrouilles ont leur place")
	# une fenetre deplacee a la souris eteint un bout de clairiere
	var gates := [[10, Vector2(2100, 3250), Vector2(1410, 2950), "photo", Vector2(1865, 3030)], [11, Vector2(3700, 5250), Vector2(3180, 6230)], [12, Vector2(5130, 1060), Vector2(5560, 520), "whoever", Vector2(5025, 805)],
		[13, Vector2(7330, 4560), Vector2(8100, 4040), "night", Vector2(7375, 4075)], [14, Vector2(8700, 4600), Vector2(9700, 5110)], [15, Vector2(6420, 2560), Vector2(7160, 2790), "birthday", Vector2(6535, 2685)]]
	check(gates.size() == w.lamps.size() - 10, "chaque lampe libre garde un passage")
	for g: Array in gates:
		var l := w.lamps[g[0]]; var a := w.cell(g[1]); var z := w.cell(g[2])
		var box := Rect2i(Vector2i(l.at / 10), Vector2i.ONE).merge(Rect2i(Vector2i(g[1] / 10), Vector2i.ONE)).merge(Rect2i(Vector2i(g[2] / 10), Vector2i.ONE)).grow(25)
		check(not _near(w, a, box).has(z), "lampe %d allumee, on n'en fait pas le tour" % g[0])
		if g.size() > 3:
			var k: int = range(w.wins.size()).filter(func(i: int) -> bool: return str(w.wins[i].kind) == g[3])[0]; var p := w.wins[k]; var home := Vector2(p.x, p.y)
			for s in _glide_way(w, k, g[4]): p.x = s.x; p.y = s.y
			w._shine(l); check(Vector2(p.x, p.y).distance_to(g[4]) < 8 and _near(w, a, box).has(z), "lampe %d : sa fenetre y va et ouvre le passage" % g[0])
			p.x = home.x; p.y = home.y; w._shine(l)
		else:
			check(w.fuses.filter(func(f: World.Fuse) -> bool: return f.lamp == l and _near(w, a if f.at.distance_to(g[1]) < f.at.distance_to(g[2]) else z, box).has(w.cell(f.at))).size() == 2, "lampe %d : un fusible de chaque cote" % g[0])
	var fuse := w.fuses[0]; var lit := Vector2(1930, 3220); check(w.in_light(lit) and w.burnt(lit), "la lampe de la cachette brule")
	var b := w.wins[1]; var to := Vector2(1865, 3030); w._arrive(Vector2(2100, 3250)); w.wait = 0; main.realm.follow(0, Vector2.ZERO, true); _pump(main, .7); _take(main, 1)
	for p in _glide_way(w, 1, to): _mouse(main, _pane(main, 1, p + Vector2(100, 14))); main._process(DT / 4)
	for j in 8: _mouse(main, _pane(main, 1, to + Vector2(100, 14))); main._process(DT / 4)
	_button(main, _pane(main, 1, to + Vector2(100, 14)), false)
	check(Vector2(b.x, b.y).distance_to(to) < 24 and w.dark(lit), "une fenetre la couvre, a la souris")
	w._relight(Rect2(b.x, b.y, b.w, b.h), Rect2(2390, 3030, b.w, b.h)); b.x = 2390; b.y = 3030; w._relight(Rect2(to, Vector2(b.w, b.h)), Rect2(b.x, b.y, b.w, b.h))
	# une trace
	w._arrive(Vector2(1290, 2900)); _walk(main, Vector2(1290, 2990), 4); _pump(main, .1)
	check(w.found.has("todo") and main.hud.open == &"read", "une trace s'ouvre quand elle y arrive")
	var t := w.time; var goal := w.target
	_pump(main, .7); check(w.time == t, "le temps s'arrete pendant qu'on lit")
	_button(main, Vector2(800, 450), true); _button(main, Vector2(800, 450), false)
	check(main.hud.open == &"" and w.target == goal, "un clic referme la page, sans l'appeler")
	# le fusible
	w._arrive(fuse.at + Vector2(-70, 0)); _pump(main, .7); _walk(main, fuse.at, 2)
	check(fuse.lamp.off > 5 and fuse.lamp.cells.is_empty() and not w.in_light(lit), "le fusible eteint sa lampe")
	w._arrive(Vector2(2100, 3500)); _pump(main, 9)
	check(fuse.lamp.off == 0 and not fuse.lamp.cells.is_empty() and w.life == 1, "la lampe se rallume")
	# les dossiers relies
	w._arrive(w.links[0] + Vector2(60, 0)); _pump(main, .7); _walk(main, w.links[0], 2); _pump(main, .4)
	check(w.at.distance_to(w.links[1]) < 40 and w.ground(w.links[0]) == -World.STEP and w.ground(w.at) == World.STEP, "un dossier mene a l'autre, du plus bas au plus haut")
	_walk(main, Vector2(5560, 520), 5); main.hud.close(); check(w.found.has("card"), "et la trace d'a cote se prend")
	# relire, depuis la barre du haut
	var tab := func(id: String) -> Vector2: return Vector2(main.hud.PAGES + Texts.TRACES.keys().find(id) * 20 + 6, 18)
	_button(main, tab.call("mode1"), true); _button(main, tab.call("mode1"), false); check(main.hud.open == &"", "une page pas encore trouvee ne s'ouvre pas")
	_button(main, tab.call("todo"), true); _button(main, tab.call("todo"), false); check(main.hud.open == &"read" and main.hud.page == "todo", "un clic dans la barre du haut rouvre une page")
	main.hud.key(KEY_RIGHT); check(main.hud.page == "card", "la fleche passe a la page suivante"); main.hud.key(KEY_RIGHT); check(main.hud.page == "todo", "et revient a la premiere")
	main.hud.close()
	w._arrive(Vector2(3130, 6230)); _walk(main, Vector2(3180, 6230), 3); main.hud.close(); check(w.found.has("mode1") and w.found.size() == 3, "trois traces posees")
	# un programme
	var tree: World.Program = w.programs.filter(func(q: World.Program) -> bool: return q.name == "idle_0")[0]
	w._arrive(w.saves[1]); main.realm.follow(0, Vector2.ZERO, true); _pump(main, .7); var on := _spot(main, tree.at)
	_mouse(main, on); _button(main, on, true); _pump(main, .15); _button(main, on, false); _pump(main, 1)
	check(not tree.dead, "un simple clic ne l'arrete pas")
	w._arrive(w.saves[1]); main.realm.follow(0, Vector2.ZERO, true); _pump(main, .7); on = _spot(main, tree.at); w.dazed = 0; w.eye = w.nodes[3]; w._from = 3; w._to = 2
	_mouse(main, on); _button(main, on, true); _pump(main, .6); check(not tree.dead and w.grip == tree, "il faut tenir"); _pump(main, .5); _button(main, on, false)
	check(tree.dead and not w._orders.is_empty(), "tenu, il s'arrete, et l'oeil l'a entendu"); w.dazed = 1e6
	# une patrouille
	var q: World.Patrol = w.patrols[1]
	w._send_back(q); q.asleep = 0; w._arrive(w._free(w.saves[2] + Vector2(-240, 60))); w.wait = 0; q.asleep = 0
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
	check(main.fight == null and q.away > 0 and w.traces[-1].id == "session" and main.hud._under == Texts.DROPPED, "battue, elle laisse tomber sa trace")
	_walk(main, w.traces[-1].at, 5); main.hud.close()
	check(w.found.size() == 4, "les quatre traces")
	q.away = .01; w._walk(q, DT); check(q.away == 0 and q.at.distance_to(w.at) > 400, "une autre prend sa place, loin d'elle")
	w.pieces = {host = true, tail = true}; w._arrive(w.saves[1]); w.eye = Vector2(3300, 1900); _pump(main, .2)
	check(w.posted and not w.eye_open() and w.eye == w.post, "l'adresse complete : ROGUE va attendre a la sortie")
	w.begin(); w.open_up(); check(not tree.dead and tree.win in w.props and w.traces.size() == 6 and w.ropes[3].up and not w.posted, "tout se remet en place")
	main.queue_free()

## La cime : cordes, feuillages, cables, et ce qui arrive quand l'oeil la voit.
func high() -> void:
	var main := await _forest()
	var w: World = main.world
	w.begin(); w.open_up(); w.awake = true; w.dazed = 1e6; w._arrive(w.saves[4]); w.wait = 0
	for q in w.patrols: q.away = 1e6
	var g := _spread(w, _dark_cells(w), [w.cell(w.saves[1])]); var top := PackedByteArray(); top.resize(w.nx * w.ny)
	for c in top.size(): top[c] = 0 if w._air[c] else 1
	var o := _spread(w, top, [w.cell(w.ropes[0].at)])
	check(w.ropes.all(func(r: World.Rope) -> bool: return g[w.cell(r.at)] and (r.to != Vector2.INF or o[w.cell(r.at)]) and w.zone_at(r.at) == 0), "chaque corde a le pied dans l'ombre, au sol commun, et le haut a la cime")
	check(w.decks.all(func(q: Vector4) -> bool: return o[w.cell(Vector2(q.x, q.y - (q.z + q.w) / 2 if q.w else q.y))]) and w.traces.all(func(t: World.Trace) -> bool: return not t.high or t.low or o[w.cell(t.at)]), "toute la cime communique")
	var under := w.ropes.all(func(r: World.Rope) -> bool: return w.wins.all(func(b: Logic.Win) -> bool: return not Rect2(b.x, b.y, b.w, b.h).has_point(r.at)))
	check(under, "aucune fenetre ne cache le pied d'une corde")
	# monter, marcher, redescendre
	var r := w.ropes[0]; _walk(main, r.at, 30); _pump(main, 1)
	check(w.aloft and w.at.distance_to(r.at) < 30, "appelee au pied d'une corde, elle monte")
	check(main.realm.pointed(main.realm.forest.seen(Vector2(4300, 900), World.CANOPY)).distance_to(Vector2(4300, 900)) < 1, "un clic en haut vise la cime")
	var cable: Vector2 = w.spans[0][0].lerp(w.spans[0][1], .5)
	_walk(main, cable, 20); check(w.aloft and w.at.distance_to(cable) < 30, "elle marche sur un cable")
	check(w.burnt(w.at) == false and w.program_at(w.at) == null and w.pick(w.at) == -1, "d'en haut, rien du sol ne se touche ni ne brule")
	w.eye = cable + Vector2(-260, 0); check(w._sees(w.eye, 0, World.EYE_REACH, PI, 60, w.at), "sur un cable, l'oeil la voit")
	check(not w._sees(Vector2(4300, 700), PI / 2, World.EYE_REACH, PI, 60, Vector2(4300, 950)), "dans un feuillage, non")
	_walk(main, Vector2(4600, 1850), 40); check(w.aloft and w.at.distance_to(Vector2(4600, 1850)) < 60, "passer devant une corde ne la fait pas redescendre")
	w._arrive(r.at + Vector2(0, 60)); w.wait = 0; _walk(main, r.at, 5); _pump(main, 1); var was_up := w.aloft; _walk(main, r.at, 3); _pump(main, 1)
	check(was_up and not w.aloft, "rappelee sur la corde qu'elle vient de prendre, elle redescend")
	w._arrive(r.at); w.aloft = true; w.wait = 0; w._tight = false; w._orders.clear(); w.dazed = 0; w.at = cable; w._touch(); check(w._tight and not w._orders.is_empty(), "un cable qui grince fait venir l'oeil"); w.dazed = 1e6
	# vue : elle tombe
	var saw: Vector2 = w.at; w.mercy = 0; w._tumble()
	check(not w.aloft and g[w.cell(w.at)] and w.zone_at(w.at) == 0 and w.dark(w.at) and w.at.distance_to(saw) < 700, "elle tombe au sol commun, a l'ombre, tout pres (%d)" % w.at.distance_to(saw))
	for l in w.spans: for i in l.size() - 1: for k in 4:
		var p: Vector2 = l[i].lerp(l[i + 1], (k + .5) / 4); var q := w._landing(p)
		if not g[w.cell(q)] or w.zone_at(q) or q.distance_to(p) > 900: check(false, "chute depuis %s : %s" % [p, q])
	# la corde roulee
	var last := w.ropes[3]; w.fell = false; w._arrive(last.at + Vector2(0, 60) if w.dark(last.at + Vector2(0, 60)) else last.at + Vector2(60, 0)); w.wait = 0
	_walk(main, last.at, 5); check(not w.aloft and last.up, "roulee, on n'y monte pas")
	w._arrive(Vector2(3080, 3880)); w.aloft = true; w.wait = 0; w._port = Vector2.INF
	_walk(main, last.at, 8); _pump(main, 1); check(not w.aloft and not last.up, "d'en haut, elle la deroule et descend")
	var other := World.new(); other.recall(JSON.parse_string(JSON.stringify(w.memo())))
	check(not other.ropes[3].up and not other.aloft, "la corde reste deroulee dans la sauvegarde")
	var memo := w.memo(); memo.erase("ropes"); other = World.new(); other.recall(JSON.parse_string(JSON.stringify(memo)))
	check(other.ropes[3].up, "une ancienne sauvegarde s'ouvre")
	main.queue_free()

## La corniche : une echelle a chaque bout, des niches sures, et l'ombre qui marche. Un clic au bout ne suffit pas ; suivre l'ombre, si.
func ledge() -> void:
	var main := await _forest()
	var w: World = main.world
	w.begin(); w.open_up(); w.awake = true; w.dazed = 1e6; w._arrive(w.saves[4]); w.wait = 0
	for q in w.patrols: q.away = 1e6
	var g := _spread(w, _dark_cells(w), [w.cell(w.saves[1])]); var open := PackedByteArray(); open.resize(w.nx * w.ny)
	for c in open.size(): open[c] = 0 if w._low[c] else 1
	var ends := w.ropes.filter(func(r: World.Rope) -> bool: return r.to != Vector2.INF); var a: World.Rope = ends[0]; var b: World.Rope = ends[1]
	var o := _spread(w, open, [w.cell(a.to)])
	check(g[w.cell(a.at)] and g[w.cell(b.at)] and o[w.cell(b.to)] and w.zone_at(a.at) == 0 and w.zone_at(b.at) == 0, "deux echelles prises sur les ponts, a l'ombre, menent a la meme corniche")
	check(w.traces.all(func(t: World.Trace) -> bool: return not t.low or o[w.cell(t.at)]), "la trace est sur la corniche")
	check(w.niches.all(func(q: Vector3) -> bool: return range(400).all(func(i: int) -> bool: return w.welds.all(func(l: World.Weld) -> bool: return not l.lit(Vector2(q.x, q.y), i * .1)))), "le milieu d'une niche n'est jamais eclaire")
	w._arrive(a.at + Vector2(0, -40)); w.wait = 0; _walk(main, a.at, 8); _pump(main, 1)
	check(w.aloft and w.below and w.at.distance_to(a.to) < 30, "envoyee sur l'echelle, elle descend")
	check(main.realm.pointed(main.realm.forest.seen(a.to, World.LEDGE)).distance_to(a.to) < 1, "un clic vise la corniche")
	check(not w.eye_sees(w.at) and w.program_at(w.at) == null and w.pick(w.at) == -1, "dessous, l'oeil ne la voit pas et rien du sol ne se touche")
	var mid := Vector2(w.niches[1].x, w.niches[1].y); var far := Vector2(w.niches[2].x, w.niches[2].y); var near := Vector2(w.niches[0].x, w.niches[0].y)
	w.traces.clear()
	for leg: Array in [[near, mid], [mid, near], [mid, far], [far, mid]]:
		var blind := 0; var good := 0; const N := 12
		for i in N:
			for way in 2:
				w.at = leg[0]; w._niche = leg[0]; w.life = 1; w.hot = false; w.wait = 0; w.v = Vector2.ZERO; w.target = Vector2.INF; w._port = w.at; w.time = i * 1.1
				var melted := false
				for t in 1500:
					if way == 0 and t == 0: w.call_to(leg[1], true)
					if way == 1 and t % 10 == 0: _follow_shade(w, leg[1])
					var was := w.life; w.frame(1.0 / 60)
					if w.life > was + .2: melted = true; break
					if w.at.distance_to(leg[1]) < 40: break
				if not melted and w.at.distance_to(leg[1]) < 40: if way == 0: blind += 1
				else: good += 1
		print("   %s : tout droit %d/%d, avec l'ombre %d/%d" % [leg, blind, N, good, N])
		check(blind <= N / 4 and good >= N * 3 / 4, "un clic au bout la fait fondre, suivre l'ombre la fait passer")
	w.at = far; w._port = Vector2.INF; w.wait = 0; w.life = .01; w._niche = mid; w.at = w.welds[1].a.lerp(w.welds[1].b, .5)
	while not w.burnt(w.at): w.time += .1
	w._tick(.05); w.wait = 0; for i in 60: w.frame(DT)
	check(w.below and w.at.distance_to(mid) < 5, "si elle fond, elle revient a la derniere niche")
	w.wait = 0; w.at = far; w._port = Vector2.INF; _walk(main, b.to, 5); _pump(main, 1)
	check(not w.aloft and not w.below and w.at.distance_to(b.at) < 40, "elle remonte par l'autre echelle")
	main.queue_free()

## Une joueuse sensee : elle ne quitte une ombre que pour une niche ou une autre ombre qui la touche, et recule avec elle.
func _follow_shade(w: World, goal: Vector2) -> void:
	var safe := func(p: Vector2) -> bool: return not w._low[w.cell(p)] and not range(0, 5).any(func(k: int) -> bool: return w.welds.any(func(l: World.Weld) -> bool: return l.lit(p, w.time + k * .15)))
	var best := w.at; var d := w.at.distance_to(goal) if safe.call(w.at) else 1e6
	for s: float in [0, .45, -.45, PI, PI + .45, PI - .45]:
		for i in range(0, 200, 10):
			var p := w.at + w.at.direction_to(goal).rotated(s) * i
			if not safe.call(p):
				if i > 20 and d < 1e6: break
				continue
			if p.distance_to(goal) < d: d = p.distance_to(goal); best = p
	w.call_to(best, true)

## Trois etages, un trou, des ponts ; et ce qu'elle sent d'un premier regard.
func life() -> void:
	var w := World.new(); w.begin(); w.open_up()
	check([w.ground(Vector2(4700, 1000)), w.ground(Vector2(2560, 4560)), w.ground(Vector2(3560, 5330))] == [World.STEP, 0.0, -World.STEP], "trois etages")
	var up := 0; for r: Array in w.ramps: var b: Rect2 = r[0]; var x := b.get_center().x; up += int(is_equal_approx(w.ground(Vector2(x, b.position.y + 1)) - w.ground(Vector2(x, b.end.y - 1)), World.STEP * (b.size.y - 2) / b.size.y))
	check(up == w.ramps.size(), "un escalier relie deux etages sans saut")
	check(w.stone(w.init) and w.stone(Vector2(4900, 3900), 0) and not w.stone(Vector2(2500, 2500)), "la Chute ne se traverse pas, le pont entier oui")
	check(w.bridges.all(func(b: Array) -> bool: var c: Rect2 = b[0]; var d := Vector2(c.size.x / 2 - 20, 0) if c.size.x > c.size.y else Vector2(0, c.size.y / 2 - 20); return not (w.stone(c.get_center() - d) or w.stone(c.get_center()) or w.stone(c.get_center() + d))), "les ponts se traversent d'un bord a l'autre")
	var r := World.QUIET
	check(w.hushed(w.saves[1] + Vector2(r - 5, 0)) and not w.hushed(w.saves[1] + Vector2(r, r) * .8), "leur abri est rond")
	w._arrive(w.saves[1]); var g := Fight.new(); g.hunt(w, Fight.HUNTS[0]); g.shades.clear(); g.props = []; g.lamp_off = 0; g.at = w.saves[1]; g.lamp = g.at + Vector2(400, 0); g.beam = PI
	check(not g.lit(g.at) and g.lit(g.at + Vector2(r + 20, 0)), "en combat aussi, la lumiere de ROGUE s'arrete au bord de l'abri"); w.begin(); w.open_up()
	check(w.saves.all(func(p: Vector2) -> bool: return w.hushed(p)) and not w.hushed(w.saves[1] + Vector2(300, 0)), "leur regard s'arrete autour d'un point d'arret")
	# un combat peut finir dans une poche fermee par une lampe : elle revient la ou il a commence
	w.at = w.saves[5]; var h := Fight.new(); h.hunt(w, Fight.HUNTS[1]); h.at = Vector2(3800, 5800); w.resume(h, &"won"); w.call_to(w.saves[1], true)
	check(w._path.size() > 0 and w._path[-1].distance_to(w.saves[1]) < 40, "apres un combat, elle n'est jamais enfermee"); w.begin(); w.open_up()
	# il laisse des fenetres ailleurs : l'ombre au sol est celle qu'on voit, et le cran suivant est garde dans la sauvegarde
	w.at = w.saves[5]; h = Fight.new(); h.hunt(w, Fight.HUNTS[1]); for p in h.panes: p.box.position += Vector2(40, 0)
	w._lit.fill(0); w.resume(h, &"won"); var lit := w._lit.duplicate(); for l in w.lamps: w._shine(l)
	check(w.lamps.size() > 0 and lit == w._lit, "apres un combat, la lumiere suit les fenetres deplacees")
	var hard := w.beat; w.falls += 3; var kept := w.memo(); w.beat = 0; w.recall(kept)
	check(hard > 0 and w.beat == hard and w.anger() >= hard, "les combats gagnes durcissent la suite, meme apres une chute ou en rouvrant le jeu"); kept.erase("beat"); w.recall(kept); check(w.beat == 0, "une ancienne sauvegarde s'ouvre"); w.begin(); w.open_up()
	# ROGUE s'adapte : intacte, touchee, mal en point, tombee
	var steps := []
	for ink: float in [95, 70, 30]: w.beat = 0; h = Fight.new(); w.at = w.saves[1]; h.hunt(w, Fight.HUNTS[0]); h.ink = ink; w.resume(h, &"won"); steps.append([w.beat, w.riled])
	check(steps == [[3, true], [2, true], [1, false]], "moins elle a souffert, plus il s'enerve"); w.beat = 2; h = Fight.new(); h.hunt(w, Fight.HUNTS[0]); w.resume(h, &"fell"); check(w.beat == 1, "tombee, il se calme d'un cran"); w.begin(); w.open_up()
	w.beat = 7; w.duels = 0; var grims := [w.grim()]; w.duels = 1; grims.append(w.grim()); w.duels = 9; grims.append(w.grim()); w.begin(); w.open_up()
	check(grims[0] == 1.0 and grims[1] < 1.0 and grims[2] == 0.0, "chaque chute adoucit le Gatekeeper")
	var pit := Socket.new(w); var mild := Fight.new(); mild.duel(pit); var grave := Fight.new(); grave.duel(pit, false, 1.0)
	check(mild.pace() == 1.0 and is_equal_approx(grave.pace(), Fight.GRIMMEST) and mild.foes[0].hp == grave.foes[0].hp, "le Gatekeeper s'adapte : plus vif, jamais plus de vie")
	# une ampoule n'eclaire pas l'etage du dessus, et le pied de la marche reste noir
	var a := Vector2(3000, 5050); check(w.behind_a_step(a, Vector2(3000, 4900)), "la lumiere ne monte pas d'un etage")
	a = Vector2(3000, 4800); check(w.behind_a_step(a, Vector2(3000, 4935)) and not w.behind_a_step(a, Vector2(3000, 4830)), "d'en haut, le pied de la falaise reste dans l'ombre")
	# ce qu'on voit et ce qu'on touche
	var main := await _forest(); main.world.open_up(); _pump(main, .2); var f: SubViewport = main.get_node("Forest"); var off := 0
	for at: Vector2 in [w.saves[1], w.saves[4], w.saves[5]]:
		main.world._arrive(at); main.realm.follow(0, Vector2.ZERO, true); main._process(DT); if f.under(f.up(at)).distance_to(at) > 4: off += 1
	check(off == 0, "la souris touche le sol qu'on voit, a chaque etage")
	# le tout premier regard hesite, le temps qu'elle comprenne ; pas les suivants
	var told := [0.0, 0.0]
	for k in 2:
		var o := World.new(); o.patrols.clear(); o.awake = true; o.mercy = World.MERCY * (1 - k); o._arrive(o._free(o.saves[1] + Vector2(0, -240))); o.wait = 0; o.eye = _overlook(o, o.at, 200); o.gaze = (o.at - o.eye).angle()
		var caught := [false]; o.spotted.connect(func() -> void: caught[0] = true)
		while not caught[0] and told[k] < 9: o._look(DT); told[k] += DT
	check(told[0] > World.MERCY and told[0] < World.MERCY + 2 and told[1] < 1, "le premier regard laisse %.1f s, le suivant %.1f" % told)
	var tree: World.Program = main.world.programs[1]; main.world.grip = tree; main.world.grip_t = World.HOLD - .05
	main.show_map(); _pump(main, .3); main.show_map(); _pump(main, .4); check(not tree.dead, "la carte ouverte lache le programme qu'on tenait")
	main.queue_free()

func stress() -> void:
	var w := World.new(); w.awake = true
	var bad := 0; var clear := 0; var n := 0; var melted := [0]
	w.noise.connect(func(what: StringName) -> void: if what == &"melt": melted[0] += 1)
	for round_ in 24:
		w.begin(); w.open_up(); w.dazed = 1e6; w.awake = true
		for q in w.patrols: q.away = 1e6
		var k := round_ % w.zones.size()              # 0 : le terrain ouvert, sinon un puzzle
		w._arrive(w.zones[k].entry if k else w.saves[1 + round_ % (w.saves.size() - 1)]); w.wait = 0
		for turn in 12:
			n += 1
			var own := range(w.wins.size()).filter(func(i: int) -> bool: return w.reachable(i) and w.at.distance_to(Vector2(w.wins[i].x, w.wins[i].y)) < 1400)
			if own and randf() < .5:
				if k: w.zones[k].energy = 9
				var b: Logic.Win = w.wins[own.pick_random()]; var from := Vector2(b.x + 60, b.y + 12); var to := from + Vector2(randf_range(-500, 500), randf_range(-400, 400))
				w.press(from); for i in 12: w.move(from.lerp(to, (i + 1) / 12.0), true)
				w.release()
			else: w.call_to(w.at + Vector2.from_angle(randf() * TAU) * randf_range(60, 700), true)
			var still := 0.0
			for i in 150:
				var was := w.at; var safe := w.dark(was)
				w.frame(DT)
				if w.modal or w.found.size(): w.found.clear()
				# elle y est entrée d'elle-même : la place qu'elle quitte est encore noire. Un fusible qui rallume sa lampe au-dessus d'elle ne compte pas
				if safe and w.dark(was) and not w.dark(w.at) and w.at.distance_to(was) > .01 and w.at.distance_to(was) < 40: clear += 1
				still = still + DT if w.target != Vector2.INF and not w.holding and w.at.distance_to(was) < .05 else 0.0
			if still > 1.5: bad += 1
	check(bad == 0 and clear == 0, "gestes au hasard : %d gestes, %d fois fondue, coincee %d, en pleine lumiere %d" % [n, melted[0], bad, clear])
