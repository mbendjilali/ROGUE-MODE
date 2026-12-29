extends "res://windows.gd"
## L'interface dans l'écran, sous le verre du moniteur : batterie, menus de la barre du haut, plein écran, carte « World »,
## nom des lieux. Reçoit la souris avant le jeu (takes). Ne décide rien : elle émet chosen, main.gd agit.

signal chosen(what: StringName, value: float)

const BAR := 36.0
const MENU_X := [44.0, 150.0, 222.0]
const ITEMS := [[&"debug"], [&"world", &"threads", &"old"], [&"full", &"volume", &"reset", &"quit"]]
const ROW := 32.0
const FULL := Rect2(1558, 5, 32, 26)     # icône plein écran
const MAP := Rect2(160, 84, 1280, 734)
const DOC := Rect2(500, 230, 600, 372)   # une trace ouverte
const PAPER := Color("#f2e6dc")
const DUSK := Color("#2b1b30")            # fond de la carte : une page blanche éblouirait
const MUTED := Color("#b59fb0")
const CELL_W := 14.0

var open := &""                          # "", "menu", "map", "read"
var page := ""                           # la trace qu'elle lit
var _read_for := 0.0
var menu := 0
var full := false
var volume := .7
var board: Texture2D                     # le sol de la grande carte
var bar: Texture2D                       # le bureau, dont on redessine la barre par-dessus la carte qui défile
var night := 0.0
var picked := 0                          # lieu choisi sur la carte
var _at := Vector2(-1, -1)               # pointeur
var _cells := 0
var _total := 0
var _blink := false
var _shake := 0.0
var _banner := ""
var _under := ""
var _banner_t := 0.0
var _banner_for := 2.6
var _tint := Color.WHITE

func advance(dt: float) -> void:
	var tint := Color(.86, .82, .80).lerp(Color(.62, .66, .80), night)      # la barre pâlit la nuit : ce qu'on y pose aussi
	if tint != _tint: _tint = tint; queue_redraw()
	if _shake > 0: _shake -= dt; queue_redraw()
	if open == &"read": _read_for += dt; if _read_for < 1: queue_redraw()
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
	picked = game.level
	queue_redraw()

func close() -> void: open = &""; queue_redraw()

func show_trace(id: String) -> void: open = &"read"; page = id; _read_for = 0; queue_redraw()

## Un geste déjà commencé ne doit pas refermer la page.
func _done_reading() -> void: if _read_for > .45: close()

func idle() -> bool: return _banner_t <= 0 and open == &""

## Ce que la carte cache, lampe comprise.
func over_lamp() -> Vector4:
	var r := MAP if open == &"map" else DOC if open == &"read" else Rect2()
	return Vector4(r.position.x, r.position.y, r.size.x, r.size.y)

# ---------- souris et clavier ----------

## Vrai si l'interface prend ce geste : le jeu ne doit pas le voir.
func takes(kind: String, p: Vector2) -> bool:
	if kind == "out": p = Vector2(-1, -1)
	if p != _at and kind != "up": _at = p; _hover(); queue_redraw()
	if kind == "down": return _press(p)
	return open != &"" or p.y < BAR and p.y >= 0

func over_something() -> bool:
	if FULL.has_point(_at) or _title_at(_at) >= 0: return true
	if open == &"menu": return _item_at(_at) >= 0
	if world: return open == &"map" and _close_box().has_point(_at)
	return open == &"map" and (_tile_at(_at) >= 0 or _close_box().has_point(_at) or _go_box().has_point(_at))

func _hover() -> void:
	if open == &"menu" and _title_at(_at) >= 0: menu = _title_at(_at)
	if open == &"map" and not world and _tile_at(_at) >= 0: picked = _tile_at(_at)

func _press(p: Vector2) -> bool:
	var t := _title_at(p)
	if FULL.has_point(p): chosen.emit(&"full", 0); return true
	if t >= 0:
		if open == &"menu": close()
		else: open = &"menu"; menu = t; queue_redraw()
		return true
	if open == &"menu":
		var i := _item_at(p)
		var what: StringName = ITEMS[menu][i] if i >= 0 else &""
		if what == &"volume": chosen.emit(what, clampf(roundf((p.x - _panel().position.x - 96) / 12) / 10, 0, 1)); return true
		close()
		if what: chosen.emit(what, 0)
		return true
	if open == &"read": _done_reading(); return true
	if open == &"map" and world:
		if not MAP.has_point(p) or _close_box().has_point(p): close()
		return true
	if open == &"map":
		if _tile_at(p) >= 0: _go(_tile_at(p))
		elif _go_box().has_point(p): _go(picked)
		elif not MAP.has_point(p) or _close_box().has_point(p): close()
		return true
	return p.y < BAR

func _go(i: int) -> void: close(); chosen.emit(&"go", i)

## Vrai si la touche a servi à l'interface.
func key(k: int) -> bool:
	if open == &"": return false
	if open == &"read": _done_reading(); return true
	if k == KEY_ESCAPE: close(); return true
	if open != &"map": return false
	if world: if k == KEY_TAB: close(); return true
	match k:
		KEY_TAB: close()
		KEY_LEFT: _pick(Vector2.LEFT)
		KEY_RIGHT: _pick(Vector2.RIGHT)
		KEY_UP: _pick(Vector2.UP)
		KEY_DOWN: _pick(Vector2.DOWN)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _go(picked)
		_: return false
	return true

## Le lieu connu le plus proche dans cette direction.
func _pick(d: Vector2) -> void:
	var from := _tile(picked).get_center()
	var best := picked
	var bd := INF
	for i in game.levels.size():
		var v := _tile(i).get_center() - from
		if i == picked or not game.known(i) or v.dot(d) <= 1: continue
		var far := v.dot(d) + 2.5 * absf(v.dot(d.orthogonal()))
		if far < bd: bd = far; best = i
	picked = best
	chosen.emit(&"read", best); queue_redraw()

func _title_at(p: Vector2) -> int:
	if p.y >= BAR or p.y < 0: return -1
	for i in 3: if p.x > MENU_X[i] - 10 and p.x < MENU_X[i] + _wide(Texts.MENU[i], 22) + 10: return i
	return -1

func _panel() -> Rect2: return Rect2(MENU_X[menu] - 12, BAR, 300, ITEMS[menu].size() * ROW + 12)

func _item_at(p: Vector2) -> int:
	var r := _panel()
	return clampi(int((p.y - r.position.y - 6) / ROW), 0, ITEMS[menu].size() - 1) if r.has_point(p) else -1

func _close_box() -> Rect2: return Rect2(MAP.position, Vector2(34, 30))
func _go_box() -> Rect2: return Rect2(MAP.position + Vector2(926, 544), Vector2(156, 32))

static func _wide(t: String, size: int, font: Font = TITLE) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

# ---------- dessin ----------

func _draw() -> void:
	if game == null or game.s == null: return
	_k = 1.0; _o = Vector2.ZERO
	for r in game.s.locked if not world and (not fight or fight.prize) else []: padlock(self, r.get_center().clamp(Vector2(30, 80), Vector2(1570, 860)), 4, Color("#e8b04a"))
	if _banner_t > 0 and open == &"": _draw_banner()
	_draw_bar()
	if open == &"menu": _draw_menu()
	if open == &"read": _draw_trace()
	if open == &"map" and world: _draw_region()
	elif open == &"map": _draw_map()

func _draw_bar() -> void:
	if world and bar: draw_texture_rect_region(bar, Rect2(0, 0, 1600, BAR), Rect2(0, 0, bar.get_width(), bar.get_height() * BAR / 900), Color(.42, .46, .62))
	var hot := _title_at(_at)
	if open == &"menu": hot = menu
	if hot >= 0:
		_rect(MENU_X[hot] - 10, 3, _wide(Texts.MENU[hot], 22) + 20, 30, ORANGE * _tint)
		_text(Texts.MENU[hot], MENU_X[hot], 19, 22, Color("#2a0d14"), TITLE)
	var c := (ORANGE if FULL.has_point(_at) else Color("#e8dfd3")) * _tint
	var r := FULL.grow_individual(-6, -4, -6, -4)
	for i in 4:                          # quatre coins, vers le dehors ou vers le dedans
		var d := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		var p := r.get_center() - d * r.size / 2
		if full: p += d * Vector2(6, 5); d = -d
		draw_line(p, p + Vector2(d.x * 6, 0), c, 2); draw_line(p + Vector2(0, -d.y), p + Vector2(0, d.y * 5), c, 2)
	_draw_battery()

## La batterie du jeu, ou l'encre de MIA en combat. La prochaine barre dépensée clignote.
func _draw_battery() -> void:
	if world and not fight:              # les traces, puis les moitiés d'adresse
		_rect(1016, 7, 16, 21, Color("#cfdcff") * _tint if world.found else Color("#4a4740"))
		for n in 3: _rect(1019, 12 + n * 5, 10, 2, Color("#1c1a17"))
		_text("%d/%d" % [world.found.size(), world.trace_count()], 1040, 19, 22, (PAPER if world.found else Color("#8d877c")) * _tint, TITLE)
		for i in world.total():
			var on := i < world.pieces.size()
			_rect(1118 + i * 40, 8, 34, 20, Color("#ffc65a") * _tint if on else Color("#1c1a17"))
			for n in 3: _rect(1123 + i * 40 + n * 9, 14, 6, 8, Color("#5a3410") if on else Color("#4a4740"))
	elif not world and game.items.has("root"): root_key(self, Vector2(1160, 18), 2, Color("#ffc65a") * _tint)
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
		var name: String = Texts.WINDOWED if what == &"full" and full else Texts.ITEMS[what][0]
		_text(name, r.position.x + 16, y + 17, 23, INK, TITLE)
		_text(Texts.ITEMS[what][1], r.end.x - 16, y + 17, 20, Color("#5c4852"), MONO, 0, 2)
		if what == &"volume":
			for n in 10: _rect(r.position.x + 100 + n * 12, y + 20 - n, 8, 6 + n, INK if n < roundi(volume * 10) else Color("#a3978b"))

func _draw_banner() -> void:
	var a := clampf((_banner_for - _banner_t) * 4, 0, 1) * clampf(_banner_t * 2.5, 0, 1)
	var w := maxf(_wide(_banner, 64), _wide(_under, 24, MONO)) + 110
	var y := 118.0
	_rect(800 - w / 2, y, w, 78 if _under == "" else 104, Color(.05, .03, .07, .74 * a))
	_rect(800 - w / 2, y, w, 3, Color(ORANGE, a))
	_text(_banner, 800, y + 42, 64, Color(PAPER, a), TITLE, 0, 1)
	_text(_under, 800, y + 86, 24, Color(.95, .72, .45, a), MONO, 0, 1)

## Une trace : le document, en grand. Tout s'arrête pendant qu'on lit.
func _draw_trace() -> void:
	var f: Array = Texts.TRACES[page]
	var k := ease(clampf(_read_for / .16, 0, 1), .4)
	_rect(0, BAR, 1600, 864, Color(.04, .02, .06, .55 * k))
	_o = DOC.position + Vector2(0, 26 * (1 - k))
	_rect(9, 11, DOC.size.x, DOC.size.y, Color(0, 0, 0, .4))
	_frame(DOC.size.x, DOC.size.y, f[1], false)
	_page(DOC.size.x, DOC.size.y - 40, f, 27, 34)
	_rect(0, DOC.size.y - 40, DOC.size.x, 40, Color("#3a3732"))
	_text(Texts.trace_help(world.found.size(), world.trace_count()), 18, DOC.size.y - 20, 22, Color("#cfdcff"), MONO)
	_text("click", DOC.size.x - 18, DOC.size.y - 20, 20, Color("#a89f92"), MONO, 0, 2)
	_o = Vector2.ZERO

# ---------- carte de la forêt ----------

func _draw_region() -> void:
	_rect(0, BAR, 1600, 864, Color(.04, .02, .06, .45))
	_o = MAP.position
	_rect(8, 10, MAP.size.x, MAP.size.y, Color(0, 0, 0, .35))
	_frame(MAP.size.x, MAP.size.y, Texts.THREADS, false)
	_rect(0, 28, MAP.size.x, MAP.size.y - 28, Color("#0b1016"))
	_text(Texts.MAP_CLOSE, MAP.size.x - 16, 15, 20, Color("#a89f92"), MONO, 0, 2)
	_o = Vector2.ZERO
	var r := Rect2(MAP.position + Vector2(40, 42), Vector2(1200, 675))
	var k := r.size.x / world.size.x
	draw_texture_rect(board, r, false, Color(.92, .98, 1.0))
	for l in world.lamps: draw_circle(r.position + l.at * k, l.r * k, Color(1, .72, .36, .20)); draw_circle(r.position + l.at * k, 5, Color("#ffd28a"))
	for j in 9:                          # brouillard : ce qu'elle n'a pas vu
		for i in 16:
			if not world.visited[j * 16 + i]: draw_rect(Rect2(r.position + Vector2(i, j) * 75, Vector2(75, 75)), Color(.035, .05, .07, .90))
	for i in world.saves.size(): if world.visited[int(world.saves[i].y / 300) * 16 + int(world.saves[i].x / 300)]: draw_circle(r.position + world.saves[i] * k, 6, Color("#8fb4ff") if i == world.save else Color("#5a6f94"))
	var seen := func(p: Vector2) -> bool: return world.visited[int(p.y / 300) * 16 + int(p.x / 300)] == 1
	for p in world.links: if seen.call(p): _rect(r.position.x + p.x * k - 7, r.position.y + p.y * k - 5, 14, 10, ORANGE); _rect(r.position.x + p.x * k - 7, r.position.y + p.y * k - 8, 7, 4, ORANGE)
	for t in world.traces: if seen.call(t.at): _rect(r.position.x + t.at.x * k - 5, r.position.y + t.at.y * k - 7, 10, 13, Color("#cfdcff"))
	for q in world.programs: if not q.dead and seen.call(q.at): _text(q.name, r.position.x + q.at.x * k, r.position.y + q.at.y * k, 18, Color("#e8f4ea"), TITLE, 0, 1)
	_text(Texts.traces(world.found.size(), world.trace_count()), MAP.end.x - 170, MAP.position.y + 15, 20, Color("#cfdcff"), MONO, 0, 2)
	for z in world.zones:
		if z.piece == "" or world.pieces.has(z.piece): continue
		var p := r.position + z.goal * k
		_rect(p.x - 13, p.y - 8, 26, 16, Color("#ffc65a")); for n in 3: _rect(p.x - 9 + n * 7, p.y - 3, 4, 6, Color("#5a3410"))
	var out := r.position + world.exit.get_center() * k
	if world.pieces.size() < world.total(): padlock(self, out, 2.4, Color("#e8b04a"))
	else: _rect(out.x - 6, out.y - 22, 12, 44, Color("#c9a6e8"))
	var me := r.position + (fight.at if fight else world.at) * k      # deux yeux dans l'encre : elle est ici
	draw_circle(me, 15, Color("#8fb4ff")); draw_circle(me, 13, Color("#0a060c"))
	for s: float in [-4, 4]: _rect(me.x + s - 1.5, me.y - 5, 3, 7, Color("#ffe9c8"))

# ---------- carte ----------

## Place d'un lieu sur la carte : une rangée pour le bureau ; pour la forêt, la colonne et la rangée données par levels.json.
func _tile(i: int) -> Rect2:
	if i < game.desks: return Rect2(MAP.position + Vector2(32 + i * 153, 78), Vector2(140, 78.75))
	var spot: Array = game.levels[i].map
	return Rect2(MAP.position + Vector2(32 + spot[0] * 290, 202 + spot[1] * 164), Vector2(208, 117))

func _tile_at(p: Vector2) -> int:
	for i in game.levels.size(): if game.known(i) and _tile(i).grow(4).has_point(p): return i
	return -1

func _draw_map() -> void:
	_rect(0, BAR, 1600, 864, Color(.04, .02, .06, .45))
	_o = MAP.position
	_rect(8, 10, MAP.size.x, MAP.size.y, Color(0, 0, 0, .35))
	_frame(MAP.size.x, MAP.size.y, Texts.T_MAP, false)
	_rect(0, 28, MAP.size.x, MAP.size.y - 28, DUSK)
	_text(Texts.DESK_NAME, 32, 56, 28, PAPER, TITLE)
	_text(Texts.FOREST_NAME, 32, 238, 28, PAPER, TITLE)
	_text(Texts.MAP_HELP, 32, MAP.size.y - 24, 21, MUTED, MONO)
	_o = Vector2.ZERO
	for i in game.levels.size():
		for k: Array in game.links(i): _link(i, k[0], k[1])
	for i in game.levels.size(): _draw_tile(i)
	_draw_card()

## Un passage déjà emprunté, ou la suite d'un lieu connu : deux petits traits de faille entre les vignettes.
func _link(i: int, side: String, to: int) -> void:
	var a := _tile(i)
	var b := _tile(to)
	var p := {l = Vector2(a.position.x, a.get_center().y), r = Vector2(a.end.x, a.get_center().y), t = Vector2(a.get_center().x, a.position.y), b = Vector2(a.get_center().x, a.end.y)}
	var q := {l = Vector2(b.end.x, b.get_center().y), r = Vector2(b.position.x, b.get_center().y), t = Vector2(b.get_center().x, b.end.y), b = Vector2(b.get_center().x, b.position.y)}
	var from: Vector2 = p[side]
	var far: Vector2 = q[side]
	if side == "b": from.y += 26         # le nom du lieu est juste dessous
	if side == "t": far.y += 26 if game.known(to) else 0
	var n := int(from.distance_to(far) / 9)
	for k in n:
		var at := from.lerp(far, (k + .5) / n)
		_rect(at.x - 4, at.y - 4 + (k * 7 % 5 - 2), 7, 7, Color("#c9a6e8") if game.known(to) else Color("#5d4864"))

func _draw_tile(i: int) -> void:
	var r := _tile(i)
	var known: bool = game.known(i)
	var here := i == game.level and (not fight or fight.prize != "")
	if i == picked: _rect(r.position.x - 5, r.position.y - 5, r.size.x + 10, r.size.y + 10, ORANGE)
	else: _rect(r.position.x - 2, r.position.y - 2, r.size.x + 4, r.size.y + 4, Color("#6a5570"))
	if not known:                        # brouillard
		_rect(r.position.x, r.position.y, r.size.x, r.size.y, Color("#443049"))
		for n in 90:
			var h := hash(i * 1000 + n)
			_rect(r.position.x + h % 31 * r.size.x / 31, r.position.y + h / 31 % 18 * r.size.y / 18, r.size.x / 31, r.size.y / 18, Color("#4d3853") if n % 2 else Color("#3a2840"))
		return
	var l: Dictionary = game.levels[i]
	var k := r.size.x / 1600
	var forest: bool = l.has("doors")
	_ramp(r.position.x, r.position.y, r.size.x, r.size.y, Color("#7a8f4e") if forest else Color("#c98a62"), Color("#4f6f46") if forest else Color("#7d4a5c"))
	var put := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		var q := Rect2(r.position + Vector2(x, y) * k, Vector2(w, h) * k).intersection(r)
		_rect(q.position.x, q.position.y, q.size.x, q.size.y, c)
	for a: Array in l.get("water", []):
		for n in 13: put.call(lerpf(a[0], a[2], n / 12.0) - a[4], lerpf(a[1], a[3], n / 12.0) - a[4] * .8, a[4] * 2, a[4] * 1.6, Color("#4a86a0"))
	for b: Dictionary in l.get("bridges", []): put.call(b.x, b.y, b.w, b.h, Color("#a87a4c"))
	for p: Dictionary in l.get("props", []):
		_disc(r.position.x + p.x * k, r.position.y + p.y * k, p.r * k, {tree = Color("#2c4a34"), rock = Color("#8f8a83"), glow = Color("#c9e6ff")}[p.kind])
	for b: Dictionary in l.wins: put.call(b.x, b.y, b.w, b.h, Color("#dcd2c6") if b.kind in Logic.LIGHTS else Color("#38202f"))
	put.call(0, 0, 1600, 60, Color("#3a3732"))
	var doors: Dictionary = l.doors if forest else {a = l.start, z = l.exit}
	for d: String in doors:
		var o: Dictionary = doors[d]
		if not o.get("secret", false) or game.secrets.has("%d%s" % [i, d]): put.call(o.x, o.y, o.w, o.h, Color("#0a060c"))
		if o.has("lock") and not game.items.has(o.lock): padlock(self, r.position + (Vector2(o.x + o.w / 2, o.y + o.h / 2) * k).max(Vector2(8, 12)), 1.4, Color("#e8b04a"))
	_disc(r.position.x + l.lamp.x * k, r.position.y + l.lamp.y * k, 5, Color("#ffcf8a"))
	if here:                             # deux yeux dans l'encre : elle est ici
		var c := r.get_center()
		_disc(c.x, c.y, 13, Color("#0a060c"))
		for s: float in [-4, 4]: _rect(c.x + s - 1.5, c.y - 5, 3, 7, Color("#ffe9c8"))
	if not forest: _text(str(i + 1), r.position.x, r.end.y + 16, 24, PAPER, TITLE)
	else: _text(Texts.PLACES[i - game.desks], r.position.x, r.end.y + 16, 24, PAPER, TITLE, r.size.x - 40)
	var m: int = game.merit(i)
	if m: _medal(r.end.x - 16, r.end.y + 7, m == 2)

func _medal(x: float, y: float, gold: bool) -> void:
	var c := Color("#e9a52e") if gold else Color("#a89c90")
	for q: Array in [[4, 0, 8, 2], [2, 2, 12, 8], [4, 10, 8, 2]]: _rect(x + q[0], y + q[1], q[2], q[3], c)
	_rect(x + 4, y + 12, 3, 6, Color("#c4431c") if gold else c); _rect(x + 9, y + 12, 3, 6, Color("#c4431c") if gold else c)

## À droite de la forêt : ce qu'on sait du lieu choisi.
func _draw_card() -> void:
	var x := MAP.position.x + 908
	var y := MAP.position.y + 262
	_rect(x, y, 340, 333, Color("#3b2841"))
	var lines: Array = game.report(picked)
	_text(lines[0], x + 18, y + 32, 32, PAPER, TITLE, 304)
	for i in range(1, lines.size()): _text(lines[i], x + 18, y + 50 + i * 26, 22, Color("#d9c6d2"), MONO, 304)
	_rect(x + 18, y + 282, 156, 32, ORANGE)      # _go_box
	_text(Texts.GO, x + 96, y + 299, 22, Color("#2a0d14"), TITLE, 0, 1)
