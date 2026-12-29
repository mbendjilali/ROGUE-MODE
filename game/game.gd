class_name Game extends RefCounted
## Une partie : MIA, le joueur, l'antivirus. Aucun affichage ici, seulement des signaux.

signal noise(sound: StringName)          # un bruitage à jouer
signal redraw                            # le contenu des fenêtres a changé
signal spoken(text: String)              # phrase pour les lecteurs d'écran
signal score_changed                     # batterie ou médailles
signal shake                             # batterie vide
signal ambushed(door: Logic.Door)       # elle atteint une faille gardée : des Sentinelles sortent
signal passed(door: Logic.Door)          # elle est passée dans le lieu voisin
signal onward                            # bouton du dialogue de fin

const LAMP := 99                         # numéro de la lampe parmi les objets, les fenêtres étant 0, 1, 2…
const SCAN_CALM := 8.2                   # l'antivirus calcule, puis son faisceau traverse l'écran
const SCAN_PASS := 2.5
const GLIDE := 4.0                       # pas d'une fenêtre qu'on traîne, plus petit que tout obstacle
const NIGHT_PACE := 1.4                  # la nuit, elle est chez elle : elle va plus vite
const DLG := Rect2(620, 330, 356, 174)   # dialogue de fin
const TAIL := 7

var levels: Array
var desks := 0                           # niveaux du bureau ; les lieux reliés viennent après
var records := {}                        # meilleur nombre de coups, par niveau (3) ou par traversée ("8lr")
var seen := {}                           # lieux visités -> côté par lequel elle y est entrée
var secrets := {}                        # failles cachées déjà empruntées, "12l"
var items := {}                          # objets gagnés : {root = true}
var level := 0
var s: Logic.Situation
var energy := 0
var energy_max := 0
var moves := 0
var burns := 0
var message := ""

# MIA
var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var life := 1.0
var born := 0.0
var gone := 0.0
var wait := 0.0
var hot := false
var walked := 0.0
var tail_x := PackedFloat64Array()
var tail_y := PackedFloat64Array()

# Chemins
var grid := PackedByteArray()
var reach := PackedInt32Array()          # ce qu'elle peut atteindre
var route := PackedInt32Array()          # distance au but
var can_exit := false
var door: Logic.Door = null              # la sortie où elle va, quand elle peut en atteindre une
var goal := -1
var dirty := true
var _late := 0.0                         # depuis le dernier calcul des chemins
var _known_open := false
var _last_open := true

# Antivirus
var scan_t := 0.0
var scan_x := -200.0
var scan_on := false
var scan_p := 0.0

var burst := 0.0                         # déchirure de l'image
var ambush := false                      # le combat est en cours, la partie attend
var done := false
var modal := false
var _done_t := 0.0

# Objet tenu
var held := -1
var dragging := false
var _refused := false
var _press_x := 0.0
var _press_y := 0.0
var _from_x := 0.0
var _from_y := 0.0
var _energy_before := 0
var hover := -1

func _init() -> void:
	levels = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))

	for l: Dictionary in levels: if not l.has("doors"): desks += 1

func is_place(i: int) -> bool: return levels[i].has("doors")
## Ce que mesure la partie en cours : un niveau, ou une traversée du lieu.
func run() -> Variant: return "%d%s%s" % [level, s.from, door.side if door else ""] if is_place(level) else level
func par() -> int: return int(levels[level].par.get(s.from + (door.side if door else ""), 0)) if is_place(level) else int(levels[level].par)
func has_medal(i: int) -> bool: return merit(i) == 2

## 0 : jamais fini, 1 : fini, 2 : médaille, pour toutes les traversées connues d'un lieu.
func merit(i: int) -> int:
	if not is_place(i): return 0 if not records.has(i) else 2 if records[i] <= int(levels[i].par) else 1
	var done_ones := 0
	for k: String in levels[i].par:
		var n: int = records.get("%d%s" % [i, k], 0)
		if n: done_ones += 1
		if n > int(levels[i].par[k]): return 1
	return 2 if done_ones == levels[i].par.size() else mini(1, done_ones)

## Le bureau et la lisière sont ouverts dès le début ; le reste se découvre en y arrivant.
func known(i: int) -> bool: return i <= desks or seen.has(i)

## Les passages qui partent d'un lieu connu : [côté, lieu].
func links(i: int) -> Array:
	var o := []
	if not is_place(i) or not known(i): return o
	for k: String in levels[i].doors:
		var d: Dictionary = levels[i].doors[k]
		if d.has("to") and not _barred(d) and (not d.get("secret", false) or secrets.has("%d%s" % [i, k])): o.append([k, int(d.to)])
	return o

## Une faille cadenassée dont elle n'a pas la clé.
func _barred(d: Dictionary) -> bool: return d.has("lock") and not items.has(d.lock)

## Le lieu où une clé ouvre un chemin qu'elle n'a pas encore pris, ou -1.
func opened() -> int:
	for i in levels.size():
		for d: Dictionary in levels[i].get("doors", {}).values():
			if seen.has(i) and d.has("lock") and items.has(d.lock) and not seen.has(int(d.to)): return i
	return -1

## Ce que la carte dit d'un lieu, ligne par ligne.
func report(i: int) -> Array:
	if not is_place(i): return [Texts.level(i), Texts.medal_at(int(levels[i].par)), Texts.best(records[i]) if records.has(i) else ""]
	var o := [Texts.PLACES[i - desks]]
	var missing := false
	for k: String in levels[i].par:
		var way := "%d%s" % [i, k[1]]
		if levels[i].doors[k[0]].get("hidden", false) and not records.has("%d%s" % [i, k]) and seen.get(i, "") != k[0]: missing = true
		elif levels[i].doors[k[1]].get("secret", false) and not secrets.has(way): missing = true
		elif _barred(levels[i].doors[k[1]]): o.append(Texts.barred(k[1]))
		else: o.append(Texts.crossing(k, int(levels[i].par[k]), records.get("%d%s" % [i, k], 0)))
	for k: String in levels[i].doors:
		var g: String = levels[i].doors[k].get("guard", "")
		if g and seen.has(i) and not items.has(g): o.append(Texts.guarded(k))
		if levels[i].doors[k].has("lock") and i == opened(): o.append(Texts.unlocked(k))
	if missing and seen.has(i): o.append(Texts.MISSING)
	return o

func start(i: int, side := "") -> void:
	level = i
	s = Logic.Situation.new(levels[i], side, items)
	if is_place(i): seen[i] = s.from
	door = null
	energy = int(levels[i].en); energy_max = energy
	moves = 0; burns = 0; message = ""
	_scan_reset()
	done = false; modal = false; _done_t = 0.0; ambush = false
	held = -1; dragging = false; hover = -1
	_known_open = false
	var m := s.start.get_center()
	x = m.x; y = m.y; vx = 0; vy = 0
	life = 1; born = 0; gone = 0; wait = .7; hot = false; walked = 0
	tail_x.resize(TAIL); tail_x.fill(x)
	tail_y.resize(TAIL); tail_y.fill(y)
	dirty = true; burst = 1
	spoken.emit(Texts.HINT[i]); redraw.emit(); score_changed.emit(); noise.emit(&"hiss")

## Une image de jeu. Le temps est découpé en petits pas pour que rien ne traverse un mur.
func frame(dt: float) -> void:
	_late += dt
	if dirty and not done and not (dragging and _late < .025):      # pendant qu'on traîne une fenêtre, 40 calculs par seconde suffisent
		dirty = false; _late = 0
		recalc()
	var n := maxi(1, ceili(dt / .017))
	for i in n: _step(dt / n)
	if done and not modal:
		_done_t += dt
		if _done_t >= .6 and door.to >= 0:
			modal = true
			passed.emit(door)
		elif _done_t >= .6:
			modal = true; burst = .5
			redraw.emit(); spoken.emit(Texts.end_spoken(level, moves, par()))

# ---------- chemins ----------

func recalc() -> void:
	if Logic.seek(s): burst = maxf(burst, .6); noise.emit(&"secret"); _note(Texts.REVEALED)
	grid = Logic.shade_grid(s)
	var c := _near(true)
	can_exit = false; door = null
	if c >= 0 and Logic.dark(s, x, y, 1):
		reach = Logic.flood(grid, [c])
		var best := 1 << 30              # plusieurs sorties : elle prend la plus proche à pied, comme dans le solveur
		for e in s.exits if s.open else []:
			if not e.found: continue
			for k in Logic.door_cells(e):
				if reach[k] >= 0 and reach[k] < best: best = reach[k]; door = e; can_exit = true
	else:
		reach.resize(Logic.NX * Logic.NY); reach.fill(-1)
	goal = Logic.door_cells(door)[4] if can_exit else Logic.rest(s, grid, reach)
	if dragging and route.size() == grid.size(): pass           # elle est figée : son chemin attendra qu'on lâche
	elif goal >= 0: route = Logic.flood(grid, Logic.door_cells(door) if can_exit else PackedInt32Array([goal]))
	elif route.is_empty(): route = reach.duplicate()
	if _known_open and _last_open != s.open: noise.emit(&"open" if s.open else &"close")
	_known_open = true; _last_open = s.open

func _allowed(k: int, on_grid: bool) -> bool: return grid[k] != 0 if on_grid else route[k] >= 0

## Au ras d'un bord d'ombre, sa case peut compter comme claire : on la rattache à la case sombre voisine.
func _near(on_grid: bool) -> int:
	var c := Logic.cell_of(x, y)
	if _allowed(c, on_grid): return c
	var best := -1
	var bd := 1e9
	@warning_ignore("integer_division")
	var cy := c / Logic.NX
	for j in range(maxi(0, cy - 2), mini(Logic.NY, cy + 3)):
		for i in range(maxi(0, c % Logic.NX - 2), mini(Logic.NX, c % Logic.NX + 3)):
			var k := j * Logic.NX + i
			var px := i * Logic.CELL + 5.0
			var py := j * Logic.CELL + 5.0
			var d := _len(px - x, py - y)
			if d < bd and _allowed(k, on_grid) and Logic.dark(s, (px + x) / 2, (py + y) / 2, 1): bd = d; best = k
	return best

static func _len(a: float, b: float) -> float: return sqrt(a * a + b * b)

# ---------- MIA ----------

func _step(dt: float) -> void:
	var out := door.box.get_center() if door else Vector2.ZERO
	if done:                             # la faille l'aspire
		gone = minf(1, gone + dt * 1.4)
		x += (out.x - x) * minf(1, dt * 6); y += (out.y - y) * minf(1, dt * 6)
		_drag_tail(dt)
		return
	if wait > 0:
		wait -= dt
		if s.beam: _scan(dt)
		_drag_tail(dt)
		return
	var c := Logic.cell_of(x, y)
	var safe := Logic.dark(s, x, y, 1)
	var tx := x
	var ty := y
	var speed := 0.0
	if s.beam: _scan(dt)
	if not safe:                         # en pleine lumière elle ne fuit plus : elle brûle sur place, jusqu'à ce qu'on la recouvre
		vx = 0; vy = 0
		life -= dt / 1.15
		if not hot: hot = true; dirty = true; noise.emit(&"burn")
		if life <= 0: _melt(Texts.MELTED)
	else:
		if hot: hot = false; dirty = true
		life = minf(1, life + dt * .7)
		var back := _near(false) if goal >= 0 and route[c] < 0 else -1
		if back >= 0 and not dragging:
			tx = Logic.cell_x(back); ty = Logic.cell_y(back); speed = 120
		elif goal >= 0 and route[c] > 0 and not dragging:
			var k := _look_ahead(c)
			tx = Logic.cell_x(k); ty = Logic.cell_y(k); speed = (270 if can_exit else 210) * (NIGHT_PACE if s.night else 1.0)
	var dx := tx - x
	var dy := ty - y
	var d := _len(dx, dy)
	var q := minf(1, dt * 14)
	vx += ((dx / d * minf(speed, d * 14) if d > 1 else 0.0) - vx) * q
	vy += ((dy / d * minf(speed, d * 14) if d > 1 else 0.0) - vy) * q
	if safe: _crawl(dt)
	born = minf(1, born + dt * 2)
	if Logic.cell_of(x, y) != c and not can_exit:             # tant qu'elle reste dans la même ombre, rien n'est à refaire
		var k := _near(true)
		if k < 0 or reach[k] < 0: dirty = true
	_drag_tail(dt)
	if can_exit and not dragging and not ambush and _len(x - out.x, y - out.y) < 34:
		if door.guard and not items.has(door.guard): ambush = true; ambushed.emit(door)
		else: _win()

## Quelques cases d'avance sur le chemin, tant que la ligne droite reste dans l'ombre.
func _look_ahead(c: int) -> int:
	var k := c
	for n in 4:
		var best := k
		var cx := k % Logic.NX
		@warning_ignore("integer_division")
		var cy := k / Logic.NX
		for j in range(maxi(0, cy - 1), mini(Logic.NY, cy + 2)):
			for i in range(maxi(0, cx - 1), mini(Logic.NX, cx + 2)):
				if i != cx and j != cy and (route[cy * Logic.NX + i] < 0 or route[j * Logic.NX + cx] < 0): continue
				var r := route[j * Logic.NX + i]
				if r >= 0 and r < route[best]: best = j * Logic.NX + i
		if best == k: break
		var nx := Logic.cell_x(best)
		var ny := Logic.cell_y(best)
		var clear := true
		for i in range(1, 9):
			if route[Logic.cell_of(x + (nx - x) * i / 8, y + (ny - y) * i / 8)] < 0: clear = false
		if not clear and n: break
		k = best
	return k

func _crawl(dt: float) -> void:
	var nx := clampf(x + vx * dt, 10, Logic.W - 10)
	var ny := clampf(y + vy * dt, Logic.TOP + 8, Logic.H - 10)
	var px := x
	var py := y
	if Logic.walk(s, nx, ny, 2) or not Logic.dark(s, px, py, 2) and Logic.walk(s, nx, ny, 1): x = nx; y = ny
	elif Logic.walk(s, nx, y, 2): x = nx; vy = 0
	elif Logic.walk(s, x, ny, 2): y = ny; vx = 0
	else: vx = 0; vy = 0
	walked += _len(x - px, y - py)
	if walked > 34: walked = 0; noise.emit(&"step")

func _drag_tail(dt: float) -> void:
	var px := x
	var py := y
	for i in TAIL:
		var k := minf(1, dt * (40 if i == 0 else 15))
		tail_x[i] += (px - tail_x[i]) * k; tail_y[i] += (py - tail_y[i]) * k
		px = tail_x[i]; py = tail_y[i]
	tail_x[0] = x; tail_y[0] = y

func _melt(why: Array[String]) -> void:
	var o := s.start.get_center()
	burns += 1
	x = o.x; y = o.y; vx = 0; vy = 0
	life = 1; born = 0; wait = .6; burst = 1; hot = false
	tail_x.fill(x); tail_y.fill(y)
	_note(why); noise.emit(&"melt")
	dirty = true

func _note(t: Array[String]) -> void:
	message = t[0]
	spoken.emit(t[1]); redraw.emit()

## Les Sentinelles sont battues : elle a l'objet, et la faille qu'elles gardaient l'a déjà emportée.
func overcome() -> void:
	items[door.guard] = true; ambush = false
	gone = 1; _win(); _done_t = .4

func _win() -> void:
	done = true; held = -1; dragging = false; burst = 1; scan_on = false
	if gone == 0: noise.emit(&"passage" if door.to >= 0 else &"swallow")
	if not records.has(run()) or moves < records[run()]: records[run()] = moves
	if door.secret: secrets["%d%s" % [level, door.side]] = true
	score_changed.emit()

# ---------- antivirus : huit secondes de calcul, puis un faisceau ; seules les fenêtres et les failles l'arrêtent ----------

func _scan_reset() -> void: scan_t = 0; scan_x = -200; scan_on = false; scan_p = 0

func _scan(dt: float) -> void:
	var a := scan_t
	scan_t += dt
	scan_p = minf(1, scan_t / SCAN_CALM)
	for q: float in [SCAN_CALM - 1.6, SCAN_CALM - .8]:
		if a < q and scan_t >= q: noise.emit(&"alert")
	if a < SCAN_CALM and scan_t >= SCAN_CALM: noise.emit(&"sweep")
	if scan_t <= SCAN_CALM: return
	var x0 := scan_x
	var u := scan_t
	scan_on = true
	scan_x = -60 + (u - SCAN_CALM) / SCAN_PASS * 1720
	var hidden := Logic.within(s.start, x, y) or s.exits.any(func(e: Logic.Door) -> bool: return e.found and Logic.within(e.box, x, y))
	for b in s.wins:
		if Logic.under(b, x, y): hidden = true
	if not hidden and x0 < x and scan_x >= x: _melt(Texts.FOUND)
	if u > SCAN_CALM + SCAN_PASS: _scan_reset()

# ---------- le joueur ----------

## Objet mobile sous le pointeur, ou -1.
func pick(px: float, py: float) -> int:
	if (s.can_move_lamp or s.can_night) and _len(px - s.lamp_x, py - s.lamp_y) < 54: return LAMP
	for i in range(s.wins.size() - 1, -1, -1):
		if not s.wins[i].fixed and Logic.under(s.wins[i], px, py): return i
	return -1

func on_next_button(px: float, py: float) -> bool: return modal and door.to < 0 and over_button(px, py)

static func over_button(px: float, py: float) -> bool:
	return px > DLG.end.x - 176 and px < DLG.end.x - 12 and py > DLG.end.y - 52 and py < DLG.end.y - 8

func would_pay() -> bool: return held < 0 and hover >= 0 and energy > 0

func held_x() -> float: return s.lamp_x if held == LAMP else s.wins[held].x
func held_y() -> float: return s.lamp_y if held == LAMP else s.wins[held].y
func _put(px: float, py: float) -> void:
	if held == LAMP: s.lamp_x = px; s.lamp_y = py
	else: s.wins[held].x = px; s.wins[held].y = py

func press(px: float, py: float) -> void:
	if done:
		if on_next_button(px, py): onward.emit()
		return
	var k := pick(px, py)
	if k >= 0:
		held = k; dragging = false; _refused = false
		_press_x = px; _press_y = py
		_from_x = held_x(); _from_y = held_y(); _energy_before = energy
		return
	for r in s.locked:
		if Logic.within(r, px, py): noise.emit(&"locked"); _note(Texts.DENIED)
	for b in s.wins:
		if b.fixed and Logic.under(b, px, py):
			noise.emit(&"locked"); spoken.emit(Texts.LOCKED)
			return

func move(px: float, py: float) -> void:
	if held < 0:
		hover = -1 if done else pick(px, py)
		return
	if _refused: return
	var dx := px - _press_x
	var dy := py - _press_y
	if not dragging:
		if _len(dx, dy) < 8: return
		if held == LAMP and not s.can_move_lamp:
			_refused = true; noise.emit(&"locked")
			return
		if energy <= 0:
			_refused = true; _empty()
			return
		energy -= 1; moves += 1; dragging = true
		noise.emit(&"lamp" if held == LAMP else &"window")
		if _len(vx, vy) > 30: noise.emit(&"freeze")
		if message: message = ""; redraw.emit()
		score_changed.emit()
	if held == LAMP:
		_put(clampf(_from_x + dx, Logic.LAMP_MIN.x, Logic.LAMP_MAX.x), clampf(_from_y + dy, Logic.LAMP_MIN.y, Logic.LAMP_MAX.y))
	else:
		var b := s.wins[held]
		_slide(b, clampf(_from_x + dx, 0, Logic.W - b.w), clampf(_from_y + dy, Logic.TOP, Logic.H - b.h))
	dirty = true

## Une fenêtre avance par petits pas vers le pointeur : elle bute, elle longe, mais ne traverse jamais, même d'un geste vif.
func _slide(b: Logic.Win, nx: float, ny: float) -> void:
	while b.x != nx or b.y != ny:
		var px := move_toward(b.x, nx, GLIDE)
		var py := move_toward(b.y, ny, GLIDE)
		if Logic.legal(s, b, px, py): b.x = px; b.y = py
		elif px != b.x and Logic.legal(s, b, px, b.y): b.x = px
		elif py != b.y and Logic.legal(s, b, b.x, py): b.y = py
		else: return

func _empty() -> void: noise.emit(&"empty"); shake.emit(); _note(Texts.EMPTY)

## Éteint ou rallume la lampe : un coup, toujours payé, car MIA profite aussitôt de l'obscurité.
func toggle() -> void:
	if done or held >= 0 or not s.can_night: return
	if energy <= 0: _empty(); return
	energy -= 1; moves += 1
	s.night = not s.night
	noise.emit(&"night" if s.night else &"day")
	spoken.emit(Texts.NIGHT if s.night else Texts.DAY)
	if message: message = ""; redraw.emit()
	dirty = true
	score_changed.emit()

func release() -> void:
	if held == LAMP and not dragging and not _refused:       # un simple clic sur la lampe
		held = -1
		toggle()
		return
	if held >= 0 and dragging:
		if _len(held_x() - _from_x, held_y() - _from_y) < 10:      # rendu à sa place : rien n'a bougé, donc rien n'est payé
			_put(_from_x, _from_y)
			energy = _energy_before; moves -= 1
			noise.emit(&"undo")
		else: noise.emit(&"drop_lamp" if held == LAMP else &"drop_window")
		dirty = true
	held = -1; dragging = false; _refused = false
	score_changed.emit()

func refused() -> bool: return _refused
