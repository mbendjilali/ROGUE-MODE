extends Node2D
## Le combat à l'écran. Le décor, les fenêtres, MODE 4, les Sentinelles et le bouclier sont dessinés par le shader
## (scene.gdshader ici, world.gdshader sur la grande carte) : send() lui envoie l'état. Ici, seulement l'épée, les éclats
## et la batterie de MODE 4.

const Windows := preload("res://windows.gd")
const TITLE := preload("res://fonts/Jersey10.woff2")
const GLITCH := [Color("#d91a4d"), Color("#1a8cbf"), Color("#8c33d9")]      # les couleurs des failles
const SPARKS := [Color("#6a3aa8"), Color("#ffe2b0"), Color("#6bf2d1")]

var fight: Fight
var _bits: Array[Dictionary] = []        # éclats
var _t := 0.0
var _danger := 0.0
var _cut := 9.0                          # depuis le début du dernier coup d'épée
var _cut_id := 0
var _cut_angle := 0.0
var _cut_side := 1.0
var _cut_heavy := false
var _stars: Array[Dictionary] = []       # impacts
var _turn := 9.0                         # depuis la dernière frappe tournoyante
var _turn_id := 0
var _jabs: Array[Dictionary] = []        # les coups de la rafale, puis leurs marques au sol
var _jab := 0
var _booms: Array[Dictionary] = []       # ses cadres qui éclatent
var _was := -1
var _skid := Vector2.INF
var _thrust := 9.0                       # depuis le dernier coup dans le dos, ou la dernière riposte
var _wave := 9.0                         # …et le dernier coup chargé
var _wave_id := 0
var _gasp := 0.0                         # 1 : elle vient de finir de charger
var _ring := 0                           # crans allumés autour d'elle pendant qu'elle charge
var _lost := 9.0                         # depuis que la charge a été coupée, et combien de crans elle avait
var _lost_ring := 0
var hint := ""                           # le geste à essayer (Texts.LESSONS), tant que fight.lesson dure
var _hint_ok := 9.0
var _streak := 0.0                       # traînée de la ruée, qui s'efface
var shift := Vector2.ZERO                # coin de l'écran, quand le combat se déplace sur la grande carte
var keeper := Keeper.new()               # le mini-boss à l'écran
var beat := 0.0                          # position dans le battement, donnée par la musique

func on_spark(at: Vector2, dir: Vector2, kind: int, count: int) -> void:
	if kind == 3:
		_stars.append({p = at, a = dir.angle() + randf_range(-.5, .5), t = 0.0, k = 1.0 if count < 2 else 1.5})
		return
	for i in count:
		var a := dir.angle() + randf_range(-.9, .9) if dir != Vector2.ZERO else randf() * TAU
		var tint: Color = SPARKS[kind] if kind < 2 else GLITCH[i % 3]
		if kind == 1 and i % 3 == 0: tint = SPARKS[2]
		_bits.append({p = at + Vector2.from_angle(a) * 22, v = Vector2.from_angle(a) * randf_range(80, 520), life = randf_range(.2, .55),
			size = [Vector2(6, 6), Vector2(9, 4), Vector2(22, 8)][kind] * randf_range(.6, 1.3), color = tint})

func advance(dt: float) -> void:
	_t += dt
	_age(dt)
	for b in _stars: b.t += dt
	_stars = _stars.filter(func(b: Dictionary) -> bool: return b.t < .16)
	for b in _jabs: b.t += dt
	_jabs = _jabs.filter(func(b: Dictionary) -> bool: return b.t < 1.8)
	_salvo(fight.boss()); _ravage(fight.boss(), dt)
	_cut += dt
	if fight.swing_id != _cut_id:
		_cut_id = fight.swing_id
		if fight.swing > 0 and fight.kind != Fight.CUT: _thrust = 0; _cut = 9; _cut_angle = fight.cut_dir.angle()
		elif fight.swing > 0: _cut = 0; _cut_angle = fight.aim.angle(); _cut_side = fight.swing_side; _cut_heavy = fight.combo == 2
	_thrust += dt; _wave += dt; _gasp = maxf(0, _gasp - dt * 5)
	if fight.heavy_id != _wave_id: _wave_id = fight.heavy_id; _wave = 0
	if fight.wind >= fight.need and fight.wind - dt < fight.need: _gasp = 1
	var ring := int(12 * clampf((fight.wind - Fight.WIND_SHOWS) / (fight.need - Fight.WIND_SHOWS), 0, 1))
	_lost += dt
	if ring < _ring and fight.heavy <= 0: _lost = 0; _lost_ring = _ring
	_ring = ring
	_hint_ok = 0.0 if fight.lesson else _hint_ok + dt
	_turn += dt
	if fight.smash_id != _turn_id: _turn_id = fight.smash_id; _turn = 0
	_streak = 1.0 if fight.rushing > 0 else maxf(0, _streak - dt * 6)
	_danger = lerpf(_danger, 1.0 if fight.dead > 0 else fight.light, 1 - exp(-dt * 12))
	keeper.advance(fight.boss(), fight.at, dt)
	queue_redraw()

func _age(dt: float) -> void:
	for b in _bits: b.p += b.v * dt; b.v *= exp(-5 * dt); b.life -= dt
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.life > 0)

func glow() -> float:                    # la lampe crachote avant de se rallumer
	if fight.lamp_off <= 0: return 1.0
	return .5 if fight.lamp_off < .5 and int(_t * 24) % 3 == 0 else 0.0

## Le cœur de la lampe : deux battements rapprochés, puis une pause.
func heart(still: bool) -> float:
	if still: return 1.0
	return 1 + .16 * exp(-beat * 9) + .10 * (exp(-(beat - .268) * 9) if beat > .268 else 0.0)

func gaze() -> Vector2: return Vector2.from_angle(fight.beam) if fight.lamp_off <= 0 else Vector2.ZERO

func ended() -> bool: return fight.gone >= 1

func send(m: ShaderMaterial, still: bool) -> void:
	var box := PackedVector4Array(); box.resize(8)
	var info := PackedVector4Array(); info.resize(8)
	var n := 0
	for w in fight.panes:
		if n > 6 or fight.hunting and not Rect2(shift, Vector2(1600, 900)).grow(40).intersects(w.box): continue
		var s := w.box.size * ease(w.shown, .3)
		var p := w.box.get_center() - s / 2 - shift
		box[n] = Vector4(p.x, p.y, s.x, s.y)
		info[n] = Vector4(0, w.slot, 1.0 if w.thrown else 0.0, clampf(1 - w.hp / Fight.PANE_HP, 0, 1))
		n += 1
	if ended() and not fight.hunting:
		box[n] = _vec(Windows.DLG); info[n] = Vector4(-1, 5, 0, 0)
		n += 1
	var edge := PackedVector3Array()
	var most := 108 if fight.hunting else 72
	for s in fight.shades: edge.append_array(s)
	edge.resize(most)
	if shift: for i in most: edge[i].z += edge[i].x * shift.x + edge[i].y * shift.y
	var foe := PackedVector4Array(); foe.resize(8)
	var state := PackedVector4Array(); state.resize(8)
	var size := PackedVector3Array(); size.resize(8)
	for i in fight.foes.size():
		var f := fight.foes[i]
		var k := 0.0
		if f in fight.marked: k = 0.0
		elif f.state == Fight.AIM: k = clampf(1 - f.clock / f.warn, .01, 1)
		elif f.state == Fight.CHARGE: k = 2
		elif f.state in [Fight.SWELL, Fight.SHOVE]: k = -clampf(1 - f.clock / f.warn, .01, 1)      # négatif : il tremble, sans chemin de charge
		foe[i] = Vector4(f.at.x - shift.x, f.at.y - shift.y, f.dir.angle(), k)
		size[i] = Vector3(f.grown, Fight.reach_of(f), 1.0 if f.big or f.under else 0.0)
		state[i] = Vector4(float(f.hp) / (Fight.BOSS_HP if f.boss else Fight.BIG_HP if f.big else Fight.FOE_HP), clampf(1 - f.clock / .9, 0, 1) if f.state == Fight.ARRIVE else clampf((f.clock - Fight.AIR + .2) / .2, 0, 1) if f.state == Fight.AWAY else 1.0,
			1.0 if f.state == Fight.STUNNED else 0.0, 1.0 if f.flash > 0 else 0.0)
	var c := fight.shield_center() - shift
	var body := PackedVector2Array(fight.trail)
	for i in body.size(): body[i] -= shift
	var alive := .82 + .18 * fight.ink / fight.full
	if fight.dead > 0: alive = maxf(0, fight.dead / 1.3 - .25)
	elif fight.safe_for > 0 and not still and int(_t * 18) % 2 == 0: alive *= .75
	var t := 0.0 if still else _t
	keeper.send(m, fight.boss(), shift); m.set_shader_parameter("keep_at", fight.foes.find(fight.boss()))
	var values := {process = 0.0, wild = 1.0, mood = 0.0 if fight.trap > 0 else 1.0, box = box, info = info, nb = n, ns = mini(fight.shades.size(), most / 6), edge = edge, foe = foe, foe_is = state, nf = fight.foes.size(),
		foe_size = Vector3(Fight.FOE_BOX.x, Fight.FOE_BOX.y, Fight.FOE), foe_big = size, evil = 1 - fight.dusk,
		beam = Vector3(fight.beam, fight.cone, glow() * heart(still)), shield_worn = 1 - fight.shield / Fight.SHIELD_HP, shield_up = clampf(fight.guard_for / .07, 0, 1), shield_size = Fight.SHIELD,
		shield = Vector4(c.x, c.y, fight.aim.angle(), (2 if fight.guard_for < Fight.PERFECT else 1) if fight.guarding else 0),
		body = body, look = Vector2.ZERO if fight.trap > 0 else fight.aim, danger = _danger, alive = alive, gone = fight.gone,
		wink = 1.25 if fight.light > 0 or fight.guarding else clampf(absf(fmod(t * .27 + .2 * sin(t * .4), 1) - .5) * 26, .08, 1)}
	for k: String in values: m.set_shader_parameter(k, values[k])

## Ce que la hauteur du sol déplace à l'écran. Rien ici ; world_view.gd le calcule pour la forêt.
func lift(_p: Vector2) -> Vector2: return Vector2.ZERO
## Tout ce qui se dessine ensuite est posé sur le sol, à cet endroit.
func _on(p: Vector2) -> void: Strikes.base = lift(p); draw_set_transform(Strikes.base)
func _flat() -> void: Strikes.base = Vector2.ZERO; draw_set_transform(Vector2.ZERO)

static func _vec(r: Rect2) -> Vector4: return Vector4(r.position.x, r.position.y, r.size.x, r.size.y)

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if fight == null: return
	for f in fight.foes: if f.boss: _frame_of(f); _lane(f)
	for f in fight.foes: if f.state == Fight.SHOVE: _on(f.at); _pushing(f)
	var o := fight.boss(); var body := Rect2(o.at - Fight.FOE_BOX * o.grown, Fight.FOE_BOX * o.grown * 2).grow(14) if o else Rect2()
	for b in _jabs: if b.t > .03 and not body.has_point(b.p): Strikes.scar(self, b.p, b.t, 1.8 if b.last else 1.0)      # pas par-dessus lui
	for b in _booms: Strikes.boom(self, b.p, b.t, b.landing)
	if o and o.state == Fight.CHARGE: Strikes.bow(self, o.at + o.dir * (Fight.FOE * o.k + 34), o.dir.angle(), _t)
	for b in _jabs: if b.near > 0: Strikes.lance(self, b.p, b.a, b.t, b.near, 1.12 if b.last else 1.0)
	for b in _jabs: if b.near > 0: Strikes.hit(self, b.p, b.a, b.t, 1.6 if b.last else 1.0)
	_draw_bits()
	for b in _stars: _on(b.p); _star(b)
	_flat()
	for f in fight.foes: if f.boss and f.state != Fight.AWAY and Fight.waking(f) >= Fight.TORN: _locks(f)
	if fight.dead > 0 or fight.won or fight.trap > 0: return
	for f in fight.foes: if f.big and f.state != Fight.ARRIVE: _on(f.at); _name(f)
	_on(fight.at)
	if fight.rampage > 0: _selection()
	else:
		if _streak > 0: _rush()
		if _wave < .3: Strikes.wave(self, fight.heavy_from + fight.heavy_dir * 14, fight.heavy_dir.angle(), _wave)
		if _thrust < .2: Strikes.thrust(self, fight.at, _cut_angle, _thrust)
		_sword()
		if _lost < .4: _scatter()
	_flat(); _command_line(); _on(fight.at)
	var y := 36.0
	if fight.ink < fight.full - 1: _battery(); y += 14
	if fight.shield < Fight.SHIELD_HP: y = _bar(y, fight.shield / Fight.SHIELD_HP, Color("#8d877c") if fight.broken > 0 else Color("#f6f1ea"))
	if fight.spent and fight.rush_rest > 0: y = _bar(y, 1 - fight.rush_rest / Fight.SMASH_REST, Color("#b27bf0"))
	if fight.fury > 0:
		var full := fight.fury >= Fight.FURY
		_bar(y, fight.fury / Fight.FURY, Color("#fff3c4") if full and int(_t * 8) % 2 == 0 else Color("#ec6a33"))
		if full: draw_string(TITLE, fight.at + Vector2(36, y + 10), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#fff3c4"))
	_flat()

func _draw_bits() -> void:
	for b in _bits:
		var p: Vector2 = ((b.p + lift(b.p)) / 3).round() * 3
		draw_rect(Rect2(p - b.size / 2, b.size), Color(b.color, minf(1, b.life * 5)))

func _bar(y: float, k: float, c: Color) -> float:
	var p := (fight.at + Vector2(-31, y)).round()
	draw_rect(Rect2(p, Vector2(62, 7)), Color("#1a0f16"))
	draw_rect(Rect2(p + Vector2(1.5, 1.5), Vector2(59 * clampf(k, 0, 1), 4)), c)
	return y + 9

## Jusqu'où va l'attaque du mini-boss : le cadre exact de Fight.frame_of, qui se remplit, puis vire au jaune.
func _frame_of(f: Fight.Foe) -> void:
	if f.state != Fight.SWELL and f.state != Fight.AWAY: return
	var air := f.state == Fight.AWAY
	var k := clampf(1 - f.clock / f.warn, 0, 1)
	var r := Fight.frame_of(f.spot if air else f.at, Fight.LAND_SIZE if air else Fight.MAX_SIZE)
	var set_ := f.clock < (Fight.AIR_LOCK if air else .25)
	var c := Color("#ffcc42") if set_ else Color("#6bf2d1")
	draw_rect(r, Color(c, .10 if not set_ else .34))
	draw_rect(Rect2(r.get_center() - r.size / 2 * k, r.size * k), Color(c, .16))
	var corner := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = corner[i]
		var d := a.direction_to(corner[(i + 1) % 4])
		var length := a.distance_to(corner[(i + 1) % 4])
		var at := fmod(_t * 90, 28) - 14
		while at < length: draw_line(a + d * maxf(at, 0), a + d * minf(at + 14, length), c, 4); at += 28
		draw_line(a, a + d * 34, c, 8); draw_line(corner[(i + 1) % 4], corner[(i + 1) % 4] - d * 34, c, 8)

## Le couloir de sa rafale : le même que Fight.in_lane. Il se remplit, puis vire au jaune quand la direction est fixée.
func _lane(f: Fight.Foe) -> void:
	if f.state != Fight.POINT and f.state != Fight.STAB: return
	var far := Fight.lane_of(f)
	var set_ := f.state == Fight.STAB or f.clock < Fight.STAB_LOCK
	var c := Color("#ffcc42") if set_ else Color("#6bf2d1")
	var side := f.dir.orthogonal() * Fight.STAB_HALF
	var box := func(from: float, to: float, k: float) -> PackedVector2Array: return PackedVector2Array([f.at + f.dir * from - side * k, f.at + f.dir * to - side * k, f.at + f.dir * to + side * k, f.at + f.dir * from + side * k])
	draw_colored_polygon(box.call(60, far, 1), Color(c, .24 if f.state == Fight.STAB else .42 if set_ else .10))      # jaune franc : sur la piste bleue, un voile pâle devient gris
	if f.state == Fight.POINT: draw_colored_polygon(box.call(60, lerpf(61, far, clampf(1 - f.clock / f.warn, 0, 1)), 1), Color(c, .16))
	for s: float in [-1, 1]:
		var at := fmod(_t * 120, 28) - 14
		while at < far - 60: draw_line(f.at + f.dir * (60 + maxf(at, 0)) + side * s, f.at + f.dir * (60 + minf(at + 14, far - 60)) + side * s, c, 4); at += 28
	for i in 3:                          # vers où : trois chevrons au bout
		var tip := f.at + f.dir * (far - i * 26)
		draw_polyline([tip - f.dir * 20 - side * .55, tip, tip - f.dir * 20 + side * .55], Color(c, 1 - i * .3), 6)

## Un coup de plus dans la rafale : une patte part, chacune à sa place dans le couloir. Au dernier, les quatre partent en éventail.
func _salvo(f: Fight.Foe) -> void:
	var now := f.beat if f and f.state == Fight.STAB else 0
	if now > _jab:
		var last := now == Fight.STABS; var far: float = Fight.STAB_REACH * Strikes.FAR[now - 1]; var side := f.dir.orthogonal() * Fight.STAB_HALF
		for i in 4 if last else 1:
			var p: Vector2 = f.at + f.dir * far + side * (Strikes.OFF[now - 1] if not last else (i - 1.5) * .55); var from: Vector2 = f.at + side * (Strikes.OFF[now - 1] * .55 if not last else (i - 1.5) * 1.1)
			_jabs.append({p = p, a = from.angle_to_point(p), t = 0.0, near = maxf(60, from.distance_to(p) - 72), last = last and i == 1})
	_jab = now

## Ses autres attaques : le cadre qui éclate, et les sillons de sa charge.
func _ravage(f: Fight.Foe, dt: float) -> void:
	for b in _booms: b.t += dt
	_booms = _booms.filter(func(b: Dictionary) -> bool: return b.t < .4)
	var now := f.state if f else -1
	if now == Fight.BLOW and _was != now: _booms.append({p = f.at, t = 0.0, landing = f.wide < Fight.MAX_SIZE - .1})
	if now == Fight.CHARGE:
		if _was != now or _skid.distance_to(f.at) > 58:
			_skid = f.at
			for s: float in [-1, 1]: _jabs.append({p = f.at - f.dir * 60 + f.dir.orthogonal() * s * 58, a = 0.0, t = .2, near = 0.0, last = false})
	_was = now

## Le geste à essayer, sur la même ligne de commande. Réussi, il s'allume et s'en va.
func _try_it() -> void:
	var a := clampf((1.2 - _hint_ok) * 4, 0, 1); var done := _hint_ok > 0; var wide := TITLE.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 26
	var p := shift + Vector2(800 - wide / 2, 868)
	draw_rect(Rect2(p + Vector2(-14, -27), Vector2(wide + 28, 38)), Color(.05, .03, .08, .82 * a))
	draw_string(TITLE, p, ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#5cc8ff", a))
	draw_string(TITLE, p + Vector2(26, 0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#8dffb0" if done else "#ffd257", a))

## L'enchaînement, comme une ligne de commande : chaque geste qui touche s'y ajoute. Un nouveau s'allume, un geste répété se compte.
func _command_line() -> void:
	if hint and _hint_ok < 1.2: _try_it()
	var k := clampf((fight.line_t + .5) * 3, 0, 1)
	if k <= 0 or fight.line.size() < 2: return
	var words: Array = []                 # [mot, combien, nouveau]
	for i in fight.line.size():
		var what := fight.line[i]
		if words and words[-1][0] == what: words[-1][1] += 1
		else: words.append([what, 1, what not in fight.line.slice(maxi(0, i - 4), i)])
	words = words.slice(-6)
	var wide := 26.0
	for w: Array in words: w.append("%s%s" % [Texts.MOVES[w[0]], " x%d" % w[1] if w[1] > 1 else ""]); w.append(TITLE.get_string_size(w[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x); wide += w[4] + 30
	var p := shift + Vector2(800 - wide / 2, 812 if fight.sealed else 822 if hint and _hint_ok < 1.2 else 868); var fresh := fight.line_t > Fight.LINE - .12
	draw_rect(Rect2(p + Vector2(-14, -27), Vector2(wide + 10, 38)), Color(.05, .03, .08, .82 * k)); draw_rect(Rect2(p + Vector2(-14, 11), Vector2((wide + 10) * clampf(fight.line_t / Fight.LINE, 0, 1), 3)), Color("#5cc8ff", k))
	draw_string(TITLE, p, ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#5cc8ff", k)); p.x += 26
	for i in words.size():
		var w: Array = words[i]; var last := i == words.size() - 1
		draw_string(TITLE, p + Vector2(0, -4 if last and fresh else 0), w[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(Color.WHITE if last and fresh else Color("#ffd257") if w[2] else Color("#d9d3e2") if w[1] < 3 else Color("#8a8098"), k)); p.x += w[4]
		if not last: draw_string(TITLE, p + Vector2(9, 0), "|", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#5cc8ff", .8 * k))
		p.x += 30

## Une Sentinelle va pousser la fenêtre : deux chevrons disent de quel côté.
func _pushing(f: Fight.Foe) -> void:
	var c := Color("#ffcc42") if f.clock < f.warn * .32 else Color("#6bf2d1")
	for i in 2:
		var tip := f.at + f.dir * (54 + i * 22 + 10 * fmod(_t * 3, 1))
		draw_polyline([tip - f.dir * 14 - f.dir.orthogonal() * 20, tip, tip - f.dir * 14 + f.dir.orthogonal() * 20], c, 6)

## Les cadenas de la porte ferment son blindage.
func _locks(f: Fight.Foe) -> void:
	if f.grown > f.k * 1.3: return
	for i in Fight.BOSS_LOCKS - f.stage:
		var p := f.at + Vector2((i - 1) * 12.5, 10.2 + 12.2 * keeper.doors).rotated(keeper.tilt) * f.grown      # posés sur le volet du bas, ils coulissent avec lui
		Windows.padlock(self, p, 3, Color("#fff3c4") if f.flash > 0 and i == Fight.BOSS_LOCKS - f.stage - 1 else Color("#e8b04a"))

## Le super-sbire porte son nom dans sa barre de titre.
func _name(f: Fight.Foe) -> void:
	if f.state == Fight.AWAY: return
	if f.boss:                           # planté, il l'affiche au-dessus de lui, comme une barre de titre
		if not f.frozen(): return
		var r := Rect2(f.at + Vector2(-78, -Fight.FOE_BOX.y * f.grown - 34), Vector2(156, 24))
		draw_rect(r.grow(2), Color("#1a0f16")); draw_rect(r, Color("#e9e2da"))
		draw_string(TITLE, r.position + Vector2(0, 18), Texts.BOSS_FROZEN, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Color("#7a2a2a"))
		return
	draw_string(TITLE, f.at + Vector2(-Fight.FOE_BOX.x * f.grown + 38, -Fight.FOE_BOX.y * f.grown + 12.5), Texts.T_ROGUE, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#efe6da"))

## Le super-combo : le rectangle de sélection du bureau s'étire, puis les curseurs frappent tout ce qu'il contient.
func _selection() -> void:
	var t := Fight.SUPER_DRAW + Fight.SUPER_BEAT * Fight.SUPER_HITS + .12 - fight.rampage
	var k := ease(clampf(t / Fight.SUPER_DRAW, 0, 1), .3)
	var r := Rect2(fight.super_at - Fight.SUPER_BOX * k, Fight.SUPER_BOX * 2 * k)
	r = r.intersection(Rect2(shift + Fight.FIELD.position, Fight.FIELD.size).grow(-3))
	draw_rect(r, Color(1, .62, .30, .20))
	var corner := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:                          # les pointillés défilent
		var a: Vector2 = corner[i]
		var dir := a.direction_to(corner[(i + 1) % 4])
		var length := a.distance_to(corner[(i + 1) % 4])
		var at := fmod(_t * 60, 16) - 8
		while at < length:
			draw_line(a + dir * maxf(at, 0), a + dir * minf(at + 8, length), Color("#fff3e0"), 3)
			at += 16
	for f in fight.marked:
		draw_rect(Rect2(f.at - Fight.FOE_BOX * f.k, Fight.FOE_BOX * f.k * 2).grow(5), Color("#ffb070"), false, 3)
		if fight.beats == 0: continue
		var side := Vector2.from_angle(fight.beats * 2.4 + f.place)
		var on := 1 - fmod(maxf(0, t - Fight.SUPER_DRAW) / Fight.SUPER_BEAT, 1)
		draw_line(f.at - side * 74 * f.k, f.at + side * 74 * f.k, Color(1, .96, .88, on), 7 * on + 1)
		_arrow(f.at + side * 74 * f.k, side.angle(), 1)
	_arrow(r.end if k < 1 else fight.at + fight.aim * 60, -1.98, 1)

## Sa vie, avec les couleurs de la batterie du moniteur.
func _battery() -> void:
	var p := (fight.at + Vector2(-31, 36)).round()
	var left := fight.ink / fight.full
	var c := Color("#86b84a") if left > .6 else Color("#efa531") if left > .34 else Color("#d8402c")
	draw_rect(Rect2(p, Vector2(62, 11)), Color("#f2e6dc"))
	draw_rect(Rect2(p + Vector2(62, 3), Vector2(3, 5)), Color("#f2e6dc"))
	draw_rect(Rect2(p + Vector2(1.5, 1.5), Vector2(59, 8)), Color("#1a0f16"))
	for i in 10:
		if i < ceili(left * 10): draw_rect(Rect2(p + Vector2(3 + i * 5.7, 3), Vector2(4.5, 5)), c)

func _pointer(a: float, tip: float, alpha: float) -> void: _arrow(fight.at + Vector2.from_angle(a) * tip, a, alpha)

## size : 0, 1 ou 2, les trois lames peintes.
func _arrow(at: Vector2, a: float, alpha: float, size := 0) -> void:
	Strikes.blade(self, at, a, size, Color(1, 1, 1, alpha) if size == 0 or fight.wind < fight.need or int(_t * 16) % 2 else Color(.62, .86, 1, alpha))

## Un curseur de souris volé. Son coup est un grand croissant blanc qui balaie, s'affine et disparaît en un instant,
## dans un sens puis dans l'autre ; le troisième est double.
## Au repos, la pointe montre toujours la souris : c'est là qu'ira le coup, et la ruée.
const CUT := .20                         # durée du dessin ; le coup lui-même porte pendant Fight.SWING
const TURN := .30

func _sword() -> void:
	var aim := fight.aim.angle()
	if _turn < TURN:
		_whirl()
		return
	if fight.rushing > 0:
		_pointer(fight.rush_dir.angle(), 92, 1)
		return
	if fight.guarding:                   # sur le côté du bouclier
		_arrow(fight.at + fight.aim * 50 + fight.aim.orthogonal() * 66, aim, 1)
		return
	if _thrust < .13 or _wave < .13:     # elle est au bout de son coup
		_arrow(fight.at + Vector2.from_angle(_cut_angle if _thrust < _wave else fight.heavy_dir.angle()) * 104, _cut_angle if _thrust < _wave else fight.heavy_dir.angle(), 1, 0 if _thrust < _wave else 2)
		return
	if fight.wind > Fight.WIND_SHOWS:    # elle charge : la lame grandit, tirée en arrière, et la lumière s'y rassemble
		var k := clampf((fight.wind - Fight.WIND_SHOWS) / (fight.need - Fight.WIND_SHOWS), 0, 1); var tip := fight.at + fight.aim * lerpf(66, 92, k) + (Vector2(randf() - .5, randf() - .5) * 5 if k >= 1 else Vector2.ZERO)
		for i in 9:
			var u := fposmod(_t * 2.6 + i / 9.0, 1); var from := Vector2.from_angle(i * 2.4 + floorf(_t * 2.6 + i / 9.0)) * 84 * (1 - u)
			var q := ((tip - fight.aim * 26 + from) / 3).round() * 3
			draw_rect(Rect2(q, Vector2(6, 6) if u < .6 else Vector2(3, 3)), Color(Strikes.COLD[1 if i % 2 else 2], k * u))
		if k >= 1:                       # jusqu'où ira le coup
			for s: float in [-1, 1]:
				for i in 6: draw_line(fight.at + fight.aim * (96 + i * 28) + fight.aim.orthogonal() * s * Fight.HEAVY_HALF, fight.at + fight.aim * (108 + i * 28) + fight.aim.orthogonal() * s * Fight.HEAVY_HALF, Color(Strikes.COLD[2], .55 - i * .07), 3)
		_ticks(k)
		if _gasp > 0: draw_arc(tip, 20 + 50 * (1 - _gasp), 0, TAU, 28, Color(Strikes.COLD[1], _gasp), 5)
		_arrow(tip, aim, 1, 0 if k < .3 else 1 if k < 1 else 2)
		return
	var size := Fight.REACH * (1.42 if _cut_heavy else 1.2)
	if _cut >= CUT:                      # elle revient du coup vers la souris
		var k := ease(clampf((_cut - CUT) / .10, 0, 1), .4)
		_pointer(lerp_angle(_cut_angle + 1.25 * _cut_side, aim, k), lerpf(size * .80, 68, k), 1)
		if k >= 1: Strikes.glint(self, fight.at + fight.aim * 68, aim, fmod(_t, 2.0))
		return
	if _cut_heavy: _crescent(size * .72, .42, _cut - .03, .55)
	_crescent(size, .40 if _cut_heavy else .34, _cut, 1)
	var lead := lerpf(-1.25, 1.25, ease(clampf(_cut / .07, 0, 1), .5)) * _cut_side
	_pointer(_cut_angle + lead, size * .80, 1)

## La charge : douze crans s'allument autour d'elle. Pleine, tout clignote ; coupée, ils s'éparpillent.
func _ticks(k: float) -> void:
	for i in 12:
		if i >= _ring and k < 1: continue
		var p := ((fight.at + Vector2.from_angle(i * TAU / 12 - PI / 2) * (46 + 5 * _gasp)) / 3).round() * 3
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color(.05, .03, .08, .75))
		draw_rect(Rect2(p - Vector2(4.5, 4.5), Vector2(9, 9)), Strikes.COLD[2] if k < 1 else Color.WHITE if int(_t * 14 + i) % 2 else Strikes.COLD[1])

func _scatter() -> void:
	for i in _lost_ring:
		var p := ((fight.at + Vector2.from_angle(i * TAU / 12 - PI / 2) * (46 + 210 * _lost)) / 3).round() * 3 + Vector2(0, 260 * _lost * _lost)
		draw_rect(Rect2(p - Vector2(4.5, 4.5), Vector2(9, 9)), Color("#8a8098", 1 - _lost / .4))

## La ruée laisse une traînée claire, et deux traits de vitesse.
func _rush() -> void:
	var end := fight.at - fight.rush_dir * 20 if fight.rushing > 0 else fight.rush_from + fight.rush_dir * Fight.RUSH_SPEED * Fight.RUSH_TIME * .9
	var side := fight.rush_dir.orthogonal()
	if fight.rush_from.distance_to(end) < 12: return
	draw_colored_polygon([fight.rush_from, end + side * 17 * _streak, end - side * 17 * _streak], Color(1, .97, .92, .34 * _streak))
	for s: float in [-1, 1]:
		var from := fight.rush_from.lerp(end, .30) + side * 27 * s
		draw_line(from, from.lerp(end + side * 27 * s, .85), Color(1, .97, .92, .60 * _streak), 3)

## La frappe tournoyante : un anneau blanc et violet fait le tour d'elle, l'épée devant.
func _whirl() -> void:
	var a := fight.rush_dir.angle()
	var size := Fight.SMASH_REACH * 1.08
	_crescent(size * .66, .34, _turn - .04, .5, a + 1.2, PI - .1, 1, TURN - .04)
	_crescent(size, .30, _turn, 1, a, PI - .1, 1, TURN)
	_pointer(a + lerpf(-PI, PI, ease(clampf(_turn / .13, 0, 1), .6)), size * .84, 1)

## Un croissant : bord extérieur en arc, épais au milieu, pointu aux deux bouts. L'arrière rattrape l'avant.
## half : demi-ouverture ; au-delà d'un coup simple, il fait le tour et prend la couleur des failles.
## Où elle est.
func _me() -> Vector2: return fight.at

func _crescent(r: float, thick: float, t: float, alpha: float, angle := _cut_angle, half := 1.3, way := _cut_side, life := CUT) -> void:
	if t <= 0: return
	var quick := .07 if half < 2 else .13
	var head := ease(clampf(t / quick, 0, 1), .5)
	var tail := ease(clampf((t - quick * .7) / (life - quick * .7), 0, 1), 1.6)
	if head - tail < .02: return
	var fat := thick * (1 - .75 * clampf((t - quick) / (life - quick), 0, 1))
	var steps := 18 if half < 2 else 44
	for layer in 2:                      # une lueur chaude, puis le blanc
		var grow := 9.0 if layer == 0 else 0.0
		var line: PackedVector2Array = []
		for side in 2:
			for i in steps + 1:
				var k := lerpf(tail, head, float(i if side == 0 else steps - i) / steps)
				var a := lerpf(-half, half, k)
				var body := pow(maxf(0, sin(PI * inverse_lerp(tail, head, k))), .75)
				var arc := r * (1 + .06 * cos(a * 1.2)) if half < 2 else r
				var reach := arc + grow * body if side == 0 else arc - (r * fat + grow) * body - .4
				line.append(_me() + Vector2.from_angle(angle + a * way) * reach)
		if Geometry2D.triangulate_polygon(line).is_empty(): continue
		draw_colored_polygon(line, Color(Color(1, .62, .34) if half < 2 else Color(.70, .36, 1), .30 * alpha if half < 2 else .45 * alpha) if layer == 0 else Color(1, .985, .95, .96 * alpha))

## Là où l'épée touche : une étoile blanche étirée dans le sens du coup.
func _star(b: Dictionary) -> void:
	var k: float = 1 - b.t / .16
	for ray: Array in [[0.0, 92.0], [PI / 2, 40.0], [.75, 30.0], [-.75, 30.0]]:
		var along: Vector2 = Vector2.from_angle(b.a + ray[0]) * ray[1] * b.k * (1.25 - .25 * k)
		var wide: Vector2 = along.orthogonal().normalized() * 7 * b.k * k
		draw_colored_polygon([b.p + along, b.p + wide, b.p - along, b.p - wide], Color(1, .98, .93, minf(1, k * 1.6)))
