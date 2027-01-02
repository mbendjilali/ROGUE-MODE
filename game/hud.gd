extends "res://windows.gd"
## L'interface dans l'écran, sous le verre du moniteur : batterie, menus de la barre du haut, plein écran, carte,
## documents à lire, nom des lieux. Reçoit la souris avant le jeu (takes). Ne décide rien : elle émet chosen, main.gd agit.

signal chosen(what: StringName, value: float)

const BAR := 36.0
const MENU_X := [44.0, 150.0, 222.0]
const ITEMS := [[&"debug"], [&"world", &"desk", &"threads"], [&"full", &"volume", &"reset", &"new", &"quit"]]
const ROW := 32.0
const FULL := Rect2(1558, 5, 32, 26)     # icône plein écran
const REGION := Rect2(50, 66, 1500, 738) # la carte ; une colonne dit ce qu'il reste à faire
const DOC := Rect2(470, 190, 660, 474)   # une trace ouverte
const AMBER := Color("#ffc65a")
const PAGE := Color("#cfdcff")
const PAGES := 992.0                     # les traces, dans la barre du haut : une feuille chacune, qu'on peut rouvrir
const PAPER := Color("#f2e6dc")
const MUTED := Color("#b59fb0")
const CELL_W := 14.0

var open := &""                          # "", "menu", "map", "read"
var page := ""                           # la trace qu'elle lit
var _read_for := 0.0
var _pulse := 0.0
var menu := 0
var full := false
var volume := .7
var board: Texture2D                     # le sol de la grande carte
var bar: Texture2D                       # le bureau, dont on redessine la barre par-dessus la carte qui défile
var night := 0.0
var _sure := false                       # « New game » demande un second clic
var _at := Vector2(-1, -1)               # pointeur
var _cells := 0
var _total := 0
var _blink := false
var _shake := 0.0
var _banner := ""
var _under := ""
var _banner_t := 0.0
var low := false                         # le bandeau va en bas : en haut, il y a l'œil
var _banner_for := 2.6
var _tint := Color.WHITE

func advance(dt: float) -> void:
	_pulse += dt
	if world and (open == &"map" or fight and fight.sealed): queue_redraw()
	var tint := Color(.86, .82, .80).lerp(Color(.62, .66, .80), night)      # la barre pâlit la nuit : ce qu'on y pose aussi
	if tint != _tint: _tint = tint; queue_redraw()
	if _shake > 0: _shake -= dt; queue_redraw()
	if open == &"read": _read_for += dt; if _read_for < 2.4: queue_redraw()
	if _banner_t > 0: _banner_t -= dt; queue_redraw()

func show_battery(cells: int, total: int, blink: bool) -> void:
	if cells == _cells and total == _total and blink == _blink: return
	_cells = cells; _total = total; _blink = blink
	queue_redraw()

func shake() -> void: _shake = .4

func announce(name: String, under: String, seconds := 2.6) -> void:
	_banner = name; _under = under; _banner_for = seconds; _banner_t = seconds if name else 0.0
	queue_redraw()

func show_map(on: bool) -> void:
	open = &"map" if on else &""
	queue_redraw()

func close() -> void: open = &""; _sure = false; queue_redraw()

func show_trace(id: String) -> void: open = &"read"; page = id; _read_for = 0; queue_redraw()

## Un geste déjà commencé ne doit pas refermer la page.
func _done_reading() -> void: if _closable(): close()

## Deux lettres portent l'histoire, et s'ouvrent parfois sous un clic déjà parti.
func _closable() -> bool: return _read_for > (2.2 if page in ["wet", "copy"] else .45)

func idle() -> bool: return _banner_t <= 0 and open == &""

## Ce que la carte cache, lampe comprise.
func over_lamp() -> Vector4:
	var r := REGION if open == &"map" else DOC if open == &"read" else Rect2()
	return Vector4(r.position.x, r.position.y, r.size.x, r.size.y)

# ---------- souris et clavier ----------

## Vrai si l'interface prend ce geste : le jeu ne doit pas le voir.
func takes(kind: String, p: Vector2) -> bool:
	if kind == "out": p = Vector2(-1, -1)
	if p != _at and kind != "up": _at = p; _hover(); queue_redraw()
	if kind == "down": return _press(p)
	return open != &"" or p.y < BAR and p.y >= 0

func over_something() -> bool:
	if FULL.has_point(_at) or _title_at(_at) >= 0 or _page_at(_at) >= 0 and world.found.has(_page_id(_page_at(_at))): return true
	if open == &"menu": return _item_at(_at) >= 0
	return open == &"map" and _close_box().has_point(_at)

func _hover() -> void:
	if open == &"menu" and _title_at(_at) >= 0: menu = _title_at(_at)

func _press(p: Vector2) -> bool:
	var t := _title_at(p)
	if FULL.has_point(p): chosen.emit(&"full", 0); return true
	if t >= 0:
		if open == &"menu": close()
		else: open = &"menu"; menu = t; queue_redraw()
		return true
	if _page_at(p) >= 0:
		if world.found.has(_page_id(_page_at(p))): show_trace(_page_id(_page_at(p)))
		return true
	if open == &"menu":
		var i := _item_at(p)
		var what: StringName = ITEMS[menu][i] if i >= 0 else &""
		if what == &"volume": chosen.emit(what, clampf(roundf((p.x - _panel().position.x - 96) / 12) / 10, 0, 1)); return true
		if what == &"new" and not _sure: _sure = true; queue_redraw(); return true
		close()
		if what: chosen.emit(what, 0)
		return true
	if open == &"read": _done_reading(); return true
	if open == &"map":
		if not REGION.has_point(p) or _close_box().has_point(p): close()
		return true
	return p.y < BAR

## Vrai si la touche a servi à l'interface.
func key(k: int) -> bool:
	if open == &"": return false
	if open == &"read":
		if k in [KEY_LEFT, KEY_RIGHT]: _turn_page(1 if k == KEY_RIGHT else -1)
		else: _done_reading()
		return true
	if k == KEY_ESCAPE or k == KEY_TAB and open == &"map": close(); return true
	return false

## Les feuilles de la barre du haut, dans l'ordre de l'histoire.
func _page_id(i: int) -> String: return Texts.TRACES.keys()[i]

func _page_at(p: Vector2) -> int:
	if world == null or world is Desktop or fight or p.y >= BAR or p.y < 0: return -1
	var i := floori((p.x - PAGES + 2) / 20)
	return i if i >= 0 and i < Texts.TRACES.size() else -1

func _turn_page(way: int) -> void:
	var i := Texts.TRACES.keys().find(page)
	for n in Texts.TRACES.size():
		i = posmod(i + way, Texts.TRACES.size())
		if world.found.has(_page_id(i)): show_trace(_page_id(i)); return

func _title_at(p: Vector2) -> int:
	if p.y >= BAR or p.y < 0: return -1
	for i in 3: if p.x > MENU_X[i] - 10 and p.x < MENU_X[i] + _wide(Texts.MENU[i], 22) + 10: return i
	return -1

func _panel() -> Rect2: return Rect2(MENU_X[menu] - 12, BAR, 300, ITEMS[menu].size() * ROW + 12)

func _item_at(p: Vector2) -> int:
	var r := _panel()
	return clampi(int((p.y - r.position.y - 6) / ROW), 0, ITEMS[menu].size() - 1) if r.has_point(p) else -1

func _close_box() -> Rect2: return Rect2(REGION.position, Vector2(34, 30))

static func _wide(t: String, size: int, font: Font = TITLE) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

# ---------- dessin ----------

func _draw() -> void:
	_k = 1.0; _o = Vector2.ZERO
	if _banner_t > 0 and open == &"": _draw_banner()
	if fight and world and fight.sealed and open == &"": _draw_boss()
	_draw_bar()
	if open == &"menu": _draw_menu()
	if open == &"read": _draw_trace()
	if open == &"map" and world: _draw_region()
	if _page_at(_at) >= 0 and open != &"menu": _tip(_page_at(_at))

func _draw_bar() -> void:
	if world and world is not Desktop: draw_texture_rect_region(bar, Rect2(0, 0, 1600, BAR), Rect2(0, 0, bar.get_width(), bar.get_height() * BAR / 900), Color(.42, .46, .62))
	var hot := _title_at(_at)
	if open == &"menu": hot = menu
	if hot >= 0:
		_rect(MENU_X[hot] - 10, 3, _wide(Texts.MENU[hot], 22) + 20, 30, ORANGE * _tint)
		_text(Texts.MENU[hot], MENU_X[hot], 19, 22, Color("#2a0d14"), TITLE)
	var c := (ORANGE if FULL.has_point(_at) else Color("#e8dfd3")) * _tint
	corners(self, c, full)
	_draw_battery()

## L'icône du plein écran : quatre coins, vers le dehors ou vers le dedans.
static func corners(on: CanvasItem, c: Color, inward: bool) -> void:
	var r := FULL.grow_individual(-6, -4, -6, -4)
	for i in 4:
		var d := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		var p := r.get_center() - d * r.size / 2
		if inward: p += d * Vector2(6, 5); d = -d
		on.draw_line(p, p + Vector2(d.x * 6, 0), c, 2); on.draw_line(p + Vector2(0, -d.y), p + Vector2(0, d.y * 5), c, 2)

## La batterie d'un puzzle, ou la vie de MODE 4 en combat. La prochaine barre dépensée clignote.
func _draw_battery() -> void:
	if world and world is not Desktop and not fight:      # les traces, puis les moitiés d'adresse
		for i in Texts.TRACES.size():
			var id := _page_id(i)
			var has := world.found.has(id)
			var hot := has and (_page_at(_at) == i or open == &"read" and page == id)
			_page_icon(PAGES + i * 20, 6 if hot else 8, (ORANGE if hot else PAGE) * _tint if has else Color("#4a4740"))
		for i in world.total():
			var on := i < world.pieces.size()
			_rect(1122 + i * 40, 8, 34, 20, AMBER * _tint if on else Color("#1c1a17"))
			for n in 3: _rect(1127 + i * 40 + n * 9, 14, 6, 8, Color("#5a3410") if on else Color("#4a4740"))
	if _total <= 0: return
	var w := _total * CELL_W + 8
	var x := 1356 - w + (roundf(sin(_shake * 60) * 5) if _shake > 0 else 0.0)
	var paper := PAPER * _tint
	_rect(x + 2, 4, w - 4, 2, paper); _rect(x + 2, 30, w - 4, 2, paper); _rect(x, 6, 2, 24, paper); _rect(x + w - 2, 6, 2, 24, paper)
	_rect(x + w, 12, 4, 12, paper)
	_rect(x + 2, 6, w - 4, 24, Color("#1c1a17"))
	var left := float(_cells) / _total
	var full_tint := Color("#93c94f") if left > .6 else Color("#efa531") if left > .34 else Color("#e2482f")
	for i in _total:
		var c := full_tint if i < _cells else Color("#4a2a3c")
		if _blink and i == _cells - 1: c = PAPER
		_rect(x + 5 + i * CELL_W, 8, CELL_W - 2, 20, c)
		if i < _cells: _rect(x + 5 + i * CELL_W, 8, CELL_W - 2, 3, Color(1, 1, 1, .28))

func _draw_menu() -> void:
	var r := _panel()
	_rect(r.position.x + 4, r.position.y + 5, r.size.x, r.size.y, Color(0, 0, 0, .35))
	_rect(r.position.x, r.position.y, r.size.x, r.size.y, Color("#3a3732"))
	_rect(r.position.x + 2, r.position.y, r.size.x - 4, r.size.y - 2, Color("#c9bfb4"))
	var hot := _item_at(_at)
	for i in ITEMS[menu].size():
		var what: StringName = ITEMS[menu][i]
		var y: float = r.position.y + 6 + i * ROW
		if i == hot: _rect(r.position.x + 5, y, r.size.x - 10, ROW, ORANGE)
		var name: String = Texts.WINDOWED if what == &"full" and full else Texts.SURE if what == &"new" and _sure else Texts.ITEMS[what][0]
		_text(name, r.position.x + 16, y + 17, 23, INK, TITLE)
		_text(Texts.ITEMS[what][1], r.end.x - 16, y + 17, 20, Color("#5c4852"), MONO, 0, 2)
		if what == &"volume":
			for n in 10: _rect(r.position.x + 100 + n * 12, y + 20 - n, 8, 6 + n, INK if n < roundi(volume * 10) else Color("#a3978b"))

func _draw_banner() -> void:
	var a := clampf((_banner_for - _banner_t) * 4, 0, 1) * clampf(_banner_t * 2.5, 0, 1)
	var w := maxf(_wide(_banner, 64), _wide(_under, 24, MONO)) + 110
	var y := 742.0 if low else 118.0
	_rect(800 - w / 2, y, w, 78 if _under == "" else 104, Color(.05, .03, .07, .74 * a))
	_rect(800 - w / 2, y, w, 3, Color(ORANGE, a))
	_text(_banner, 800, y + 42, 64, Color(PAPER, a), TITLE, 0, 1)
	_text(_under, 800, y + 86, 24, Color(.95, .72, .45, a), MONO, 0, 1)

func _page_icon(x: float, y: float, c: Color) -> void:
	_rect(x, y, 15, 20, c)
	for n in 3: _rect(x + 3, y + 5 + n * 5, 9, 2, Color("#1c1a17"))

## Sous la barre : quelle trace c'est.
func _tip(i: int) -> void:
	var t: String = Texts.TRACES[_page_id(i)][1] if world.found.has(_page_id(i)) else Texts.NOT_YET
	var w := _wide(t, 22, MONO) + 20
	_rect(PAGES + i * 20 - 4, BAR + 6, w, 28, Color(.05, .03, .07, .92)); _rect(PAGES + i * 20 - 4, BAR + 6, w, 2, ORANGE)
	_text(t, PAGES + i * 20 + 6, BAR + 21, 22, PAPER, MONO)

## MODE 4 en petit : la boule, et ses flammes quand elle est éveillée.
func _her(p: Vector2, k: float, wild := 1.0) -> void:
	p = p.round()
	var dark := Color("#0b0e3c"); var blue := Color("#0f66fa"); var light := Color("#28b9ff")
	if wild > .5: for r: Array in [[-12, -20, 6, 9], [-6, -26, 6, 14], [3, -22, 6, 10], [6, -16, 6, 6]]: _rect(p.x + r[0] * k, p.y + r[1] * k, r[2] * k, r[3] * k, light)
	for q: Array in [[16.0, light], [13.0, blue], [10.0, dark if wild > .5 else blue]]: draw_circle(p, q[0] * k, q[1])
	for s: float in [-4.6, 4.6]: _rect(p.x + (s - 1.6) * k, p.y - 6 * k, 3.2 * k, 8 * k, Color.WHITE)

## Une trace ou une lettre : le document, en grand, et ce qu'elle en pense. Tout s'arrête pendant qu'on lit.
func _draw_trace() -> void:
	var f := Texts.page(page)
	var letter := world is Desktop
	var k := ease(clampf(_read_for / .16, 0, 1), .4)
	_rect(0, BAR, 1600, 864, Color(.04, .02, .06, .55 * k))
	_o = DOC.position + Vector2(0, 26 * (1 - k))
	var w := DOC.size.x
	var h := DOC.size.y
	_rect(9, 11, w, h, Color(0, 0, 0, .4))
	_frame(w, h, f[1], false)
	_page(w, h - 104, f, 27, 34 if f[2].size() < 9 else 31)
	_rect(0, h - 104, w, 64, Color("#141b33"))
	_text(f[3], 72, h - 72, 27, Color("#bfe6ff"), MONO, w - 90)
	_rect(0, h - 40, w, 40, Color("#3a3732"))
	_text((Texts.HER_NOTE if page == "copy" else Texts.FILE_IT) if letter else Texts.trace_help(Texts.TRACES.keys().find(page) + 1, world.trace_count()), 18, h - 20, 22, PAGE, MONO)
	if world.found.size() > 1: _text(Texts.OTHERS, w / 2, h - 20, 20, Color("#cfc6b8"), MONO, 0, 1)
	if _closable(): _text(Texts.CLOSE_PAGE, w - 18, h - 20, 20, Color("#a89f92"), MONO, 0, 2)
	var o := _o
	_o = Vector2.ZERO
	_her(o + Vector2(38, h - 67), 1.15, (world as Desktop).wild if letter else 1.0)

## Le mini-boss : son nom, et ses trois cadenas. En bas : en haut, c'est la loge de ROGUE.
func _draw_boss() -> void:
	var b := fight.boss()
	if fight.trap > 0 or b == null and not fight.won: return
	var n := Fight.BOSS_LOCKS
	var hp := float(b.hp) if b else 0.0
	var part := float(Fight.BOSS_HP) / n
	_rect(480, 838, 640, 50, Color(.05, .03, .07, .74))
	_text(Texts.BOSS, 800, 851, 26, PAPER, TITLE, 0, 1)
	for i in n:                          # le dernier cadenas à gauche : la barre se vide vers lui
		var k := clampf((hp - i * part) / part, 0, 1)
		var x := 500 + i * 204.0
		_rect(x, 866, 192, 14, Color("#1a0f16")); _rect(x + 2, 868, 188 * k, 10, Color("#ec6a33") if b and b.flash <= 0 else PAPER)
		padlock(self, Vector2(x + 96, 874), 1.7, Color("#e8b04a") if k > 0 else Color("#5d4a44"))

# ---------- carte de la forêt ----------

func _badge(p: Vector2, n: int, c: Color, done := false) -> void:
	draw_circle(p, 17, Color("#140a10")); draw_circle(p, 14, c)
	if done: draw_line(p + Vector2(-6, 0), p + Vector2(-2, 5), Color("#140a10"), 4); draw_line(p + Vector2(-2, 5), p + Vector2(7, -6), Color("#140a10"), 4)
	else: _text(str(n), p.x, p.y + 1, 26, Color("#140a10"), TITLE, 0, 1)

## Un but, sur la carte : un anneau qui bat, un numéro, un nom. Par-dessus le brouillard : on doit savoir où aller.
func _goal(p: Vector2, n: int, name: String, c: Color, done: bool, side := 0.0) -> void:
	if not done:
		var k := fmod(_pulse * .7, 1)
		draw_circle(p, 34, Color(c, .16)); draw_arc(p, lerpf(18, 46, k), 0, TAU, 32, Color(c, .9 * (1 - k)), 4)
	_badge(p, n, c, done)
	var w := _wide(name, 24) + 16
	var x := minf(p.x - w / 2 + side, REGION.position.x + 1218 - w)
	_rect(x, p.y - 49, w, 26, Color(.05, .03, .07, .88)); _rect(x, p.y - 25, w, 3, c)
	_text(name, x + w / 2, p.y - 36, 24, PAPER if not done else MUTED, TITLE, 0, 1)

## Le terrain, sur la carte : le haut plus clair, le bas plus bleu, la falaise, le trou noir, les escaliers rayés, les ponts.
func _relief(r: Rect2, k: float) -> void:
	var t := Transform2D(0, Vector2(k, k), 0, r.position)
	var frame := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for a: Array in world.tiers: for q in Geometry2D.intersect_polygons(t * (a[0] as PackedVector2Array), frame): draw_colored_polygon(q, Color(.75, .95, .7, .16) if a[1] > 0 else Color(.05, .12, .5, .34))
	for e in world.edges: for q in Geometry2D.intersect_polyline_with_polygon(t * e, frame): draw_polyline(q, Color("#6f9bff"), 4)
	for h in world.holes: for q in Geometry2D.intersect_polygons(t * h, frame):
		draw_colored_polygon(q, Color("#020306")); q.append(q[0]); draw_polyline(q, Color("#8a6248"), 3)
	for a: Array in world.ramps:
		var b: Rect2 = t * (a[0] as Rect2); draw_rect(b.grow(3), Color("#140a10"))
		for i in 4: draw_rect(Rect2(b.position + Vector2(0, i * b.size.y / 4), Vector2(b.size.x, b.size.y / 4 - 2)), Color("#dfe6ff"))
	for a: Array in world.bridges:
		draw_rect(t * (a[0] as Rect2), Color("#a08cc8"))

func _draw_region() -> void:
	_rect(0, BAR, 1600, 864, Color(.04, .02, .06, .55))
	_o = REGION.position
	_rect(8, 10, REGION.size.x, REGION.size.y, Color(0, 0, 0, .35))
	_frame(REGION.size.x, REGION.size.y, Texts.THREADS, false)
	_rect(0, 28, REGION.size.x, REGION.size.y - 28, Color("#0b1016"))
	_text(Texts.MAP_CLOSE, REGION.size.x - 16, 15, 20, Color("#a89f92"), MONO, 0, 2)
	_o = Vector2.ZERO
	var k := minf(1200 / world.size.x, 675 / world.size.y); var r := Rect2(REGION.position + Vector2(618, 382) - world.size * k / 2, world.size * k)
	draw_texture_rect(board, r, false, Color(.46, .52, .62))      # assombri : les buts doivent sauter aux yeux
	_relief(r, k)
	for l in world.lamps: draw_circle(r.position + l.at * k, l.r * k, Color(1, .72, .36, .14)); draw_circle(r.position + l.at * k, 4, Color("#c99a5c"))
	var plot := World.PLOT * k
	for j in world.plots.y:              # brouillard : ce qu'elle n'a pas vu
		for i in world.plots.x:
			if not world.visited[j * world.plots.x + i]: draw_rect(Rect2(r.position + Vector2(i, j) * plot, Vector2(plot, plot)).intersection(r), Color(.035, .05, .07, .90))
	var seen := func(p: Vector2) -> bool: var c := Vector2i(p / World.PLOT); return world.visited[c.y * world.plots.x + c.x] == 1
	for l in world.spans:                # la cime : ses câbles, ses feuillages, ses cordes
		for i in l.size() - 1:
			var n := ceili(l[i].distance_to(l[i + 1]) / 100)
			for j in n: if seen.call(l[i].lerp(l[i + 1], (j + .5) / n)): draw_line(r.position + l[i].lerp(l[i + 1], j / float(n)) * k, r.position + l[i].lerp(l[i + 1], (j + .6) / n) * k, Color("#ffe2a8", .8), 3)
	for l in world.ledges:               # la corniche, dans le trou
		for i in l.size() - 1:
			var n := ceili(l[i].distance_to(l[i + 1]) / 100)
			for j in n: if seen.call(l[i].lerp(l[i + 1], (j + .5) / n)): draw_line(r.position + l[i].lerp(l[i + 1], j / float(n)) * k, r.position + l[i].lerp(l[i + 1], (j + .6) / n) * k, Color("#6fa8d8", .9), 3)
	for q in world.decks: if seen.call(Vector2(q.x, q.y)) or q.w and seen.call(Vector2(q.x, q.y - q.z)): draw_arc(r.position + Vector2(q.x, q.y) * k, q.z * k, 0, TAU, 32, Color("#ffe2a8", .8), 2)
	for q in world.ropes: if seen.call(q.at): _rect(r.position.x + q.at.x * k - 4, r.position.y + q.at.y * k - 4, 8, 8, Color("#8a7a58") if q.up else Color("#ffe2a8"))
	for i in world.saves.size(): if seen.call(world.saves[i]): _save_icon(r.position + world.saves[i] * k, i == world.save)
	for i in world.saves.size(): if seen.call(world.saves[i]) and i < Texts.PLACES.size(): _text(Texts.PLACES[i], r.position.x + world.saves[i].x * k, r.position.y + world.saves[i].y * k - 20, 20, PAPER, TITLE, 0, 1)
	if world.init != Vector2.INF:        # le repère de la forêt : par-dessus le brouillard
		var p := r.position + world.init * k; var g := Color("#7dffb0")
		for j in 4: draw_colored_polygon([p + Vector2(-26 + j * 5, 8 - j * 13), p + Vector2(0, -16 - j * 13), p + Vector2(26 - j * 5, 8 - j * 13)], g.darkened(.5 - j * .13))
		_rect(p.x - 4, p.y + 8, 8, 12, Color("#7a5636")); _text(Texts.INIT, p.x, p.y + 34, 26, g, TITLE, 0, 1)
	for p in world.links: if seen.call(p): _folder_icon(r.position + p * k)
	for t in world.traces: if seen.call(t.at): _page_icon(r.position.x + t.at.x * k - 7, r.position.y + t.at.y * k - 10, PAGE)
	for q in world.programs: if not q.dead and seen.call(q.at): _text(q.name, r.position.x + q.at.x * k, r.position.y + q.at.y * k, 18, Color("#a9bdb0"), TITLE, 0, 1)
	# les buts : d'abord le contour de chaque puzzle et son entrée, puis les numéros
	var n := 0
	var x := REGION.position.x + 1240
	var y := REGION.position.y + 58
	_text(Texts.TO_DO, x, y, 32, PAPER, TITLE); y += 44
	for i in world.zones.size():
		var z := world.zones[i]
		if z.piece == "": continue
		n += 1
		var done := world.pieces.has(z.piece)
		var c := Color("#6f7fa6") if done else AMBER
		var box := Rect2(r.position + z.box.position * k, z.box.size * k).intersection(r).grow(-3)
		draw_rect(box, Color(c, .30 if done else .85), false, 3)
		var m := world.mouths[i - 1]
		var a := r.position + Vector2(m[0], m[1]) * k
		var b := r.position + Vector2(m[2], m[3]) * k
		if not done:
			draw_line(a, b, Color("#140a10"), 11); draw_line(a, b, Color("#fff3c4"), 6)
			var out := (a + b) / 2 + ((a + b) / 2 - box.get_center()).normalized() * 24
			var way := Vector2.LEFT if absf(a.x - b.x) < 1 else Vector2.UP      # par où l'on entre
			if box.get_center().x > a.x and absf(a.x - b.x) < 1: way = Vector2.RIGHT
			var tip := (a + b) / 2 - way * 9
			draw_colored_polygon([tip, tip - way * 17 + way.orthogonal() * 11, tip - way * 17 - way.orthogonal() * 11], Color("#fff3c4"))
			_text(Texts.WAY_IN, out.x - way.x * 16, out.y - way.y * 16, 20, Color("#fff3c4"), TITLE, 0, 1)
		_goal(r.position + z.goal * k, n, Texts.GOALS[z.name], c, done)
		y = _task(x, y, n, Texts.GOALS[z.name], [Texts.GOAL_DONE] if done else Texts.GOAL_PIECE, c, done)
	var ready := world.pieces.size() >= world.total()
	var c := AMBER if ready else Color("#a8842f")
	var out := r.position + world.exit.get_center() * k
	_goal(out + Vector2(-14, 0), n + 1, Texts.GOALS.gate, c, false, -10)
	y = _task(x, y, n + 1, Texts.GOALS.gate, Texts.GOAL_READY if ready else Texts.GOAL_GATE, c, false)
	_her(r.position + (fight.at if fight else world.at) * k, 1.0)
	# ce qu'elle a, puis les signes
	_rect(x, y, 236, 2, Color("#2c3640")); y += 24
	_text(Texts.traces(world.found.size(), world.trace_count()), x, y, 22, PAGE, MONO); y += 26
	_text(Texts.PROCESS % int(world.process() / 10), x, y, 22, Color("#8fe0ff"), MONO); y += 24
	_rect(x, y, 236, 2, Color("#2c3640")); y += 34
	for what: String in Texts.LEGEND:
		var p := Vector2(x + 16, y)
		match what:
			"me": _her(p + Vector2(0, 5), .7)
			"save": _save_icon(p, true)
			"trace": _page_icon(p.x - 7, p.y - 10, PAGE)
			"folder": _folder_icon(p)
			"rope": _rect(p.x - 4, p.y - 4, 8, 8, Color("#ffe2a8"))
		_text(Texts.LEGEND[what], x + 42, y + 1, 21, Color("#a9b4c4"), MONO); y += 32

func _save_icon(p: Vector2, on: bool) -> void: draw_circle(p, 7, Color("#140a10")); draw_circle(p, 5.5, Color("#8fb4ff") if on else Color("#5a6f94"))
func _folder_icon(p: Vector2) -> void: _rect(p.x - 8, p.y - 9, 8, 4, ORANGE); _rect(p.x - 8, p.y - 6, 16, 12, ORANGE)

## Une ligne de la colonne. Rend la hauteur suivante.
func _task(x: float, y: float, n: int, name: String, lines: Array, c: Color, done: bool) -> float:
	_badge(Vector2(x + 16, y), n, c, done)
	_text(name, x + 42, y, 28, MUTED if done else PAPER, TITLE)
	for i in lines.size(): _text(lines[i], x + 42, y + 24 + i * 20, 20, Color("#a9b4c4"), MONO, 200)
	return y + 48 + lines.size() * 20
