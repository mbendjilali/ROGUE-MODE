class_name Diver
## Un joueur attentif, pour la poursuite : il fonce dans la fenêtre rouge la plus proche, se met à l'ombre quand l'œil regarde,
## et finit par « Cancel ». Rend vrai quand il fonce. Sert aux tests et à tools/playthrough.gd.

static var quiet := false                # il préfère le passage ouvert, plus loin, à la vitre qui s'entend

static func play(c: Chase) -> bool:
	c.keys = false
	var below: Array = c.panes.filter(func(b: Chase.Pane) -> bool: return b.y > c.at.y and b.art >= Chase.RED)
	below.sort_custom(func(a: Chase.Pane, b: Chase.Pane) -> bool: return a.y < b.y)
	if below and not (c.look > 0 and below[0].y - c.at.y > 150 and c.panes.any(func(b: Chase.Pane) -> bool: return b.y < c.at.y and not c.burnt(b))):
		var y: float = below[0].y
		if below[0].art == Chase.GATE:
			c.aim = Vector2(1170, maxf(300, y - 60))
			if absf(c.at.x - 1170) > 60 or y - c.at.y > 200: return false
			c.aim = Vector2(1170, y + 60); return true
		var reds := below.filter(func(b: Chase.Pane) -> bool: return b.y < y + 10 and b.art == Chase.RED)
		reds.sort_custom(func(a: Chase.Pane, b: Chase.Pane) -> bool: return absf(a.x + 160 - c.at.x) < absf(b.x + 160 - c.at.x))
		var x: float = reds[0].x + 160 if reds else 800.0
		if c.part == Chase.ALL and (quiet or not reds):
			for i in 5: if not below.any(func(b: Chase.Pane) -> bool: return absf(b.x - i * 320) < 10 and b.y < y + 10) and not c.panes.any(func(b: Chase.Pane) -> bool: return b.art == 0 and absf(b.x - i * 320) < 10 and absf(b.y - y) < 10): c.aim = Vector2(i * 320 + 160, maxf(300, c.at.y) if absf(c.at.x - i * 320 - 160) > 120 else y + 200); return false
		c.aim = Vector2(x, maxf(260, y - 70))
		if absf(c.at.x - x) > 90 or y - c.at.y > 190: return false
		c.aim = Vector2(c.at.x, y + 200); return true
	var best := c.at; var cost := 1e9
	for i in range(1, 32): for j in range(6, 18):
		var p := Vector2(i * 50, j * 50)
		if c.panes.any(func(b: Chase.Pane) -> bool: return Rect2(b.x, b.y - 60, b.w, b.h + 60).grow(24).has_point(p)): continue
		var k := p.distance_to(c.at) + (0.0 if c.look == 0 and c.side == 0 or c.shaded(p) and c.shaded(p + Vector2(30, 0)) and c.shaded(p - Vector2(30, 0)) else 3000.0) + absf(p.y - 560) * .3
		if k < cost: cost = k; best = p
	c.aim = best
	for b in c.panes:                    # une fenêtre entre elle et l'abri : elle en fait le tour
		if b.y > c.at.y - 20 and b.y < best.y and c.at.x > b.x - 24 and c.at.x < b.x + b.w + 24 and b.art < Chase.RED:
			var left: bool = b.x > 60 and (c.at.x < b.x + b.w / 2 or b.x + b.w > 1540)
			c.aim = Vector2(b.x - 50 if left else b.x + b.w + 50, c.at.y)
	return false

## Tout ce qui se passe derrière l'écran, d'une image à l'autre : il tend la main, plonge, puis bouge seule et prend le curseur.
static func under(main: Control, w: Desktop) -> void:
	var go := Vector2.ZERO
	match w.phase:
		Desktop.BEHIND: main._on_pointer("move", w.at)
		Desktop.CHASE:
			var dives := play(w.chase); main._on_pointer("move", w.chase.aim)
			if dives: w.lunge()
		Desktop.CUT:
			if w.cut > 1 and w.blade_is != Desktop.TAKEN:
				go = w.at.direction_to(w.blade if w.blade_is == Desktop.PLANTED else Vector2(800 + 300 * sin(w.time), 450))
				if w.blade_is == Desktop.PLANTED and w.at.distance_to(w.blade) < 150: w.lunge()
	keys(go)

## Les touches, comme au clavier.
static func keys(go: Vector2) -> void:
	for k: Array in [[KEY_D, go.x > .3], [KEY_A, go.x < -.3], [KEY_S, go.y > .3], [KEY_W, go.y < -.3]]:
		if Input.is_physical_key_pressed(k[0]) == k[1]: continue
		var e := InputEventKey.new(); e.physical_keycode = k[0]; e.pressed = k[1]; Input.parse_input_event(e)
	Input.flush_buffered_events()
