extends Node2D
## Dessine le combat en formes simples, en coordonnées du jeu (1600 x 900). Prototype : aucun décor.

const TITLE := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
const DIALOG := Rect2(610, 330, 380, 190)
const BUTTON := Rect2(810, 466, 164, 36)
const TEAL := Color("#39c9a8")
const ORANGE := Color("#ec6a33")
const VIOLET := Color("#a06be0")
const POINTER := [Vector2(0, 0), Vector2(0, 17), Vector2(4, 13), Vector2(7, 20), Vector2(10, 19), Vector2(7, 12), Vector2(12, 12)]

var fight: Fight
var floor_material: ShaderMaterial
var help: Array[String] = []
var _bits: Array[Dictionary] = []        # éclats
var _t := 0.0

func on_spark(at: Vector2, dir: Vector2, kind: int, count: int) -> void:
	for i in count:
		var a := dir.angle() + randf_range(-.9, .9) if dir != Vector2.ZERO else randf() * TAU
		_bits.append({p = at, v = Vector2.from_angle(a) * randf_range(80, 520), life = randf_range(.2, .55),
			size = randf_range(3, 9), color = [Color("#7a4bb8"), Color("#ffe2b0"), Color("#d8ccc4")][kind]})

func advance(dt: float) -> void:
	_t += dt
	for b in _bits: b.p += b.v * dt; b.v *= exp(-5 * dt); b.life -= dt
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.life > 0)
	_send_floor()
	queue_redraw()

func glow() -> float:                    # la lampe crachote avant de se rallumer
	if fight.lamp_off <= 0: return 1.0
	return .5 if fight.lamp_off < .5 and int(_t * 24) % 3 == 0 else 0.0

func _send_floor() -> void:
	var box := PackedVector4Array(); box.resize(14)
	var info := PackedVector2Array(); info.resize(14)
	var n := 0
	for w in fight.panes:
		if w.shown <= .5: continue
		var c := w.box.get_center()
		box[n] = Vector4(c.x, c.y, w.box.size.x / 2, w.box.size.y / 2); info[n] = Vector2(Fight.SHADOW_T, 0); n += 1
	for f in fight.foes:
		if f.state != Fight.ARRIVE: box[n] = Vector4(f.at.x, f.at.y, Fight.FOE, Fight.FOE); info[n] = Vector2(Fight.SHADOW_T, 0); n += 1
	if fight.guarding:
		var c := fight.shield_center()
		box[n] = Vector4(c.x, c.y, Fight.SHIELD.x, Fight.SHIELD.y); info[n] = Vector2(Fight.SHADOW_T, fight.aim.angle()); n += 1
	for k: Array in [["lamp", fight.lamp], ["beam", fight.beam], ["cone", Fight.CONE], ["glow", glow()], ["nb", n], ["box", box], ["info", info]]:
		floor_material.set_shader_parameter(k[0], k[1])

func _text(s: String, p: Vector2, size: int, c: Color, font: Font = MONO, align := 0) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, p + Vector2(-w * align / 2, (font.get_ascent(size) - font.get_descent(size)) / 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

func _draw() -> void:
	if fight == null: return
	for f in fight.foes: _warning(f)
	for w in fight.panes: _pane(w)
	for f in fight.foes: _foe(f)
	if not fight.won: _mia()
	for b in _bits: draw_rect(Rect2(b.p - Vector2.ONE * b.size / 2, Vector2.ONE * b.size), Color(b.color, minf(1, b.life * 5)))
	draw_rect(Rect2(0, 0, 1600, 36), Color("#3a3732"))
	_text(Texts.wave(fight.wave, Fight.WAVES.size()), Vector2(44, 19), 24, Color("#e8dfd3"), TITLE)
	var left := fight.to_come + fight.foes.size()
	for i in left: draw_rect(Rect2(1540 - i * 26, 11, 16, 16), TEAL)
	if fight.pause > .5 and not fight.won: _text(Texts.wave(fight.wave, Fight.WAVES.size()), Vector2(800, 200), 72, Color(1, .93, .85, minf(1, (fight.pause - .5) * 2)), TITLE, 1)
	if fight.won: _dialog()

func _pane(w: Fight.Pane) -> void:
	var grow := ease(w.shown, .3)
	var r := Rect2(w.box.get_center() - w.box.size / 2 * grow, w.box.size * grow)
	draw_rect(r.grow(2), Color("#1a0f1e"))
	draw_rect(r, Color("#b7aab0") if w.kind != 3 else Color("#3a1c35"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 26)), Color("#4b4740"))
	if w.shown < 1: return
	_text([Texts.T_NOTES, Texts.T_IMAGE, Texts.T_ALERT, Texts.T_TERM][w.kind], r.position + Vector2(12, 14), 20, Color("#e0d6ca"), TITLE)
	if w.kind == 0 and fight.wave == 0:
		for i in help.size(): _text(help[i], r.position + Vector2(14, 48 + i * 27), 22, Color("#1f1218"))
	else:
		var ink := Color(1, 1, 1, .14) if w.kind == 3 else Color(0, 0, 0, .16)
		for i in int((r.size.y - 50) / 22): draw_rect(Rect2(r.position + Vector2(16, 44 + i * 22), Vector2((r.size.x - 32) * [.9, .6, .75, .45][i % 4], 8)), ink)
	for i in Fight.PANE_HP - w.hp:       # fêlures
		var c := r.position + r.size * Vector2([.3, .7][i % 2], .55)
		for k in 6:
			var a := Vector2.from_angle(k * 1.05 + i)
			draw_polyline([c, c + a * 26, c + a.rotated(.35) * 58], Color("#1a0f1e"), 2.5)
	if w.thrown: draw_rect(r.grow(1), Color("#ffe2b0"), false, 3)

func _warning(f: Fight.Foe) -> void:     # le chemin de la charge, qui se remplit
	if f.state != Fight.AIM: return
	var k := 1 - clampf(f.clock / Fight.WARN, 0, 1)
	var side := f.dir.orthogonal() * Fight.FOE
	var far := f.dir * Fight.CHARGE_LENGTH
	draw_colored_polygon([f.at + side, f.at + side + far, f.at - side + far, f.at - side], Color(1, .18, .12, .20))
	draw_colored_polygon([f.at + side, f.at + side + far * k, f.at - side + far * k, f.at - side], Color(1, .22, .12, .42))

func _foe(f: Fight.Foe) -> void:
	var c := TEAL
	var p := f.at
	match f.state:
		Fight.ARRIVE: c = Color(TEAL, .15 + .5 * randf())
		Fight.AIM: c = Color("#ff4a2c") if int(_t * 16) % 2 == 0 else Color("#ffd9c8"); p += Vector2(randf_range(-2, 2), randf_range(-2, 2))
		Fight.CHARGE: c = Color("#ff4a2c")
		Fight.STUNNED: c = Color("#7d9a94")
	if f.flash > 0: c = Color.WHITE
	var a := f.dir.angle()
	var shape: PackedVector2Array = []
	for v: Vector2 in [Vector2(34, 0), Vector2(8, 25), Vector2(-24, 21), Vector2(-15, 0), Vector2(-24, -21), Vector2(8, -25)]: shape.append(p + v.rotated(a))
	draw_colored_polygon(shape, c)
	shape.append(shape[0])
	draw_polyline(shape, Color("#0b1a18"), 3, true)
	draw_circle(p + f.dir * 6, 9, Color("#0b1a18"), true, -1, true)
	draw_circle(p + f.dir * 9, 4, Color("#eafff8") if f.state != Fight.STUNNED else Color("#35514b"), true, -1, true)
	if f.state == Fight.ARRIVE: return
	for i in Fight.FOE_HP: draw_rect(Rect2(f.at + Vector2(-23 + i * 12, -48), Vector2(9, 6)), Color("#ffe2b0") if i < f.hp else Color(0, 0, 0, .5))
	if f.state == Fight.STUNNED:
		for i in 3: draw_circle(f.at + Vector2(cos(_t * 6 + i * TAU / 3) * 26, -32 + sin(_t * 6 + i * TAU / 3) * 8), 4, Color("#ffe08a"), true, -1, true)

func _mia() -> void:
	var k := .62 + .38 * fight.ink / Fight.INK
	if fight.dead > 0: k = maxf(0, fight.dead / 1.3) * .6
	var under := fight.covered() != null
	var rim := VIOLET.lerp(Color("#ff8a3c"), fight.light)
	var ink := Color("#0a0610").lerp(Color("#5a1c10"), fight.light * .7)
	if under: ink.a = .82
	if fight.safe_for > 0 and fight.dead <= 0 and int(_t * 18) % 2 == 0: rim = Color.WHITE
	for pass_i in 2:
		for i in fight.trail.size():
			var r := (25.0 - i * 2.9) * k
			draw_circle(fight.trail[i], r + (3.5 if pass_i == 0 else 0.0), rim if pass_i == 0 else ink, true, -1, true)
	if fight.dead > 0: return
	var eyes := fight.at + fight.aim * 7 + Vector2(0, -4)
	for s in [-1, 1]: draw_rect(Rect2(eyes + Vector2(s * 7.5 - 2.3, -5 if fight.light == 0 else -7), Vector2(4.6, 10 if fight.light == 0 else 14)), Color("#ffe8c8"))
	if fight.ink < Fight.INK - 1:        # son encre, en arc autour d'elle
		draw_arc(fight.at, 40, 0, TAU, 40, Color("#140a1a", .75), 9, true)
		draw_arc(fight.at, 40, -PI / 2, -PI / 2 + TAU * fight.ink / Fight.INK, 40, Color("#ff5a34") if fight.ink < 35 else Color("#ffe8c8"), 4, true)
	if fight.guarding: _shield()
	_sword()

func _shield() -> void:                  # une petite fenêtre vue de haut
	var c := fight.shield_center()
	var x := fight.aim * Fight.SHIELD.x
	var y := fight.aim.orthogonal() * Fight.SHIELD.y
	var bright := fight.guard_for < Fight.PERFECT
	draw_colored_polygon([c - x * 1.3 - y * 1.04, c + x * 1.3 - y * 1.04, c + x * 1.3 + y * 1.04, c - x * 1.3 + y * 1.04], Color("#1a0f1e"))
	draw_colored_polygon([c - x - y, c + x - y, c + x + y, c - x + y], Color.WHITE if bright else Color("#e9e2da"))
	draw_colored_polygon([c + x * .1 - y, c + x - y, c + x + y, c + x * .1 + y], ORANGE)

func _sword() -> void:                   # un curseur de souris volé
	var a := fight.aim.angle() + .95
	var tip := 66.0
	if fight.swing > 0:
		var k := ease(1 - fight.swing / Fight.SWING, .45)
		var heavy := fight.combo == 2
		var reach := Fight.REACH * (1.2 if heavy else 1.0)
		var from := fight.aim.angle() - Fight.ARC * fight.swing_side
		a = lerpf(from, fight.aim.angle() + Fight.ARC * fight.swing_side, k)
		tip = reach
		var arc: PackedVector2Array = []
		for i in 13: arc.append(fight.at + Vector2.from_angle(lerpf(from, a, i / 12.0)) * reach)
		for i in 13: arc.append(fight.at + Vector2.from_angle(lerpf(a, from, i / 12.0)) * reach * lerpf(.55, .92, i / 12.0))
		if k > .08: draw_colored_polygon(arc, Color(1, .95, .85, .75) if heavy else Color(1, .95, .85, .5))
	elif fight.guarding: a = fight.aim.angle() + 2.2; tip = 62
	var dir := Vector2.from_angle(a)
	var turn := dir.angle() - Vector2(-.4, -.917).angle()
	var shape: PackedVector2Array = []
	for p: Vector2 in POINTER: shape.append(fight.at + dir * tip + (p * 2.1).rotated(turn))
	draw_colored_polygon(shape, Color.WHITE)
	shape.append(shape[0])
	draw_polyline(shape, Color("#1a0f1e"), 2.5, true)

func _dialog() -> void:
	draw_rect(DIALOG.grow(3), Color("#1a0f1e"))
	draw_rect(DIALOG, Color("#e9e2da"))
	draw_rect(Rect2(DIALOG.position, Vector2(DIALOG.size.x, 28)), Color("#4b4740"))
	var p := DIALOG.position
	_text(Texts.T_FIGHT_END, p + Vector2(16, 15), 22, Color("#efe6da"), TITLE)
	_text(Texts.FIGHT_WON, p + Vector2(20, 58), 27, Color("#2b1a24"), TITLE)
	_text(Texts.fight_score(fight.time), p + Vector2(20, 88), 24, Color("#a8501a"))
	_text(Texts.fight_detail(fight.restarts, fight.parries), p + Vector2(20, 113), 22, Color("#2b1a24"))
	draw_rect(BUTTON, ORANGE)
	_text(Texts.FIGHT_AGAIN, BUTTON.get_center(), 24, Color("#2a0d14"), TITLE, 1)
