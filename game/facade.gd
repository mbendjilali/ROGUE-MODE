class_name Facade extends Control
## Le moniteur : coque, écran, touches, batterie, volume. Dimensions de référence 1420 x 898, mises à l'échelle par la fenêtre.

signal pointer(kind: String, pos: Vector2)   # "down", "move", "up", en coordonnées du jeu
signal level_chosen(i: int)
signal fight_chosen
signal reset
signal volume_changed(v: float)

const FONT := preload("res://fonts/Michroma.woff2")
const SIZE := Vector2(1420, 898)
const HOLLOW := Rect2(18, 16, 1384, 814.118)
const MARGIN := 130.0

var keys: Array[Key] = []
var fight_key: Key
var fighting := false
var screen: TextureRect
var volume: HSlider
var reset_key: Key
var _case: ColorRect
var _spoken: Label
var _gauge: Control
var _battery: Control
var _cells := 0
var _full := 0
var _blink := false
var _night := 0.0

## Fond dessiné par part.gdshader derrière un élément du bandeau.
static func part(on: Control, kind: int, radius := 4.0) -> ColorRect:
	var r := ColorRect.new()
	r.material = ShaderMaterial.new()
	r.material.shader = preload("res://shaders/part.gdshader")
	r.material.set_shader_parameter("kind", kind)
	r.material.set_shader_parameter("radius", radius)
	r.show_behind_parent = true
	r.mouse_filter = MOUSE_FILTER_IGNORE
	on.add_child(r)
	var fit := func() -> void:
		r.position = Vector2(-16, -16)
		r.size = on.size + Vector2(32, 32)
		r.material.set_shader_parameter("size", on.size)
	on.resized.connect(fit)
	fit.call()
	return r

func build(levels: int, picture: Texture2D) -> void:
	size = SIZE
	_case = ColorRect.new()
	_case.material = ShaderMaterial.new()
	_case.material.shader = preload("res://shaders/case.gdshader")
	_case.material.set_shader_parameter("size", SIZE)
	_case.material.set_shader_parameter("margin", MARGIN)
	_case.material.set_shader_parameter("hollow", Vector4(HOLLOW.position.x, HOLLOW.position.y, HOLLOW.size.x, HOLLOW.size.y))
	_case.position = -Vector2(MARGIN, MARGIN)
	_case.size = SIZE + 2 * Vector2(MARGIN, MARGIN)
	_case.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_case)

	screen = TextureRect.new()
	screen.texture = picture
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.material = ShaderMaterial.new()
	screen.material.shader = preload("res://shaders/glass.gdshader")
	screen.mouse_filter = MOUSE_FILTER_STOP
	screen.accessibility_name = Texts.SCREEN
	screen.gui_input.connect(_on_screen_input)
	screen.mouse_exited.connect(func() -> void: pointer.emit("out", Vector2.ZERO))
	add_child(screen)

	var y := HOLLOW.end.y + 6
	var brand := Label.new()
	brand.text = Texts.NAME + " " + Texts.YEAR
	brand.add_theme_font_override("font", FONT)
	brand.add_theme_font_size_override("font_size", 14)
	brand.add_theme_color_override("font_color", Color("#2b2420"))
	brand.add_theme_color_override("font_shadow_color", Color("#cfc4b680"))
	brand.add_theme_constant_override("shadow_offset_x", 0)
	brand.add_theme_constant_override("shadow_offset_y", 1)
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand.position = Vector2(48, y)
	brand.size.y = 44
	add_child(brand)
	var x := 48 + brand.get_minimum_size().x + 18
	for i in levels:
		var k := Key.new(str(i + 1), 44)
		k.position = Vector2(x, y)
		k.lamp = 0
		k.pressed.connect(level_chosen.emit.bind(i))
		add_child(k)
		keys.append(k)
		x += 56
	fight_key = Key.new(Texts.FIGHT, FONT.get_string_size(Texts.FIGHT, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26)
	fight_key.position = Vector2(x + 8, y)
	fight_key.accessibility_name = Texts.FIGHT
	fight_key.pressed.connect(fight_chosen.emit)
	add_child(fight_key)

	_gauge = Control.new()
	_gauge.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_gauge)
	part(_gauge, 1, 5)
	_battery = Control.new()
	_battery.mouse_filter = MOUSE_FILTER_IGNORE
	_battery.draw.connect(_draw_battery)
	_gauge.add_child(_battery)

	var led := Control.new()
	led.position = Vector2(SIZE.x - 48 - 9, y + 17.5)
	led.size = Vector2(9, 9)
	add_child(led)
	part(led, 3)
	reset_key = Key.new(Texts.RESET, FONT.get_string_size(Texts.RESET, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26)
	reset_key.position = Vector2(led.position.x - 12 - reset_key.size.x, y)
	reset_key.accessibility_name = Texts.RESET
	reset_key.pressed.connect(reset.emit)
	add_child(reset_key)
	volume = HSlider.new()
	volume.size = Vector2(104, 44)
	volume.position = Vector2(reset_key.position.x - 12 - 104, y)
	volume.accessibility_name = Texts.VOLUME
	volume.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var none := ImageTexture.create_from_image(Image.create_empty(5, 44, false, Image.FORMAT_RGBA8))
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]: volume.add_theme_icon_override(n, none)
	for n in ["slider", "grabber_area", "grabber_area_highlight"]: volume.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	add_child(volume)
	var wheel := part(volume, 2, 5)
	volume.value_changed.connect(func(v: float) -> void:
		wheel.material.set_shader_parameter("value", v / 100)
		volume_changed.emit(v / 100))
	volume.value = 70

	_spoken = Label.new()                # invisible, pour les lecteurs d'écran
	_spoken.modulate.a = 0
	_spoken.mouse_filter = MOUSE_FILTER_IGNORE
	_spoken.accessibility_live = AccessibilityServer.LIVE_POLITE
	add_child(_spoken)

## k : pixels réels par unité. L'écran est calé sur des pixels entiers, sinon les lignes de balayage bavent.
func place(origin: Vector2, k: float) -> void:
	position = (origin * k).round() / k
	var a := HOLLOW.position + HOLLOW.size * Vector2(50.0 / 1700, .05)
	var w := HOLLOW.size.x * 1600 / 1700
	screen.position = ((position + a) * k).round() / k - position
	screen.size = Vector2(roundf(w * k), roundf(w * k * 9 / 16)) / k

func say(t: String) -> void: _spoken.text = t

func show_score(game: Game) -> void:
	for i in keys.size():
		keys[i].latched = i == game.level and not fighting
		keys[i].lamp = 2 if game.has_medal(i) else 1 if game.records.has(i) else 0
		keys[i].accessibility_name = Texts.level_name(i, game.records.get(i, 0), game.has_medal(i))
		keys[i].queue_redraw()
	if not fighting: show_battery(game.energy, game.energy_max, false)

## En combat, les touches ne prennent plus le clavier : espace et les flèches servent à MIA.
func set_fighting(on: bool) -> void:
	fighting = on; _night = 0.0
	fight_key.latched = on
	_case.material.set_shader_parameter("spill", Vector3(1, .16, .10) if on else Vector3(1, .604, .333))
	get_viewport().gui_release_focus()
	for c: Control in keys + [fight_key, reset_key, volume]: c.focus_mode = FOCUS_NONE if on else FOCUS_ALL
	screen.mouse_default_cursor_shape = CURSOR_CROSS if on else CURSOR_ARROW

## k : 0 le jour, 1 la nuit. La lueur de l'écran sur le plastique suit.
func set_night(k: float) -> void:
	if k == _night: return
	_night = k
	_case.material.set_shader_parameter("spill", Vector3(1, .604, .333).lerp(Vector3(.30, .46, .95), k))

## blink : la prochaine barre dépensée clignote.
func show_battery(cells: int, full: int, blink: bool) -> void:
	if cells == _cells and full == _full and blink == _blink: return
	_cells = cells; _full = full; _blink = blink
	const U := 26.0 / 15
	_battery.size = Vector2((full * 6 + 7) * U, 26)
	_gauge.size = Vector2(_battery.size.x + 22, 44)
	_gauge.position = Vector2((fight_key.position.x + fight_key.size.x + volume.position.x - _gauge.size.x) / 2, HOLLOW.end.y + 6)
	_battery.position = (_gauge.size - _battery.size) / 2
	_gauge.accessibility_name = Texts.battery(cells, full)
	_battery.queue_redraw()

func _draw_battery() -> void:
	const U := 26.0 / 15
	var w := _full * 6 + 7
	var r := func(x: float, y: float, a: float, b: float, c: Color) -> void: _battery.draw_rect(Rect2(x * U, y * U, a * U, b * U), c)
	for g in 4: _battery.draw_rect(Rect2(Vector2.ZERO, _battery.size).grow(6 - g * 1.5), Color(1, .54, .24, .035))
	var paper := Color("#f2e6dc")
	r.call(1, 0, w - 4, 1, paper); r.call(1, 14, w - 4, 1, paper); r.call(0, 1, 1, 13, paper)
	r.call(w - 3, 1, 1, 13, paper); r.call(w - 2, 4, 2, 7, paper)
	var left := float(_cells) / maxi(1, _full)
	for i in _full:
		var c := Color("#38202f") if i >= _cells else Color("#86b84a") if left > .6 else Color("#efa531") if left > .34 else Color("#d8402c")
		if _blink and i == _cells - 1: c = paper
		r.call(2 + i * 6, 2, 5, 11, c)
		if i < _cells: r.call(2 + i * 6, 2, 5, 2, Color(1, 1, 1, .25))

func shake() -> void:
	var x := (_gauge.size.x - _battery.size.x) / 2
	var t := create_tween().set_loops(2)
	for d in [-5, 5, 0]: t.tween_property(_battery, "position:x", x + d, .1)

## Le verre est bombé : on redresse le pointeur.
func _to_game(p: Vector2) -> Vector2:
	var s := p / screen.size * 2 - Vector2.ONE
	return (s * (Vector2.ONE + Vector2(.032 * s.y * s.y, .055 * s.x * s.x)) * .5 + Vector2(.5, .5)) * Vector2(1600, 900)

func mouse_in_game() -> Vector2: return _to_game(screen.get_local_mouse_position())

func _on_screen_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: pointer.emit("move", _to_game(e.position))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: pointer.emit("down" if e.pressed else "up", _to_game(e.position))
