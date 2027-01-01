extends SceneTree
## Joue l'ouverture tout seul, de l'écran éteint à la forêt, sans toucher à la sauvegarde. Prend une photo à chaque moment, et écrit
## dans l'ordre tout ce qui s'affiche : recit.txt. Sert au testeur, et à vérifier l'image après un changement.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/playthrough.gd" -- <dossier> [restore | seuil]
## seuil : seulement la sortie de la clairière. restore : le joueur laisse d'abord ROGUE la réparer. Avec --headless : le récit seulement.

const DT := 1 / 60.0
var main: Control
var w: Desktop
var out := ""
var clock := 0.0
var n := 0
var story: PackedStringArray = []
var banner := ""

func _init() -> void: _play.call_deferred()

func note(t: String) -> void: story.append("%3d:%02d  %s" % [int(clock) / 60, int(clock) % 60, t]); print(story[-1])

func tick() -> void:
	main.away = false; main._process(DT); clock += DT
	var now: String = main.hud._banner if main.hud._banner_t > 0 else ""
	if now != banner:
		banner = now
		if now: note("[bandeau] %s / %s" % [now, main.hud._under])

func wait(seconds: float) -> void:
	for i in int(seconds / DT): tick()
	await process_frame

func until(f: Callable, what: String, most := 30.0) -> void:
	var from := clock
	while not f.call():
		tick()
		if clock - from > most: note("BLOQUÉ : " + what); await _end(1); return
	await process_frame

func shot(what: String) -> void:
	n += 1; note("--- photo %02d : %s" % [n, what])
	if DisplayServer.get_name() == "headless": return
	await process_frame; await process_frame
	await RenderingServer.frame_post_draw
	main.view.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, what]))

func click(p: Vector2) -> void: for what: String in ["move", "down", "up"]: main._on_pointer(what, p)

func drag(a: Vector2, b: Vector2) -> void:
	main._on_pointer("move", a); main._on_pointer("down", a)
	for i in 24: main._on_pointer("move", a.lerp(b, (i + 1) / 24.0)); tick()
	main._on_pointer("up", b)

func phase(p: int) -> Callable: return func() -> bool: return w.phase == p
func reading() -> bool: return main.hud.open == &"read"
func window(kind: String) -> Vector2:
	for b in w.wins: if b.kind == kind: return Vector2(b.x + 60, b.y + 14)
	return Vector2.ZERO

## Attend que la lettre s'ouvre, la lit, la referme.
func letter(photo := "") -> void:
	await until(reading, "une lettre à lire")
	var page: Array = Texts.page(w.carry)
	note("[lettre] %s\n        %s\n        elle : %s" % [page[1], "\n        ".join(page[2]), page[3]])
	await wait(2.4)
	if photo: await shot(photo)
	await wait(.09 * " ".join(page[2]).length() * .55)      # le temps de lire
	click(Vector2(800, 850)); await wait(.4)

func file(id: String, folder: String) -> void:
	await until(func() -> bool: return not w.locked(), "la main au joueur")
	click(w.folders[folder]); await until(func() -> bool: return w.filed.has(id), "ranger " + id); await wait(2.4)

func _end(code: int) -> void:
	var f := FileAccess.open(out.path_join("recit.txt"), FileAccess.WRITE)
	if f: f.store_string("\n".join(story) + "\n"); f.close()
	main.free(); quit(code)
	await create_timer(60).timeout

## L'écran éteint, le démarrage, le menu, l'installation.
func _install() -> void:
	var s: Startup = main.startup
	main._turn_off(); main.facade.full = false; main._layout(); await wait(1.0); await shot("eteint")
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out.path_join("moniteur.png"))
	main._power(); await wait(.35); await shot("allumage"); await wait(1.9); await shot("demarrage"); await wait(1.2)
	for k in 7: await shot("generique_%d" % k); await wait(.7)
	await wait(1.0); await shot("menu")
	main.facade.full = true; main._layout()
	click(s._row(0).get_center()); await wait(.3)
	for p in Startup.WAKE:
		if s.page == Startup.NAME: for c in "Sam": var e := InputEventKey.new(); e.unicode = c.unicode_at(0); s.key(e)
		if s.page == Startup.DEAL: await wait(1); click(Startup.CHECK.get_center())
		note("[installation] %s / %s" % [Texts.SETUP[s.page][0], " ".join(Texts.SETUP[s.page][1])]); await wait(4.2 if s.page == Startup.COPY else .4); await shot("installation_%d" % p)
		if s.page == Startup.COPY: await until(func() -> bool: return s.page == Startup.READY, "l'installation")
		else: click(Startup.NEXT.get_center())
	await wait(1.25); await shot("elle_sort"); await wait(1.05); await shot("bureau_apparait")

## La sortie de la clairière : le puzzle, les ronces, le scanner, la première Sentinelle, puis l'œil.
func _threshold() -> void:
	var f: World = main.world; var t := f.threshold; var v: Node2D = main.realm
	var go := func(to: Vector2, what: String) -> void: f.call_to(to, true); await until(func() -> bool: return f.at.distance_to(to) < 30, what, 25)
	var b: Logic.Win = f.wins.filter(func(o: Logic.Win) -> bool: return f.zone_at(Vector2(o.x + o.w / 2, o.y + o.h / 2)) == 1)[0]; var was := Rect2(b.x, b.y, b.w, b.h); b.x = 1186; b.y = 4282; f._relight(was, Rect2(b.x, b.y, b.w, b.h)); f.repaint.emit()
	await go.call(Vector2(1880, 4240), "au bout du puzzle"); await wait(1); await shot("ronces")
	click(f.at + Vector2(130, 0) + v.lift(f.at) - v.cam); await until(func() -> bool: return t.stage == 1, "elle tranche"); await wait(.12); await shot("tranche"); await wait(1); await shot("tranchees")
	await go.call(t.back, "devant le scanner"); await wait(2); await shot("scanner")
	for i in 400:                        # sans passer par main : il lirait la vraie souris
		if t.stage > 1: break
		f.brace(true, t.lamp, DT); f.steer = f.at.direction_to(t.lamp); f.frame(DT); v.follow(DT, Vector2(800, 450)); v.step(DT); clock += DT
		if i == 9: await shot("bouclier")
		if i == 24: await shot("bouclier_2")
	f.brace(false, t.lamp, DT); f.steer = Vector2.ZERO; await wait(.5); await shot("scanner_eteint"); await wait(1.5); await shot("sentinelle")
	Diver.keys(Vector2(1, .1)); await until(func() -> bool: return t.heard > .7, "elle l'entend"); Diver.keys(Vector2.ZERO); await shot("entendue")
	await until(func() -> bool: return main.fight != null, "premier combat"); await wait(1.5); await shot("combat")
	main.fight._learn(); await wait(2); await shot("combat_2")
	for foe in main.fight.foes.duplicate(): main.fight._hurt(foe, 99, Vector2.RIGHT, 0)
	await until(func() -> bool: return main.fight == null, "gagné"); await wait(1); await shot("reprendre")
	await until(func() -> bool: return f.awake, "l'œil"); await wait(1.5); await shot("il_s_eveille")

func _play() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args else OS.get_user_data_dir().path_join("playthrough")
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://main.tscn").instantiate(); main.records_path = ""
	root.add_child(main); await process_frame
	root.size = Vector2i(1600, 1000); main.facade.full = true; main._layout(); main.set_process(false)
	if "seuil" in args: main.start_world(); main.realm.arrival = null; await wait(.5); await _threshold(); note("fini"); await _end(0); return
	await _install()
	w = main.world
	w.spoken.connect(func(t: String) -> void: note(t if t.begins_with("ROGUE") else "MODE 4: " + t))
	await wait(3.2); await shot("bonjour")
	await until(phase(Desktop.SORT), "la première lettre"); await wait(1.5)
	click(w.mails[0].at); await letter("lettre"); await wait(1.2); await shot("ou_la_ranger"); await file("welcome", "work"); await shot("rangee")
	click(w.mails[0].at); await letter(); await file("mum", "home")
	await drag(window("hall"), Vector2(760, 640)); await wait(.4)
	if not reading(): click(w.mails[0].at)
	await letter(); await file("returns", "trash")
	await wait(.9); await shot("corbeille")
	await until(func() -> bool: return w.glance > .8, "son regard"); await shot("regardee")
	await until(func() -> bool: return w.carry == "mum", "le premier oubli"); await wait(1.0); await shot("encore_la_lettre"); click(w.folders.work)
	await until(func() -> bool: return w.bin > .95, "la corbeille s'ouvre"); await wait(.8); await shot("sous_le_bureau")
	await until(func() -> bool: return w.mails.size() > 0, "la lettre mouillée"); await wait(.8); await shot("elle_monte")
	await letter("sans_expediteur"); await wait(1.4); await shot("rogue_demande"); await file("wet", "home")
	await until(func() -> bool: return w.copied >= 0, "elle écrit"); main._on_pointer("move", w._photo() + Vector2(0, 60)); await wait(1.5); await shot("oeil_trop_pres")
	main._on_pointer("move", Vector2(1380, 780)); await wait(1.7); await shot("elle_copie")
	await until(func() -> bool: return w.strange == 1, "la copie"); await wait(1.6); await shot("copie_cachee")
	await until(phase(Desktop.REPAIR), "la réparation"); await wait(.5); await shot("reparation_1"); await wait(.8); await shot("reparation_2"); await wait(1.0); await shot("reparation_3")
	await until(phase(Desktop.LOST), "l'oubli"); await wait(2.6); await shot("oubliee"); await wait(12); await shot("que_faire")
	await drag(window("hall"), Vector2(1250, 560)); await wait(.4); await shot("copie_trouvee")
	if not reading(): click(w.mails[0].at)
	await letter("copie"); await wait(1.8); await shot("se_souvient")
	await until(phase(Desktop.TIDY), "le rangement"); await wait(1.0); await shot("rogue_range"); await wait(1.6); await shot("lumiere_brulante")
	await until(phase(Desktop.WAY), "le puzzle"); await wait(2.0); await shot("puzzle")
	for s: Array in w._things.knots[0].solution:
		var b: Logic.Win = w.wins[s[0]]
		var from := Vector2(b.x + b.w / 2, b.y + 14)
		await drag(from, from + Vector2(s[1] - b.x, s[2] - b.y)); await wait(.2)
		click(Vector2(1480, 600)); await wait(3.0); await shot("coup_%d" % (w.zones[1].moves))
	await until(phase(Desktop.LETTER), "le port 25"); await wait(4.0); await shot("elle_s_ecrit")
	await until(phase(Desktop.BLOCKED), "ROGUE bloque"); note("[lettre] " + " / ".join(Texts.LAST_LETTER)); await wait(1.0); await shot("bloque")
	await until(func() -> bool: return w.halves >= 0, "l'adresse coupée"); await wait(.6); await shot("coupee")
	await until(phase(Desktop.CHOICE), "le choix"); note("[fenêtre] %s [%s] [%s]" % [" ".join(Texts.CHOICE), Texts.RESTORE, Texts.CANCEL]); await wait(2.0); await shot("choix")
	click(Desktop.CANCEL.get_center()); await wait(1.0); await shot("annuler_refuse")
	await until(func() -> bool: return w.opened >= 1, "la faille"); await wait(1.0); await shot("faille")
	if "restore" in args:
		click(Desktop.RESTORE.get_center()); note("(le joueur clique Restore)"); await wait(1.5); await shot("reparee")
		await until(phase(Desktop.LOST), "tout est comme avant"); await wait(6.0); await shot("comme_avant"); await wait(6.0); await shot("sauf_la_photo")
		await drag(window("hall"), Vector2(1250, 560)); await wait(.4)
		if not reading(): click(w.mails[0].at)
		await letter(); await wait(2.0); await shot("encore")
		await until(phase(Desktop.CHOICE), "le second choix"); await wait(3.0); await shot("second_choix"); await wait(6.0); await shot("second_choix_2"); await _end(0)
	await wait(1.5); click(Desktop.RIFT.get_center()); note("(le joueur clique la faille)")
	for t: Array in [[.7, "eveil_1"], [.3, "eveil_2"], [.4, "eveil_3"], [1.0, "eveil_4"], [1.9, "apres"]]: await wait(t[0]); await shot(t[1])
	await until(func() -> bool: return w.plugs.size() == 1, "la fenêtre de ROGUE"); await wait(.8); await shot("fuite_1")
	for i in 40:
		await wait(.5)
		for p: Desktop.Plug in w.plugs.filter(w._over_rift):
			if w._plug_at(p.at + Vector2(40, 14)) == p: await drag(p.at + Vector2(40, 14), p.at + Vector2(-500 + 30 * i, 120)); break
		if i == 3: await shot("fuite_2")
		if w.over: break
	await shot("part")
	await until(phase(Desktop.BEHIND), "l'envers du bureau"); await wait(2.4); await shot("envers_1"); await wait(2.0); await shot("envers_2")
	while w.phase == Desktop.BEHIND: Diver.under(main, w); tick(); if w.tied > .9 and w.tied < .92: await shot("le_fil")
	var seen := {}
	while w.phase != Desktop.FALL:
		var c := w.chase; Diver.under(main, w)
		for it: Array in [["bouge", c.part == 0 and c.t > 3], ["annonce", c.part == 1 and c.look > 1.2], ["regard", c.part == 1 and c.look > 2.4], ["abri", c.part == 1 and c.t > 12 and c.look > 2.6], ["rouges", c.part == 2 and c.t > 2.4], ["brise", c.broken > 1], ["tout", c.part == 3 and c.t > 5],
			["tout_2", c.part == 3 and c.look > 2.6 and c.t > 10], ["question", c.part == 4 and c.panes.any(func(b: Chase.Pane) -> bool: return b.art == Chase.GATE and b.y < 680)],
			["morceau", w.phase == Desktop.CUT and w.since > 2.5], ["racines", w.phase == Desktop.CUT and w.since > 5.5], ["fil_coupe", w.cut > .35], ["seule", w.cut > 3], ["il_vise", w.blade_is == Desktop.AIMS and w.blade_t > .6], ["il_file", w.blade_is == Desktop.CHARGES and w.blade_t > .15],
			["plante", w.blade_is == Desktop.PLANTED and w.blade_t > .05], ["pris", w.blade_is == Desktop.TAKEN and w.blade_t > 1.2], ["a_elle", w.blade_is == Desktop.TAKEN and w.blade_t > 4]]:
			if it[1] and not seen.has(it[0]): seen[it[0]] = true; await shot("dessous_" + it[0])
		tick()
		if int(clock * 60) % 30 == 0: await process_frame
	Diver.keys(Vector2.ZERO)
	var next := .1
	while main.world == w:
		tick()
		if w.since >= next: await shot("chute_%04.1f" % w.since); next += 1.3
		if w.since > Crossing.END - .06 and main.world == w: await shot("raccord_avant")
	await shot("raccord_apres"); await wait(.9); await shot("foret_chute"); await wait(2.2); await shot("foret")
	await until(func() -> bool: return main.realm.arrival.choices and main.realm.arrival.line_t > 1.2, "sa question"); await shot("foret_question")
	click(main.realm.arrival.boxes(main.realm._on_screen(), main.realm.MONO)[0].get_center()); await wait(1.2); await shot("foret_reponse")
	await until(func() -> bool: return main._kept.has("arrived"), "l'adresse"); await wait(9.0); await shot("foret_aide")
	await _threshold()
	note("fini"); await _end(0)
