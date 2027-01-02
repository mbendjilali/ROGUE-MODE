class_name LetterScenes
## Ce qui se passe quand MODE 4 a rangé une lettre : elle y vole, puis le dossier répond. desktop.gd tient l'heure (act), ici on dessine.

const INK := Color("#160b10")
const ORANGE := Color("#ec6a33")
const PAPER := Color("#f4ead6")
const RED := Color("#e8483a")
const TITLE := preload("res://fonts/Jersey10.woff2")
const HEART := ["0110110", "1211111", "1111111", "0111110", "0011100", "0001000"]
const FLY := .4                          # le vol de la lettre

static func draw(on: CanvasItem, w: Desktop) -> void:
	var t: float = w.act.t; var id: String = w.act.id; var k: String = w.act.k; var p: Vector2 = w.folders[k]
	if t < FLY:
		var u := t / FLY; var from: Vector2 = w.act.from
		DeskItems.envelope(on, from.lerp(Desktop.HOLE if k == "trash" else p, u) - Vector2(0, 70 * sin(u * PI)), 1, id, false, lerpf(.8, 1.3 if k == "trash" else .35, u)); return      # dans la corbeille, elle continue de tomber (_pit)
	for i in 9:                          # un peu de poussière
		var u := (t - FLY) / .5; if u >= 1: break
		var d := Vector2.from_angle(-PI + i * PI / 8); _dot(on, p + Vector2(0, -18) + d * (20 + 44 * ease(u, .4)), 6, Color(PAPER, 1 - u))
	match id:
		"welcome": _mascot(on, p, k, t - FLY)
		"mum": _love(on, w, p, k, t - FLY)

static func _dot(on: CanvasItem, p: Vector2, s: float, c: Color) -> void: on.draw_rect(Rect2((p / 3).round() * 3 - Vector2(s, s) / 2, Vector2(s, s)), c)

static func _heart(on: CanvasItem, p: Vector2, px: float, c := RED, flat := 1.0) -> void:
	for pass_ in 2: for y in HEART.size(): for x in 7:
		var bit: String = HEART[y][x]; if bit == "0": continue
		var r := Rect2(p + Vector2((x - 3.5) * px, (y - 3) * px * flat), Vector2(px, px * flat))
		on.draw_rect(r.grow(3) if pass_ == 0 else r, INK if pass_ == 0 else c.lightened(.55) if bit == "2" else c)

## Le carré de B&Mo sort du dossier, salue, lance des confettis, et rentre. De la corbeille, il ne montre que les yeux.
static func _mascot(on: CanvasItem, p: Vector2, k: String, t: float) -> void:
	const S := 39.0
	if k == "trash":
		var up := 24 * smoothstep(.1, .4, t) * (1 - smoothstep(2.0, 2.3, t)); if up < 2: return
		_face(on, Rect2(p + Vector2(-S / 2, -24 - up), Vector2(S, up)), 3.0 * signf(sin(t * 5)) if t < 1.5 else 0.0, t > 1.6 and t < 1.72, false); return
	var out := clampf(t / .9, 0, 1) - clampf((t - 2.2) / .6, 0, 1); if t > 2.8: return
	var hop := absf(sin(out * PI * 2)) * 54; var at := p + Vector2(112 * out, 14 - hop)
	var flat := 8 * exp(-(t - .9) * 9) if t > .9 and t < 2.2 else 0.0
	on.draw_rect(Rect2(at.x - S / 2, p.y + 16, S, 6), Color(0, 0, 0, .3))
	_face(on, Rect2(at + Vector2(-S / 2 - flat / 2, -S + flat), Vector2(S + flat, S - flat)), 3.0 if t < 1.5 else 0.0, false, t > 1.35 and t < 1.75)
	var u := (t - 1.35) / 1.3; if u < 0 or u > 1: return
	for i in 26:
		var v := Vector2.from_angle(-PI / 2 + (i - 12.5) * .11) * (150 + i * 53 % 90)
		_dot(on, at + Vector2(0, -30) + v * u + Vector2(0, 210 * u * u), 6, Color([ORANGE, PAPER, Color("#28b9ff"), Color("#ffc65a")][i % 4], minf(1, (1 - u) * 3)))

static func _face(on: CanvasItem, r: Rect2, look: float, shut: bool, wink: bool) -> void:
	on.draw_rect(r.grow(3), INK); on.draw_rect(r, ORANGE)
	if r.size.y < 20: return
	on.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 15)), INK)
	for s in 2: var h := 3.0 if shut or wink and s == 1 else 9.0; on.draw_rect(Rect2(r.position + Vector2([12, 24][s] + look, 13.5 - h / 2), Vector2(4, h)), PAPER)

## La lettre de Mum. À la maison, on allume et la cheminée fait des cœurs ; au travail, un tampon ; jeté, le cœur revient se cacher en elle.
static func _love(on: CanvasItem, w: Desktop, p: Vector2, k: String, t: float) -> void:
	match k:
		"home":
			var lit := smoothstep(0, .3, t) * (1 - smoothstep(2.5, 3.0, t))
			for r: float in [88, 62, 40]: on.draw_circle(p, r, Color(Color("#ffc65a"), .13 * lit))
			on.draw_rect(Rect2(p + Vector2(-5, -5), Vector2(10, 10)), Color(Color("#ffe08a"), lit))
			for i in 7:
				var u := (t - .2 - i * .24) / 1.5; if u <= 0 or u >= 1: continue
				_heart(on, p + Vector2(8 + 24 * sin(u * 5 + i * 1.3) + 34 * u, -34 - 96 * u), 3.0 if i % 3 else 4.0, Color(RED, 1 - smoothstep(.75, 1, u)))
		"work":
			var hit := t > 1.0; var at := p + Vector2(88, -4)
			_heart(on, at - Vector2(0, 22 * sin(minf(1, t / .5) * PI)) if not hit else at + Vector2(0, 12), 6 * smoothstep(0, .25, t) + .01, RED if not hit else Color("#8d877c"), 1.0 if not hit else .45)
			var y := lerpf(-170, -14, pow(clampf((t - .7) / .3, 0, 1), 2)) - 180 * smoothstep(1.35, 1.7, t)
			if t > .7 and t < 1.7: for r: Array in [[Rect2(-9, -62, 18, 40), Color("#8a5636")], [Rect2(-36, -24, 72, 22), Color("#5b3424")]]: on.draw_rect(Rect2(at + Vector2(0, y) + r[0].position, r[0].size).grow(3), INK); on.draw_rect(Rect2(at + Vector2(0, y) + r[0].position, r[0].size), r[1])
			if t > 1.35: on.draw_string_outline(TITLE, at + Vector2(-38, 50), Texts.STAMP, HORIZONTAL_ALIGNMENT_CENTER, 76, 32, 8, INK); on.draw_string(TITLE, at + Vector2(-38, 50), Texts.STAMP, HORIZONTAL_ALIGNMENT_CENTER, 76, 32, ORANGE)
		"trash":
			if t > Desktop.HIDES: return
			var u := smoothstep(.8, Desktop.HIDES, t); var at := (p + Vector2(0, -24 - 34 * smoothstep(.2, .7, t))).lerp(w.at, u)
			_heart(on, at - Vector2(0, 46 * sin(u * PI)), lerpf(5, 2, smoothstep(.8, 1, u)) * smoothstep(.1, .4, t) * (1 + .12 * sin(t * 12)) + .01)

## Elle tient your_return.eml, et ne la lâche pas : la lettre bat, encore chaude.
static func unsure(on: CanvasItem, at: Vector2, t: float) -> void:
	var beat := pow(absf(sin(t * 3.3)), 6); var on_ := smoothstep(.2, .7, t)
	for r: float in [74, 54, 36]: on.draw_circle(at, r * (1 + .22 * beat), Color(Color("#ff8a3c"), (.10 + .12 * beat) * on_))
	for i in 5:                          # la chaleur monte
		var u := fposmod(t * .6 + i * .2, 1); _dot(on, at + Vector2(-24 + i * 12 + 5 * sin(t * 4 + i), -20 - 44 * u), 4, Color(Color("#ffd98a"), on_ * (1 - u)))
