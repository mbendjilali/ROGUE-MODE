extends SceneTree
## Des photos de Thread Forest, en jeu, sans toucher à la sauvegarde : un lieu par place donnée.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/lieux.gd" -- <dossier absolu> [nom,x,y ...]
## Un nom qui commence par « combat » y lance une poursuite ; par « regle », l'image montre le calcul seul : éclairé, ou non.

const PLACES := ["depart,630,4400", "clairiere,2300,3300", "marche,2860,4860", "chute,4300,4900", "init,4300,3700", "pont,5250,4365", "haut,4700,1500", "porte,5500,1200", "bord,4550,4000", "combat,2300,3700", "regle_haut,4700,1500", "regle_centre,2300,3300", "regle_bas,3300,5200", "regle_nord,2000,1000"]
var main: Control

func _init() -> void: _go.call_deferred()

func run(s: float) -> void:
	for i in int(s * 60): main._process(1 / 60.0)
	await process_frame

## La règle et l'image d'accord ? Un point sur vingt-quatre pixels ; à moins de 14 px du bord d'une lumière, l'arrondi des cases décide.
func _agree(place: String) -> void:
	var w: World = main.world; var f: SubViewport = main.get_node("Forest"); var im := f.get_texture().get_image(); var seen := 0; var bad := 0; var where := []
	var seen_at := func(p: Vector2) -> bool: return w.in_light(p) or w.eye_sees(p) or w.patrols.any(func(o: World.Patrol) -> bool: return w.patrol_sees(p, o))
	for x in range(6, 1600, 24): for y in range(42, 900, 24):
		var c := im.get_pixelv(Vector2i(((Vector2(x, y) + f.slip) / 3 + Vector2(.5, .5)).floor())); var p: Vector2 = f.under(Vector2(x, y))
		if c.g > .5 or not Rect2(Vector2.ZERO, w.size).has_point(p): continue
		var on: bool = seen_at.call(p)
		if range(8).any(func(i: int) -> bool: return seen_at.call(p + Vector2.from_angle(i * PI / 4) * 14) != on): continue
		seen += 1
		if on != (c.r > .5): bad += 1; where.append(Vector2i(p))
	if bad: print("   ", range(mini(bad, 200)).filter(func(i: int) -> bool: return i % 12 == 0).map(func(i: int) -> String: return "%s %s sol %d" % [where[i], "éclairé" if seen_at.call(where[i]) else "ombre", w.ground(where[i])]))
	print("%s : %d points comparés, %d en désaccord %s" % [place, seen, bad, where.slice(0, 5)])

func _go() -> void:
	var args := OS.get_cmdline_user_args(); var start := Time.get_ticks_msec()
	main = load("res://main.tscn").instantiate(); main.records_path = ""; root.add_child(main)
	root.size = Vector2i(1600, 1000); main.facade.full = true; main._layout(); main.set_process(false)
	main.start_world(); main.world.open_up(); print("forêt prête en %d ms" % (Time.get_ticks_msec() - start))
	for p: String in args.slice(1) if args.size() > 1 else PLACES:
		var q := p.split(","); var at := Vector2(float(q[1]), float(q[2])); var w: World = main.world
		main.hud.announce("", "")
		w.at = at; w.v = Vector2.ZERO; w.tail.fill(at); w.life = 1; w.born = 1; w.time = 9; w.awake = true; w.mercy = 9
		main.realm.follow(0, Vector2(800, 450), true); await run(.4)
		if q[0].begins_with("combat"): main._hunt(Fight.HUNTS[3]); await run(2.5)
		var probe := 1.0 if q[0].begins_with("regle") else 0.0
		main.get_node("Forest").paper.set_shader_parameter("probe", probe); main._process(1 / 60.0)
		await process_frame; await process_frame; await RenderingServer.frame_post_draw
		if probe: _agree(q[0])
		main.view.get_texture().get_image().save_png(args[0].path_join(q[0] + ".png"))
		if main.fight: main._stop_fight(); w.busy = false
	quit()
