extends "res://world_view.gd"
## Le bureau du début à l'écran : mêmes shaders que la grande carte (indoor), caméra fixe. Ici, par-dessus : la lettre qui
## tombe ou qu'elle porte, ce qu'elle dit, ce que dit ROGUE, sa lumière qui la répare, la seconde lettre qui s'écrit, le
## choix, l'éveil, et ce qu'on croise pendant la descente.

const LAST := Rect2(1010, 300, 440, 224)       # la seconde lettre
const TOLD := 26.0                       # ses lettres par seconde
const POPUP := [Vector2(170, 170), Vector2(1180, 120), Vector2(56, 700), Vector2(520, 740)]
const RED := Color("#ff4a34")
const INK := Color("#160b10")

var _gaze := 0.0
var _dusk := 1.0                         # l'éclat du soleil : il baisse quand elle s'éveille
var _smashed := 0                       # fenêtres brisées déjà montrées
var _mid := Vector2(800, 450)            # ce que l'image met au milieu quand elle s'approche

func desk() -> Desktop: return world as Desktop

func follow(_dt: float, _pointer: Vector2, now := false) -> void:
	cam = Vector2.ZERO; position = cam; shift = cam
	if now: alert = 0; _dusk = 1; _eye_shown = 1; _look = Vector2.RIGHT; _gaze = 0

func step(dt: float) -> void:
	var w := desk()
	_t += dt; _age(dt)
	alert = move_toward(alert, 1.0 if w.phase in [Desktop.BLOCKED, Desktop.CHOICE, Desktop.FLEE, Desktop.CHASE] else 0.0, dt * (1.5 if w.phase == Desktop.FALL else 5.0))
	_gaze += clampf(angle_difference(_gaze, (w.watching() - eye_at()).angle()), -5 * dt, 5 * dt)
	var me := w.at
	var want := w.v if w.v.length() > 20 else eye_at() - me if w.phase in [Desktop.TIDY, Desktop.REPAIR, Desktop.BLOCKED] else w.pointer - me
	_look = _look.lerp(want.normalized(), 1 - exp(-dt * 7))
	if w.near > 0: _mid = me.lerp(eye_at(), .42 if w.phase == Desktop.REPAIR else 0.0) if w.near < .02 or w.phase in [Desktop.REPAIR, Desktop.AWAKE] else _mid
	_dusk = move_toward(_dusk, .24 if w.phase == Desktop.AWAKE else 1.0, dt * 1.5)
	if w.phase == Desktop.CHASE and w.chase.broken != _smashed: _smashed = w.chase.broken; _shatter(w.at, w.chase.dir)
	_mark += dt
	if w.target != _last: _last = w.target; _mark = 0
	queue_redraw()

func eye_at() -> Vector2:
	var w := desk()
	if w.phase < Desktop.CHASE: return w.lamps[0].at
	return w.chase.eye - Vector2(0, 0 if w.phase == Desktop.CHASE else 190 * w.since * w.since)      # puis il reste loin au-dessus
func eye_dir() -> float: return _gaze
func power() -> float: return desk().flare

## De combien l'image s'approche : de tout près pour l'éveil, d'elle et du soleil ensemble pour la réparation.
func _close() -> float: return lerpf(1, 2.5 if desk().phase == Desktop.AWAKE else 1.65, smoothstep(0, 1, desk().near))

func send_world(m: ShaderMaterial, still: bool) -> void:
	_send_calm(m, still)
	var w := desk()
	var hunting := w.phase == Desktop.CHASE; var falling := w.phase == Desktop.FALL
	var light := PackedVector4Array([Vector4(eye_at().x, eye_at().y, 9000 if hunting or falling else 2400, w.chase.glare if hunting else _dusk)])
	var about := PackedVector4Array([Vector4(0, 10, 0, 0)])
	light.resize(10); about.resize(10)
	var port := w.lamps[1]
	light[1] = Vector4(port.at.x, port.at.y, port.r, w.heat * float(w.phase < Desktop.LETTER)); about[1] = Vector4(0, 10, 0, 0)
	for k: Array in [["cam", cam], ["world_size", world.size], ["np", 0], ["nl", 2 if light[1].w > 0 else 1], ["light", light], ["light_is", about], ["evil", alert], ["lamp", eye_at()],
		["indoor", 1.0], ["scorch", w.heat], ["fall", w.sunk()], ["beds", w.beds], ["hunt", 1.0 if hunting else 1 - smoothstep(0, 1.6, w.since) if falling else 0.0], ["tall", World.FAR if hunting else lerpf(.32, World.FAR, ease(w.heat, 4))], ["wild", w.wild], ["gate", _vec(Desktop.RIFT)], ["gate_k", _torn()]]: m.set_shader_parameter(k[0], k[1])
	if falling: m.set_shader_parameter("nb", 0)
	if hunting: _send_panes(m)

func _torn() -> float: return desk().opened if desk().opened > 0 and desk().phase < Desktop.CHASE else -1.0

## Le soleil est d'abord un soleil ; puis une paupière s'y ouvre.
func send_eye(m: ShaderMaterial, flick: float) -> void:
	super(m, flick)
	var w := desk()
	var k := _close()
	var half := Vector2(800, 450) / k
	var mid := _mid.clamp(half, Vector2(1600, 900) - half)
	for v: Array in [["sun", 1 - w.waking], ["iris", minf(1, w.waking * 3) * (1 - alert)], ["gaze", Vector2.from_angle(_gaze) * smoothstep(.35, 1, w.waking)], ["cool", smoothstep(.08, .5, w.depth)],
		["gate", _vec(Desktop.RIFT)], ["gate_k", _torn()], ["zoom", Vector3(mid.x, mid.y, k)]]: m.set_shader_parameter(v[0], v[1])

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if world == null: return
	var w := desk()
	if w.phase == Desktop.FALL: _way_down()
	if w.phase == Desktop.CHASE: _hunt()
	if w.phase == Desktop.REPAIR: _mend(w.mend)
	if w.flare > 0: _rings(w.at, 1 - w.flare)
	_draw_bits()
	for m in w.mails: if m.fall < 1: DeskItems.envelope(self, m.from.lerp(m.at, ease(m.fall, .5)) - Vector2(0, 260 * sin(m.fall * PI)), 1, m.id, false, 1 + .5 * sin(m.fall * PI))
	if w.phase == Desktop.WAY: _waiting(w.zones[1].goal)
	if w.over: return
	if w.carry: DeskItems.envelope(self, w.at + Vector2(0, -50 + 3 * sin(_t * 5)), 1, w.carry, false, .8)
	_path()
	if w.typed > 0 and w.phase in [Desktop.LETTER, Desktop.BLOCKED, Desktop.CHOICE]: _last_letter()
	if w.blocked >= 0: _popups(w.blocked)
	if w.phase == Desktop.CHOICE: _choice()
	if w.halves >= 0 and w.halves < 2.6: _snip(w.halves)
	_plugs()
	if w.order: _plate(w.order, clampf(minf(w.order_t * 6, (w.order_for - w.order_t) * 4), 0, 1))
	if w.line: _bubble(w.at + Vector2(0, -92 if w.carry else -52), [w.line.left(int(w.line_t * TOLD) + 1)], clampf(minf(w.line_t * 8, (w.line_for - w.line_t) * 5), 0, 1))

## La seconde lettre, dans la lumière de sa petite lampe.
func _waiting(p: Vector2) -> void:
	for r: float in [62, 44, 30]: draw_circle(p + Vector2(26, 0), r * (1 + .06 * sin(_t * 4)), Color(Color("#a9d8d6"), .12))
	DeskItems.envelope(self, p + Vector2(26, 4 * sin(_t * 2.6)), 1, "last")

## Sa lumière descend du soleil, se pose sur elle, et une ligne la balaie de haut en bas : ce qu'elle passe redevient neuf.
func _mend(t: float) -> void:
	var me := world.at
	var k := clampf(t / .5, 0, 1) * clampf((3.1 - t) / .5, 0, 1)
	var to := me - eye_at()
	var side := to.normalized().orthogonal()
	var end := eye_at() + to * ease(clampf(t / .5, 0, 1), .5)
	for wide: float in [70, 52, 34]: draw_colored_polygon([eye_at() + side * 14, eye_at() - side * 14, end - side * wide, end + side * wide], Color(Color("#ffe9b0"), .22 * k))
	for i in 3: draw_arc(me, 40 + 11 * i + 3 * sin(_t * 5 + i), 0, TAU, 44, Color(Color("#fff3cf"), k * (.9 - .25 * i)), 3)
	if t < .7 or t > 2.1: return
	var y := lerpf(-44, 44, (t - .7) / 1.4)
	draw_rect(Rect2(me + Vector2(-54, y - 3), Vector2(108, 6)), Color("#ffffff", .95)); draw_rect(Rect2(me + Vector2(-54, y - 14), Vector2(108, 11)), Color("#ffe9b0", .4))

## L'éveil : des anneaux de gros pixels partent d'elle.
func _rings(p: Vector2, t: float) -> void:
	for i in 3:
		var u := t * 1.25 - i * .13
		if u <= 0 or u >= 1: continue
		var r := 30 + 330 * ease(u, .35)
		var n := int(r / 3)
		for j in n: draw_rect(Rect2(((p + Vector2.from_angle(TAU * j / n) * r) / 6).round() * 6, Vector2(6, 6)), Color([Color("#dff6ff"), Color("#4decff"), Color("#1284ff")][i], (1 - u) * (1 - u)))

## ROGUE parle dans une petite plaque sous son œil. Pendant la descente, il est déjà loin au-dessus.
func _plate(t: String, k: float) -> void:
	var red := alert > .5
	var c := RED if red else AMBER
	var far := desk().depth
	var size := 30 if far == 0 else int(30 - 12 * far)
	var wide := TITLE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(800, 74) if far > 0 else eye_at() + Vector2(0, -92 if desk().phase == Desktop.CHOICE else 52)
	var r := Rect2(at - Vector2(wide / 2 + 18, 0), Vector2(wide + 36, size * 1.34))
	if desk().phase == Desktop.CHASE: r.position = Vector2(clampf(eye_at().x + (70.0 if eye_at().x < 800 else -70 - r.size.x), 20, 1580 - r.size.x), 62)      # à côté de l'œil : dessous, c'est le bandeau
	k *= 1 - .75 * far
	draw_rect(r.grow(3), Color(c, k)); draw_rect(r, Color(INK, k))
	draw_string(TITLE, r.position + Vector2(18, size * .97), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Color("#ff8a6a") if red else AMBER, k))

## Elle s'écrit sous nos yeux ; ROGUE couvre l'adresse avant la fin.
func _last_letter() -> void:
	var w := desk()
	var left := int(w.typed)
	draw_rect(LAST.grow(4), Color("#10131f")); draw_rect(LAST, PAPER); draw_rect(Rect2(LAST.position, Vector2(6, LAST.size.y)), Color("#5fb0c0"))
	var p := LAST.position + Vector2(26, 42)
	for t in Texts.LAST_LETTER:
		var s := t.left(left)
		left -= t.length() + 1
		draw_string(MONO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#1f1a3a"))
		if w.blocked >= 0 and t == Texts.LAST_LETTER[-1]:
			draw_rect(Rect2(p + Vector2(-6, -24), Vector2(390, 32)), INK)
			if w.halves < 0: draw_string(TITLE, p + Vector2(8, 0), Texts.POPUPS[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#ff6a4a"))
		elif left < 0:
			if int(_t * 3) % 2 == 0: draw_rect(Rect2(p + Vector2(MONO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 2, -19), Vector2(12, 24)), Color("#1f1a3a"))
			return
		p.y += 38

## L'adresse coupée en deux : ses moitiés tombent de la lettre, et passent sous le bureau.
func _snip(t: float) -> void:
	var from := LAST.position + Vector2(215, 186)
	var open := ease(clampf((t - .5) / .25, 0, 1), .4); var u := maxf(0, t - 1.45)      # entière, coupée, on a le temps de lire, puis elle tombe
	for s: float in [-1, 1]: _half(from + Vector2(s * (94 + 26 * open + 60 * u), 10 * open + 620 * u * u), s, s * (.1 * open + 1.3 * u), lerpf(3.3, 2.2, minf(u * 1.5, 1)))
	if t > .34 and t < .62: draw_line(from + Vector2(34, -80), from + Vector2(34, -80).lerp(Vector2(-34, 80), minf((t - .34) / .14, 1)), Color.WHITE, 7)

## Une moitié de l'adresse : le ruban ambre qu'on retrouvera dans la forêt (world_view._piece), déchiré d'un côté.
func _half(p: Vector2, s: float, turn: float, big := 2.2) -> void:
	for r: float in [80, 56, 36]: draw_circle(p, r, Color(AMBER, .09))
	draw_set_transform(p, turn, Vector2(big, big))
	draw_rect(Rect2(-29, -15, 58, 30), INK); draw_rect(Rect2(-26, -12, 52, 24), AMBER)
	draw_string(TITLE, Vector2(-26, 7), Texts.ADDRESS[int(s > 0)], HORIZONTAL_ALIGNMENT_CENTER, 52, 22, Color("#5a3410"))
	for i in 5: draw_rect(Rect2(s * -29 - 4 + (i % 2) * s * 5, -15 + i * 6, 8, 6), INK)
	draw_set_transform(Vector2.ZERO)

## ROGUE bloque tout : des fenêtres à lui, l'une après l'autre.
func _popups(t: float) -> void:
	for i in POPUP.size():
		var k := ease(clampf((t - .15 - i * .16) / .14, 0, 1), .4)
		if k > 0: _box(Rect2(POPUP[i] + Vector2(183, 56) * (1 - k), Vector2(366, 112) * k), k)
		if k < 1: continue
		draw_string(MONO, POPUP[i] + Vector2(76, 76), Texts.POPUPS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#241620"))

## Ce qu'il jette sur la faille, pendant la fuite. Elles viennent de son œil.
func _plugs() -> void:
	for p in desk().plugs:
		var k := ease(p.fall, .4); var full := Rect2(p.at, Desktop.PLUG)
		_box(Rect2((eye_at()).lerp(full.position, k), full.size * lerpf(.15, 1, k)), k)
		if k >= 1: draw_string(MONO, full.position + Vector2(76, 78), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#241620"))

func _box(r: Rect2, k: float) -> void:
	draw_rect(Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, .35)); draw_rect(r, Color("#e9e2da")); draw_rect(Rect2(r.position, Vector2(r.size.x, 28 * k)), Color("#7a1f1f"))
	if k < 1: return
	draw_string(TITLE, r.position + Vector2(14, 21), Texts.T_ROGUE, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffd2b0"))
	draw_rect(Rect2(r.position + Vector2(16, 44), Vector2(44, 44)), Color("#d8402c")); draw_rect(Rect2(r.position + Vector2(24, 62), Vector2(28, 8)), Color.WHITE)

## « Restore her? » Un bouton s'allume en même temps que la faille ; l'autre est grisé, et il le reste.
func _choice() -> void:
	draw_rect(Desktop.BOX.grow(4), INK); _box(Desktop.BOX, 1)
	for i in 2: draw_string(MONO, Desktop.BOX.position + Vector2(76, 66 + i * 30), Texts.CHOICE[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#241620"))
	for b: Array in [[Desktop.RESTORE, Texts.RESTORE, "restore"], [Desktop.CANCEL, Texts.CANCEL, "cancel"]]:
		var on: bool = b[2] == "restore" and desk().opened > 0
		var hot: bool = on and world.pointed(desk().pointer) == b[2]
		draw_rect(b[0].grow(3), INK if on else Color("#b8b0a8")); draw_rect(b[0], Color("#ffc65a") if hot else Color("#f6f1ea") if on else Color("#d8d1c9"))
		var wide := TITLE.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string(TITLE, b[0].position + Vector2((b[0].size.x - wide) / 2, 29), b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#241620") if on else Color("#a39b93"))

# ---------- la poursuite ----------

## Ses fenêtres, pour le shader : celles du bureau y sont dessinées, les rouges n'y mettent que leur ombre. Huit au plus.
func _send_panes(m: ShaderMaterial) -> void:
	var all: Array = desk().chase.panes.filter(func(b: Chase.Pane) -> bool: return b.art != Chase.GATE)
	all.sort_custom(func(a: Chase.Pane, b: Chase.Pane) -> bool: return (a.art == Chase.RED) < (b.art == Chase.RED) if (a.art == Chase.RED) != (b.art == Chase.RED) else a.y < b.y)
	var box := PackedVector4Array(); var info := PackedVector4Array(); box.resize(8); info.resize(8)
	for i in mini(8, all.size()):
		var b: Chase.Pane = all[i]
		box[i] = Vector4(b.x, b.y, b.w, b.h); info[i] = Vector4(-1.0 if desk().chase.burnt(b) else World.FAR, b.art % 4, b.hit, b.ash)
	m.set_shader_parameter("box", box); m.set_shader_parameter("info", info); m.set_shader_parameter("nb", mini(8, all.size()))

func _hunt() -> void:
	var w := desk(); var c := w.chase
	for i in 16:                         # l'air qui file
		var h := fposmod(sin(i * 57.3) * 4375.5, 1.0); var y := 1000 - fposmod(w.sunk() * (1.5 + h) + i * 190.0, 1200)
		draw_rect(Rect2(((Vector2(1600 * fposmod(h * 9.7, 1), y)) / 3).round() * 3, Vector2(3, 60 + 70 * h)), Color(Color("#ffb09a"), .16))
	for b in c.panes:
		var r := Rect2(b.x, b.y, b.w, b.h)
		if b.art == Chase.RED: _box(r, 1); draw_rect(r, Color(Color("#8c120e"), .78 + .10 * sin(_t * 6))); draw_rect(r.grow(2), Color("#ff6a4a"), false, 4); draw_rect(r, Color(INK, b.ash))
		elif b.art == Chase.GATE: _question(b)
		elif b.hit > 0: draw_rect(r.grow(2), Color(Color.WHITE, b.hit), false, 4)
	if c.look > 0 and c.look < Chase.WARN:      # il va regarder : le cercle se ferme, puis brûle
		draw_arc(c.eye, 52, -PI / 2, -PI / 2 + TAU * c.look / Chase.WARN, 48, Color("#ffd23e"), 9)
	if c.life < 1: draw_arc(w.at, 38, -PI / 2, -PI / 2 + TAU * c.life, 40, Color("#4decff") if c.life > .4 else Color.WHITE, 5)

## La dernière question, large comme l'écran. Un bouton veut qu'on le choisisse, l'autre est gris : cette fois, il marche.
func _question(b: Chase.Pane) -> void:
	var r := Rect2(0, b.y, 1600, 1000)
	draw_rect(Rect2(0, b.y - 5, 1600, 5), INK); draw_rect(r, Color("#e9e2da")); draw_rect(Rect2(0, b.y + b.h, 1600, 30), Color("#7a1f1f"))
	draw_string(TITLE, Vector2(18, b.y + b.h + 23), Texts.T_ROGUE, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#ffd2b0"))
	for k: Array in [[Chase.STOP_X, Texts.STOP, true, 54], [Chase.CANCEL_X, Texts.CANCEL, false, 36]]:
		var q := Rect2(k[0].x, b.y + 12, k[0].y - k[0].x, b.h - 24)
		draw_rect(q.grow(4 + (3 + 3 * sin(_t * 7) if k[2] else 0.0)), INK if k[2] else Color("#a39b93")); draw_rect(q, Color("#ffc65a").lerp(RED, b.hit) if k[2] else Color("#d8d1c9"))
		draw_string(TITLE, q.position + Vector2(0, q.size.y / 2 + k[3] * .32), k[1], HORIZONTAL_ALIGNMENT_CENTER, q.size.x, k[3], Color("#241620") if k[2] else Color("#6a625c"))

## Une fenêtre se brise : des éclats de gros pixels, aux couleurs de ROGUE.
func _shatter(p: Vector2, dir: Vector2) -> void:
	for i in 46:
		_bits.append({p = p + Vector2(randf_range(-150, 150), randf_range(0, 110)), v = dir.rotated(randf_range(-1.1, 1.1)) * randf_range(60, 620) - Vector2(0, 260), life = randf_range(.35, .9),
			size = Vector2([9, 15, 30].pick_random(), [9, 12].pick_random()), color = [Color("#e9e2da"), Color("#7a1f1f"), Color("#d8402c")][i % 3]})

## Le nom du jeu, quand tout se tait.
func _title(t: float) -> void:
	var k := clampf((t - .7) / .5, 0, 1) * clampf((Desktop.TITLED - t) / .8, 0, 1)
	if k <= 0: return
	for o: Array in [[Vector2(7, 9), Color(INK, k)], [Vector2(-3, 0), Color(Color("#4decff"), .7 * k)], [Vector2.ZERO, Color(Color("#fff3df"), k)]]:
		draw_string(TITLE, Vector2(0, 300) + o[0], Texts.TITLE, HORIZONTAL_ALIGNMENT_CENTER, 1600, 190, o[1])
	k *= clampf((t - 1.9) / .5, 0, 1)
	draw_string(TITLE, Vector2(3, 363), Texts.BY, HORIZONTAL_ALIGNMENT_CENTER, 1600, 40, Color(INK, k)); draw_string(TITLE, Vector2(0, 360), Texts.BY, HORIZONTAL_ALIGNMENT_CENTER, 1600, 40, Color(AMBER, k))

# ---------- la descente ----------

## Ce qu'elle dépasse en tombant : de vieilles lettres, des dossiers. Et devant elle, les deux moitiés de l'adresse.
func _way_down() -> void:
	var w := desk()
	_title(w.since)
	for i in 14:
		var h := fposmod(sin(i * 91.7) * 4375.5, 1.0)
		var size := .55 + .75 * fposmod(h * 7.3, 1)
		var y := 1150 + i * 330.0 * size - w.slid() * (.55 + .5 * size)
		if y < -60 or y > 960: continue
		var p := Vector2(110 + 1380 * h + 14 * sin(_t * .8 + i), y)
		if absf(p.x - 800) < 170: p.x += 340 * signf(p.x - 799.5)      # le milieu reste libre, elle y parle
		draw_set_transform(p, .5 * sin(_t * .5 + i * 2), Vector2(size, size))
		if i % 4 == 3: draw_rect(Rect2(-31, -25, 62, 48), INK); draw_rect(Rect2(-31, -32, 30, 9), INK); draw_rect(Rect2(-28, -22, 56, 42), Color("#a8713c"))
		else: draw_rect(Rect2(-31, -22, 62, 44), INK); draw_rect(Rect2(-28, -19, 56, 38), Color("#a39a90")); for j in 7: draw_rect(Rect2(-26 + j * 4, -19 + j * 3, 4, 3), Color("#6a6258")); draw_rect(Rect2(22 - j * 4, -19 + j * 3, 4, 3), Color("#6a6258"))
		draw_set_transform(Vector2.ZERO)
	for s: float in [-1, 1]:
		var u := (w.depth - .30) * 1.25
		if u > 0 and u < .8: _half(Vector2(800 + s * (90 + 420 * u * u), lerpf(-60, 690, ease(clampf(u / .16, 0, 1), .5)) + 520 * maxf(0, u - .5) + 8 * sin(_t * 1.3 + s)), s, s * (.25 + .5 * u) + .15 * sin(_t * .9 + s))
