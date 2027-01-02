class_name DeskItems
## Les objets du bureau : dossiers, enveloppes, port. windows.gd les peint sur le papier peint, donc sous les fenêtres et
## dans la lumière ; desktop_view.gd dessine par-dessus ceux qui bougent. k : pixels par unité.

const DARK := Color("#1a0f16")
const PAPER := Color("#f2e6dc")
const TINT := {work = Color("#d99a4a"), home = Color("#d9775a"), trash = Color("#8d877c")}
const TITLE := preload("res://fonts/Jersey10.woff2")

static func _box(on: CanvasItem, p: Vector2, k: float, r: Rect2, c: Color) -> void: on.draw_rect(Rect2((p + r.position) * k, r.size * k), c)

static func _name(on: CanvasItem, p: Vector2, k: float, t: String, c: Color, size := 22) -> void:
	var px := int(size * k)
	var w := TITLE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	on.draw_rect(Rect2(p * k + Vector2(-w / 2 - 5 * k, -size * .72 * k), Vector2(w + 10 * k, size * .95 * k)), Color(DARK, .72))      # le fond est clair : un cartouche
	on.draw_string(TITLE, p * k - Vector2(w / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

static func all(on: CanvasItem, w: Desktop, k: float) -> void:
	var hot := w.pointed(w.pointer)
	for id: String in w.folders: folder(on, w.folders[id], k, id, hot == id, w.filed.values().count(id))
	slot(on, w.port, k, w.phase >= Desktop.WAY, w.phase >= Desktop.BLOCKED or w.stage >= 4)
	for m in w.mails: if m.fall >= 1: envelope(on, m.at, k, m.id, hot == m.id)

## Un dossier, ou la corbeille. n : ce qu'elle y a rangé.
static func folder(on: CanvasItem, p: Vector2, k: float, id: String, hot: bool, n: int) -> void:
	var c: Color = TINT[id]
	if hot: c = c.lightened(.25)
	if id == "trash":
		for r: Array in [[Rect2(-21, -15, 42, 42), DARK], [Rect2(-18, -13, 36, 37), c], [Rect2(-26, -23, 52, 11), DARK], [Rect2(-23, -20, 46, 5), c.lightened(.2)], [Rect2(-7, -28, 14, 6), DARK]]: _box(on, p, k, r[0], r[1])
		for i in 3: _box(on, p, k, Rect2(-11 + i * 9, -7, 4, 25), DARK)
	else:
		for i in mini(n, 3): _box(on, p, k, Rect2(-20 + i * 4, -33 - i * 3, 34, 14), PAPER.darkened(.06 * i))
		for r: Array in [[Rect2(-31, -25, 62, 48), DARK], [Rect2(-31, -32, 30, 9), DARK], [Rect2(-28, -29, 24, 9), c.darkened(.2)], [Rect2(-28, -22, 56, 42), c], [Rect2(-28, -22, 56, 5), c.lightened(.25)]]: _box(on, p, k, r[0], r[1])
		if id == "home": for r: Rect2 in [Rect2(-3, -12, 6, 4), Rect2(-8, -8, 16, 5), Rect2(-8, -3, 5, 12), Rect2(3, -3, 5, 12), Rect2(-3, -3, 6, 5)]: _box(on, p, k, r, DARK)
		else: for r: Rect2 in [Rect2(-11, -6, 22, 15), Rect2(-5, -11, 10, 3)]: _box(on, p, k, r, DARK)
	_name(on, p + Vector2(0, 44), k, Texts.FOLDERS[id], PAPER)

## Une enveloppe. La sienne dit de qui elle vient : le timbre de B&Mo, un cœur, ou rien du tout.
static func envelope(on: CanvasItem, p: Vector2, k: float, id: String, hot := false, size := 1.0) -> void:
	var g := k * size
	p /= size
	var c := Color("#a9d8d6") if id in ["wet", "last"] else Color("#8fd0ff") if id == "copy" else Color("#f0dfc8") if id == "mum" else Color("#e6e0d6")
	if hot: _box(on, p, g, Rect2(-34, -25, 68, 50), Color("#ffc65a"))
	_box(on, p, g, Rect2(-31, -22, 62, 44), DARK); _box(on, p, g, Rect2(-28, -19, 56, 38), c)
	for i in 7: for s: float in [-1, 1]: _box(on, p, g, Rect2(s * (24 - i * 4) - 2, -19 + i * 3, 4, 3), c.darkened(.35))
	match id:
		"welcome", "returns": _box(on, p, g, Rect2(13, 5, 11, 10), Color("#ec6a33")); _box(on, p, g, Rect2(-23, 7, 18, 3), c.darkened(.35)); _box(on, p, g, Rect2(-23, 12, 12, 3), c.darkened(.35))
		"mum": for r: Rect2 in [Rect2(-6, 2, 5, 5), Rect2(1, 2, 5, 5), Rect2(-6, 5, 12, 4), Rect2(-3, 9, 6, 3), Rect2(-1, 12, 2, 2)]: _box(on, p, g, r, Color("#d8402c"))
		"copy": for r: Rect2 in [Rect2(-23, 5, 26, 3), Rect2(-23, 11, 18, 3)]: _box(on, p, g, r, Color("#0f66fa"))      # son écriture
		_: for r: Rect2 in [Rect2(-22, 19, 4, 10), Rect2(-6, 19, 4, 6), Rect2(12, 19, 4, 13), Rect2(20, 19, 4, 7)]: _box(on, p, g, r, Color("#5fb0c0"))      # elle goutte

## Le port : une fente dans le bord du bureau, par où le courrier arrive. on_ : la seconde lettre attend dedans. shut : ROGUE a baissé le volet.
static func slot(on: CanvasItem, p: Vector2, k: float, on_: bool, shut: bool) -> void:
	for r: Array in [[Rect2(-16, -46, 44, 92), DARK], [Rect2(-12, -42, 40, 84), Color("#6a6258")], [Rect2(-4, -32, 32, 64), DARK]]: _box(on, p, k, r[0], r[1])
	if shut: for i in 7: _box(on, p, k, Rect2(-8, -36 + i * 10, 36, 8), Color("#b3241c") if i % 2 else Color("#7a1712"))
	_box(on, p, k, Rect2(-10, 35, 5, 5), Color("#ff4a34") if shut else Color("#7dffd8") if on_ else Color("#8d877c"))
	_name(on, p + Vector2(-8, -54), k, Texts.PORT, PAPER, 20)
