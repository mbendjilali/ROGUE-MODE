extends Node2D
## Dessine le contenu des fenêtres dans l'atlas (emplacements de 720 x 520, échelle 2),
## ou la barre du haut et les objets du bureau, à l'échelle 1,5. Redessiné seulement quand un texte change.

@export var is_desk := false

const TITLE := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
const ORANGE := Color("#ec6a33")
const INK := Color("#2b1a24")
const SLOT := Vector2(720, 520)
const END_SLOT := 5
const DLG := Rect2(620, 330, 356, 174)   # le dialogue de fin
const BUTTON := Rect2(804, 458, 156, 32)

var world: World                         # le lieu où elle est ; null dans l'arène de DEBUG
var fight: Fight                         # combat en cours
var help: Array[String] = []
var _k := 2.0                            # échelle
var _o := Vector2.ZERO                   # coin de l'emplacement
var _photo := {}                         # couloir déjà calculé, par taille

func _draw() -> void:
	if world == null and fight == null: return
	if is_desk:
		_k = 1.5
		_desk()
		return
	if world:
		for i in world.wins.size():
			_o = Vector2(i % 4, i / 4) * SLOT
			_file(world.wins[i].w, world.wins[i].h, world.file(i))
		_o = Vector2(3, 4) * SLOT
		if world.modal: _gate_end(DLG.size.x, DLG.size.y)
		return
	for p in fight.panes:
		_o = _slot(p.slot)
		var s := p.box.size
		match p.kind:
			0: _notes(s.x, s.y, p.fixed, help, fight.note)
			1: _alert(s.x, s.y, p.fixed)
			2: _image(s.x, s.y, p.fixed)
			3: _term(s.x, s.y, p.fixed)
	if fight.gone >= 1:
		_o = _slot(END_SLOT)
		_fight_end(DLG.size.x, DLG.size.y)

@warning_ignore("integer_division")
static func _slot(i: int) -> Vector2: return Vector2(i % 2, i / 2) * SLOT

# ---------- outils ----------

func _rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(_o + Vector2(x, y) * _k, Vector2(w, h) * _k), c)

func _ramp(x: float, y: float, w: float, h: float, a: Color, b: Color) -> void:
	var p := _o + Vector2(x, y) * _k
	var q := p + Vector2(w, h) * _k
	draw_polygon([p, Vector2(q.x, p.y), q, Vector2(p.x, q.y)], [a, a, b, b])

func _disc(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(_o + Vector2(x, y) * _k, r * _k, c, true, -1, true)

## Texte centré en hauteur sur y, resserré s'il dépasse room. align : 0 gauche, 1 centre, 2 droite.
func _text(t: String, x: float, y: float, size: int, c: Color, font: Font = MONO, room := 0.0, align := 0) -> void:
	var px := int(size * _k)
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var squeeze := minf(1, room * _k / w) if room > 0 and w > 0 else 1.0
	var base := (font.get_ascent(px) - font.get_descent(px)) / 2
	draw_set_transform(_o + Vector2(x, y) * _k + Vector2(-w * squeeze * align / 2, base), 0, Vector2(squeeze, 1))
	draw_string(font, Vector2.ZERO, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
	draw_set_transform(Vector2.ZERO)

static func padlock(on: CanvasItem, at: Vector2, k: float, c: Color) -> void:
	for layer in 2:
		var tint := Color("#1a0f16") if layer == 0 else c
		var g := k * .7 if layer == 0 else 0.0
		for p: Array in [[-3, -5, 6, 1.5], [-3, -5, 1.5, 5], [1.5, -5, 1.5, 5], [-4.5, -.5, 9, 7]]:
			on.draw_rect(Rect2(at + Vector2(p[0], p[1]) * k, Vector2(p[2], p[3]) * k).grow(g), tint)
	on.draw_rect(Rect2(at + Vector2(-.75, 1.5) * k, Vector2(1.5, 3) * k), Color("#1a0f16"))

# ---------- fenêtres ----------

func _frame(w: float, h: float, title: String, fixed: bool) -> void:
	_rect(0, 0, w, h, Color("#e9e2da"))
	_ramp(0, 0, w, 28, Color("#5b574f"), Color("#3a3732"))
	var x := 12.0
	if fixed:                            # cadenas
		var lock := Color("#a89f92")
		draw_arc(_o + Vector2(w - 17, 11) * _k, 4 * _k, PI, TAU, 16, lock, 2 * _k, true)
		_rect(w - 23, 12, 12, 9, lock)
	else:
		for c in [ORANGE, Color("#8d877c"), Color("#8d877c")]:
			_disc(x + 4, 14, 7.5, Color("#2a2824"))
			_disc(x + 4, 14, 6, c)
			x += 19
	_text(title, x + 4, 15, 22, Color("#efe6da"), TITLE, w - x - 34)

func _alert(w: float, h: float, fixed: bool) -> void:
	_frame(w, h, Texts.T_ALERT, fixed)
	for i in 11: _rect(42 - (i + 1) * 2.2, 48 + i * 4, (i + 1) * 4.4, 4, ORANGE)
	_rect(40, 62, 4, 14, Color.WHITE)
	_rect(40, 80, 4, 4, Color.WHITE)
	_text(Texts.alert_title, 82, 58, 25, INK, TITLE, w - 92)
	_text(Texts.ALERT_PID, 82, 84, 21, Color("#3a2a32"), MONO, w - 92)
	var y := h - 42
	_rect(w - 260, y, 96, 29, Color("#d5cac0"))
	_rect(w - 156, y, 142, 29, ORANGE)
	_text(Texts.ALERT_WAIT, w - 246, y + 15, 22, INK, TITLE, 76)
	_text(Texts.ALERT_KILL, w - 147, y + 15, 22, Color("#2a0d14"), TITLE, 126)

func _notes(w: float, h: float, fixed: bool, lines: Array, message: String) -> void:
	_frame(w, h, Texts.T_NOTES, fixed)
	_rect(0, 28, w, h - 28, Color("#f6f1ea"))
	var step := minf(23, (h - 38) / (lines.size() + 1))
	for i in lines.size(): _text(lines[i], 12, 44 + i * step, 21, Color("#1f1218"), MONO, w - 20)
	_text(message if message else "_", 12, 44 + lines.size() * step, 21, Color("#c4331c"), MONO, w - 20)

## Une fenêtre : papier, terminal, courrier, photo ou horloge.
func _file(w: float, h: float, f: Array) -> void:
	if f[0] == 3: _image(w, h, false); return
	if f[0] == 4: _clock(w, h); return
	_frame(w, h, f[1], false)
	_page(w, h, f, 21, minf(24, (h - 40) / f[2].size()))

func _page(w: float, h: float, f: Array, size: int, step: float) -> void:
	_rect(0, 28, w, h - 28, [Color("#f6f1ea"), Color("#2c0f24"), Color("#dfe6ea")][f[0]])
	if f[0] == 2: _rect(0, 28, 5, h - 28, Color("#3f7fae"))
	for i: int in f[2].size():
		var t: String = f[2][i]
		var c: Color = Color("#1f1218") if f[0] != 1 else Color("#ff7f4a") if t.begins_with("-") or t.contains("looking") or t.contains("outside") else Color("#e9dccf")
		_text(t, 14 if size < 24 else 30, 46 + i * step + (size - 21) * 1.6, size, c, MONO, w - 24)

func _gate_end(w: float, h: float) -> void:
	var all := world.trip()
	_frame(w, h, Texts.T_GATE, false)
	_text(Texts.GATE_DONE, 20, 54, 25, INK, TITLE, w - 40)
	_text(Texts.gate_score(all.time, all.fights, all.hides), 20, 84, 22, INK, MONO, w - 40)
	_text(Texts.gate_traces(all.found.size(), all.trace_count(), all.programs.filter(func(q: World.Program) -> bool: return q.dead).size()), 20, 107, 22, Color("#5c4852"), MONO, w - 40)
	_button(w, h, Texts.FIGHT_AGAIN)

func _term(w: float, h: float, fixed: bool) -> void:
	_frame(w, h, Texts.T_TERM, fixed)
	_rect(0, 28, w, h - 28, Color("#2c0f24"))
	var tint := [Color("#e9dccf"), Color("#c9adba"), Color("#ff7f4a")]
	for i in Texts.terminal.size(): _text(Texts.terminal[i][0], 12, 44 + i * 23, 21, tint[Texts.terminal[i][1]], MONO, w - 20)

## L'horloge du bureau, à l'heure du joueur.
func _clock(w: float, h: float) -> void:
	_frame(w, h, Texts.T_CLOCK, false)
	_rect(0, 28, w, h - 28, Color("#dfe3dc"))
	var c := Vector2(w / 2, 28 + (h - 28) / 2)
	var r := minf(w, h - 28) / 2 - 12
	_disc(c.x, c.y, r + 3, Color("#8d877c"))
	_disc(c.x, c.y, r, Color("#fbfaf5"))
	for i in 12:
		var d := Vector2.from_angle(i * TAU / 12)
		draw_line(_o + (c + d * r * (.78 if i % 3 == 0 else .88)) * _k, _o + (c + d * r * .95) * _k, INK, (4 if i % 3 == 0 else 2) * _k)
	var now := Time.get_datetime_dict_from_system()
	for hand: Array in [[(now.hour + now.minute / 60.0) / 12, .52, 6, INK], [now.minute / 60.0, .80, 4, INK]]:
		draw_line(_o + c * _k, _o + (c + Vector2.from_angle(hand[0] * TAU - PI / 2) * r * hand[1]) * _k, hand[3], hand[2] * _k)
	_disc(c.x, c.y, 6, ORANGE)

func _image(w: float, h: float, fixed: bool) -> void:
	_frame(w, h, Texts.T_IMAGE, fixed)
	_rect(0, 28, w, h - 28, Color("#1a1018"))
	var size := Vector2i(int(w / 3), int((h - 28) / 3))
	if not _photo.has(size): _photo[size] = _hallway(size)
	draw_texture_rect(_photo[size], Rect2(_o + Vector2(0, 28) * _k, Vector2(size) * 3 * _k), false)

## La photo du couloir : une porte claire, quelqu'un devant, en points tramés.
static func _hallway(size: Vector2i) -> ImageTexture:
	const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for j in size.y:
		for i in size.x:
			var x := (float(i) / size.x - .5) * 2
			var y := (float(j) / size.y - .42) * 2
			var m := maxf(absf(x) * .9, absf(y) * 1.15)
			var v := .42 * pow(1 - minf(m, 1), 1.3) + .05
			if absf(x) < .16 and y > -.30 and y < .36: v = .96
			if y > .36 and absf(x) < .16 + (y - .36) * .9: v = .30 + .45 * (1 - (y - .36))
			if absf(x) * .9 > absf(y) * 1.15 and absf(fmod(1 / maxf(m, .05), 1) - .5) < .10: v *= .35
			var hx := x + .02
			if hx * hx * 160 + (y - .02) * (y - .02) * 110 < 1 or (absf(hx) < .055 and y > .05 and y < .40): v = 0
			if v * 16 > BAYER[(j & 3) * 4 + (i & 3)] + .5: img.set_pixel(i, j, Color("#d9c3ae"))
	img.resize(size.x * 6, size.y * 6, Image.INTERPOLATE_NEAREST)     # points nets à l'échelle 2
	return ImageTexture.create_from_image(img)

func _button(w: float, h: float, label: String) -> void:
	_rect(w - 172, h - 46, 156, 32, ORANGE)      # voir BUTTON
	_text(label, w - 94, h - 29, 22, Color("#2a0d14"), TITLE, 0, 1)

func _fight_end(w: float, h: float) -> void:
	_frame(w, h, Texts.T_FIGHT_END, false)
	_text(Texts.FIGHT_WON, 20, 54, 25, INK, TITLE, w - 40)
	_text(Texts.fight_score(fight.time), 20, 84, 22, INK, MONO, w - 40)
	_text(Texts.fight_detail(fight.restarts, fight.parries), 20, 107, 22, Color("#5c4852"), MONO, w - 40)
	_button(w, h, Texts.FIGHT_AGAIN)

# ---------- barre du haut, et objets du bureau ----------

func _desk() -> void:
	if world is Desktop and world.phase < Desktop.BEHIND: DeskItems.all(self, world, _k)
	_ramp(0, 0, 1600, 36, Color("#4b4740"), Color("#33302b"))
	_rect(0, 35, 1600, 1.5, Color("#1c1a17"))
	_disc(24, 18, 8, ORANGE)
	_disc(24, 18, 3.4, Color("#33302b"))
	var c := Color("#e8dfd3")
	for i in 3: _text(Texts.MENU[i], 44 + [0, 106, 178][i], 19, 22, c, TITLE)
	_text(Texts.clock(Time.get_datetime_dict_from_system()), 1544, 19, 22, c, TITLE, 0, 2)
	if fight: _wave()

## Dans la barre du haut : la vague, et une petite fenêtre par Sentinelle restante.
func _wave() -> void:
	if fight.trap > 0: return
	var name := Texts.LONE if fight.lone else Texts.wave(fight.wave, fight.waves.size()) if not fight.hunting else Texts.HIDDEN if fight.lost > Fight.UNSEEN else Texts.HUNTED
	var fresh := fight.pause > .5 if not fight.hunting else fight.lost <= Fight.UNSEEN and not fight.won
	if fresh: _rect(700, 4, 200, 28, ORANGE)
	_text(name, 800, 19, 22, Color("#2a0d14") if fresh else Color("#e8dfd3"), TITLE, 0, 1)
	if fight.fury >= Fight.FURY and not fight.won:      # super-combo prêt
		_rect(452, 4, 232, 28, ORANGE)
		_text(Texts.SUPER, 568, 19, 22, Color("#2a0d14"), TITLE, 0, 1)
	for i in fight.to_come + fight.foes.size():
		_rect(920 + i * 22, 11, 16, 14, Color("#4fd1b3"))
		_rect(920 + i * 22, 11, 16, 4, Color("#8d877c"))

