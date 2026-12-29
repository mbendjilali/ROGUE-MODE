extends "res://arena.gd"
## La grande carte à l'écran. world.gdshader dessine le sol, les lumières, les fenêtres et MODE 4 : send_world() lui envoie
## ce qui est près de la caméra. Ici, par-dessus : points d'arrêt, morceaux d'adresse, sortie, chemin, doute de ROGUE ;
## et, pendant une poursuite, l'épée et les éclats d'arena.gd.

const PROPS := 36
const EDGES := 108
const BLUE := Color("#8fb4ff")
const AMBER := Color("#ffc65a")
const VOID := Color("#07040a")

var world: World
var cam := Vector2.ZERO                  # coin de l'écran sur la carte
var alert := 0.0                         # 0 : œil ambré, 1 : œil rouge
var _eye_shown := 0.0
var _look := Vector2.RIGHT
var _mark := 0.0                         # depuis le dernier appel
var _last := Vector2.INF

## La caméra suit MODE 4 ; dans un nœud, elle cadre tout le puzzle.
func follow(dt: float, pointer: Vector2, now := false) -> void:
	var at := fight.at if fight else world.at
	var z := world.zones[world.zone_at(at)]
	var goal := at - Vector2(800, 468)
	if fight: goal += (pointer - Vector2(800, 468)) * .14
	elif z.knot: goal = z.box.position
	else: goal += world.v * .35
	goal = goal.clamp(Vector2.ZERO, world.size - Vector2(1600, 900))
	cam = goal if now else cam.lerp(goal, 1 - exp(-dt * (3.4 if z.knot and not fight else 5.0)))
	position = -cam; shift = cam

func step(dt: float) -> void:
	if not fight: _t += dt               # en combat, advance() s'en charge
	alert = move_toward(alert, 1.0 if fight and fight.dusk == 0 and not fight.won else 0.0, dt * (5 if fight else 1.2))
	var open := (1.0 if fight.lamp_off <= 0 else 0.0) if fight else 1.0 if world.eye_open() else 0.0
	_eye_shown = move_toward(_eye_shown, open, dt * 3)
	if fight: return
	var me := world.at
	var want := world.v if world.v.length() > 20 else (world.eye - me if world.seen > 0 else world.target - me if world.target != Vector2.INF else _look)
	_look = _look.lerp(want.normalized(), 1 - exp(-dt * 7))
	_mark += dt
	if world.target != _last: _last = world.target; _mark = 0
	queue_redraw()

func eye_at() -> Vector2: return fight.lamp if fight else world.eye
func eye_dir() -> float: return fight.beam if fight else world.gaze

func send_world(m: ShaderMaterial, still: bool) -> void:
	if fight: send(m, still)
	else: _send_calm(m, still)
	# décor proche : les composants jusqu'à 350 px hors de l'écran peuvent y jeter leur ombre
	var mid := cam + Vector2(800, 450)
	var near := world.props.filter(func(b: Logic.Win) -> bool: return Rect2(cam, World.SCREEN).grow(350).intersects(Rect2(b.x, b.y, b.w, b.h)))
	if near.size() > PROPS:
		near.sort_custom(func(a: Logic.Win, b: Logic.Win) -> bool: return _outside(a) < _outside(b))
		near.resize(PROPS)
	var prop := PackedVector4Array(); prop.resize(PROPS)
	var kind := PackedFloat32Array(); kind.resize(PROPS)
	for i in near.size():
		var b: Logic.Win = near[i]
		prop[i] = Vector4(b.x + b.w / 2 - cam.x, b.y + b.h / 2 - cam.y, b.w / 2, b.t)
		kind[i] = -1.0 if b.kind == "tree" else 0.0
	var light := PackedVector4Array()
	var about := PackedVector4Array()
	if _eye_shown > .02:
		var e := eye_at() - cam
		var beat_now := heart(still) if fight else 1.0
		light.append(Vector4(e.x, e.y, fight.light_reach if fight else World.EYE_REACH, _eye_shown * beat_now * (1.15 if fight else .95 + .25 * world.doubt)))
		about.append(Vector4(eye_dir(), fight.cone if fight else World.EYE_CONE, Fight.AURA if fight else World.EYE_AURA, 1))
	for l in world.lamps:
		if light.size() < 10 and Rect2(cam, World.SCREEN).grow(l.r).has_point(l.at): light.append(Vector4(l.at.x - cam.x, l.at.y - cam.y, l.r, 1)); about.append(Vector4(0, 10, 0, 0))
	var n := light.size()
	light.resize(10); about.resize(10)
	for k: Array in [["cam", cam], ["world_size", world.size], ["np", near.size()], ["prop", prop], ["prop_gives", kind], ["nl", n], ["light", light], ["light_is", about], ["evil", alert], ["lamp", eye_at() - cam]]:
		m.set_shader_parameter(k[0], k[1])

func _outside(b: Logic.Win) -> float:
	var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
	return c.distance_to(c.clamp(cam, cam + World.SCREEN)) - b.w / 2

func _send_calm(m: ShaderMaterial, still: bool) -> void:
	var box := PackedVector4Array(); box.resize(8)
	var info := PackedVector4Array(); info.resize(8)
	var gives := PackedFloat32Array(); gives.resize(8)
	var n := 0
	for i in world.wins.size():
		var b := world.wins[i]
		b.glow = lerpf(b.glow, 1.0 if (world.held if world.held >= 0 else world.hover) == i and world.reachable(i) else 0.0, .25)
		if n < 7 and Rect2(cam, World.SCREEN).grow(400).intersects(Rect2(b.x, b.y, b.w, b.h)):
			box[n] = Vector4(b.x - cam.x, b.y - cam.y, b.w, b.h); info[n] = Vector4(b.t, i, b.glow, 0); n += 1
	if world.modal: box[n] = Vector4(Game.DLG.position.x, Game.DLG.position.y, Game.DLG.size.x, Game.DLG.size.y); info[n] = Vector4(.3, 15, 0, 0); gives[n] = -1; n += 1
	var body := PackedVector2Array()
	for p in world.tail: body.append(p - cam)
	var t := 0.0 if still else _t
	var scared := world.seen > 0 or world.hot
	var values := {box = box, info = info, gives = gives, nb = n, ns = 0, nf = 0, shield = Vector4.ZERO, beam = Vector3(0, 10, 1), body = body, look = _look,
		danger = maxf(1 - world.life, world.doubt * .35), alive = world.born, gone = world.gone, ghost = Vector3.ZERO, scan = Vector3(-999, 0, 0), nc = 0,
		wink = 1.35 if scared else clampf(absf(fmod(t * .27 + .2 * sin(t * .4), 1) - .5) * 26, .08, 1)}
	for k: String in values: m.set_shader_parameter(k, values[k])

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if world == null: return
	for i in world.saves.size(): _breakpoint(world.saves[i], i == world.save)
	for z in world.zones: if z.piece and not world.pieces.has(z.piece): _piece(z.goal)
	_gate()
	if fight:
		for a in world.mouths: _curtain(Vector2(a[0], a[1]), Vector2(a[2], a[3]))
		super()
		_hiding()
		return
	if world.over: return
	_path()
	if world.doubt > .02: _doubting()

## Un point d'arrêt, au sens du débogueur : elle revient ici si elle fond.
func _breakpoint(p: Vector2, on: bool) -> void:
	var c := BLUE if on else Color("#4a5a78")
	if p.distance_to(fight.at if fight else world.at) > 46: draw_circle(p, 17, Color(c, .30 + .10 * sin(_t * 2.4)) if on else Color(c, .25)); draw_circle(p, 9, c)      # il ne la cache pas
	if on: draw_arc(p, 38 + 3 * sin(_t * 2.4), 0, TAU, 28, Color(c, .55), 3)

## Une moitié d'adresse : un bout de ruban de texte qui luit.
func _piece(p: Vector2) -> void:
	var at := p + Vector2(0, 5 * sin(_t * 2.6))
	for r: float in [66, 46, 30]: draw_circle(at, r * (1 + .06 * sin(_t * 4)), Color(AMBER, .10))
	draw_rect(Rect2(at - Vector2(29, 15), Vector2(58, 30)), Color("#1a0f16")); draw_rect(Rect2(at - Vector2(26, 12), Vector2(52, 24)), AMBER)
	for i in 3: draw_rect(Rect2(at + Vector2(-19 + i * 14, -5), Vector2(9, 10)), Color("#5a3410"))

## La sortie de la forêt : une faille dans le bord du circuit.
func _gate() -> void:
	var r := world.exit
	var open := world.pieces.size() >= world.total()
	for j in int(r.size.y / 10):
		var y := r.position.y + j * 10
		var h := hash(j * 31 + int(_t * 9) * (1 if open else 0)) % 100 / 100.0
		var deep := (.55 + .45 * h) * r.size.x * (1.0 if open else .34)
		draw_rect(Rect2(r.end.x - deep, y, deep, 10), VOID)
		if hash(j * 7 + int(_t * 9)) % 5 == 0: draw_rect(Rect2(r.end.x - deep - 8, y, 22, 10), GLITCH[j % 3] if open else Color("#6b3a2a"))
	if not open: Windows.padlock(self, r.get_center() + Vector2(10, 0), 5, Color("#e8b04a"))

## L'entrée d'un nœud, fermée pendant une poursuite.
func _curtain(a: Vector2, b: Vector2) -> void:
	if not Rect2(cam, World.SCREEN).grow(60).has_point((a + b) / 2): return
	var n := int(a.distance_to(b) / 10)
	for i in n:
		var h := hash(i * 13 + int(_t * 11))
		var p := a.lerp(b, (i + .5) / n)
		var s := Vector2(10, 14 + h % 26) if absf(a.y - b.y) < 1 else Vector2(14 + h % 26, 10)
		draw_rect(Rect2(p - s / 2, s), VOID if h % 4 else GLITCH[h % 3])

## Où on l'a appelée, et par où elle passe.
func _path() -> void:
	if world.target == Vector2.INF: return
	var left := world.path_left()
	var far := 0.0
	var from := world.at
	for p in left:
		far += from.distance_to(p); from = p
		if far > 26: far = 0; draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), Color(BLUE, .55))
	var end: Vector2 = left[-1] if left else world.target
	var k := ease(clampf(_mark / .25, 0, 1), .4)
	var c := AMBER if world.holding else BLUE
	for i in 4:
		var d := Vector2.from_angle(PI / 4 + i * PI / 2) * lerpf(34, 17 + 2 * sin(_t * 5), k)
		draw_line(end + d, end + d - Vector2(signf(d.x) * 9, 0), c, 3); draw_line(end + d, end + d - Vector2(0, signf(d.y) * 9), c, 3)
	if end.distance_to(world.target) > 24: draw_circle(world.target, 5, Color("#e2482f", .7))      # trop loin, ou dans la lumière
	if world.holding: _wait(world.at + Vector2(0, -50))

func _wait(p: Vector2) -> void:
	for i in 3: draw_rect(Rect2(p + Vector2(-15 + i * 12, -3), Vector2(6, 6)), Color(AMBER, 1.0 if int(_t * 4) % 3 == i else .4))

## ROGUE a un doute : l'anneau se referme sur elle.
func _doubting() -> void:
	var p := world.at
	draw_arc(p, 46, -PI / 2, -PI / 2 + TAU, 40, Color(AMBER, .20), 5)
	draw_arc(p, 46, -PI / 2, -PI / 2 + TAU * world.doubt, 40, AMBER.lerp(Color("#ff3a24"), world.doubt), 5)
	draw_string(TITLE, p + Vector2(-5, -54), "?" if world.doubt < .6 else "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, AMBER)

## Hors de vue : l'œil au-dessus d'elle se ferme peu à peu.
func _hiding() -> void:
	if fight.lost < Fight.UNSEEN or fight.won or fight.sealed or fight.dead > 0: return
	var p := fight.at + Vector2(0, -62)
	var k := clampf(fight.lost / Fight.LOSE, 0, 1)
	draw_circle(p, 25, Color(.03, .02, .06, .72)); draw_arc(p, 25, -PI / 2, -PI / 2 + TAU * k, 32, BLUE, 5)
	var lid := 9.0 * (1 - k) + 1.5
	draw_colored_polygon([p + Vector2(-15, 0), p + Vector2(0, -lid), p + Vector2(15, 0), p + Vector2(0, lid)], Color("#ff6a4a")); draw_circle(p, minf(4, lid * .6), VOID)
