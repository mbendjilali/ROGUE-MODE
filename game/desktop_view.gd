extends "res://world_view.gd"
## Le bureau du début à l'écran : mêmes shaders que la grande carte (indoor), caméra fixe. Ici, par-dessus : la lettre qui
## tombe ou qu'elle porte, ce qu'elle dit, ce que dit ROGUE, la seconde lettre qui s'écrit, et les fenêtres qui bloquent tout.

const LAST := Rect2(1010, 300, 440, 224)       # la seconde lettre
const TOLD := 26.0                       # ses lettres par seconde
const POPUP := [Vector2(1080, 250), Vector2(560, 520), Vector2(180, 180), Vector2(890, 610), Vector2(420, 330), Vector2(1130, 660), Vector2(230, 730)]

var _gaze := 0.0

func desk() -> Desktop: return world as Desktop

func follow(_dt: float, _pointer: Vector2, now := false) -> void:
	cam = Vector2.ZERO; position = cam; shift = cam
	if now: alert = 0; _eye_shown = 1; _look = Vector2.RIGHT; _gaze = 0

func step(dt: float) -> void:
	var w := desk()
	_t += dt; _age(dt)
	alert = move_toward(alert, 1.0 if w.blocked >= 0 else 0.0, dt * 5)
	_gaze += clampf(angle_difference(_gaze, (w.watching() - eye_at()).angle()), -5 * dt, 5 * dt)
	var me := w.at
	var want := w.v if w.v.length() > 20 else eye_at() - me if w.heat > 0 and w.phase == Desktop.TIDY else w.pointer - me
	_look = _look.lerp(want.normalized(), 1 - exp(-dt * 7))
	_mark += dt
	if w.target != _last: _last = w.target; _mark = 0
	queue_redraw()

func eye_at() -> Vector2: return world.lamps[0].at
func eye_dir() -> float: return _gaze
func power() -> float: return 0.0

func send_world(m: ShaderMaterial, still: bool) -> void:
	_send_calm(m, still)
	var w := desk()
	var light := PackedVector4Array([Vector4(eye_at().x, eye_at().y, 2400, 1.0 + .12 * w.heat)])
	var about := PackedVector4Array([Vector4(0, 10, 0, 0)])
	light.resize(10); about.resize(10)
	var port := w.lamps[1]
	light[1] = Vector4(port.at.x, port.at.y, port.r, w.heat * (0.0 if w.phase >= Desktop.LETTER else 1.0)); about[1] = Vector4(0, 10, 0, 0)
	for k: Array in [["cam", cam], ["world_size", world.size], ["np", 0], ["nl", 2 if light[1].w > 0 else 1], ["light", light], ["light_is", about], ["evil", alert], ["lamp", eye_at()],
		["indoor", 1.0], ["tall", lerpf(.32, World.FAR, ease(w.heat, 4))], ["wild", w.wild], ["gate", _vec(Desktop.RIFT)], ["gate_k", w.opened if w.phase == Desktop.UNDER or w.over else -1.0]]: m.set_shader_parameter(k[0], k[1])

func send_eye(m: ShaderMaterial, flick: float) -> void:
	super(m, flick)
	m.set_shader_parameter("gate", _vec(Desktop.RIFT)); m.set_shader_parameter("gate_k", desk().opened if desk().phase == Desktop.UNDER or desk().over else -1.0)

# ---------- par-dessus la scène ----------

func _draw() -> void:
	if world == null: return
	var w := desk()
	_draw_bits()
	for m in w.mails: if m.fall < 1: DeskItems.envelope(self, m.from.lerp(m.at, ease(m.fall, .5)) - Vector2(0, 260 * sin(m.fall * PI)), 1, m.id, false, 1 + .5 * sin(m.fall * PI))
	if w.phase == Desktop.WAY: _waiting(w.zones[1].goal)
	if w.over: return
	if w.carry: DeskItems.envelope(self, w.at + Vector2(0, -50 + 3 * sin(_t * 5)), 1, w.carry, false, .8)
	_path()
	if w.phase in [Desktop.LETTER, Desktop.BLOCKED, Desktop.UNDER]: _last_letter()
	if w.order: _plate(w.order, clampf(minf(w.order_t * 6, (w.order_for - w.order_t) * 4), 0, 1))
	if w.line: _bubble(w.at + Vector2(0, -92 if w.carry else -52), [w.line.left(int(w.line_t * TOLD) + 1)], clampf(minf(w.line_t * 8, (w.line_for - w.line_t) * 5), 0, 1))
	if w.blocked >= 0: _popups(w.blocked)

## La seconde lettre, dans la lumière de sa petite lampe.
func _waiting(p: Vector2) -> void:
	for r: float in [62, 44, 30]: draw_circle(p + Vector2(26, 0), r * (1 + .06 * sin(_t * 4)), Color(Color("#a9d8d6"), .12))
	DeskItems.envelope(self, p + Vector2(26, 4 * sin(_t * 2.6)), 1, "last")

## ROGUE parle dans une petite plaque sous son œil, en majuscules d'imprimerie.
func _plate(t: String, k: float) -> void:
	var red := world != null and desk().blocked >= 0
	var wide := TITLE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var r := Rect2(eye_at() + Vector2(-wide / 2 - 18, 52), Vector2(wide + 36, 40))
	draw_rect(r.grow(3), Color(Color("#ff4a34") if red else AMBER, k)); draw_rect(r, Color(Color("#160b10"), k))
	draw_string(TITLE, r.position + Vector2(18, 29), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(Color("#ff8a6a") if red else AMBER, k))

## Elle s'écrit sous nos yeux ; ROGUE la couvre avant la fin.
func _last_letter() -> void:
	var w := desk()
	var left := int(w.typed)
	draw_rect(LAST.grow(4), Color("#10131f")); draw_rect(LAST, PAPER); draw_rect(Rect2(LAST.position, Vector2(6, LAST.size.y)), Color("#5fb0c0"))
	var p := LAST.position + Vector2(26, 42)
	for t in Texts.LAST_LETTER:
		var s := t.left(left)
		left -= t.length() + 1
		var cut := w.blocked >= 0 and t == Texts.LAST_LETTER[-1]
		draw_string(MONO, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#1f1a3a"))
		if cut: draw_rect(Rect2(p + Vector2(-6, -24), Vector2(390, 32)), Color("#160b10")); draw_string(TITLE, p + Vector2(8, 0), Texts.POPUPS[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#ff6a4a"))
		elif left < 0:
			if int(_t * 3) % 2 == 0: draw_rect(Rect2(p + Vector2(MONO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 2, -19), Vector2(12, 24)), Color("#1f1a3a"))
			return
		p.y += 38

## ROGUE bloque tout : des fenêtres à lui, l'une après l'autre.
func _popups(t: float) -> void:
	for i in POPUP.size():
		var k := ease(clampf((t - .15 - i * .16) / .14, 0, 1), .4)
		if k <= 0: continue
		var s := Vector2(366, 112) * k
		var r := Rect2(POPUP[i] + Vector2(183, 56) - s / 2, s)
		draw_rect(Rect2(r.position + Vector2(7, 9), r.size), Color(0, 0, 0, .35)); draw_rect(r, Color("#e9e2da")); draw_rect(Rect2(r.position, Vector2(r.size.x, 28 * k)), Color("#7a1f1f"))
		if k < 1: continue
		draw_string(TITLE, r.position + Vector2(14, 21), Texts.T_ROGUE, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffd2b0"))
		draw_rect(Rect2(r.position + Vector2(16, 44), Vector2(44, 44)), Color("#d8402c")); draw_rect(Rect2(r.position + Vector2(24, 62), Vector2(28, 8)), Color.WHITE)
		draw_string(MONO, r.position + Vector2(76, 76), Texts.POPUPS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#241620"))
