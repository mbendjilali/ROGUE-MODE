extends SceneTree
## Une clairière de Thread Forest en vrais volumes, avec trois hauteurs de sol et sans matériel. Ne touche ni au jeu, ni à sa carte, ni à la sauvegarde.
## Y marcher :        godot --path game -s "$PWD/tools/volumes/essai.gd"            (ou Essayer les hauteurs.bat)
##   clic ou ZQSD : elle marche ; glisser une fenêtre ; H : avec ou sans hauteurs ; R : recommencer ; Échap : sortir
## Photos et mesures : godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/volumes/essai.gd" -- <dossier absolu>

const Rules := preload("regles.gd")
const Decor := preload("decor.gd")
const Floor := preload("sous_bois.gd")
const EYE := Vector2(800, 1700)            # le point de fuite, à l'écran : bien plus bas que lui, pour voir les parois de face et les troncs
const LOW := Vector2i(536, 302)
const MONO := preload("res://fonts/VT323.woff2")

var main: Control                          # le vrai jeu, caché : ses règles, son circuit, sa foule, ses fenêtres
var w: World
var cam: Vector2 = Rules.HERE
var time := 0.0
var paper := ShaderMaterial.new(); var screen := ShaderMaterial.new(); var post := ShaderMaterial.new()
var pix := SubViewport.new(); var view := SubViewport.new(); var panes := SubViewport.new(); var under_ := SubViewport.new(); var under_is := SubViewport.new()
var lens := Camera3D.new()
var decor: RefCounted
var shown := TextureRect.new(); var glass := Node2D.new(); var marks := Node2D.new()
var _met := {}; var said := {}             # les faucheurs : depuis quand elle est près d'eux, et ce qu'ils disent
var lift := {}                             # hauteur de chaque fenêtre
var photo := false
var _down := false; var _quit := false

func _init() -> void: _go.call_deferred()

static func shader(path: String) -> Shader: var s := Shader.new(); s.code = FileAccess.get_file_as_string(path); return s
func here() -> String: return (get_script() as Script).resource_path.replace("\\", "/").get_base_dir()

func _go() -> void:
	photo = OS.get_cmdline_user_args().size() > 0
	main = load("res://main.tscn").instantiate(); main.records_path = ""; root.add_child(main); await process_frame
	main.set_process(false); main.set_process_input(false); main.set_process_unhandled_key_input(false); main.visible = false; main.facade.process_mode = Node.PROCESS_MODE_DISABLED
	paper.shader = shader(here() + "/sol.gdshader"); screen.shader = shader(here() + "/ecran.gdshader"); post.shader = load("res://shaders/post.gdshader")
	pix.size = LOW; pix.own_world_3d = true; lens.environment = Environment.new(); lens.environment.background_mode = Environment.BG_COLOR; lens.environment.background_color = Color(.09, .19, .30); pix.add_child(lens)
	for v: SubViewport in [view, panes]: v.disable_3d = true; v.size_2d_override = Vector2i(1600, 900); v.size_2d_override_stretch = true
	panes.transparent_bg = true; panes.add_child(glass); glass.draw.connect(_windows); marks.draw.connect(_marks)
	for v: SubViewport in [under_, under_is]:
		v.disable_3d = true; v.size = Vector2i(Floor.SHEET / 3); var d := Floor.new(); d.is_map = v == under_is; v.add_child(d)
	for v: SubViewport in [pix, panes, view]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	root.add_child(under_); root.add_child(under_is)
	for m: ShaderMaterial in [screen, null, post]:
		if m == null: view.add_child(marks); continue
		var r := ColorRect.new(); r.material = m; r.size = Vector2(1600, 900); view.add_child(r)
	shown.texture = view.get_texture(); shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(shown)
	screen.set_shader_parameter("relief", pix.get_texture()); screen.set_shader_parameter("panes", panes.get_texture())
	for k: Array in [["power", 1.0], ["evil", 0.0], ["iris", 1.0], ["cool", 1.0], ["flick", 0.0], ["burst", 0.0], ["gate_k", -1.0], ["lamp", Vector2(-9000, -9000)], ["veil", Vector3.ZERO]]: post.set_shader_parameter(k[0], k[1])
	start(1.0)
	if photo: root.size = Vector2i(1600, 900)
	else: root.mode = Window.MODE_MAXIMIZED; root.window_input.connect(_event)
	_layout(); root.size_changed.connect(_layout)
	if photo: await _photos(OS.get_cmdline_user_args()[0])
	else: while not _quit: await process_frame; step(minf(root.get_process_delta_time(), .05))
	main.free(); quit()

## Les mêmes règles, avec (1) ou sans (0) les hauteurs.
func start(tall: float) -> void:
	Rules.tall = tall
	main.get_node("View/World").world = null
	main._enter(main.get_node("View/World"), func() -> World: return Rules.new())
	main.view.render_target_update_mode = SubViewport.UPDATE_DISABLED; main._repaint()
	w = main.world; lift.clear()
	if decor: decor.root.queue_free()
	decor = Decor.new(); decor.paper = paper; pix.add_child(decor.root); decor.build()
	for v: SubViewport in [under_, under_is]: v.get_child(0).world = w; v.get_child(0).queue_redraw(); v.render_target_update_mode = SubViewport.UPDATE_ONCE
	for k: Array in [["board", under_.get_texture()], ["board_is", under_is.get_texture()], ["life", main.get_node("Life").get_texture()], ["here", cam], ["bulb_z", Rules.BULB], ["world_size", Floor.SHEET]]: paper.set_shader_parameter(k[0], k[1])
	var at := PackedVector4Array(); var z := PackedVector2Array()
	for s: Array in Rules.stairs() if tall > 0 else []: at.append(Vector4(s[0].x + cam.x, s[0].y + cam.y, s[1].x + cam.x, s[1].y + cam.y)); z.append(Vector2(s[2], s[3]))
	paper.set_shader_parameter("nt", at.size()); at.resize(64); z.resize(64); paper.set_shader_parameter("step_at", at); paper.set_shader_parameter("step_z", z)

func _layout() -> void:
	var real := Vector2(root.size); var s := minf(real.x / 1600, real.y / 900); var fit := (Vector2(1600, 900) * s).floor(); var unit := root.get_visible_rect().size / real
	view.size = Vector2i(fit); panes.size = view.size; shown.size = fit * unit; shown.position = ((real - fit) / 2).floor() * unit; post.set_shader_parameter("res", fit)

# ---------- de la carte à l'écran, et retour ----------

static func seen(p: Vector2, z: float) -> Vector2: return EYE + (p - Rules.HERE - EYE) * Decor.H / (Decor.H - z)
func stand(p: Vector2) -> Vector2: return seen(p, Rules.ground(p))
## Le point du sol sous la souris : on descend le long du regard jusqu'à le toucher.
static func under(s: Vector2) -> Vector2:
	var z := Rules.STEP + 1.0
	while z > -Rules.STEP - 1:
		var p := Rules.HERE + EYE + (s - EYE) * (Decor.H - z) / Decor.H
		if Rules.ground(p) >= z - 1: return p
		z -= 1
	return Rules.HERE + EYE + (s - EYE) * (Decor.H - z) / Decor.H

# ---------- une image ----------

func step(dt: float) -> void:
	time += dt; w.steer = main._steering() if not photo else Vector2.ZERO
	w.frame(dt); decor.work(time); _chat(dt)
	var r: Node2D = main.realm; r.cam = cam; r.position = -cam; r.shift = cam; r.step(dt)
	if not photo: main.sound.follow_world(w, dt)
	_draw_all()

func _draw_all() -> void:
	var o := (cam / 3).floor() * 3 - Vector2(3, 3); var e := cam + EYE; var mid := o + Vector2(LOW) * 1.5; var near := 20.0; var k := near / Decor.H
	lens.position = Vector3(e.x, -e.y, Decor.H); lens.set_frustum(LOW.y * 3 * k, Vector2(mid.x - e.x, e.y - mid.y) * k, near, 6000)
	var lamps := w.lamps.filter(func(l: World.Lamp) -> bool: return l.off <= 0 and Rect2(cam, World.SCREEN).grow(l.r).has_point(l.at)).slice(0, 6)
	var light := PackedVector4Array(); var bulb := PackedVector4Array()
	for l: World.Lamp in lamps: var z: float = Rules.ground(l.at); var s := seen(l.at, z + Rules.BULB - 2); light.append(Vector4(l.at.x, l.at.y, l.r, z + Rules.BULB)); bulb.append(Vector4(s.x, s.y, 1, 0))
	light.resize(6); bulb.resize(6)
	var box := PackedVector4Array(); for b in w.wins: if box.size() < 8 and Rect2(cam, World.SCREEN).grow(300).intersects(Rect2(b.x, b.y, b.w, b.h)): box.append(Vector4(b.x, b.y, b.w, b.h))
	var nb := box.size(); box.resize(8)
	var prop := PackedVector4Array(); for b in w.props: if prop.size() < 48 and Rect2(cam, World.SCREEN).grow(350).intersects(Rect2(b.x, b.y, b.w, b.h)): prop.append(Vector4(b.x + b.w / 2, b.y + b.h / 2, b.w / 2, 0))
	var np := prop.size(); prop.resize(48)
	var me := stand(w.at); var tail := PackedVector2Array(); for p in w.tail: tail.append(stand(p))
	for q: Array in [["now", time], ["life_at", SwarmView_corner(cam)], ["nl", lamps.size()], ["light", light], ["nb", nb], ["box", box], ["np", np], ["prop", prop], ["body", Vector3(w.at.x, w.at.y, Rules.ground(w.at))], ["her_at", (me + cam - o) / 3]]: paper.set_shader_parameter(q[0], q[1])
	var over := 0.0
	for i in w.wins.size(): var b := w.wins[i]; var want := _under_it(b); lift[i] = lerpf(lift.get(i, want), want, .25); if pane(i).has_point(me): over = 1
	for q: Array in [["slip", cam - o], ["time", time], ["nl", lamps.size()], ["bulb", bulb], ["body", tail], ["look", main.realm._look], ["alive", w.born], ["danger", 1 - w.life], ["burst", w.burst], ["covered", over], ["wink", clampf(absf(fmod(time * .27 + .2 * sin(time * .4), 1) - .5) * 26, .08, 1)]]: screen.set_shader_parameter(q[0], q[1])
	for q: Array in [["time", time], ["seed", float(int(time * 12) % 97)]]: post.set_shader_parameter(q[0], q[1])
	glass.queue_redraw(); marks.queue_redraw()

static func SwarmView_corner(c: Vector2) -> Vector2: return (c / 3).floor() * 3

## Une fenêtre flotte au-dessus du plus haut des sols qu'elle couvre : elle grandit un peu en passant une marche.
func _under_it(b: Logic.Win) -> float:
	var z := -INF
	for i in 5: for j in 4: z = maxf(z, Rules.ground(Vector2(b.x + b.w * i / 4.0, b.y + b.h * j / 3.0)))
	return z
func pane(i: int) -> Rect2: var b := w.wins[i]; var a := seen(Vector2(b.x, b.y), lift.get(i, 0.0)); return Rect2(a, seen(Vector2(b.x + b.w, b.y + b.h), lift.get(i, 0.0)) - a)

func _windows() -> void:
	for i in w.wins.size():
		var b := w.wins[i]; var r := pane(i)
		if not r.intersects(Rect2(0, 0, 1600, 900)): continue
		for k in 4: glass.draw_rect(r.grow(9 - k * 2), Color(.02, .01, .04, .10))
		@warning_ignore("integer_division")
		glass.draw_texture_rect_region(main.atlas.get_texture(), r, Rect2(Vector2(i % 4, i / 4) * Vector2(720, 520), Vector2(b.w, b.h) * 2), Color(.80, .83, .94))

func _marks() -> void:
	marks.draw_texture_rect(main.desk.get_texture(), Rect2(0, 0, 1600, 900), false)      # la barre du haut
	for t in w.traces:
		var p := stand(t.at) + Vector2(0, 4 * sin(time * 2.2)); for r: float in [58, 40, 25]: marks.draw_circle(p, r * (1 + .05 * sin(time * 3)), Color("#cfdcff", .09))
		marks.draw_rect(Rect2(p - Vector2(17, 22), Vector2(34, 44)), Color("#10131f")); marks.draw_rect(Rect2(p - Vector2(14, 19), Vector2(28, 38)), Color("#cfdcff"))
		for i in 4: marks.draw_rect(Rect2(p + Vector2(-9, -12 + i * 7), Vector2([18, 13, 18, 9][i], 3)), Color("#5a6690"))
	for i in decor.reapers.size(): if said.get(i, ""): var r: Array = decor.reapers[i]; _bubble(seen(r[7], r[6] + 72), said[i])
	if not photo and time < 14: marks.draw_string(MONO, Vector2(60, 862), "click or arrows: walk     drag the window     H: flat or heights     R: again     Esc: quit", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#f3ece2", clampf(14 - time, 0, 1)))
	var last := w.at; var far := 0.0
	for p in w.path_left(): far += last.distance_to(p); last = p; if far > 26: far = 0; marks.draw_rect(Rect2(stand(p) - Vector2(2.5, 2.5), Vector2(5, 5)), Color("#8fb4ff", .55))

## Ce que disent les faucheurs. De près, ils regardent si elle est sur leur liste.
func _chat(dt: float) -> void:
	for i in decor.reapers.size():
		var r: Array = decor.reapers[i]; var close: bool = (r[7] as Vector2).distance_to(w.at) < 170; _met[i] = _met.get(i, 0.0) + dt if close else 0.0
		var m: float = _met[i]; said[i] = ("not on my list." if m < 2.6 else "not yet." if m < 5.0 else "") if close else ["thread 214. no reply.", "snip.", "sorry."][i] if r[8] < 3.0 else ""

func _bubble(p: Vector2, text: String) -> void:
	p.y = maxf(p.y, 92); var s := MONO.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24); var b := Rect2(p - Vector2(s.x / 2 + 10, 30), Vector2(s.x + 20, 28))
	marks.draw_rect(b.grow(2), Color("#141020")); marks.draw_rect(b, Color("#ece6f8")); marks.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -3), p + Vector2(6, -3), p + Vector2(0, 7)]), Color("#ece6f8"))
	marks.draw_string(MONO, b.position + Vector2(10, 21), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#3a3050"))

# ---------- le joueur ----------

func _event(e: InputEvent) -> void:
	if e is InputEventMouse:
		var u: Vector2 = (e.position / root.get_visible_rect().size * Vector2(root.size) - (Vector2(root.size) - Vector2(view.size)) / 2) / Vector2(view.size) * 2 - Vector2.ONE
		var s: Vector2 = (u * (Vector2.ONE + Vector2(.032, .055) * Vector2(u.y * u.y, u.x * u.x)) * .5 + Vector2(.5, .5)) * Vector2(1600, 900)
		var hit := -1
		for i in w.wins.size(): if pane(i).has_point(s): hit = i
		var at := under(s)
		if w.held >= 0 or hit >= 0: var z: float = lift.get(w.held if w.held >= 0 else hit, 0.0); at = Rules.HERE + EYE + (s - EYE) * (Decor.H - z) / Decor.H      # une fenêtre se tient à sa propre hauteur
		if e is InputEventMouseMotion: w.move(at, _down)
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_down = e.pressed
			if e.pressed: w.press(at)
			else: w.release()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE: _quit = true
		elif e.physical_keycode == KEY_H: start(1.0 - Rules.tall)
		elif e.physical_keycode == KEY_R: start(Rules.tall)

# ---------- photos et mesures ----------

func frames(n: int) -> void: for i in n: step(1 / 60.0); if i % 12 == 0: await process_frame
func shot(path: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(path)

func _photos(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	start(1.0); w._arrive(cam + Vector2(300, 772)); await frames(150); await shot(out + "/hauteurs.png"); await check("trois hauteurs"); _way()
	await _mouse(out); await _speed()

## La souris, avec les hauteurs : un aller-retour entre la carte et l'écran, puis un vrai clic sur la feuille, tout en haut.
func _mouse(out: String) -> void:
	var worst := 0.0; var n := 0
	for j in range(5, 87, 2): for i in range(3, 157, 2):
		var p: Vector2 = cam + Vector2(i + .5, j + .5) * 10; if w._stone[w.cell(p)]: continue
		var back := under(stand(p)); if absf(Rules.ground(back) - Rules.ground(p)) > 20: n += 1; continue      # caché derrière un étage plus haut
		worst = maxf(worst, back.distance_to(p))
	print("  souris : %.1f px d'écart au pire ; %d cases derrière un étage plus haut" % [worst, n])
	w._arrive(w.saves[0]); await frames(60); w.press(under(stand(w.traces[0].at))); w.release()
	for i in 900:
		step(1 / 60.0)
		if i == 330: await shot(out + "/en_route.png")
		if w.traces.is_empty(): print("  appelée d'un clic, elle a pris la feuille en %.1f s" % (i / 60.0)); return
	print("  elle n'est pas arrivée : ", w.at - cam)

## Peut-elle aller du départ à la feuille, par l'ombre ?
func _way() -> void:
	var l: PackedVector2Array = w._star.get_point_path(w._near(w.saves[0]), w._near(w.traces[0].at)); var d := 0.0
	for i in l.size() - 1: d += l[i].distance_to(l[i + 1])
	print("  du départ à la feuille, sans rien déplacer : ", "%d px" % d if l else "pas de chemin")

func _speed() -> void:
	for v: SubViewport in [pix, panes, view]: RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	var sum := {}; var n := 120; var rules := 0.0
	for i in n:
		var t0 := Time.get_ticks_usec(); step(1 / 60.0); rules += (Time.get_ticks_usec() - t0) / 1000.0
		await process_frame
		for q: Array in [["volumes", pix], ["écran", view]]: sum[q[0]] = sum.get(q[0], 0.0) + RenderingServer.viewport_get_measured_render_time_gpu(q[1].get_viewport_rid())
	for q: String in sum: print("  carte graphique, %s : %.2f ms" % [q, sum[q] / n])
	print("  processeur, une image : %.2f ms" % [rules / n])

## L'image dit-elle la même chose que la règle ? Chaque case où elle peut marcher est cherchée dans l'image, éclairée (rouge) ou non (bleu).
func check(what: String) -> void:
	paper.set_shader_parameter("probe", 1.0); _draw_all()
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var img := pix.get_texture().get_image(); var o := (cam / 3).floor() * 3 - Vector2(3, 3); var same := 0; var bad: Array[Vector2] = []; var hidden := 0; var edge := 0; var hidden_lit := 0
	for j in range(4, 88): for i in range(2, 158):
		var p: Vector2 = cam + Vector2(i + .5, j + .5) * 10
		if w._stone[w.cell(p)]: continue
		var lit := w.in_light(p)
		if [Vector2(5, 0), Vector2(-5, 0), Vector2(0, 5), Vector2(0, -5)].any(func(d: Vector2) -> bool: return w.in_light(p + d) != lit): edge += 1; continue
		var q := Vector2i(((stand(p) + cam - o) / 3).floor())
		if q.x < 0 or q.y < 0 or q.x >= LOW.x or q.y >= LOW.y: continue
		var c := img.get_pixelv(q)
		if c.g > .5: hidden += 1; hidden_lit += int(lit)
		elif (c.r > .5) == lit: same += 1
		else: bad.append(p - cam)
	paper.set_shader_parameter("probe", 0.0)
	print("%s : %d cases d'accord, %d en désaccord, %d sur un bord de lumière (non comptées), %d cachées par un volume, dont %d éclairées" % [what, same, bad.size(), edge, hidden, hidden_lit]); if bad: print("  désaccords : ", bad.slice(0, 12))
