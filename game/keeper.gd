class_name Keeper
extends RefCounted
## Le Gatekeeper à l'écran : ses pattes, ses volets, son regard. Rien ici ne change le combat : fight.gd décide,
## ceci le montre. Dessiné par shaders/gatekeeper.gdshaderinc.

const LEGS := 8
const REST_Y := [-96.0, -34.0, 32.0, 92.0]      # les pieds au repos, de haut en bas, un côté puis l'autre
const REST_X := [138.0, 168.0, 166.0, 134.0]
const ROOT := [Vector2(74, -62), Vector2(86, -24), Vector2(86, 18), Vector2(74, 54)]
const STRIDE := 42.0                     # au-delà, le pied quitte le sol
const STEP := .13
const BACK := [Vector2(30, -118), Vector2(52, -64), Vector2(52, 64), Vector2(30, 118)]      # les pattes levées, devant lui et de côté
const WRECK := 2.4                       # détruit, il reste un moment par terre

var foot := PackedVector2Array()
var _from := PackedVector2Array()
var _k := PackedFloat32Array()           # avancement du pas ; 1 : posé
var doors := 0.0
var heat := 0.0
var tilt := 0.0
var look := Vector2.DOWN
var wreck := 0.0
var cut := PackedFloat32Array()          # à quel point chaque patte est une lame
var up := 1.0                            # 0 : une puce endormie dans son socle, 1 : debout
var _out := PackedFloat32Array()         # à quel point chaque broche est sortie
var _arms := PackedInt32Array([0, 1, 2, 3])
var _at := Vector2.ZERO
var _grown := 0.0
var _stage := 0

func _init() -> void:
	foot.resize(LEGS); _from.resize(LEGS); _k.resize(LEGS); _k.fill(1); cut.resize(LEGS); _out.resize(LEGS); _out.fill(1)

func _rest(i: int) -> Vector2: return Vector2(REST_X[i % 4] * (-1 if i < 4 else 1), REST_Y[i % 4])

func advance(f: Fight.Foe, her: Vector2, dt: float) -> void:
	if f == null:
		if _grown > 0 and wreck <= 0: wreck = WRECK; _grown = 0; _k.fill(1); _from = foot.duplicate()
		if wreck > 0:
			wreck = maxf(.001, wreck - dt); doors = move_toward(doors, .55, dt * 6); heat = 0
			var k := ease(clampf((WRECK - wreck) / .22, 0, 1), .4)
			for i in LEGS: foot[i] = _from[i].lerp(_at + _rest(i) * Vector2(1.22, 1.12) + Vector2(0, 16), k)
		return
	if f.state == Fight.ARRIVE: _rise(f, dt); return
	up = 1; _out.fill(1)
	var new := _grown == 0
	var size := f.grown / f.k
	var busy := f.state in [Fight.SWELL, Fight.AIM, Fight.POINT]
	_grown = f.grown; _stage = f.stage; _at = f.at; wreck = 0
	doors = move_toward(doors, 1.0 if f.frozen() else 0.0, dt * (9 if f.frozen() else 5))
	heat = move_toward(heat, 1.0 if f.state in [Fight.CHARGE, Fight.BLOW, Fight.STAB] or busy and f.clock < f.warn * .32 else .35 if busy else 0.0, dt * 9)
	look = look.lerp(f.dir if f.state in [Fight.AIM, Fight.CHARGE, Fight.POINT, Fight.STAB] else f.at.direction_to(her), 1 - exp(-dt * 8))
	tilt = lerpf(tilt, clampf(f.v.x / 900, -.14, .14) if f.state == Fight.CHARGE else .035 * sin(Time.get_ticks_msec() * .004) if f.frozen() else 0.0, 1 - exp(-dt * 12))
	var reach := .84 if f.state == Fight.SWELL else 1.12 if f.frozen() else .86 if f.state == Fight.CHARGE else clampf(size, .3, 1.5)
	var loose: bool = f.state in [Fight.AWAY, Fight.BLOW] or new      # en l'air, ou d'un bond : les pieds suivent le corps
	var armed := f.state in [Fight.POINT, Fight.STAB]
	if f.state == Fight.POINT and f.clock > Fight.STAB_LOCK: _arms = _facing(f.dir)
	for i in LEGS:
		var n := _arms.find(i) if armed else -1
		cut[i] = move_toward(cut[i], 1.0 if n >= 0 else 0.0, dt * 7)
		if n >= 0: _strike(f, i, n, dt); continue
		var goal := f.at + _rest(i) * reach + (f.v * .10 if f.state != Fight.CHARGE else -f.v * .05)
		if loose: foot[i] = goal if new or f.state == Fight.AWAY else foot[i].lerp(goal, 1 - exp(-dt * 26)); _k[i] = 1; continue
		if _k[i] < 1:
			_k[i] = minf(1, _k[i] + dt / (STEP * (.55 if f.state == Fight.CHARGE else 1.0)))
			foot[i] = _from[i].lerp(goal, _k[i])
		elif foot[i].distance_to(goal) > STRIDE * (1.0 if f.v.length() > 20 else .5) and (_k[_twin(i)] >= 1 or foot[i].distance_to(goal) > STRIDE * 2.2): _k[i] = 0; _from[i] = foot[i]

## Son réveil. Il dort à plat dans le processeur ; ses broches sautent une à une, sa fente s'allume, puis il s'arrache.
func _rise(f: Fight.Foe, dt: float) -> void:
	var k := Fight.waking(f)
	var torn := clampf((k - Fight.TORN) / .10, 0, 1)
	_stage = 0; _at = f.at; wreck = 0; doors = 0; heat = 0; look = Vector2.DOWN
	_grown = f.k * (.93 + .07 * torn + .09 * sin(PI * clampf((k - Fight.TORN) / .16, 0, 1)))
	up = torn; tilt = .05 * sin(k * 190) if k > .62 and torn < 1 else 0.0
	for i in LEGS:
		var n := (i * 5) % LEGS          # jamais deux voisines de suite
		_out[i] = move_toward(_out[i], 1.0, dt * 9) if n < Fight.pins_out(k) else 0.0
		var root: Vector2 = ROOT[i % 4] * Vector2(-1 if i < 4 else 1, 1)
		foot[i] = f.at + (root * 1.16).lerp(_rest(i) * (1.12 - .12 * torn), ease(_out[i], .35)); _k[i] = 1

## Les quatre pattes tournées vers dir, rangées d'un côté à l'autre.
func _facing(dir: Vector2) -> PackedInt32Array:
	var all := range(LEGS)
	all.sort_custom(func(a: int, b: int) -> bool: return _rest(a).normalized().dot(dir) > _rest(b).normalized().dot(dir))
	var four := all.slice(0, 4)
	four.sort_custom(func(a: int, b: int) -> bool: return dir.cross(_rest(a)) < dir.cross(_rest(b)))
	return PackedInt32Array(four)

## La patte i, la n-ième des quatre, se lève, puis frappe à son tour : c'est le coup que compte Fight._stab.
func _strike(f: Fight.Foe, i: int, n: int, dt: float) -> void:
	var goal: Vector2 = f.at + (BACK[n] as Vector2).rotated(f.dir.angle()) + Vector2(0, -26)
	var sharp := 13.0
	if f.state == Fight.STAB and f.beat > 0 and (n == [1, 2, 0, 3][(f.beat - 1) % 4] or f.beat == Fight.STABS):      # au dernier coup, les quatre ensemble
		goal = f.at + f.dir * Fight.STAB_REACH * Strikes.FAR[f.beat - 1] + f.dir.orthogonal() * Fight.STAB_HALF * (Strikes.OFF[f.beat - 1] + (n - 1.5) * .4 if f.beat == Fight.STABS else Strikes.OFF[f.beat - 1]); sharp = 75.0
	foot[i] = foot[i].lerp(goal, 1 - exp(-dt * sharp)); _k[i] = 1

## Sa voisine : deux pattes côte à côte ne quittent jamais le sol ensemble.
func _twin(i: int) -> int: return i - i % 4 + (i % 4 ^ 1)

## Déjà vaincu, par terre.
func lie(at: Vector2) -> void:
	_at = at; up = 1; _out.fill(1); _k.fill(1); wreck = WRECK / 2; doors = .55
	for i in LEGS: foot[i] = at + _rest(i)
	_from = foot.duplicate()

func shown() -> bool: return _grown > 0 or wreck > .01

func send(m: ShaderMaterial, f: Fight.Foe, shift: Vector2) -> void:
	if not shown(): m.set_shader_parameter("keep", Vector4.ZERO); return
	var here := minf(1, wreck / 1.1) if f == null else clampf((f.clock - Fight.AIR + .2) / .2, 0, 1) if f.state == Fight.AWAY else 1.0
	var size := Fight.BOSS if f == null else _grown
	var k := minf(size / Fight.BOSS, 1.05)
	var c := _at + Vector2(0, 0 if f else 10)
	var leg := PackedVector4Array(); var root := PackedVector2Array()
	for i in LEGS:
		var a: Vector2 = ROOT[i % 4] * Vector2(-1 if i < 4 else 1, 1) * k
		var p := foot[i] - c + Vector2(0, -20 * sin(PI * _k[i]) if _k[i] < 1 else 0.0)
		var knee := (a + p) / 2 + Vector2(signf(a.x) * 14, -34 if f else -8) * k * clampf(1.6 - p.length() / 210, .1, 1) * _out[i]      # vu de dessus, un genou haut remonte vers le haut de l'écran
		root.append(a); leg.append(Vector4(knee.x, knee.y, p.x, p.y))
	for v: Array in [["keep", Vector4(c.x - shift.x, c.y - shift.y, size, here)], ["leg", leg], ["leg_root", root], ["leg_is", cut], ["keep_up", up],
		["keep_is", Vector4(doors, heat, _stage if f else 3, 1.0 if f and f.flash > 0 else 0.0)], ["keep_to", Vector4(look.x, look.y, tilt, 1.0 if f == null or f.frozen() else 0.0)]]: m.set_shader_parameter(v[0], v[1])
