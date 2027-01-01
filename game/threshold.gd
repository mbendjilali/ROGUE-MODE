class_name Threshold extends RefCounted
## La sortie de la clairière où elle tombe. Trois choses, l'une après l'autre, pour essayer l'épée, puis le bouclier, avant le premier
## combat : des ronces, un scanner qui barre le passage, une Sentinelle seule. ROGUE dort encore. Ici les règles ; world_view.gd les dessine.
## Le bouclier est un morceau d'une fenêtre de ROGUE : son scanner le laisse passer. Les lampes, elles, sont trop fortes pour lui.

const REACH := 135.0                     # de là, un clic tranche
const THICK := 20.0
const FAR := 175.0                       # la lumière du scanner
const CONE := .9
const AURA := 40.0
const BURN := .55                        # sans bouclier, elle y fond en ce temps
const MEET := 185.0                      # la Sentinelle l'entend
const PAST := 300.0                      # sortie par un autre côté, à cette distance du scanner : elle l'entend aussi
const TURN := 1.5                        # …et se retourne, avant d'attaquer
const HINT := 5.0

var stage := 0                           # 0 : ronces, 1 : scanner, 2 : Sentinelle, 3 : battue
var since := 0.0                         # depuis ce stade
var thorns: PackedFloat64Array           # un segment, comme World.walls
var cells := PackedInt32Array()          # les cases qu'elles prennent
var lamp := Vector2.ZERO
var back := Vector2.ZERO                 # elle revient ici si elle fond
var scout := World.Patrol.new()
var heard := -1.0                        # depuis que la Sentinelle l'a entendue
var wants := false                       # elle va trancher en arrivant
var _near := 0.0
var _hinted := -1
var _dared := false

func _init(d: Dictionary) -> void:
	var t: Array = d.thorns
	thorns = PackedFloat64Array([t[0], t[1], t[2], t[3], THICK]); lamp = World._v(d.lamp); back = World._v(d.back)
	scout.way = PackedVector2Array([World._v(d.scout), World._v(d.scout) + Vector2(60, 0)]); _post()

func _post() -> void: scout.at = scout.way[0]; scout.dir = -.15; scout.away = 0; scout.doubt = 0; heard = -1

func at_thorns(p: Vector2) -> Vector2: return Geometry2D.get_closest_point_to_segment(p, Vector2(thorns[0], thorns[1]), Vector2(thorns[2], thorns[3]))

func lit(w: World, p: Vector2) -> bool: return stage < 2 and w._sees(lamp, PI, FAR, CONE, AURA, p)
## Derrière le bouclier, tourné vers le scanner.
func safe(w: World, p: Vector2) -> bool: return w.guarding and w.aim.dot(p.direction_to(lamp)) > .3
## Elle n'y entre pas d'elle-même à découvert ; prise dedans, elle peut en sortir.
func bars(w: World, p: Vector2) -> bool: return lit(w, p) and not safe(w, p) and (not lit(w, w.at) or p.distance_to(lamp) < w.at.distance_to(lamp))

## Un clic sur les ronces : elle tranche, ou s'approche pour le faire. Vrai s'il est pris.
func press(w: World, p: Vector2) -> bool:
	wants = false
	if stage > 0 or p.distance_to(at_thorns(p)) > 62: return false
	if w.at.distance_to(at_thorns(w.at)) < REACH: _cut(w)
	else: w.call_to(at_thorns(p) - Vector2(70, 0)); wants = true
	return true

func _cut(w: World) -> void:
	wants = false; w.target = Vector2.INF; w._path.clear(); _next(1); w.clear_thorns()
	w.slashed.emit(at_thorns(w.at)); w.burst = maxf(w.burst, .3); w.noise.emit(&"slash_heavy"); w.noise.emit(&"stop")
	w.uttered.emit(Texts.IT_CUTS)

func _next(k: int) -> void: stage = k; since = 0; _near = 0

func frame(w: World, dt: float) -> void:
	since += dt
	if stage < 2 and w.at.x > lamp.x and w.at.distance_to(lamp) > PAST: w.clear_thorns(); _next(2)      # passée par ailleurs
	match stage:
		0:
			if wants and w.at.distance_to(at_thorns(w.at)) < 95: _cut(w)
			elif w.at.x > thorns[0] - 300: _hint(w, 0, dt)
		1:
			if lit(w, w.at):
				if not safe(w, w.at): return
				if not _dared: _dared = true; w.uttered.emit(Texts.IT_STOPS)
				if w.at.distance_to(lamp) < 62 or w.at.x > lamp.x - 45: _next(2); w.burst = maxf(w.burst, .25); w.noise.emit(&"stop"); w.told.emit(Texts.SIGNED[0], Texts.SIGNED[1], 3.2)
			elif w.at.x > thorns[0]: _hint(w, 1, dt)
		2:
			if heard < 0:
				scout.dir = -.15 + .5 * sin(since * 1.4)
				if since > .8 and (w.at.distance_to(scout.at) < MEET or w.at.x > lamp.x and w.at.distance_to(lamp) > PAST): heard = 0; w.noise.emit(&"spot")
				return
			heard += dt
			scout.dir += clampf(angle_difference(scout.dir, (w.at - scout.at).angle()), -3.2 * dt, 3.2 * dt)
			if heard > TURN: w.meet(scout)
		3: if since > 2.4: w.rouse()             # le silence, puis ROGUE ouvre l'œil

## Une aide ne vient que s'il reste devant sans trouver.
func _hint(w: World, k: int, dt: float) -> void:
	_near += dt
	if _near < HINT or _hinted == k: return
	_hinted = k; w.told.emit(Texts.THRESHOLD[k][0], Texts.THRESHOLD[k][1], 5.0)

## Le combat est fini, ou laissé. Tombée, elle le retrouvera à son poste.
func settle(w: World, done: bool) -> void:
	w.patrols.erase(scout); _post()
	if done: _next(3)
	else: _next(2)
