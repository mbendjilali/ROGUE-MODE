extends Control
## « Voir les profondeurs » : chaque lieu du monde, dans le moteur du jeu. Rien à y faire que regarder : aucune règle, aucune sauvegarde.
## Une image de 536 x 302 points montre le décor en volume (relief.gdshader) ; screen.gdshader la pose à l'écran avec MODE 4 ; puis
## le verre du moniteur, celui du jeu (post.gdshader).

const PLACES: Array[String] = ["forest", "city", "west", "leak", "mine", "boot", "home", "port"]
const LOW := Vector2i(536, 302)
const Over := preload("res://depths/over.gd")

var place: DepthPlace
var at := 0
var cam := Vector2.ZERO
var time := 0.0
var pointer := Vector2(800, 450)
var still := false                         # pour les photos : le film avance à la main
var _base := Vector2.ZERO
var _gone := 0.0                           # le noir entre deux lieux
var _next := -1
var _pix: SubViewport
var _eye: Camera3D
var _ink: SubViewport
var _view: SubViewport
var _scene: ShaderMaterial
var _post: ShaderMaterial
var over: Node2D
var _shown: TextureRect
var _tail: Array[Vector2] = []

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK); get_window().title = "ROGUE/MODE"
	_pix = SubViewport.new(); _pix.size = LOW; _pix.own_world_3d = true; _pix.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_pix)
	_eye = Camera3D.new(); _eye.environment = Environment.new(); _eye.environment.background_mode = Environment.BG_COLOR; _pix.add_child(_eye)
	_ink = SubViewport.new(); _ink.disable_3d = true; _ink.size = Vector2i(DepthPaint.HALF.x * 2, DepthPaint.HALF.y); _ink.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_ink)
	_view = SubViewport.new(); _view.disable_3d = true; _view.size_2d_override = Vector2i(1600, 900); _view.size_2d_override_stretch = true; _view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_view)
	_scene = ShaderMaterial.new(); _scene.shader = preload("res://depths/screen.gdshader"); _post = ShaderMaterial.new(); _post.shader = preload("res://shaders/post.gdshader")
	for m: ShaderMaterial in [_scene, null, _post]:
		if m == null: over = Over.new(); _view.add_child(over); continue
		var r := ColorRect.new(); r.material = m; r.size = Vector2(1600, 900); _view.add_child(r)
	_scene.set_shader_parameter("relief", _pix.get_texture()); _scene.set_shader_parameter("low", Vector2(LOW))
	for k: Array in [["power", 1.0], ["evil", 0.0], ["iris", 1.0], ["cool", 1.0], ["flick", 0.0], ["burst", 0.0], ["gate_k", -1.0], ["lamp", Vector2(-9000, -9000)]]: _post.set_shader_parameter(k[0], k[1])
	_shown = TextureRect.new(); _shown.texture = _view.get_texture(); _shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(_shown)
	resized.connect(_layout); _layout(); enter(at)

func _layout() -> void:
	var real := Vector2(get_window().size); var s := minf(real.x / 1600, real.y / 900); var fit := (Vector2(1600, 900) * s).floor()
	_view.size = Vector2i(fit); var one := size / real      # l'image est calée sur les vrais pixels, sinon le balayage bave
	_shown.size = fit * one; _shown.position = ((real - fit) / 2).floor() * one
	_post.set_shader_parameter("res", fit)

func enter(i: int) -> void:
	at = i; time = 0
	if place and place.root: place.root.queue_free()
	for c in _ink.get_children(): c.queue_free()
	place = load("res://depths/%s.gd" % PLACES[i]).new()
	place.paint = DepthPaint.new(); place.root = Node3D.new(); _ink.add_child(place.paint); _pix.add_child(place.root)
	place.solid = ShaderMaterial.new(); place.solid.shader = preload("res://depths/relief.gdshader"); place.light = ShaderMaterial.new(); place.light.shader = preload("res://depths/glow.gdshader")
	place.solid.set_shader_parameter("atlas", _ink.get_texture()); place.solid.set_shader_parameter("half_size", Vector2(DepthPaint.HALF))
	place.basics(); place.tiles(); place.build(); place.done()
	place.paint.queue_redraw(); _ink.render_target_update_mode = SubViewport.UPDATE_ONCE
	_base = place.start; cam = _base; _tail.clear(); over.place = place; over.number = i + 1; over.of = PLACES.size()
	_scene.set_shader_parameter("air", 0); for k: String in ["air_tint", "grade_low", "grade_high"]: _scene.set_shader_parameter(k, Vector3.ZERO if k == "grade_low" else Vector3.ONE)
	_post.set_shader_parameter("cool", 1.0); _post.set_shader_parameter("evil", 0.0)
	for k: String in place.mood:
		var v: Variant = place.mood[k]; if v is Color: v = Vector3(v.r, v.g, v.b)
		for m: ShaderMaterial in [place.solid, _scene, _post]: m.set_shader_parameter(k, v)
	_eye.environment.background_color = place.mood.get("abyss", Color.BLACK)
	step(0)

func _process(dt: float) -> void: if not still: step(minf(dt, .05))

func step(dt: float) -> void:
	time += dt; place.time = time; place.live(dt)
	var way := Vector2.ZERO
	for q: Array in [[KEY_W, KEY_UP, Vector2.UP], [KEY_S, KEY_DOWN, Vector2.DOWN], [KEY_A, KEY_LEFT, Vector2.LEFT], [KEY_D, KEY_RIGHT, Vector2.RIGHT]]: if Input.is_physical_key_pressed(q[0]) or Input.is_key_pressed(q[1]): way += q[2]
	var room := Rect2(place.bounds.position, place.bounds.size - Vector2(1600, 900))
	_base = (_base + way * 620 * dt).clamp(room.position, room.end)
	cam = cam.lerp((_base + (pointer - Vector2(800, 450)) * Vector2(.22, .20)).clamp(room.position, room.end), 1.0 if dt == 0 else 1 - exp(-dt * 4))
	_look_from(cam)
	var body := PackedVector2Array(); var her := place.her + Vector2(0, 4 * sin(time * 1.7)); _tail.push_front(her); if _tail.size() > 60: _tail.pop_back()
	for i in 7: body.append(_tail[mini(i * 3, _tail.size() - 1)] - cam)
	for k: Array in [["body", body], ["look", place.look], ["time", time], ["wink", clampf(absf(fmod(time * .27 + .2 * sin(time * .4), 1) - .5) * 26, .08, 1)]]: _scene.set_shader_parameter(k[0], k[1])
	if _next >= 0: _gone = minf(_gone + dt * 3, 1); if _gone >= 1: var i := _next; _next = -1; enter(i)
	if _next < 0 and _gone > 0: _gone = maxf(_gone - maxf(dt, .001) * 2.2, 0)
	for k: Array in [["time", time], ["seed", float(int(time * 12) % 97)], ["veil", Vector3(0, 1, _gone)]]: _post.set_shader_parameter(k[0], k[1])
	over.cam = cam; over.time = time; over.queue_redraw()

## La caméra regarde droit vers le bas, et l'image est décalée : le sol garde sa taille exacte, et tout fuit vers le même point.
func _look_from(c: Vector2) -> void:
	var o := (c / 3).floor() * 3 - Vector2(3, 3); var e := c + place.eye; var mid := o + Vector2(LOW) * 1.5; var near := 20.0; var k := near / DepthPlace.H
	_eye.position = Vector3(e.x, -e.y, DepthPlace.H); _eye.set_frustum(LOW.y * 3 * k, Vector2(mid.x - e.x, e.y - mid.y) * k, near, 6000)
	_scene.set_shader_parameter("slip", c - o); _scene.set_shader_parameter("cam", c)
	var s := place.solid; s.set_shader_parameter("now", time); place.light.set_shader_parameter("now", time)
	var la := PackedVector4Array(); var li := PackedVector4Array(); var near_ := place.lamps
	if near_.size() > 40: near_ = near_.duplicate(); var m := c + Vector2(800, 450); near_.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[0].x, a[0].y).distance_to(m) - a[1] < Vector2(b[0].x, b[0].y).distance_to(m) - b[1])
	for q: Array in near_.slice(0, 40):
		var p: Vector3 = q[0]; var col: Color = q[2]; var f: float = q[3]; var flick := 1 - f * (.35 + .35 * sin(time * 11 + p.x) * sin(time * 7.3 + p.y)) if f > 0 else 1.0
		la.append(Vector4(p.x, p.y, p.z, q[1])); li.append(Vector4(col.r, col.g, col.b, flick * col.a))
	var nl := la.size(); la.resize(40); li.resize(40)
	var sa := PackedVector4Array(); var si := PackedVector4Array(); var st := PackedVector4Array(); var bulb := PackedVector4Array()
	for q: Dictionary in place.scans:
		var p: Vector2 = q.at; var t: Color = q.get("tint", Color(1, .72, .38))
		sa.append(Vector4(p.x, p.y, q.reach, q.get("power", 1.0))); si.append(Vector4(q.get("dir", 0.0), q.get("cone", 10.0), q.get("aura", 0.0), q.get("tall", 50.0))); st.append(Vector4(t.r, t.g, t.b, q.get("rings", 1.0)))
		if q.get("bulb", true): bulb.append(Vector4(p.x - c.x, p.y - c.y, q.get("power", 1.0), 1))
	var ns := sa.size(); for a: PackedVector4Array in [sa, si, st, bulb]: a.resize(4)
	sa.resize(4); si.resize(4); st.resize(4); bulb.resize(4)
	var stop := PackedVector4Array()
	for q: Variant in place.stops + place.panes.map(func(b: Dictionary) -> Rect2: return b.box.grow(-9)): stop.append(Vector4(q.position.x, q.position.y, q.size.x, q.size.y) if q is Rect2 else Vector4(q.x, q.y, q.z, -1))
	var nb := mini(stop.size(), 24); stop.resize(24)
	for q: Array in [["lamp_at", la], ["lamp_is", li], ["nl", nl], ["scan_at", sa], ["scan_is", si], ["scan_tint", st], ["ns", ns], ["stop", stop], ["nb", nb], ["her_at", (place.her - o) / 3]]: s.set_shader_parameter(q[0], q[1])
	_scene.set_shader_parameter("bulb", bulb)
	var eye: Dictionary = place.mood.get("rogue", {})      # l'œil de ROGUE, s'il est là
	_post.set_shader_parameter("lamp", eye.at - c if eye else Vector2(-9000, -9000)); _post.set_shader_parameter("flick", 1.0 if eye else 0.0); _post.set_shader_parameter("gaze", Vector2.from_angle(eye.dir) if eye else Vector2.ZERO)
	var evil: float = eye.get("evil", 0.0); var near_eye: float = eye.get("near", 0.0)      # il se retourne : l'œil rouge du jeu, et l'image va vers lui
	_post.set_shader_parameter("evil", evil); _post.set_shader_parameter("iris", 1 - evil)
	_post.set_shader_parameter("zoom", Vector3(800, 450, 1) if near_eye <= 0 else Vector3(lerpf(800, eye.at.x - c.x, near_eye * .4), lerpf(450, eye.at.y - c.y, near_eye * .4), 1 + .3 * near_eye))

func go(i: int) -> void: if i != at and i < PLACES.size() and _next < 0: _next = i

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: pointer = ((e.position - _shown.position) / _shown.size * Vector2(1600, 900)).clamp(Vector2.ZERO, Vector2(1600, 900))
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: go((at + 1) % PLACES.size())
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode; var c: int = e.keycode
		if k >= KEY_1 and k <= KEY_9: go(k - KEY_1)
		elif c >= KEY_KP_1 and c <= KEY_KP_9: go(c - KEY_KP_1)
		elif k == KEY_H: over.bare = not over.bare
		elif k == KEY_F11: get_window().mode = Window.MODE_MAXIMIZED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		elif k == KEY_ESCAPE: get_tree().quit()
