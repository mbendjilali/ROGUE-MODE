class_name DepthPaint
extends Node2D
## Les images d'une profondeur, peintes une seule fois en gros points de 3 unités : le sol, les façades, les matières.
## Deux moitiés côte à côte : les couleurs, puis ce qui luit. Le magenta pur est un trou.

const HOLE := Color(1, 0, 1)
const FONT := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
const HALF := Vector2i(1152, 1600)

var tiles := {}                            # nom : [place dans l'image, ce qui la peint]
var rng := RandomNumberGenerator.new()
var glow := false                          # second passage : seulement ce qui luit
var _at := Rect2i()                        # la case en cours
var _pen := Vector2i.ZERO
var _tall := 0

## Réserve une case ; paint(self) la dessinera, en coordonnées de la case.
func tile(key: String, w: int, h: int, paint: Callable) -> void:
	if tiles.has(key): return
	if _pen.x + w + 2 > HALF.x: _pen = Vector2i(0, _pen.y + _tall + 2); _tall = 0
	if _pen.y + h > HALF.y: push_error("plus de place pour « %s »" % key); return
	tiles[key] = [Rect2i(_pen, Vector2i(w, h)), paint]; _pen.x += w + 2; _tall = maxi(_tall, h)

func rect_of(key: String) -> Rect2i: return tiles[key][0] if tiles.has(key) else tiles["blank"][0]

func _draw() -> void:
	for half in 2:
		glow = half == 1
		for key: String in tiles:
			_at = tiles[key][0]; rng.seed = hash(key)
			draw_set_transform(Vector2(_at.position) + Vector2(HALF.x * half, 0))
			(tiles[key][1] as Callable).call(self)
	draw_set_transform(Vector2.ZERO)

func size() -> Vector2i: return _at.size
func w() -> int: return _at.size.x
func h() -> int: return _at.size.y

## Un rectangle, coupé au bord de la case ; k : ce qu'il luit.
func r(x: float, y: float, wide: float, high: float, c: Color, k := 0.0) -> void:
	var b := Rect2(x, y, wide, high).intersection(Rect2(Vector2.ZERO, _at.size))
	if b.has_area(): draw_rect(b, Color(k, k, k) if glow else c)

func fill(c: Color, k := 0.0) -> void: r(0, 0, w(), h(), c, k)
func px(x: float, y: float, c: Color, k := 0.0) -> void: r(floorf(x), floorf(y), 1, 1, c, k)
func hole(x: float, y: float, wide: float, high: float) -> void: r(x, y, wide, high, HOLE)
func frame(x: float, y: float, wide: float, high: float, c: Color, k := 0.0) -> void:
	r(x, y, wide, 1, c, k); r(x, y + high - 1, wide, 1, c, k); r(x, y, 1, high, c, k); r(x + wide - 1, y, 1, high, c, k)

func ink(c: Color, k := 0.0) -> Color: return Color(k, k, k, c.a) if glow else c
func disc(x: float, y: float, rad: float, c: Color, k := 0.0) -> void:
	for j in range(int(-rad), int(rad) + 1):
		var half := sqrt(maxf(0, rad * rad - j * j)); if half > .3: r(roundf(x - half), roundf(y + j), roundf(half * 2), 1, c, k)
func line(a: Vector2, b: Vector2, c: Color, k := 0.0, thick := -1.0) -> void: draw_line(a, b, ink(c, k), thick)
func way(p: PackedVector2Array, c: Color, k := 0.0, thick := -1.0) -> void: draw_polyline(p, ink(c, k), thick)
func poly(p: PackedVector2Array, c: Color, k := 0.0) -> void: draw_colored_polygon(p, ink(c, k))
func text(s: String, x: float, y: float, c: Color, high := 10, k := 0.0, font: Font = FONT) -> void: draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, high, ink(c, k))
func wide_of(s: String, high := 10, font: Font = FONT) -> int: return int(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x)
func mid(s: String, y: float, c: Color, high := 10, k := 0.0, font: Font = FONT) -> void: text(s, roundf((w() - wide_of(s, high, font)) / 2.0), y, c, high, k, font)

## Du grain : n petits traits au hasard.
func grain(n: int, c: Color, long := 3, tall := 1) -> void: for i in n: r(rng.randi() % w(), rng.randi() % h(), 1 + rng.randi() % long, tall, c)
func pick(a: Array) -> Variant: return a[rng.randi() % a.size()]
func chance(k: float) -> bool: return rng.randf() < k
