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

var records_path := "user://records.json"      # vide pendant les tests
var game := Game.new()
var calm := DisplayServer.accessibility_should_reduce_animation() == 1
var time := 0.0
var power := 0.0                         # allumage du tube
var quality := 1.0
var look := Vector2.ZERO
var ghost := Vector3.ZERO
var open_shown := 0.0
var cells_shown := PackedFloat32Array([1, 1, 1, 1])
var _slow := 0
var _last_pointer := Vector2.ZERO
var _reach_image: ImageTexture
var _reach_seen := PackedInt32Array()

func _ready() -> void:
	_load_records()
	get_window().title = Texts.NAME
	$Atlas/Draw.game = game
	$Desk/Draw.game = game
	_reach_image = ImageTexture.create_from_image(Image.create_empty(Logic.NX, Logic.NY, false, Image.FORMAT_R8))
	scene.set_shader_parameter("atlas", atlas.get_texture())
	scene.set_shader_parameter("desk", desk.get_texture())
	scene.set_shader_parameter("reach", _reach_image)
	facade.build(game.levels.size(), view.get_texture())
	facade.pointer.connect(_on_pointer)
	facade.level_chosen.connect(start)
	facade.reset.connect(func() -> void: start(game.level))
	facade.volume_changed.connect(func(v: float) -> void: sound.volume = v)
	game.noise.connect(sound.play)
	game.redraw.connect(_repaint)
	game.spoken.connect(facade.say)
	game.shake.connect(facade.shake)
	game.score_changed.connect(_on_score)
	resized.connect(_layout)
	_layout()
	start(0)

func start(i: int) -> void:
	power = 1.0 if calm else 0.0
	open_shown = 0; ghost.z = 0; cells_shown.fill(1)
	game.start(i)

func _layout() -> void:
	var k := get_window().size.x / size.x
	facade.place((size - Facade.SIZE) / 2, k)
	var w := clampi(roundi(facade.screen.size.x * k * quality), 480, 1920)
	view.size = Vector2i(w, roundi(w * 9.0 / 16))

func _repaint() -> void:
	if game.modal: get_viewport().gui_release_focus()
	for v: SubViewport in [atlas, desk]:
		v.get_child(0).queue_redraw()
		v.render_target_update_mode = SubViewport.UPDATE_ONCE

func _on_score() -> void:
	facade.show_score(game)
	if game.done: _save_records()

# ---------- souris et clavier ----------

func _on_pointer(kind: String, p: Vector2) -> void:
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
	elif game.held >= 0 or game.hover >= 0: c = CURSOR_MOVE
	elif game.on_next_button(p.x, p.y): c = CURSOR_POINTING_HAND
	facade.screen.mouse_default_cursor_shape = c

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	match e.keycode:
		KEY_R: start(game.level)
		KEY_M: facade.volume.value = 0 if sound.volume > 0 else 70
		KEY_F11:
			var full := get_window().mode == Window.MODE_FULLSCREEN
			get_window().mode = Window.MODE_MAXIMIZED if full else Window.MODE_FULLSCREEN
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if game.modal: start((game.level + 1) % game.levels.size())

# ---------- boucle ----------

func _process(delta: float) -> void:
	time += delta
	if delta > .03:                      # machine trop lente : l'image perd un peu de finesse, une seule fois
		_slow += 1
		if _slow > 40 and quality > .9: quality = .8; _layout()
	else: _slow = maxi(0, _slow - 1)
	var dt := minf(.05, delta)
	game.frame(dt)
	game.burst = 0.0 if calm else maxf(0, game.burst - dt * 2.2)
	power = minf(1, power + dt * 1.5)
	facade.show_battery(game.energy, game.energy_max, game.would_pay() and int(time / .22) % 2 == 1)
	sound.follow(game, dt)
	render(time, 1 - pow(.9, dt * 60))

## Envoie l'état aux shaders. ease : vitesse des petites transitions, .1 à 60 images par seconde.
func render(t: float, ease_k: float) -> void:
	var s := game.s
	var fast := minf(1, ease_k * 2.5)
	var box := PackedVector4Array(); box.resize(8)
	var info := PackedVector4Array(); info.resize(8)
	for i in s.wins.size():
		var b := s.wins[i]
		b.glow = lerpf(b.glow, 1.0 if (game.held if game.held >= 0 else game.hover) == i else 0.0, fast)
		box[i] = Vector4(b.x, b.y, b.w, b.h)
		info[i] = Vector4(b.t, i, b.glow, 2 if b.kind == "anti" else 0)
	var n := s.wins.size()
	if game.modal:
		box[n] = Vector4(Game.DLG.position.x, Game.DLG.position.y, Game.DLG.size.x, Game.DLG.size.y)
		info[n] = Vector4(.3, 5, 0, 0)
		n += 1
	var cel := PackedVector4Array(); cel.resize(4)
	for i in s.cells.size():
		cells_shown[i] = lerpf(cells_shown[i], 1.0 if Logic.lit(s, s.cells[i]) else 0.0, fast)
		cel[i] = Vector4(s.cells[i].x, s.cells[i].y, cells_shown[i], 0)
	var body := PackedVector2Array()
	for i in Game.TAIL: body.append(Vector2(game.tail_x[i], game.tail_y[i]))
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
	look = look.lerp((lamp - me if game.dragging else v if v.length() > 20 else s.exit.get_center() - me).normalized(), ease_k)
	var wink := 1.25 if game.hot or game.dragging else clampf(absf(fmod(t * .27 + .2 * sin(t * .4), 1) - .5) * 26, .08, 1)

	if game.reach != _reach_seen:
		_reach_seen = game.reach
		var px := PackedByteArray(); px.resize(Logic.NX * Logic.NY)
		for i in px.size(): if _reach_seen[i] >= 0: px[i] = 255
		_reach_image.update(Image.create_from_data(Logic.NX, Logic.NY, false, Image.FORMAT_R8, px))

	var still := 0.0 if calm else t
	var ga := Vector4(s.start.position.x, s.start.position.y, s.start.size.x, s.start.size.y)
	var gb := Vector4(s.exit.position.x, s.exit.position.y, s.exit.size.x, s.exit.size.y)
	for m: ShaderMaterial in [scene, post]:
		_send(m, {res = Vector2(view.size), lamp = lamp, time = still, burst = game.burst, ga = ga, gb = gb})
	_send(scene, {danger = maxf(0, 1 - game.life), wink = wink, gone = game.gone, openk = open_shown, alive = game.born,
		nb = n, box = box, info = info, nc = s.cells.size(), cel = cel, body = body, look = look, ghost = ghost,
		scan = Vector3(game.scan_x, 1 if game.scan_on else 0, game.scan_p)})
	_send(post, {power = power, seed = 1.0 if calm else float(int(t * 12) % 97), flick = 1.0 if calm else 1 + .025 * sin(t * 9) + .02 * sin(t * 23),
		held = 1.0 if s.can_move_lamp and (game.held == Game.LAMP or game.hover == Game.LAMP) else 0.0})

static func _send(m: ShaderMaterial, values: Dictionary) -> void:
	for k: String in values: m.set_shader_parameter(k, values[k])

# ---------- records ----------

func _load_records() -> void:
	if not FileAccess.file_exists(records_path): return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(records_path))
	if d is Dictionary:
		for k: String in d: game.records[int(k)] = int(d[k])

func _save_records() -> void:
	if records_path.is_empty(): return
	var f := FileAccess.open(records_path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(game.records))
