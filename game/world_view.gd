extends "res://arena.gd"
## La grande carte à l'écran. world.gdshader dessine le sol, les lumières, les fenêtres et MODE 4 : send_world() lui envoie
## ce qui est près de la caméra. Ici, par-dessus : points d'arrêt, morceaux d'adresse, traces, dossiers, fusibles, paroles
## des programmes, sortie, chemin, doute de ROGUE ;
## et, pendant une poursuite, l'épée et les éclats d'arena.gd.

const PROPS := 36
const BLUE := Color("#8fb4ff")
const AMBER := Color("#ffc65a")
const VOID := Color("#07040a")
const PAPER := Color("#cfdcff")
const MONO := preload("res://fonts/VT323.woff2")

var world: World
var forest: SubViewport                  # forest.gd : la forêt en volume. Aucune dans le colisée, qui étend ce fichier
var _tall := {}                          # la hauteur où flotte chaque fenêtre, qui monte et descend en douceur
var cam := Vector2.ZERO                  # coin de l'écran sur la carte
var _rise := 0.0                         # 0 en bas, 1 à la cime
var alert := 0.0                         # 0 : œil ambré, 1 : œil rouge
var _eye_shown := 0.0
var _look := Vector2.RIGHT
var _mark := 0.0                         # depuis le dernier appel
var _last := Vector2.INF
var _told := {}                          # fenêtres dont elle a déjà parlé
const PLANTED := PI / 2 + .35            # l'épée, la pointe en bas
var arrival: Arrival                     # ses premiers pas dans la forêt
var _says := ""
var _says_t := 0.0
var unseen := false                      # MODE 4 n'est pas dessinée
var _after := 0.0                        # elle a arrêté un programme : temps avant qu'elle en parle
var _since_cut := 9.0
var _mouse := Vector2.ZERO             # la souris, sur la carte

## La caméra suit MODE 4 ; dans un nœud, elle cadre tout le puzzle.
func follow(dt: float, pointer: Vector2, now := false) -> void:
	var at := fight.at if fight else world.at
	var z := world.zones[world.zone_at(at)] if fight else world.here()
	var level := -1.0 if world.below else float(world.aloft)
	_rise = level if now else move_toward(_rise, level, dt / .7)
	if forest: forest.rise = (World.CANOPY if _rise > 0 else -World.LEDGE) * _up()
	var goal := at - Vector2(800, 468)
	if fight: goal += (pointer - Vector2(800, 468)) * .14
	elif z.knot: goal = _frame_knot(z, at)
	else: goal += world.v * .35
	if world.aloft and not fight: goal += Vector2(130, -280) * _balcony()      # au balcon, on se penche sur l'arène
	goal = goal.clamp(Vector2.ZERO, world.size - Vector2(1600, 900))
	cam = goal if now else cam.lerp(goal, 1 - exp(-dt * (3.4 if z.knot and not fight else 5.0)))
	if forest: forest.look(cam)              # tout de suite : ce qui suit place les choses d'après elle
	position = -cam; shift = cam; _mouse = pointer + cam

## Un nœud, tout entier. Tant que les ronces ferment la clairière, on les voit en approchant, et la lumière derrière.
func _frame_knot(z: World.Zone, at: Vector2) -> Vector2: return z.box.position + (Vector2(190, 0) if world.threshold and z == world.zones[1] and at.x > 1500 else Vector2.ZERO)

## Le coin de l'écran quand elle est où elle est, sans bouger.
func corner() -> Vector2: var z := world.here(); return (_frame_knot(z, world.at) if z.knot else world.at - Vector2(800, 468)).clamp(Vector2.ZERO, world.size - Vector2(1600, 900))

func step(dt: float) -> void:
	if not fight: _t += dt               # en combat, advance() s'en charge
	_since_cut += dt
	alert = move_toward(alert, 1.0 if fight and not fight.lone and fight.dusk == 0 and not fight.won else 0.0, dt * (5 if fight else 1.2))
	var open := (1.0 if fight.lamp_off <= 0 else 0.0) if fight else 1.0 if world.eye_open() else 0.0
	_eye_shown = move_toward(_eye_shown, open, dt * 3)
	if fight: return
	_age(dt); _cut += dt
	var me := world.at
	var want := world.v if world.v.length() > 20 else (world.eye - me if world.seen > 0 else world.target - me if world.target != Vector2.INF else _look)
	_look = _look.lerp(want.normalized(), 1 - exp(-dt * 7))
	_forget()
	_mark += dt
	if world.target != _last: _last = world.target; _mark = 0
	_says_t -= dt
	if _after > 0:
		_after -= dt
		if _after <= 0: _say("lost")
		elif _after < 4.6 and world.awake and world.worry() == 0: _say("loud")
	if _says_t < -1.2 and world.worry() == 0 and not (arrival and arrival.busy()): _remark()
	queue_redraw()

## Le mini-boss ne passe pas d'un combat à l'exploration.
func _forget() -> void: if keeper.shown(): keeper = Keeper.new()

# ---------- les hauteurs ----------

func _up() -> float: return smoothstep(0, 1, absf(_rise)) * signf(_rise)
## La hauteur où elle est, en ce point : au sol, à la cime, sur la corniche, ou en chemin.
func _level(p: Vector2) -> float: return lerpf(world.ground(p), World.CANOPY if _rise > 0 else World.LEDGE, absf(_up()))
## Où dessiner ce qui est à sa hauteur à elle : au sol, à la cime, ou entre les deux.
func beside(p: Vector2) -> Vector2: return forest.seen(p, _level(p)) + cam - p if forest else Vector2.ZERO
func _with(p: Vector2) -> void: Strikes.base = beside(p); draw_set_transform(Strikes.base)
## Quelque chose du sol, caché par la cime quand on la regarde d'en haut.
func _covered(p: Vector2) -> bool: return _rise > .4 and world.roofed(forest.under_air(forest.up(p)))
func lift(p: Vector2) -> Vector2: return forest.up(p) + cam - p if forest else Vector2.ZERO

## Le point de la carte que montre la souris : la fenêtre sous elle, sinon le sol. Une fenêtre tenue garde sa hauteur.
func pointed(s: Vector2) -> Vector2:
	if forest == null: return s + cam
	if world.aloft: return forest.under_air(s, World.LEDGE if world.below else World.CANOPY)
	if not fight:
		for i in [world.held] if world.held >= 0 else range(world.wins.size() - 1, -1, -1):
			var b := world.wins[i]; var c := Vector2(b.x + b.w / 2, b.y + b.h / 2); var far: Vector2 = s - forest.seen(c, _tall.get(i, world.ground(c)))
			if i == world.held or absf(far.x) < b.w / 2 and absf(far.y) < b.h / 2: return c + far
	return forest.under(s)

## Une fenêtre flotte au-dessus du sol le plus haut qu'elle couvre.
func _height(i: int, r: Rect2) -> float:
	var z := -World.STEP
	for x in 5: for y in 4: z = maxf(z, world.ground(r.position + r.size * Vector2(x / 4.0, y / 3.0)))
	_tall[i] = lerpf(_tall.get(i, z), z, .25)
	return _tall[i]

## La forêt : ce que m a reçu, à plat, suffit au décor en volume. Puis tout ce qui se dessine par-dessus monte à sa hauteur.
func _send_forest(m: ShaderMaterial, still: bool) -> void:
	var paper: ShaderMaterial = forest.paper
	for k: String in ["nl", "light", "light_is", "hush", "np", "prop", "ns", "edge", "nb", "box", "info", "evil"]:
		var it: Variant = m.get_shader_parameter(k)
		paper.set_shader_parameter(k, it.duplicate() if k == "light" or k == "box" else it)      # une copie : plus bas, on remonte ceux de m
	var me := fight.at if fight else world.at
	var light: PackedVector4Array = m.get_shader_parameter("light"); var about: PackedVector4Array = m.get_shader_parameter("light_is"); var z := PackedFloat32Array(); z.resize(10)
	for i in int(m.get_shader_parameter("nl")):
		var p := Vector2(light[i].x, light[i].y) + cam; var eye := about[i].w > .5
		z[i] = 1e4 if eye else world.ground(p) + World.BULB
		var s: Vector2 = forest.seen(p, _level(p)) if eye and not fight and i == 0 else forest.up(p) if eye else forest.seen(p, z[i]); light[i].x = s.x; light[i].y = s.y
	var steps := PackedVector4Array(); var tops := PackedVector2Array(); var view := Rect2(cam, World.SCREEN).grow(420)
	for e: Array in world.stairs:
		if steps.size() < 64 and view.intersects(Rect2(e[0], Vector2.ZERO).expand(e[1]).grow(1)): steps.append(Vector4(e[0].x - cam.x, e[0].y - cam.y, e[1].x - cam.x, e[1].y - cam.y)); tops.append(Vector2(e[2], e[3]))
	var nt := steps.size(); steps.resize(64); tops.resize(64)
	for k: Array in [["cam", cam], ["light_z", z], ["step_at", steps], ["step_z", tops], ["nt", nt], ["her_at", (me + beside(me) - Vector2(0, arrival.height() if arrival and not fight else 0.0) - cam + forest.slip) / 3], ["now", 0.0 if still else _t]]: paper.set_shader_parameter(k[0], k[1])
	var box: PackedVector4Array = m.get_shader_parameter("box"); var info: PackedVector4Array = m.get_shader_parameter("info")
	for i in int(m.get_shader_parameter("nb")):
		if info[i].x < 0: continue
		var r := Rect2(box[i].x + cam.x, box[i].y + cam.y, box[i].z, box[i].w); var s: Vector2 = forest.seen(r.get_center(), _height(int(info[i].y), r)) - r.size / 2; box[i].x = s.x; box[i].y = s.y
	var foe: PackedVector4Array = m.get_shader_parameter("foe")
	for i in int(m.get_shader_parameter("nf")): var up := lift(Vector2(foe[i].x, foe[i].y) + cam) + (Vector2(-1e5, 0) if not fight and _covered(Vector2(foe[i].x, foe[i].y) + cam) else Vector2.ZERO); foe[i].x += up.x; foe[i].y += up.y
	var foes := PackedVector2Array(); foes.resize(8); foes.fill(Vector2(-1e4, 0))
	for i in int(m.get_shader_parameter("nf")): foes[i] = (Vector2(foe[i].x, foe[i].y) + forest.slip) / 3
	paper.set_shader_parameter("foes", foes)
	var body: PackedVector2Array = m.get_shader_parameter("body"); var by := beside(me) - Vector2(0, arrival.height() if arrival and not fight else 0.0); var shield: Vector4 = m.get_shader_parameter("shield")
	for i in body.size(): body[i] += by
	for k: Array in [["light", light], ["box", box], ["foe", foe], ["body", body], ["shield", shield + Vector4(by.x, by.y, 0, 0)], ["relief", forest.get_texture()], ["slip", forest.slip]]: m.set_shader_parameter(k[0], k[1])
	if absf(_rise) > .2 and not world.modal: m.set_shader_parameter("nb", 0)      # d'en haut, on n'attrape plus de fenêtres : seule leur ombre reste
	forest.work(0.0 if still else _t)

## Près d'une fenêtre qu'elle n'a pas encore vue, elle en dit un mot : le joueur sait ce qu'elle en a compris.
func _remark() -> void:
	for b in world.wins:
		if _told.has(b.kind) or not Texts.SAYS.has(b.kind) or not Rect2(b.x, b.y, b.w, b.h).grow(60).has_point(world.at): continue
		_say(b.kind)
		return

## Ce que le joueur lui a répondu en arrivant, rappelé à la première moitié de l'adresse.
func recall_answer(answer: String) -> void: _say("half_" + answer)

func _on_screen() -> Vector2: return world.at + beside(world.at) - cam
## La réponse que montre la souris, ou -1.
func choice_at(s: Vector2) -> int:
	if arrival == null or fight or not arrival.choices: return -1
	var all := arrival.boxes(_on_screen(), MONO)
	for i in all.size(): if all[i].has_point(s): return i
	return -1

## Ses mots, et les réponses du joueur sous elle.
func _talk() -> void:
	_bubble(world.at + Vector2(0, -58), [arrival.line.left(int(arrival.line_t * 34) + 1)], minf(arrival.line_t * 6, 1))
	var all := arrival.boxes(_on_screen(), MONO); _flat()
	if arrival.line_t < .9: return
	for i in all.size():
		var r := Rect2(all[i].position + cam, all[i].size); var over := r.has_point(_mouse)
		draw_rect(r.grow(3), Color("#0a0810")); draw_rect(r, Color("#ffd257") if over else Color("#1c2a4a")); draw_rect(r, Color("#8fc4ff"), false, 2)
		draw_string(MONO, r.position + Vector2(18, 31), arrival.choices[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#241620") if over else Color("#e6f0ff"))

## Elle dit ceci, tout de suite.
func utter(s: String) -> void: _says = s; _says_t = 4.2

func _say(key: String) -> void: if not _told.has(key): _told[key] = true; _says = Texts.SAYS[key]; _says_t = 4.2

## Tant qu'elle n'est pas sortie de la clairière, il dort : on ne le voit nulle part.
func eye_at() -> Vector2: return Vector2(-1e4, -1e4) if world.threshold else fight.lamp if fight else world.eye
func eye_dir() -> float: return fight.beam if fight else world.gaze

func send_world(m: ShaderMaterial, still: bool) -> void:
	if fight: send(m, still); m.set_shader_parameter("process", power())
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
		kind[i] = -1.0 if b.kind == "tree" else 0.0      # les arbres ondulent
	var light := PackedVector4Array()
	var about := PackedVector4Array()
	if _eye_shown > .02:
		var e := eye_at() - cam
		var beat_now := heart(still) if fight else 1.0
		light.append(Vector4(e.x, e.y, fight.light_reach if fight else World.EYE_REACH, _eye_shown * beat_now * (1.15 if fight else .95 + .25 * world.doubt)))
		about.append(Vector4(eye_dir(), fight.cone if fight else World.EYE_CONE, Fight.AURA if fight else World.EYE_AURA, 1))
	if world.threshold and world.threshold.stage < 2: var t := world.threshold; light.append(Vector4(t.lamp.x - cam.x, t.lamp.y - cam.y, Threshold.FAR, 1.15)); about.append(Vector4(PI, Threshold.CONE, Threshold.AURA, 1))
	for q in world.patrols if not fight else []:
		if light.size() < 10 and world.looking(q) and _near(q.at, World.WATCH_REACH): light.append(Vector4(q.at.x - cam.x, q.at.y - cam.y, World.WATCH_REACH, 1 + .3 * q.doubt)); about.append(Vector4(q.dir, World.WATCH_CONE, World.WATCH_AURA, 1))
	for l in world.lamps:
		if light.size() < 10 and _near(l.at, l.r): light.append(Vector4(l.at.x - cam.x, l.at.y - cam.y, l.r if l.off <= 0 else 1.0, 1 if l.off <= 0 else 0)); about.append(Vector4(0, 10, 0, 0))
	var hush := PackedVector4Array()
	for c: Vector2 in world.havens: if hush.size() < 4 and _near(c, World.QUIET + 60): hush.append(Vector4(c.x - cam.x, c.y - cam.y, World.QUIET, -1))
	for r: Rect2 in world.quiet: if hush.size() < 4 and r.grow(60).intersects(Rect2(cam, Vector2(1600, 900))): hush.append(Vector4(r.position.x - cam.x, r.position.y - cam.y, r.size.x, r.size.y))
	while hush.size() < 4: hush.append(Vector4(-1e5, -1e5, 0, 0))
	var n := light.size()
	light.resize(10); about.resize(10)
	for k: Array in [["cam", cam], ["world_size", world.size], ["np", near.size()], ["prop", prop], ["prop_is", kind], ["nl", n], ["light", light], ["light_is", about], ["hush", hush], ["evil", alert], ["lamp", eye_at() - cam], ["indoor", 0.0], ["tall", World.FAR], ["gate_k", -1.0], ["ambient", Vector3(.30, .37, .58)]]:
		m.set_shader_parameter(k[0], k[1])
	if forest: _send_forest(m, still)

## L'œil, dessiné par post.gdshader. flick : son éclat.
func send_eye(m: ShaderMaterial, flick: float) -> void:
	for k: Array in [["lamp", eye_at() - cam + (lift(eye_at()) if fight else beside(eye_at()))], ["evil", alert], ["iris", 1 - alert], ["flick", _eye_shown * flick], ["gaze", Vector2.from_angle(eye_dir()) * _eye_shown], ["zoom", _nearer()]]: m.set_shader_parameter(k[0], k[1])

## L'image s'approche d'elle quand elle trouve l'épée, puis le bouclier.
func _nearer() -> Vector3:
	var t := world.threshold; if t == null or t.lifting < 0: return Vector3(800, 450, 1)
	var k := 1 + .9 * smoothstep(0, .5, t.lifting) * (1 - smoothstep(Threshold.TAKE - .5, Threshold.TAKE, t.lifting)); var half := Vector2(800, 450) / k
	var mid := (world.at - cam + lift(world.at) + Vector2(0, -50)).clamp(half, Vector2(1600, 900) - half); return Vector3(mid.x, mid.y, k)

## Le « glitched process » qu'elle a pris, de 0 à 1.
func power() -> float: return world.process() / (World.PROCESS * world.programs.size())

func _near(p: Vector2, r: float) -> bool: return Rect2(cam, World.SCREEN).grow(r).has_point(p)

func _outside(b: Logic.Win) -> float:
	var c := Vector2(b.x + b.w / 2, b.y + b.h / 2)
	return c.distance_to(c.clamp(cam, cam + World.SCREEN)) - b.w / 2

func _send_calm(m: ShaderMaterial, still: bool) -> void:
	var box := PackedVector4Array(); box.resize(8)
	var info := PackedVector4Array(); info.resize(8)
	var n := 0
	for i in world.wins.size():
		var b := world.wins[i]
		b.glow = lerpf(b.glow, 1.0 if (world.held if world.held >= 0 else world.hover) == i and world.reachable(i) else 0.0, .25)
		if n < 7 and Rect2(cam, World.SCREEN).grow(400).intersects(Rect2(b.x, b.y, b.w, b.h)):
			box[n] = Vector4(b.x - cam.x, b.y - cam.y, b.w, b.h); info[n] = Vector4(b.t, i, b.glow, 0); n += 1
	if world.modal: box[n] = _vec(Windows.DLG); info[n] = Vector4(-1, 19, 0, 0); n += 1
	var body := PackedVector2Array()
	for p in world.tail: body.append(p - cam)
	var t := 0.0 if still else _t
	var scared := world.seen > 0 or world.hot
	var foe := PackedVector4Array(); var foe_is := PackedVector4Array(); var size := PackedVector3Array()
	var all: Array[World.Patrol] = []; if world.awake: all.append_array(world.patrols)
	if world.threshold and world.threshold.stage < 3: all.append(world.threshold.scout)
	for q: World.Patrol in all:          # les patrouilles : les mêmes Sentinelles qu'au combat
		if q.away > 0 or q.stuck > 0 or not _near(q.at, 90): continue
		foe.append(Vector4(q.at.x - cam.x, q.at.y - cam.y + 3 * sin(t * 3 + q.at.x * .02), q.dir, 0)); foe_is.append(Vector4(1, 1, 1 if q.asleep > 0 else 0, 0)); size.append(Vector3(1, 0, 0))
	var nf := foe.size()
	foe.resize(8); foe_is.resize(8); size.resize(8)
	var c := world.at + world.aim * Fight.SHIELD_AT - cam; var edge := PackedVector3Array()
	if world.guarding and world.threshold and world.threshold.stage < 2: edge = Fight.shadow_of(world.threshold.lamp - cam, Fight._corners(c, Fight.SHIELD, world.aim.angle()), Fight.SHIELD_T)
	var ns := edge.size() / 6; edge.resize(108); var held := Vector4(c.x, c.y, world.aim.angle(), 1.0 if world.guarding else 0.0); var up := clampf(world.guard_for / .07, 0, 1)
	if world.threshold and (not world.threshold.shielded() or world.threshold.lifting >= 0 and world.threshold.stage == 1): held = _fallen(world.threshold); up = 1
	var values := {box = box, info = info, nb = n, ns = ns, edge = edge, nf = nf, foe = foe, foe_is = foe_is, foe_big = size, foe_size = Vector3(Fight.FOE_BOX.x, Fight.FOE_BOX.y, Fight.FOE),
		 keep = Vector4.ZERO, keep_at = -1, keep_up = 1.0, wild = 1.0, mood = 0.0, shield = held, shield_size = Fight.SHIELD, shield_worn = 0.0, shield_up = up, beam = Vector3(0, 10, 1), body = body, look = _look,
		danger = maxf(1 - world.life, world.worry() * .35), alive = 0.0 if unseen or world.over and world.gone == 0 else world.born, gone = world.gone,
		wink = 1.35 if scared else clampf(absf(fmod(t * .27 + .2 * sin(t * .4), 1) - .5) * 26, .08, 1)}
	for k: String in values: m.set_shader_parameter(k, values[k])
	m.set_shader_parameter("process", power())

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if world == null: return
	if not fight: _beams()
	if _rise > .4 and not fight: _draw_above(); return
	if _rise < -.4 and not fight: _draw_below(); return
	for i in world.saves.size(): _on(world.saves[i]); _breakpoint(world.saves[i], i == world.save)
	for z in world.zones: if z.piece and not world.pieces.has(z.piece): _on(z.goal); _piece(z.goal)
	for i in world.links.size(): if _near(world.links[i], 200): _on(world.links[i]); _folder(world.links[i], fight == null)
	for f in world.fuses: if _near(f.at, 700): _on(f.at); _fuse(f)
	for t in world.traces: if not t.high and _near(t.at, 200): _on(t.at); _trace(t.at)
	for r in world.ropes: if _near(r.at, 200): _on(r.at); _hold(r.at, r.up, r.to == Vector2.INF)
	_on(world.exit.get_center() - Vector2(world.exit.size.x, 0)); _gate(); _flat()
	if fight:
		for a in world.mouths: _on(Vector2(a[0], a[1])); _curtain(Vector2(a[0], a[1]), Vector2(a[2], a[3]))
		_flat(); super()
		for f in fight.foes: if f.carry: _on(f.at); _trace(f.at + Vector2(0, -58), .7)
		_on(fight.at); _hiding(); _flat(); _beyond()
		return
	for q in world.programs: if _near(q.at, 260): _on(q.at); _program(q)
	_flat(); _draw_bits()
	if world.over: return
	for q in world.patrols: if q.away <= 0 and _near(q.at, 90) and world.awake: _on(q.at); _patrol(q)
	if world.threshold: _doorstep(world.threshold)
	_flat(); _path()
	_on(world.at); _carry()
	if world.worry() > .02: _doubting()
	elif world.threshold and world.threshold.lifting >= 0: pass      # elle regarde ce qu'elle tient
	elif arrival and arrival.line: _talk()
	elif _says_t > 0: _bubble(world.at + Vector2(0, -58), [_says], clampf(minf(_says_t * 3, (4.2 - _says_t) * 6), 0, 1))
	_flat()

func _me() -> Vector2: return fight.at if fight else world.at

## Le bouclier : couché devant le scanner, puis levé au-dessus d'elle.
func _fallen(t: Threshold) -> Vector4:
	var k := ease(clampf((t.lifting - .25) / .4, 0, 1), .3) if t.stage == 1 else 0.0; var p := t.shield.lerp(world.at + Vector2(0, -100), k) - cam
	return Vector4(p.x, p.y, lerpf(-PI / 2 - .5, -PI / 2, k), 1)

## Ce qu'elle vient de trouver rayonne au-dessus d'elle.
func _found(t: Threshold) -> void:
	var k := smoothstep(.55, .75, t.lifting) * (1 - smoothstep(Threshold.TAKE - .4, Threshold.TAKE, t.lifting)); var o := world.at + Vector2(0, -108)
	for i in 12:
		var d := Vector2.from_angle(i * TAU / 12 + _t * .5); var far := 66 + 10 * sin(_t * 5 + i * 2)
		for j in 5: draw_rect(Rect2(((o + d * (far + j * 12)) / 3).round() * 3, Vector2(6 - j / 2 * 3, 6 - j / 2 * 3)), Color(Color("#dff4ff") if i % 2 else BLUE, k * (1 - j * .18)))

## L'épée, à son côté ; devant elle dès qu'elle tranche, sur le côté du bouclier quand elle le lève.
func _carry() -> void:
	if arrival and arrival.height() > 0: draw_set_transform(Strikes.base - Vector2(0, arrival.height()))
	var a := world.aim.angle(); var me := world.at; var t := world.threshold
	if t and t.lifting >= 0: _found(t)
	if t and not t.armed(): pass
	elif t and t.lifting >= 0 and t.stage == 0:      # elle tire l'épée des ronces, et la lève
		var k := ease(clampf((t.lifting - .35) / .35, 0, 1), .3); var shake := Vector2(3 * signf(sin(_t * 60)), 0) if t.lifting < .35 else Vector2.ZERO
		var p := (t.sword + shake).lerp(me + Vector2(0, -112), k); Strikes.blade(self, p, lerpf(PLANTED, -PI / 2, k), 2, Color.WHITE); if k >= 1: Strikes.glint(self, p, -PI / 2, t.lifting - .8)
	elif _cut < CUT: _crescent(Fight.REACH * 1.42, .40, _cut, 1); Strikes.blade(self, me + Vector2.from_angle(a + lerpf(-1.25, 1.25, clampf(_cut / .07, 0, 1))) * 100, a, 0, Color.WHITE)
	elif world.guarding: Strikes.blade(self, me + world.aim * 50 + world.aim.orthogonal() * 66, a, 0, Color.WHITE)
	elif not world.over: Strikes.blade(self, me + Vector2(40 if _look.x >= 0 else -40, 8 + 2 * sin(_t * 2.2)), -PI / 2 + (.5 if _look.x >= 0 else -.5), 0, Color.WHITE)
	draw_set_transform(Strikes.base)

## Elle tranche les ronces.
func on_slash(p: Vector2) -> void:
	_cut = 0; _cut_angle = world.at.direction_to(p).angle(); _cut_side = 1; _since_cut = 0
	for i in 5: on_spark(p + Vector2(0, (i - 2) * 40), Vector2.RIGHT, 1 if i % 2 else 2, 9)

## La sortie de la clairière : l'épée plantée dans les ronces, et le scanner.
func _doorstep(t: Threshold) -> void:
	var a := Vector2(t.thorns[0], t.thorns[1]); var b := Vector2(t.thorns[2], t.thorns[3])
	if _near(a, 300) and (t.stage == 0 or _since_cut < .7): _flat(); _thorns(a, b, 0.0 if t.stage == 0 else _since_cut / .7)
	if not t.armed() and _near(t.sword, 200): _on(t.sword); Strikes.blade(self, t.sword, PLANTED, 2, Color.WHITE); Strikes.glint(self, t.sword, PLANTED, fmod(_t, 1.6))
	if _near(t.lamp, 200): _on(t.lamp); _scanner(t)

## Des câbles tordus d'un bord à l'autre, hérissés. gone : tranchés, les deux moitiés se rétractent.
func _thorns(a: Vector2, b: Vector2, gone: float) -> void:
	var long := a.distance_to(b); var mid := .5; var tints := [Color("#2a1226"), Color("#5a2340"), Color("#8c3a3e"), Color("#3a1a3c")]
	for s in 5:
		var n := int(long / 6)
		for i in n:
			var k := float(i) / n; var off := absf(k - mid) * 2
			if off < gone * 1.1: continue
			var sway := sin(k * (9 + s * 2.3) + s * 1.9 + _t * .7) * (17 - s) + sin(k * 31 + s) * 4; var p := a.lerp(b, k) + lift(a.lerp(b, k)) + Vector2(sway + gone * 30 * sin(s * 2.0), 0)
			p = (p / 3).round() * 3
			draw_rect(Rect2(p - Vector2(6, 3), Vector2(12, 9)), Color("#0c0610", 1 - gone * .6)); draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(tints[s % 4], 1 - gone * .6))
			if (i + s * 3) % 7 == 0:
				var d := 1 if (i / 7 + s) % 2 else -1
				for j in 3: draw_rect(Rect2(p + Vector2(d * (6 + j * 3), -j * 3), Vector2(3, 6 - j)), Color("#ff9a4a", 1 - gone))

## Un petit scanner sur son pied, l'œil vers la clairière.
func _scanner(t: Threshold) -> void:
	var p := ((t.lamp + Vector2(0, -12)) / 3).round() * 3; var on := t.stage < 2
	draw_rect(Rect2(p + Vector2(-6, 18), Vector2(12, 33)), Color("#120a12")); draw_rect(Rect2(p + Vector2(-3, 18), Vector2(6, 30)), Color("#4a3038")); draw_rect(Rect2(p + Vector2(-18, 48), Vector2(36, 6)), Color("#120a12"))
	draw_rect(Rect2(p - Vector2(27, 21), Vector2(54, 42)), Color("#120a12")); draw_rect(Rect2(p - Vector2(24, 18), Vector2(48, 36)), Color("#b97a57")); draw_rect(Rect2(p - Vector2(24, 18), Vector2(48, 9)), Color("#ff8024") if on else Color("#6b5548"))
	var y := 3 * roundf(3 * sin(_t * 3)) if on else 0.0
	draw_rect(Rect2(p + Vector2(-21, -6), Vector2(21, 21)), Color("#120a12")); draw_rect(Rect2(p + Vector2(-18, 3 + y - 4.5), Vector2(15, 6)), Color("#fff0c0") if on else Color("#3a4a5a"))

## À la cime : ce qui s'y trouve, et en bas les patrouilles, qu'on regarde passer.
func _draw_above() -> void:
	for t in world.traces: if t.high and _near(t.at, 300): _with(t.at); _trace(t.at)
	for r in world.ropes: if world.offers(r) and _near(r.at, 300): _with(r.at); _hold(r.at, false, false)
	for q in world.patrols: if q.away <= 0 and world.awake and _near(q.at, 500) and not _covered(q.at): _on(q.at); _patrol(q)
	if world.ring != Vector3.ZERO: _sleeper()
	_flat(); _path(); _with(world.at)
	if world.worry() > .02: _doubting()
	_flat()

## Sous les ponts : les échelles, la trace, et la lumière des soudeurs.
func _draw_below() -> void:
	for t in world.traces: if t.low and _near(t.at, 300): _with(t.at); _trace(t.at)
	for r in world.ropes: if world.offers(r): _with(r.to); _hold(r.to, false, true)
	_flat(); _path()

## La lumière des soudeurs, de leur lampe à la corniche, coupée par leur fenêtre.
func _beams() -> void:
	if forest == null: return
	_flat()
	for w in world.welds:
		if not _near(w.lamp, 700): continue
		var long := w.a.distance_to(w.b); var s := w.shade(world.time); var at: Vector2 = forest.seen(w.lamp, World.LEDGE + 70) + cam
		for q: Vector2 in [Vector2(0, s - w.half), Vector2(s + w.half, long)]:
			if q.y - q.x > 4: draw_colored_polygon([at, forest.seen(w.a.lerp(w.b, q.x / long), World.LEDGE) + cam, forest.seen(w.a.lerp(w.b, q.y / long), World.LEDGE) + cam], Color("#ffb45a", .13 + .05 * absf(_up())))

## À quel point elle est au balcon ; le Gatekeeper, lui, entrouvre l'œil.
func _balcony() -> float: var q := world.decks[World.BALCONY] if world.decks.size() > World.BALCONY else Vector4(1e6, 0, 0, 0); return 1 - smoothstep(120, 300, world.at.distance_to(Vector2(q.x, q.y)))

func _sleeper() -> void:
	var k := smoothstep(.5, 1, _balcony()) * (.7 + .3 * sin(_t * 2)); if k <= 0 or world.beaten: return
	var p: Vector2 = forest.seen(Vector2(world.ring.x, world.ring.y), 156) + cam; _flat()
	for q: Array in [[18, .14], [10, .25], [4, .9]]: draw_rect(Rect2(p - Vector2(46 + q[0] * .5, q[0] * .5), Vector2(92 + q[0], q[0])), Color("#38e0d0" if q[0] > 4 else "#c8fff4", q[1] * k))

## Le pied d'une corde : un anneau de points, une flèche. Roulée : éteint.
func _hold(p: Vector2, off: bool, climbs: bool) -> void:
	var c := Color("#6b6250") if off else Color("#ffe2a8"); var up := -1.0 if climbs else 1.0
	for i in 10: draw_rect(Rect2(p + Vector2.from_angle(i * TAU / 10 + _t * (0.0 if off else .6)) * Vector2(30, 22) - Vector2(3, 3), Vector2(6, 6)), Color(c, .75))
	if off or p.distance_to(world.at) < 60: return
	for i in 2: var y := up * (46 + i * 14 + fmod(_t * 16, 14)); draw_polyline([p + Vector2(-11, y - up * 9), p + Vector2(0, y), p + Vector2(11, y - up * 9)], Color(c, .9 - i * .35), 5)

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

## Une trace : une feuille qui luit, plus froide que l'ambre de ROGUE.
func _trace(p: Vector2, k := 1.0) -> void:
	var at := p + Vector2(0, 4 * sin(_t * 2.2 + p.x))
	for r: float in [58, 40, 25]: draw_circle(at, r * k * (1 + .05 * sin(_t * 3)), Color(PAPER, .09))
	draw_rect(Rect2(at - Vector2(17, 22) * k, Vector2(34, 44) * k), Color("#10131f")); draw_rect(Rect2(at - Vector2(14, 19) * k, Vector2(28, 38) * k), PAPER)
	for i in 4: draw_rect(Rect2(at + Vector2(-9, -12 + i * 7) * k, Vector2([18, 13, 18, 9][i], 3) * k), Color("#5a6690"))

## Un dossier : on entre par l'un, on sort par l'autre.
func _folder(p: Vector2, open: bool) -> void:
	var c := Color("#ef7a3c") if open else Color("#5d4a44")
	if open:
		for i in 3:
			var k := fmod(_t * .5 + i / 3.0, 1)
			draw_arc(p, lerpf(52, 14, k), 0, TAU, 28, Color(c, .45 * k), 3)
	draw_rect(Rect2(p - Vector2(31, 25), Vector2(62, 48)), Color("#180f12")); draw_rect(Rect2(p + Vector2(-31, -32), Vector2(30, 9)), Color("#180f12"))
	draw_rect(Rect2(p + Vector2(-28, -29), Vector2(24, 9)), c * .8); draw_rect(Rect2(p - Vector2(28, 22), Vector2(56, 42)), c); draw_rect(Rect2(p - Vector2(28, 22), Vector2(56, 5)), c.lightened(.25))
	draw_rect(Rect2(p + Vector2(-27, 3), Vector2(19, 16)), Color("#f6ede2"))      # la petite flèche des liens
	for q: Array in [[-23, 13, 9, 3], [-17, 7, 3, 9], [-20, 7, 6, 3]]: draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color("#1a0f16"))

## Un fusible : elle passe dessus, sa lampe s'éteint quelques secondes. Le cercle se referme avec le temps qui reste.
func _fuse(f: World.Fuse) -> void:
	var left := f.lamp.off / World.FUSE
	var on := left > 0
	var c := BLUE if on else Color("#ffb45e")
	draw_rect(Rect2(f.at - Vector2(27, 19), Vector2(54, 38)), Color("#11161a")); draw_rect(Rect2(f.at - Vector2(23, 15), Vector2(46, 30)), Color("#39424a"))
	draw_rect(Rect2(f.at + Vector2(-19 if on else 1, -11), Vector2(18, 22)), c); draw_rect(Rect2(f.at + Vector2(-19 if on else 1, -11), Vector2(18, 5)), c.lightened(.4))
	var way := f.lamp.at + lift(f.lamp.at) - f.at - lift(f.at)
	for i in int(way.length() / 34):     # un pointillé court du fusible à sa lampe
		var k := fposmod(i - _t * (6.0 if on else 1.5), 8) / 8
		draw_rect(Rect2(f.at + way.normalized() * (44 + i * 34) - Vector2(2.5, 2.5), Vector2(5, 5)), Color(c, .16 + .5 * k * k))
	if not on: return
	_on(f.lamp.at)
	var p := f.lamp.at
	var low := f.lamp.off < 2 and int(_t * 8) % 2 == 0
	draw_arc(p, 46, -PI / 2, -PI / 2 + TAU * left, 40, Color("#ff7a4a") if low else c, 7)
	for i in 40: draw_arc(p, f.lamp.r, i * TAU / 40, (i + .45) * TAU / 40, 4, Color("#ff7a4a") if low else Color(AMBER, .45), 3)      # là où la lumière reviendra

## Un programme : son nom, ce qu'il dit quand elle est près, et l'anneau quand on l'arrête.
func _program(q: World.Program) -> void:
	var says: Array = Texts.PROGRAMS[q.name]
	var count := 1204100 + int(world.time * 1.6)
	if q.dead:
		if q.since < .5:                 # il se défait
			for i in 26:
				var h := hash(i * 91 + int(q.since * 24) * 7)
				var p := q.at + Vector2.from_angle(h % 628 / 100.0) * q.r * (h / 628 % 100 / 100.0)
				draw_rect(Rect2(p, Vector2(14 + h % 60, 8)), Color(VOID if i % 3 else GLITCH[h % 3], 1 - q.since * 1.6))
		if q.since < 2.6:                # ce qu'elle lui a pris monte vers elle
			var k := ease(clampf((q.since - .3) / .7, 0, 1), -2)
			var at := q.at.lerp(world.at + Vector2(0, -84), k)
			for i in 7: draw_rect(Rect2(q.at.lerp(world.at, clampf(k * 1.5 - i * .08, 0, 1)) + Vector2(sin(_t * 9 + i * 2) * 13, cos(_t * 7 + i) * 9), Vector2(12, 5)), Color(GLITCH[i % 3], (1 - k) * .9))
			draw_string(TITLE, at + Vector2(-58, 0), Texts.TAKEN, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(Color("#8fe0ff"), clampf((2.6 - q.since) * 2, 0, 1)))
		if q.since < 4.5: _bubble(q.at + Vector2(0, -34), [says[2] % count if "%d" in says[2] else says[2]], clampf(4.5 - q.since, 0, 1))
		return
	var hot := world.hover_program == q or world.grip == q
	var tag: String = Texts.HOLD_IT if hot else "%s  pid %d" % [q.name, says[0]]
	var wide := MONO.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var at := q.at + Vector2(-wide / 2, q.r + 30)
	draw_rect(Rect2(at + Vector2(-9, -18), Vector2(wide + 18, 25)), Color(.03, .05, .06, .85))
	draw_rect(Rect2(at + Vector2(-9, -18), Vector2(4, 25)), Color("#ec6a33") if hot else Color("#7dffd8"))
	draw_string(MONO, at, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffd2b0") if hot else Color("#bfe0d4"))
	if hot: draw_arc(q.at, q.r + 8, 0, TAU, 60, Color("#ec6a33", .5), 3)
	if world.grip == q: draw_arc(q.at, q.r + 8, -PI / 2, -PI / 2 + TAU * clampf(world.grip_t / World.HOLD, 0, 1), 60, Color("#ff5a34"), 10)
	var near := clampf((q.r + 200 - world.at.distance_to(q.at)) / 50, 0, 1)
	if near > 0 and _says_t <= 0: _bubble(q.at + Vector2(0, -q.r - 18), says[1].map(func(s: String) -> String: return s % count if "%d" in s else s), near)

## Des mots au-dessus de quelqu'un. p : la pointe.
func _bubble(p: Vector2, lines: Array, k: float) -> void:
	var from := Strikes.base; p += from; _flat()
	var w := 0.0
	for s: String in lines: w = maxf(w, MONO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	var r := Rect2(p - Vector2(w / 2 + 16, lines.size() * 25 + 20), Vector2(w + 32, lines.size() * 25 + 12))
	r.position.x = clampf(r.position.x, cam.x + 24, cam.x + 1576 - r.size.x)
	var low := maxf(0, cam.y + 46 - r.position.y)      # sous la barre du haut
	r.position.y += low
	var page := world.wins.any(func(b: Logic.Win) -> bool: return Texts.FILES.has(b.kind) and Rect2(b.x, b.y, b.w, b.h).grow(8).intersects(Rect2(r.position - from, r.size)))
	if page and not fight: r.position.y = p.y + 96; low = 99      # elle parlerait sur ce qu'il y a à lire : ses mots vont sous elle
	draw_rect(r.grow(3), Color(.04, .03, .06, k)); draw_rect(r, Color(Color("#f3ece2"), k))
	if low < 8: draw_colored_polygon([p + Vector2(-9, -9), p + Vector2(9, -9), p + Vector2(0, 3)], Color(Color("#f3ece2"), k))
	for i in lines.size(): draw_string(MONO, r.position + Vector2(16, 25 + i * 25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(Color("#241620"), k))
	Strikes.base = from; draw_set_transform(from)

func on_stop(q: World.Program) -> void:
	if q.name not in ["idle_0", "zombie_9"]: _after = 5.2
	on_spark(q.at, Vector2.ZERO, 2, 34); on_spark(q.at, Vector2.ZERO, 1, 26)

## Sur une patrouille : ce qu'elle porte, son doute, ou la fenêtre qui la retient.
func _patrol(q: World.Patrol) -> void:
	if q.carry: _trace(q.at + Vector2(0, -58), .7)
	if q.stuck > 0:
		draw_string(TITLE, q.at + Vector2(-20 + 3 * sin(_t * 20), 14), "???", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#1b8f7c"))
		draw_arc(q.at, 40, -PI / 2, -PI / 2 + TAU * (1 - q.stuck / World.STUCK), 30, Color("#1b8f7c"), 5)
	elif q.asleep <= 0 and (q.doubt > .05 or q.heed > 0): draw_string(TITLE, q.at + Vector2(-7, -40), "!" if q.doubt > .6 else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, AMBER)

## En combat : une flèche au bord de l'écran pour ce qui en est sorti.
func _beyond() -> void:
	if fight.won or fight.dead > 0: return
	var view := Rect2(cam + Vector2(0, 36), Vector2(1600, 864))
	for f in fight.foes: if not view.grow(-4).has_point(f.at + lift(f.at)): _toward(f.at + lift(f.at), view, Color("#ffcc42") if f.state in [Fight.AIM, Fight.CHARGE] else Color("#6bf2d1"))
	if fight.lamp_off <= 0 and not view.has_point(fight.lamp + lift(fight.lamp)): _toward(fight.lamp + lift(fight.lamp), view, Color("#ff4a34"))

func _toward(to: Vector2, view: Rect2, c: Color) -> void:
	var p := to.clamp(view.position + Vector2(46, 46), view.end - Vector2(46, 46))
	var d := p.direction_to(to)
	var s := d.orthogonal()
	for g: float in [5, 0]: draw_colored_polygon([p + d * (26 + g * 1.6), p - d * (12 + g) + s * (18 + g), p - d * (12 + g) - s * (18 + g)], Color("#140a10") if g else c)

## La sortie de la forêt : un cadenas sur la porte (forest.gd, _door), puis une faille derrière elle.
func _gate() -> void:
	var r := world.exit
	var open := world.pieces.size() >= world.total()
	for j in int(r.size.y / 10) if open else 0:
		var y := r.position.y + j * 10
		var h := hash(j * 31 + int(_t * 9)) % 100 / 100.0
		var deep := (.55 + .45 * h) * r.size.x * .6
		draw_rect(Rect2(r.end.x - deep, y, deep, 10), VOID)
		if hash(j * 7 + int(_t * 9)) % 5 == 0: draw_rect(Rect2(r.end.x - deep - 8, y, 22, 10), GLITCH[j % 3])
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
		if far > 26: far = 0; draw_rect(Rect2(p + beside(p) - Vector2(2.5, 2.5), Vector2(5, 5)), Color(BLUE, .55))
	var end: Vector2 = left[-1] if left else world.target
	var k := ease(clampf(_mark / .25, 0, 1), .4)
	_with(end)
	var c := AMBER if world.holding else BLUE
	for i in 4:
		var d := Vector2.from_angle(PI / 4 + i * PI / 2) * lerpf(34, 17 + 2 * sin(_t * 5), k)
		draw_line(end + d, end + d - Vector2(signf(d.x) * 9, 0), c, 3); draw_line(end + d, end + d - Vector2(0, signf(d.y) * 9), c, 3)
	if end.distance_to(world.target) > 24: draw_circle(world.target, 5, Color("#e2482f", .7))      # trop loin, ou dans la lumière
	_with(world.at)
	if world.holding: _wait(world.at + Vector2(0, -50))

func _wait(p: Vector2) -> void:
	for i in 3: draw_rect(Rect2(p + Vector2(-15 + i * 12, -3), Vector2(6, 6)), Color(AMBER, 1.0 if int(_t * 4) % 3 == i else .4))

## ROGUE a un doute : l'anneau se referme sur elle.
func _doubting() -> void:
	var p := world.at
	draw_arc(p, 46, -PI / 2, -PI / 2 + TAU, 40, Color(AMBER, .20), 5)
	var k := world.worry()
	draw_arc(p, 46, -PI / 2, -PI / 2 + TAU * k, 40, AMBER.lerp(Color("#ff3a24"), k), 5)
	draw_string(TITLE, p + Vector2(-5, -54), "?" if k < .6 else "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, AMBER)

## Hors de vue : l'œil au-dessus d'elle se ferme peu à peu.
func _hiding() -> void:
	if fight.lost < Fight.UNSEEN or fight.won or fight.sealed or fight.dead > 0: return
	var p := fight.at + Vector2(0, -62)
	var k := clampf(fight.lost / Fight.LOSE, 0, 1)
	draw_circle(p, 25, Color(.03, .02, .06, .72)); draw_arc(p, 25, -PI / 2, -PI / 2 + TAU * k, 32, BLUE, 5)
	var lid := 9.0 * (1 - k) + 1.5
	draw_colored_polygon([p + Vector2(-15, 0), p + Vector2(0, -lid), p + Vector2(15, 0), p + Vector2(0, lid)], Color("#ff6a4a")); draw_circle(p, minf(4, lid * .6), VOID)
