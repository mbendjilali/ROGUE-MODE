extends Node2D
## Le combat à l'écran. Le bureau, les fenêtres, MIA, les Sentinelles et le bouclier sont dessinés par scene.gdshader,
## le même que les puzzles : send() lui envoie l'état. Ici, seulement l'épée, les éclats et la batterie de MIA.

const TITLE := preload("res://fonts/Jersey10.woff2")
const POINTER := [Vector2(0, 0), Vector2(0, 17), Vector2(4, 13), Vector2(7, 20), Vector2(10, 19), Vector2(7, 12), Vector2(12, 12)]
const GLITCH := [Color("#d91a4d"), Color("#1a8cbf"), Color("#8c33d9")]      # les couleurs des failles
const SPARKS := [Color("#6a3aa8"), Color("#ffe2b0"), Color("#6bf2d1")]
const GONE := Vector4(-9000, -9000, 1, 1)

var fight: Fight
var _bits: Array[Dictionary] = []        # éclats
var _t := 0.0
var _danger := 0.0
var beat := 0.0                          # position dans le battement, donnée par la musique

func on_spark(at: Vector2, dir: Vector2, kind: int, count: int) -> void:
	for i in count:
		var a := dir.angle() + randf_range(-.9, .9) if dir != Vector2.ZERO else randf() * TAU
		var tint: Color = SPARKS[kind] if kind < 2 else GLITCH[i % 3]
		if kind == 1 and i % 3 == 0: tint = SPARKS[2]
		_bits.append({p = at + Vector2.from_angle(a) * 22, v = Vector2.from_angle(a) * randf_range(80, 520), life = randf_range(.2, .55),
			size = [Vector2(6, 6), Vector2(9, 4), Vector2(22, 8)][kind] * randf_range(.6, 1.3), color = tint})

func advance(dt: float) -> void:
	_t += dt
	for b in _bits: b.p += b.v * dt; b.v *= exp(-5 * dt); b.life -= dt
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.life > 0)
	_danger = lerpf(_danger, 1.0 if fight.dead > 0 else fight.light, 1 - exp(-dt * 12))
	queue_redraw()

func glow() -> float:                    # la lampe crachote avant de se rallumer
	if fight.lamp_off <= 0: return 1.0
	return .5 if fight.lamp_off < .5 and int(_t * 24) % 3 == 0 else 0.0

## Le cœur de la lampe : deux battements rapprochés, puis une pause.
func heart(still: bool) -> float:
	if still: return 1.0
	return 1 + .16 * exp(-beat * 9) + .10 * (exp(-(beat - .268) * 9) if beat > .268 else 0.0)

func gaze() -> Vector2: return Vector2.from_angle(fight.beam) if fight.lamp_off <= 0 else Vector2.ZERO

func ended() -> bool: return fight.gone >= 1

## Ce qui ne sert qu'au combat, à l'arrêt : le shader redevient celui des puzzles.
static func clear(m: ShaderMaterial) -> void:
	for k: Array in [["beam", Vector3(0, 10, 1)], ["ns", 0], ["nf", 0], ["shield", Vector4.ZERO], ["evil", 0.0]]: m.set_shader_parameter(k[0], k[1])

func send(m: ShaderMaterial, still: bool) -> void:
	var box := PackedVector4Array(); box.resize(8)
	var info := PackedVector4Array(); info.resize(8)
	var n := 0
	for w in fight.panes:
		var s := w.box.size * ease(w.shown, .3)
		var p := w.box.get_center() - s / 2
		box[n] = Vector4(p.x, p.y, s.x, s.y)
		info[n] = Vector4(0, w.slot, 1.0 if w.thrown else 0.0, clampf(1 - w.hp / Fight.PANE_HP, 0, 1))
		n += 1
	if ended():
		box[n] = Vector4(Game.DLG.position.x, Game.DLG.position.y, Game.DLG.size.x, Game.DLG.size.y)
		info[n] = Vector4(.3, 5, 0, 0)
		n += 1
	var edge := PackedVector3Array()
	for s in fight.shades: edge.append_array(s)
	edge.resize(72)
	var foe := PackedVector4Array(); foe.resize(8)
	var state := PackedVector4Array(); state.resize(8)
	var size := PackedVector2Array(); size.resize(8)
	for i in fight.foes.size():
		var f := fight.foes[i]
		var k := 0.0
		if f in fight.marked: k = 0.0
		elif f.state == Fight.AIM: k = clampf(1 - f.clock / f.warn, .01, 1)
		elif f.state == Fight.CHARGE: k = 2
		foe[i] = Vector4(f.at.x, f.at.y, f.dir.angle(), k)
		size[i] = Vector2(f.k, Fight.reach_of(f))
		state[i] = Vector4(float(f.hp) / (Fight.BIG_HP if f.big else Fight.FOE_HP), clampf(1 - f.clock / .9, 0, 1) if f.state == Fight.ARRIVE else 1.0,
			1.0 if f.state == Fight.STUNNED else 0.0, 1.0 if f.flash > 0 else 0.0)
	var c := fight.shield_center()
	var body := PackedVector2Array(fight.trail)
	var alive := .82 + .18 * fight.ink / Fight.INK
	if fight.dead > 0: alive = maxf(0, fight.dead / 1.3 - .25)
	elif fight.safe_for > 0 and not still and int(_t * 18) % 2 == 0: alive *= .75
	var t := 0.0 if still else _t
	var values := {box = box, info = info, nb = n, ns = fight.shades.size(), edge = edge, foe = foe, foe_is = state, nf = fight.foes.size(),
		foe_size = Vector3(Fight.FOE_BOX.x, Fight.FOE_BOX.y, Fight.FOE), foe_big = size, evil = 1.0,
		beam = Vector3(fight.beam, fight.cone, glow() * heart(still)), shield_worn = 1 - fight.shield / Fight.SHIELD_HP, shield_size = Fight.SHIELD,
		shield = Vector4(c.x, c.y, fight.aim.angle(), (2 if fight.guard_for < Fight.PERFECT else 1) if fight.guarding else 0),
		body = body, look = fight.aim, danger = _danger, alive = alive, gone = fight.gone, openk = fight.opened,
		wink = 1.25 if fight.light > 0 or fight.guarding else clampf(absf(fmod(t * .27 + .2 * sin(t * .4), 1) - .5) * 26, .08, 1),
		nc = 0, ghost = Vector3.ZERO, scan = Vector3(-999, 0, 0)}
	for k: String in values: m.set_shader_parameter(k, values[k])

func rift() -> Vector4:
	return Vector4(Fight.EXIT.position.x, Fight.EXIT.position.y, Fight.EXIT.size.x, Fight.EXIT.size.y) if fight.won else GONE

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if fight == null: return
	for b in _bits:
		var p: Vector2 = (b.p / 3).round() * 3
		draw_rect(Rect2(p - b.size / 2, b.size), Color(b.color, minf(1, b.life * 5)))
	if fight.dead > 0 or fight.won: return
	for f in fight.foes: if f.big and f.state != Fight.ARRIVE: _name(f)
	if fight.rampage > 0: _selection()
	else: _sword()
	var y := 36.0
	if fight.ink < Fight.INK - 1: _battery(); y += 14
	if fight.shield < Fight.SHIELD_HP: y = _bar(y, fight.shield / Fight.SHIELD_HP, Color("#8d877c") if fight.broken > 0 else Color("#f6f1ea"))
	if fight.fury > 0:
		var full := fight.fury >= Fight.FURY
		_bar(y, fight.fury / Fight.FURY, Color("#fff3c4") if full and int(_t * 8) % 2 == 0 else Color("#ec6a33"))
		if full: draw_string(TITLE, fight.at + Vector2(36, y + 10), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#fff3c4"))

func _bar(y: float, k: float, c: Color) -> float:
	var p := (fight.at + Vector2(-31, y)).round()
	draw_rect(Rect2(p, Vector2(62, 7)), Color("#1a0f16"))
	draw_rect(Rect2(p + Vector2(1.5, 1.5), Vector2(59 * clampf(k, 0, 1), 4)), c)
	return y + 9

## Le super-sbire porte son nom dans sa barre de titre.
func _name(f: Fight.Foe) -> void:
	draw_string(TITLE, f.at + Vector2(-Fight.FOE_BOX.x * f.k + 38, -Fight.FOE_BOX.y * f.k + 12.5), Texts.T_ANTI, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#efe6da"))

## Le super-combo : le rectangle de sélection du bureau s'étire, puis les curseurs frappent tout ce qu'il contient.
func _selection() -> void:
	var t := Fight.SUPER_DRAW + Fight.SUPER_BEAT * Fight.SUPER_HITS + .12 - fight.rampage
	var k := ease(clampf(t / Fight.SUPER_DRAW, 0, 1), .3)
	var r := Rect2(fight.super_at - Fight.SUPER_BOX * k, Fight.SUPER_BOX * 2 * k)
	r = r.intersection(Fight.FIELD.grow(-3))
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
	var left := fight.ink / Fight.INK
	var c := Color("#86b84a") if left > .6 else Color("#efa531") if left > .34 else Color("#d8402c")
	draw_rect(Rect2(p, Vector2(62, 11)), Color("#f2e6dc"))
	draw_rect(Rect2(p + Vector2(62, 3), Vector2(3, 5)), Color("#f2e6dc"))
	draw_rect(Rect2(p + Vector2(1.5, 1.5), Vector2(59, 8)), Color("#1a0f16"))
	for i in 10:
		if i < ceili(fight.ink / 10): draw_rect(Rect2(p + Vector2(3 + i * 5.7, 3), Vector2(4.5, 5)), c)

func _pointer(a: float, tip: float, alpha: float) -> void: _arrow(fight.at + Vector2.from_angle(a) * tip, a, alpha)

func _arrow(at: Vector2, a: float, alpha: float) -> void:
	var turn := a - Vector2(-.4, -.917).angle()
	var shape: PackedVector2Array = []
	for p: Vector2 in POINTER: shape.append(at + (p * 2.1).rotated(turn))
	draw_colored_polygon(shape, Color(Color("#fff8ee"), alpha))
	if alpha < 1: return
	shape.append(shape[0])
	draw_polyline(shape, Color(Color("#1a0f16"), alpha), 2.5, true)

## Un curseur de souris volé. Son coup laisse une traînée de curseurs, comme l'option « pointer trails » de l'époque.
func _sword() -> void:
	if fight.swing <= 0:
		if fight.guarding: _pointer(fight.aim.angle() + 2.2, 62, 1)
		else: _pointer(fight.aim.angle() + .95, 66, 1)
		return
	var k := ease(1 - fight.swing / Fight.SWING, .45)
	var heavy := fight.combo == 2
	var reach := Fight.REACH * (1.2 if heavy else 1.0)
	var from := fight.aim.angle() - Fight.ARC * fight.swing_side
	var a := lerpf(from, fight.aim.angle() + Fight.ARC * fight.swing_side, k)
	var arc: PackedVector2Array = []
	for i in 13: arc.append(fight.at + Vector2.from_angle(lerpf(from, a, i / 12.0)) * reach)
	for i in 13: arc.append(fight.at + Vector2.from_angle(lerpf(a, from, i / 12.0)) * reach * lerpf(.55, .92, i / 12.0))
	if k > .08: draw_colored_polygon(arc, Color(1, .90, .74, .5 if heavy else .3))
	for i in 4: _pointer(lerpf(from, a, i / 4.0), reach, .15 + .15 * i)
	_pointer(a, reach, 1)
