extends Control
## Assemble le jeu : boucle, souris et clavier, envoi de la scène aux shaders.

@onready var room: ColorRect = $Room
@onready var facade: Facade = $Facade
@onready var sound: Node = $Sound
@onready var atlas: SubViewport = $Atlas
@onready var desk: SubViewport = $Desk
@onready var view: SubViewport = $View
@onready var scene: ShaderMaterial = $View/Scene.material
@onready var post: ShaderMaterial = $View/Post.material
@onready var arena: Node2D = $View/Arena
@onready var hud: Node2D = $View/Hud
@onready var realm: Node2D = $View/World       # la grande carte à l'écran

var records_path := "user://records.json"      # records, lieux visités et réglages ; vide pendant les tests
var game := Game.new()
var fight: Fight = null                  # combat en cours, ou null pendant un puzzle
var world: World = null                  # la grande carte, ou null dans les anciens niveaux
var calm := DisplayServer.accessibility_should_reduce_animation() == 1
var time := 0.0
var power := 0.0                         # allumage du tube
var quality := 1.0
var look := Vector2.ZERO
var ghost := Vector3.ZERO
var open_shown := 0.0
var night_shown := 0.0
var _peek := 0.0
var cells_shown := PackedFloat32Array([1, 1, 1, 1])
var _slow := 0
var _last_pointer := Vector2.ZERO
var _reach_image: ImageTexture
var _reach_seen := PackedInt32Array()
var _all_reach: ImageTexture             # en combat, elle peut aller dans toutes les ombres
var _painted := []                       # ce que montrent les fenêtres de l'arène
var _through: Logic.Door = null          # passage d'un lieu à l'autre : la faille prise
var _veil := 0.0                         # 0 à 1 : le noir couvre l'écran, 1 à 2 : il se retire
var _way := Vector2.RIGHT
var _cheered := false                    # l'objet gagné a été annoncé
var _flat: ShaderMaterial               # matière des anciens niveaux ; scene est celle qui sert
var _wide: ShaderMaterial               # …et celle de la grande carte
var _kept := {}
var person := 1                          # lequel de ses dessins, touche C : à comparer en jouant, voir mode4.gdshaderinc
var _drift := Vector2(-16, 4)
var _down := false                      # bouton gauche tenu après un appel : elle suit la souris
var _point := Vector2(-1, -1)           # dernière place de la souris dans l'écran
var _tips: Array = []                   # bandeaux en attente
var _crossed := ""                       # résultat de la traversée, affiché à l'arrivée

func _ready() -> void:
	var kept := _load_records()
	_kept = kept
	_flat = scene
	_wide = ShaderMaterial.new()
	_wide.shader = preload("res://shaders/world.gdshader")
	for k: Array in [["atlas", atlas], ["desk", desk], ["board", $Board], ["board_is", $BoardIs]]: _wide.set_shader_parameter(k[0], k[1].get_texture())
	get_window().title = Texts.NAME
	$Atlas/Draw.game = game
	$Desk/Draw.game = game
	hud.game = game
	_reach_image = ImageTexture.create_from_image(Image.create_empty(Logic.NX, Logic.NY, false, Image.FORMAT_R8))
	var white := Image.create_empty(1, 1, false, Image.FORMAT_R8)
	white.fill(Color.WHITE)
	_all_reach = ImageTexture.create_from_image(white)
	scene.set_shader_parameter("atlas", atlas.get_texture())
	scene.set_shader_parameter("desk", desk.get_texture())
	scene.set_shader_parameter("reach", _reach_image)
	for k in ["ground", "ground_is"]: scene.set_shader_parameter(k, $Ground.get_texture())
	facade.build(view.get_texture())
	facade.pointer.connect(_on_pointer)
	facade.world.connect(show_map)
	facade.debug.connect(start_fight)
	facade.reset.connect(_reset)
	facade.volume_changed.connect(func(v: float) -> void: sound.volume = v; hud.volume = v; hud.queue_redraw())
	hud.chosen.connect(_on_chosen)
	game.onward.connect(onward)
	game.passed.connect(_leave)
	game.ambushed.connect(_on_ambush)
	game.noise.connect(sound.play)
	game.redraw.connect(_repaint)
	game.spoken.connect(facade.say)
	game.shake.connect(hud.shake)
	game.score_changed.connect(_on_score)
	resized.connect(_layout)
	set_person(int(kept.get("person", 1)))
	facade.volume.value = kept.get("volume", 70)
	if kept.get("full", false): set_full(true)
	_layout()
	start(0)
	if records_path: start_world()       # le jeu s'ouvre sur la grande carte ; les tests, sur les anciens niveaux

## Une ligne de menu, l'icône du plein écran ou un lieu de la carte.
func _on_chosen(what: StringName, value: float) -> void:
	match what:
		&"go": start(int(value), game.seen.get(int(value), ""))
		&"read": facade.say(" ".join(game.report(int(value))))
		&"world": show_map()
		&"threads": start_world()
		&"old": start(0)
		&"debug": start_fight()
		&"full": set_full(not facade.full)
		&"volume": facade.volume.value = value * 100
		&"reset": _reset()
		&"person": next_person()
		&"quit": _save_records(); get_tree().quit()

func show_map() -> void:
	hud.show_map(hud.open != &"map")
	get_viewport().gui_release_focus()

func set_person(i: int) -> void:
	person = posmod(i, Texts.PERSONS.size()); hud.person = person; hud.queue_redraw()
	for m: ShaderMaterial in [_flat, _wide]: m.set_shader_parameter("person", person)

func next_person() -> void:
	set_person(person + 1); _tips.clear()
	hud.announce(Texts.PERSONS[person], Texts.person_help(person), 2.6)
	_save_records()

## Plein écran : l'image remplit l'écran, le moniteur disparaît.
func set_full(on: bool) -> void:
	facade.full = on; hud.full = on
	room.visible = not on
	RenderingServer.set_default_clear_color(Color.BLACK if on else ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))
	hud.queue_redraw()
	get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_MAXIMIZED
	_layout()
	_save_records()

## Après le dialogue de fin : le niveau suivant, la forêt après le dernier, la carte au bout de la forêt.
func onward() -> void:
	if game.level < game.desks: start(game.level + 1)
	else:
		hud.show_map(true)
		if game.opened() >= 0: hud.picked = game.opened()      # la clé vient d'ouvrir un chemin : la carte le montre

func _leave(door: Logic.Door) -> void:
	_crossed = Texts.crossed(game.moves, game.moves <= game.par())
	_through = door; _veil = 0
	_way = {l = Vector2.LEFT, r = Vector2.RIGHT, t = Vector2.UP, b = Vector2.DOWN}[door.side]
	if calm: _enter()

func _enter() -> void:
	var to := _through.to
	var side: String = {l = "r", r = "l", t = "b", b = "t"}[_through.side]
	_through = null
	start(to, side)
	power = 1

func _reset() -> void:
	if world and not fight: world.reset(); _painted = []
	elif fight: fight.restart_wave()
	else: _crossed = ""; start(game.level, game.s.from)

func start_fight() -> void:
	_leave_world()
	hud.close()
	_through = null; _veil = 0
	_new_fight()
	$Atlas/Draw.help = Texts.fight_help(_keys())
	_show_fight(true)
	power = 1.0 if calm else 0.0
	fight.start()

func _new_fight() -> void:
	fight = Fight.new()
	fight.noise.connect(sound.play)
	fight.spoken.connect(facade.say)
	fight.spark.connect(arena.on_spark)
	arena.fight = fight
	_cheered = false

func _keys() -> String:
	var keys := ""
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:      # les lettres du clavier du joueur : ZQSD en français
		var own := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_label_from_physical(k)
		keys += OS.get_keycode_string(own if own else k)
	return keys

## Elle atteint une faille gardée : le combat commence dans le décor du puzzle, sans coupure.
func _on_ambush(door: Logic.Door) -> void:
	hud.close()
	_new_fight()
	$Atlas/Draw.help = Texts.guard_help(_keys())
	_show_fight(true)
	fight.ambush(game.s, door, Vector2(game.x, game.y))
	hud.announce(Texts.HELP_ME, Texts.trap_help(_keys()), 5.0)

## Gagné : retour au puzzle, terminé, dans la nuit où le combat s'est arrêté.
func _after_ambush() -> void:
	fight = null; arena.fight = null
	_show_fight(false)
	game.s.night = true; night_shown = 1; ghost.z = 0
	_landscape()
	game.overcome()

func _show_fight(on: bool) -> void:
	arena.visible = on
	for draw: Node2D in [$Atlas/Draw, $Desk/Draw, hud]: draw.fight = fight
	_painted = []
	scene.set_shader_parameter("reach", _all_reach if on else _reach_image)
	if not on: arena.clear(scene); post.set_shader_parameter("evil", 0.0); sound.leave_fight()
	else: sound.enter_fight()
	for m: ShaderMaterial in [scene, post]: _send(m, {night = 0.0, peek = 0.0})
	if not on or not game.ambush: _send(scene, {land = 0.0, np = 0}); _send(post, {land = 0.0})
	facade.set_fighting(on)

func start(i: int, side := "") -> void:
	_leave_world()
	hud.close()
	if fight: fight = null; arena.fight = null; _show_fight(false)
	power = 1.0 if calm else 0.0
	open_shown = 0; ghost.z = 0; night_shown = 0; _peek = 0; cells_shown.fill(1)
	game.start(i, side)
	_landscape()
	if game.is_place(i): hud.announce(Texts.PLACES[i - game.desks], _crossed)
	else: hud.announce("", "")
	_crossed = ""

# ---------- la grande carte ----------

func start_world() -> void:
	if world: return
	hud.close()
	if fight: fight = null; arena.fight = null; _show_fight(false)
	_through = null; _veil = 0; _send(post, {veil = Vector3.ZERO})
	if realm.world == null:              # le sol n'est peint qu'une fois
		realm.world = World.new()
		var w: World = realm.world
		w.noise.connect(_on_world_noise)
		w.spoken.connect(facade.say)
		w.told.connect(func(name: String, under: String, seconds: float) -> void: _tips.clear(); hud.announce(name, under, seconds))
		w.shake.connect(hud.shake)
		w.spotted.connect(func() -> void: w.fights += 1; _hunt(Fight.HUNTS[mini(w.fights, Fight.HUNTS.size()) - 1], false))
		w.guarded.connect(func() -> void: _hunt(Fight.GATE, true))
		w.repaint.connect(_paint_board)
		w.stopped.connect(realm.on_stop)
		w.jumped.connect(func() -> void: realm.follow(0, Vector2.ZERO, true))
		w.read.connect(func(id: String) -> void: hud.show_trace(id); facade.say(" ".join(Texts.TRACES[id][2])))
		w.ended.connect(func() -> void: _tips.clear(); hud.announce("", ""); w.burst = 1; _painted = []; _save_records())
		w.recall(_kept.get("threads", {}))
		for v: SubViewport in [$Board, $BoardIs]: v.get_node("Draw").lay(w)
		_paint_board()
	_set_world(realm.world)
	realm.follow(0, Vector2.ZERO, true)
	power = 1.0 if calm else 0.0
	_tips = [[Texts.INTRO[0], Texts.INTRO[1] % _keys(), 5.5]]
	if world.save == 0: _tips.append([Texts.LAMP_TIP[0], Texts.LAMP_TIP[1], 6.0])
	sound.enter_world()

func _paint_board() -> void:
	for v: SubViewport in [$Board, $BoardIs]: v.get_node("Draw").touch_up(); v.render_target_update_mode = SubViewport.UPDATE_ONCE

func _leave_world() -> void:
	if world == null: return
	_save_records()
	fight = null; realm.fight = null; hud.fight = null; $Desk/Draw.fight = null; _tips.clear()
	facade.set_fighting(false)
	_set_world(null)

func _set_world(w: World) -> void:
	world = w; _down = false; _painted = []
	for d: Node2D in [$Atlas/Draw, $Desk/Draw, hud]: d.world = w
	hud.board = $Board.get_texture(); hud.bar = desk.get_texture()
	scene = _wide if w else _flat
	$View/Scene.material = scene
	realm.visible = w != null
	$Ground.render_target_update_mode = SubViewport.UPDATE_DISABLED
	atlas.size = Vector2i(2880, 2080) if w else Vector2i(2048, 2048)
	_send(post, {ga = Vector4(-9000, -9000, 1, 1), gate_k = PackedFloat32Array([-1, -1, -1, -1]), land = 0.0, night = 0.0, held = 0.0, evil = 0.0, iris = 0.0, cool = 1.0 if w else 0.0, gaze = Vector2.ZERO})
	facade.set_land(false)
	if w: facade.set_night(.55)
	_layout(); _repaint()

func _on_world_noise(what: StringName) -> void:
	sound.play(what)
	if what in [&"save", &"item", &"secret", &"stop"]: _save_records()

## L'œil l'a vue : le combat commence là où elle est, sans coupure.
func _hunt(plan: Array, closed: bool) -> void:
	hud.close(); _down = false
	fight = Fight.new()
	fight.noise.connect(sound.play)
	fight.spoken.connect(facade.say)
	fight.spark.connect(realm.on_spark)
	fight.cue.connect(hud.announce)
	realm.fight = fight; hud.fight = fight; $Desk/Draw.fight = fight
	facade.set_fighting(true); facade.debug_key.latched = false
	fight.hunt(world, plan, closed)
	_tips.clear()
	if closed: hud.announce(Texts.GUARDED[0], Texts.GUARDED[1], 3.0)
	else: hud.announce(Texts.SEEN[0], Texts.SEEN[1] % _keys() if world.fights < 3 else "", 4.5)
	facade.say(Texts.SEEN[0])

func _end_hunt() -> void:
	var how := fight.outcome
	var closed := fight.sealed
	var had := world.traces.size()
	world.resume(fight, how)
	fight = null; realm.fight = null; hud.fight = null; $Desk/Draw.fight = null
	facade.set_fighting(false); facade.set_land(false); facade.set_night(.55)
	if closed and how != &"fell": world.leave(); return
	var t: Array = {won = Texts.BEATEN, hid = Texts.HID, fell = Texts.FELL}[how]
	hud.announce(t[0], t[1] if world.traces.size() == had else Texts.PRIZE_FALLS, 2.8)

func play_world(dt: float) -> void:
	var mouse := facade.mouse_in_game()
	var still: bool = hud.open != &""    # la carte et les menus mettent tout en pause
	hud.night = .7
	if hud.idle() and _tips: var t: Array = _tips.pop_front(); hud.announce(t[0], t[1], t[2])
	if fight and not still:
		fight.steer = _steering(); fight.aim_at = mouse + realm.cam
		fight.guard = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		fight.frame(dt)
		fight.burst = 0.0 if calm else maxf(0, fight.burst - dt * 2.2)
		realm.advance(dt); realm.beat = sound.heartbeat()
		if fight.finished(): _end_hunt()
	elif not still:
		world.steer = _steering()
		if _point.y > World.TOP or world.held >= 0: world.move(_point + realm.cam, _down)      # la carte défile sous une souris immobile
		world.frame(dt)
	if not still: realm.follow(dt, mouse); realm.step(dt)
	if fight and fight.dusk == 0: sound.follow_fight(fight, dt)
	else: sound.follow_world(world, dt)
	var z := world.here()
	if fight: hud.show_battery(ceili(fight.ink / 10), roundi(fight.full / 10), fight.ink < 35 and int(time / .22) % 2 == 1)
	else: hud.show_battery(z.energy, z.energy_max, z.knot and world.held < 0 and world.hover >= 0 and world.zone_of[world.hover] > 0 and z.energy > 0 and int(time / .22) % 2 == 1)
	var shown := [world.modal, world.pieces.size(), world.found.size()]
	if fight: shown.append_array([fight.to_come + fight.foes.size(), fight.lost > Fight.UNSEEN, fight.fury >= Fight.FURY, fight.won])
	if shown != _painted: _painted = shown; _repaint()
	realm.send_world(scene, calm)
	var torn: float = fight.burst * .5 if fight else 0.0 if calm else world.burst
	var eye: float = realm._eye_shown
	for m: ShaderMaterial in [scene, post]: _send(m, {res = Vector2(view.size), time = 0.0 if calm else time, burst = torn})
	_send(post, {power = power, seed = 1.0 if calm else float(int(time * 12) % 97), lamp = realm.eye_at() - realm.cam, evil = realm.alert, iris = 1 - realm.alert,
		flick = eye * _flicker(time) * (realm.heart(calm) if fight else 1.0), gaze = Vector2.from_angle(realm.eye_dir()) * eye})

## Le paysage du lieu : le sol est peint une seule fois, les arbres servent ensuite aux ombres.
func _landscape() -> void:
	var s := game.s
	var forest := game.is_place(game.level)
	var at := PackedVector4Array(); at.resize(12)
	var look_of := PackedVector4Array(); look_of.resize(12)
	var glow := PackedFloat32Array(); glow.resize(12)
	for i in s.props.size():
		var b := s.props[i]
		at[i] = Vector4(b.x + b.w / 2, b.y + b.h / 2, b.w / 2, b.t)
		look_of[i] = Vector4(at[i].x, at[i].y, at[i].z, ["tree", "rock", "glow"].find(b.kind))
		glow[i] = 1.0 if b.light else 0.0
	_send(scene, {land = 1.0 if forest else 0.0, np = s.props.size(), prop = at, prop_gives = glow})
	_send(post, {land = 1.0 if forest else 0.0})
	facade.set_land(forest)
	if not forest: return
	var flow := PackedVector4Array(); flow.resize(6)
	var wide := PackedFloat32Array(); wide.resize(6)
	for i in s.water.size(): flow[i] = Vector4(s.water[i][0], s.water[i][1], s.water[i][2], s.water[i][3]); wide[i] = s.water[i][4]
	var doors := PackedVector2Array()
	for k: String in game.levels[game.level].doors:      # un sentier trahirait la faille cachée
		var d: Dictionary = game.levels[game.level].doors[k]
		if not d.get("secret", false): doors.append(Vector2(d.x + d.w / 2, d.y + d.h / 2))
	var hub := Vector2.ZERO
	for d in doors: hub += d / doors.size()
	var span := s.bridges[0] if s.bridges else Rect2()
	if s.bridges: hub = span.get_center()
	var n := doors.size()
	doors.resize(4)
	_send($Ground/Forest.material, {np = s.props.size(), prop = look_of, nw = s.water.size(), water = flow, wide = wide, nd = n, door = doors, hub = hub,
		bridge = Vector4(span.position.x, span.position.y, span.size.x, span.size.y), seed = float(game.level) * 3.7, dry = float(game.levels[game.level].get("dry", 0))})
	$Ground.render_target_update_mode = SubViewport.UPDATE_ONCE

func _layout() -> void:
	var k := get_window().size.x / size.x
	facade.place((size - Facade.SIZE) / 2, k, size)
	var w := clampi(roundi(facade.screen.size.x * k * quality), 480, 2560)
	view.size = Vector2i(w, roundi(w * 9.0 / 16))
	for m: ShaderMaterial in [scene, post]: _send(m, {res = Vector2(view.size)})

func _repaint() -> void:
	if game.modal and not fight: get_viewport().gui_release_focus()
	for v: SubViewport in [atlas, desk]:
		v.get_child(0).queue_redraw()
		v.render_target_update_mode = SubViewport.UPDATE_ONCE

func _on_score() -> void:
	if game.done: _save_records()

# ---------- souris et clavier ----------

func _on_pointer(kind: String, p: Vector2) -> void:
	_point = p if kind != "out" else Vector2(-1, -1)
	if kind == "up": _down = false
	if game.held < 0 and (world == null or world.held < 0) and hud.takes(kind, p):
		game.hover = -1
		facade.screen.mouse_default_cursor_shape = CURSOR_POINTING_HAND if hud.over_something() else CURSOR_ARROW
		return
	if world and not fight: _on_world_pointer(kind, p + realm.cam, p); return
	if fight:
		facade.screen.mouse_default_cursor_shape = CURSOR_CROSS
		if kind != "down": return
		if not fight.won: fight.slash()
		elif arena.ended() and not fight.prize and Game.over_button(p.x, p.y): fight.start()
		return
	match kind:
		"down": game.press(p.x, p.y)
		"up": game.release()
		"out": if game.held < 0: game.hover = -1
		"move":
			game.move(p.x, p.y)
			if game.dragging: sound.dragged(game, p.distance_to(_last_pointer))
			_last_pointer = p
	var c := CURSOR_ARROW
	if game.refused(): c = CURSOR_FORBIDDEN
	elif game.hover == Game.LAMP and not game.s.can_move_lamp: c = CURSOR_POINTING_HAND
	elif game.held >= 0 or game.hover >= 0: c = CURSOR_MOVE
	elif game.on_next_button(p.x, p.y): c = CURSOR_POINTING_HAND
	facade.screen.mouse_default_cursor_shape = c

func _on_world_pointer(kind: String, p: Vector2, on_screen: Vector2) -> void:
	match kind:
		"down":
			if not world.modal: _down = true; world.press(p)
			elif Game.over_button(on_screen.x, on_screen.y): world.begin(); realm.follow(0, on_screen, true); _save_records()
		"up": _down = false; world.release()
		"out": if world.held < 0: world.hover = -1
		"move":
			world.move(p, _down)
			if world.dragging: sound.rub(p.distance_to(_last_pointer))
			_last_pointer = p
	var c := CURSOR_ARROW
	if world.refused(): c = CURSOR_FORBIDDEN
	elif world.held >= 0 or world.hover >= 0 and world.reachable(world.hover): c = CURSOR_MOVE
	elif world.hover_program or world.modal and Game.over_button(on_screen.x, on_screen.y): c = CURSOR_POINTING_HAND
	facade.screen.mouse_default_cursor_shape = c

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo() or hud.key(e.keycode): return
	if hud.open and e.keycode in [KEY_R, KEY_N, KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]: return
	match e.keycode:
		KEY_R: _reset()
		KEY_M: facade.volume.value = 0 if sound.volume > 0 else 70
		KEY_C: next_person()
		KEY_F11: set_full(not facade.full)
		KEY_ESCAPE when facade.full: set_full(false)
		KEY_N when not fight and not world: game.toggle()
		KEY_SPACE when fight: fight.rush()
		KEY_E when fight: fight.unleash()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE when world: if world.modal: world.begin(); realm.follow(0, Vector2.ZERO, true); _save_records()
		KEY_ENTER, KEY_KP_ENTER when fight: if arena.ended() and not fight.prize: fight.start()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if game.modal and not _through: onward()

func _input(e: InputEvent) -> void:       # avant l'interface de Godot, pour qui Tab change de bouton
	if e is InputEventKey and e.keycode == KEY_TAB and e.pressed and not e.echo: show_map(); get_viewport().set_input_as_handled()

func _steering() -> Vector2:             # positions physiques des touches : WASD, donc ZQSD en AZERTY, ou les flèches
	var on := func(a: int, b: int) -> int: return int(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))
	return Vector2(on.call(KEY_D, KEY_RIGHT) - on.call(KEY_A, KEY_LEFT), on.call(KEY_S, KEY_DOWN) - on.call(KEY_W, KEY_UP))

# ---------- boucle ----------

func _process(delta: float) -> void:
	time += delta
	if delta > .03:                      # machine trop lente : l'image perd un peu de finesse, une seule fois
		_slow += 1
		if _slow > 40 and quality > .9: quality = .8; _layout()
	else: _slow = maxi(0, _slow - 1)
	var dt := minf(.05, delta)
	power = minf(1, power + dt * 1.5)
	hud.advance(dt)
	facade.world_key.latched = hud.open == &"map"
	if world:
		_send(post, {pane = Vector4(Game.DLG.position.x, Game.DLG.position.y, Game.DLG.size.x, Game.DLG.size.y) if world.modal and hud.open != &"map" else hud.over_lamp()})
		play_world(dt)
		return
	hud.night = fight.dusk if fight else night_shown
	var ended := game.modal and not fight and game.door.to < 0
	_send(post, {pane = Vector4(Game.DLG.position.x, Game.DLG.position.y, Game.DLG.size.x, Game.DLG.size.y) if ended and hud.open != &"map" else hud.over_lamp()})      # rien ne passe par-dessus le dialogue de fin
	if fight:
		if hud.open: return              # la carte et les menus mettent le combat en pause
		fight.steer = _steering()
		fight.aim_at = facade.mouse_in_game()
		fight.guard = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		play_fight(dt)
		return
	if not hud.open: game.frame(dt)
	if _through or _veil > 1:
		_veil += dt / (.32 if _through else .45)
		if _through and _veil >= 1: _enter(); _veil = 1.0001
		if _veil >= 2: _veil = 0
	_send(post, {veil = Vector3(_way.x, _way.y, _veil if _veil <= 1 else 2 - _veil)})
	game.burst = 0.0 if calm else maxf(0, game.burst - dt * 2.2)
	hud.show_battery(game.energy, game.energy_max, game.would_pay() and int(time / .22) % 2 == 1)
	sound.follow(game, dt)
	render(time, 1 - pow(.9, dt * 60))

func play_fight(dt: float) -> void:
	fight.frame(dt)
	fight.burst = 0.0 if calm else maxf(0, fight.burst - dt * 2.2)
	arena.advance(dt)
	arena.beat = sound.heartbeat()
	hud.show_battery(ceili(fight.ink / 10), 10, fight.ink < 35 and int(time / .22) % 2 == 1)
	sound.follow_fight(fight, dt)
	var shown := [fight.wave, fight.to_come + fight.foes.size(), fight.pause > .5, fight.note, arena.ended()]
	shown.append(fight.fury >= Fight.FURY)
	for w in fight.panes: shown.append([w.slot, w.kind])
	if shown != _painted: _painted = shown; _repaint()
	if fight.taken > 0 and not _cheered: _cheered = true; hud.announce(Texts.PRIZES[fight.prize][0], Texts.PRIZES[fight.prize][1], 3.4)
	if fight.prize and fight.gone >= 1: _after_ambush(); return
	arena.send(scene, calm)
	arena.send_rifts([scene, post], game.s)
	for m: ShaderMaterial in [scene, post]:
		_send(m, {res = Vector2(view.size), lamp = fight.lamp, time = 0.0 if calm else time, burst = fight.burst * .5, night = fight.dusk})
	_send(post, {power = power, seed = 1.0 if calm else float(int(time * 12) % 97), flick = arena.glow() * _flicker(time) * arena.heart(calm), held = 0.0, evil = 1 - fight.dusk, gaze = arena.gaze()})

## Envoie l'état aux shaders. ease : vitesse des petites transitions, .1 à 60 images par seconde.
func render(t: float, ease_k: float) -> void:
	var s := game.s
	var fast := minf(1, ease_k * 2.5)
	var box := PackedVector4Array(); box.resize(8)
	var info := PackedVector4Array(); info.resize(8)
	var gives := PackedFloat32Array(); gives.resize(8)
	for i in s.wins.size():
		var b := s.wins[i]
		b.glow = lerpf(b.glow, 1.0 if (game.held if game.held >= 0 else game.hover) == i else 0.0, fast)
		box[i] = Vector4(b.x, b.y, b.w, b.h)
		info[i] = Vector4(b.t, i, b.glow, 2 if b.kind == "anti" else 0)
		gives[i] = 1.0 if b.light else 0.0
	var n := s.wins.size()
	if game.modal:
		box[n] = Vector4(Game.DLG.position.x, Game.DLG.position.y, Game.DLG.size.x, Game.DLG.size.y)
		info[n] = Vector4(.3, 5, 0, 0)
		gives[n] = -1.0
		n += 1
	var cel := PackedVector4Array(); cel.resize(4)
	for i in s.cells.size():
		cells_shown[i] = lerpf(cells_shown[i], 1.0 if Logic.lit(s, s.cells[i]) else 0.0, fast)
		cel[i] = Vector4(s.cells[i].x, s.cells[i].y, cells_shown[i], 0)
	var body := PackedVector2Array()
	for i in Game.TAIL: body.append(Vector2(game.tail_x[i], game.tail_y[i]))
	_drift = preload("res://arena.gd").blown(_drift, body, minf(.05, ease_k * .16))
	open_shown = lerpf(open_shown, 1.0 if s.open else 0.0, minf(1, ease_k * 1.2))

	# où ira-t-elle ? visible seulement quand on tient un objet
	var show_ghost := game.goal >= 0 and game.dragging and game.life > .9
	ghost.z = lerpf(ghost.z, 1.0 if show_ghost else 0.0, minf(1, ease_k * 1.5))
	if show_ghost:
		var g := Vector2(Logic.cell_x(game.goal), Logic.cell_y(game.goal))
		var k := 1.0 if ghost.z < .16 else minf(1, ease_k * 3)
		ghost.x = lerpf(ghost.x, g.x, k); ghost.y = lerpf(ghost.y, g.y, k)

	# elle regarde la lampe quand on touche à quelque chose, sinon où elle va
	var lamp := Vector2(s.lamp_x, s.lamp_y)
	var me := Vector2(game.x, game.y)
	var v := Vector2(game.vx, game.vy)
	look = look.lerp((lamp - me if game.dragging else v if v.length() > 20 else (game.door if game.door else s.nearest(game.x, game.y)).box.get_center() - me).normalized(), ease_k)
	var wink := 1.25 if game.hot or game.dragging else clampf(absf(fmod(t * .27 + .2 * sin(t * .4), 1) - .5) * 26, .08, 1)

	if game.reach != _reach_seen:
		_reach_seen = game.reach
		var px := PackedByteArray(); px.resize(Logic.NX * Logic.NY)
		for i in px.size(): if _reach_seen[i] >= 0: px[i] = 255
		_reach_image.update(Image.create_from_data(Logic.NX, Logic.NY, false, Image.FORMAT_R8, px))

	night_shown = lerpf(night_shown, 1.0 if s.night else 0.0, fast)
	if absf(night_shown - float(s.night)) < .004: night_shown = float(s.night)
	_peek = lerpf(_peek, 1.0 if s.can_night and game.hover == Game.LAMP and game.held < 0 and not game.done else 0.0, fast)
	if _peek < .01: _peek = 0.0
	facade.set_night(night_shown)
	facade.screen.accessibility_description = Texts.battery(game.energy, game.energy_max)

	var still := 0.0 if calm else t
	var ga := Vector4(s.start.position.x, s.start.position.y, s.start.size.x, s.start.size.y)
	var gate := PackedVector4Array(); gate.resize(4)
	var gate_k := PackedFloat32Array([-1, -1, -1, -1])
	for i in s.exits.size():
		var r := s.exits[i].box
		gate[i] = Vector4(r.position.x, r.position.y, r.size.x, r.size.y)
		gate_k[i] = open_shown if s.exits[i].found else -.5      # cachée : elle grésille parfois
	for i in s.shut.size():
		var r := s.shut[i]
		gate[s.exits.size() + i] = Vector4(r.position.x, r.position.y, r.size.x, r.size.y)
		gate_k[s.exits.size() + i] = 0.0
	for m: ShaderMaterial in [scene, post]:
		_send(m, {res = Vector2(view.size), lamp = lamp, time = still, burst = game.burst, ga = ga, gate = gate, gate_k = gate_k, night = night_shown})
	_send(scene, {gives = gives, peek = _peek, danger = maxf(0, 1 - game.life), wink = wink, gone = game.gone, alive = game.born,
		nb = n, box = box, info = info, nc = s.cells.size(), cel = cel, body = body, look = look, drift = _drift, ghost = ghost,
		scan = Vector3(game.scan_x, 1 if game.scan_on else 0, game.scan_p)})
	_send(post, {power = power, seed = 1.0 if calm else float(int(t * 12) % 97), flick = _flicker(t) * (1 - night_shown),
		held = 1.0 if (s.can_move_lamp or s.can_night) and (game.held == Game.LAMP or game.hover == Game.LAMP) else 0.0})

func _flicker(t: float) -> float: return 1.0 if calm else 1 + .025 * sin(t * 9) + .02 * sin(t * 23)

static func _send(m: ShaderMaterial, values: Dictionary) -> void:
	for k: String in values: m.set_shader_parameter(k, values[k])

# ---------- records ----------

## Un seul fichier : records par niveau ou par traversée, lieux et passages découverts, réglages.
func _load_records() -> Dictionary:
	if not FileAccess.file_exists(records_path): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(records_path))
	if not d is Dictionary: return {}
	for k: String in d:
		if k.is_valid_int(): game.records[int(k)] = int(d[k])
		elif k[0].is_valid_int(): game.records[k] = int(d[k])
	for i: String in d.get("seen", {}): game.seen[int(i)] = d.seen[i]
	game.secrets = d.get("secrets", {})
	game.items = d.get("items", {})
	return d

func _save_records() -> void:
	if records_path.is_empty(): return
	var f := FileAccess.open(records_path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(game.records.merged({seen = game.seen, secrets = game.secrets, items = game.items, full = facade.full, person = person, volume = facade.volume.value, threads = realm.world.memo() if realm.world else _kept.get("threads", {})})))
