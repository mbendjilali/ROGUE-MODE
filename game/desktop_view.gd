extends "res://world_view.gd"
## Le bureau du début à l'écran : mêmes shaders que la grande carte (indoor), caméra fixe. Ici, par-dessus : la lettre qui
## tombe ou qu'elle porte, ce qu'elle dit, ce que dit ROGUE, sa lumière qui la répare, la seconde lettre qui s'écrit, le
## choix, l'éveil ; puis, par-dessus ce que filme crossing.gd, la poursuite, le fil, l'épée, et le générique.

const LAST := Rect2(1010, 300, 440, 224)       # la seconde lettre
const TOLD := 26.0                       # ses lettres par seconde
const POPUP := [Vector2(170, 170), Vector2(1180, 120), Vector2(56, 700), Vector2(520, 740)]
const RED := Color("#ff4a34")
const INK := Color("#160b10")

var _gaze := 0.0
var _dusk := 1.0                         # l'éclat du soleil : il baisse quand elle s'éveille
var _smashed := 0                       # fenêtres brisées déjà montrées
var crossing: Crossing                   # le décor sous le bureau ; sans écran, il n'y en a pas
var _mid := Vector2(800, 450)            # ce que l'image met au milieu quand elle s'approche

func desk() -> Desktop: return world as Desktop

func follow(_dt: float, _pointer: Vector2, now := false) -> void:
	cam = Vector2.ZERO; position = cam; shift = cam
	if now: alert = 0; _dusk = 1; _eye_shown = 1; _look = Vector2.RIGHT; _gaze = 0

func step(dt: float) -> void:
	var w := desk()
	_t += dt; _age(dt)
	alert = move_toward(alert, 1.0 if w.phase in [Desktop.BLOCKED, Desktop.CHOICE, Desktop.FLEE, Desktop.BEHIND, Desktop.CHASE] or w.phase == Desktop.CUT and w.cut < .6 else 0.0, dt * (1.5 if w.phase >= Desktop.CUT else 5.0))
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
	if w.phase < Desktop.BEHIND: return w.lamps[0].at
	return w.chase.eye - Vector2(0, 2000 if w.phase == Desktop.FALL else 260 * maxf(0, w.cut - .6) ** 2)      # le fil coupé, il remonte : il a envoyé son curseur
func eye_dir() -> float: return _gaze
func power() -> float: return desk().flare

## De combien l'image s'approche : de tout près pour l'éveil, d'elle et du soleil ensemble pour la réparation.
func _close() -> float: return lerpf(1, 2.5 if desk().phase == Desktop.AWAKE else 1.65, smoothstep(0, 1, desk().near))

func send_world(m: ShaderMaterial, still: bool) -> void:
	_send_calm(m, still)
	var w := desk()
	var below := w.phase >= Desktop.BEHIND; var hunting := w.phase == Desktop.CHASE
	var hunt := 1 - w.behind if hunting else 1 - smoothstep(0, 2.5, w.since) if w.phase == Desktop.CUT else 0.0
	_film()
	var light := PackedVector4Array([Vector4(eye_at().x, eye_at().y, 9000 if below else 2400, w.chase.glare * hunt if below else _dusk)])
	var about := PackedVector4Array([Vector4(0, 10, 0, 0)])
	light.resize(10); about.resize(10)
	var port := w.lamps[1]
	light[1] = Vector4(port.at.x, port.at.y, port.r, w.heat * float(w.phase < Desktop.LETTER)); about[1] = Vector4(0, 10, 0, 0)
	for k: Array in [["cam", cam], ["world_size", world.size], ["np", 0], ["nl", 2 if light[1].w > 0 else 1], ["light", light], ["light_is", about], ["evil", alert], ["lamp", eye_at()],
		["indoor", 1.0], ["scorch", w.heat], ["under", 1.0 if below and crossing else 0.0], ["hunt", hunt], ["tall", World.FAR if hunting else lerpf(.32, World.FAR, ease(w.heat, 4))], ["wild", w.wild], ["gate", _vec(Desktop.RIFT)], ["gate_k", _torn()]]: m.set_shader_parameter(k[0], k[1])
	if below: m.set_shader_parameter("nb", 0)
	if w.glance >= 0: m.set_shader_parameter("wink", .06)
	if hunting: _send_panes(m)
	if crossing: m.set_shader_parameter("below", crossing.forest.get_texture()); m.set_shader_parameter("slip", crossing.slip)

## Ce que filme la caméra, selon le moment.
func _film() -> void:
	var w := desk()
	if crossing == null: return
	var sway := clampf((w.at.x - 800) / 600, -1, 1)
	match w.phase:
		Desktop.BEHIND, Desktop.CHASE: crossing.well(w.chase.sunk, w.behind, w.chase.part, sway, _t, 1.0, ((w.at - Vector2(800, 450)) / 500).limit_length(1))
		Desktop.CUT: crossing.mouth(clampf(w.since / Desktop.OUT, 0, 1), sway, _t)
		Desktop.FALL: crossing.plunge(w.since)
		_: if w.bin > 0: crossing.peek(_t)

func _torn() -> float: return desk().opened if desk().opened > 0 and desk().phase < Desktop.BEHIND else -1.0

## Le soleil est d'abord un soleil ; puis une paupière s'y ouvre.
func send_eye(m: ShaderMaterial, flick: float) -> void:
	super(m, flick)
	var w := desk()
	var k := _close()
	var lean := smoothstep(.6, 1, w.bin); var tip := .035 * lean      # la corbeille s'ouvre : tout le bureau penche de ce côté
	k += .13 * lean
	var half := Vector2(800 * cos(tip) + 450 * sin(tip), 450 * cos(tip) + 800 * sin(tip)) / k
	if lean > 0: _mid = w.folders.trash
	var mid := _mid.clamp(half, Vector2(1600, 900) - half)
	for v: Array in [["sun", 1 - w.waking], ["iris", minf(1, w.waking * 3) * (1 - alert)], ["gaze", Vector2.from_angle(_gaze) * smoothstep(.35, 1, w.waking)], ["cool", smoothstep(.3, .8, w.depth)], ["tilt", tip],
		["gate", _vec(Desktop.RIFT)], ["gate_k", _torn()], ["zoom", Vector3(mid.x, mid.y, k)]]: m.set_shader_parameter(v[0], v[1])

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if world == null: return
	var w := desk()
	if w.bin > 0: _pit()
	if w.phase == Desktop.FALL: _plunge()
	if w.phase == Desktop.CHASE: _hunt()
	if w.phase == Desktop.CUT or w.phase == Desktop.FALL: _stolen(); _shard()
	if w.phase >= Desktop.BEHIND: _tie()
	if w.glance >= 0: _stare(w.glance)
	if w.copied >= 0 and w.copied < 1: _copy()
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

## ROGUE parle dans une petite plaque sous son œil ; passé le bureau, en haut de l'écran, à côté de lui.
func _plate(t: String, k: float) -> void:
	var red := alert > .5
	var c := RED if red else AMBER
	var size := 30
	var wide := TITLE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := eye_at() + Vector2(0, -92 if desk().phase == Desktop.CHOICE else 52)
	var r := Rect2(at - Vector2(wide / 2 + 18, 0), Vector2(wide + 36, size * 1.34))
	if desk().phase == Desktop.CHASE or desk().phase == Desktop.CUT and desk().cut < 1: r.position = Vector2(clampf(eye_at().x + (70.0 if eye_at().x < 800 else -70 - r.size.x), 20, 1580 - r.size.x), 62)      # à côté de l'œil : dessous, c'est le bandeau
	elif desk().phase >= Desktop.BEHIND: r.position = Vector2(800 - r.size.x / 2, 62)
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
		var h := fposmod(sin(i * 57.3) * 4375.5, 1.0); var y := 1000 - fposmod(c.sunk * (1.5 + h) + i * 190.0, 1200)
		draw_rect(Rect2(((Vector2(1600 * fposmod(h * 9.7, 1), y)) / 3).round() * 3, Vector2(3, 60 + 70 * h)), Color(Color("#ffb09a"), .16))
	for b in c.panes:
		var r := Rect2(b.x, b.y, b.w, b.h)
		if b.art == Chase.RED: _old_test(b, r)
		elif b.art == Chase.GATE: _question(b)
		elif b.hit > 0: draw_rect(r.grow(2), Color(Color.WHITE, b.hit), false, 4)
	if c.look > 0 and c.look < c.warn:      # il va regarder : le cercle se ferme, puis brûle
		draw_arc(c.eye, 52, -PI / 2, -PI / 2 + TAU * c.look / c.warn, 48, Color("#ffd23e"), 9)
	if c.life < 1: draw_arc(w.at, 38, -PI / 2, -PI / 2 + TAU * c.life, 40, Color("#4decff") if c.life > .4 else Color.WHITE, 5)

## Une fenêtre rouge : un vieil essai de MODE 4, jauni. Ce qu'il disait, elle l'a dit ce matin.
func _old_test(b: Chase.Pane, r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, .35)); draw_rect(r, Color("#c9a873")); draw_rect(Rect2(r.position, Vector2(r.size.x, 30)), Color("#8c120e"))
	draw_string(TITLE, r.position + Vector2(14, 23), Texts.TEST % Texts.TESTS[b.get_instance_id() % Texts.TESTS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#ffd2b0"))
	for i in 2: draw_string(MONO, r.position + Vector2(22, 72 + i * 34), Texts.SAID[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#4a2018"))
	draw_rect(r, Color(Color("#b3140e"), .34 + .10 * sin(_t * 6))); draw_rect(r.grow(2), Color("#ff6a4a"), false, 5); draw_rect(r, Color(INK, b.ash))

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

# ---------- la corbeille, la copie ----------

## Un trou dans le bureau : par là, on voit le puits, et la forêt tout au fond. Le bord reste net, la paroi est celle du décor.
func _pit() -> void:
	var w := desk(); var c: Vector2 = w.folders.trash + Vector2(0, 6); var r := 340 * ease(w.bin, .5); var k2 := Crossing.TIMES / 3.0
	for k: Array in [[9.0, INK], [0.0, Color.WHITE]]:
		for i in range(-30, 30):
			var y := i * 12.0; var in_: float = r + k[0]
			if absf(y + 6) >= in_ or c.y + y < 36: continue
			var half := floorf((sqrt(in_ * in_ - (y + 6) * (y + 6)) * (1 + .05 * sin(i * 2.3))) / 12) * 12
			var box := Rect2(maxf(0, c.x - half), c.y + y, c.x + half - maxf(0, c.x - half), 12)
			if k[0] > 0: draw_rect(box.grow(2), k[1])
			elif crossing: draw_texture_rect_region(crossing.forest.get_texture(), box, Rect2(box.position * k2, box.size * k2))
			else: draw_rect(box, Color("#0a0d1c"))
	if w.bin < .15: return
	if w.thrown >= 0 and w.filed:            # elle rapetisse en tombant, longtemps
		var t := w.thrown; var far := 1 / (1 + 2.6 * t * t)
		DeskItems.envelope(self, c + Vector2(60 * sin(t * 1.1), 20 * t) * minf(1, t), clampf((2.3 - t) * 2, 0, 1), w.filed.keys().back(), false, 1.3 * far)

## Le soleil la regarde : un trait de lumière, et elle s'absente.
func _stare(t: float) -> void:
	var k := clampf(t / .2, 0, 1) * clampf((1.7 - t) / .5, 0, 1); var to := world.at - eye_at(); var side := to.normalized().orthogonal()
	for wide: float in [46, 30, 16]: draw_colored_polygon([eye_at() + side * 8, eye_at() - side * 8, world.at - side * wide, world.at + side * wide], Color(Color("#ffe9b0"), .2 * k))

## Elle copie la lettre, tant que l'œil suit la souris ailleurs : une ligne après l'autre.
func _copy() -> void:
	var w := desk(); var safe := w.aside(); var r := Rect2(w.at + Vector2(-42, -142), Vector2(84, 72))
	for i in 3: draw_circle(w.pointer, [70, 46, 24][i], Color(AMBER if safe else RED, .10))      # ce que l'œil regarde
	draw_rect(r.grow(4), INK if safe or int(_t * 6) % 2 else RED); draw_rect(r, PAPER)
	for i in 5:
		var k := clampf(w.copied * 5 - i, 0, 1); var y := r.position.y + 11 + i * 12
		draw_rect(Rect2(r.position.x + 9, y, 66, 3), Color(0, 0, 0, .10)); draw_rect(Rect2(r.position.x + 9, y, roundf([66, 54, 60, 40, 30][i] * k / 3) * 3, 3), Color("#2f6fd0"))
		if k > 0 and k < 1 and safe: draw_rect(Rect2(r.position.x + 9 + [66, 54, 60, 40, 30][i] * k, y - 9, 3, 12), Color("#1284ff"))

# ---------- le fil, le curseur, l'épée ----------

const ARROW := ["X...........", "XX..........", "XoX.........", "XooX........", "XoooX.......", "XooooX......", "XoooooX.....", "XooooooX....", "XoooooooX...", "XooooooooX..", "XoooooXXXXX.", "XooXooX.....", "XoX.XooX....", "XX..XooX....", "X....XooX...", ".....XooX...", "......XX...."]

func _cursor(p: Vector2, fill: Color, k := 3.0) -> void:
	p = (p / 3).round() * 3
	for y in ARROW.size(): for x in ARROW[y].length(): if ARROW[y][x] != ".": draw_rect(Rect2(p + Vector2(x, y) * k, Vector2(k, k)), INK if ARROW[y][x] == "X" else fill)

## Ce qui les lie : des points bleus, clairs au milieu. de, à : le morceau dessiné ; drop : de combien il pend.
func _thread(a: Vector2, b: Vector2, sag: float, from := 0.0, to := 1.0, alpha := 1.0) -> void:
	var n := clampi(int(a.distance_to(b) / 5), 12, 220)
	for i in n:
		var t := i / (n - 1.0)
		if t < from or t > to: continue
		var p := ((a.lerp(b, t) + Vector2(sin(t * 9 + _t * 2) * 5, sag) * sin(t * PI)) / 3).round() * 3
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(15, 15)), Color(.10, .35, 1, .12 * alpha)); draw_rect(Rect2(p, Vector2(6, 6)), Color(.25, .62, 1, alpha))
		if (i + int(_t * 18)) % 11 < 4: draw_rect(Rect2(p, Vector2(3, 3)), Color(.9, 1, 1, alpha))

func _tie() -> void:
	var w := desk(); var me := w.at + Vector2(0, -8)
	if w.phase == Desktop.BEHIND and w.tied < 0:      # elle tend la main
		if w.since > 1.2: for i in 3: draw_arc(me, 48 + fposmod(_t * 30 + i * 22, 66), 0, TAU, 40, Color(.35, .75, 1, .5 * (1 - fposmod(_t * 30 + i * 22, 66) / 66)), 3)
		_cursor(w.pointer, Color("#4db4ff")); return
	if w.tied >= 0:
		_thread(w.pointer, me, 36, 0, minf(1, w.tied / .35)); _cursor(w.pointer, Color("#4db4ff"))
		if w.phase == Desktop.CUT and w.since > Desktop.SNIP - 1.3: _snipper(w.pointer.lerp(me, .5), w.since - Desktop.SNIP)
	elif w.cut >= 0 and w.cut < 1.6 and w.phase == Desktop.CUT:      # les deux bouts tombent, et le curseur avec le sien
		var k := 1 - w.cut / 1.6; var d := 620 * w.cut * w.cut
		_thread(w.pointer + Vector2(0, d), me + Vector2(0, 60), 40 + 300 * w.cut, 0, .46, k); _thread(w.pointer + Vector2(0, d * .4), me, 40 + 260 * w.cut, .54, 1, k)
		_cursor(w.pointer + Vector2(0, d), Color("#4db4ff")); _snipper(w.pointer.lerp(me, .5), w.cut)

## Le curseur de ROGUE traverse le fil. t : 0 à l'instant où il coupe.
func _snipper(c: Vector2, t: float) -> void:
	var p := c + Vector2(-760, -420) * ease(clampf(-t / 1.3, 0, 1), 2.2) if t < 0 else c + Vector2(900, 500) * t * 1.4
	if t > -.12 and t < .2: draw_line(c - Vector2(150, 84), c + Vector2(150, 84), Color(1, 1, 1, 1 - absf(t) * 4), 9)
	Strikes.blade(self, p, Vector2(900, 500).angle(), 0, AMBER)

## Son curseur : il vise, et la ligne dit où ; il file ; il se plante. Puis c'est une épée.
func _stolen() -> void:
	var w := desk(); var a := (w.blade_to - w.blade).angle()
	match w.blade_is:
		Desktop.AIMS:
			var k := clampf(w.blade_t / .6, 0, 1); var set_ := w.blade_t >= .6; var end := w.blade + (w.blade_to - w.blade) + (w.blade_to - w.blade).normalized() * 330
			for i in 40: if (i + int(_t * 20)) % 4 < 2 or set_: draw_rect(Rect2((w.blade.lerp(end, i / 40.0) / 6).round() * 6, Vector2(6, 6) * (2 if set_ else 1)), Color(RED if set_ else AMBER, .9 * k))
			draw_circle(w.blade, 50, Color(AMBER, .14)); Strikes.blade(self, w.blade + (Vector2(randf() - .5, randf() - .5) * 6 if set_ else Vector2.ZERO), a, 1, AMBER)
		Desktop.CHARGES:
			var back := (w.blade - w.blade_to).normalized(); var side := back.orthogonal()
			draw_colored_polygon([w.blade + side * 20, w.blade - side * 20, w.blade + back * 340], Color(AMBER, .4)); Strikes.blade(self, w.blade, a, 1, Color(1, .9, .6))
		Desktop.PLANTED:
			for i in 3: draw_arc(w.blade, Desktop.REACH * (.55 + .15 * i), 0, TAU, 60, Color(AMBER, .28 + .14 * sin(_t * 6 - i)), 3)
			draw_circle(w.blade, 46, Color(AMBER, .2)); Strikes.blade(self, w.blade + Vector2(4 * sin(_t * 44) * (1 if fmod(_t, 1.2) < .5 else 0), 0), 1.1, 1, AMBER)
			for i in 5: draw_rect(Rect2(w.blade + Vector2(10 + i * 9, 34 + (i * 7) % 12), Vector2(9, 9)), Color("#35c8d0") if i % 2 else Color("#3a3060"))
		Desktop.TAKEN: Strikes.blade(self, w.at + Vector2(50, -6 + 3 * sin(_t * 2.4)), -.9, 0, AMBER.lerp(Color.WHITE, w.sword))

## Le morceau de « Cancel » : sa façade grise, cassée. C'est son bouclier.
func _shard() -> void:
	var w := desk(); var k := ease(w.shield, .4); var p := w.at + Vector2(-48, 8 + 3 * sin(_t * 2.1)); var big := lerpf(2.6, 1, k)
	draw_set_transform(p, -.14 + .05 * sin(_t * 1.7), Vector2(big, big))
	for o: Array in [[4.0, INK], [0.0, Color("#d8d1c9")]]: draw_colored_polygon([Vector2(-27 - o[0], -30 - o[0]), Vector2(24 + o[0], -30 - o[0]), Vector2(15 + o[0], -12), Vector2(26 + o[0], 3), Vector2(9 + o[0], 18), Vector2(12, 32 + o[0]), Vector2(-27 - o[0], 32 + o[0])], o[1])
	draw_rect(Rect2(-27, -30, 50, 6), Color("#f6f1ea")); draw_string(TITLE, Vector2(-24, 8), Texts.CANCEL.left(3), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#6a625c"))
	draw_set_transform(Vector2.ZERO)
	if k < 1: draw_arc(p, 50 + 90 * k, 0, TAU, 48, Color(1, 1, 1, 1 - k), 5)

# ---------- la chute ----------

func _plunge() -> void:
	var w := desk(); var t := w.since
	for i in 2 if crossing else 0:
		var u := clampf((t - 2.2 - .5 * i) / 3.0, 0, 1)
		if u <= 0 or t > Crossing.DIVE.x + 1.6: continue
		var s: float = [-1, 1][i]; var k := ease(u, .6); var to := crossing.seen(crossing.halves[i])
		if u < 1: _half(Vector2(800 + s * 190, 360).lerp(to, k) - Vector2(0, 60 * sin(u * PI)), s, s * (.2 + 2.2 * u), lerpf(2.4, .3, k)); continue
		var late := t - 5.2 - .5 * i; var fade := 1 - smoothstep(Crossing.DIVE.x + .4, Crossing.DIVE.x + 1.6, t)      # un éclat, puis une lueur reste là
		for r: float in [46, 30, 14]: draw_circle(to, r * (1 + .12 * sin(_t * 4 + i)), Color(AMBER, .22 * fade))
		draw_rect(Rect2(to - Vector2(6, 6), Vector2(12, 12)), Color(Color.WHITE.lerp(AMBER, minf(late, 1)), fade))
		if late < .9: draw_arc(to, 16 + 150 * late, 0, TAU, 40, Color(AMBER, 1 - late / .9), 6)
	_credit(0, t - 9.4, 2.9, Vector2(96, 640)); _credit(1, t - 12.1, 4.3, Vector2(96, 640)); _credit(2, t - 12.9, 3.5, Vector2(1130, 640))
	if t > Crossing.THERE:                   # le curseur du joueur les a rattrapées ; et cette fois, personne ne tire sur le fil
		var u := ease(clampf((t - Crossing.THERE) / 1.6, 0, 1), .3); var p := (w.at + Vector2(420, -760)).lerp(w.at + Vector2(74, -74 + 5 * sin(_t * 2)), u)
		_cursor(p, Color("#4db4ff"))

## Un nom du générique, dans sa petite fenêtre. La première est celle de l'entreprise : elle se dérègle, et elle s'efface.
func _credit(i: int, t: float, lasts: float, at: Vector2) -> void:
	if t < 0 or t > lasts: return
	var c: Array = Texts.CREDITS[i]; var bad := clampf((t - 1.7) / .9, 0, 1) if i == 0 else 0.0
	var k := ease(clampf(t / .16, 0, 1), .4) * (1.0 if i == 0 else ease(clampf((lasts - t) / .16, 0, 1), .4)); var size := Vector2(374, 142)
	if bad > 0 and int(_t * 24) % 5 == 0: at += Vector2(randf_range(-26, 26), 0) * bad
	var r := Rect2(at + size * (1 - k) / 2, size * k)
	draw_rect(Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, .35)); draw_rect(r.grow(3), INK); draw_rect(r, PAPER); draw_rect(Rect2(r.position, Vector2(r.size.x, 30 * k)), Color("#7a1f1f") if i == 0 else Color("#2f4fb0"))
	if k < 1: return
	draw_string(TITLE, at + Vector2(14, 23), c[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	var name_ := Texts.named(c[2])
	if bad > 0: for j in name_.length(): if fposmod(sin(j * 91.7 + floorf(_t * 14)) * 437.5, 1) < bad * .8: name_[j] = "#%/?&_X$"[int(fposmod(j * 3 + floorf(_t * 14), 8))]
	draw_string(MONO, at + Vector2(24, 66), c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#5c4852"))
	for o: Array in [[Vector2(-5, 0), Color("#4decff")], [Vector2(5, 0), Color("#ff3a8c")], [Vector2.ZERO, Color("#1f1a3a")]]:
		if bad > 0 or o[0] == Vector2.ZERO: draw_string(TITLE, at + Vector2(24, 114) + o[0] * (1 + 2 * bad), name_, HORIZONTAL_ALIGNMENT_LEFT, 330, 52, o[1])
	if bad <= 0: return
	for j in 12:                         # des bandes manquent, de plus en plus : on voit la forêt au travers
		var h := fposmod(sin(j * 57.3 + floorf(_t * 9)) * 4375.5, 1.0)
		if h < bad: draw_rect(Rect2(at + Vector2(-8 + 40 * (h - .5), j * 12), Vector2(size.x + 16, 12)), [Color("#4decff"), Color("#ff3a8c"), INK, Color("#0b1028")][j % 4] if h < bad * .5 else Color("#0b1028", .9))
