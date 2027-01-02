extends Control
## Assemble le jeu : boucle, souris et clavier, envoi de l'état aux shaders, sauvegarde.
## Avant tout, Startup : l'écran éteint, le menu et l'installation. Puis quatre lieux : le bureau du début (Desktop), la grande carte (World), le colisée (Socket), et l'arène de la touche DEBUG
## (fight, sans world). Les trois premiers ont les mêmes règles ; chacun a son nœud d'affichage, une world_view, que realm désigne.

@onready var room: ColorRect = $Room
@onready var facade: Facade = $Facade
@onready var sound: Node = $Sound
@onready var atlas: SubViewport = $Atlas
@onready var desk: SubViewport = $Desk
@onready var view: SubViewport = $View
@onready var scene: ShaderMaterial = $View/Scene.material      # matière en service : _flat dans l'arène, _wide ailleurs
@onready var post: ShaderMaterial = $View/Post.material
@onready var arena: Node2D = $View/Arena
@onready var hud: Node2D = $View/Hud
@onready var startup: Startup = $View/Startup
@onready var realm: Node2D = $View/World

var records_path := "user://records.json"      # sauvegarde ; vide pendant les tests
var world: World = null                  # le lieu où elle est ; null dans l'arène de DEBUG
var fight: Fight = null                  # combat en cours
var calm := DisplayServer.accessibility_should_reduce_animation() == 1
var time := 0.0
var power := 0.0                         # allumage du tube
var quality := 1.0
var _slow := 0
var _last_pointer := Vector2.ZERO
var _point := Vector2(-1, -1)            # dernière place de la souris dans l'écran
var _down := false                       # bouton gauche tenu après un appel : elle suit la souris
var _painted := []                       # ce que montrent les fenêtres
var _shown := -1                          # l'image affichée quand elle plonge ; deux plus tard, la photo du bureau est prise, pour le voir de dessous
var _veil := 0.0                         # passage d'un lieu à l'autre : 0 à 1, le noir couvre l'écran ; 1 à 2, il se retire
var _next := Callable()                  # …et ce qui se passe dans le noir
var _flat: ShaderMaterial
var _wide: ShaderMaterial
var _woods: ShaderMaterial              # Thread Forest, par-dessus forest.gd
var away := false                        # la fenêtre du jeu n'est plus au premier plan
var _kept := {}                          # la sauvegarde telle qu'on l'a lue : ce qu'on n'y connaît plus y reste
var _tips: Array = []                    # bandeaux en attente
var crossing: Crossing                   # ce qu'il y a sous le bureau : dans la forêt, plantée d'avance
var _fresh := false                      # une partie neuve : sa forêt ne reprend pas la sauvegarde

func _ready() -> void:
	_kept = _load_records()
	_flat = scene
	_wide = ShaderMaterial.new()
	_wide.shader = preload("res://shaders/world.gdshader")
	_woods = ShaderMaterial.new(); _woods.shader = preload("res://shaders/forest.gdshader")
	for m: ShaderMaterial in [_flat, _wide, _woods]: _send(m, {atlas = atlas.get_texture(), desk = desk.get_texture()})
	hud.board = $Board.get_texture(); hud.bar = desk.get_texture()
	get_window().title = Texts.TITLE
	Strikes.warm()
	facade.build(view.get_texture())
	facade.pointer.connect(_on_pointer)
	facade.world.connect(show_map)
	facade.debug.connect(start_fight)
	facade.reset.connect(_reset)
	facade.power.connect(_power)
	startup.noise.connect(sound.play)
	startup.lit.connect(func() -> void: if _kept.get("full", false): set_full(true))
	startup.chosen.connect(_on_startup)
	startup.ended.connect(_installed)
	facade.volume_changed.connect(func(v: float) -> void: sound.volume = v; hud.volume = v; startup.volume = v; hud.queue_redraw())
	hud.chosen.connect(_on_chosen)
	resized.connect(_layout)
	facade.volume.value = _kept.get("volume", 70)
	_layout()
	Texts.player = _kept.get("name", "")
	if records_path: _turn_off()
	else: _resume()                      # les tests et les outils commencent sur le bureau

# ---------- avant le bureau ----------

func _turn_off() -> void: _before(startup.off)

## Le jeu s'efface derrière l'écran de démarrage. then : la page qu'on y ouvre.
func _before(then: Callable) -> void:
	if fight: _stop_fight()
	hud.close(); _tips.clear(); _next = Callable(); _veil = 0; _down = false
	startup.saved = Texts.WHERE[int(_kept.get("desk", {}).get("done", false))] if _kept.has("desk") or _kept.has("threads") or _kept.has("name") else ""
	startup.full = facade.full; startup.volume = facade.volume.value / 100
	hud.visible = false; $View/Scene.visible = false
	for v: Node2D in [arena, $View/World, $View/Desktop, $View/Socket]: v.visible = false
	$Forest.render_target_update_mode = SubViewport.UPDATE_DISABLED
	facade.set_fighting(false)
	_send(post, {gate_k = -1.0, evil = 0.0, iris = 0.0, cool = 0.0, gaze = Vector2.ZERO, zoom = Vector3(800, 450, 1), sun = 0.0, tilt = 0.0, flick = 0.0, burst = 0.0, lamp = Vector2(800, -4000)})
	then.call()

## La touche POWER éteint aussi : la partie est gardée comme quand on quitte.
func _power() -> void:
	if startup.state == Startup.OFF: startup.pointer("down", Vector2(-1, -1)); return
	if startup.state == Startup.POST and startup.t < 1: return      # un double clic ne le rééteint pas
	_save_records(); _turn_off()

## La partie d'avant reprend, même si une neuve était commencée : sa forêt vide s'en va avec elle.
func _resume() -> void:
	startup.close()
	if _fresh: _fresh = false; _cover(); $View/World.world = null
	if _kept.get("desk", {}).get("done", false): start_world()
	else: start_desk(); world.recall(_kept.get("desk", {}))

func _on_startup(what: StringName, value: float) -> void:
	match what:
		&"go": _through(_resume)
		&"new": _fresh = true; _dig(); startup.install()      # la seule attente du jeu, sous un clic qui s'y prête
		_: _on_chosen(what, value)
	startup.full = facade.full

## Elle est réveillée : la partie d'avant ne s'efface que maintenant. Le bureau apparaît autour d'elle.
func _installed(who: String) -> void:
	_kept.name = who if who else Texts.NOBODY; Texts.player = _kept.name
	new_game(); power = 1; world.born = 1

func play_startup(dt: float) -> void:
	if startup.state == Startup.OFF: power = 0
	elif calm: power = 1
	startup.advance(dt)
	if not startup.on(): return
	sound.follow_startup(startup.state, dt)
	facade.set_lit(power * .55, 1.0 if startup.state != Startup.OFF else .5 + .5 * sin(time * 3.4))
	facade.screen.mouse_default_cursor_shape = CURSOR_POINTING_HAND if startup.pointing() else CURSOR_ARROW
	_send(post, {time = 0.0 if calm else time})

## Une ligne de menu ou l'icône du plein écran.
func _on_chosen(what: StringName, value: float) -> void:
	match what:
		&"world": show_map()
		&"desk": _through(start_desk)
		&"threads": _through(start_world)
		&"debug": start_fight()
		&"full": set_full(not facade.full)
		&"volume": facade.volume.value = value * 100
		&"reset": _reset()
		&"new": _through(_before.bind(startup.install))
		&"quit": _save_records(); get_tree().quit()

func show_map() -> void:
	if startup.on() or _chasing(): return
	if world is Desktop: hud.announce(Texts.NO_MAP[0], Texts.NO_MAP[1], 2.6); return
	if world is Socket: hud.announce(Texts.NO_MAP_HERE[0], Texts.NO_MAP_HERE[1], 2.6); return
	if world: hud.show_map(hud.open != &"map")

## Plein écran : l'image remplit l'écran, le moniteur disparaît.
func set_full(on: bool) -> void:
	facade.full = on; hud.full = on
	room.visible = not on
	RenderingServer.set_default_clear_color(Color.BLACK if on else ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))
	hud.queue_redraw()
	get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_MAXIMIZED
	_layout()
	_save_records()

## Le noir couvre l'écran, on change de lieu, le noir se retire.
func _through(to: Callable) -> void:
	if _next: return
	if calm: to.call(); return
	_next = to; _veil = 0

func _reset() -> void:
	if startup.on():
		if startup.state != Startup.OFF: startup.menu()
	elif fight: fight.restart_wave()
	elif world: world.reset(); _painted = []

# ---------- les lieux ----------

func start_world() -> void: _enter($View/World, func() -> World: return World.new())
func start_desk() -> void:
	if crossing == null: _dig()
	_enter($View/Desktop, func() -> World: return Desktop.new())

## Derrière la porte de la forêt : la grille claque, et le Gatekeeper arrive.
func start_socket() -> void:
	var forest: World = $View/World.world
	_enter($View/Socket, func() -> World: return Socket.new(forest))
	var over := world.trip().beaten; var again := world.trip().duels > 0
	if over: realm.after()
	else: var grim := world.trip().grim(); world.trip().duels += 1; _begin_fight(); fight.duel(world, again, grim); realm.begin()
	$Pit/Draw.bowl = $Bowl
	for v: SubViewport in [$Pit, $PitIs]: v.get_node("Draw").lay(realm)
	if over: return
	var t := Texts.GUARDED_AGAIN if again else Texts.GUARDED
	hud.announce(t[0], t[1], 1.6 if again else 2.7)
	facade.say(t[0])
	if not again: _tips = [[Texts.WAKES[0], Texts.WAKES[1] % _keys(), 2.5]]

## Tout recommence : le bureau, puis une forêt neuve.
func new_game() -> void:
	_kept.erase("threads"); _kept.erase("desk"); _kept.erase("moves"); _kept.erase("arrived")
	if not _fresh: _cover(); _fresh = true
	for v: Node2D in [$View/World, $View/Desktop, $View/Socket]: if v != $View/World or crossing == null: v.world = null
	start_desk(); _fresh = false
	_save_records()

## La forêt se plante avant qu'on y tombe : sous le bureau, on la voit. Sans écran, rien de tout cela ne sert.
func _dig() -> void:
	_cover()
	if DisplayServer.get_name() == "headless": return
	var v: Node2D = $View/World; _make(v, World.new())
	$Forest.size = Vector2i($Forest.LOW) * Crossing.TIMES
	crossing = Crossing.new(); $Forest.add_child(crossing); crossing.build($Forest, v.corner(), v.world)
	$View/Desktop.crossing = crossing

func _cover() -> void:
	if crossing: crossing.leave(); crossing.queue_free(); crossing = null; $View/Desktop.crossing = null

func _enter(v: Node2D, make: Callable) -> void:
	if fight: _stop_fight()
	var kept: bool = v == $View/World
	if not kept: v.world = null              # le bureau et le colisée reprennent toujours du début
	if v.world == null:
		_make(v, make.call())
	if v.world.busy: v.world.rest()
	realm = v
	_set_world(v.world)
	realm.follow(0, Vector2.ZERO, true)
	power = 1.0 if calm or _next else 0.0
	_tips = []
	if kept: _cover(); realm.arrival = _arrival() if world.threshold and world.threshold.stage == 0 and world.pieces.is_empty() else null
	sound.enter_world()

func _make(v: Node2D, w: World) -> void:
	v.world = w
	w.noise.connect(_on_world_noise)
	w.spoken.connect(facade.say)
	w.told.connect(func(name: String, under: String, seconds: float) -> void: _tips.clear(); hud.announce(name, under % _keys() if "%s" in under else under, seconds))
	w.shake.connect(hud.shake)
	w.read.connect(func(id: String) -> void: hud.show_trace(id); facade.say(" ".join(Texts.page(id)[2])))
	w.ended.connect(_on_ended)
	if v == $View/World: _prepare(w, v)

func _arrival() -> Arrival:
	var a := Arrival.new(world, _kept.has("arrived"))
	a.cue.connect(func(name: String, under: String, seconds: float) -> void: hud.announce(name, under % _keys() if "%s" in under else under, seconds))
	a.said.connect(facade.say)
	a.done.connect(func(answer: String) -> void: _kept.arrived = answer; _save_records())
	return a

## La grande carte : ses combats, et son sol, peint une seule fois.
func _prepare(w: World, v: Node2D) -> void:
	w.spotted.connect(func() -> void: w.fights += 1; _hunt(Fight.HUNTS[mini(w.anger(), Fight.HUNTS.size() - 1)]))
	w.met.connect(_meet)
	w.slashed.connect(v.on_slash)
	w.uttered.connect(func(s: String) -> void: v.utter(s); facade.say(s))
	w.guarded.connect(_through.bind(start_socket))
	w.repaint.connect($Forest.refresh)
	w.stopped.connect(v.on_stop)
	w.jumped.connect(func() -> void: v.follow(0, Vector2.ZERO, true))
	w.recall({} if _fresh else _kept.get("threads", {}))
	v.forest = $Forest
	for b: SubViewport in [$Board, $BoardIs]: b.size = Vector2i((w.size / 3).ceil()); b.get_node("Draw").lay(w); b.render_target_update_mode = SubViewport.UPDATE_ONCE
	$Sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	for k: Array in [["board", $Board], ["board_is", $BoardIs], ["sheet", $Sheet]]: $Forest.paper.set_shader_parameter(k[0], k[1].get_texture())
	$Forest.lay(w)

## Le bureau s'achève dans la forêt ; la forêt, sur un dialogue.
func _on_ended() -> void:
	_tips.clear(); hud.announce("", "")
	if world is Desktop:                 # sans coupure : la chute finit sur la première image de la forêt, elle y est déjà posée
		_kept.desk = world.memo(); start_world(); world.burst = 0; world.born = 1; power = 1
		if realm.arrival: realm.arrival.t = Arrival.LAND
	else: world.burst = 1; _painted = []
	_save_records()

func _set_world(w: World) -> void:
	world = w; _down = false; _painted = []
	hud.close(); hud.announce("", ""); hud.visible = true; $View/Scene.visible = true; facade.set_lit(1, 1)
	for d: Node2D in [$Atlas/Draw, $Desk/Draw, hud]: d.world = w; d.fight = null
	for v: Node2D in [$View/World, $View/Desktop, $View/Socket]: v.visible = w != null and v == realm
	var ground := [$Pit, $PitIs] if w is Socket else [$Board, $BoardIs]
	_send(_wide, {board = ground[0].get_texture(), board_is = ground[1].get_texture()})
	$Forest.render_target_update_mode = SubViewport.UPDATE_ALWAYS if realm == $View/World and w else SubViewport.UPDATE_DISABLED
	arena.visible = w == null
	scene = _flat if w == null else _woods if realm == $View/World else _wide
	$View/Scene.material = scene
	atlas.size = Vector2i(2880, 2600) if w else Vector2i(2048, 2048)
	_send(post, {gate_k = -1.0, evil = 0.0, iris = 0.0, cool = 1.0 if w and w is not Desktop else 0.0, gaze = Vector2.ZERO, zoom = Vector3(800, 450, 1), sun = 0.0, tilt = 0.0})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	facade.set_fighting(w == null)
	if w: facade.set_night(0.0 if w is Desktop else .55)
	_layout(); _repaint()

func _on_world_noise(what: StringName) -> void:
	sound.play(what)
	if what == &"item" and world.pieces.size() == 1: $View/World.recall_answer(_kept.get("arrived", ""))
	if what in [&"save", &"item", &"secret", &"stop"]: _save_records()

func _keys() -> String:
	var keys := ""
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:      # les lettres du clavier du joueur : ZQSD en français
		var own := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_label_from_physical(k)
		keys += OS.get_keycode_string(own if own else k)
	return keys

# ---------- les combats ----------

func _new_fight(on: Node2D) -> void:
	fight = Fight.new(); on.hint = ""
	fight.noise.connect(sound.play)
	fight.spoken.connect(facade.say)
	fight.spark.connect(on.on_spark)
	fight.cue.connect(hud.announce)
	for d: Node2D in [on, $Atlas/Draw, $Desk/Draw, hud]: d.fight = fight
	_down = false; _painted = []

func _stop_fight() -> void:
	fight = null
	for d: Node2D in [arena, realm, $Atlas/Draw, $Desk/Draw, hud]: d.fight = null
	facade.set_fighting(false)

## La poursuite ne se coupe pas, et attend quand la fenêtre du jeu est quittée.
func _chasing() -> bool: return world is Desktop and world.phase in [Desktop.BEHIND, Desktop.CHASE]

## L'arène de DEBUG.
func start_fight() -> void:
	if startup.on() or _chasing(): return
	if world: _save_records()
	if fight: _stop_fight()
	_next = Callable(); _veil = 0
	_set_world(null)
	_new_fight(arena)
	$Atlas/Draw.help = Texts.fight_help(_keys())
	power = 1.0 if calm else 0.0
	sound.enter_fight()
	fight.start()

## L'œil l'a vue : le combat commence là où elle est, sans coupure.
func _hunt(plan: Array) -> void:
	_begin_fight()
	fight.hunt(world, plan)
	hud.announce(Texts.SEEN[0], Texts.FALLEN if world.fell else Texts.ANGRIER if world.riled else Texts.SEEN[1] if world.fights < 3 else "", 2.2); world.fell = false; world.riled = false
	_teach()
	facade.say(Texts.SEEN[0])

## La première Sentinelle, seule. Parer, puis frapper.
func _meet() -> void:
	_begin_fight()
	fight.meet(world)
	hud.announce(Texts.MET, "", 2.4); facade.say(Texts.MET)
	realm.hint = Texts.FIRST_BLOWS[0]
	fight.learned.connect(func(what: StringName) -> void: if what == &"block": fight.lesson = &"cut"; realm.hint = Texts.FIRST_BLOWS[1])

## Un geste par combat, écrit en bas de l'écran jusqu'à ce qu'elle le réussisse. Pas réussi en deux combats : on en propose un autre, puis on y revient.
func _teach() -> void:
	var told: Dictionary = _kept.get_or_add("moves", {}); var best := -1
	for i in Texts.LESSONS.size():
		var n: int = told.get(Texts.LESSONS[i][0], 0)
		if n >= 0 and (best < 0 or n / 2 < int(told.get(Texts.LESSONS[best][0], 0)) / 2): best = i
	if best < 0: return
	var id: String = Texts.LESSONS[best][0]; var how: String = Texts.LESSONS[best][1]
	told[id] = int(told.get(id, 0)) + 1; fight.lesson = id; realm.hint = how % _keys() if "%s" in how else how
	fight.learned.connect(func(what: StringName) -> void: told[String(what)] = -1; _save_records())

func _begin_fight() -> void:
	hud.close(); _tips.clear()
	_new_fight(realm)
	facade.set_fighting(true); facade.debug_key.latched = false

## Tombée dans le colisée : elle se retrouve devant la porte, libre d'y revenir ou d'aller chercher des process.
func _thrown_out() -> void:
	var shy := fight != null and fight.risks == 0      # il ne s'est jamais figé : c'est la règle qui lui manque, pas des process
	start_world(); _tips.clear()
	world.falls += 1
	hud.announce(Texts.THROWN[0], Texts.THROWN_SHY if shy else Texts.THROWN[1], 4.0)

func _end_hunt() -> void:
	var how := fight.outcome
	world.trip().time += fight.time
	if world is Socket and how == &"fell": _through(_thrown_out); return
	var had := world.traces.size()
	var lone := fight.lone
	world.resume(fight, how)
	_stop_fight(); facade.set_night(.55)
	if lone and how != &"fell": world.uttered.emit(Texts.TAKE_BACK); _save_records(); return
	if world is Socket: _save_records(); hud.announce(Texts.BOSS_DOWN[0], Texts.BOSS_DOWN[1], 4.0); return
	var t: Array = {won = Texts.BEATEN, hid = Texts.HID, fell = Texts.FELL}[how]
	hud.announce(t[0], t[1] if world.traces.size() == had else Texts.DROPPED, 2.8)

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
	if _next or _veil > 0:
		_veil += dt / (.45 if _next else .55)
		if _next and _veil >= 1: var to := _next; to.call(); _next = Callable(); _veil = 1.0001
		if _veil >= 2: _veil = 0
	if startup.visible: play_startup(dt)
	if startup.on(): pass
	elif world: play_world(dt)
	elif not hud.open and not away: play_fight(dt)      # les menus mettent tout en pause
	var over: bool = false if startup.on() else world.modal if world else arena.ended()
	_send(post, {res = Vector2(view.size), power = power, seed = 1.0 if calm else float(int(time * 12) % 97), veil = Vector3(1, 0, _veil if _veil <= 1 else 2 - _veil),
		pane = arena._vec(hud.DLG) if over and hud.open == &"" else Vector4.ZERO if startup.on() else hud.over_lamp()})      # rien ne passe par-dessus un dialogue

func play_world(dt: float) -> void:
	var mouse := facade.mouse_in_game()
	var still: bool = hud.open != &"" or _next.is_valid() or away and (fight != null or _chasing())
	hud.night = 0.0 if world is Desktop else .7
	if hud.idle() and _tips: var t: Array = _tips.pop_front(); hud.announce(t[0], t[1], t[2])
	if fight and not still:
		fight.steer = _steering(); fight.aim_at = realm.pointed(mouse)
		fight.guard = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		fight.frame(dt)
		fight.burst = 0.0 if calm else maxf(0, fight.burst - dt * 2.2)
		realm.advance(dt); realm.beat = sound.heartbeat()
		if fight.finished(): _end_hunt()
	elif still: world.grip = null        # un menu s'ouvre : lâché pendant ce temps, le bouton ne doit pas arrêter un programme au retour
	else:
		world.steer = _steering()
		if realm == $View/World: world.brace(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), realm.pointed(mouse), dt)
		if _point.y > World.TOP or world.held >= 0: world.move(realm.pointed(_point), _down)      # la carte défile sous une souris immobile
		if world is Desktop: world.hurry = _down or Input.is_key_pressed(KEY_SPACE)
		world.frame(dt)
		if realm == $View/World and realm.arrival: realm.arrival.frame(dt)
	hud.low = world is Desktop and world.phase == Desktop.CHASE      # le bandeau ne couvre pas l'œil
	if world is Desktop: _under_desk()
	if not still: realm.follow(dt, mouse); realm.step(dt)
	if fight and fight.dusk == 0: sound.follow_fight(fight, dt)
	else: sound.follow_world(world, dt)
	var z := world.here()
	if fight: _show_life()
	else: hud.show_battery(z.energy, z.energy_max, z.knot and world.held < 0 and world.hover >= 0 and world.zone_of[world.hover] > 0 and z.energy > 0 and int(time / .22) % 2 == 1)
	var shown := [world.modal, world.pieces.size(), world.found.size(), world.news()]
	if fight: shown.append_array([fight.to_come + fight.foes.size(), fight.lost > Fight.UNSEEN, fight.fury >= Fight.FURY, fight.won])
	if shown != _painted: _painted = shown; _repaint()
	realm.send_world(scene, calm)
	var torn := fight.burst * (.28 if fight.sealed else .5) if fight else 0.0 if calm else world.burst      # dans le colisée, mille yeux se brouilleraient à chaque coup
	if world is Desktop and realm.unseen: torn = 0      # la photo se prend nette
	_send(scene, {res = Vector2(view.size), time = 0.0 if calm else time, burst = torn})
	_send(post, {time = 0.0 if calm else time, burst = torn})
	realm.send_eye(post, _flicker(time) * (realm.heart(calm) if fight else 1.0))

## Le décor de dessous ne se calcule que lorsqu'on le voit. On y descend au clavier : le curseur s'efface.
func _under_desk() -> void:
	var w := world as Desktop; var deep := w.phase >= Desktop.BEHIND
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if deep and not hud.open and not away else Input.MOUSE_MODE_VISIBLE
	hud.night = .7 * smoothstep(.7, 1, w.depth)
	if crossing == null: return
	if not w.over: _shown = -1; realm.unseen = false
	elif _shown < 0: _shown = Engine.get_frames_drawn(); realm.unseen = true; crossing.restart()      # sans elle sur la photo : elle est déjà dessous
	elif realm.unseen and Engine.get_frames_drawn() > _shown + 1: realm.unseen = false; var i := view.get_texture().get_image(); i.generate_mipmaps(); crossing.picture(ImageTexture.create_from_image(i))
	if w.phase == Desktop.FALL and w.since > 0: w.land = $Forest.up($View/World.world.at)
	$Forest.render_target_update_mode = SubViewport.UPDATE_ALWAYS if deep or w.bin > 0 else SubViewport.UPDATE_DISABLED

func play_fight(dt: float) -> void:
	fight.steer = _steering()
	fight.aim_at = facade.mouse_in_game()
	fight.guard = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	fight.frame(dt)
	fight.burst = 0.0 if calm else maxf(0, fight.burst - dt * 2.2)
	arena.advance(dt)
	arena.beat = sound.heartbeat()
	hud.night = 0.0
	_show_life()
	sound.follow_fight(fight, dt)
	var shown := [fight.wave, fight.to_come + fight.foes.size(), fight.pause > .5, fight.note, arena.ended(), fight.fury >= Fight.FURY]
	for w in fight.panes: shown.append([w.slot, w.kind])
	if shown != _painted: _painted = shown; _repaint()
	arena.send(scene, calm)
	for m: ShaderMaterial in [scene, post]:
		_send(m, {res = Vector2(view.size), lamp = fight.lamp, time = 0.0 if calm else time, burst = fight.burst * .5, evil = 1.0,
			gate = arena._vec(fight.exit), gate_k = fight.opened if fight.won else -1.0})
	_send(post, {flick = arena.glow() * _flicker(time) * arena.heart(calm), gaze = arena.gaze()})

func _show_life() -> void: hud.show_battery(ceili(fight.ink / 10), roundi(fight.full / 10), fight.ink < 35 and int(time / .22) % 2 == 1)

func _flicker(t: float) -> float: return 1.0 if calm else 1 + .025 * sin(t * 9) + .02 * sin(t * 23)

static func _send(m: ShaderMaterial, values: Dictionary) -> void:
	for k: String in values: m.set_shader_parameter(k, values[k])

func _layout() -> void:
	var k := get_window().size.x / size.x
	facade.place((size - Facade.SIZE) / 2, k, size)
	var w := clampi(roundi(facade.screen.size.x * k * quality), 480, 2560)
	view.size = Vector2i(w, roundi(w * 9.0 / 16))

func _repaint() -> void:
	for v: SubViewport in [atlas, desk]:
		v.get_child(0).queue_redraw()
		v.render_target_update_mode = SubViewport.UPDATE_ONCE

# ---------- souris et clavier ----------

func _on_pointer(kind: String, p: Vector2) -> void:
	_point = p if kind != "out" else Vector2(-1, -1)
	if startup.on(): if not _next: startup.pointer(kind, _point)
	if startup.on(): return
	if kind == "up":
		_down = false
		if fight: fight.release()        # même au-dessus d'un menu : sinon elle chargerait toute seule
	if (world == null or world.held < 0) and hud.takes(kind, p):
		facade.screen.mouse_default_cursor_shape = CURSOR_POINTING_HAND if hud.over_something() else CURSOR_ARROW
		return
	if _next: return
	if world and not fight: _on_world_pointer(kind, realm.pointed(p), p); return
	facade.screen.mouse_default_cursor_shape = CURSOR_CROSS
	if kind != "down": return
	if not fight.won: fight.slash()
	elif not world and arena.ended() and hud.BUTTON.has_point(p): fight.start()

func _on_world_pointer(kind: String, p: Vector2, on_screen: Vector2) -> void:
	match kind:
		"down":
			if realm == $View/World and realm.choice_at(on_screen) >= 0: realm.arrival.choose(realm.choice_at(on_screen))
			elif not world.modal: _down = true; world.press(p)
			elif hud.BUTTON.has_point(on_screen): _again()
		"up": _down = false; world.release()
		"out": if world.held < 0: world.hover = -1
		"move":
			world.move(p, _down)
			if world.dragging: sound.rub(p.distance_to(_last_pointer))
			_last_pointer = p
	var c := CURSOR_ARROW
	if world.refused(): c = CURSOR_FORBIDDEN
	elif world.held >= 0 or world.hover >= 0 and world.reachable(world.hover): c = CURSOR_MOVE
	elif realm == $View/World and realm.choice_at(on_screen) >= 0 or world.pointing(p) or world.modal and hud.BUTTON.has_point(on_screen): c = CURSOR_POINTING_HAND
	facade.screen.mouse_default_cursor_shape = c

## Le dialogue de fin : la forêt recommence.
func _again() -> void:
	world.trip().begin(); _save_records()
	if world is Socket: _through(start_world)
	else: realm.follow(0, Vector2.ZERO, true)

func _unhandled_key_input(e: InputEvent) -> void:
	if startup.on():
		if not e.is_pressed(): return
		if e.keycode == KEY_F11 and startup.state != Startup.OFF:
			if not e.is_echo(): set_full(not facade.full); startup.full = facade.full
		elif not _next: startup.key(e)
		return
	if not e.is_pressed() or e.is_echo() or hud.key(e.keycode): return
	if hud.open and e.keycode in [KEY_R, KEY_SPACE, KEY_E, KEY_ENTER, KEY_KP_ENTER]: return
	match e.keycode:
		KEY_R when not fight: _reset()   # à côté de E : en plein combat, une faute de frappe recommençait tout. La touche RESET du moniteur marche toujours
		KEY_M: facade.volume.value = 0 if sound.volume > 0 else 70
		KEY_F11: set_full(not facade.full)
		KEY_ESCAPE when facade.full: set_full(false)
		KEY_SPACE when fight: fight.rush()
		KEY_SPACE when world is Desktop: world.lunge()
		KEY_E when fight: fight.unleash()
		KEY_ENTER, KEY_KP_ENTER when world: if world.modal: _again()      # pas ESPACE : on le martèle pendant le combat, et tout serait effacé
		KEY_ENTER, KEY_KP_ENTER when fight: if arena.ended(): fight.start()

## Le joueur est parti dans une autre fenêtre : le combat l'attend.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN: away = false
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: away = true; if fight: fight.release()

func _input(e: InputEvent) -> void:       # avant l'interface de Godot, pour qui Tab change de bouton
	if e is InputEventKey and e.keycode == KEY_TAB and e.pressed and not e.echo: show_map(); get_viewport().set_input_as_handled()

func _steering() -> Vector2:             # positions physiques des touches : WASD, donc ZQSD en AZERTY, ou les flèches
	var on := func(a: int, b: int) -> int: return int(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))
	return Vector2(on.call(KEY_D, KEY_RIGHT) - on.call(KEY_A, KEY_LEFT), on.call(KEY_S, KEY_DOWN) - on.call(KEY_W, KEY_UP))

# ---------- sauvegarde ----------

func _load_records() -> Dictionary:
	if not FileAccess.file_exists(records_path): return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(records_path))
	return d if d is Dictionary else {}

## Ce que le jeu ne connaît plus (records des anciens niveaux) est réécrit tel quel.
func _save_records() -> void:
	_kept.full = facade.full; _kept.volume = facade.volume.value
	var desk: World = $View/Desktop.world
	if desk and not _kept.get("desk", {}).get("done", false): _kept.desk = desk.memo()
	if world and world is not Desktop: _kept.threads = world.trip().memo()
	if records_path.is_empty(): return
	var f := FileAccess.open(records_path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_kept))
