class_name Facade extends Control
## Le moniteur : coque, écran, touches, volume. Dimensions de référence 1420 x 898, mises à l'échelle par la fenêtre.

signal pointer(kind: String, pos: Vector2)   # "down", "move", "up", en coordonnées du jeu
signal world
signal debug
signal reset
signal power
signal volume_changed(v: float)

const FONT := preload("res://fonts/Michroma.woff2")
const SIZE := Vector2(1420, 898)
const HOLLOW := Rect2(18, 16, 1384, 814.118)
const MARGIN := 130.0
const DAY := Vector3(1, .604, .333)       # lueur de l'écran sur le plastique, le jour

var world_key: Key
var debug_key: Key
var full := false                        # plein écran : le moniteur disparaît, l'écran prend toute la place
var fighting := false
var screen: TextureRect
var volume: HSlider
var reset_key: Key
var power_key: Key
var _led: ColorRect
var _case: ColorRect
var _spoken: Label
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

func build(picture: Texture2D) -> void:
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
	var x := 48 + brand.get_minimum_size().x + 22
	world_key = _key(Texts.WORLD, x, world)
	debug_key = _key(Texts.DEBUG, x + world_key.size.x + 12, debug)

	var led := Control.new()
	led.position = Vector2(SIZE.x - 48 - 9, y + 17.5)
	led.size = Vector2(9, 9)
	add_child(led)
	_led = part(led, 3)
	power_key = _key(Texts.POWER, 0, power)
	power_key.position.x = led.position.x - 12 - power_key.size.x
	reset_key = _key(Texts.RESET, 0, reset)
	reset_key.position.x = power_key.position.x - 12 - reset_key.size.x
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

func _key(label: String, x: float, does: Signal) -> Key:
	var k := Key.new(label, FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 26)
	k.position = Vector2(x, HOLLOW.end.y + 6)
	k.accessibility_name = label
	k.pressed.connect(does.emit)
	add_child(k)
	return k

## k : pixels réels par unité. L'écran est calé sur des pixels entiers, sinon les lignes de balayage bavent.
func place(origin: Vector2, k: float, room: Vector2) -> void:
	for c in get_children(): if c is CanvasItem and c != screen: c.visible = not full
	if full:
		position = Vector2.ZERO
		var side := minf(room.x, room.y * 16 / 9)
		screen.size = (Vector2(side, side * 9 / 16) * k).round() / k
		screen.position = ((room - screen.size) / 2 * k).round() / k
		return
	position = (origin * k).round() / k
	var a := HOLLOW.position + HOLLOW.size * Vector2(50.0 / 1700, .05)
	var w := HOLLOW.size.x * 1600 / 1700
	screen.position = ((position + a) * k).round() / k - position
	screen.size = Vector2(roundf(w * k), roundf(w * k * 9 / 16)) / k

func say(t: String) -> void: _spoken.text = t

## En combat, les touches ne prennent plus le clavier : espace et les flèches servent à MODE 4.
func set_fighting(on: bool) -> void:
	fighting = on; _night = 0.0
	debug_key.latched = on
	_case.material.set_shader_parameter("spill", Vector3(1, .16, .10) if on else DAY)
	get_viewport().gui_release_focus()
	for c: Control in [world_key, debug_key, reset_key, power_key, volume]: c.focus_mode = FOCUS_NONE if on else FOCUS_ALL
	screen.mouse_default_cursor_shape = CURSOR_CROSS if on else CURSOR_ARROW

## Avant le bureau : la lueur de l'écran (0, éteint), et le voyant (1, allumé), qui bat pour qu'on appuie.
func set_lit(glow: float, led: float) -> void:
	_night = -1
	_case.material.set_shader_parameter("spill", DAY * Vector3(.9, .8, 1.1) * glow)
	_led.material.set_shader_parameter("value", 1 - led)

## k : 0 le jour, 1 la nuit. La lueur de l'écran sur le plastique suit.
func set_night(k: float) -> void:
	if k == _night: return
	_night = k
	_case.material.set_shader_parameter("spill", DAY.lerp(Vector3(.30, .46, .95), k))

## Le verre est bombé : on redresse le pointeur.
func _to_game(p: Vector2) -> Vector2:
	var s := p / screen.size * 2 - Vector2.ONE
	return (s * (Vector2.ONE + Vector2(.032 * s.y * s.y, .055 * s.x * s.x)) * .5 + Vector2(.5, .5)) * Vector2(1600, 900)

func mouse_in_game() -> Vector2: return _to_game(screen.get_local_mouse_position())

func _on_screen_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: pointer.emit("move", _to_game(e.position))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: pointer.emit("down" if e.pressed else "up", _to_game(e.position))
