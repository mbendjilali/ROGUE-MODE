extends Node2D
## Les petits programmes de la forêt, repeints à chaque image, en points de 3 unités, juste sous l'écran. scene.gdshaderinc
## pose cette image sur le sol : elle reçoit donc la lumière et les ombres, et passe sous les fenêtres.

const PT := 3.0
const SIZE := Vector2(1608, 906)
## Un corps par programme : endormis, compteur, file d'attente, zombies, ombre, serrure ; puis ceux qui n'ont pas de maître.
const COATS := [Color("#e8d9b8"), Color("#e8935a"), Color("#b98ae6"), Color("#93a58c"), Color("#8c78a8"), Color("#dcb458"), Color("#e07f9e"), Color("#a9c46a")]
const BLOCKS := [Color("#f2b84b"), Color("#e8647a"), Color("#9bd06a"), Color("#b9bfa6"), Color("#c792f0"), Color("#f4ead2")]
const RAMP := [Color("#6d3f9e"), Color("#93469f"), Color("#b84f93"), Color("#d65f7f"), Color("#e8786a"), Color("#f0955a"), Color("#f2b352"), Color("#ecd05e"), Color("#d9ea84")]
const BODY := [".###.", "#####", "#####", "#####"]

var view: Node2D                         # world_view.gd
var _sheet: ImageTexture
var _t := 0.0

func lay(v: Node2D) -> void:
	view = v
	if _sheet == null: _sheet = ImageTexture.create_from_image(_paint())

func _process(dt: float) -> void:
	if view == null or not view.visible or view.world == null or view.world.swarm == null: return
	_t += dt; queue_redraw()
	(get_viewport() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

## Le coin de l'image sur la carte, calé sur les gros points du sol.
static func corner(cam: Vector2) -> Vector2: return (cam / PT).floor() * PT

## Une ligne par couleur : droite, gauche, vers nous, deux pas chacun ; puis figé, yeux fermés. En dessous, les blocs.
func _paint() -> Image:
	var o := Image.create_empty(7 * 6, (COATS.size() + 1) * 6, false, Image.FORMAT_RGBA8)
	for row in COATS.size():
		for f in 7:
			var c: Color = COATS[row]; var down := 1 if f == 6 else 0
			for y in 4: for x in 5:
				if BODY[y][x] == "#": o.set_pixel(f * 6 + x, row * 6 + y + down, c.lightened(.35) if y == 0 else c.darkened(.25) if y == 3 else c)
			for x: int in [[2, 4], [0, 2], [1, 3], [1, 3]][f / 2]: o.set_pixel(f * 6 + x, row * 6 + (3 if f == 6 else 2 if f / 2 == 2 else 1), c.darkened(.55) if f == 6 else Color("#1a0f1c"))
			if f < 6: for x: int in [[0, 3], [1, 4]][f % 2]: o.set_pixel(f * 6 + x, row * 6 + 4, c.darkened(.5))
	for k in BLOCKS.size():
		for y in 4: for x in 4: o.set_pixel(k * 6 + x, COATS.size() * 6 + y, (BLOCKS[k] as Color).lightened(.4) if y == 0 else (BLOCKS[k] as Color).darkened(.35) if y == 3 or x == 3 else BLOCKS[k])
	return o

func _dot(p: Vector2, w: float, h: float, c: Color) -> void: draw_rect(Rect2(p, Vector2(w, h)), c)
func _block(p: Vector2, k: int) -> void: draw_texture_rect_region(_sheet, Rect2(p, Vector2(4, 4)), Rect2(k * 6, COATS.size() * 6, 4, 4))

func _draw() -> void:
	if view == null or view.world == null or view.world.swarm == null: return
	var w: Swarm = view.world.swarm; var from := corner(view.cam); var seen := Rect2(from, SIZE).grow(40)
	for b in w.litter: if seen.has_point(Vector2(b.x, b.y)): _block(((Vector2(b.x, b.y) - from) / PT).floor(), int(b.z))
	for o in w.sorters: if seen.intersects(o.box.grow(40)): _sorter(o, from, w)
	for l in w.lanes:
		if not l.box.grow(60).intersects(seen): continue
		for p in l.piles: if not l.lazy and seen.has_point(p.at): _pile(p, from, l.dead)
	for l in w.lanes:
		if not l.box.grow(20).intersects(seen): continue
		for i in l.s.size():
			if l.luck[i] < w.scare: continue
			var p := l.spot(i)
			if seen.has_point(p): _thread(l, i, ((p - from) / PT).floor(), p)

## Un porteur : quatre points de haut, deux yeux, un fil de sa couleur qui traîne derrière, et son bloc au-dessus de la tête.
func _thread(l: Swarm.Lane, i: int, at: Vector2, p: Vector2) -> void:
	var row := l.tint if l.tint >= 0 else 6 + i % 2 if i % 5 else 1
	var going := l.on[i] == 1; var d := l.heading(i)
	var asleep := l.lazy and not l.dead and l.nap[i] > 0 or l.back and l.dead
	if not going and l.on[i] != 2 and not asleep: d = p.direction_to(view.world.at)      # arrêté, il la regarde
	var f := 6 if l.on[i] == 2 or asleep else (4 if absf(d.y) > absf(d.x) * 1.3 and d.y > 0 else 0 if d.x >= 0 else 2) + (int(_t * 14 + l.luck[i] * 9) % 2 if going else 0)
	var hop := 1.0 if going and int(_t * 14 + l.luck[i] * 9) % 2 else 0.0
	_dot(at + Vector2(-2, 1), 5, 1, Color(0, 0, 0, .45))
	if going and l.pace > 100:
		var line := PackedVector2Array(); var k := int(l.s[i] / Swarm.STEP); var n := l.way.size()
		for j in 4: line.append((at + (l.way[posmod(k - j * 2 - 2, n)] - l.way[k % n]) / PT).round() + Vector2(.5, -1.5))
		draw_polyline(line, Color(COATS[row], .55), 1)
	draw_texture_rect_region(_sheet, Rect2(at + Vector2(-2, -4 - hop), Vector2(5, 5)), Rect2(f * 6, row * 6, 5, 5))
	if l.load[i] >= 0: _block(at + Vector2(-1.5, (-7 if f == 6 else -8) - hop).floor(), l.load[i])
	if asleep: var z := fmod(_t * .5 + l.luck[i], 1); if z < .7: _dot(at + Vector2(3 + int(z * 3), -6 - int(z * 8)), 2, 1, Color(1, 1, .9, .7 - z)); _dot(at + Vector2(3 + int(z * 3), -4 - int(z * 8)), 2, 1, Color(1, 1, .9, .7 - z))

func _pile(p: Swarm.Pile, from: Vector2, dead: bool) -> void:
	var at := ((p.at - from) / PT).floor()
	if p.flash > 0: _dot(at - Vector2(13, 11), 26, 14, Color(1, .95, .8, p.flash * .8))
	for i in p.n:                        # en pyramide aplatie : six par rang, le rang suivant décalé
		_block(at + Vector2(-13 + (i % 6) * 4 + (i / 6 % 2) * 2, -1 - i / 6 * 3), (p.tint + i / 6) % BLOCKS.size() if not dead else 3)

func _sorter(o: Swarm.Sorter, from: Vector2, w: Swarm) -> void:
	var at := ((o.box.position - from) / PT).floor(); var size := (o.box.size / PT).floor(); var n := o.v.size(); var wide := size.x / n
	_dot(at - Vector2(3, 3), size.x + 6, size.y + 12, Color("#0c1a1d")); _dot(at - Vector2(2, 2), size.x + 4, size.y + 10, Color("#1c3a3c"))
	_dot(at + Vector2(0, size.y), size.x, 1, Color("#d9ad55"))
	for i in n:
		var h := o.v[i] * 3.0; var x := at.x + floorf(i * wide) + 1
		if o.done > 0:                   # rangé : une vague de joie, puis tout tombe
			h += 3 * maxf(0, sin(o.done * 16 - i * .5)) if o.done < 1.1 else 0.0
			if o.done > 1.1: h *= clampf((1.6 - o.done) * 3 + i * .02, 0, 1)
		_dot(Vector2(x, at.y + size.y - h), wide - 2, h, RAMP[o.v[i] - 1]); _dot(Vector2(x, at.y + size.y - h), wide - 2, 1, (RAMP[o.v[i] - 1] as Color).lightened(.4))
		for k in range(1, o.v[i]): _dot(Vector2(x, at.y + size.y - k * 3), wide - 2, 1, (RAMP[o.v[i] - 1] as Color).darkened(.3))
	for h in o.hands:
		if h.luck < w.scare: continue
		var p := ((h.at - from) / PT).floor(); var jump := 3 * absf(sin(_t * 12 + h.luck * 6)) if o.done > 0 else 0.0
		_dot(p + Vector2(-2, 1), 5, 1, Color(0, 0, 0, .45))
		draw_texture_rect_region(_sheet, Rect2(p + Vector2(-2, -4 - roundf(jump)), Vector2(5, 5)), Rect2((6 if o.still > 0 else int(_t * 14 + h.luck * 9) % 2 + (2 if h.luck < .5 else 0)) * 6, (6 + int(h.luck * 9) % 2) * 6, 5, 5))
