extends Node2D
## Par-dessus le décor : les fenêtres du jeu, les bulles, la barre du haut et le nom du lieu.

const TITLE := preload("res://fonts/Jersey10.woff2")
const MONO := preload("res://fonts/VT323.woff2")
var place: DepthPlace
var cam := Vector2.ZERO
var time := 0.0
var bare := false                          # sans le nom ni l'aide, pour les photos
var quiet := false                         # le nom, mais pas l'aide
var number := 1
var of := 1

func _draw() -> void:
	if place == null: return
	draw_set_transform(-cam)
	for q: Dictionary in place.panes: _pane(q)
	for q: Array in place.words: _bubble(q[0], [q[1]], clampf(time * 2 - .6, 0, 1))
	if place.says: _bubble(place.her + Vector2(0, -46), [place.says], clampf(minf(time * 2 - 1.2, 14 - time * 2), 0, 1), place.slide)
	draw_set_transform(Vector2.ZERO)
	_bar()
	if bare: return
	var k := clampf(time * 1.6, 0, 1); var y := 834.0
	var wide := maxf(TITLE.get_string_size(place.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x, MONO.get_string_size(place.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x) + 50
	draw_rect(Rect2(60, y - 48, wide, 80), Color(.05, .03, .07, .82 * k)); draw_rect(Rect2(60, y - 48, 6, 80), Color(Color("#ff8a3c"), k))
	draw_string(TITLE, Vector2(84, y - 8), place.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(1, .97, .93, k)); draw_string(MONO, Vector2(85, y + 18), place.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Color("#ffcf9a"), k))
	if quiet: return
	var help := "%d / %d    1-%d: another depth    mouse, arrows or ZQSD: look around    H: hide this    Esc: quit" % [number, of, of]
	var hw := MONO.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_rect(Rect2(1540 - hw - 14, 842, hw + 28, 30), Color(.05, .03, .07, .70 * k)); draw_string(MONO, Vector2(1540 - hw, 863), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(.92, .90, .96, .85 * k))

func _bar() -> void:
	draw_rect(Rect2(0, 0, 1600, 36), Color("#2f2b30")); draw_rect(Rect2(0, 35, 1600, 1), Color("#16121a"))
	draw_circle(Vector2(38, 18), 8, Color("#e2673a")); draw_circle(Vector2(38, 18), 4, Color("#2f2b30"))
	for q: Array in [["Applications", 58], ["Places", 176], ["System", 246]]: draw_string(TITLE, Vector2(q[1], 26), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#d9d2c8"))
	draw_string(TITLE, Vector2(1340, 26), place.title, HORIZONTAL_ALIGNMENT_RIGHT, 220, 24, Color("#d9d2c8"))

## Une fenêtre : les mêmes que dans le jeu. dark : un terminal.
func _pane(q: Dictionary) -> void:
	var b: Rect2 = q.box; var dark: bool = q.get("dark", false)
	for i in 4: draw_rect(b.grow(9 - i * 2), Color(.02, .01, .04, .10))
	draw_rect(b.grow(1), Color("#0d0a10")); draw_rect(b, Color("#2a0f22") if dark else Color("#eceaf4"))
	draw_rect(Rect2(b.position, Vector2(b.size.x, 29)), Color("#48434a")); draw_rect(Rect2(b.position, Vector2(b.size.x, 2)), Color("#6d666e"))
	for i in 3: draw_circle(b.position + Vector2(16 + i * 20, 15), 7, Color("#e2673a") if i == 0 else Color("#8f8890"))
	draw_string(TITLE, b.position + Vector2(76, 23), q.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#f4efe8"))
	for i in (q.lines as Array).size(): draw_string(MONO, b.position + Vector2(16, 56 + i * 26), q.lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, (Color("#ff9c66") if str(q.lines[i]).begins_with("!") else Color("#e8dff0")) if dark else Color("#2a2433"))

func _bubble(p: Vector2, lines: Array, k: float, slide := 0.0) -> void:
	if k <= 0: return
	var w := 0.0
	for s: String in lines: w = maxf(w, MONO.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	var r := Rect2(p - Vector2(w / 2 + 16 - slide, lines.size() * 25 + 20), Vector2(w + 32, lines.size() * 25 + 12))
	draw_rect(r.grow(3), Color(.04, .03, .06, k)); draw_rect(r, Color(Color("#f3ece2"), k)); draw_colored_polygon([p + Vector2(-9, -9), p + Vector2(9, -9), p + Vector2(0, 3)], Color(Color("#f3ece2"), k))
	for i in lines.size(): draw_string(MONO, r.position + Vector2(16, 25 + i * 25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(Color("#241620"), k))
