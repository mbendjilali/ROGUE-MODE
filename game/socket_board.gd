extends Node2D
## Le colisée en gros points de 3 unités : la piste bleue, puis les volumes de bowl.gd, la loge, la foule. Deux passages, comme
## board.gd : les couleurs, puis (is_map) ce qui luit, en vert plein le dessus des blocs. Le décor ne se peint qu'une fois ;
## le public, les grilles et les blocs, dans un nœud à part, douze fois par seconde.

@export var is_map := false
const Bowl := preload("res://bowl.gd")
const FONT := preload("res://fonts/Jersey10.woff2")
const PT := 3.0
const BEAT := 1.0 / 12
const GOLD := Color("#e8bd62")
const PALE := Color("#ffe9b0")
const INK := Color("#191233")
const FLOOR := Color("#3f48cc")
const RIM := Color("#a45be0")            # le socle des blocs
const ROWS := 4
const LOGE := Rect2(556, 44, 488, 84)
const HOLE := Rect2(-102, -93, 204, 186)       # la place du Gatekeeper dans le processeur
const SIGNS := [Vector2(76, 262), Vector2(1522, 668), Vector2(214, 856), Vector2(1392, 850), Vector2(196, 78), Vector2(1420, 82)]
const COATS := [Color("#d94bc0"), Color("#f06fae"), Color("#efe4f7"), Color("#6fc4e8"), Color("#9a6cf0"), Color("#ff9d6b")]

var bowl: SubViewport                    # bowl.gd : le mur, les gradins et les blocs, en volume
var view: Node2D                         # socket_view.gd : où en est le spectacle
var _seats: Array[Dictionary] = []
var _wait := 0.0
var _live: Node2D
var _state := -1                         # combien de chocs les blocs ont encore à prendre

func _init() -> void:
	_live = Node2D.new(); add_child(_live)
	_live.draw.connect(_draw_live)

func lay(v: Node2D) -> void:
	view = v
	if _seats.is_empty(): _seat_all()
	_state = -1; _wait = 0

func _process(dt: float) -> void:
	if view == null or not view.visible: return
	_wait -= dt
	if _wait > 0: return
	_wait = BEAT; _live.queue_redraw()
	var state := 0
	for b: Fight.Block in view.world.blocks: state += b.hp
	if state != _state:
		_state = state; queue_redraw()
		if bowl: bowl.lay(view.world.blocks)
	(get_viewport() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

## Le milieu du gradin k, tel qu'on le voit.
static func _tier(k: int) -> Rect2:
	var r := Socket.PIT.grow((k + .55) * Bowl.DEEP); var z := Bowl.WALL + k * Bowl.RISE
	return Rect2(Bowl.seen(r.position, z), Vector2.ZERO).expand(Bowl.seen(r.end, z))

## Des fenêtres de toutes les tailles, serrées, tout autour. Les pancartes d'abord : personne ne s'assoit devant.
func _seat_all() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 1997
	for i in SIGNS.size(): _seats.append({p = SIGNS[i], w = 44, h = 15, kind = 3, says = Texts.PLACARDS[i], at = r.randf(), turn = r.randf(), coat = Color("#f6eefc")})
	for k in ROWS:
		var a := _tier(k)
		for side in 4:
			var from: Vector2 = [a.position, Vector2(a.end.x, a.position.y), Vector2(a.position.x, a.end.y), a.position][side]
			var way := Vector2.RIGHT if side % 2 == 0 else Vector2.DOWN
			var d := r.randf() * 20
			while d < (a.size.x if side % 2 == 0 else a.size.y):
				var s := lerpf(.9, 1.25, k / 3.0) * (r.randf_range(.75, 1.1) if r.randf() < .75 else r.randf_range(1.2, 1.7))
				var w := roundi(9 * s); var h := roundi(8 * s * r.randf_range(.85, 1.25))
				var p := from + way * (d + w * PT / 2) + way.orthogonal() * r.randf_range(-2, 2)
				d += (w if side % 2 == 0 else h) * PT + (3 if r.randf() < .7 else r.randf_range(12, 40))
				var box := Rect2(p - Vector2(w, h) * PT / 2, Vector2(w, h) * PT)
				if not Rect2(-14, 40, 1628, 880).has_point(p) or Rect2(384, 30, 832, 112).intersects(box): continue
				if box.end.y > Socket.CENTER.y - Socket.DOORS - 16 and box.position.y < Socket.CENTER.y + Socket.DOORS + 16: continue
				if [[-1, true], [-1, false], [1, true], [1, false]].any(func(q: Array) -> bool: return box.grow(26).has_point(Bowl.seen(Bowl.post(q[0], q[1]), Bowl.WALL + 40))): continue
				if SIGNS.any(func(q: Vector2) -> bool: return Rect2(q - Vector2(66, 26), Vector2(132, 56)).intersects(box)): continue
				_seats.append({p = p, w = w, h = h, kind = 0 if r.randf() < .55 else 1 + r.randi_range(0, 1), at = r.randf(), turn = r.randf(), coat = COATS[r.randi_range(0, COATS.size() - 1)]})
	_seats.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y < b.p.y)

func _pen(on: CanvasItem) -> void: on.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / PT)
static func _snap(p: Vector2) -> Vector2: return (p / PT).floor() * PT
func _dot(on: CanvasItem, p: Vector2, w: float, h: float, c: Color) -> void: on.draw_rect(Rect2(_snap(p), Vector2(w, h) * PT), c)

# ---------- le décor, une fois ----------

func _draw() -> void:
	if view == null: return
	_pen(self)
	var r := RandomNumberGenerator.new(); r.seed = 4
	if is_map:                           # quelques broches scintillent
		for i in 60: _dot(self, _pad(r), 2, 2, Color(0, 0, .8))
		return
	var pit := Socket.PIT
	for side: int in [-1, 1]:            # les deux passages
		var x := 0.0 if side < 0 else 1432.0
		draw_rect(Rect2(x, Socket.CENTER.y - Socket.DOORS, 168, Socket.DOORS * 2 + Bowl.SLACK), Color("#343cae"))
		for i in 8: draw_rect(Rect2(x + i * 21, Socket.CENTER.y - Socket.DOORS, 3, Socket.DOORS * 2 + Bowl.SLACK), Color("#2a2f8c"))
	# la piste : un circuit bleu roi, des pistes de cuivre qui partent toutes du processeur
	draw_rect(pit, FLOOR)
	for y in range(192, 770, 24):
		for x in range(192, 1420, 24): _dot(self, Vector2(x, y), 1, 1, Color("#5a64e2"))
	for i in 11: for s: float in [-1, 1]: _trace(Vector2((i - 5) * 21, s * 123), Vector2(0, s), (i - 5) * 96)
	for i in 9: for s: float in [-1, 1]: _trace(Vector2(s * 132, (i - 4) * 24), Vector2(s, 0), (i - 4) * 62)
	draw_rect(pit.grow(-9), Color("#2f37a6"), false, 3); draw_rect(pit.grow(-15), Color("#7c86f5"), false, 3)
	for y in [pit.position.y, pit.end.y - 6]: draw_rect(Rect2(pit.position.x, y, pit.size.x, 6), Color("#272d8e"))
	for i in 26:                         # d'autres se sont battus ici
		var p := _pad(r)
		var d := Vector2.from_angle(r.randf() * TAU) * r.randf_range(24, 66)
		for j in 3: draw_line(p + d.orthogonal() * .2 * j, p + d.orthogonal() * .2 * j + d, Color(.12, .13, .42, .8), 3)
	_processor()
	if bowl: draw_set_transform(Vector2.ZERO); draw_texture(bowl.get_texture(), Vector2.ZERO); _pen(self)
	# la loge : un drap rouge, un rail d'or où glisse l'œil
	for i in 3: draw_rect(Rect2(LOGE.position.x - 12 + i * 6, LOGE.end.y + 6, LOGE.size.x + 24 - i * 12, 14 + i * 7), Color(.06, .03, .16, .30))      # son ombre sur le mur : elle avance
	draw_rect(LOGE.grow(12), INK); draw_rect(LOGE.grow(6), GOLD); draw_rect(LOGE, Color("#8c1f3a"))
	for i in 25: draw_rect(Rect2(LOGE.position + Vector2(i * 20, 0), Vector2(7, LOGE.size.y)), Color("#5f1230"))
	draw_rect(Rect2(LOGE.position.x, Socket.LOGE.y - 5, LOGE.size.x, 10), Color("#4a2a14")); draw_rect(Rect2(LOGE.position.x, Socket.LOGE.y - 5, LOGE.size.x, 4), PALE)
	for i in 13: draw_colored_polygon([LOGE.position + Vector2(i * 37.5, LOGE.size.y), LOGE.position + Vector2(i * 37.5 + 37.5, LOGE.size.y), LOGE.position + Vector2(i * 37.5 + 18, LOGE.size.y + 17)], GOLD if i % 2 else Color("#8c1f3a"))

static func _corner(a: Rect2, i: int) -> Vector2: return [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)][i % 4]
static func _pan(a: Rect2, b: Rect2, side: int) -> PackedVector2Array: return [_corner(a, side), _corner(a, side + 1), _corner(b, side + 1), _corner(b, side)]

## Une place au hasard sur la piste, hors du processeur.
func _pad(r: RandomNumberGenerator) -> Vector2:
	var p := Vector2(r.randf_range(200, 1400), r.randf_range(200, 750))
	return p if not Rect2(640, 330, 320, 300).has_point(p) else p + Vector2(340, 0)

## Une piste de cuivre : droite, en biais, puis droite jusqu'au mur.
func _trace(from: Vector2, way: Vector2, aside: float) -> void:
	var side := Vector2(absf(way.y), absf(way.x))
	var far := (Socket.PIT.size.y / 2 if way.x == 0 else Socket.PIT.size.x / 2) - 24
	var bend := aside - from.dot(side)
	var a := Socket.CENTER + from + way * (90 - absf(aside) * (.17 if way.x == 0 else .3))      # celles du bord tournent les premières : aucune ne se croise
	var b := a + way * absf(bend) * (.22 if way.x == 0 else .8) + side * bend
	var end := b + way * (far - absf((b - Socket.CENTER).dot(way)))
	var line := PackedVector2Array([Socket.CENTER + from, a, b, end])
	draw_polyline(line, Color("#2f37a6"), 6); draw_polyline(line, Color("#6d6fd8"), 3)
	_dot(self, end - Vector2(6, 6), 3, 3, Color("#2f37a6")); _dot(self, end - Vector2(3, 3), 1, 1, GOLD)

## Le processeur, au milieu : quand on arrive, le Gatekeeper dort dedans. Après, il ne reste que son trou.
func _processor() -> void:
	var c := Socket.CENTER
	var box := Rect2(c - Vector2(132, 123), Vector2(264, 246))
	draw_rect(box.grow(9), Color("#272d8e")); draw_rect(box, Color("#3a2a6e")); draw_rect(box.grow(-6), Color("#54409a"))
	for i in 20:
		for y in [box.position.y + 6, box.end.y - 15]: _dot(self, Vector2(box.position.x + 9 + i * 12.6, y), 2, 3, GOLD)
	for i in 17:
		for x in [box.position.x + 6, box.end.x - 15]: _dot(self, Vector2(x, box.position.y + 24 + i * 12), 3, 2, GOLD)
	var hole := Rect2(HOLE.position + c, HOLE.size)
	draw_rect(hole, INK); draw_rect(hole.grow(-6), Color("#231a4a"))
	for y in 13:
		for x in 14: _dot(self, hole.position + Vector2(15 + x * 13, 12 + y * 13), 2, 2, Color("#0e0920")); _dot(self, hole.position + Vector2(15 + x * 13, 12 + y * 13), 1, 1, Color("#8f7a4e"))
	draw_colored_polygon([hole.position, hole.position + Vector2(24, 0), hole.position + Vector2(0, 24)], GOLD)      # le repère du bon sens
	draw_set_transform(Vector2.ZERO)
	for i in 2: draw_string(FONT, ((c + Vector2(-240, 166)) / PT).round() + Vector2(0, 1 - i), "SOCKET 4", HORIZONTAL_ALIGNMENT_CENTER, 160, 20, [Color("#20257a"), Color("#c3c8ff")][i])
	_pen(self)

# ---------- ce qui vit ----------

func _draw_live() -> void:
	if view == null or view.world == null: return
	_pen(_live)
	var w: Socket = view.world
	var t: float = view._t
	var her: Vector2 = view.fight.at if view.fight else w.at
	_glow(t)
	for s in _seats: _guest(s, t, her)
	for side: int in [-1, 1]: _grille(side, view.shut if side < 0 else 1.0 - view.way_out)
	for b in w.fallen: _rubble(b)
	if is_map: for b in w.blocks: _block(b)
	var lost := 1 if view.way_out > 0 else 0      # le tableau d'affichage
	for side in 2: _score(Rect2([396, 1062][side], 54, 144, 66), Texts.SCORE[side], Texts.WINS + maxi(0, w.trip().duels - 1) if side == 0 else lost)

## Le trou rougeoie un moment, juste après qu'il s'en est arraché.
func _glow(t: float) -> void:
	if view.hot <= 0: return
	var hole := Rect2(HOLE.position + Socket.CENTER, HOLE.size)
	if is_map: return
	_live.draw_rect(hole.grow(-3), Color(1, .45, .12, view.hot), false, 9); _live.draw_rect(hole.grow(-9), Color(1, .75, .30, view.hot * .6), false, 3)
	for i in 14:
		if fmod(t * 3 + i * .37, 1) < .5 * view.hot: _dot(_live, hole.position + Vector2(15 + (i * 5) % 14 * 13, 12 + (i * 7) % 13 * 13), 2, 2, Color(1, .8, .4))

func _score(r: Rect2, title: String, n: int) -> void:
	if not is_map: _live.draw_rect(r.grow(6), GOLD.darkened(.45)); _live.draw_rect(r, Color("#120c1c"))
	_live.draw_set_transform(Vector2.ZERO)
	var lit := Color(0, 0, .9) if is_map else Color("#ffb04a")
	_live.draw_string(FONT, (r.position / PT + Vector2(0, 9)).round(), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x / PT, 10, Color(lit, 1) if is_map else Color("#c9863a"))
	_live.draw_string(FONT, (r.position / PT + Vector2(0, 21)).round(), str(n), HORIZONTAL_ALIGNMENT_CENTER, r.size.x / PT, 16, lit)
	_pen(_live)

## Un spectateur : une Sentinelle, un programme ou une pancarte. Il la suit des yeux, trépigne, fait la ola, et saute à chaque beau coup.
func _guest(s: Dictionary, t: float, her: Vector2) -> void:
	if view.left > s.at * .8 + .1 and (s.kind == 0 or s.at > .3): return      # le combat perdu pour eux, ils s'en vont ; quelques programmes restent
	var awake: bool = view.eyes > (s.p.x / 1600) * .7 + s.at * .3
	var wild: float = (.30 + .70 * view.cheer) * (1 - view.left) if awake else 0.0
	var ola: float = pow(maxf(0, cos((s.p - Socket.CENTER).angle() - t * 1.7)), 14) * (1 - view.left) * float(awake)
	var up := maxf(wild * absf(sin(t * (5 + 4 * s.turn) + s.at * 9)), ola)
	var size := Vector2(s.w, s.h) * PT
	var p := _snap(s.p - size / 2 + Vector2(3 * sin(t * 3 + s.at * 20) * wild, -17 * up))
	var flash: bool = awake and s.at < .22 and s.kind != 3 and view.left == 0 and fmod(t * .55 + s.turn * 7, 1) < .05 + .12 * view.cheer
	var wide := awake and fmod(t * .23 + s.at * 5, 1) > .03
	var eye := Vector2(maxi(3, roundi(s.w * .62)), maxi(3, roundi(s.h * .45)))
	var at := p + Vector2(roundf((s.w - eye.x) / 2), roundf((s.h - eye.y) / 2) + 1) * PT
	var d := p.direction_to(her)
	if is_map:
		if flash: _dot(_live, p + Vector2(size.x - 3, -6), 3, 3, Color(0, 0, 1))
		elif s.kind == 0 and wide: _dot(_live, at + Vector2(3, 3), eye.x - 2, eye.y - 2, Color(0, 0, .75))
		return
	_live.draw_rect(Rect2(_snap(s.p + Vector2(-size.x / 2 + 3, size.y / 2 - 3)), Vector2(size.x, 9)), Color(.10, .03, .18, .6))
	if up > .45 and s.kind != 3:         # les bras en l'air
		for x: float in [-3, size.x]: _live.draw_rect(Rect2(p + Vector2(x, size.y * .35 - 15 * up), Vector2(3, 6 + 15 * up)), Color("#f1e6fb"))
	_live.draw_rect(Rect2(p, size), Color("#f1e6fb") if awake else Color("#8b74a8"))
	var coat: Color = Color("#3b3558") if s.kind == 0 else s.coat
	_live.draw_rect(Rect2(p, size).grow(-3), coat if awake else coat.darkened(.45))
	if s.kind == 3:
		_live.draw_set_transform(Vector2.ZERO)
		_live.draw_string(FONT, (p / PT + Vector2(0, s.h - 4)).round(), s.says, HORIZONTAL_ALIGNMENT_CENTER, s.w, 10, Color("#c01f4a") if awake else Color("#4c2440"))
		_pen(_live)
		return
	_dot(_live, p + Vector2(3, 3), s.w - 2, 1 if s.h < 11 else 2, Color("#ec6a33") if s.kind == 0 else coat.darkened(.4))
	if s.kind == 0:                      # une Sentinelle : un œil
		if not wide: _dot(_live, at + Vector2(0, eye.y * 1.5), eye.x, 1, Color("#22483f")); return
		_dot(_live, at, eye.x, eye.y, Color("#17302a")); _dot(_live, at + Vector2(3, 3), eye.x - 2, eye.y - 2, Color("#9ef2dc"))
		_dot(_live, at + Vector2(eye.x * 1.5 - 1.5 + d.x * (eye.x - 2) * 1.2, 3 + (eye.y - 3) * PT * (d.y * .5 + .5)), 1, 1, Color("#0a1a16"))
	else:                                # un programme : deux yeux, et une bouche quand il crie
		for x: float in [.28, .66]: _dot(_live, p + Vector2(size.x * x + 2 * d.x, size.y * .42 + 2 * d.y), 1, 2 if wide else 1, Color("#1b1030"))
		if s.kind == 1 and s.h > 7: _dot(_live, p + Vector2(size.x * .40, size.y * .76), maxi(2, roundi(s.w * .25)), 1 + int(up > .4), Color("#1b1030"))
	if flash: _dot(_live, p + Vector2(size.x - 6, -9), 5, 5, Color.WHITE)
	if view.left > .9 and s.at < .06: _dot(_live, p + Vector2(size.x, -9 * absf(sin(t * 5)) - 6), 2, 5, coat)      # l'un d'eux fait signe

## Une grille de broches dorées sort du sol et ferme un passage. k : 1, fermée.
func _grille(side: int, k: float) -> void:
	if k <= 0: return
	var x := Socket.CENTER.x + side * (Socket.PIT.size.x / 2 + 6)
	var high := 66 * ease(k, 2.5)
	for i in 9:
		var foot := Vector2(x, Socket.CENTER.y + (i - 4) * 17.5); var top := Bowl.seen(foot, high)
		if is_map: _live.draw_line(foot, top, Color.BLACK, 12); continue
		_dot(_live, foot - Vector2(9, 6), 6, 4, INK); _live.draw_line(foot, top, INK, 12); _live.draw_line(foot, top, Color("#a8762f"), 6); _live.draw_line(foot - Vector2(0, 1.5), top - Vector2(0, 1.5), GOLD, 3)
		_dot(_live, top - Vector2(6, 6), 4, 4, GOLD); _dot(_live, top - Vector2(3, 6), 2, 1, PALE)

## Tout ce qu'un bloc couvre à l'écran, en vert plein : sa propre ombre ne doit pas le cacher.
func _block(b: Fight.Block) -> void:
	var all := b.shape.duplicate()
	for p in b.shape: all.append(Bowl.seen(p, Bowl.TALL))
	_live.draw_colored_polygon(Geometry2D.convex_hull(all).slice(1), Color.GREEN)

static func _shrunk(b: Fight.Block, by: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in b.shape: o.append(p + p.direction_to(b.at) * by * 1.7)
	return o

func _rubble(b: Fight.Block) -> void:
	if is_map: return
	_live.draw_colored_polygon(_shrunk(b, 12), Color(.12, .10, .36, .85))
	for i in 34:
		var a := Vector2.from_angle(i * 2.4) * (12 + (i * 29) % 92)
		_dot(_live, b.at + a, 2 + i % 4, 1 + i % 3, [Color("#8c1b30"), Color("#5b0f22"), RIM, Color("#b9334a")][i % 4])
